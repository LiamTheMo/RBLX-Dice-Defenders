-- Dice evolution (Rules/Evolution, Config/Balance.Evolution, profile Dice[id].Evo, the EvolveDie remote shape).

local Server = game:GetService("ServerScriptService").Server
local Evolution = require(Server.Rules.Evolution)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Progression = require(Server.Config.Progression)
local Balance = require(Server.Config.Balance)
local Dice = require(Server.Config.Dice)
local EvoMats = require(Server.Config.EvoMats)
local Inventory = require(Server.Config.Inventory)
local PipTiers = require(game:GetService("ReplicatedStorage").Shared.PipTiers)
local RemoteGuard = require(Server.Infrastructure.RemoteGuard)

-- Every line of a die's stage cost held, optionally with line `short` one under.
local function itemsFor(id: string, stage: number, short: number?): { [string]: number }
	local items = {}
	for i, l in Evolution.Cost(id, stage) do
		items[l.Id] = if i == short then l.Amount - 1 else l.Amount
	end
	return items
end

local function profileWith(id: string, level: number?, items: { [string]: number }?)
	local p = ProfileSchema.Default()
	p.Dice[id] = { Level = level or Progression.MaxLevel(Dice.Types[id].rarity), Copies = 0 }
	for k, v in items or {} do
		if k == "RaidTokens" then
			p.RaidTokens = v
		else
			p.Items[k] = v
		end
	end
	p.Gold = 100000
	return p
end

test("the switch is on; every evolvable die has a recipe whose stage costs strictly rise", function()
	expectEq(Balance.Evolution.Enabled, true, "on for every player")
	for id, info in Dice.Types do
		if PipTiers.EvoRarities[info.rarity] then
			local prev
			for stage = 1, Evolution.MaxStage(id) do
				local cost = Evolution.Cost(id, stage)
				expect(cost ~= nil and #cost > 0, id .. " stage " .. stage .. " has a cost")
				local total = 0
				for _, l in cost do
					expect(l.Amount > 0, id .. " positive amounts")
					total += l.Amount
				end
				expect(prev == nil or total > prev, id .. " stage " .. stage .. " costs more than the last")
				prev = total
			end
		end
	end
end)

test("recipe ids exist in Inventory.Items; pools and relic are used correctly", function()
	for id, info in Dice.Types do
		if PipTiers.EvoRarities[info.rarity] then
			for stage = 1, Evolution.MaxStage(id) do
				local epic, legendary, mythic, relic, raid = 0, 0, 0, 0, 0
				for _, l in Evolution.Cost(id, stage) do
					if l.Id == "RaidTokens" then -- a currency in the relic's place
						expect(id == "S02" and stage == 2, "only the raid stage")
						relic += 1
						continue
					end
					local item = Inventory.Items[l.Id]
					expect(item ~= nil, l.Id .. " is an item")
					if item.Rarity == "Epic" and table.find(EvoMats.Pools.Epic, l.Id) then
						epic += 1
					elseif EvoMats.RaidRelics[id] and l.Id == EvoMats.RaidMats[EvoMats.RaidRelics[id]] then
						raid += 1
					elseif item.Rarity == "Legendary" and table.find(EvoMats.Pools.Legendary, l.Id) then
						legendary += 1
					elseif item.Rarity == "Mythic" and table.find(EvoMats.Pools.Mythic, l.Id) then
						mythic += 1
					elseif l.Id == "Relic" .. id then
						relic += 1
					end
				end
				local wantHeart = if info.rarity == "Legendary" then 0 else 1
				expect(
					epic == 1
						and legendary == (if info.rarity == "Legendary" then 2 else 3)
						and mythic == wantHeart
						and relic == 1
						and raid == (if table.find(Balance.RaidDice, id) then 1 else 0), -- the raid's own material
					id .. " stage " .. stage .. " shape"
				)
			end
		end
	end
end)

test("gold: every stage costs at least 15k; short gold spends nothing", function()
	local p = profileWith("L02", nil, itemsFor("L02", 1))
	p.Gold = 14999
	expectEq(select(2, Evolution.Evolve(p, "L02")), "NoGold", "short by one")
	expect(p.Gold == 14999 and p.Items.EssenceViolet ~= nil and p.Dice.L02.Evo == nil, "nothing spent")
	p.Gold = 15000
	expect(Evolution.Evolve(p, "L02") and p.Gold == 0, "paid")
	for _, stages in EvoMats.Gold do
		for _, n in stages do
			expect(n >= 15000, "at least 15k")
		end
	end
end)

test("who can evolve: Legendary and better only; the second stage only for the listed dice", function()
	for id, info in Dice.Types do
		local want = 0
		if
			info.rarity == "Legendary"
			or info.rarity == "Mythic"
			or info.rarity == "Exclusive"
			or info.rarity == "Secret"
		then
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

test("Evolve: any level, needs every line; one short line spends nothing", function()
	local cost = Evolution.Cost("L02", 1)
	local p = profileWith("L02", 1, itemsFor("L02", 1))
	expect(Evolution.Evolve(p, "L02") and p.Dice.L02.Evo == 1 and p.Dice.L02.Level == 1, "a level 1 die evolves")
	for i = 1, #cost do
		p = profileWith("L02", nil, itemsFor("L02", 1, i))
		expectEq(select(2, Evolution.Evolve(p, "L02")), "NoMaterials", "line " .. i .. " one short")
		expectEq(p.Dice.L02.Evo, nil, "a rejection changes nothing")
		for id, n in itemsFor("L02", 1, i) do
			expectEq(p.Items[id], n, id .. " untouched")
		end
	end
	p = profileWith("L02", nil, itemsFor("L02", 1))
	p.Items.EssenceViolet = (p.Items.EssenceViolet or 0) + 3 -- a spare stays
	expect(Evolution.Evolve(p, "L02"), "every line held")
	expectEq(p.Dice.L02.Evo, 1, "evolved")
	for _, l in cost do
		expectEq(p.Items[l.Id], if l.Id == "EssenceViolet" then 3 else nil, l.Id .. " spent")
	end
	expectEq(select(2, Evolution.Evolve(p, "L02")), "MaxEvolution", "L02 has one stage")
end)

test("Evolve: a second stage for M01 needs the first, and costs its own recipe", function()
	local items = itemsFor("M01", 1)
	for id, n in itemsFor("M01", 2) do
		items[id] = (items[id] or 0) + n
	end
	local p = profileWith("M01", nil, items)
	expect(Evolution.Evolve(p, "M01") and p.Dice.M01.Evo == 1, "stage 1")
	expect(Evolution.Evolve(p, "M01") and p.Dice.M01.Evo == 2, "stage 2")
	expectEq(select(2, Evolution.Evolve(p, "M01")), "MaxEvolution", "no third")
	for id in items do
		expectEq(p.Items[id], nil, id .. " spent")
	end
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
	expectEq(ProfileSchema.VERSION, 25, "version")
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

test("the raid stage spends Raid Tokens from the wallet, and old Hearts become tokens", function()
	local p = profileWith("S02", nil, itemsFor("S02", 2))
	p.Dice.S02.Evo = 1
	p.RaidTokens = 119
	expectEq(select(2, Evolution.Evolve(p, "S02")), "NoMaterials", "one short")
	expect(p.RaidTokens == 119 and p.Items.EssenceViolet ~= nil, "nothing spent")
	p.RaidTokens = 125
	expect(Evolution.Evolve(p, "S02"), "evolved")
	expect(p.RaidTokens == 5 and p.Dice.S02.Evo == 2, "120 spent")
	local old = ProfileSchema.Migrate({ Version = 24, RaidTokens = 5, Items = { EmperorHeart = 3 } })
	expect(old.RaidTokens == 35 and old.Items.EmperorHeart == nil, "10 tokens a Heart")
end)
