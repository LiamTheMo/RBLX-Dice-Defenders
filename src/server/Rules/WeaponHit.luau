--!strict
-- Server-side hit test of a held-weapon swing. Geometry is flat (XZ): a target is hit when its edge is within Reach of
-- the character root and its centre lies inside the front arc. One swing hits each target at most once.
-- Positions: enemies via Layout.PositionAt (dist = speed x (now - spawnAt)), portals by their path dist, pillars by the
-- shared PillarSockets, boss-locked dice by Layout.CellPosition. Only the swinger's own match is searched (all rooms share
-- arena coordinates). Never in Duel.
local Balance = require(script.Parent.Parent.Config.Balance)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local PillarSockets = require(game:GetService("ReplicatedStorage").Shared.PillarSockets)
local Match = require(script.Parent.Match)

local WeaponHit = {}

local RADIUS = { Grunt = 1, Runner = 1, Brute = 1.5, Boss = 2.5 } -- tune: body radius per enemy kind
local PORTAL_RADIUS, PILLAR_RADIUS, LOCK_RADIUS = 2, 2, 1.5

-- Forgiveness (the swing is aimed only by where the body walks): enemies cross the reach at ~9 studs/s and the character
-- position is client-replicated, so enemies get slack; boss targets (portal, pillar, lock) sit on the route/board edge
-- 7+ studs from where a player stands on the board, so they get a bigger reach and a wider arc (still a forward arc).
local ENEMY_SLACK, BOSS_SLACK, BOSS_ARC_MIN = 1, 3, 140 -- tune

type Vec = { X: number, Z: number }

-- Root `root` facing `look`; `target` a point with body `radius`.
function WeaponHit.InReach(root: Vec, look: Vec, target: Vec, reach: number, arcDeg: number, radius: number): boolean
	local dx, dz = target.X - root.X, target.Z - root.Z
	local dist = math.sqrt(dx * dx + dz * dz)
	if not (dist - radius <= reach) then -- written so a NaN position (the client owns its character) never hits
		return false
	end
	local len = math.sqrt(look.X * look.X + look.Z * look.Z)
	if dist <= radius or len < 1e-6 then
		return true -- standing on it (or no facing to judge): in the arc
	end
	return (dx * look.X + dz * look.Z) / (dist * len) >= math.cos(math.rad(arcDeg / 2)) - 1e-9
end

-- Applies a swing of `weapon` (Weapons.ById row) with `effects` (Inventory.Weapons.Effects) from `seatIndex` at root/look.
-- Returns how many enemies, portals, pillars, locks, objects were hit, or nil when the match cannot be hit (not Playing, Duel).
function WeaponHit.Resolve(state, seatIndex: number, weapon, effects, root: Vec, look: Vec)
	if state.phase ~= "Playing" then
		return nil
	end
	local duel = state.mode == "Duel" -- 1v1: a swing only breaks the boss's portals, pillars and locks on its own lane; no enemy effects
	local keepWorld = Layout.World()
	Layout.SetWorld(state.map or state.world) -- the server default is world 1: a World 2 route would be wrong
	local reach, arc, now, arena = weapon.Reach, weapon.ArcDeg, state.lastNow, state.mode
	local hit = { Enemies = 0, Portals = 0, Pillars = 0, Locks = 0, Objects = 0 }
	local function inReach(pos: Vector3, radius: number): boolean
		return WeaponHit.InReach(root, look, pos, reach, arc, radius + ENEMY_SLACK)
	end
	local function bossInReach(pos: Vector3, radius: number): boolean
		return WeaponHit.InReach(root, look, pos, reach, math.max(arc, BOSS_ARC_MIN), radius + BOSS_SLACK)
	end
	-- Snapshot first: a kill never edits the lists mid-loop (removal happens in Step).
	for _, enemy in table.clone(if duel then {} else state.enemies) do
		if enemy.hp > 0 then
			local dist = math.max(0, enemy.speed * (now - enemy.spawnAt))
			if inReach(Layout.PositionAt(dist, enemy.seat, arena), RADIUS[enemy.kind] or 1) then
				Match.ApplyWeaponEffect(state, enemy, effects, now, seatIndex)
				hit.Enemies += 1
			end
		end
	end
	for _, portal in table.clone(state.portals or {}) do
		if
			(not duel or portal.seat == seatIndex)
			and bossInReach(Layout.PositionAt(portal.dist, portal.seat, arena), PORTAL_RADIUS)
		then
			hit.Portals += if Match.PortalHit(state, portal.id) then 1 else 0
		end
	end
	for _, obj in table.clone(state.objects or {}) do -- boss objects (seals, banners, crystals ...): Duel only the swinger's own lane
		local pos = if not duel or obj.seat == seatIndex then Match.ObjectPosition(state, obj) else nil
		if pos and bossInReach(pos, PILLAR_RADIUS) then
			hit.Objects += if Match.ObjectHit(state, obj.id) then 1 else 0
		end
	end
	for index = if duel then seatIndex else 1, if duel then seatIndex elseif state.partner then 2 else 1 do
		local seat = Match.Seat(state, index)
		local sockets = PillarSockets[arena] and PillarSockets[arena][index]
		for _, pillar in table.clone(seat.pillars or {}) do
			local pos = sockets and sockets[pillar.socket]
			if pos and bossInReach(pos, PILLAR_RADIUS) then
				hit.Pillars += if Match.PillarHit(state, pillar.id) then 1 else 0
			end
		end
		for cell = 1, Balance.BoardCells do
			local die = seat.board[cell]
			if
				die
				and die.lockedBy
				and die.lockHits
				and bossInReach(Layout.CellPosition(cell, index, arena), LOCK_RADIUS)
			then
				hit.Locks += if Match.LockHit(state, index, cell) then 1 else 0
			end
		end
	end
	Layout.SetWorld(keepWorld)
	return hit
end

return WeaponHit
