-- Evolve menu logic (Bag/EvolveLogic), the Catalog's Evolution block and the Dice detail's EVOLVE button.

local Bag = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Bag
local EvolveLogic = require(Bag.EvolveLogic)
local DiceTab = require(Bag.Tabs.Dice)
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
	expectEq(cat.Evolution.Cost.Legendary[2].Amount, Evolution.Cost("L01", 2).Amount, "cost")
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
	local c1 = Evolution.Cost("L01", 1)
	local half = math.floor(c1.Amount / 2)
	local items = { [Stages.Material[1][c1.Tier]] = half, [Stages.Material[2][c1.Tier]] = c1.Amount - half }
	expectEq(EvolveLogic.state(input("L01", "Legendary", { Evolution = on, Items = items })).State, "Ready", "dk + fp")
	local c2 = Evolution.Cost("L01", 2)
	local st = EvolveLogic.state(input("L01", "Legendary", { Evolution = on, Evo = 1, Items = {} }))
	expectEq(st.State, "NeedMaterials", "stage 2 short")
	expect(st.Next == 2 and st.Cost.Amount == c2.Amount and st.Max == 2, "stage 2 cost")
	expectEq(EvolveLogic.state(input("L01", "Legendary", { Evolution = on, Evo = 2 })).State, "Maxed", "L01 tops at 2")
end)

test("missing catalogue or level data never offers a button", function()
	expectEq(EvolveLogic.state(input("L01", "Legendary", { Evolution = false })).Show, false, "no catalogue")
	expectEq(EvolveLogic.state(input("L01", "Legendary", { LevelMax = false })).Show, false, "no level cap")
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

test("Dice detail: EVOLVE appears between UPGRADE and EQUIP only at the top level of an evolvable die", function()
	local meta = {
		Gold = 0,
		Deck = {},
		Items = {},
		Dice = {
			{ Id = "L02", Level = 15, Copies = 0 },
			{ Id = "L01", Level = 3, Copies = 0 },
			{ Id = "C01", Level = 15, Copies = 0 },
		},
	}
	local byId = {}
	for _, it in DiceTab.GetItems(meta, cat) do
		byId[it.Id] = it
	end
	local function ids(item)
		local out = {}
		for _, b in DiceTab.Detail(item).Buttons do
			table.insert(out, b.Id)
		end
		return table.concat(out, ",")
	end
	expectEq(ids(byId.L02), "Upgrade,Evolve,Equip", "legendary at top level")
	expectEq(ids(byId.L01), "Upgrade,Equip", "below the top level")
	expectEq(ids(byId.C01), "Upgrade,Equip", "common")
end)
