-- Dice evolution (Rules/Evolution, Config/Balance.Evolution, profile Dice[id].Evo, the EvolveDie remote shape).

local Server = game:GetService("ServerScriptService").Server
local Evolution = require(Server.Rules.Evolution)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Progression = require(Server.Config.Progression)
local Balance = require(Server.Config.Balance)
local Dice = require(Server.Config.Dice)
local Stages = require(Server.Config.Stages)
local RemoteGuard = require(Server.Infrastructure.RemoteGuard)

local function profileWith(id: string, level: number?, items: { [string]: number }?)
	local p = ProfileSchema.Default()
	p.Dice[id] = { Level = level or Progression.MaxLevel(Dice.Types[id].rarity), Copies = 0 }
	for k, v in items or {} do
		p.Items[k] = v
	end
	return p
end

test("the switch is off by default; every cost names a real material tier", function()
	expectEq(Balance.Evolution.Enabled, false, "off until the economy is signed off")
	for rarity, costs in Balance.Evolution.Cost do
		expectEq(#costs, 2, rarity .. " has both stage costs")
		for _, c in costs do
			expect(
				Stages.Material[1][c.Tier] ~= nil and Stages.Material[2][c.Tier] ~= nil and c.Amount > 0,
				rarity .. " cost"
			)
		end
	end
end)

test("who can evolve: Legendary, Mythic and Secret only; the second stage only for the listed dice", function()
	for id, info in Dice.Types do
		local want = 0
		if info.rarity == "Legendary" or info.rarity == "Mythic" or info.rarity == "Secret" then
			want = if info.rarity == "Legendary" then 1 else 2 -- Legendary one stage, Mythic and Secret two (PipTiers.SecondEvo)
		end
		expectEq(Evolution.MaxStage(id), want, id)
	end
	expectEq(Evolution.MaxStage("ZZZ"), 0, "unknown")
	expectEq(Evolution.MaxStage(5), 0, "not a string")
	expect(
		Evolution.Cost("C01", 1) == nil and Evolution.Cost("L02", 2) == nil and Evolution.Cost("M01", 2) ~= nil,
		"costs"
	)
end)

test("Evolve: needs the top level and the materials; Dice Kingdom pays first, Frost Peaks covers the rest", function()
	local cost = Evolution.Cost("L02", 1)
	local dk, fp = Stages.Material[1][cost.Tier], Stages.Material[2][cost.Tier]
	local p = profileWith("L02", 1, { [dk] = cost.Amount })
	expectEq(select(2, Evolution.Evolve(p, "L02")), "LevelTooLow", "not at the top level")
	p = profileWith("L02", nil, { [dk] = cost.Amount - 1 })
	expectEq(select(2, Evolution.Evolve(p, "L02")), "NoMaterials", "one short")
	expectEq(p.Dice.L02.Evo, nil, "a rejection changes nothing")
	expectEq(p.Items[dk], cost.Amount - 1, "materials untouched")
	p = profileWith("L02", nil, { [dk] = 4, [fp] = cost.Amount - 4 + 3 })
	local ok = Evolution.Evolve(p, "L02")
	expect(ok, "the two worlds together pay")
	expectEq(p.Dice.L02.Evo, 1, "evolved")
	expectEq(p.Items[dk], nil, "Dice Kingdom spent first")
	expectEq(p.Items[fp], 3, "the rest left")
	expectEq(select(2, Evolution.Evolve(p, "L02")), "MaxEvolution", "L02 has one stage")
end)

test("Evolve: a second stage for M01 needs the first, and costs its own tier", function()
	local c1, c2 = Evolution.Cost("M01", 1), Evolution.Cost("M01", 2)
	local items = { [Stages.Material[1][c1.Tier]] = c1.Amount }
	items[Stages.Material[1][c2.Tier]] = (items[Stages.Material[1][c2.Tier]] or 0) + c2.Amount
	local p = profileWith("M01", nil, items)
	expect(Evolution.Evolve(p, "M01") and p.Dice.M01.Evo == 1, "stage 1")
	expect(Evolution.Evolve(p, "M01") and p.Dice.M01.Evo == 2, "stage 2")
	expectEq(select(2, Evolution.Evolve(p, "M01")), "MaxEvolution", "no third")
	expectEq(next(p.Items, nil) ~= nil and (p.Items[Stages.Material[1][c1.Tier]] or 0), 0, "all spent")
	expectEq(Evolution.Stages(p).M01, 2, "Stages reads it")
end)

test("Evolve rejects bad input with a code and changes nothing", function()
	local p = profileWith("L02", nil, {})
	expectEq(select(2, Evolution.Evolve(p, "C01")), "NotEvolvable", "Common")
	expectEq(select(2, Evolution.Evolve(p, "ZZZ")), "UnknownDie", "unknown")
	expectEq(select(2, Evolution.Evolve(p, 5)), "UnknownDie", "not a string")
	expectEq(select(2, Evolution.Evolve(p, "L04")), "NotOwned", "not owned")
	p.Dice.L02.Level = 0.5
	expectEq(select(2, Evolution.Evolve(p, "L02")), "BadAmount", "corrupt level")
	p.Dice.L02 = table.freeze({ Level = 1, Copies = 0 })
	expectEq(select(2, Evolution.Evolve(p, "L02")), "BadAmount", "frozen entry")
end)

test("profile v20: Evolved becomes Evo, junk stages are dropped, Evo is capped per die", function()
	expectEq(ProfileSchema.VERSION, 23, "version")
	-- the steps up to v21 speak the old roster's ids: old M01 (Twin Void) is the new M04, old L02 a retired one-stage Legendary
	local steps = ProfileSchema.MigrateTo({
		Version = 19,
		Dice = {
			M01 = { Level = 3, Copies = 1, Evolved = true },
			L02 = { Level = 1, Copies = 0 },
		},
	}, 21)
	expectEq(steps.Dice.M01.Evo, 1, "Evolved true is stage 1")
	expectEq(steps.Dice.M01.Evolved, nil, "the old flag is gone")
	expectEq(steps.Dice.L02.Evo, nil, "no stage")
	local q = ProfileSchema.Migrate({
		Version = 23,
		Dice = {
			M04 = { Level = 1, Copies = 0, Evo = 2 },
			L02 = { Level = 1, Copies = 0, Evo = 2 }, -- Legendary has one stage only
			C01 = { Level = 1, Copies = 0, Evo = 1 }, -- Common never evolves
			L04 = { Level = 1, Copies = 0, Evo = 1.5 },
			L05 = { Level = 1, Copies = 0, Evo = "1" },
			M03 = { Level = 1, Copies = 0, Evo = 0 },
		},
	})
	expectEq(q.Dice.M04.Evo, 2, "kept")
	for _, id in { "L02", "C01", "L04", "L05", "M03" } do
		expectEq(q.Dice[id].Evo, nil, id .. " dropped")
	end
	expectEq(ProfileSchema.Default().Version, ProfileSchema.VERSION, "new profiles are current")
end)

test("EvolveDie remote shape: one die id of 1 to 8 bytes", function()
	local shape = RemoteGuard.Specs.EvolveDie
	expectEq(shape.argc, 2, "seq and id")
	expect(shape.check("L07") and shape.check(("x"):rep(8)), "valid")
	for _, bad in { "", ("x"):rep(9), 5, true, {}, 0 / 0 } do
		expect(not shape.check(bad), "rejects " .. tostring(bad))
	end
	expect(Balance.Remotes.EvolveDie.rate > 0 and Balance.Remotes.EvolveDie.burst > 0, "a bucket exists")
end)
