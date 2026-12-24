-- Weapon hit test: the pure reach/arc geometry, and Resolve on a live match (own room only, Duel only boss objects, once per target).

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local WeaponHit = require(Server.Rules.WeaponHit)
local Match = require(Server.Rules.Match)
local Dice = require(Server.Config.Dice)
local Inventory = require(Server.Config.Inventory)
local Layout = require(Shared.Layout)
local Weapons = require(Shared.Weapons)

local O = { X = 0, Z = 0 }
local FWD = { X = 0, Z = -1 }

test("in reach: distance minus radius", function()
	expect(WeaponHit.InReach(O, FWD, { X = 0, Z = -4.4 }, 4.5, 200, 0), "inside")
	expect(not WeaponHit.InReach(O, FWD, { X = 0, Z = -4.6 }, 4.5, 200, 0), "outside")
	expect(WeaponHit.InReach(O, FWD, { X = 0, Z = -5.5 }, 4.5, 200, 1.2), "radius counts")
end)

test("in arc: bat 200 deg is wide, icicle 70 deg is narrow", function()
	local side = { X = 3, Z = 0 } -- 90 deg to the right
	local behind = { X = 0, Z = 3 }
	expect(WeaponHit.InReach(O, FWD, side, 4.5, 200, 0), "bat reaches the side")
	expect(not WeaponHit.InReach(O, FWD, behind, 4.5, 200, 0), "bat not behind (180 > 100)")
	expect(WeaponHit.InReach(O, FWD, { X = 1, Z = -3 }, 4, 70, 0), "icicle front")
	expect(not WeaponHit.InReach(O, FWD, { X = 3, Z = -1 }, 4, 70, 0), "icicle not 70 deg off")
	expect(WeaponHit.InReach(O, FWD, O, 4, 70, 0), "on top of it")
	expect(WeaponHit.InReach(O, { X = 0, Z = 0 }, { X = 2, Z = 2 }, 4, 70, 0), "no facing: no arc test")
end)

test("a NaN root position from the client hits nothing", function()
	local nan = 0 / 0
	expect(not WeaponHit.InReach({ X = nan, Z = nan }, FWD, { X = 100, Z = 0 }, 4.5, 200, 2), "NaN root")
	expect(
		not WeaponHit.InReach({ X = nan, Z = nan }, { X = 0, Z = 0 }, { X = 100, Z = 0 }, 4.5, 200, 2),
		"NaN, no facing"
	)
end)

test("weapon data carries the ruled numbers", function()
	expectEq(Weapons.ById.WoodenBat.Reach, 4.5, "bat reach")
	expectEq(Weapons.ById.WoodenBat.ArcDeg, 200, "bat arc")
	expectEq(Weapons.ById.Icicle.Reach, 4.0, "icicle reach")
	expectEq(Weapons.ById.Icicle.ArcDeg, 70, "icicle arc")
end)

local function newState(world: number?)
	local state = Match.New(1, Random.new(4), 0, Dice.Deck, nil, 0, 0, nil, nil, nil, nil, world)
	state.wave, state.waveState = 1, "Active"
	state.queue, state.qi, state.nextSpawnAt = { { kind = "Grunt", hp = 20 } }, 1, math.huge
	state.lives = 1e9
	return state
end

local function addAt(state, dist: number, hp: number?)
	local enemy =
		{ id = state.nextEnemyId, kind = "Grunt", hp = hp or 1e6, maxHp = 1e6, speed = 0.0001, dist = dist, seat = 1 }
	enemy.spawnAt = state.lastNow - dist / enemy.speed
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

test("resolve: hits enemies in reach once, applies effects, restores the world", function()
	local state = newState()
	local near, far = addAt(state, 20), addAt(state, 60)
	local pos = Layout.PositionAt(20, 1, "Solo")
	local look = Layout.PositionAt(25, 1, "Solo") - pos
	local bat = Weapons.ById.WoodenBat
	local hit = WeaponHit.Resolve(state, 1, bat, Inventory.Weapons.WoodenBat.Effects, pos, look)
	expect(hit ~= nil and hit.Enemies == 1, "one enemy")
	expect(near.wk ~= nil and far.wk == nil, "only the near one is wounded")
	expectEq(Layout.World(), 1, "world restored")
end)

test("resolve: not when ended; a Duel hits no enemies", function()
	local state = newState()
	local e = addAt(state, 20)
	local pos = Layout.PositionAt(20, 1, "Solo")
	state.phase = "Won"
	expect(
		WeaponHit.Resolve(state, 1, Weapons.ById.WoodenBat, Inventory.Weapons.WoodenBat.Effects, pos, FWD) == nil,
		"ended"
	)
	state.phase = "Playing"
	state.mode = "Duel"
	local duelHit = WeaponHit.Resolve(state, 1, Weapons.ById.WoodenBat, Inventory.Weapons.WoodenBat.Effects, pos, FWD)
	expect(duelHit ~= nil and duelHit.Enemies == 0, "duel swings hit no enemies")
	expect(e.wk == nil, "untouched")
end)

test("resolve: portal, pillar and lock in reach are hit; others not", function()
	local state = newState(3)
	state.portals = { { id = 7, bossId = 1, seat = 1, dist = 30, hits = 3 } }
	local bat = Weapons.ById.WoodenBat
	local fx = Inventory.Weapons.WoodenBat.Effects
	local look = { X = 1, Z = 0 }
	Layout.SetWorld(3)
	local at = Layout.PositionAt(30, 1, "Solo")
	local hit = WeaponHit.Resolve(state, 1, bat, fx, at, look)
	expectEq(hit.Portals, 1, "portal")
	expectEq(state.portals[1].hits, 2, "portal counted once")
	-- World 3 Solo sockets are under five studs apart. A swing from one stud south of socket 3 reaches 2 but falls short of 1.
	state.pillars = {
		{ id = 9, socket = 3, hits = 10, bossId = 1 },
		{ id = 10, socket = 2, hits = 10, bossId = 1 },
		{ id = 11, socket = 1, hits = 10, bossId = 1 },
	}
	local pillarPos = require(Shared.PillarSockets).Solo[1][3] + Vector3.new(0, 0, 1)
	local cellPos = Layout.CellPosition(4, 1, "Solo")
	Layout.SetWorld(1)
	hit = WeaponHit.Resolve(state, 1, bat, fx, pillarPos, FWD)
	expectEq(hit.Pillars, 2, "pillars 3 and 2")
	expectEq(state.pillars[1].hits, 9, "nearest pillar decremented once")
	expectEq(state.pillars[2].hits, 9, "adjacent pillar decremented once")
	expectEq(state.pillars[3].hits, 10, "far pillar untouched")
	expectEq(Layout.World(), 1, "world restored after the World 3 swing")
	state.board[4] = { type = "C01", lockedBy = 1, lockHits = 3 }
	state.board[15] = { type = "C01", lockedBy = 1, lockHits = 3 }
	hit = WeaponHit.Resolve(state, 1, bat, fx, cellPos, look)
	expectEq(hit.Locks, 1, "lock hit")
	expectEq(state.board[4].lockHits, 2, "lock decremented")
	expectEq(state.board[15].lockHits, 3, "far lock untouched")
end)

test("forgiveness: boss targets reach from the board edge, enemies get lag slack, aim still matters", function()
	local state = newState()
	state.portals = { { id = 3, bossId = 1, seat = 1, dist = 50, hits = 3 } } -- top route leg, z -13.1
	local at = Layout.PositionAt(50, 1, "Solo")
	local fx = Inventory.Weapons.WoodenBat.Effects
	local north = { X = 0, Z = -1 }
	-- measured: a player on the board's top row (z -6) is 7.1 studs from the top route leg
	local edge = { X = at.X, Z = at.Z + 7.1 }
	expectEq(WeaponHit.Resolve(state, 1, Weapons.ById.WoodenBat, fx, edge, north).Portals, 1, "bat from the board edge")
	expectEq(WeaponHit.Resolve(state, 1, Weapons.ById.Icicle, fx, edge, north).Portals, 1, "icicle from the board edge")
	local turned = { X = 0, Z = 1 }
	expectEq(WeaponHit.Resolve(state, 1, Weapons.ById.Icicle, fx, edge, turned).Portals, 0, "facing away misses")
	local mid = { X = at.X, Z = at.Z + 14 }
	expectEq(WeaponHit.Resolve(state, 1, Weapons.ById.WoodenBat, fx, mid, north).Portals, 0, "board centre is too far")
	local e = addAt(state, 20)
	local pos = Layout.PositionAt(20, 1, "Solo")
	local off = { X = pos.X, Z = pos.Z + 5.4 } -- 5.4 from a Grunt (radius 1): reach 4.5 + slack 1
	expectEq(WeaponHit.Resolve(state, 1, Weapons.ById.WoodenBat, fx, off, { X = 0, Z = -1 }).Enemies, 1, "enemy slack")
	expect(e.wk ~= nil, "wounded")
end)
