-- Evolve menu logic (Evolve/EvolveLogic), the Catalog's Evolution block, the Evolver picker list and the Bag (no EVOLVE button).

local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local EvolveLogic = require(Controllers.Evolve.EvolveLogic)
local DiceTab = require(Controllers.Bag.Tabs.Dice)
local Server = game:GetService("ServerScriptService").Server
local Catalog = require(Server.Rules.Catalog)
local Evolution = require(Server.Rules.Evolution)
local Balance = require(Server.Config.Balance)
local Stages = require(Server.Config.Stages)

local cat = Catalog.Build(0)

local function input(id: string, rarity: string, over)
	local t = { Id = id, Rarity = rarity, Level = 15, LevelMax = 15, Evo = 0, Items = {}, Evolution = cat.Evolution }
	for k, v in over or {} do
		t[k] = v
	end
	return t
end

test("Catalog.Evolution mirrors the server's costs, switch and material ids", function()
	expectEq(cat.Evolution.Enabled, Balance.Evolution.Enabled, "switch")
	expectEq(cat.Evolution.Cost.Mythic[2].Amount, Evolution.Cost("M01", 2).Amount, "cost")
	expectEq(cat.Evolution.Materials[1][3], Stages.Material[1][3], "world 1 ids")
end)

test("maxStage agrees with Rules/Evolution for every die", function()
	for _, d in cat.Dice do
		expectEq(EvolveLogic.maxStage(d.Id, d.Rarity), Evolution.MaxStage(d.Id), d.Id)
	end
end)

test("states: NotEligible, NeedLevel, ComingSoon, NeedMaterials, Ready, Maxed", function()
	expectEq(EvolveLogic.state(input("C01", "Common")).State, "NotEligible", "commons never evolve")
	expect(not EvolveLogic.state(input("C01", "Common")).Show, "no button")
	expectEq(EvolveLogic.state(input("L02", "Legendary", { Level = 3 })).State, "NeedLevel", "below the top level")
	expect(not EvolveLogic.state(input("L02", "Legendary", { Level = 3 })).Show, "button hidden until top level")
	local on = table.clone(cat.Evolution)
	on.Enabled = true
	local cost = Evolution.Cost("L02", 1)
	local mat = Stages.Material[1][cost.Tier]
	expectEq(EvolveLogic.state(input("L02", "Legendary", { Evolution = on })).State, "NeedMaterials", "none held")
	local st = EvolveLogic.state(input("L02", "Legendary", { Evolution = on, Items = { [mat] = cost.Amount } }))
	expectEq(st.State, "Ready", "enough")
	expect(st.Show and st.Next == 1 and st.Max == 1, "button, next stage")
	expectEq(st.Cost.Have, cost.Amount, "have")
	expectEq(
		EvolveLogic.state(input("L02", "Legendary", { Evolution = on, Items = { [mat] = cost.Amount }, Soon = true })).State,
		"ComingSoon",
		"the server said so"
	)
	expectEq(
		EvolveLogic.state(input("L02", "Legendary", { Items = { [mat] = cost.Amount } })).State,
		Balance.Evolution.Enabled and "Ready" or "ComingSoon",
		"the catalogue switch"
	)
	expectEq(EvolveLogic.state(input("L02", "Legendary", { Evolution = on, Evo = 1 })).State, "Maxed", "one stage die")
end)

test("both worlds' materials add up; a second stage needs its own cost", function()
	local on = table.clone(cat.Evolution)
	on.Enabled = true
	local c1 = Evolution.Cost("M01", 1)
	local half = math.floor(c1.Amount / 2)
	local items = { [Stages.Material[1][c1.Tier]] = half, [Stages.Material[2][c1.Tier]] = c1.Amount - half }
	expectEq(EvolveLogic.state(input("M01", "Mythic", { Evolution = on, Items = items })).State, "Ready", "dk + fp")
	local c2 = Evolution.Cost("M01", 2)
	local st = EvolveLogic.state(input("M01", "Mythic", { Evolution = on, Evo = 1, Items = {} }))
	expectEq(st.State, "NeedMaterials", "stage 2 short")
	expect(st.Next == 2 and st.Cost.Amount == c2.Amount and st.Max == 2, "stage 2 cost")
	expectEq(EvolveLogic.state(input("M01", "Mythic", { Evolution = on, Evo = 2 })).State, "Maxed", "M01 tops at 2")
end)

test("missing catalogue or level data never offers a button", function()
	expectEq(EvolveLogic.state(input("L07", "Legendary", { Evolution = false })).Show, false, "no catalogue")
	expectEq(EvolveLogic.state(input("L07", "Legendary", { LevelMax = false })).Show, false, "no level cap")
end)

local function flags(list)
	local out = {}
	for i, v in list do
		out[i] = tostring(v)
	end
	return table.concat(out, ",")
end

test("star track fills earned stages, the preview one more", function()
	expectEq(flags(EvolveLogic.stars(1, 2)), "true,false", "stage 1 of 2")
	expectEq(flags(EvolveLogic.stars(1, 2, true)), "true,true", "preview")
	expectEq(#EvolveLogic.stars(0, 1), 1, "one star for a one stage die")
end)

test("every EvolveDie reply code has a toast", function()
	for _, code in
		{
			"ComingSoon",
			"LevelTooLow",
			"NoMaterials",
			"MaxEvolution",
			"NotEvolvable",
			"UnknownDie",
			"NotOwned",
			"BadAmount",
			"WrongPhase",
			"NotLoaded",
		}
	do
		expect(type(EvolveLogic.REPLIES[code]) == "string", code)
	end
end)

test("Evolver picker: only Legendary+ dice, ready first, counts, empty state", function()
	local on = table.clone(cat.Evolution)
	on.Enabled = true
	local cost = Evolution.Cost("L02", 1)
	local mat = Stages.Material[1][cost.Tier]
	local entries = {
		{ Id = "C01", Rarity = "Common", Level = 15, Evo = 0 },
		{ Id = "L05", Rarity = "Legendary", Level = 3, Evo = 0 },
		{ Id = "L02", Rarity = "Legendary", Level = 15, Evo = 0 },
	}
	local common = { LevelMax = 15, Items = { [mat] = cost.Amount }, Evolution = on }
	local out = EvolveLogic.list(entries, common)
	expectEq(#out.Rows, 2, "commons are not listed")
	expectEq(out.Rows[1].Id, "L02", "ready first")
	expectEq(out.Rows[1].Chip, "Ready", "chip")
	expectEq(out.Rows[2].Chip, "NeedLevel", "below the top level")
	expect(out.Counts.Ready == 1 and out.Counts.NeedLevel == 1 and out.Counts.Maxed == 0, "counts")
	common.Items = {}
	expectEq(EvolveLogic.list(entries, common).Rows[1].Chip, "NeedMaterials", "short on materials")
	local soon =
		EvolveLogic.list(entries, { LevelMax = 15, Items = { [mat] = cost.Amount }, Evolution = cat.Evolution })
	expectEq(soon.Rows[1].Chip, "Ready", "the coming-soon switch does not change the chip")
	entries[3].Evo = 1
	expectEq(EvolveLogic.list(entries, common).Rows[2].Chip, "Maxed", "maxed sorts last")
	local none = EvolveLogic.list({ entries[1] }, common)
	expect(none.Empty and #none.Rows == 0, "empty state")
end)

test("default selection: keep the current die, else the first Ready, else the first listed, else none", function()
	local rows = { { Id = "L05", Chip = "NeedLevel" }, { Id = "L02", Chip = "Ready" }, { Id = "L07", Chip = "Ready" } }
	expectEq(EvolveLogic.defaultSelection(rows, nil), "L02", "first Ready")
	expectEq(EvolveLogic.defaultSelection(rows, "L07"), "L07", "still listed")
	expectEq(EvolveLogic.defaultSelection(rows, "C01"), "L02", "no longer listed")
	expectEq(EvolveLogic.defaultSelection({ rows[1] }, nil), "L05", "first listed when none is Ready")
	expectEq(EvolveLogic.defaultSelection({}, "L02"), nil, "empty list")
end)

test("requirements: have / need / missing, both worlds summed; none without a cost", function()
	local on = table.clone(cat.Evolution)
	on.Enabled = true
	local cost = Evolution.Cost("L02", 1)
	local mat = Stages.Material[1][cost.Tier]
	local short = EvolveLogic.requirements(
		EvolveLogic.state(input("L02", "Legendary", { Evolution = on, Items = { [mat] = cost.Amount - 2 } })),
		{ [mat] = "Shard" }
	)
	expectEq(#short, 1, "one row")
	expect(short[1].Have == cost.Amount - 2 and short[1].Need == cost.Amount and short[1].Missing == 2, "short by two")
	expect(not short[1].Enough and short[1].Id == mat and short[1].Name == "Shard", "id and name")
	local enough = EvolveLogic.requirements(
		EvolveLogic.state(input("L02", "Legendary", { Evolution = on, Items = { [mat] = cost.Amount + 5 } }))
	)
	expect(enough[1].Enough and enough[1].Missing == 0, "enough")
	expectEq(
		#EvolveLogic.requirements(EvolveLogic.state(input("L02", "Legendary", { Evo = 1 }))),
		0,
		"maxed has no cost"
	)
	expectEq(#EvolveLogic.requirements(nil), 0, "no state")
end)

test("What's New: the EVO row split into at most three lines; none for a die without that stage", function()
	for _, d in cat.Dice do
		if d.Rarity == "Legendary" then
			local lines = EvolveLogic.whatsNew(d.Id, 1)
			expect(#lines >= 1 and #lines <= 3, d.Id .. " has 1-3 lines")
			expectEq(#EvolveLogic.whatsNew(d.Id, 2), 0, d.Id .. " has no stage 2")
		end
	end
	expectEq(#EvolveLogic.whatsNew("C01", 1), 0, "commons never evolve")
	expectEq(#EvolveLogic.whatsNew("nope", 1), 0, "unknown die")
end)

test("Bag Dice detail has no EVOLVE button any more", function()
	local meta = { Gold = 0, Deck = {}, Items = {}, Dice = { { Id = "L02", Level = 15, Copies = 0 } } }
	local item = DiceTab.GetItems(meta, cat)[1]
	for _, b in DiceTab.Detail(item).Buttons do
		expect(b.Id ~= "Evolve", "no Evolve button")
	end
end)

test("Evolver NPC definition: named, prompt, spot clear of the other lobby NPCs", function()
	local Defs = require(game:GetService("ReplicatedStorage").Shared.EvolverDefs)
	expect(Defs.Name == "EvolverNpc" and Defs.Prompt == "EvolvePrompt", "names the server and client agree on")
	local function flat(a: Vector3, b: Vector3)
		return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- the other NPCs' positions in the game place (2026-12-15); each ring is 8 studs, re-arm 11
	expect(flat(Defs.Spot, Vector3.new(-56.5, 0, -34)) >= 22, "Trait NPC")
	expect(flat(Defs.Spot, Vector3.new(24, 0, 46.5)) >= 22, "Rewards NPC")
	expect(flat(Defs.Spot, Vector3.new(-11, 0, 54)) >= 22, "Leaderboard NPC")
	expect(flat(Defs.Spot, Vector3.new(0, 0, -0.7)) > 25 + 11, "Roll station radius")
end)
