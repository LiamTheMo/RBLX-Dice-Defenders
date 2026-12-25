-- The boss-die drop (Match bossDropByWave, flag Special on the enemy record): only World 1's Crimson Knight (ability variant CourtJester) drops the Secret S04.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Quests = require(Server.Rules.Quests)
local Dice = require(Server.Config.Dice)

-- spawn the boss of `wave` on `state`; returns the S record of the boss, or nil
local function spawnBoss(state, wave, variant)
	state.phase, state.waveState = "Playing", "Active"
	state.wave, state.queue, state.qi, state.nextSpawnAt = wave, { { kind = "Boss", hp = 100 } }, 1, state.lastNow
	state.nextBossVariant, state.enemies, state.out.S = variant or "CursedKing", {}, {}
	Match.Step(state, state.lastNow + 0.1)
	return state.out.S[1]
end

test("only the Crimson Knight rolls a boss die: the other bosses never flag a drop, even on a winning roll", function()
	local rng = Quests.Rng
	Quests.Rng = {
		NextNumber = function()
			return 0 -- every roll would win
		end,
	}
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	local rec = spawnBoss(state, 60)
	Quests.Rng = rng
	expectEq(rec and rec.Special, false, "the boss is not flagged")
	expectEq(state.bossDropByWave[60][1], false, "nothing stored to pay")
	expectEq(Quests.BossDieDrop(60, "CursedKing"), nil, "no die for the Cursed King")
end)

local function winning()
	local keep = Quests.Rng
	Quests.Rng = {
		NextNumber = function()
			return 0
		end,
	}
	return keep
end

test("S04 Sanguine: the Crimson Knight (variant CourtJester) flags and stores the drop on a winning roll", function()
	local keep = winning()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	local rec = spawnBoss(state, 60, "CourtJester")
	Quests.Rng = keep
	expectEq(rec and rec.Special, true, "flagged")
	expectEq(state.bossDropByWave[60][1], "S04", "S04 is the seat's drop") -- the drop id comes from Balance.BossDice
end)

test("S04 Sanguine: never from Hard worlds, never from a stage run, and a losing roll drops nothing", function()
	local keep = winning()
	local hard = Match.New(1, Random.new(11), 0, Dice.Deck, nil, nil, nil, nil, nil, nil, nil, 2)
	expectEq((spawnBoss(hard, 60, "CourtJester") or {}).Special, false, "World 2 rolls no boss dice")
	local stage = Match.New(1, Random.new(11), 0, Dice.Deck)
	stage.stage = true
	expectEq((spawnBoss(stage, 60, "CourtJester") or {}).Special, false, "stages roll no boss dice")
	Quests.Rng = {
		NextNumber = function()
			return 0.999
		end,
	}
	expectEq(Quests.BossDieDrop(100, "CourtJester"), nil, "a roll above the 1% cap loses")
	Quests.Rng = keep
end)

test("S04 chance rises 0.025 points a wave and caps at 1% on wave 40", function()
	local keep = Quests.Rng
	local roll = 0
	Quests.Rng = {
		NextNumber = function()
			return roll / 100
		end,
	}
	for _, case in
		{
			{ 1, 0.024, true },
			{ 1, 0.026, false },
			{ 20, 0.499, true },
			{ 20, 0.501, false },
			{ 40, 0.999, true },
			{ 150, 1.001, false },
		}
	do
		roll = case[2]
		expectEq(Quests.BossDieDrop(case[1], "CourtJester") ~= nil, case[3], "wave " .. case[1])
	end
	Quests.Rng = keep
end)

test("S04 Sanguine is boss-only: in no roll pool, never featured, never in a Shop random pool", function()
	local Roll = require(Server.Config.Roll)
	local Shop = require(Server.Rules.Shop)
	for _, pool in Roll.Pools do
		for _, row in pool.Dice do
			expect(row.Id ~= "S04", "roll pool " .. pool.Id)
		end
		for slot = 0, 60 do
			expect(not table.find(Roll.FeaturedAt(pool, slot * Roll.FeaturedPeriod), "S04"), "featured")
		end
	end
	expect(not table.find(Shop.RandomPool("Secret"), "S04"), "shop random Secret pool")
	expect(
		Dice.Types.S04 ~= nil and Dice.Types.S04.rarity == "Secret",
		"S04 is still a released Secret die (admin can grant it)"
	)
end)
