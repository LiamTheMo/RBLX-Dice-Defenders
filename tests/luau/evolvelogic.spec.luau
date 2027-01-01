-- Evolve menu logic (Evolve/EvolveLogic), the Catalog's Evolution block, the Evolver picker list and the Bag (no EVOLVE button).

local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local EvolveLogic = require(Controllers.Evolve.EvolveLogic)
local DiceTab = require(Controllers.Bag.Tabs.Dice)
local Server = game:GetService("ServerScriptService").Server
local Catalog = require(Server.Rules.Catalog)
local Evolution = require(Server.Rules.Evolution)
local Balance = require(Server.Config.Balance)
local EvoMats = require(Server.Config.EvoMats)
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)

local cat = Catalog.Build(0)

local function input(id: string, rarity: string, over)
	local t = { Id = id, Rarity = rarity, Evo = 0, Items = {}, Evolution = cat.Evolution }
	for k, v in over or {} do
		t[k] = v
	end
	return t
end

local function itemsFor(lines, short: number?)
	local items = {}
	for i, l in lines do
		items[l.Id] = if i == short then l.Amount - 1 else l.Amount
	end
	return items
end

test("Catalog.Evolution mirrors the server's recipes and switch", function()
	expectEq(cat.Evolution.Enabled, Balance.Evolution.Enabled, "switch")
	local want, got = Evolution.Cost("M01", 2), cat.Evolution.Recipes.M01[2]
	expectEq(#got, #want + 1, "the gold and then the materials")
	expect(got[1].Id == "Gold" and got[1].Amount >= 15000, "gold line")
	for i, l in want do
		expect(got[i + 1].Id == l.Id and got[i + 1].Amount == l.Amount, "line " .. i)
	end
end)

test("maxStage agrees with Rules/Evolution for every die", function()
	for _, d in cat.Dice do
		expectEq(EvolveLogic.maxStage(d.Id, d.Rarity), Evolution.MaxStage(d.Id), d.Id)
	end
end)

test("states: NotEligible, ComingSoon, NeedMaterials, Ready, Maxed", function()
	expectEq(EvolveLogic.state(input("C01", "Common")).State, "NotEligible", "commons never evolve")
	expect(not EvolveLogic.state(input("C01", "Common")).Show, "no button")
	local on = table.clone(cat.Evolution)
	on.Enabled = true
	local cost = cat.Evolution.Recipes.L02[1]
	local all = itemsFor(cost)
	expectEq(EvolveLogic.state(input("L02", "Legendary", { Evolution = on })).State, "NeedMaterials", "none held")
	expectEq(
		EvolveLogic.state(input("L02", "Legendary", { Evolution = on, Items = itemsFor(cost, 2) })).State,
		"NeedMaterials",
		"one line short"
	)
	local st = EvolveLogic.state(input("L02", "Legendary", { Evolution = on, Items = all }))
	expectEq(st.State, "Ready", "enough")
	expect(st.Show and st.Next == 1 and st.Max == 1, "button, next stage")
	expect(st.Cost.Ready and st.Cost.Short == 0 and #st.Cost.Lines == #cost, "every line met")
	expectEq(EvolveLogic.state(input("L02", "Legendary", { Evolution = on })).Cost.Short, #cost, "all lines short")
	expectEq(
		EvolveLogic.state(input("L02", "Legendary", { Evolution = on, Items = all, Soon = true })).State,
		"ComingSoon",
		"the server said so"
	)
	expectEq(
		EvolveLogic.state(input("L02", "Legendary", { Items = all })).State,
		Balance.Evolution.Enabled and "Ready" or "ComingSoon",
		"the catalogue switch"
	)
	expectEq(EvolveLogic.state(input("L02", "Legendary", { Evolution = on, Evo = 1 })).State, "Maxed", "one stage die")
end)

test("a second stage needs its own recipe", function()
	local on = table.clone(cat.Evolution)
	on.Enabled = true
	local c1, c2 = cat.Evolution.Recipes.M01[1], cat.Evolution.Recipes.M01[2]
	expectEq(
		EvolveLogic.state(input("M01", "Mythic", { Evolution = on, Items = itemsFor(c1) })).State,
		"Ready",
		"stage 1"
	)
	local st = EvolveLogic.state(input("M01", "Mythic", { Evolution = on, Evo = 1, Items = {} }))
	expectEq(st.State, "NeedMaterials", "stage 2 short")
	expect(st.Next == 2 and #st.Cost.Lines == #c2 and st.Max == 2, "stage 2 cost")
	expectEq(EvolveLogic.state(input("M01", "Mythic", { Evolution = on, Evo = 2 })).State, "Maxed", "M01 tops at 2")
end)

test("a missing catalogue never offers a button", function()
	expectEq(EvolveLogic.state(input("L07", "Legendary", { Evolution = false })).Show, false, "no catalogue")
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

test("Evolver picker: only Legendary+ dice, rarest first, counts, empty state", function()
	local on = table.clone(cat.Evolution)
	on.Enabled = true
	local cost = cat.Evolution.Recipes.L02[1]
	local entries = {
		{ Id = "C01", Rarity = "Common", Level = 15, Evo = 0 },
		{ Id = "L05", Rarity = "Legendary", Level = 3, Evo = 0 },
		{ Id = "L02", Rarity = "Legendary", Level = 1, Evo = 0 },
	}
	local common = { Items = itemsFor(cost), Evolution = on }
	local out = EvolveLogic.list(entries, common)
	expectEq(#out.Rows, 2, "commons are not listed")
	expectEq(out.Rows[1].Id, "L02", "same rarity: by id")
	expectEq(out.Rows[1].Chip, "Ready", "chip")
	expectEq(out.Rows[1].MatId, "RelicL02", "the relic is the row icon")
	expectEq(out.Rows[2].Chip, "NeedMaterials", "its own relic is missing")
	expect(out.Counts.Ready == 1 and out.Counts.NeedMaterials == 1 and out.Counts.Maxed == 0, "counts")
	common.Items = itemsFor(cost, 1)
	expectEq(EvolveLogic.list(entries, common).Counts.NeedMaterials, 2, "one line short")
	local soon = EvolveLogic.list(entries, { Items = itemsFor(cost), Evolution = cat.Evolution })
	expectEq(soon.Rows[1].Chip, "Ready", "the coming-soon switch does not change the chip")
	entries[3].Evo = 1
	expectEq(EvolveLogic.list(entries, common).Rows[1].Chip, "Maxed", "maxed keeps its place")
	local mixed = {}
	for _, id in { "L02", "M01", "S05", "L12", "S01", "M09" } do
		table.insert(
			mixed,
			{ Id = id, Rarity = Display.Dice[id].Rarity, Level = 1, Evo = if id == "S01" then 2 else 0 }
		)
	end
	local order = {}
	for _, row in EvolveLogic.list(mixed, common).Rows do
		table.insert(order, row.Id)
	end
	expectEq(table.concat(order, " "), "S01 S05 M01 M09 L02 L12", "rarest first, whatever is ready or maxed")
	local none = EvolveLogic.list({ entries[1] }, common)
	expect(none.Empty and #none.Rows == 0, "empty state")
end)

test("default selection: keep the current die, else the first Ready, else the first listed, else none", function()
	local rows =
		{ { Id = "L05", Chip = "NeedMaterials" }, { Id = "L02", Chip = "Ready" }, { Id = "L07", Chip = "Ready" } }
	expectEq(EvolveLogic.defaultSelection(rows, nil), "L02", "first Ready")
	expectEq(EvolveLogic.defaultSelection(rows, "L07"), "L07", "still listed")
	expectEq(EvolveLogic.defaultSelection(rows, "C01"), "L02", "no longer listed")
	expectEq(EvolveLogic.defaultSelection({ rows[1] }, nil), "L05", "first listed when none is Ready")
	expectEq(EvolveLogic.defaultSelection({}, "L02"), nil, "empty list")
end)

test("requirements: one row per recipe line with have / need / missing; none without a cost", function()
	local on = table.clone(cat.Evolution)
	on.Enabled = true
	local cost = cat.Evolution.Recipes.L02[1]
	local items = itemsFor(cost)
	items[cost[1].Id] = cost[1].Amount - 2
	items[cost[#cost].Id] = nil
	local rows = EvolveLogic.requirements(
		EvolveLogic.state(input("L02", "Legendary", { Evolution = on, Items = items })),
		{ [cost[1].Id] = "Ore" }
	)
	expectEq(#rows, #cost, "one row per line")
	expect(
		rows[1].Have == cost[1].Amount - 2 and rows[1].Need == cost[1].Amount and rows[1].Missing == 2,
		"short by two"
	)
	expect(not rows[1].Enough and rows[1].Id == cost[1].Id and rows[1].Name == "Ore", "id and name")
	expect(rows[2].Enough and rows[2].Missing == 0, "a met line")
	expect(rows[1].Id == "Gold" and rows[#rows].Id == "RelicL02" and rows[#rows].Have == 0, "gold first, relic last")
	expectEq(
		#EvolveLogic.requirements(EvolveLogic.state(input("L02", "Legendary", { Evo = 1 }))),
		0,
		"maxed has no cost"
	)
	expectEq(#EvolveLogic.requirements(nil), 0, "no state")
end)

test("What's New: the stat bonus and the EVO line; none for a die without that stage", function()
	for _, d in cat.Dice do
		if d.Rarity == "Legendary" then
			local lines = EvolveLogic.whatsNew(d.Id, 1)
			expectEq(#lines, 2, d.Id .. " lines")
			expectEq(lines[1], "+35% damage, +15% attack speed.", d.Id .. " stat bonus")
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

test("Evolver definition: name and prompt", function()
	local Defs = require(game:GetService("ReplicatedStorage").Shared.EvolverDefs)
	expect(Defs.Name == "EvolverNpc" and Defs.Prompt == "EvolvePrompt", "names the server and client agree on")
end)

test("source: every material of every recipe says where it comes from", function()
	local descriptions = {}
	for _, item in cat.Items do
		descriptions[item.Id] = item.Description
	end
	for die, stages in cat.Evolution.Recipes do
		for _, lines in stages do
			for _, line in lines do
				if line.Id ~= "Gold" and line.Id ~= "RaidTokens" then
					expect(EvolveLogic.source(descriptions[line.Id]) ~= "", die .. " " .. line.Id)
				end
			end
		end
	end
	expectEq(EvolveLogic.source(nil), "", "unknown item")
end)
