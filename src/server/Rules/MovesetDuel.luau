-- Duel pressure moves of the Moveset engine (docs/MOVESET_FRAMEWORK.md 5.3): lock, pip knock-down, Grunts, silence, MP drain, enemy
-- speed pressure, swap. Pure like the rest of Rules/Moveset. NEVER direct life damage, never removes a die, never takes MP below
-- one summon, never stacks on one die. Every move runs through the griefing budget `Allow`:
--   victim.pressure / pressAt     the meter: +Gain per move taken, decays at Decay per second; at HalveAt or more a move is halved
--   victim.pressImmune[kind]      the same kind of move cannot hit this seat again until this time (Immunity after it ends)
--   victim.pressLog               { at, dur } of timed moves: their total in any Window seconds is capped at Cap x Window
-- Every number is in Config/Movesets.Pressure. The effects below are no-ops outside a Duel (Solo / Co-op have no opponent).
local Balance = require(script.Parent.Parent.Config.Balance)
local Data = require(script.Parent.Parent.Config.Movesets)
local Economy = require(script.Parent.Economy)
local Formulas = require(script.Parent.Formulas)

local Duel = {}

local GRUNT_GAP = 0.5 -- seconds between two Grunts of one raid

-- The budget check. Returns the scale (1, or 0.5 above the meter threshold) and the allowed seconds (<= `secs`, 0 for an instant
-- move), or nil when the seat is immune to this kind or its uptime budget is spent.
function Duel.Allow(victim, kind: string, secs: number, now: number): (number?, number?)
	local P = Data.Pressure
	victim.pressImmune = victim.pressImmune or {}
	if (victim.pressImmune[kind] or 0) > now then
		return nil, nil
	end
	local meter = math.max(0, (victim.pressure or 0) - P.Decay * (now - (victim.pressAt or now)))
	local scale = if meter >= P.HalveAt then 0.5 else 1
	secs *= scale
	if secs > 0 then
		local kept, used = {}, 0
		for _, entry in victim.pressLog or {} do
			if entry.at > now - P.Window then
				table.insert(kept, entry)
				used += entry.dur
			end
		end
		victim.pressLog = kept
		local left = P.Cap * P.Window - used
		if left < P.MinSecs then
			return nil, nil
		end
		secs = math.min(secs, left)
		table.insert(kept, { at = now, dur = secs })
	end
	victim.pressure, victim.pressAt = meter + P.Gain, now
	victim.pressImmune[kind] = now + secs + P.Immunity
	return scale, secs
end

-- The opponent seat of a Duel mover, or nil outside a Duel.
local function opponent(ctx): (any?, number?)
	if ctx.state.mode ~= "Duel" then
		return nil, nil
	end
	local index = 3 - ctx.index
	return ctx.env.seat(ctx.state, index), index
end

-- The opponent seat, its index, the budget scale and the allowed seconds; nil when there is no opponent or the budget says no.
local function target(ctx, kind: string, secs: number): (any?, number?, number?, number?)
	local seat, index = opponent(ctx)
	if seat == nil then
		return nil, nil, nil, nil
	end
	local scale, left = Duel.Allow(seat, kind, secs, ctx.now)
	return seat, index, scale, left
end

local function note(ctx, kind: string, index: number, secs: number, scale: number, cells: { number }?)
	ctx.extra = ctx.extra or {}
	ctx.extra.Pr = { Kind = kind, Seat = index, Secs = secs, Scale = scale, Cells = cells }
	ctx.state.out.dirty = true
end

local function pick(rng, list: { number }, n: number): { number }
	local pool, out = table.clone(list), {}
	for _ = 1, math.min(n, #pool) do
		local at = rng:NextInteger(1, #pool)
		table.insert(out, pool[at])
		pool[at] = pool[#pool]
		pool[#pool] = nil
	end
	return out
end

local function free(seat, now: number): { number }
	local cells = {}
	for cell = 1, Balance.BoardCells do
		local die = seat.board[cell]
		if die and not die.lockedBy and not (die.lockedUntil and now < die.lockedUntil) then
			table.insert(cells, cell)
		end
	end
	return cells
end

-- Each function: (ctx, e, rng, tag) with the effect table `e` from Config/Movesets.
Duel.FX = {}

function Duel.FX.DLock(ctx, e, rng, tag)
	local seat, index, scale, secs = target(ctx, "Lock", tag("dur", e.secs))
	if not scale then
		return
	end
	local cells = pick(rng, free(seat, ctx.now), math.max(1, math.floor((e.n or 1) * scale)))
	for _, cell in cells do
		seat.board[cell].lockedUntil = ctx.now + secs
	end
	note(ctx, "Lock", index, secs, scale, cells)
end

function Duel.FX.DPipDown(ctx, e, _rng, _tag)
	local seat, index, scale = target(ctx, "PipDown", 0)
	if not scale then
		return
	end
	local cells = {}
	for cell = 1, Balance.BoardCells do
		if seat.board[cell] and seat.board[cell].pip > 1 then
			table.insert(cells, cell)
		end
	end
	table.sort(cells, function(a, b)
		local pa, pb = seat.board[a].pip, seat.board[b].pip
		return if pa ~= pb then pa > pb else a < b -- the highest pip first
	end)
	local done = {}
	for i = 1, math.min(#cells, math.max(1, math.floor((e.n or 1) * scale))) do
		seat.board[cells[i]].pip -= 1
		table.insert(done, cells[i])
	end
	note(ctx, "PipDown", index, 0, scale, done)
end

function Duel.FX.DGrunts(ctx, e, _rng, _tag)
	local _, index, scale = target(ctx, "Grunts", 0)
	if not scale then
		return
	end
	local n = math.max(1, math.floor((e.n or 1) * scale))
	for i = 1, n do
		table.insert(
			ctx.state.pending,
			{ at = ctx.now + GRUNT_GAP * (i - 1), dist = 0, kind = "Grunt", seat = index, hpMul = e.hpMul }
		)
	end
	note(ctx, "Grunts", index, 0, scale, nil)
	ctx.extra.Pr.Count = n
end

function Duel.FX.DSilence(ctx, e, _rng, tag)
	local seat, index, scale, secs = target(ctx, "Silence", tag("dur", e.secs))
	if not scale then
		return
	end
	seat.silencedUntil = math.max(seat.silencedUntil or 0, ctx.now + secs)
	note(ctx, "Silence", index, secs, scale, nil)
end

function Duel.FX.DDrain(ctx, e, _rng, tag)
	local seat, index, scale = target(ctx, "Drain", 0)
	if not scale then
		return
	end
	local summon = Formulas.SummonCost(seat.summons)
	local take = math.min(tag("mp", e.cost) * summon * scale, math.max(0, seat.mp - summon)) -- never below one summon
	if take > 0 then
		Economy.TryChange(seat, "mp", -take)
	end
	note(ctx, "Drain", index, 0, scale, nil)
	ctx.extra.Pr.Mp = take
end

function Duel.FX.DHaste(ctx, e, _rng, tag)
	local _, index, scale, secs = target(ctx, "Haste", tag("dur", e.secs))
	if not scale then
		return
	end
	local mul = 1 + math.min(tag("buff", e.amount), Data.Pressure.MaxHaste) * scale
	for _, enemy in ctx.state.enemies do
		if enemy.hp > 0 and enemy.seat == index and (enemy.rush or 1) < mul then
			enemy.rush, enemy.rushUntil = mul, ctx.now + secs
			ctx.env.refreshSpeed(ctx.state, enemy, ctx.now)
		end
	end
	note(ctx, "Haste", index, secs, scale, nil)
end

function Duel.FX.DSwap(ctx, _e, rng, _tag)
	local seat, index, scale = target(ctx, "Swap", 0)
	if not scale then
		return
	end
	local cells = free(seat, ctx.now)
	if #cells < 2 then
		return
	end
	local two = pick(rng, cells, 2)
	seat.board[two[1]], seat.board[two[2]] = seat.board[two[2]], seat.board[two[1]] -- the dice keep their ids
	note(ctx, "Swap", index, 0, scale, two)
end

return Duel
