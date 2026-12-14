-- Weapon statuses on enemies (Match.ApplyWeaponEffect): Wounded multiplies damage, Bleed ticks % of current hp through
-- damage(), Slow is its own field (boss half strength); re-hits refresh and never stack; all expire on the sim clock.

local Server = game:GetService("ServerScriptService").Server
local Match = require(Server.Rules.Match)
local Dice = require(Server.Config.Dice)
local Inventory = require(Server.Config.Inventory)

local DT = 0.05

local function newState()
	local state = Match.New(1, Random.new(4), 0, Dice.Deck)
	state.wave, state.waveState = 1, "Active"
	state.queue, state.qi, state.nextSpawnAt = { { kind = "Grunt", hp = 20 } }, 1, math.huge
	state.lives = 1e9
	return state
end

local function add(state, kind: string, hp: number, speed: number)
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = speed,
		spawnAt = state.lastNow,
		dist = 0,
		seat = 1,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

local function run(state, seconds: number)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		Match.Step(state, state.lastNow + DT)
	end
end

local bat, icicle = Inventory.Weapons.WoodenBat.Effects, Inventory.Weapons.Icicle.Effects

test("slow: own field, refresh not stack, boss half strength, expires", function()
	local state = newState()
	local grunt, boss = add(state, "Grunt", 1e9, 4), add(state, "Boss", 1e9, 3)
	Match.ApplyWeaponEffect(state, grunt, icicle, state.lastNow)
	Match.ApplyWeaponEffect(state, boss, icicle, state.lastNow)
	expectEq(math.floor(grunt.speed * 1000 + 0.5), 3600, "grunt -10%")
	expectEq(math.floor(boss.speed * 1000 + 0.5), 2850, "boss -5%")
	run(state, 5)
	Match.ApplyWeaponEffect(state, grunt, icicle, state.lastNow) -- refresh
	expectEq(math.floor(grunt.speed * 1000 + 0.5), 3600, "no stacking")
	run(state, 9) -- 14 s: the first would have ended at 10, the refresh runs to 15
	expect(grunt.wkSlow ~= nil, "refresh kept it")
	run(state, 2)
	expect(grunt.wkSlow == nil and grunt.wkSlowAt == nil, "expired")
	expectEq(math.floor(grunt.speed * 1000 + 0.5), 4000, "speed restored")
	expect(boss.baseSpeed == nil, "boss modifier cleared")
end)

test("slow stays apart from the dice slow", function()
	local state = newState()
	local e = add(state, "Grunt", 1e9, 4)
	e.slowMul, e.slowUntil = 0.5, state.lastNow + 100
	Match.ApplyWeaponEffect(state, e, icicle, state.lastNow)
	expectEq(math.floor(e.speed * 1000 + 0.5), 1800, "0.5 x 0.9")
end)

test("bleed: percent of current hp per second through damage, refresh, expiry, kill pays", function()
	local state = newState()
	local e = add(state, "Brute", 10000, 0.0001)
	Match.ApplyWeaponEffect(state, e, { Bleed = { Duration = 4, HpPctPerSec = 0.5 } }, state.lastNow, 1)
	run(state, 2)
	expect(e.hp < 9910 and e.hp > 9880, "about 1% in 2 s, got " .. e.hp)
	expect(state.damageDealt > 90, "credited to the seat")
	run(state, 3)
	expect(e.bleed == nil, "expired")
	local after = e.hp
	run(state, 2)
	expectEq(e.hp, after, "no ticks after expiry")
	-- a bleed kill is a normal kill
	local d = add(state, "Grunt", 1, 0.0001)
	Match.ApplyWeaponEffect(state, d, { Bleed = { Duration = 60, HpPctPerSec = 100 } }, state.lastNow, 1)
	local kills = state.kills
	run(state, 2)
	expectEq(state.kills, kills + 1, "bleed kill counted")
end)

test("wounded multiplies damage taken (bleed ticks here), refresh does not stack", function()
	local state = newState()
	local plain, wounded = add(state, "Brute", 1e6, 0.0001), add(state, "Brute", 1e6, 0.0001)
	local bleed = { Bleed = { Duration = 20, HpPctPerSec = 1 } }
	Match.ApplyWeaponEffect(state, plain, bleed, state.lastNow)
	Match.ApplyWeaponEffect(state, wounded, bleed, state.lastNow)
	Match.ApplyWeaponEffect(state, wounded, bat, state.lastNow)
	Match.ApplyWeaponEffect(state, wounded, bat, state.lastNow) -- same weapon again
	run(state, 10)
	local ratio = (1e6 - wounded.hp) / (1e6 - plain.hp)
	expect(ratio > 1.09 and ratio < 1.11, "x1.1 once, got " .. ratio)
	run(state, 5) -- wounded ended at 10: the same bleed is plain again
	local lost = wounded.hp
	local lostPlain = plain.hp
	run(state, 3)
	local r2 = (lost - wounded.hp) / (lostPlain - plain.hp)
	expect(r2 > 0.98 and r2 < 1.02, "wounded expired, got " .. r2)
	expect(wounded.wk == nil, "wk cleared")
end)

test("status end times replicate on the H record", function()
	local state = newState()
	local e = add(state, "Grunt", 100, 4)
	Match.ApplyWeaponEffect(
		state,
		e,
		{ Wounded = bat.Wounded, Bleed = icicle.Bleed, Slow = icicle.Slow },
		state.lastNow
	)
	local rec = state.out.H[state.out.Hidx[e.id]]
	expectEq(rec.Wd, 10, "wounded end")
	expectEq(rec.Bd, 10, "bleed end")
	expectEq(rec.Ws, 10, "slow end")
end)
