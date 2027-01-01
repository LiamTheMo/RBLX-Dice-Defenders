-- @release XC10 XC11
-- New Common dice (Rules/NewDice/Commons): C14 Anvil, C15 Wager, XC10 Shackle, XC11 Blast; effects, numbers, Brute/Boss rules,
-- the root timer and a die removed mid-effect. Server only: no remote or client input is involved.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Dice = require(Server.Config.Dice)
local DiceClasses = require(Server.Config.DiceClasses)
local Enemies = require(Server.Config.Enemies)
local Commons = require(Server.Rules.NewDice).Commons

local DT = 0.1

local function newState(rng)
	return Match.New(1, rng or Random.new(11), 0, Dice.Deck)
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

local function addEnemy(state, kind, hp, dist)
	local speed = Enemies.Kinds[kind].speed
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = speed,
		spawnAt = state.lastNow - dist / speed,
		dist = dist,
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

local function always() -- an rng whose every roll is 0: every chance succeeds
	return {
		NextNumber = function()
			return 0
		end,
		NextInteger = function(_, a)
			return a
		end,
	}
end

local function lastF(state)
	return state.out.F[#state.out.F]
end

test("released ids moved from Pending to Types and are drawable data (Display, class rows)", function()
	for _, id in { "C14", "C15", "XC10", "XC11" } do
		expect(Dice.Types[id] ~= nil and Dice.Pending[id] == nil, id .. " released")
		expectEq(DiceClasses.View(id, 1).base, Dice.Types[id].base, id .. " class 1 is the plain entry")
		expect(#DiceClasses.Stats(id, 8) > 0, id .. " bag stats")
	end
end)

test("Anvil deals x1.6 to Brutes and Bosses, plain damage to Grunts, and flags Hv", function()
	local state = newState()
	openWave(state)
	place(state, 5, "C14")
	local grunt = addEnemy(state, "Grunt", 1e6, 40)
	runFor(state, 0.1)
	expectEq(grunt.maxHp - grunt.hp, 273, "grunt takes the base")
	expectEq(lastF(state).Hv, nil, "no flag on a grunt")
	for _, kind in { "Brute", "Boss" } do
		local s = newState()
		openWave(s)
		place(s, 5, "C14")
		local e = addEnemy(s, kind, 1e6, 40)
		runFor(s, 0.1)
		expectEq(e.maxHp - e.hp, math.floor(273 * 1.6), kind .. " takes x1.6")
		expectEq(lastF(s).Hv, true, kind .. " Hv flag")
	end
end)

test("Wager rolls 40%..260% of the damage, mean 100%, Wg bucket 1..6, deterministic per seed", function()
	local state = newState()
	local ab = Dice.Types.C15
	local sum, lo, hi, n, buckets = 0, math.huge, 0, 20000, {}
	for _ = 1, n do
		local extra = {}
		local dmg = Commons.Amount(nil, state, nil, ab, { kind = "Grunt" }, 1000, extra)
		sum, lo, hi = sum + dmg, math.min(lo, dmg), math.max(hi, dmg)
		buckets[extra.Wg] = (buckets[extra.Wg] or 0) + 1
	end
	expectNear(sum / n / 1000, 1.0, 0.03, "mean multiplier")
	expect(lo >= 400 and hi <= 2600, "range 40%..260%")
	for b = 1, 6 do
		expect(buckets[b] ~= nil and b >= 1, "bucket " .. b)
	end
	expect(buckets[1] > buckets[6], "skewed low")
	local a, b = newState(Random.new(5)), newState(Random.new(5))
	expectEq(
		Commons.Amount(nil, a, nil, ab, { kind = "Grunt" }, 1000, {}),
		Commons.Amount(nil, b, nil, ab, { kind = "Grunt" }, 1000, {}),
		"same seed, same roll"
	)
	-- in a match: every shot lands inside the range and carries Wg; Brutes and Bosses roll the same
	local s = newState()
	openWave(s)
	place(s, 5, "C15")
	local boss = addEnemy(s, "Boss", 1e9, 40)
	runFor(s, 0.1)
	local dmg = boss.maxHp - boss.hp
	expect(dmg >= 60 and dmg <= 390, "boss hit inside 40%..260% of 150")
	expect(lastF(s).Wg ~= nil and lastF(s).Damage == dmg, "Wg and Damage on the record")
end)

test("Shackle roots a Grunt or Runner for 1.5 s once per enemy; Brutes and Bosses are immune", function()
	local state = newState(always())
	openWave(state)
	place(state, 5, "XC10")
	local grunt = addEnemy(state, "Grunt", 1e9, 40)
	runFor(state, 0.1)
	expect(grunt.rooted and grunt.frozen, "rooted")
	expectNear(grunt.frozenUntil - state.lastNow, 1.4, 0.11, "1.5 s from the hit")
	expect(grunt.speed < 0.01, "held still")
	expect(lastF(state).Rt == grunt.frozenUntil, "Rt on the record")
	runFor(state, 1.6)
	expectEq(grunt.frozen, nil, "released on the enemy's own clock")
	expect(grunt.speed > 1, "moves again")
	runFor(state, 2) -- 100% chance rng, but never a second root
	expectEq(grunt.frozen, nil, "once per enemy ever")
	for _, kind in { "Brute", "Boss" } do
		local s = newState(always())
		openWave(s)
		place(s, 5, "XC10")
		local e = addEnemy(s, kind, 1e9, 40)
		runFor(s, 0.5)
		expect(not e.rooted and e.frozen == nil, kind .. " immune")
	end
end)

test("Shackle: a die sold mid-root does not strand the root, and chance 0 never roots", function()
	local state = newState(always())
	openWave(state)
	place(state, 5, "XC10")
	local grunt = addEnemy(state, "Runner", 1e9, 40)
	runFor(state, 0.1)
	expect(grunt.frozen, "rooted")
	state.board[5] = nil -- sold or merged away
	runFor(state, 1.6)
	expectEq(grunt.frozen, nil, "still released")
	local never = {
		NextNumber = function()
			return 0.99
		end,
		NextInteger = function(_, a)
			return a
		end,
	}
	local s = newState(never)
	openWave(s)
	place(s, 5, "XC10")
	local e = addEnemy(s, "Grunt", 1e9, 40)
	runFor(s, 2)
	expect(not e.rooted, "8% chance not met")
end)

test("Blast splashes 50% to others within 8 studs of the target (max 8), full damage to the target", function()
	local state = newState()
	openWave(state)
	place(state, 5, "XC11")
	local front = addEnemy(state, "Brute", 1e6, 60)
	local near1 = addEnemy(state, "Brute", 1e6, 55)
	local edge = addEnemy(state, "Brute", 1e6, 52)
	local far = addEnemy(state, "Brute", 1e6, 51.9)
	runFor(state, 0.1)
	expectEq(front.maxHp - front.hp, 145, "target full")
	expectEq(near1.maxHp - near1.hp, 72, "splash 50% floored")
	expectEq(edge.maxHp - edge.hp, 72, "exactly 8 studs away is inside")
	expectEq(far.maxHp - far.hp, 0, "outside the radius")
	local f = lastF(state)
	expect(f.Sp == 2 and #f.SpIds == 2, "Sp and SpIds")
	local s = newState()
	openWave(s)
	place(s, 5, "XC11")
	local list = { addEnemy(s, "Brute", 1e6, 60) }
	for i = 1, 10 do
		list[#list + 1] = addEnemy(s, "Brute", 1e6, 60 - i * 0.5)
	end
	runFor(s, 0.1)
	local hit = 0
	for i = 2, #list do
		if list[i].hp < list[i].maxHp then
			hit += 1
		end
	end
	expectEq(hit, 8, "at most 8 victims")
	expectEq(lastF(s).Sp, 8, "Sp capped")
end)

test("Blast splash does not trigger on-hit effects and a dead target still splashes", function()
	local state = newState(always())
	openWave(state)
	place(state, 5, "XC11")
	local front = addEnemy(state, "Grunt", 10, 60)
	local other = addEnemy(state, "Grunt", 1e6, 58)
	runFor(state, 0.1)
	expect(front.hp <= 0, "target died")
	expectEq(other.maxHp - other.hp, 72, "still splashed")
	expect(not other.rooted, "no Shackle effect from the splash")
end)

test("Anvil Hv is set only by C14, not by another die with vsKind", function()
	local state = newState()
	local ab = Dice.Types.C14
	local extra = {}
	Commons.Amount(nil, state, { type = "C01" }, ab, { kind = "Brute" }, 100, extra)
	expectEq(extra.Hv, nil, "other die")
	Commons.Amount(nil, state, { type = "C14" }, ab, { kind = "Brute" }, 100, extra)
	expectEq(extra.Hv, true, "C14")
end)
