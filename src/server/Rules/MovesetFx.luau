-- Phase 3 vocabulary of the Moveset engine (docs/MOVESET_AUTHORING.md): board geometry and conditions for Passive rows, and the
-- effects Freeze, Root, Seal, Link, Curse, Exec, Pull, Burn, Poison, Zone, Emp, Recoil, Free, Life, Pip, Spawn, Swap, Rotate, Morph,
-- Wild, Reset, Mimic. Pure and deterministic like Rules/Moveset (random picks use its own stream); every effect is data-driven.
-- `H` = the helper table Rules/Moveset passes in: { deal, lane, ref, T, R, N, pickOne, recipients, rng, mateOf, mvOf, newCtx, run, ... }.
-- Marker extras (state.out.F record of the move): Cl = {cells touched}, Sw = {A, B} swapped cells, Zn = {Id, At, Radius, Until} a ground
-- zone (End = true when it ends), Mo = {Cell, From, To} a morph.
local Abilities = require(script.Parent.Abilities)
local Board = require(script.Parent.Board)
local Balance = require(script.Parent.Parent.Config.Balance)
local Data = require(script.Parent.Parent.Config.Movesets)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local More = { FX = {} }
local FX = More.FX

-- Geometry and conditions --------------------------------------------------------------------------------------------------------

local function rowOf(cell: number): number
	return (cell - 1) // Layout.COLS
end

local function colOf(cell: number): number
	return (cell - 1) % Layout.COLS
end

-- True when a Passive row of the die at `src` reaches the die at `at`.
function More.Applies(who: string?, src: number, at: number): boolean
	if who == nil or who == "Self" then
		return src == at
	elseif who == "All" then
		return true
	elseif who == "Row" then
		return rowOf(src) == rowOf(at)
	elseif who == "Col" then
		return colOf(src) == colOf(at)
	elseif who == "Nei" then
		return table.find(Board.Neighbours(src), at) ~= nil
	end
	return false
end

-- True when `enemy` carries a status of `kind` ("burn" / "poison") DoT that is still running.
local function dotOf(enemy, kind: string, now: number): boolean
	for _, d in enemy.dots or {} do
		if d[kind] and d.endsAt > now then
			return true
		end
	end
	return false
end

-- A standing condition (`when`) of the die at `cell`: Row / Col / Board full, Types = n different dice, Alone = no other die of its type, With = "S04" that die is on the board too.
-- Enemy-state conditions read the trigger's `target` (false when there is none): Slowed, Burning, Poisoned, Weakened (Weak running), Held (frozen / stunned) = true; Marked = n stacks (R01 hex).
function More.Cond(seat, cell: number, when: any, target: any?, now: number?): boolean
	if when.Slowed or when.Burning or when.Poisoned or when.Marked or when.Weakened or when.Held then
		local at = now or 0
		if
			target == nil
			or (when.Slowed and target.slowMul == nil)
			or (when.Marked and (target.hexStacks or 0) < when.Marked)
			or (when.Weakened and not (target.weak and target.weak.at > at))
			or (when.Held and not (target.frozen or target.stunned or target.held))
		then
			return false
		end
		if
			(when.Burning and not dotOf(target, "burn", now or 0))
			or (when.Poisoned and not dotOf(target, "poison", now or 0))
		then
			return false
		end
	end
	local board = seat.board
	if when.Row or when.Col then
		for c = 1, Balance.BoardCells do
			if (if when.Row then rowOf(c) == rowOf(cell) else colOf(c) == colOf(cell)) and not board[c] then
				return false
			end
		end
	end
	if when.Board then
		for c = 1, Balance.BoardCells do
			if not board[c] then
				return false
			end
		end
	end
	if when.With then
		local found = false
		for c = 1, Balance.BoardCells do
			found = found or (board[c] and board[c].type == when.With) or false
		end
		if not found then
			return false
		end
	end
	if when.Types or when.Alone then
		local seen, n, same = {}, 0, 0
		for c = 1, Balance.BoardCells do
			local die = board[c]
			if die then
				if not seen[die.type] then
					seen[die.type] = true
					n += 1
				end
				if board[cell] and die.type == board[cell].type then
					same += 1
				end
			end
		end
		if (when.Types and n < when.Types) or (when.Alone and same ~= 1) then
			return false
		end
	end
	return true
end

-- How many times a Passive row with `per` counts for the die at `cell` (1 without it), at most `max`.
More.PER = table.freeze({ Same = true, Empty = true, Types = true, Sewn = true })
function More.Per(seat, cell: number, p): number
	if p.per == nil then
		return 1
	end
	local board, seen, n = seat.board, {}, 0
	if p.per == "Sewn" then
		local sewn = board[cell].sewn
		return math.min(if sewn then #sewn else 0, p.max)
	end
	for c = 1, Balance.BoardCells do
		local die = board[c]
		if p.per == "Empty" then
			n += if die then 0 else 1
		elseif die and p.per == "Same" then
			n += if c ~= cell and die.type == board[cell].type then 1 else 0
		elseif die and p.per == "Types" and not seen[die.type] then
			seen[die.type] = true
			n += 1
		end
	end
	return math.min(n, p.max)
end

-- The dice an effect's `who` names: { {seat, cell, die} }. Self = the mover (the merged die for Merged), Trig = the die at the trigger's
-- cell (a summon / merge), Nei, Row, Col, All, High / Low (extreme pip, the mover excluded), Rand (n of the others), Mate (teammate board).
function More.Dice(ctx, H, who: string?, n: number?): { any }
	local seat, list = ctx.seat, {}
	local function add(s, c: number)
		local die = s.board[c]
		if die then
			table.insert(list, { seat = s, cell = c, die = die })
		end
	end
	who = who or "Self"
	if who == "Self" or who == "Merged" then
		add(seat, ctx.cell)
	elseif who == "Trig" then
		if ctx.trigCell then
			add(seat, ctx.trigCell)
		elseif ctx.pick and ctx.pick.cell then -- a Tap with pick = "Cell" / "Cells": the chosen dice
			add(seat, ctx.pick.cell)
			if ctx.pick.cell2 then
				add(seat, ctx.pick.cell2)
			end
		end
	elseif who == "Nei" then
		for _, c in Board.Neighbours(ctx.cell) do
			add(seat, c)
		end
	elseif who == "Row" or who == "Col" then
		for c = 1, Balance.BoardCells do
			if if who == "Row" then rowOf(c) == rowOf(ctx.cell) else colOf(c) == colOf(ctx.cell) then
				add(seat, c)
			end
		end
	elseif who == "All" then
		for c = 1, Balance.BoardCells do
			add(seat, c)
		end
	elseif who == "Mate" then
		local mate = H.mateOf(ctx)
		for c = 1, if mate then Balance.BoardCells else 0 do
			add(mate, c)
		end
	elseif who == "High" or who == "Low" then
		local best
		for c = 1, Balance.BoardCells do
			local die = seat.board[c]
			if die and c ~= ctx.cell then
				if
					best == nil
					or (if who == "High" then die.pip > seat.board[best].pip else die.pip < seat.board[best].pip)
				then
					best = c
				end
			end
		end
		if best then
			add(seat, best)
		end
	elseif who == "Rand" then
		local cells = {}
		for c = 1, Balance.BoardCells do
			if seat.board[c] and c ~= ctx.cell then
				table.insert(cells, c)
			end
		end
		local rng = H.rng(ctx.state)
		for _ = 1, math.min(n or 1, #cells) do
			local at = rng:NextInteger(1, #cells)
			add(seat, cells[at])
			cells[at] = cells[#cells]
			cells[#cells] = nil
		end
	end
	return list
end

local function cellsNote(ctx, list)
	local cells = {}
	for i, entry in list do
		cells[i] = entry.cell
	end
	ctx.extra = ctx.extra or {}
	ctx.extra.Cl = cells
end

-- Status-only move markers still need the actual recipients for their client effects.
function More.VisualEnemy(ctx, enemy)
	ctx.extra = ctx.extra or {}
	local ids = ctx.extra.VisualIds or {}
	ctx.extra.VisualIds = ids
	if #ids < Data.MaxMarkerIds and not table.find(ids, enemy.id) then
		table.insert(ids, enemy.id)
	end
end

-- Enemy statuses -------------------------------------------------------------------------------------------------------------------

function FX.Freeze(ctx, e, H)
	for _, enemy in H.recipients(ctx, e) do
		if enemy.hp > 0 then
			if enemy.kind == "Boss" then
				if e.bossSlow then
					Abilities.Slow(
						ctx.env,
						ctx.state,
						enemy,
						H.T(ctx, "buff", e.bossSlow),
						H.T(ctx, "dur", e.secs),
						ctx.now
					)
				end
			else
				Abilities.Freeze(ctx.env, ctx.state, enemy, H.T(ctx, "dur", e.secs), ctx.now)
			end
			ctx.env.updateEnemy(ctx.state, enemy)
			local trackFreeze = (ctx.die.type == "R05" and ctx.move.id == "fog")
				or (ctx.die.type == "L07" and ctx.move.id == "panic")
			if trackFreeze and (enemy.kind ~= "Boss" or e.bossSlow) then
				More.VisualEnemy(ctx, enemy)
			end
		end
	end
end

-- Root: a freeze that works once per enemy for life (the same flag as the Spirit Rope die), never on a boss.
function FX.Root(ctx, e, H)
	for _, enemy in H.recipients(ctx, e) do
		if enemy.kind ~= "Boss" and enemy.hp > 0 and not enemy.rooted then
			enemy.rooted = true
			Abilities.Freeze(ctx.env, ctx.state, enemy, H.T(ctx, "dur", e.secs), ctx.now)
			ctx.env.updateEnemy(ctx.state, enemy)
			table.insert(ctx.victims, enemy)
		end
	end
end

-- Seal: a boss that is not mid-cast waits `secs` longer for its next ability.
function FX.Seal(ctx, e, H)
	for _, enemy in H.recipients(ctx, e) do
		local ab = enemy.ability
		if enemy.kind == "Boss" and ab and ab.phase == "idle" then
			ab.castAt = math.max(ab.castAt, ctx.now + H.T(ctx, "dur", e.secs))
			table.insert(ctx.victims, enemy)
		end
	end
end

-- Link: the target and its nearest `count - 1` non-boss lane mates share `share` of every hit for `secs` (Match.damage spreads it).
function FX.Link(ctx, e, H)
	local first = ctx.target or ctx.enemy or ctx.pick and ctx.pick.enemy or H.pickOne(ctx, "Front", H.lane(ctx))
	if first == nil or first.kind == "Boss" then
		return
	end
	local list = {}
	for _, enemy in H.lane(ctx) do
		if enemy ~= first and enemy.kind ~= "Boss" and enemy.seat == first.seat then
			table.insert(list, enemy)
		end
	end
	table.sort(list, function(a, b)
		local da, db = math.abs(a.dist - first.dist), math.abs(b.dist - first.dist)
		return if da == db then a.id < b.id else da < db
	end)
	local link = { at = ctx.now + H.T(ctx, "dur", e.secs), share = H.T(ctx, "share", e.share), members = { first } }
	for i = 1, math.min(H.N(ctx, e.count or 2) - 1, #list) do
		table.insert(link.members, list[i])
	end
	for _, enemy in link.members do
		enemy.mvLink = link
		enemy.linkUntil = link.at
		ctx.env.updateEnemy(ctx.state, enemy)
		table.insert(ctx.victims, enemy)
	end
end

-- Curse: damage taken is amplified by `amount` per stack (up to `stacks`), and `store` of what it takes is dealt again when it ends.
function FX.Curse(ctx, e, H)
	local amount, at = H.T(ctx, "buff", e.amount or 0), ctx.now + H.T(ctx, "dur", e.secs)
	for _, enemy in H.recipients(ctx, e) do
		if enemy.hp > 0 then
			local c = enemy.curse
			if c == nil or ctx.now >= c.at then
				c = { n = 0, amount = amount, at = at, store = e.store or 0, stored = 0 }
				enemy.curse = c
			end
			c.n = math.min(e.stacks or 1, c.n + 1)
			c.amount, c.at, c.store = math.max(c.amount, amount), math.max(c.at, at), math.max(c.store, e.store or 0)
			ctx.env.updateEnemy(ctx.state, enemy)
			table.insert(ctx.victims, enemy)
		end
	end
end

-- Exec: a non-boss under `pct` of its max hp dies; a boss takes `bossPct` of its max hp instead.
function FX.Exec(ctx, e, H)
	local list = if e.to == nil and e.shape ~= "Target" then H.lane(ctx) else H.recipients(ctx, e)
	local limit = H.T(ctx, "pct", e.pct)
	for _, enemy in list do
		if enemy.hp > 0 then
			if enemy.kind == "Boss" then
				if e.bossPct then
					H.deal(ctx, enemy, enemy.maxHp * e.bossPct * (enemy.pctMul or 1))
				end
			elseif enemy.hp <= enemy.maxHp * limit then
				H.deal(ctx, enemy, enemy.hp)
				-- Executed enemies may despawn before the Eclipse flash reaches the client.
				if enemy.hp <= 0 and ctx.die.type == "L03" and ctx.move.id == "eclipse" then
					ctx.extra = ctx.extra or {}
					ctx.extra.ExecAt = ctx.extra.ExecAt or {}
					if #ctx.extra.ExecAt < Data.MaxMarkerIds then
						table.insert(ctx.extra.ExecAt, { Seat = enemy.seat, At = enemy.dist })
					end
				end
			end
		end
	end
end

-- Pull: pushes enemies back along the lane by `frac` of its length (a rewind); a boss only moves by `bossMul` of that (default: not at all).
function FX.Pull(ctx, e, H)
	for _, enemy in H.recipients(ctx, e) do
		local frac = H.T(ctx, "frac", e.frac) * (if enemy.kind == "Boss" then e.bossMul or 0 else 1)
		local ready = e.gap == nil or (enemy.tugImmuneUntil or 0) <= ctx.now -- `gap`: seconds before this enemy can be tugged again, by any die
		if enemy.hp > 0 and frac > 0 and ready then
			if e.gap then
				enemy.tugImmuneUntil = ctx.now + e.gap
			end
			Abilities.Rewind(ctx.env, ctx.state, enemy, frac, ctx.now)
			table.insert(ctx.victims, enemy)
		end
	end
end

-- Burn / Poison: a bleed that shows its own status icon (StatusStamps reads dot.burn / dot.poison).
local function dot(flag: string)
	return function(ctx, e, H)
		local key = "m" .. ctx.index .. "." .. ctx.die.id .. ctx.move.id .. flag
		for _, enemy in H.recipients(ctx, e) do
			if enemy.hp > 0 then
				enemy.dots = enemy.dots or {}
				enemy.dots[key] = {
					dps = H.ref(ctx, enemy) * H.T(ctx, "dmg", e.dps) * (1 + (ctx.die.tDot or 0)),
					endsAt = ctx.now + H.T(ctx, "dur", e.secs),
					[flag] = true,
					stacks = e.stacks,
				}
				ctx.env.updateEnemy(ctx.state, enemy)
				if
					(ctx.die.type == "R06" and ctx.move.id == "nightbloom" and flag == "poison")
					or (ctx.die.type == "R08" and ctx.move.id == "rage" and flag == "burn")
				then
					More.VisualEnemy(ctx, enemy)
				end
			end
		end
	end
end
FX.Burn, FX.Poison = dot("burn"), dot("poison")

-- Zones -----------------------------------------------------------------------------------------------------------------------------

-- Zone: a ground strip that stays on the lane at the anchor's place for `secs`, ticking `dps` (x the reference hit per second) and a
-- slow on every enemy inside (state.zones, ticked by TickZones). A seat keeps at most Movesets.MaxZones; the oldest ends first.
function FX.Zone(ctx, e, H)
	local anchor = if e.at == "Front"
		then H.pickOne(ctx, "Front", H.lane(ctx))
		elseif e.at == "Pick" then ctx.pick and ctx.pick.enemy
		else ctx.target or ctx.enemy
	anchor = anchor or H.pickOne(ctx, "Front", H.lane(ctx))
	if anchor == nil then
		return
	end
	local state = ctx.state
	state.zones = state.zones or {}
	state.nextZone = (state.nextZone or 0) + 1
	local zone = {
		id = state.nextZone,
		index = ctx.index,
		lane = anchor.seat,
		at = anchor.dist,
		radius = H.R(ctx, e.radius),
		untilAt = ctx.now + H.T(ctx, "dur", e.secs),
		hit = if e.dps then H.ref(ctx, anchor) * H.T(ctx, "dmg", e.dps) else 0,
		slow = if e.slow then H.T(ctx, "buff", e.slow) else nil,
		owner = ctx.die.type,
		cell = ctx.cell,
		pip = ctx.die.pip,
		cfg = ctx.cfg,
		tr = ctx.tr,
		nextAt = ctx.now + Data.ZoneTick,
	}
	local mine = {}
	for _, z in state.zones do
		if z.index == ctx.index then
			table.insert(mine, z)
		end
	end
	if #mine >= Data.MaxZones then
		mine[1].untilAt = ctx.now -- the oldest ends at the next tick
	end
	table.insert(state.zones, zone)
	ctx.extra = ctx.extra or {}
	ctx.extra.Zn = { Id = zone.id, Seat = zone.lane, At = zone.at, Radius = zone.radius, Until = zone.untilAt }
end

-- Ticks every ground zone (Moveset.Tick calls it once per Step): damage and slow to the enemies inside, end the finished ones.
function More.TickZones(env, state, now: number, H)
	local zones = state.zones
	if zones == nil or #zones == 0 then
		return
	end
	local kept = {}
	for _, z in zones do
		local fired = 0
		while z.nextAt <= now and z.nextAt <= z.untilAt and fired < 4 do
			fired += 1
			local at = z.nextAt
			z.nextAt += Data.ZoneTick
			for _, enemy in state.enemies do
				if enemy.hp > 0 and enemy.seat == z.lane and math.abs(enemy.dist - z.at) <= z.radius then
					if z.hit > 0 then
						local amount = math.max(1, math.floor(z.hit * Data.ZoneTick + 0.5))
						local before = enemy.hp
						env.damage(state, enemy, amount)
						env.impactOnly(state, z.index, z.cell, z.owner, z.pip, enemy, before)
						local seat = env.seat(state, z.index)
						seat.damageDealt = (seat.damageDealt or 0) + math.min(amount, math.max(0, before))
						H.bump(seat, z.owner .. ".zone", 0, amount)
						if enemy.hp <= 0 and not enemy.lastHit then
							-- Pyre may splash from a zone. Keep presentation ownership separate from quest credit.
							enemy.lastHit = {
								seat = z.index,
								cell = z.cell,
								ab = z.cfg,
								tr = z.tr,
								amount = amount,
								fxOwner = z.owner,
							}
						end
					end
					if z.slow and enemy.hp > 0 then
						Abilities.Slow(env, state, enemy, z.slow, Data.ZoneTick * 2, at)
						env.updateEnemy(state, enemy)
					end
				end
			end
		end
		if now >= z.untilAt then
			H.marker(
				state,
				z.index,
				z.owner,
				z.owner .. ".zoneEnd",
				{ Zn = { Id = z.id, Seat = z.lane, At = z.at, Radius = z.radius, End = true } }
			)
		else
			table.insert(kept, z)
		end
	end
	state.zones = kept
end

-- Dice buffs and the board ------------------------------------------------------------------------------------------------------------

-- Emp: +damage on the dice `who` names for `secs`; the strongest source wins, never stacks.
function FX.Emp(ctx, e, H)
	local add, at = H.T(ctx, "buff", e.add), ctx.now + H.T(ctx, "dur", e.secs)
	local list = More.Dice(ctx, H, e.who, e.n)
	for _, entry in list do
		local die = entry.die
		if die.empUntil == nil or ctx.now >= die.empUntil or add > (die.emp or 0) then
			die.emp, die.empUntil = add, at
		end
	end
	cellsNote(ctx, list)
end

-- Recoil: a self-cost, every die of the seat attacks `amount` slower for `secs`.
function FX.Recoil(ctx, e, H)
	local amount, at = H.T(ctx, "buff", e.amount), ctx.now + H.T(ctx, "dur", e.secs)
	for cell = 1, Balance.BoardCells do
		local die = ctx.seat.board[cell]
		if die then
			die.recoil, die.recoilUntil = amount, at
		end
	end
end

-- Free: the next `n` summons cost nothing (the cost curve still advances).
function FX.Free(ctx, e, _H)
	ctx.seat.freeSummons = math.min(3, (ctx.seat.freeSummons or 0) + (e.n or 1))
	ctx.state.out.dirty = true
end

-- Life: restores `n` lives up to the starting lives, at most `cap` per match per move.
function FX.Life(ctx, e, _H)
	local state, seat = ctx.state, ctx.seat
	local owner = if state.mode == "Duel" then seat else state
	local key = ctx.die.type .. "." .. ctx.move.id
	seat.lifeGiven = seat.lifeGiven or {}
	local room = math.min((e.cap or e.n or 1) - (seat.lifeGiven[key] or 0), Balance.StartLives - owner.lives, e.n or 1)
	if room > 0 then
		owner.lives += room
		seat.lifeGiven[key] = (seat.lifeGiven[key] or 0) + room
		state.out.dirty = true
	end
end

-- Pip: +n pips (up to the maximum) to the dice `who` names.
function FX.Pip(ctx, e, H)
	local list = More.Dice(ctx, H, e.who, e.count)
	for _, entry in list do
		entry.die.pip = math.min(Board.MAX_PIP, entry.die.pip + (e.n or 1))
	end
	cellsNote(ctx, list)
	ctx.state.out.dirty = true
end

-- Spawn: `n` free pip-1 dice of random deck types on empty cells (they never count as summons).
function FX.Spawn(ctx, e, H)
	local seat = ctx.seat
	local rng, cells = H.rng(ctx.state), {}
	local empty = Board.EmptyCells(seat.board)
	for _ = 1, math.min(e.n or 1, #empty) do
		local at = rng:NextInteger(1, #empty)
		local cell = empty[at]
		empty[at] = empty[#empty]
		empty[#empty] = nil
		-- A hatch copies only the result type. No second merge, paid summon, or mirror trigger.
		local typeId = if e.copyResult or e.own
			then seat.board[ctx.cell].type
			else seat.deck[rng:NextInteger(1, #seat.deck)]
		if Board.Summon(seat.board, cell, typeId, seat.nextDieId) then
			seat.board[cell].cd = ctx.now
			seat.nextDieId += 1
			table.insert(cells, cell)
		end
	end
	ctx.extra = ctx.extra or {}
	ctx.extra.Cl = cells
	ctx.state.out.dirty = true
end

-- The cell of the seat's lowest die of at most `pip` pips besides the one at `self`, or nil.
function More.Food(seat, self: number, pip: number, now: number, locked): number?
	local food
	for c = 1, Balance.BoardCells do
		local die = seat.board[c]
		if die and c ~= self and die.pip <= pip and not locked(die, now) then
			if food == nil or die.pip < seat.board[food].pip then
				food = c
			end
		end
	end
	return food
end

-- Eat: removes the die More.Food names and feeds the meter `key` by `add`. With `must` a Tap is refused while there is none (Moveset.Cast).
function FX.Eat(ctx, e, H)
	local food = More.Food(ctx.seat, ctx.cell, e.pip, ctx.now, H.locked)
	if food == nil then
		return
	end
	ctx.seat.board[food] = false
	if e.key then
		local meter, max = H.metersOf(ctx.seat, ctx.die.type), H.defOf(ctx.die.type).meters[e.key].max
		meter[e.key] = math.min(max, (meter[e.key] or 0) + e.add)
	end
	ctx.extra = ctx.extra or {}
	ctx.extra.Cl = { food }
	ctx.state.out.dirty = true
end

-- Remold: the highest die that has no partner takes the type of another die with the same pips, so the two can merge.
function FX.Remold(ctx, _e, H)
	local board, best, into = ctx.seat.board, nil, nil
	for c = 1, Balance.BoardCells do
		local die = board[c]
		if die and c ~= ctx.cell and not H.locked(die, ctx.now) and die.pip < Board.MAX_PIP then
			if best == nil or die.pip > board[best].pip then
				local partner, other = false, nil
				for d = 1, Balance.BoardCells do
					local mate = board[d]
					if mate and d ~= c and mate.pip == die.pip then
						partner = partner or mate.type == die.type
						other = other or mate.type
					end
				end
				if other and not partner then
					best, into = c, other
				end
			end
		end
	end
	if best then
		ctx.extra = ctx.extra or {}
		ctx.extra.Mo = { Cell = best, From = board[best].type, To = into }
		Board.Retype(board[best], into)
		ctx.state.out.dirty = true
	end
end

-- Swap: two cells of the seat trade places (a chosen pair, else this die and a random other die). A locked die never moves.
function FX.Swap(ctx, _e, H)
	local board = ctx.seat.board
	local a, b = ctx.cell, nil
	if ctx.pick and ctx.pick.cell and ctx.pick.cell2 then
		a, b = ctx.pick.cell, ctx.pick.cell2
	else
		local cells = {}
		for c = 1, Balance.BoardCells do
			if board[c] and c ~= a and not board[c].lockedBy then
				table.insert(cells, c)
			end
		end
		b = cells[H.rng(ctx.state):NextInteger(1, math.max(1, #cells))]
	end
	if b == nil or a == b or (board[a] and board[a].lockedBy) or (board[b] and board[b].lockedBy) then
		ctx.aborted = ctx.pick ~= nil -- a tap with nothing to swap spends no cooldown
		return
	end
	board[a], board[b] = board[b], board[a]
	if not (ctx.pick and ctx.pick.cell) then
		ctx.cell = b -- this die moved: its later effects (neighbours, row) read its new cell
	end
	ctx.extra = ctx.extra or {}
	ctx.extra.Sw = { A = a, B = b }
	ctx.state.out.dirty = true
end

-- Rotate: the dice of one row (the chosen row, else this die's row) shift `n` cells to the right, the last wrapping to the first.
function FX.Rotate(ctx, e, _H)
	local board = ctx.seat.board
	local row = if ctx.pick and ctx.pick.row then ctx.pick.row - 1 else rowOf(ctx.cell)
	local first, cols = row * Layout.COLS + 1, Layout.COLS
	local dice = {}
	for i = 0, cols - 1 do
		dice[i] = board[first + i]
		if dice[i] and dice[i].lockedBy then
			return
		end
	end
	local n = (e.n or 1) % cols
	for i = 0, cols - 1 do
		board[first + (i + n) % cols] = dice[i]
	end
	ctx.extra = ctx.extra or {}
	ctx.extra.Cl = { first, first + cols - 1 }
	ctx.state.out.dirty = true
end

-- Morph: this die takes the type of another (the chosen neighbour, else a random one) for `secs` (no secs = for good). Its counters reset;
-- Moveset.Tick turns it back. Merging a morphed die re-rolls its type as usual.
function FX.Morph(ctx, e, H)
	local die, board = ctx.die, ctx.seat.board
	if board[ctx.cell] ~= die then
		ctx.aborted = true -- a die sewn into another one has no body of its own to change
		return
	end
	local from
	if ctx.pick and ctx.pick.cell then
		from = board[ctx.pick.cell]
		if e.adj and not table.find(Board.Neighbours(ctx.cell), ctx.pick.cell) then
			return
		end
	else
		local others = {}
		for _, c in Board.Neighbours(ctx.cell) do
			if board[c] and board[c].type ~= die.type then
				table.insert(others, board[c])
			end
		end
		from = others[H.rng(ctx.state):NextInteger(1, math.max(1, #others))]
	end
	if from == nil or from == die or from.type == die.type then
		ctx.aborted = ctx.pick ~= nil -- a tap with nothing to copy spends no cooldown
		return
	end
	die.morphFrom = die.morphFrom or die.type
	die.morphUntil = if e.secs then ctx.now + H.T(ctx, "dur", e.secs) else nil
	ctx.extra = ctx.extra or {}
	ctx.extra.Mo = { Cell = ctx.cell, From = die.type, To = from.type }
	die.type, die.hits, die.mv, die.nextAt = from.type, 0, nil, nil
	ctx.state.out.dirty = true
end

-- Reverts the morphs that ended (Moveset.Tick, per seat).
function More.TickMorph(state, seat, now: number)
	for cell = 1, Balance.BoardCells do
		local die = seat.board[cell]
		if die and die.morphFrom and die.morphUntil and now >= die.morphUntil then
			die.type, die.morphFrom, die.morphUntil = die.morphFrom, nil, nil
			die.hits, die.mv, die.nextAt = 0, nil, nil
			state.out.dirty = true -- else the client keeps drawing the copied type, and a pair that looks equal is refused
		end
	end
end

-- Wild: the die at the trigger's cell (the summoned die) becomes a wildcard that merges with any die of its pip (until it is used).
function FX.Wild(ctx, _e, _H)
	local die = if ctx.trigCell then ctx.seat.board[ctx.trigCell] else nil
	if die then
		die.wild = true
		ctx.extra = ctx.extra or {}
		ctx.extra.Cl = { ctx.trigCell }
		ctx.state.out.dirty = true
	end
end

-- Reset: the timers of the dice `who` names fire again now (Moveset Cd moves, and the older dice's timers).
function FX.Reset(ctx, e, H)
	local list = More.Dice(ctx, H, e.who or "All")
	for _, entry in list do
		local die = entry.die
		local def = H.defOf(die.type)
		if def then
			local m = H.mvOf(die)
			for _, move in def.moves do
				if move.on == "Cd" then
					m.at[move.id] = ctx.now
					m.at[move.id .. "#cd"] = nil
				end
			end
		end
		for key in die.nextAt or {} do
			die.nextAt[key] = ctx.now
		end
	end
	cellsNote(ctx, list)
end

-- Mimic: runs again the most recent move of an adjacent die (the strongest recent one), as that die, on its own trigger target.
-- A mimicked move that itself mimics does nothing (found by the roster sim: two adjacent XL10 dice overflowed the stack).
function FX.Mimic(ctx, _e, H)
	if ctx.mimic then
		return -- a copied move never mimics again: two adjacent Mimic dice would recurse until the stack overflows
	end
	local last, cell
	for _, c in Board.Neighbours(ctx.cell) do
		local rec = if ctx.seat.lastRun then ctx.seat.lastRun[c] else nil
		if rec and (last == nil or rec.at > last.at) and ctx.seat.board[c] and ctx.seat.board[c].type == rec.type then
			last, cell = rec, c
		end
	end
	if last == nil or last.move.on == "Tap" or last.move.on == "Passive" then
		return
	end
	local die = ctx.seat.board[cell]
	local copy = H.newCtx(
		ctx.env,
		ctx.state,
		ctx.index,
		cell,
		die,
		ctx.env.cfgOf(ctx.seat, die.type),
		ctx.env.classMul(ctx.seat, die.type),
		ctx.env.trait(ctx.seat, die.type),
		ctx.now,
		ctx.reach
	)
	copy.target, copy.enemy, copy.amount, copy.mimic = last.target, last.enemy, last.amount, true
	H.run(copy, last.move)
end

return More
