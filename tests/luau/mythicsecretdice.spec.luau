-- Rules/NewDice/MythicSecret: M02 Eclipse (timed damage window) and S02 Doomsday (percent-of-current-hp strike).
-- Server only: no remote or client input is involved.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Dice = require(Server.Config.Dice)
local DiceClasses = require(Server.Config.DiceClasses)
local Enemies = require(Server.Config.Enemies)
local MythicSecret = require(Server.Rules.NewDice).MythicSecret

local DT = 0.1

local function newState()
	local state = Match.New(1, Random.new(11), 0, Dice.Deck)
	state.critChance = 0
	return state
end

local function place(state, cell, typeId)
	Board.Summon(state.board, cell, typeId, state.nextDieId)
	state.nextDieId += 1
	state.board[cell].pip = 1
	state.board[cell].cd = state.lastNow
end

local function openWave(state)
	state.wave = 1
	state.waveState = "Active"
	state.queue = { { kind = "Grunt", hp = 20 } }
	state.qi = 1
	state.nextSpawnAt = math.huge
end

local function addEnemy(state, kind, hp) -- parked at 40 studs (crawls) so a long run never breaches
	local speed = 0.01
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = speed,
		spawnAt = state.lastNow - 40 / speed,
		dist = 40,
		seat = 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

local function runFor(state, seconds)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / DT + 0.5) do
		t += DT
		Match.Step(state, t)
	end
end

local function markers(state, field)
	local list = {}
	for _, rec in state.out.F do
		if rec[field] ~= nil then
			table.insert(list, rec)
		end
	end
	return list
end

local function boost(state, kind)
	local extra = {}
	local dmg = MythicSecret.Amount(nil, state, nil, nil, { kind = kind, seat = 1 }, 100, extra)
	return dmg, extra.Ecl
end

test("released ids are drawable data (Display, class rows, loader)", function()
	for _, id in { "M02", "S02" } do
		expect(Dice.Types[id] ~= nil and Dice.Pending[id] == nil, id .. " released")
		expectEq(DiceClasses.View(id, 1).base, Dice.Types[id].base, id .. " class 1 is the plain entry")
		expect(#DiceClasses.Stats(id, 8) > 0, id .. " bag stats")
	end
	expectEq(DiceClasses.View("M02", 9).eclipse.bonus, 0.5, "Eclipse starts at +50%")
	expectEq(DiceClasses.View("S02", 11).doom.pct, 0.10, "Doomsday starts at 10%")
end)

test("Eclipse: first window after 15 s, 0.4 s telegraph, 5.0 s window, then a 15 s cycle", function()
	local state = newState()
	openWave(state)
	place(state, 5, "M02")
	runFor(state, 15.0)
	expectEq(#markers(state, "Ec0"), 0, "nothing before the first cycle")
	runFor(state, 0.2) -- the die's first Timers call is the first step (0.1), so the cycle starts at 15.1
	local first = markers(state, "Ec0")[1]
	expect(first ~= nil and first.Id == 0 and first.Damage == 0 and first.Type == "M02", "marker record")
	expectNear(first.Ec0, 15, 0.2, "cycle starts 15 s after the summon")
	expectNear(first.EcOn - first.Ec0, 0.4, 1e-6, "telegraph 0.4 s")
	expectNear(first.EcOff - first.EcOn, 5.0, 1e-6, "window 5.0 s")
	expectEq(boost(state, "Grunt"), 100, "telegraph: no bonus yet")
	runFor(state, 0.5)
	local dmg, flagged = boost(state, "Grunt")
	expect(dmg == 150 and flagged == true, "+50% inside the window, flagged")
	expectEq(boost(state, "Boss"), 125, "+25% on bosses")
	expectEq(boost(state, "Brute"), 150, "a Brute is a normal enemy")
	runFor(state, 5.0)
	expectEq(boost(state, "Grunt"), 100, "closed at 5.4 s")
	runFor(state, 9.7)
	expectEq(#markers(state, "Ec0"), 2, "second cycle starts 15 s after the first")
	expectNear(markers(state, "Ec0")[2].Ec0 - first.Ec0, 15, 0.11, "15 s cycle")
end)

test("Eclipse windows never stack (union, strongest wins) and a sold die ends its window", function()
	local state = newState()
	openWave(state)
	place(state, 5, "M02")
	place(state, 6, "M02")
	runFor(state, 15.9)
	expectEq(#markers(state, "Ec0"), 2, "each die keeps its own cycle")
	expectEq(boost(state, "Grunt"), 150, "two Eclipses: still +50%")
	expectEq(boost(state, "Boss"), 125, "two Eclipses: still +25% on bosses")
	state.board[5] = nil
	expectEq(boost(state, "Grunt"), 150, "one left: still open")
	state.board[6] = nil
	expectEq(boost(state, "Grunt"), 100, "sold: the window is gone")
end)

test("Eclipse boosts real shots only inside the window and flags them", function()
	local state = newState()
	openWave(state)
	place(state, 5, "M02")
	addEnemy(state, "Grunt", 1e12)
	runFor(state, 14.0)
	local plain
	for _, rec in state.out.F do
		if rec.Type == "M02" and rec.Damage > 0 then
			plain = rec.Damage
		end
	end
	expect(plain ~= nil and #markers(state, "Ecl") == 0, "unboosted shots before the window")
	runFor(state, 3.0)
	local hit = markers(state, "Ecl")[1]
	expect(hit ~= nil, "a boosted shot exists")
	expectEq(hit.Damage, math.floor(plain * 1.5 + 1e-9), "x1.5 of the plain shot")
end)

test("Eclipse in a Duel only boosts the owner's lane", function()
	local state = newState()
	state.mode = "Duel"
	state.partner = { board = Board.New() }
	place(state, 5, "M02")
	state.board[5].eclOn, state.board[5].eclOff, state.board[5].eclBonus, state.board[5].eclBoss = 0, 99, 0.5, 0.25
	expectEq(MythicSecret.Amount(nil, state, nil, nil, { kind = "Grunt", seat = 1 }, 100, {}), 150, "own lane")
	expectEq(MythicSecret.Amount(nil, state, nil, nil, { kind = "Grunt", seat = 2 }, 100, {}), 100, "other lane")
end)

local function doomState(count)
	local state = { enemies = {}, board = {}, out = { F = {} }, mode = "Solo", playerCount = 1 }
	local dice = {}
	for i = 1, count do
		dice[i] = { type = "S02" }
		state.board[i] = dice[i]
	end
	local env = {
		damage = function(_, enemy, amount)
			enemy.hp -= amount
		end,
	}
	return state, dice, env
end

local function enemy(state, kind, hp)
	local e = { kind = kind, hp = hp, maxHp = hp }
	table.insert(state.enemies, e)
	return e
end

local function allReach()
	return true
end

test("Doomsday strikes every 30 s for 10% of CURRENT hp (bosses 2.5%), never lethal, never zero", function()
	local state, dice, env = doomState(1)
	local ab = Dice.Types.S02
	local grunt, brute, boss = enemy(state, "Grunt", 1000), enemy(state, "Brute", 1000), enemy(state, "Boss", 1000)
	local five, one = enemy(state, "Grunt", 5), enemy(state, "Grunt", 1)
	MythicSecret.Timers(env, state, dice[1], ab, 0, allReach)
	local init = state.out.F[1]
	expect(init.Dm == 30 and init.Ds == nil and init.Damage == 0 and init.Id == 0, "countdown marker: strike at 30")
	MythicSecret.Timers(env, state, dice[1], ab, 29.9, allReach)
	expectEq(grunt.hp, 1000, "not before 30 s")
	MythicSecret.Timers(env, state, dice[1], ab, 30, allReach)
	expectEq(grunt.hp, 900, "10% of current")
	expectEq(brute.hp, 900, "Brutes take the full 10%")
	expectEq(boss.hp, 975, "boss 2.5%")
	expectEq(five.hp, 4, "floor 1 hp chunk, not lethal")
	expectEq(one.hp, 1, "1 hp is left alone")
	local strike = state.out.F[#state.out.F]
	expect(strike.Dm == 60 and strike.Ds == 4, "strike marker: next strike at 60, 4 victims")
	expect(type(strike.Dv) == "table", "Dv rides the strike marker")
	MythicSecret.Timers(env, state, dice[1], ab, 30.05, allReach)
	expectEq(grunt.hp, 900, "stamped once")
	MythicSecret.Timers(env, state, dice[1], ab, 60, allReach)
	expectEq(grunt.hp, 810, "second strike: 10% of the lower hp")
end)

test("Doomsday: at most 3 chunks per enemy per second across dice; unreachable enemies are skipped", function()
	local state, dice, env = doomState(4)
	local ab = Dice.Types.S02
	local grunt = enemy(state, "Grunt", 1000)
	local far = enemy(state, "Grunt", 1000)
	local function reach(e)
		return e ~= far
	end
	for _, die in dice do
		MythicSecret.Timers(env, state, die, ab, 0, reach)
		MythicSecret.Timers(env, state, die, ab, 30, reach)
	end
	expectEq(grunt.hp, 729, "three chunks (x0.9 each), the fourth Doomsday is capped")
	expectEq(far.hp, 1000, "out of reach")
end)

test("Doomsday in a match: stamps one strike on the 30 s mark and the enemy loses about a tenth", function()
	local state = newState()
	openWave(state)
	place(state, 5, "S02")
	local e = addEnemy(state, "Boss", 1e12)
	runFor(state, 29.5)
	expectEq(#markers(state, "Ds"), 0, "no strike yet")
	local before = e.hp
	runFor(state, 0.7)
	local strike = markers(state, "Ds")[1]
	expect(strike ~= nil and strike.Ds == 1 and strike.Type == "S02", "one strike marker")
	expect(strike.Dv ~= nil and #strike.Dv == 1, "Dv names the one victim")
	expectNear((before - e.hp) / before, 0.025, 0.002, "boss chunk 2.5% (plus its own shots)")
end)

test("Merge ends Eclipse and Doomsday state; the new die never boosts or strikes", function()
	local state = newState()
	place(state, 5, "M02")
	place(state, 6, "M02")
	local e = state.board[5]
	e.eclNext, e.eclOn, e.eclOff, e.eclBonus, e.eclBoss = 1, 0, 1e9, 0.5, 0.2
	local die = (function()
		place(state, 7, "S02")
		place(state, 8, "S02")
		state.board[7].doomAt = 123
		Board.Merge(state.board, 8, 7, "C01")
		return state.board[7]
	end)()
	expect(die.doomAt == nil, "doomAt cleared")
	Board.Merge(state.board, 6, 5, "C01")
	e = state.board[5]
	expect(
		e.eclNext == nil and e.eclOn == nil and e.eclOff == nil and e.eclBonus == nil and e.eclBoss == nil,
		"eclipse cleared"
	)
	local extra = {}
	expectEq(MythicSecret.Amount(nil, state, e, {}, { kind = "Grunt" }, 100, extra), 100, "no boost")
	-- a type-gated window left by other means is ignored as well
	e.eclOn, e.eclOff, e.eclBonus, e.eclBoss = 0, 1e9, 0.5, 0.2
	expectEq(MythicSecret.Amount(nil, state, e, {}, { kind = "Grunt" }, 100, extra), 100, "type-gated")
end)

test("Doomsday strikes once after a long lock, then waits a full period", function()
	local state = newState()
	place(state, 5, "S02")
	local die = state.board[5]
	local now = state.lastNow
	local every = Dice.Types.S02.doom.every
	die.doomAt = now - 3 * every
	MythicSecret.Timers({ damage = function() end }, state, die, Dice.Types.S02, now, function()
		return false
	end)
	expectEq(die.doomAt, now + every, "rearmed to now + every")
end)
