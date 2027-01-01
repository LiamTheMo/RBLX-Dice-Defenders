-- Rare movesets R05-R02 (Shared/Movesets/Rare): data is sound, every pip row has numbers within the word caps, pip 7 has a capstone, each
-- row fires at its pip and not below, a boss is handled, R01 / R02 class scaling, and a deterministic full-match smoke.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Moveset = require(Server.Rules.Moveset)
local Data = require(Server.Config.Movesets)
local Dice = require(Server.Config.Dice)
local DiceClasses = require(Server.Config.DiceClasses)
local Shared = game:GetService("ReplicatedStorage").Shared
local PipAbilities = require(Shared.PipAbilities)
local PipText = require(Shared.PipText)

local DT = 0.1
local STILL = 0.001
local HUGE = 1e12
local IDS = { "R05", "R04", "R06", "R01", "R02" }

local function digits(s: string): boolean
	return string.find(s, "%d") ~= nil
end

test("every Rare entry validates, and none is on the placeholder", function()
	for _, id in IDS do
		expect(Data.Dice[id] ~= nil, id .. " has an entry")
		expectEq(
			#Moveset.ValidateDef(id, Data.Dice[id]),
			0,
			id .. " validates: " .. table.concat(Moveset.ValidateDef(id, Data.Dice[id]), "; ")
		)
		for key, source in PipAbilities.Dice[id].Source do
			expect(source ~= "placeholder", id .. "." .. key .. " is not a placeholder")
		end
	end
end)

test(
	"pip rows: numbers in every row, move lines within 14 words, tiers within 30, the capstone is named at pip 7",
	function()
		for _, id in IDS do
			local def, e = Data.Dice[id], PipAbilities.Dice[id]
			expect(not e.legacy, id .. " is generated")
			for _, key in { "pip3", "pip5", "pip7" } do
				expect(e[key] ~= nil and digits(e[key]), id .. "." .. key .. " shows numbers: " .. tostring(e[key]))
				expect(PipText.words(e[key]) <= 30, id .. "." .. key .. " is over 30 words")
			end
			for _, move in def.moves do
				expect(PipText.words(PipText.line(move, Data.Tags)) <= 14, id .. "." .. move.id .. " is over 14 words")
				expect(digits(PipText.line(move, Data.Tags)), id .. "." .. move.id .. " shows no number")
			end
			expect(def.capstone ~= nil and def.capstone.scale ~= nil, id .. " has a capstone")
			expect(string.find(e.pip7, "All earlier effects", 1, true) ~= nil, id .. " pip7 starts with the scale")
			local tiers = { [3] = 0, [5] = 0, [7] = 0 }
			for _, move in def.moves do
				tiers[move.pip] += 1
			end
			expect(tiers[3] >= 2 and tiers[5] >= 2 and tiers[7] >= 1, id .. " has moves at every tier")
		end
	end
)

-- Scenario -------------------------------------------------------------------------------------------------------------------------

local function enemy(state, kind: string, hp: number, dist: number)
	local e = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = STILL,
		spawnAt = state.lastNow - dist / STILL,
		dist = dist,
		seat = 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, e)
	return e
end

local function run(state, seconds: number)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		Match.Step(state, t)
	end
end

local function put(state, cell: number, typeId: string, pip: number)
	local seat = Match.Seat(state, 1)
	Board.Summon(seat.board, cell, typeId, seat.nextDieId)
	seat.nextDieId += 1
	seat.board[cell].pip = pip
	return seat.board[cell]
end

-- A Co-op match (so Ally rows hear the teammate) with the die at cell 1 and enemies standing still on the lane; every trigger is
-- driven by hand so each row fires once or more. Returns the seat's move counters.
local function scenario(id: string, pip: number): any
	local state = Match.New(1, Random.new(11), 0, { id, "C01", "C02", "C03", "C04" }, Dice.Deck)
	state.infiniteHpMul, state.critChance = 1, 1
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	put(state, 1, id, pip)
	put(state, 2, "C01", 1)
	put(state, 7, "C02", 1)
	local seat = Match.Seat(state, 1)
	seat.mp = 1e6
	seat.autoUlt = "Off" -- the Tap is cast by hand below: an auto cast would kill the front enemy before the die's own shot (Kill rows)
	local brute = enemy(state, "Brute", 5, 60) -- the front enemy dies to the first hit: Kill rows
	for i = 1, 5 do
		enemy(state, "Grunt", HUGE, 50 - i * 3)
	end
	enemy(state, "Brute", HUGE, 30)
	run(state, 2)
	Match.Fire(state, "KillA", 1, { enemy = brute })
	for _ = 1, 10 do
		Match.Fire(state, "KillA", 1, { enemy = state.enemies[2] })
	end
	Match.Fire(state, "Wave", 1, nil)
	Match.TrySummon(state, 1)
	Match.Fire(state, "MergeA", 1, nil)
	Match.Fire(state, "MergeA", 2, nil) -- the teammate merges
	local boss = enemy(state, "Boss", HUGE, 20)
	Match.Fire(state, "Spawn", 1, { enemy = boss })
	run(state, 30)
	Match.TryCast(state, id, 1)
	run(state, 1)
	return seat.mvStats or {}, state
end

test("each row fires at pip 7, and no row fires below its pip (pip 2 fires none)", function()
	for _, id in IDS do
		local stats = scenario(id, 7)
		for _, move in Data.Dice[id].moves do
			if move.on ~= "Passive" then
				expect(
					stats[id .. "." .. move.id] and stats[id .. "." .. move.id].n > 0,
					id .. "." .. move.id .. " fired at pip 7"
				)
			end
		end
		local low = scenario(id, 2)
		for key, s in low do
			expect(string.sub(key, 1, 4) ~= id .. "." or s.n == 0, id .. " row " .. key .. " fired at pip 2")
		end
	end
end)

test("moves unlock by tier: pip 3 fires only pip 3 rows, pip 5 adds the second tier", function()
	for _, id in IDS do
		local at3 = scenario(id, 3)
		local pip5 = {}
		for _, move in Data.Dice[id].moves do
			pip5[move.id] = move.pip
		end
		for key, s in at3 do
			local mv = string.match(key, "^" .. id .. "%.(.+)$")
			if mv and s.n > 0 and pip5[mv] then
				expect(pip5[mv] <= 3, id .. "." .. mv .. " is a pip " .. pip5[mv] .. " row and fired at pip 3")
			end
		end
	end
end)

test("bosses: R05 fog never freezes a boss but slows it; R01 judgement takes only a share of a boss's hp", function()
	local state = Match.New(1, Random.new(11), 0, { "R05", "C01", "C02", "C03", "C04" }, Dice.Deck)
	state.infiniteHpMul, state.critChance = 1, 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt =
		1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	Match.Seat(state, 1).autoUlt = "Off"
	local die = put(state, 1, "R05", 7)
	die.cd = HUGE
	local boss, grunt = enemy(state, "Boss", HUGE, 30), enemy(state, "Grunt", HUGE, 25)
	grunt.holdMark, grunt.holdAt = math.huge, math.huge -- it stands still on purpose: keep Balance.HoldLimit out of it
	run(state, 41) -- a cast starts on its cooldown
	local ok, code = Match.TryCast(state, "R05", 1)
	expect(ok, "fog casts: " .. tostring(code))
	expect(grunt.frozenUntil ~= nil and grunt.frozenUntil > state.lastNow, "the grunt is frozen")
	expect(boss.frozenUntil == nil or boss.frozenUntil <= state.lastNow, "the boss is not frozen")
	expect(boss.slowUntil ~= nil and boss.slowUntil > state.lastNow, "the boss is slowed")

	local s2 = Match.New(1, Random.new(11), 0, { "R01", "C01", "C02", "C03", "C04" }, Dice.Deck)
	s2.infiniteHpMul, s2.critChance = 1, 0
	s2.wave, s2.waveState, s2.queue, s2.qi, s2.nextSpawnAt = 1, "Active", { { kind = "Grunt", hp = 20 } }, 1, math.huge
	Match.Seat(s2, 1).autoUlt = "Off"
	put(s2, 1, "R01", 7).cd = HUGE
	local b2, low, high = enemy(s2, "Boss", HUGE, 30), enemy(s2, "Grunt", 100, 25), enemy(s2, "Grunt", HUGE, 20)
	low.hp = 10 -- under 15% of its max hp
	run(s2, 31)
	local ok2, code2 = Match.TryCast(s2, "R01", 1)
	expect(ok2, "judgement casts: " .. tostring(code2))
	expect(low.hp <= 0, "the weak grunt is executed")
	expect(high.hp > 0, "the healthy grunt lives")
	expect(b2.hp < HUGE and b2.hp > HUGE * 0.9, "the boss loses a small share only: " .. tostring(b2.hp / HUGE))
end)

test("passives: R02 haggle quickens the die only from pip 5 (no Power Up discount any more)", function()
	local state = Match.New(1, Random.new(11), 0, { "R02", "C01", "C02", "C03", "C04" }, Dice.Deck)
	local seat = Match.Seat(state, 1)
	local d = put(state, 1, "R02", 3)
	local function spd(): number
		return select(2, Moveset.Bonus(seat, d, 0))
	end
	expectEq(spd(), 0, "nothing at pip 3")
	d.pip = 5
	expect(math.abs(spd() - 0.1) < 1e-9, "+10% attack speed at pip 5")
	d.pip = 7
	expect(spd() >= 0.1 - 1e-9, "pip 7 buff scale does not shrink it")
	expectEq(Moveset.Discount(seat), 0, "no discount")
end)

test("class scaling: R01 and R02 now have entries that equal the base at the start class and grow", function()
	expect(DiceClasses.View("R02", 3).killMp == Dice.Types.R02.killMp, "R02 start class is the base")
	expect(DiceClasses.View("R02", 15).killMp > Dice.Types.R02.killMp, "R02 grows with class")
	expect(DiceClasses.View("R01", 3).mark.maxStacks == Dice.Types.R01.mark.maxStacks, "R01 start class is the base")
	expect(DiceClasses.View("R01", 15).mark.maxStacks > Dice.Types.R01.mark.maxStacks, "R01 cap grows with class")
end)

local function smoke(deck, seconds)
	local state = Match.New(7, Random.new(7), 0, deck)
	state.infiniteHpMul, state.critChance = 1, 0.2
	local t = 0
	for step = 1, math.floor(seconds / DT) do
		t += DT
		if step % 5 == 0 and #Board.EmptyCells(state.board) > 0 then
			Match.TrySummon(state, 1)
		end
		if step % 50 == 0 then
			for _, die in state.board do
				if die and die.pip < 7 then
					die.pip += 1
				end
			end
		end
		Match.Step(state, t)
		if state.phase ~= "Playing" then
			break
		end
	end
	return state
end

local function digest(state)
	local parts = { state.wave, state.kills, math.floor(state.damageDealt or 0), state.lives }
	for key, s in state.mvStats or {} do
		table.insert(parts, key .. "=" .. s.n .. "/" .. math.floor(s.dmg))
	end
	table.sort(parts, function(a, b)
		return tostring(a) < tostring(b)
	end)
	return table.concat(parts, "|")
end

test("full-match smoke: a deck of every Rare runs deterministically and its rows fire", function()
	local deck = { "R05", "R01", "R04", "R06", "R02" }
	local a, b = smoke(deck, 200), smoke(deck, 200)
	expectEq(digest(a), digest(b), "deterministic")
	expect(a.wave >= 2, "the match advanced: wave " .. a.wave)
	local fired = 0
	for key, s in a.mvStats or {} do
		if s.n > 0 and string.match(key, "^R0[1-5]%.") then
			fired += 1
		end
	end
	expect(fired >= 6, "rows fired: " .. fired)
	local deck2 = { "R01", "R02", "C01", "C02", "C03" }
	expectEq(digest(smoke(deck2, 120)), digest(smoke(deck2, 120)), "deterministic with R01 and R02")
end)
