-- Boss effect primitives (ops) and BREAKABLE OBJECTS. Data: Shared/BossAbilityLib (an ability's Ops list and optional Object);
-- the scheduler is Rules/BossAbilities, the dispatch Match.bossEvent. Everything here is deterministic: a cast's random stream comes in
-- through ctx.rng (a pure function of run, boss number and cast number), never the gameplay rng. No op deals life damage to a player,
-- removes a die or drains MP: boss pressure on the board is dice silence (timed, capped), pip knock-down, swap and enemy buffs.
--
-- ctx = { rng, at (the cast instant), objId? (the object this cast will spawn: seals are tagged with it), cells = {} }.  env = the few Match internals the ops need
-- (Seat, refreshSpeed, updateEnemy, damage, distAt, pathLength, pickDistinct), passed in because Match requires this module.
--
-- Objects live in state.objects: { id, bossId, boss, seat, kind, ability, mode, hits, maxHits, spec, bornAt, expireAt, anchor fields }.
--   Mode "Cancel": spawns at the windup; Match.bossEvent asks TakeChannel at the cast: still there = the ability lands, broken = cancelled.
--   Mode "Persist": spawns at the cast; dice sealed by the ability (die.sealId = object id) stay silenced until it is broken (OnBreak)
--                   or its Seconds run out (OnExpire). A dead / gone boss removes its objects silently.
-- Equipped-weapon hits (Rules/WeaponHit) call Prims.Hit. Replication: A records { Id = boss, Ability, Phase = "object", Info = view }.
local Balance = require(script.Parent.Parent.Config.Balance)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Lib = require(game:GetService("ReplicatedStorage").Shared.BossAbilityLib)
local PillarSockets = require(game:GetService("ReplicatedStorage").Shared.PillarSockets)

local Prims = {}

local MAX_SILENCED = 6 -- most dice one seat has silenced by bosses at once (like HammerLock's MaxLocked)
local DUEL_SECONDS = 0.7 -- Duel: silence and object lifetimes shrink (the lane has no teammate to help)
local ROUTE_AHEAD = 4.5 -- studs ahead of the boss where a Route object stands
local MAX_ROUTE_FRACTION = 0.95

local Ops = {}
Prims.Ops = Ops

local function secondsScale(state): number
	return if state.mode == "Duel" then DUEL_SECONDS else 1
end

-- Live enemies of the boss's lane within `radius` route studs of it (the boss itself included, at distance 0).
local function laneNear(env, state, boss, radius: number, at: number, includeBoss: boolean)
	local list = {}
	local here = env.distAt(boss, at)
	for _, e in state.enemies do
		if
			e.hp > 0
			and e.seat == boss.seat
			and (includeBoss or e ~= boss)
			and math.abs(env.distAt(e, at) - here) <= radius
		then
			table.insert(list, e)
		end
	end
	return list
end

local function silencedCount(board, at: number): number
	local n = 0
	for cell = 1, Balance.BoardCells do
		local die = board[cell]
		if die and die.bossSilence and die.lockedUntil and die.lockedUntil > at then
			n += 1
		end
	end
	return n
end

-- Summon: p.Kinds enemies walk out of the boss's position (summoned = they never hold the wave open), p.Gap seconds apart.
function Ops.Summon(env, state, boss, p, ctx)
	local dist = env.distAt(boss, ctx.at)
	local made = 0
	for i, kind in p.Kinds do
		if #state.enemies + #state.pending >= Balance.MaxAlive then
			break
		end
		table.insert(
			state.pending,
			{ at = ctx.at + (i - 1) * (p.Gap or 0.4), dist = dist, kind = kind, seat = boss.seat, hpMul = p.HpMul or 1 }
		)
		made += 1
	end
	return nil, { Count = made, Distance = dist }
end

-- Heal: p.Pct of max HP back to every lane enemy within p.Radius route studs of the boss (the boss too), or the boss alone with Self.
function Ops.Heal(env, state, boss, p, ctx)
	local healed = 0
	for _, e in laneNear(env, state, boss, p.Radius or 0, ctx.at, true) do
		if not p.Self or e == boss then
			e.hp = math.min(e.maxHp, e.hp + p.Pct * e.maxHp)
			env.updateEnemy(state, e)
			healed += 1
		end
	end
	return nil, { Count = healed }
end

-- Haste: non-boss lane enemies within Radius move Mul x as fast for Seconds (enemy.rush, the Duel-pressure field; capped at +50%).
function Ops.Haste(env, state, boss, p, ctx)
	local hit = 0
	for _, e in laneNear(env, state, boss, p.Radius or 0, ctx.at, false) do
		e.rush = math.max(e.rush or 1, math.min(1.5, p.Mul))
		e.rushUntil = math.max(e.rushUntil or 0, ctx.at + p.Seconds)
		env.refreshSpeed(state, e, ctx.at)
		hit += 1
	end
	return nil, { Count = hit }
end

-- ShieldAura: non-boss lane enemies within Radius get a shield of Pct x their max HP (no stacking: the larger one stays).
function Ops.ShieldAura(env, state, boss, p, ctx)
	local hit = 0
	for _, e in laneNear(env, state, boss, p.Radius or 0, ctx.at, false) do
		e.shield = math.max(e.shield or 0, p.Pct * e.maxHp)
		hit += 1
	end
	return nil, { Count = hit }
end

-- Silence: Dice dice of the boss's seat cannot fire for Seconds (die.lockedUntil, the timed lock the board already shows). Pick "Top" =
-- highest pips first, "Random" = the cast's stream. Seal = tag them with ctx.objId so breaking the object frees them early.
-- Never more than MAX_SILENCED boss-silenced dice per seat; dice already locked (boss lock or a timed lock) are skipped.
function Ops.Silence(env, state, boss, p, ctx)
	local board = env.Seat(state, boss.seat).board
	local eligible = {}
	for cell = 1, Balance.BoardCells do
		local die = board[cell]
		if die and not die.lockedBy and not (die.lockedUntil and die.lockedUntil > ctx.at) then
			table.insert(eligible, cell)
		end
	end
	local room = math.min(p.Dice, MAX_SILENCED - silencedCount(board, ctx.at))
	local cells
	if p.Pick == "Top" then
		table.sort(eligible, function(a, b)
			if board[a].pip ~= board[b].pip then
				return board[a].pip > board[b].pip
			end
			return a < b
		end)
		cells = table.move(eligible, 1, math.max(0, math.min(room, #eligible)), 1, {})
	else
		cells = env.pickDistinct(ctx.rng, eligible, math.max(0, room))
	end
	local secs = p.Seconds * secondsScale(state)
	for _, cell in cells do
		local die = board[cell]
		die.lockedUntil, die.bossSilence = ctx.at + secs, true
		if p.Seal and ctx.objId then
			die.sealId = ctx.objId
		end
		table.insert(ctx.cells, cell)
	end
	if #cells > 0 then
		state.out.dirty = true
	end
	return cells, { Cells = cells, Seconds = secs, Seat = boss.seat }
end

-- Swap: Pairs pairs of dice trade cells (boss-locked dice stay). A merge-in-waiting breaks up; nothing is lost.
function Ops.Swap(env, state, boss, p, ctx)
	local board = env.Seat(state, boss.seat).board
	local cells = {}
	for cell = 1, Balance.BoardCells do
		if board[cell] and not board[cell].lockedBy then
			table.insert(cells, cell)
		end
	end
	local picked = env.pickDistinct(ctx.rng, cells, p.Pairs * 2)
	local moved = {}
	for i = 1, #picked - 1, 2 do
		local a, b = picked[i], picked[i + 1]
		board[a], board[b] = board[b], board[a]
		table.insert(moved, a)
		table.insert(moved, b)
	end
	if #moved > 0 then
		state.out.dirty = true
	end
	return moved, { Cells = moved, Seat = boss.seat }
end

-- Stun: the boss stands still Seconds more (a reward; the existing stun field the Moveset dice use).
function Ops.Stun(env, state, boss, p, ctx)
	boss.stunned, boss.stunUntil = true, math.max(boss.stunUntil or 0, ctx.at + p.Seconds)
	env.refreshSpeed(state, boss, ctx.at)
	return nil, { Seconds = p.Seconds }
end

-- BossHit: Pct of the boss's max HP, never lethal (a reward must not skip the kill's credit and loot).
function Ops.BossHit(env, state, boss, p, _ctx)
	local amount = math.min(p.Pct * boss.maxHp, boss.hp - 1)
	if amount > 0 then
		env.damage(state, boss, amount)
	end
	return nil, { Amount = amount }
end

-- Sp: Amount MP to the boss's seat (both co-op seats). Never in a way that hurts: a pure reward.
function Ops.Sp(env, state, boss, p, _ctx)
	for index = 1, if state.mode == "Duel" then 1 else state.playerCount do
		local seat = env.Seat(state, if state.mode == "Duel" then boss.seat else index)
		seat.mp += p.Amount
	end
	state.out.dirty = true
	return nil, { Amount = p.Amount }
end

-- Cleanse: frees the dice sealed by ctx.objId (every sealed die of the seat when there is none).
function Ops.Cleanse(env, state, boss, _p, ctx)
	local board = env.Seat(state, boss.seat).board
	local freed = 0
	for cell = 1, Balance.BoardCells do
		local die = board[cell]
		if die and die.sealId and (ctx.objId == nil or die.sealId == ctx.objId) then
			die.lockedUntil, die.sealId, die.bossSilence = nil, nil, nil
			freed += 1
		end
	end
	if freed > 0 then
		state.out.dirty = true
	end
	return nil, { Count = freed }
end

-- Runs one op of the non-legacy set; nil result for an op this module does not own (Match runs the legacy ones).
function Prims.Run(env, state, boss, op, ctx): (any?, any?, boolean)
	local fn = Ops[op.Op]
	if fn == nil then
		return nil, nil, false
	end
	local target, info = fn(env, state, boss, op, ctx)
	return target, info, true
end

-- ===== objects =====

function Prims.NewId(state): number
	state.nextObjectId = (state.nextObjectId or 0) + 1
	return state.nextObjectId
end

local function view(state, obj, op: string, mk: string?)
	return {
		Op = op,
		ObjectId = obj.id,
		Kind = obj.kind,
		Mode = obj.mode,
		Hits = math.max(0, obj.hits),
		MaxHits = obj.maxHits,
		Anchor = obj.anchor,
		Dist = obj.dist,
		Cell = obj.cell,
		Socket = obj.socket,
		Seat = obj.seat,
		Arena = state.mode,
		ExpireAt = obj.expireAt + state.paused,
		Mk = mk,
	}
end

local function emit(state, obj, op: string, mk: string?)
	table.insert(state.out.A, {
		Id = obj.bossId,
		Ability = obj.ability,
		Phase = "object",
		At = state.lastNow + state.paused,
		Info = view(state, obj, op, mk),
	})
	state.out.dirty = true
end

local function marks(obj)
	return Lib.Abilities[obj.ability].Marks
end

local function remove(state, obj)
	local i = table.find(state.objects, obj)
	if i then
		table.remove(state.objects, i)
	end
end

-- The first free pillar socket of a seat (neither a Whiteout Pillar nor another object stands on it), chosen by the stream.
local function freeSocket(env, state, seatIndex: number, rng)
	local sockets = PillarSockets[state.mode] and PillarSockets[state.mode][seatIndex]
	if sockets == nil then
		return nil
	end
	local used = {}
	for _, p in env.Seat(state, seatIndex).pillars or {} do
		used[p.socket] = true
	end
	for _, o in state.objects or {} do
		if o.seat == seatIndex and o.socket then
			used[o.socket] = true
		end
	end
	local free = {}
	for i = 1, #sockets do
		if not used[i] then
			table.insert(free, i)
		end
	end
	return if #free > 0 then free[rng:NextInteger(1, #free)] else nil
end

-- Spawns the ability's object for `boss` (see the header for Cancel / Persist). Returns it, or nil when there is nowhere to put it
-- (no sealed die for a Cell anchor, no free socket) or the boss is dead. ctx.cells = the dice the ability sealed; ctx.objId the id the
-- seal was tagged with; ctx.rng picks a socket.
function Prims.Spawn(env, state, boss, ability, ctx)
	local spec = ability.Object
	if boss.hp <= 0 then
		return nil
	end
	state.objects = state.objects or {}
	local obj = {
		id = ctx.objId or Prims.NewId(state),
		bossId = boss.id,
		boss = boss,
		seat = boss.seat,
		kind = spec.Kind,
		ability = ability.Id,
		mode = spec.Mode,
		anchor = spec.Anchor,
		hits = spec.Hits,
		maxHits = spec.Hits,
		spec = spec,
		bornAt = ctx.at,
		expireAt = if spec.Mode == "Persist" then ctx.at + spec.Seconds * secondsScale(state) else ctx.castAt or ctx.at,
	}
	if spec.Anchor == "Route" then
		local limit = MAX_ROUTE_FRACTION * env.pathLength(state)
		obj.dist = math.min(env.distAt(boss, ctx.at) + ROUTE_AHEAD, limit)
	elseif spec.Anchor == "Cell" then
		obj.cell = ctx.cells[1]
		if obj.cell == nil then
			return nil
		end
	else
		obj.socket = freeSocket(env, state, boss.seat, ctx.rng)
		if obj.socket == nil then
			return nil
		end
	end
	table.insert(state.objects, obj)
	emit(state, obj, "spawn", marks(obj).Object)
	return obj
end

-- Cancel mode, at the cast: the object of (boss, ability) if it still stands (it is removed: the ability lands), else nil (broken: cancelled).
function Prims.TakeChannel(state, bossId: number, abilityId: string)
	for _, obj in state.objects or {} do
		if obj.bossId == bossId and obj.ability == abilityId and obj.mode == "Cancel" then
			remove(state, obj)
			emit(state, obj, "expire", marks(obj).Expire)
			return obj
		end
	end
	return nil
end

local function runList(env, state, obj, list)
	local boss = obj.boss
	if boss.hp <= 0 then
		return
	end
	local ctx = {
		rng = Random.new(boss.ability.seed + obj.id * 31 + boss.ability.casts),
		at = state.lastNow,
		objId = obj.id,
		cells = {},
	}
	for _, op in list do
		Prims.Run(env, state, boss, op, ctx)
	end
end

-- One equipped-weapon hit. The last hit breaks the object: its seal is freed and its OnBreak ops (default Cleanse) run.
-- Returns false for an unknown object.
function Prims.Hit(env, state, id: number): boolean
	for _, obj in state.objects or {} do
		if obj.id == id then
			obj.hits -= 1
			if obj.hits > 0 then
				emit(state, obj, "hit", nil)
			else
				remove(state, obj)
				runList(env, state, obj, { { Op = "Cleanse" } })
				runList(env, state, obj, obj.spec.OnBreak or {})
				emit(state, obj, "break", marks(obj).Break)
			end
			return true
		end
	end
	return false
end

-- Per step: Persist objects whose time is up run OnExpire; the objects of a dead or gone boss vanish quietly (their dice are freed).
function Prims.Tick(env, state, now: number)
	local objects = state.objects
	if objects == nil or #objects == 0 then
		return
	end
	for _, obj in table.clone(objects) do
		local alive = obj.boss.hp > 0 and table.find(state.enemies, obj.boss) ~= nil
		if not alive then
			remove(state, obj)
			local board = env.Seat(state, obj.seat).board
			for cell = 1, Balance.BoardCells do
				local die = board[cell]
				if die and die.sealId == obj.id then
					die.lockedUntil, die.sealId, die.bossSilence = nil, nil, nil
				end
			end
			emit(state, obj, "expire", marks(obj).Expire)
		elseif obj.mode == "Persist" and now >= obj.expireAt then
			remove(state, obj)
			runList(env, state, obj, obj.spec.OnExpire or {})
			emit(state, obj, "expire", marks(obj).Expire)
		end
	end
end

-- World position of an object (for the weapon hit test); needs Layout.SetWorld(state.world) around the call.
function Prims.Position(_env, state, obj): Vector3?
	if obj.dist then
		return Layout.PositionAt(obj.dist, obj.seat, state.mode)
	elseif obj.cell then
		return Layout.CellPosition(obj.cell, obj.seat, state.mode)
	end
	local sockets = PillarSockets[state.mode] and PillarSockets[state.mode][obj.seat]
	return if sockets then sockets[obj.socket] else nil
end

-- Read-only list for the State snapshot (client reconnect and HUD).
function Prims.View(state): { any }
	local list = {}
	for _, obj in state.objects or {} do
		table.insert(list, view(state, obj, "state", nil))
	end
	return list
end

return Prims
