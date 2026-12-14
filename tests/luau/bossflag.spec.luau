-- The boss-die drop is rolled per seat at boss spawn (Match bossDropByWave[wave][seat]) and flagged on that seat's enemy record (Special).

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Quests = require(Server.Rules.Quests)
local Dice = require(Server.Config.Dice)

-- spawn the boss of `wave` on `state`; returns the S record of the boss, or nil
local function spawnBoss(state, wave)
	state.phase, state.waveState = "Playing", "Active"
	state.wave, state.queue, state.qi, state.nextSpawnAt = wave, { { kind = "Boss", hp = 100 } }, 1, state.lastNow
	state.nextBossVariant, state.enemies, state.out.S = "CursedKing", {}, {}
	Match.Step(state, state.lastNow + 0.1)
	return state.out.S[1]
end

test("a boss spawn rolls the drop once and flags the record; never in a Duel", function()
	local rng = Quests.Rng
	local function withRoll(roll, run)
		Quests.Rng = {
			NextNumber = function()
				return roll
			end,
		}
		local result = run()
		Quests.Rng = rng
		return result
	end
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	local rec = withRoll(0, function()
		return spawnBoss(state, 60)
	end)
	expectEq(rec and rec.Special, true, "a winning roll flags the boss")
	expectEq(state.bossDropByWave[60][1], "M03", "and stores the die")
	rec = withRoll(0.5, function()
		return spawnBoss(state, 61)
	end)
	expectEq(rec and rec.Special, false, "a losing roll does not")
	expectEq(state.bossDropByWave[61][1], false, "nothing stored to pay")
	rec = withRoll(0, function()
		return spawnBoss(state, 50)
	end)
	expectEq(rec and rec.Special, true, "wave 50: possible too (flat 0.1%)")
	rec = withRoll(0.5, function()
		return spawnBoss(state, 14)
	end)
	expectEq(rec and rec.Special, false, "an early boss that loses the roll")
	local duel = Match.NewDuel(1, Random.new(11), 0, Dice.Deck, Dice.Deck)
	withRoll(0, function()
		duel.phase, duel.waveState, duel.wave, duel.queue, duel.qi, duel.waveStartAt =
			"Playing", "Active", 60, {}, 1, -1000
		duel.bossSpawned = false
		Match.Step(duel, 0.1)
	end)
	expectEq(duel.bossSpawned, true, "the Duel boss did spawn")
	expectEq(next(duel.bossDropByWave), nil, "Duel never rolls")
end)

test("boss spawns drop at the configured odds and the flag equals the stored drop", function()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	local flagged, draws = 0, 20000
	for _ = 1, draws do
		state.bossDropByWave = {}
		local rec = spawnBoss(state, 200) -- capped at 1%
		expectEq(rec.Special, state.bossDropByWave[200][1] ~= false, "flag equals the stored result")
		if rec.Special then
			flagged += 1
		end
	end
	expect(flagged > 120 and flagged < 280, "about 1% of 20000 draws, got " .. flagged)
end)

test(
	"co-op: each seat's boss rolls on its own; only the winning seat's record is flagged; a breach voids the drop",
	function()
		local rng = Quests.Rng
		local function coop(rolls)
			local i = 0
			Quests.Rng = {
				NextNumber = function()
					i += 1
					return rolls[i]
				end,
			}
			local state = Match.New(1, Random.new(11), 0, Dice.Deck, Dice.Deck)
			state.phase, state.waveState = "Playing", "Active"
			state.wave, state.queue, state.qi, state.nextSpawnAt = 60, { { kind = "Boss", hp = 100 } }, 1, 0
			state.nextBossVariant, state.enemies, state.out.S = "CursedKing", {}, {}
			Match.Step(state, state.lastNow + 0.1)
			Quests.Rng = rng
			return state
		end
		local state = coop({ 0, 0.5 }) -- seat 1 wins, seat 2 loses
		expectEq(#state.out.S, 2, "one boss per seat")
		expectEq(state.out.S[1].Seat, 1, "seat 1 record")
		expectEq(state.out.S[1].Special, true, "seat 1 flagged")
		expectEq(state.out.S[2].Special, false, "seat 2 not flagged")
		expectEq(state.bossDropByWave[60][1], "M03", "seat 1 stored")
		expectEq(state.bossDropByWave[60][2], false, "seat 2 nothing")
		state = coop({ 0.5, 0 }) -- the other way round
		expectEq(state.out.S[1].Special, false, "seat 1 not flagged")
		expectEq(state.out.S[2].Special, true, "seat 2 flagged")
		expectEq(state.bossDropByWave[60][2], "M03", "seat 2 stored")
		state = coop({ 0, 0 })
		for _, enemy in state.enemies do
			if enemy.seat == 1 then
				enemy.spawnAt = -1e6 -- breaches on the next step
			end
		end
		Match.Step(state, state.lastNow + 0.1)
		expectEq(state.bossDropByWave[60][1], false, "a breaching boss drops nothing")
		expectEq(state.bossDropByWave[60][2], "M03", "the other seat is untouched")
	end
)
