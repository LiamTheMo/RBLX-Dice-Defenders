-- Boss effect primitives (ops) and BREAKABLE OBJECTS. Data: Shared/BossAbilityLib (an ability's Ops list and optional Object);
-- the scheduler is Rules/BossAbilities, the dispatch Match.bossEvent. Everything here is deterministic: a cast's random stream comes in
-- through ctx.rng (a pure function of run, boss number and cast number), never the gameplay rng. No op deals life damage to a player,
-- drains MP: boss pressure on the board is dice silence (timed, capped), pip knock-down (a die already at 1 pip is removed, see
-- Prims.LowerPips), swap and enemy buffs.
--
-- ctx = { rng, at (the cast instant), objId? (the object this cast will spawn: seals are tagged with it), cells = {} }.  env = the few Match internals the ops need
-- (Seat, refreshSpeed, updateEnemy, damage, distAt, pathLength, pickDistinct), passed in because Match requires this module.
--
-- Objects live in state.objects: { id, bossId, boss, seat, kind, ability, mode, hits, maxHits, spec, bornAt, expireAt, anchor fields }.
--   Mode "Cancel": spawns at the windup; Match.bossEvent asks TakeChannel at the cast: still there = the ability lands, broken = cancelled.
--   Mode "Persist": spawns at the cast; dice sealed by the ability (die.sealId = object id) stay silenced until it is broken (OnBreak)
--                   or its Seconds run out (OnExpire). A boss that left by breaching removes its objects silently.
--   A DEAD boss (hp <= 0) keeps its objects whose spec.KeepAfterBossDeath is true (BossAbilityLib derives it: Persist and not boss-only):
--   they still expire (OnExpire), break (OnBreak, boss-targeted ops are no-ops) and keep their seals / marks / wards; the others
--   (Cancel, Chrysalis, Parry Sword) are removed with the boss and free their dice. Summons / Heal / Haste of a kept object use
--   ctx.dist (the object's own spot, else where the boss fell) instead of the dead boss's position.
-- Taps (Match.Tap) call Prims.Hit. Replication: A records { Id = boss, Ability, Phase = "object", Info = view }.
local Balance = require(script.Parent.Parent.Config.Balance)
local Lib = require(game:GetService("ReplicatedStorage").Shared.BossAbilityLib)
local PillarSockets = require(game:GetService("ReplicatedStorage").Shared.PillarSockets)

local Prims = {}

local MAX_SILENCED = 6 -- most dice one seat has silenced by bosses at once (like HammerLock's MaxLocked)
local DUEL_SECONDS = 0.7 -- Duel: silence and object lifetimes shrink (the lane has no teammate to help)
local BOARD_COLS = 5 -- the board is 5 x 3, row-major
local ROUTE_AHEAD = 4.5 -- studs ahead of the boss where a Route object stands
local MAX_ROUTE_FRACTION = 0.95

local Ops = {}
Prims.Ops = Ops

-- hp > 0 and still in the lane (a dead boss, or one that breached, is not).
local function bossAlive(state, boss): boolean
	return boss.hp > 0 and table.find(state.enemies, boss) ~= nil
end

local function secondsScale(state): number
	return if state.mode == "Duel" then DUEL_SECONDS else 1
end

-- Live enemies of the boss's lane within `radius` route studs of it (the boss itself included, at distance 0).
local function laneNear(env, state, boss, radius: number, at: number, includeBoss: boolean, dist: number?)
	local list = {}
	local here = dist or env.distAt(boss, at)
	for _, e in state.enemies do
		if
			e.hp > 0
			and e.seat == boss.seat
			and e.road == boss.road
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

-- (dist = ctx.dist: the spot of a dead boss's object, else the boss's own position.)
-- Summon: p.Kinds enemies walk out of the boss's position (summoned = they never hold the wave open), p.Gap seconds apart.
function Ops.Summon(env, state, boss, p, ctx)
	local dist = ctx.dist or env.distAt(boss, ctx.at)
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
	for _, e in laneNear(env, state, boss, p.Radius or 0, ctx.at, true, ctx.dist) do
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
	for _, e in laneNear(env, state, boss, p.Radius or 0, ctx.at, false, ctx.dist) do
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
	for _, e in laneNear(env, state, boss, p.Radius or 0, ctx.at, false, ctx.dist) do
		e.shield = math.max(e.shield or 0, p.Pct * e.maxHp)
		hit += 1
	end
	return nil, { Count = hit }
end

-- Locks the given dice (die.lockedUntil, the timed lock the board already shows) for secs; Seal tags them with ctx.objId.
local function lockDice(state, board, cells, secs: number, seal: boolean?, ctx)
	for _, cell in cells do
		local die = board[cell]
		die.lockedUntil, die.bossSilence = ctx.at + secs, true
		if seal and ctx.objId then
			die.sealId = ctx.objId
		end
		table.insert(ctx.cells, cell)
	end
	if #cells > 0 then
		state.out.dirty = true
	end
end

-- Cells of `board` a boss may still silence: a die that is neither boss-locked nor already on a timed lock.
local function silenceable(board, at: number)
	local eligible = {}
	for cell = 1, Balance.BoardCells do
		local die = board[cell]
		if die and not die.lockedBy and not (die.lockedUntil and die.lockedUntil > at) then
			table.insert(eligible, cell)
		end
	end
	return eligible
end

-- Silence: Dice dice of the boss's seat cannot fire for Seconds. Pick "Top" = highest pips first, "Random" = the cast's stream.
-- Seal = tag them with ctx.objId so breaking the object frees them early.
-- Never more than MAX_SILENCED boss-silenced dice per seat; dice already locked (boss lock or a timed lock) are skipped.
function Ops.Silence(env, state, boss, p, ctx)
	local board = env.Seat(state, boss.seat).board
	local eligible = silenceable(board, ctx.at)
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
	lockDice(state, board, cells, secs, p.Seal, ctx)
	return cells, { Cells = cells, Seconds = secs, Seat = boss.seat }
end

-- Slash: silences every die of one board row (Line "Row", 5 cells) or column (Line "Col", 3 cells) picked by the stream, within the
-- same per-seat cap as Silence. The board is 5 x 3, row-major (Balance.BoardCells).
function Ops.Slash(env, state, boss, p, ctx)
	local board = env.Seat(state, boss.seat).board
	local line = {}
	local index
	if p.Line == "Col" then
		index = ctx.rng:NextInteger(1, BOARD_COLS)
		for row = 0, Balance.BoardCells // BOARD_COLS - 1 do
			table.insert(line, row * BOARD_COLS + index)
		end
	else
		index = ctx.rng:NextInteger(1, Balance.BoardCells // BOARD_COLS)
		for col = 1, BOARD_COLS do
			table.insert(line, (index - 1) * BOARD_COLS + col)
		end
	end
	local free = {}
	for _, cell in silenceable(board, ctx.at) do
		if table.find(line, cell) then
			table.insert(free, cell)
		end
	end
	local room = math.max(0, MAX_SILENCED - silencedCount(board, ctx.at))
	local cells = table.move(free, 1, math.min(room, #free), 1, {})
	local secs = p.Seconds * secondsScale(state)
	lockDice(state, board, cells, secs, p.Seal, ctx)
	for _, cell in if p.Taint then line else {} do
		if board[cell] then
			board[cell].taint = true
		end
	end
	return cells, { Cells = cells, Seconds = secs, Seat = boss.seat, Line = p.Line or "Row", Index = index }
end

-- Slow: Dice dice of the boss's seat attack Mul (max 0.75) slower for Seconds (die.bSlow / bSlowUntil, read by Match.attack). Seal = freed
-- when the object that cast it breaks (Cleanse). Dice already slowed are skipped.
function Ops.Slow(env, state, boss, p, ctx)
	local board = env.Seat(state, boss.seat).board
	local eligible = {}
	for cell = 1, Balance.BoardCells do
		local die = board[cell]
		if die and not (die.bSlowUntil and die.bSlowUntil > ctx.at) then
			table.insert(eligible, cell)
		end
	end
	local cells = env.pickDistinct(ctx.rng, eligible, p.Dice)
	local secs = p.Seconds * secondsScale(state)
	for _, cell in cells do
		local die = board[cell]
		die.bSlow, die.bSlowUntil = math.min(p.Mul, 0.75), ctx.at + secs
		if p.Seal and ctx.objId then
			die.sealId = ctx.objId
		end
		table.insert(ctx.cells, cell)
	end
	if #cells > 0 then
		state.out.dirty = true
	end
	return cells, { Cells = cells, Seconds = secs, Mul = p.Mul, Seat = boss.seat }
end

-- Mark: Dice dice are marked now and lose Pips (never below 1; a die at 1 pip is removed) after Delay seconds. The marks are tied to the object
-- of the cast (ctx.objId): breaking it clears them. Pick "Top" = highest pips, else the stream. Resolved in Prims.Tick.
function Ops.Mark(env, state, boss, p, ctx)
	local board = env.Seat(state, boss.seat).board
	local eligible = {}
	for cell = 1, Balance.BoardCells do
		local die = board[cell]
		if die and not die.markAt then
			table.insert(eligible, cell)
		end
	end
	local cells
	if p.Pick == "Top" then
		table.sort(eligible, function(a, b)
			if board[a].pip ~= board[b].pip then
				return board[a].pip > board[b].pip
			end
			return a < b
		end)
		cells = table.move(eligible, 1, math.min(p.Dice, #eligible), 1, {})
	else
		cells = env.pickDistinct(ctx.rng, eligible, p.Dice)
	end
	local at = ctx.at + p.Delay * secondsScale(state)
	state.marks = state.marks or {}
	for _, cell in cells do
		local die = board[cell]
		die.markAt = at
		table.insert(state.marks, {
			die = die,
			boss = boss,
			seat = boss.seat,
			at = at,
			pips = p.Pips,
			taint = p.Taint,
			objId = ctx.objId,
			ability = ctx.ability,
		})
		table.insert(ctx.cells, cell)
	end
	if #cells > 0 then
		state.out.dirty = true
	end
	return cells, { Cells = cells, Delay = at - ctx.at, Pips = p.Pips, Seat = boss.seat, StrikeAt = at + state.paused }
end

-- Regen: the boss heals Pct of its max HP per second for Seconds, or until the object of the cast is gone (Persist object: break = stop).
function Ops.Regen(_env, state, boss, p, ctx)
	local secs = p.Seconds * secondsScale(state)
	boss.regen = { pct = p.Pct, at = ctx.at + secs, last = ctx.at, objId = ctx.objId, ability = ctx.ability }
	return nil, { Pct = p.Pct, Seconds = secs }
end

-- Ward: enemies of the lane within Radius (the boss only with Self; Boss = false leaves the boss out) take Mul x damage (0 = airborne,
-- untouchable) for Seconds. Bind = it ends early when the object of the cast is gone. Rush = Mul x speed for the same time (ends with it);
-- Burst = { Mul, Seconds } a speed sprint from now to Seconds after the ward ends. Reflect = { Per, Dice, Seconds, Max }: every Per x max HP of
-- damage the warded enemy absorbs silences Dice dice for Seconds (Max times), resolved in Prims.Tick.
function Ops.Ward(env, state, boss, p, ctx)
	local ids = {}
	local at = ctx.at + p.Seconds
	for _, e in laneNear(env, state, boss, p.Radius or 0, ctx.at, p.Boss ~= false, ctx.dist) do
		if not p.Self or e == boss then
			local ward = {
				mul = p.Mul,
				at = at,
				objId = if p.Bind then ctx.objId else nil,
				boss = boss,
				ability = ctx.ability,
				taken = 0,
			}
			if p.Reflect then
				ward.reflect, ward.left = p.Reflect, p.Reflect.Max or 4
				ward.rng = Random.new(
					(boss.ability and boss.ability.seed or 0) + 977 + (boss.ability and boss.ability.casts or 0)
				)
			end
			e.ward = ward
			local rush = p.Rush or (p.Burst and p.Burst.Mul)
			if rush and e ~= boss then
				e.rush = math.max(e.rush or 1, math.min(1.5, rush))
				e.rushUntil = math.max(e.rushUntil or 0, at + (if p.Burst then p.Burst.Seconds else 0))
				ward.rushUntil = if p.Rush then e.rushUntil else nil
				env.refreshSpeed(state, e, ctx.at)
			end
			table.insert(ids, e.id)
		end
	end
	return nil, { Count = #ids, Ids = ids, Mul = p.Mul, Seconds = p.Seconds }
end

-- Consume: the boss eats up to Max summoned enemies of its lane within Radius (they die without MP, kill credit or on-kill procs) and heals
-- Pct of its max HP per ant.
function Ops.Consume(env, state, boss, p, ctx)
	local eaten = {}
	for _, e in laneNear(env, state, boss, p.Radius or 0, ctx.at, false, ctx.dist) do
		if e.summoned and e.kind ~= "Boss" and #eaten < (p.Max or 6) then
			e.hp, e.consumed = 0, true
			table.insert(eaten, e.id)
		end
	end
	if #eaten > 0 and boss.hp > 0 then
		boss.hp = math.min(boss.maxHp, boss.hp + #eaten * p.Pct * boss.maxHp)
		env.updateEnemy(state, boss)
		state.out.dirty = true
	end
	return nil, { Count = #eaten, Ids = eaten, Pct = p.Pct }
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
	if not bossAlive(state, boss) then
		return nil, { Seconds = 0 } -- a dead boss has nothing to stun
	end
	boss.stunned, boss.stunUntil = true, math.max(boss.stunUntil or 0, ctx.at + p.Seconds)
	if boss.standing and boss.openMul then -- the raid boss (RaidFight) is open while he reels
		boss.openUntil = math.max(boss.openUntil or 0, ctx.at + p.Seconds)
	end
	env.refreshSpeed(state, boss, ctx.at)
	return nil, { Seconds = p.Seconds }
end

-- BossHit: Pct of the boss's max HP, never lethal (a reward must not skip the kill's credit and loot).
function Ops.BossHit(env, state, boss, p, _ctx)
	if not bossAlive(state, boss) then
		return nil, { Amount = 0 } -- never revives, never a second kill
	end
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

-- Cleanse: frees the dice sealed by ctx.objId (every sealed die of the seat when there is none): silences and slows end, marks are cleared.
function Ops.Cleanse(env, state, boss, _p, ctx)
	local board = env.Seat(state, boss.seat).board
	local freed = 0
	for cell = 1, Balance.BoardCells do
		local die = board[cell]
		if die and die.sealId and (ctx.objId == nil or die.sealId == ctx.objId) then
			die.lockedUntil, die.sealId, die.bossSilence, die.bSlow, die.bSlowUntil = nil, nil, nil, nil, nil
			freed += 1
		end
	end
	for _, m in table.clone(state.marks or {}) do
		if m.seat == boss.seat and (ctx.objId == nil or m.objId == ctx.objId) then
			Prims.ClearMark(state, m, "clear")
			freed += 1
		end
	end
	if freed > 0 then
		state.out.dirty = true
	end
	return nil, { Count = freed }
end

-- Bail: the barge the seat rides on (Rules/RaidTravel) loses Share of its height in water. Nothing in any other match.
function Ops.Bail(env, state, boss, p, _ctx)
	local seat = env.Seat(state, boss.seat)
	seat.water = seat.water and math.max(0, seat.water - p.Share)
	return nil, { Share = p.Share }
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
		Keep = obj.keep, -- true: the object outlives its boss's death (the client keeps drawing it)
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

local function emit(state, obj, op: string, mk: string?, timedOut: boolean?)
	local info = view(state, obj, op, mk)
	info.TimedOut = timedOut -- distinguishes a resolved timer from silent cleanup or a channel ending
	table.insert(state.out.A, {
		Id = obj.bossId,
		Ability = obj.ability,
		Phase = "object",
		At = state.lastNow + state.paused,
		Info = info,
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
		keep = spec.KeepAfterBossDeath == true,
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
	local ctx = {
		rng = Random.new(boss.ability.seed + obj.id * 31 + boss.ability.casts),
		at = state.lastNow,
		objId = obj.id,
		ability = obj.ability,
		cells = {},
	}
	if boss.hp <= 0 then -- a kept object of a dead boss: its own spot, else where the boss fell (never the boss's drifting clock)
		ctx.dist = obj.dist
			or obj.deadDist
			or math.min(env.distAt(boss, state.lastNow), MAX_ROUTE_FRACTION * env.pathLength(state))
	end
	for _, op in list do
		Prims.Run(env, state, boss, op, ctx)
	end
end

-- One tap. The last hit breaks the object: its seal is freed and its OnBreak ops (default Cleanse) run.
-- Returns false for an unknown object.
function Prims.Hit(env, state, id: number): boolean
	for _, obj in state.objects or {} do
		if obj.id == id then
			obj.hits -= 1
			if obj.hits > 0 then
				emit(state, obj, "hit", nil)
			else
				remove(state, obj)
				state.objectBreaks = (state.objectBreaks or 0) + 1 -- raid score rounds (Rules/RaidScore)
				runList(env, state, obj, { { Op = "Cleanse" } })
				runList(env, state, obj, obj.spec.OnBreak or {})
				emit(state, obj, "break", marks(obj).Break)
			end
			return true
		end
	end
	return false
end

-- A state record the client can read (Phase "state": unknown abilities are ignored by EnemyView, so a new kind costs nothing there).
local function emitState(state, id: number, ability: string?, info)
	table.insert(
		state.out.A,
		{ Id = id, Ability = ability, Phase = "state", At = state.lastNow + state.paused, Info = info }
	)
	state.out.dirty = true
end

local function objectAlive(state, id: number): boolean
	for _, obj in state.objects or {} do
		if obj.id == id then
			return true
		end
	end
	return false
end

-- Drops one pending mark (op "clear" = broken / the boss left, "strike" is emitted by the resolver).
function Prims.ClearMark(state, m, op: string)
	local i = table.find(state.marks, m)
	if i then
		table.remove(state.marks, i)
	end
	m.die.markAt = nil
	emitState(state, m.boss.id, m.ability, { Op = op, MarkSeat = m.seat })
end

local function tickRegen(env, state, now: number)
	for _, e in state.enemies do
		local r = e.regen
		if r then
			if (r.objId and not objectAlive(state, r.objId)) or e.hp <= 0 then
				e.regen = nil
			else
				local to = math.min(now, r.at)
				if to > r.last and e.hp > 0 then
					e.hp = math.min(e.maxHp, e.hp + r.pct * e.maxHp * (to - r.last))
					r.last = to
					env.updateEnemy(state, e)
				end
				if now >= r.at then
					e.regen = nil
				end
			end
		end
	end
end

local function tickWards(env, state, now: number)
	for _, e in state.enemies do
		local w = e.ward
		if w then
			local gone = w.objId ~= nil and not objectAlive(state, w.objId)
			if w.reflect and w.left > 0 and e.hp > 0 then
				local per = w.reflect.Per * e.maxHp
				local n = math.min(w.left, math.floor(w.taken / per))
				for _ = 1, n do
					local ctx = { rng = w.rng, at = now, ability = w.ability, cells = {} }
					local cells = Ops.Silence(env, state, w.boss, w.reflect, ctx)
					emitState(state, w.boss.id, w.ability, { Op = "reflect", Cells = cells, Seat = w.boss.seat })
				end
				w.left -= n
				w.taken -= n * per
			end
			if gone or now >= w.at then
				e.ward = nil
				if gone and w.rushUntil and e.rushUntil == w.rushUntil then -- the chant ended early: its speed goes with it
					e.rush, e.rushUntil = nil, nil
					env.refreshSpeed(state, e, now)
				end
				emitState(state, e.id, w.ability, { Op = "ward_end" })
			end
		end
	end
end

-- A pending mark stands while its boss lives, or (boss dead) while its own object is still up and outlives the boss.
local function markStands(state, m): boolean
	if bossAlive(state, m.boss) then
		return true
	end
	if m.boss.hp > 0 or m.objId == nil then
		return false
	end
	for _, obj in state.objects or {} do
		if obj.id == m.objId then
			return obj.keep
		end
	end
	return false
end

-- THE pip knock-down path (Mark strikes, Dice Shuffle "Down"): a die above 1 pip loses `n` (never below 1); a die already at 1 pip is
-- removed (cell = false; all other state lives on the die and goes with it, as when a die is merged or sold. A pending mark on it
-- still resolves and finds no cell: tickMarks / EffectsView already handle that). Returns the die's pips afterwards, 0 = removed.
-- No die protection exists today: add the check here, once.
function Prims.LowerPips(state, board, cell: number, n: number): number
	local die = board[cell]
	if not die then
		return 0
	end
	state.out.dirty = true
	if die.pip > 1 then
		die.pip = math.max(1, die.pip - n)
		return die.pip
	end
	board[cell] = false
	return 0
end

local function tickMarks(env, state, now: number)
	for _, m in table.clone(state.marks or {}) do
		if not markStands(state, m) then
			Prims.ClearMark(state, m, "clear")
		elseif now >= m.at then
			local board = env.Seat(state, m.seat).board
			local cell = table.find(board, m.die)
			local taint = m.taint and not m.die.taint
			local left = nil
			if cell and taint then
				m.die.taint = true
			elseif cell then
				left = Prims.LowerPips(state, board, cell, m.pips)
			end
			table.remove(state.marks, table.find(state.marks, m))
			m.die.markAt = nil
			state.out.dirty = true
			emitState(state, m.boss.id, m.ability, {
				Op = "strike",
				Cells = if cell then { cell } else {},
				Pips = if taint then 0 else m.pips,
				Seat = m.seat,
				Removed = left == 0,
			})
		end
	end
end

-- Per step: boss regeneration, wards and marks run, Persist objects whose time is up run OnExpire; the objects of a boss that breached,
-- and of a dead boss unless they are KeepAfterBossDeath, vanish quietly (their dice are freed).
function Prims.Tick(env, state, now: number)
	tickRegen(env, state, now)
	tickWards(env, state, now)
	tickMarks(env, state, now)
	local objects = state.objects
	if objects == nil or #objects == 0 then
		return
	end
	for _, obj in table.clone(objects) do
		local boss = obj.boss
		local dead = boss.hp <= 0
		if dead and obj.keep and obj.deadDist == nil then -- where the boss fell (the first step that sees it dead)
			obj.deadDist = math.min(env.distAt(boss, now), MAX_ROUTE_FRACTION * env.pathLength(state))
		end
		if obj.left or not (if dead then obj.keep else bossAlive(state, boss)) then -- left: the raid rode on without it (RaidFight)
			remove(state, obj)
			local board = env.Seat(state, obj.seat).board
			for cell = 1, Balance.BoardCells do
				local die = board[cell]
				if die and die.sealId == obj.id then
					die.lockedUntil, die.sealId, die.bossSilence, die.bSlow, die.bSlowUntil = nil, nil, nil, nil, nil
				end
			end
			emit(state, obj, "expire", marks(obj).Expire)
		elseif obj.mode == "Persist" and now >= obj.expireAt then
			remove(state, obj)
			for _, op in obj.spec.OnExpire or {} do
				if Balance.Tap.On or op.Op == "Summon" then -- eggs still hatch; the rest punished players who did not break it, and nobody can now
					runList(env, state, obj, { op })
				end
			end
			emit(state, obj, "expire", marks(obj).Expire, true)
		end
	end
end

-- Read-only list for the State snapshot (client reconnect and HUD).
function Prims.View(state): { any }
	local list = {}
	for _, obj in state.objects or {} do
		table.insert(list, view(state, obj, "state", nil))
	end
	return list
end

-- Read-only list of the running boss effects for the State snapshot (BossEffects): marks (Cell, strike time), regenerating bosses,
-- warded enemies, slowed dice. nil when none (reconnect and VFX: BOSS_VFX_BRIEF_W1.md).
function Prims.EffectsView(env, state): { any }?
	local list = {}
	for _, m in state.marks or {} do
		local cell = table.find(env.Seat(state, m.seat).board, m.die)
		table.insert(list, {
			Kind = "mark",
			Seat = m.seat,
			Cell = cell,
			StrikeAt = m.at + state.paused,
			Pips = m.pips,
			ObjectId = m.objId,
			Boss = m.boss.id,
		})
	end
	for _, e in state.enemies do
		if e.regen then
			table.insert(list, {
				Kind = "regen",
				Id = e.id,
				Pct = e.regen.pct,
				Until = e.regen.at + state.paused,
				ObjectId = e.regen.objId,
			})
		end
		if e.ward then
			table.insert(list, {
				Kind = "ward",
				Id = e.id,
				Mul = e.ward.mul,
				Until = e.ward.at + state.paused,
				ObjectId = e.ward.objId,
				Reflect = e.ward.reflect ~= nil,
			})
		end
	end
	for index = 1, if state.partner then 2 else 1 do
		local board = env.Seat(state, index).board
		for cell = 1, Balance.BoardCells do
			local die = board[cell]
			if die and die.bSlowUntil and die.bSlowUntil > state.lastNow then
				table.insert(
					list,
					{ Kind = "slow", Seat = index, Cell = cell, Mul = die.bSlow, Until = die.bSlowUntil + state.paused }
				)
			end
		end
	end
	return if #list > 0 then list else nil
end

return Prims
