-- Moveset engine (docs/MOVESET_FRAMEWORK.md, vocabulary docs/MOVESET_AUTHORING.md): runs the data in Config/Movesets (Shared/Movesets). Pure and deterministic like Match.Step: it
-- takes the clock from the caller and draws random picks from its own stream (state.moveRng), never the match rng.
--
-- Where the state lives (Board.Merge wipes a die, so anything that must survive a merge is on the SEAT):
--   seat.meters[typeId][key]   charge meters and flags (R-CH), seat.castAt[typeId] / seat.castGap   tap cooldowns,
--   seat.autoUlt               "Default" | "On" | "Off" (Auto Ultimate), seat.mvStats[move] = {n, dmg}  counters for the sim
--   die.mv                     per-die counters (Nth / Atk / Cd / cooldown / wave stamps), haste and the forced crit (wiped on merge)
--   enemy.weak, enemy.stunned  statuses; enemy.mvLane[move]   a Lane trigger already fired on this enemy
-- Rules: rows stack (a die runs every move whose pip <= its pip); damage a move deals never triggers another move (a proc never
-- triggers a proc); bosses are never stunned. Replication: a move that fires emits one marker record on state.out.F
-- ({Id = 0, Type, Cell, Seat, Mv = "C01.fill", Ids = victims, Tg = trigger target, Mt = the die type's meters}) for the client.
-- `env` = Match's helper table: { damage, recordPip, refreshSpeed, updateEnemy, pathLength, seat, reach, cfgOf, classMul, trait }.
-- Phase 2: event triggers (Moveset.Fire, called by Match), board-free shadow allies (seat.shadows), % damage, Gather, window stamps
-- (die.mv.fd), teammate boons (positive only) and the Duel pressure moves (Rules/MovesetDuel). Marker extras: Sh (shadow), Pr (pressure).
local Abilities = require(script.Parent.Abilities)
local Board = require(script.Parent.Board)
local Economy = require(script.Parent.Economy)
local Formulas = require(script.Parent.Formulas)
local Duel = require(script.Parent.MovesetDuel)
local Balance = require(script.Parent.Parent.Config.Balance)
local Data = require(script.Parent.Parent.Config.Movesets)
local PipTiers = require(game:GetService("ReplicatedStorage").Shared.PipTiers)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local More = require(script.Parent.MovesetFx)

local Moveset = {}

local function tag(group: string, value: any): any
	if type(value) == "string" then
		return Data.Tags[group][value]
	end
	return value
end

-- The entry of a die (normalised: capstone moves joined, passives cached), or nil. A spec may inject an entry into Data.Dice.
local function defOf(typeId: string)
	local def = Data.Dice[typeId]
	if def and not def.ready then
		Data.Normalize(def)
	end
	return def
end

-- A number of a move, resolved from its tag and scaled by the die's capstone (ctx.sc = the capstone scale while a pip < 7 move runs
-- on a pip 7 die): T for a tagged number (counts stay whole numbers), R for a radius, N for a plain count.
local function T(ctx, group: string, value: any): any
	local v = tag(group, value)
	local s = ctx.sc and ctx.sc[group]
	if s and type(v) == "number" then
		v *= s
		if group == "count" then
			v = math.max(1, math.floor(v + 0.5))
		end
	end
	return v
end

local function R(ctx, value: number): number
	return value * (ctx.sc and ctx.sc.radius or 1)
end

local function N(ctx, value: number): number
	return if ctx.sc and ctx.sc.count then math.max(1, math.floor(value * ctx.sc.count + 0.5)) else value
end

-- A move is on when the die has its pip row and, for an Evo move (`evo` = 1 or 2), that evolution stage. An Evo move is a permanent
-- upgrade: it is on at any pip once the die is evolved (its pip 7 row in the data is only where it is listed). Every evolution also
-- opens the die's Tap one tier earlier (Data.TapPip).
local function active(seat, die, move): boolean
	local stage = seat.evo and seat.evo[die.type] or 0
	return (move.evo ~= nil or die.pip >= (if move.on == "Tap" then Data.TapPip(move, stage) else move.pip))
		and (move.evo or 0) <= stage
end

-- The capstone scale that applies to `move` for `die` (a pip 7 die scales every earlier row), or nil.
local function scaleOf(def, die, move)
	local cap = def and def.capstone
	return if cap and cap.scale and die.pip >= 7 and move.pip < 7 then cap.scale else nil
end

-- The cell of `die` on the seat's board (nil when it is not on it).
local function cellOf(seat, die): number?
	for cell = 1, Balance.BoardCells do
		if seat.board[cell] == die then
			return cell
		end
	end
	return nil
end

-- Bonus (damage, attack speed fractions) of a die from rows that are not moves: the generic PLACEHOLDER tiers of a die with NO entry in
-- Config/Movesets (PipTiers rows at pips 3 / 5 / 7 and its evolution stage); the evolution stat rows for every evolved die, entry or
-- not; every Passive row that reaches the die (its own and other dice's: who = Nei / Row / Col / All, when = a standing condition,
-- scaled by the capstone's `buff`); and a running Emp buff. Pure; Match reads it per attack (`cell` optional, found when omitted).
function Moveset.Bonus(seat, die, now: number?, cell: number?): (number, number)
	local def = defOf(die.type)
	local dmg, spd = 0, 0
	local evo = if seat.evo then seat.evo[die.type] or 0 else 0
	if def == nil then
		dmg, spd = PipTiers.Bonus(die.pip, evo)
	else -- an evolved die always gets the stat rows; its own Evo moves come on top (PipAbilities prints both)
		for _, row in PipTiers.Evo do
			if evo >= row.stage then
				dmg += row.dmg
				spd += row.spd
			end
		end
	end
	if die.emp and die.empUntil and (now or 0) < die.empUntil then
		dmg += die.emp
	end
	if seat.board then
		cell = cell or cellOf(seat, die)
		for src = 1, if cell then Balance.BoardCells else 0 do
			for _, from in Board.Bodies(seat.board[src]) do
				local sdef = defOf(from.type)
				for _, p in if sdef then sdef.passives else {} do
					if
						active(seat, from, p)
						and More.Applies(p.who, src, cell)
						and (p.when == nil or More.Cond(seat, src, p.when))
					then
						local k = ((scaleOf(sdef, from, p) or {}).buff or 1) * More.Per(seat, src, p)
						dmg += (p.dmg or 0) * k
						spd += (p.spd or 0) * k
					end
				end
			end
		end
	end
	return dmg, spd
end

-- Damage multiplier of a die's own Passive `vs` rows against an enemy kind (1 when none).
function Moveset.Vs(seat, die, kind: string, cell: number?): number
	local def = defOf(die.type)
	if def == nil or #def.passives == 0 then
		return 1
	end
	local sum = 0
	for _, p in def.passives do
		if
			p.vs
			and p.vs[kind]
			and active(seat, die, p)
			and (p.when == nil or More.Cond(seat, cell or cellOf(seat, die) or 1, p.when))
		then
			sum += p.vs[kind] * ((scaleOf(def, die, p) or {}).buff or 1) * More.Per(seat, cell or 1, p)
		end
	end
	return 1 + sum
end

-- Fraction off Power Up prices from Passive `pu` rows on the board (the best one wins, they never stack).
function Moveset.Discount(seat): number
	local best = 0
	for cell = 1, Balance.BoardCells do
		local die = seat.board[cell]
		local def = if die then defOf(die.type) else nil
		for _, p in if def then def.passives else {} do
			if p.pu and p.pu > best and active(seat, die, p) and (p.when == nil or More.Cond(seat, cell, p.when)) then
				best = p.pu
			end
		end
	end
	return best
end

local function mvOf(die)
	local m = die.mv
	if m == nil then
		m = { n = {}, at = {}, wv = {}, fd = {} } -- fd: when each move last fired (window stamps)
		die.mv = m
	end
	return m
end

local function metersOf(seat, typeId: string)
	seat.meters = seat.meters or {}
	local m = seat.meters[typeId]
	if m == nil then
		m = {}
		seat.meters[typeId] = m
	end
	return m
end

-- seat.mvStats[move] = {n = times fired, dmg = damage dealt}: counters for the simulator and the owner's tuning.
local function bump(seat, key: string, fired: number, dmg: number)
	seat.mvStats = seat.mvStats or {}
	local s = seat.mvStats[key]
	if s == nil then
		s = { n = 0, dmg = 0 }
		seat.mvStats[key] = s
	end
	s.n += fired
	s.dmg += dmg
end

local function rngOf(state)
	if state.moveRng == nil then
		state.moveRng = Random.new(state.runId * 7919 + 17)
	end
	return state.moveRng
end

-- Living enemies this die can reach.
local function lane(ctx): { any }
	local list = {}
	for _, e in ctx.state.enemies do
		if e.hp > 0 and ctx.reach(e) then
			table.insert(list, e)
		end
	end
	return list
end

-- The hit a move scales from: the shot that triggered it, else the die's plain hit on that enemy.
local function ref(ctx, enemy): number
	if ctx.amount then
		return ctx.amount
	end
	local id = ctx.die.type
	return Formulas.HitDamage(id, enemy.kind, 0, false, false, 0, ctx.cfg, ctx.classMul)
end

-- The one place a move hurts an enemy. Never fires a trigger. Records the enemy as a victim of the move.
local function deal(ctx, enemy, amount: number)
	amount = math.max(1, math.floor(amount + 1e-9))
	local before = enemy.hp
	ctx.env.damage(ctx.state, enemy, amount)
	ctx.seat.damageDealt = (ctx.seat.damageDealt or 0) + math.min(amount, math.max(0, before))
	if enemy.hp <= 0 and not enemy.lastHit then
		enemy.lastHit =
			{ seat = ctx.index, cell = ctx.cell, ab = ctx.cfg, tr = ctx.tr, amount = amount, die = ctx.die.type } -- kill attribution
	end
	bump(ctx.seat, ctx.die.type .. "." .. ctx.move.id, 0, amount)
	table.insert(ctx.victims, enemy)
end

local function pickOne(ctx, shape: string, list: { any })
	local alive = {}
	for _, e in list do
		if e.hp > 0 then
			table.insert(alive, e)
		end
	end
	if shape == "Rand" then
		return alive[rngOf(ctx.state):NextInteger(1, math.max(1, #alive))]
	end
	local best
	for _, e in alive do
		if
			best == nil
			or (shape == "Front" and e.dist > best.dist)
			or (shape == "Strong" and e.hp > best.hp)
			or (shape == "Weak" and e.hp < best.hp)
		then
			best = e
		end
	end
	return best
end

-- Enemies of the trigger's lane behind `at` (smaller path distance), nearest first.
local function behind(ctx, at, count: number): { any }
	local list = {}
	for _, e in lane(ctx) do
		if e ~= at and e.dist <= at.dist then
			table.insert(list, e)
		end
	end
	table.sort(list, function(a, b)
		return a.dist > b.dist
	end)
	return table.move(list, 1, math.min(count, #list), 1, {})
end

local function recipients(ctx, e): { any }
	local list
	if e.to == "victims" then
		list = table.clone(ctx.victims) -- a snapshot: Curse, Root, Seal and Pull append to ctx.victims while they iterate
	elseif e.to == "all" then
		list = lane(ctx)
	elseif e.to == "front" or e.to == "strong" or e.to == "weak" then
		list = { pickOne(ctx, e.to:gsub("^%l", string.upper), lane(ctx)) }
	elseif e.to == "pick" then
		list = { ctx.pick and ctx.pick.enemy }
	elseif e.to == "crosser" then
		list = { ctx.enemy } -- a Lane move's enemy (its target is nil)
	else
		list = { ctx.target or ctx.enemy } -- a Lane move has no target: its default recipient is the enemy that crossed (E07 rescue)
	end
	if e.kinds == nil and not e.weakened then
		return list
	end
	local kept = {}
	for _, enemy in list do
		local dread = not e.weakened or (enemy.weak ~= nil and enemy.weak.at > ctx.now) -- weakened = true keeps only enemies under a Weak
		if (e.kinds == nil or e.kinds[enemy.kind]) and dread then
			table.insert(kept, enemy)
		end
	end
	return kept
end

local FX = {}
local H = {} -- helpers handed to Rules/MovesetFx, filled below

function FX.Dmg(ctx, e)
	local seat, id = ctx.seat, ctx.die.type
	local mul = T(ctx, "dmg", e.mul) or 0
	if e.perKey then
		mul += (metersOf(seat, id)[e.perKey] or 0) * e.perMul
	end
	local shape = e.shape
	if shape == "All" then
		for _, enemy in lane(ctx) do
			deal(ctx, enemy, ref(ctx, enemy) * mul)
		end
	elseif shape == "Zone" then
		local at = ctx.target or ctx.enemy
		for _, enemy in if at then lane(ctx) else {} do
			if
				(enemy ~= at or e.self)
				and enemy.seat == at.seat
				and math.abs(enemy.dist - at.dist) <= R(ctx, e.radius)
			then
				deal(ctx, enemy, ref(ctx, enemy) * mul)
			end
		end
	elseif shape == "Chain" then
		local from = ctx.target or ctx.enemy or pickOne(ctx, "Front", lane(ctx))
		local seen = { [from or false] = true }
		if from and ctx.target == nil and ctx.enemy == nil then
			deal(ctx, from, ref(ctx, from) * mul) -- no shot hit it: the chain starts with a hit on the front enemy
		end
		for _ = 1, T(ctx, "count", e.count or 1) do
			local best
			for _, enemy in lane(ctx) do
				if from and enemy ~= from and not seen[enemy] and enemy.seat == from.seat then
					if best == nil or math.abs(enemy.dist - from.dist) < math.abs(best.dist - from.dist) then
						best = enemy
					end
				end
			end
			if best == nil then
				break
			end
			seen[best], from = true, best
			deal(ctx, best, ref(ctx, best) * mul)
		end
	elseif shape == "Behind" then
		if ctx.target then
			for _, enemy in behind(ctx, ctx.target, T(ctx, "count", e.count or 1)) do
				if e.over then
					if (ctx.overkill or 0) > 0 then
						deal(ctx, enemy, ctx.overkill * e.over)
					end
				else
					deal(ctx, enemy, ref(ctx, enemy) * mul)
				end
			end
		end
	elseif shape == "Pick" then
		local enemy = ctx.pick and ctx.pick.enemy
		if enemy and enemy.hp > 0 then
			deal(ctx, enemy, ref(ctx, enemy) * mul)
		end
	elseif shape == "Linked" then
		local link = if ctx.target then ctx.target.mvLink else nil
		for _, enemy in if link and ctx.now < link.at then link.members else {} do
			if enemy ~= ctx.target and enemy.hp > 0 then
				deal(ctx, enemy, ref(ctx, enemy) * mul)
			end
		end
	elseif shape == "Crosser" or shape == "Target" then
		local enemy = if shape == "Crosser" then ctx.enemy else ctx.target
		if enemy and enemy.hp > 0 then
			deal(ctx, enemy, ref(ctx, enemy) * mul)
		end
	else -- Front / Strong / Weak / Rand: `count` hits, each on a fresh pick
		local list = lane(ctx)
		for _ = 1, if e.per == "pip" then ctx.die.pip elseif e.count then T(ctx, "count", e.count) else 1 do
			local enemy = pickOne(ctx, shape, list)
			if enemy == nil then
				break
			end
			deal(ctx, enemy, ref(ctx, enemy) * mul)
		end
	end
	if e.spend then
		metersOf(seat, id)[e.spend] = 0
	end
end

function FX.Repeat(ctx, e)
	if ctx.target and ctx.target.hp > 0 then
		deal(ctx, ctx.target, ctx.amount * e.mul)
	end
end

function FX.Pierce(ctx, e)
	if ctx.target then
		for _, enemy in behind(ctx, ctx.target, N(ctx, e.count)) do
			deal(ctx, enemy, ctx.amount * e.mul)
		end
	end
end

function FX.Charge(ctx, e)
	ctx.state.out.dirty = true -- the State snapshot carries the meters (Moveset.View)
	local meter = metersOf(ctx.seat, ctx.die.type)
	local cap = defOf(ctx.die.type).meters[e.key].max
	local before = meter[e.key] or 0
	local after = math.min(cap, before + e.add)
	meter[e.key] = after
	if e.grant then
		meter[e.grant.key] = (meter[e.grant.key] or 0)
			+ math.floor(after / e.grant.every)
			- math.floor(before / e.grant.every)
	end
end

function FX.Haste(ctx, e)
	if e.who and e.who ~= "Self" then -- other dice: a boon (the strongest wins, never stacks)
		local add, at = T(ctx, "buff", e.add), ctx.now + T(ctx, "dur", e.secs)
		local list = More.Dice(ctx, H, e.who, e.n)
		for _, entry in list do
			local die = entry.die
			if die.boonUntil == nil or ctx.now >= die.boonUntil or add > (die.boon or 0) then
				die.boon, die.boonUntil = add, at
				if ctx.die.type == "R07" and ctx.move.id == "tempo" then
					ctx.extra = ctx.extra or {}
					local cells = ctx.extra.Cl or {}
					ctx.extra.Cl = cells
					if #cells < Balance.BoardCells and not table.find(cells, entry.cell) then
						table.insert(cells, entry.cell)
					end
				end
			end
		end
		return
	end
	local m = mvOf(ctx.die)
	local h
	if e.slot then -- a named slot keeps its own stacks and timer (Self hastes of two moves no longer overwrite each other)
		m.hasteSlots = m.hasteSlots or {}
		h = m.hasteSlots[e.slot]
	else
		h = m.haste
	end
	if h == nil or ctx.now >= h.at then
		h = { n = 0, at = 0, add = 0 }
		if e.slot then
			m.hasteSlots[e.slot] = h
		else
			m.haste = h
		end
	end
	h.n = math.min(e.stacks, h.n + 1)
	h.add, h.at = T(ctx, "buff", e.add), ctx.now + T(ctx, "dur", e.secs)
end

function FX.Weak(ctx, e)
	local amount, at = T(ctx, "buff", e.amount), ctx.now + T(ctx, "dur", e.secs)
	for _, enemy in recipients(ctx, e) do
		local mul = 1 + amount * (if enemy.kind == "Boss" then e.bossMul or 1 else 1)
		local w = enemy.weak
		if w == nil or ctx.now >= w.at or mul > w.mul then
			enemy.weak = { mul = mul, at = at } -- the strongest source wins, never stacks with itself
		elseif mul == w.mul then
			w.at = math.max(w.at, at)
		end
		ctx.env.updateEnemy(ctx.state, enemy)
		if ctx.die.type == "M01" and (ctx.move.id == "wyrm" or ctx.move.id == "sovereign") then
			More.VisualEnemy(ctx, enemy)
		elseif
			(ctx.die.type == "C09" and ctx.move.id == "mark") or (ctx.die.type == "L03" and ctx.move.id == "moonmark")
		then
			ctx.extra = ctx.extra or {}
			ctx.extra.VisualIds = { enemy.id } -- the cooldown mark has no shot target or damage victims
		end
	end
end

function FX.Slow(ctx, e)
	for _, enemy in recipients(ctx, e) do
		if enemy.hp > 0 then
			Abilities.Slow(ctx.env, ctx.state, enemy, T(ctx, "buff", e.amount), T(ctx, "dur", e.secs), ctx.now)
			ctx.env.updateEnemy(ctx.state, enemy)
			if ctx.die.type == "M01" and ctx.move.id == "terror" then
				More.VisualEnemy(ctx, enemy)
			elseif ctx.die.type == "C17" and ctx.move.id == "shout" then
				ctx.extra = ctx.extra or {}
				ctx.extra.VisualIds = { enemy.id } -- cooldown shout has no shot target or damage victims
			end
		end
	end
end

function FX.Stun(ctx, e)
	for _, enemy in recipients(ctx, e) do
		if enemy.kind ~= "Boss" and enemy.hp > 0 and not enemy.unstoppable then
			enemy.stunned = true
			enemy.stunUntil = math.max(enemy.stunUntil or 0, ctx.now + T(ctx, "dur", e.secs))
			ctx.env.refreshSpeed(ctx.state, enemy, ctx.now)
		end
	end
end

function FX.Bleed(ctx, e)
	local key = "m" .. ctx.index .. "." .. ctx.die.id .. ctx.move.id
	for _, enemy in recipients(ctx, e) do
		if enemy.hp > 0 then
			enemy.dots = enemy.dots or {}
			enemy.dots[key] = {
				dps = ref(ctx, enemy) * T(ctx, "dmg", e.dps) * (1 + (ctx.die.tDot or 0)),
				endsAt = ctx.now + T(ctx, "dur", e.secs),
			}
			if ctx.die.type == "L03" and ctx.move.id == "crimson" then
				-- Bleed applies a status without dealing an immediate hit.
				ctx.extra = ctx.extra or {}
				local ids = ctx.extra.VisualIds or {}
				ctx.extra.VisualIds = ids
				if #ids < Data.MaxMarkerIds and not table.find(ids, enemy.id) then
					table.insert(ids, enemy.id)
				end
			end
			ctx.env.updateEnemy(ctx.state, enemy)
		end
	end
end

function FX.CritNext(ctx, e)
	mvOf(ctx.die).critFor = if e.other then (if ctx.shot == 1 then 2 else 1) else 0
end

local function evoOf(ctx): number
	return ctx.seat.evo and ctx.seat.evo[ctx.die.type] or 0
end

-- The seat that gets a teammate boon: the partner in Co-op, your own seat in Solo, nobody in a Duel (boons are positive only).
local function mateOf(ctx)
	if ctx.state.mode == "Duel" then
		return nil
	end
	return if ctx.state.partner then ctx.env.seat(ctx.state, 3 - ctx.index) else ctx.seat
end

-- % of the enemy's current / max hp: base = enemy.hp or enemy.maxHp. Bosses take `bossMul` of it; the raid boss `pctMul` of that.
local function percent(ctx, e, ofMax: boolean)
	local list
	if e.shape == "Front" or e.shape == "Strong" then
		list = { pickOne(ctx, e.shape, lane(ctx)) }
	elseif e.shape == "Target" then
		list = { ctx.target }
	else
		list = lane(ctx)
	end
	for _, enemy in list do
		if enemy.hp > 0 then
			local p = T(ctx, "pct", e.pct)
				* (if enemy.kind == "Boss" then e.bossMul or 0.25 else 1)
				* (enemy.pctMul or 1)
			deal(ctx, enemy, (if ofMax then enemy.maxHp else enemy.hp) * p)
		end
	end
end

function FX.PctCur(ctx, e)
	percent(ctx, e, false)
end

function FX.PctMax(ctx, e)
	percent(ctx, e, true)
end

-- Gather: the group's non-boss enemies move toward the center (the target's place, or the lane's mean) by `frac` of the gap, at most
-- maxShift studs. Edits spawnAt like a rewind (dist is a pure function of time); bosses never move.
function FX.Gather(ctx, e)
	local seatIndex = if ctx.target then ctx.target.seat else ctx.index
	local group, sum = {}, 0
	for _, enemy in lane(ctx) do
		if
			enemy.seat == seatIndex
			and (e.shape ~= "Zone" or ctx.target == nil or math.abs(enemy.dist - ctx.target.dist) <= R(ctx, e.radius))
		then
			table.insert(group, enemy)
			sum += enemy.dist
		end
	end
	if #group < 2 then
		return
	end
	local center = if e.shape == "Zone" and ctx.target then ctx.target.dist else sum / #group
	local frac, cap, moved = T(ctx, "frac", e.frac), e.maxShift or 12, 0
	for _, enemy in group do
		local dist = math.max(0, enemy.dist)
		local to = dist + math.clamp((center - dist) * frac, -cap, cap)
		if enemy.kind ~= "Boss" and not (enemy.unstoppable and to < dist) then
			enemy.spawnAt = ctx.now - to / enemy.speed
			enemy.dist, enemy.pullUntil = to, ctx.now + 1.5 -- the Pull icon shows for a moment
			ctx.env.updateEnemy(ctx.state, enemy)
			table.insert(ctx.victims, enemy)
			moved += 1
		end
	end
	ctx.extra = ctx.extra or {}
	ctx.extra.Gt = { At = center, Count = moved } -- client: the lane distance the group was pulled toward
end

-- The seat's strongest die type: the highest pip on the board (lowest cell on a tie), else its first deck type.
local function strongest(seat): string
	local best, typeId
	for cell = 1, Balance.BoardCells do
		local die = seat.board[cell]
		if die and (best == nil or die.pip > best) then
			best, typeId = die.pip, die.type
		end
	end
	return typeId or seat.deck[1]
end

-- A board-free temporary ally: seat.shadows = { {id, owner, type, mul, untilWave, nextAt} }. It hits the front enemy on the period of
-- a pip-1 copy of its type (Moveset.Tick); it is not on the board, so it can never merge, be copied, cast, or take a cell.
function FX.Shadow(ctx, e)
	local seat = ctx.seat
	seat.shadows = seat.shadows or {}
	local evo = evoOf(ctx)
	if #seat.shadows >= (if evo >= 1 and e.capEvo then e.capEvo else e.cap) then
		return
	end
	seat.nextShadow = (seat.nextShadow or 0) + 1
	local s = {
		id = seat.nextShadow,
		owner = ctx.die.type,
		cell = ctx.cell,
		pip = ctx.die.pip,
		type = strongest(seat),
		mul = e.mul,
		untilWave = ctx.state.wave + (if evo >= 1 and e.wavesEvo then e.wavesEvo else 1) - 1,
		nextAt = ctx.now,
	}
	table.insert(seat.shadows, s)
	ctx.extra = ctx.extra or {}
	ctx.extra.Sh = { Id = s.id, Type = s.type, Wave = s.untilWave, Count = #seat.shadows }
end

function FX.Arise(ctx, e)
	metersOf(ctx.seat, ctx.die.type).arise = ctx.now + T(ctx, "dur", e.secs)
end

-- A shadow of the army hits the front enemy once for a share of the dead enemy's max hp. The kill it may cause never chains.
function FX.ShadowHit(ctx, e)
	local dead, at = ctx.target, pickOne(ctx, "Front", lane(ctx))
	if at and dead then
		deal(ctx, at, dead.maxHp * T(ctx, "share", e.share))
		at.noKillA = true
	end
end

function FX.MP(ctx, e)
	local seat = if e.mate then mateOf(ctx) else ctx.seat
	if seat then
		-- Economy only takes whole numbers, so a fraction of a summon is rounded (0.15 of 10 is 2, never silently dropped)
		local ok = Economy.TryChange(seat, "mp", math.round(T(ctx, "mp", e.cost) * Formulas.SummonCost(seat.summons)))
		if not ok and e.cost < 0 then
			ctx.aborted = true -- a payment that fails stops the move: nothing after it runs (run, Cast)
		end
		ctx.state.out.dirty = true
	end
end

function FX.Boon(ctx, e)
	local seat = mateOf(ctx)
	if seat == nil then
		return
	end
	local add, at = T(ctx, "buff", e.add), ctx.now + T(ctx, "dur", e.secs)
	for _, die in seat.board do
		if die and (die.boonUntil == nil or ctx.now >= die.boonUntil or add > (die.boon or 0)) then
			die.boon, die.boonUntil = add, at -- one buff of a name at a time: the strongest wins, never stacks
		end
	end
end

local function locked(die, now: number): boolean
	return die.lockedBy ~= nil or (die.lockedUntil ~= nil and now < die.lockedUntil)
end

function FX.PipUp(ctx, e)
	local seat = mateOf(ctx)
	if seat == nil then
		return
	end
	local cells = {}
	for cell = 1, Balance.BoardCells do
		local die = seat.board[cell]
		if
			die
			and die.pip < Board.MAX_PIP
			and not locked(die, ctx.now)
			and not (seat == ctx.seat and cell == ctx.cell)
		then
			table.insert(cells, cell)
		end
	end
	local rng, upgraded = rngOf(ctx.state), {}
	for _ = 1, e.n or 1 do
		if #cells == 0 then
			break
		end
		local at = rng:NextInteger(1, #cells)
		local die = seat.board[cells[at]]
		die.pip += 1
		ctx.env.recordPip(seat, die)
		table.insert(upgraded, cells[at])
		cells[at] = cells[#cells]
		cells[#cells] = nil
	end
	ctx.extra = ctx.extra or {}
	ctx.extra.Cl, ctx.extra.ClSeat = upgraded, if seat == ctx.seat then ctx.index else 3 - ctx.index
	ctx.state.out.dirty = true
end

for name, f in More.FX do -- Phase 3 effects (Rules/MovesetFx)
	FX[name] = function(ctx, e)
		f(ctx, e, H)
	end
end

for name, f in Duel.FX do -- Duel pressure moves (griefing budget inside)
	FX[name] = function(ctx, e)
		f(ctx, e, rngOf(ctx.state), tag)
	end
end

-- Runs a move that has passed its gates: its effects, then the marker record the client reads.
local function run(ctx, move)
	-- Morph changes the board die before its cast marker is built. The original
	-- caster owns the move and its visual profile, even after copying a neighbour.
	local casterType = ctx.die.type
	ctx.move, ctx.victims, ctx.extra = move, {}, nil
	ctx.sc = scaleOf(defOf(ctx.die.type), ctx.die, move) -- a pip 7 die: the capstone scales every earlier row
	if not ctx.mimic and not move.pvePair then
		ctx.seat.lastRun = ctx.seat.lastRun or {}
		ctx.seat.lastRun[ctx.cell] = {
			move = move,
			at = ctx.now,
			target = ctx.target,
			enemy = ctx.enemy,
			amount = ctx.amount,
			type = ctx.die.type,
		}
	end
	if move.on == "Tap" then
		ctx.state.out.dirty = true -- a cast (also an auto cast) moves the ring
	end
	mvOf(ctx.die).fd[move.id] = ctx.now
	local evo = evoOf(ctx)
	ctx.aborted = nil
	for _, e in move.effects do
		if e.evo == nil or evo >= e.evo then
			FX[e.fx](ctx, e)
			if ctx.aborted then
				return -- an unpaid MP cost: the rest of the move and its marker are skipped
			end
		end
	end
	if move.copyNeighbour then
		ctx.extra = ctx.extra or {}
		ctx.extra.Mo = { Cell = ctx.cell, From = casterType, To = ctx.seat.board[ctx.cell].type }
	end
	local ids = {}
	for i, enemy in ctx.victims do
		if i > Data.MaxMarkerIds then
			break
		end
		ids[i] = enemy.id
	end
	local rec = {
		Cell = ctx.cell,
		Seat = ctx.index,
		PlayerCount = ctx.state.playerCount,
		Arena = ctx.state.mode,
		Id = 0,
		Type = casterType,
		Damage = 0,
		Mv = casterType .. "." .. move.id,
		-- Unmake can remove its only victim before the client receives the marker.
		-- An above-threshold hit has no victim and must not show an execution.
		ExecAt = if ctx.die.type == "E11"
				and move.id == "unmake"
				and ctx.victims[1]
			then { { At = ctx.victims[1].dist, Seat = ctx.victims[1].seat } }
			else nil,
		Pp = ctx.die.pip, -- the caster's pip count (presentation only: the client picks the VFX pip tier from it)
		Ids = ids,
		Tg = if ctx.target then ctx.target.id elseif ctx.enemy then ctx.enemy.id else nil,
		-- Keep the bounty's enemy kind after its target has been removed by the killing blow.
		Tk = if ctx.die.type == "R02" and move.id == "bounty" and ctx.target then ctx.target.kind else nil,
		FxFrom = if ctx.target
				and (
					(ctx.die.type == "C07" and move.id == "jump")
					or (ctx.die.type == "R06" and move.id == "bloom")
					or (ctx.die.type == "R08" and move.id == "bloodfire")
					or (ctx.die.type == "L05" and move.id == "aftershock")
					or (ctx.die.type == "E02" and move.id == "tribute")
					or (ctx.die.type == "S01" and move.id == "tithe")
					or (ctx.die.type == "S03" and move.id == "rise")
					or (ctx.die.type == "M01" and move.id == "contagion")
				)
			then { At = ctx.target.dist, Seat = ctx.target.seat }
			else nil, -- the defeated source may be gone by the time the client renders the jump
		Mt = if ctx.seat.meters and ctx.seat.meters[ctx.die.type]
			then table.clone(ctx.seat.meters[ctx.die.type])
			else nil,
	}
	if ctx.extra then
		for k, v in ctx.extra do
			rec[k] = v
		end
	end
	table.insert(ctx.state.out.F, rec)
	bump(ctx.seat, rec.Mv, 1, 0)
end

-- The gates of a triggered move (row, filters, counter, cooldown, wave stamp, spend). True when it fires.
-- What Rules/MovesetFx needs from this module (run and newCtx exist from here on).
H.deal, H.lane, H.ref, H.T, H.R, H.N, H.pickOne = deal, lane, ref, T, R, N, pickOne
H.recipients, H.rng, H.mateOf, H.mvOf, H.defOf, H.run = recipients, rngOf, mateOf, mvOf, defOf, run
H.metersOf, H.locked = metersOf, locked
H.bump = bump
H.marker = function(state, index: number, owner: string, mv: string, extra: any)
	local rec = {
		Seat = index,
		PlayerCount = state.playerCount,
		Arena = state.mode,
		Id = 0,
		Type = owner,
		Damage = 0,
		Mv = mv,
		Ids = {},
		Tg = nil,
	}
	for k, v in extra do
		rec[k] = v
	end
	table.insert(state.out.F, rec)
end

local ALLY_OF = { Summon = true, MergeA = true, KillA = true, PU = true }

local COUNTED = {
	Nth = true,
	Atk = true,
	KillA = true,
	Spawn = true,
	Summon = true,
	MergeA = true,
	PU = true,
	Wave = true,
	Clear = true,
	Ally = true,
	Opp = true,
	Merged = true,
}

-- A seat silenced by a Duel move (DSilence) runs no special move: the base attack still works.
local function silenced(seat, now: number): boolean
	return (seat.silencedUntil or 0) > now
end

local function gate(ctx, move): boolean
	local die = ctx.die
	if not active(ctx.seat, die, move) or silenced(ctx.seat, ctx.now) then
		return false
	end
	local target, m = ctx.target, mvOf(die)
	if move.kinds and not (target and move.kinds[target.kind]) then
		return false
	end
	if move.shot and ctx.shot ~= move.shot then
		return false
	end
	if move.when and not More.Cond(ctx.seat, ctx.cell, move.when, target, ctx.now) then
		return false
	end
	if move.streak and target then
		m.sk = m.sk or {}
		local s = m.sk[move.id]
		if s and s.id == target.id then
			s.n += 1
		else
			s = { id = target.id, n = 1 }
			m.sk[move.id] = s
		end
		if s.n % move.streak ~= 0 then
			return false
		end
	end
	if move.cooldown and (m.at[move.id .. "#cd"] or 0) > ctx.now then
		return false
	end
	if move.armed == "Wave" and m.wv[move.id] == ctx.state.wave then
		return false
	end
	if COUNTED[move.on] and move.every then
		local count = (m.n[move.id] or 0) + 1
		m.n[move.id] = count
		if count % move.every ~= (move.phase or 0) % move.every then
			return false
		end
	end
	if move.window and (metersOf(ctx.seat, die.type)[move.window] or 0) <= ctx.now then
		return false
	end
	if move.after then
		local at = m.fd[move.after.id]
		if at == nil or ctx.now - at > move.after.within then
			return false
		end
		if move.after.consume then
			m.fd[move.after.id] = nil
		end
	end
	if move.chance and rngOf(ctx.state):NextNumber() >= move.chance then
		return false
	end
	if move.spend then
		local meter = metersOf(ctx.seat, die.type)
		if (meter[move.spend.key] or 0) < move.spend.n then
			return false
		end
		meter[move.spend.key] -= move.spend.n
	end
	if move.armed == "Wave" then
		m.wv[move.id] = ctx.state.wave
	end
	if move.cooldown then
		m.at[move.id .. "#cd"] = ctx.now + tag("cd", move.cooldown)
	end
	return true
end

local function newCtx(env, state, index: number, cell: number, die, cfg, classMul: number, tr, now: number, reach)
	return {
		env = env,
		state = state,
		index = index,
		seat = env.seat(state, index),
		cell = cell,
		die = die,
		cfg = cfg,
		classMul = classMul,
		tr = tr,
		now = now,
		reach = reach,
	}
end

H.newCtx = newCtx

-- The context of one body of a die: the die itself, or a die sewn into it (Board.Sew), which moves with its own damage, class and trait.
local function bodyCtx(env, state, index: number, cell: number, body, now: number, reach)
	local seat = env.seat(state, index)
	return newCtx(
		env,
		state,
		index,
		cell,
		body,
		env.cfgOf(seat, body.type),
		env.classMul(seat, body.type),
		env.trait(seat, body.type),
		now,
		reach
	)
end

-- Triggers fired by a shot that damaged `target` (Match.attack calls this once per shot, after the damage).
function Moveset.OnShot(
	env,
	state,
	index,
	cell,
	die,
	cfg,
	classMul,
	tr,
	now,
	reach,
	target,
	amount,
	critical,
	shot,
	killed
)
	local seat = env.seat(state, index)
	for _, body in Board.Bodies(die) do
		local def, ctx = defOf(body.type), nil
		for _, move in if def then def.moves else {} do
			local on = move.on
			if
				active(seat, body, move)
				and (on == "Hit" or on == "Nth" or (on == "Crit" and critical) or (on == "Kill" and killed))
			then
				ctx = ctx
					or (
						if body == die
							then newCtx(env, state, index, cell, die, cfg, classMul, tr, now, reach)
							else bodyCtx(env, state, index, cell, body, now, reach)
					)
				ctx.target, ctx.amount, ctx.shot = target, amount, shot
				ctx.overkill = math.max(0, -target.hp) -- what the killing blow wasted (Behind / over)
				if gate(ctx, move) then
					run(ctx, move)
				end
			end
		end
	end
end

-- Triggers fired once per attack, after its shots (`first` = the first shot's target, `amount` = the last shot's damage).
function Moveset.OnAttack(env, state, index, cell, die, cfg, classMul, tr, now, reach, first, amount)
	local seat = env.seat(state, index)
	for _, body in Board.Bodies(die) do
		local def, ctx = defOf(body.type), nil
		for _, move in if def then def.moves else {} do
			if move.on == "Atk" and active(seat, body, move) then
				ctx = ctx
					or (
						if body == die
							then newCtx(env, state, index, cell, die, cfg, classMul, tr, now, reach)
							else bodyCtx(env, state, index, cell, body, now, reach)
					)
				ctx.target, ctx.amount, ctx.shot = first, amount, nil
				if gate(ctx, move) then
					run(ctx, move)
				end
			end
		end
	end
end

-- A move's forced crit (CritNext) for this shot of the die; consumes it.
function Moveset.TakeCrit(die, shot: number): boolean
	local m = die.mv
	if m and m.critFor and (m.critFor == 0 or m.critFor == shot) then
		m.critFor = nil
		return true
	end
	return false
end

-- Attack-speed fraction of this die from its Haste moves (added to the aura bonus by Match).
function Moveset.Speed(die, now: number): number
	local h = die.mv and die.mv.haste
	local boon = if die.boonUntil and now < die.boonUntil then die.boon else 0 -- a teammate's Boon (survives a merge: it is the mate's gift)
	local recoil = if die.recoilUntil and now < die.recoilUntil then die.recoil else 0 -- a Recoil move: a self-cost
	local sum = boon - recoil
	if h and now < h.at then
		sum += h.n * h.add
	end
	for _, slot in if die.mv then die.mv.hasteSlots or {} else {} do
		if now < slot.at then
			sum += slot.n * slot.add
		end
	end
	return sum
end

local function tapMove(def)
	for _, move in def.moves do
		if move.on == "Tap" then
			return move
		end
	end
	return nil
end

-- The highest-pip copy of `typeId` that can cast `move` (lowest cell on a tie), or nil.
local function caster(seat, typeId: string, move, now: number)
	local bestCell, best
	for cell = 1, Balance.BoardCells do
		for _, die in Board.Bodies(seat.board[cell]) do
			if
				die.type == typeId
				and active(seat, die, move)
				and not locked(die, now)
				and (best == nil or die.pip > best.pip)
			then
				bestCell, best = cell, die
			end
		end
	end
	return bestCell, best
end

-- Tap-to-cast (deck-slot button): the highest-pip copy casts, one cooldown per type, a minimum gap per seat.
-- Codes: WrongPhase, NotCastable (no such tap move / no copy at the pip), Cooldown, NotReady (meter), NoTarget.
local fanOut -- (env, state, of, index, info) tells the other seat a Co-op / Duel event happened; set below

-- Reads the validated choice of a tap + pick move: raw = { enemy = id, cell, cell2, row }, nil = the server chooses. Nil and "BadPick" when it does
-- not name a living enemy of this lane or an occupied cell / a real row; every number is checked here, nothing from the client is trusted.
local function resolvePick(state, seat, move, raw: any, reach): (any?, string?)
	if move.pick == nil or raw == nil then -- raw nil: the board effects (Swap, Rotate, Morph) choose their own cells
		return {}, nil
	end
	local function int(v: any, lo: number, hi: number): boolean
		return type(v) == "number" and v % 1 == 0 and v >= lo and v <= hi
	end
	if type(raw) ~= "table" then
		return nil, "BadPick"
	end
	local pick = {}
	if move.pick == "Enemy" then
		for _, e in state.enemies do
			if e.hp > 0 and e.id == raw.enemy and reach(e) then
				pick.enemy = e
			end
		end
		return if pick.enemy then pick else nil, if pick.enemy then nil else "BadPick"
	elseif move.pick == "Row" then
		pick.row = raw.row
		return if int(raw.row, 1, Layout.ROWS) then pick else nil, "BadPick"
	end
	local needed = if move.pick == "Cells" then 2 else 1
	if not int(raw.cell, 1, Balance.BoardCells) or not seat.board[raw.cell] then
		return nil, "BadPick"
	end
	pick.cell = raw.cell
	if needed == 2 then
		if not int(raw.cell2, 1, Balance.BoardCells) or raw.cell2 == raw.cell or not seat.board[raw.cell2] then
			return nil, "BadPick"
		end
		pick.cell2 = raw.cell2
	end
	return pick, nil
end

function Moveset.Cast(env, state, index: any, typeId: any, now: number, rawPick: any?): (boolean, string?)
	if state.phase ~= "Playing" then
		return false, "WrongPhase"
	end
	local seat = if index == 1 or index == 2 then env.seat(state, index) else nil
	local def = if type(typeId) == "string" then defOf(typeId) else nil
	local move = if def then tapMove(def) else nil
	if seat == nil or move == nil then
		return false, "NotCastable"
	end
	local cell, die = caster(seat, typeId, move, now)
	if die == nil then
		return false, "NotCastable"
	end
	seat.castAt = seat.castAt or {}
	if now < (seat.castGap or 0) or now < (seat.castAt[typeId] or 0) or silenced(seat, now) then
		return false, "Cooldown"
	end
	if move.need and (metersOf(seat, typeId)[move.need.key] or 0) < move.need.n then
		return false, "NotReady"
	end
	if move.when and not More.Cond(seat, cell, move.when) then
		return false, "NotReady" -- a standing condition (row full...) is not met
	end
	for _, e in move.effects do
		if e.fx == "Eat" and e.must and not More.Food(seat, cell, e.pip, now, locked) then
			return false, "NotReady" -- no die small enough to give up
		end
	end
	local reach = env.reach(state, index, now)
	local ctx = newCtx(
		env,
		state,
		index,
		cell,
		die,
		env.cfgOf(seat, typeId),
		env.classMul(seat, typeId),
		env.trait(seat, typeId),
		now,
		reach
	)
	if #lane(ctx) == 0 then
		return false, "NoTarget"
	end
	if rawPick == nil and move.pick == "Enemy" then -- the Cast remote sends no choice: the server picks the front enemy
		rawPick = { enemy = pickOne(ctx, "Front", lane(ctx)).id }
	end
	local pick, code = resolvePick(state, seat, move, rawPick, reach)
	if pick == nil then
		return false, code
	end
	ctx.pick = pick
	run(ctx, move)
	if ctx.aborted then
		return false, "NotReady" -- the MP price could not be paid: no cooldown is spent
	end
	seat.castGap = now + Data.CastGap
	seat.castAt[typeId] = now + T(ctx, "cd", move.cooldown or 0)
	fanOut(env, state, "Cast", index, nil)
	return true, nil
end

local function autoOn(state, seat): boolean
	local v = seat.autoUlt
	return v == "On" or (v ~= "Off" and state.mode ~= "Duel")
end

-- Auto Ultimate: casts a ready tap move when its policy says so (enough enemies, a boss, or a full meter).
local function autoCast(env, state, index: number, seat, now: number)
	local seen = {}
	for _, typeId in seat.deck do
		local def = defOf(typeId)
		local move = if def and not seen[typeId] then tapMove(def) else nil
		seen[typeId] = true
		if move and move.auto and now >= (seat.castAt and seat.castAt[typeId] or 0) and now >= (seat.castGap or 0) then
			local cell, die = caster(seat, typeId, move, now)
			if die then
				local ctx = newCtx(env, state, index, cell, die, nil, 1, nil, now, env.reach(state, index, now))
				local enemies, boss = 0, false
				for _, e in lane(ctx) do
					enemies += 1
					boss = boss or e.kind == "Boss"
				end
				local auto = move.auto
				local full = auto.full ~= nil and (metersOf(seat, typeId)[auto.full] or 0) >= def.meters[auto.full].max
				-- a move that needs a choice casts on the front enemy by itself; a board pick (cells, row) is never automatic
				if
					enemies > 0
					and (move.pick == nil or move.pick == "Enemy")
					and ((auto.enemies and enemies >= auto.enemies) or (auto.boss and boss) or full)
				then
					Moveset.Cast(env, state, index, typeId, now)
				end
			end
		end
	end
end

-- A marker record of something that is not a die's move (a shadow hit or fading): same shape as run()'s.
local function shadowMarker(state, index: number, s, mv: string, victim, amount: number?)
	table.insert(state.out.F, {
		Seat = index,
		PlayerCount = state.playerCount,
		Arena = state.mode,
		Id = 0,
		Type = s.owner,
		Damage = amount or 0,
		Mv = s.owner .. "." .. mv,
		Ids = if victim then { victim.id } else {},
		Tg = if victim then victim.id else nil,
		Sh = { Id = s.id, Type = s.type },
	})
end

-- Shadows of one seat act: each hits the front enemy on the period of a pip-1 copy of its type, at `mul` of that hit.
local function tickShadows(env, state, index: number, seat, now: number)
	local reach
	for _, s in seat.shadows or {} do
		local period = Formulas.Period(s.type, 1, 0)
		local fired = 0
		while s.nextAt <= now and fired < Balance.MaxAttacksPerTick do
			fired += 1
			reach = reach or env.reach(state, index, now)
			local ctx = {
				env = env,
				state = state,
				index = index,
				seat = seat,
				die = { type = s.owner, pip = 1 },
				cfg = {}, -- no kill perks: a shadow's kill pays nothing extra
				move = { id = "shadowHit" },
				victims = {},
				now = now,
				reach = reach,
			}
			local front = pickOne(ctx, "Front", lane(ctx))
			if front == nil then
				s.nextAt = now -- idle: nothing banks
				break
			end
			local amount = Formulas.HitDamage(
				s.type,
				front.kind,
				0,
				false,
				false,
				0,
				env.cfgOf(seat, s.type),
				env.classMul(seat, s.type) * s.mul
			)
			local before = front.hp
			deal(ctx, front, amount)
			env.impactOnly(state, index, s.cell, s.owner, s.pip, front, before)
			shadowMarker(state, index, s, "shadowHit", front, amount)
			bump(seat, s.owner .. ".shadowHit", 1, 0)
			s.nextAt += period
		end
	end
end

-- Removes the shadows whose last wave ended (a marker tells the client to fade them).
local function expireShadows(state, index: number, seat)
	local kept = {}
	for _, s in seat.shadows or {} do
		if s.untilWave > state.wave then
			table.insert(kept, s)
		else
			shadowMarker(state, index, s, "fade", nil, nil)
		end
	end
	if seat.shadows then
		seat.shadows = kept
	end
end

local EVENTS = {
	Wave = true,
	Clear = true,
	Spawn = true,
	Leak = true,
	KillA = true,
	Summon = true,
	MergeA = true,
	PU = true,
	Merged = true,
	Ally = true,
	Opp = true,
}

local function hasMove(def, event: string): boolean
	for _, move in def.moves do
		if move.on == event then
			return true
		end
	end
	return false
end

-- Runs the `event` moves of every die of seat `i`. `of` = the event a teammate / opponent did (Ally / Opp moves filter on it);
-- `proxy(cell, die)` may swap the die a move runs as (Merged).
local function dispatch(env, state, event: string, i: number, info: any?, now: number, of: string?)
	local seat = env.seat(state, i)
	local enemy = if info then info.enemy else nil
	local reach
	for cell = 1, Balance.BoardCells do
		for _, die in Board.Bodies(seat.board[cell]) do
			local def = defOf(die.type)
			if def and hasMove(def, event) and not locked(die, now) then
				reach = reach or env.reach(state, i, now)
				local ctx = bodyCtx(env, state, i, cell, die, now, reach)
				ctx.target, ctx.enemy, ctx.trigCell = enemy, enemy, if info then info.cell else nil
				for _, move in def.moves do
					if move.on == event and (of == nil or move.of == of) and gate(ctx, move) then
						run(ctx, move)
					end
				end
			end
		end
	end
end

-- Co-op: the teammate's seat hears that this seat summoned / merged / killed / bought a Power Up / cast (Ally moves); Duel: the
-- opponent's seat does (Opp moves). `info` is passed on as the trigger.
function fanOut(env, state, of: string, index: number, info: any?)
	if state.partner and (index == 1 or index == 2) then
		dispatch(env, state, if state.mode == "Duel" then "Opp" else "Ally", 3 - index, info, state.lastNow, of)
	end
end

-- Event triggers (Match calls it from startWave, the clear block, spawn, the breach loop, the deaths loop, TrySummon, TryMerge and
-- TryPowerUp). `index` = the seat it happened on (nil = every seat); `info` = { enemy = the enemy involved, cell = a cell }.
-- A shadow's own kill never fires KillA again (enemy.noKillA): a proc never triggers a proc.
function Moveset.Fire(env, state, event: string, index: number?, info: any?)
	local now = state.lastNow
	local enemy = if info then info.enemy else nil
	if enemy and enemy.noKillA and event == "KillA" then
		return
	end
	for i = 1, if state.partner then 2 else 1 do
		if index == nil or index == i then
			if event == "Clear" then
				expireShadows(state, i, env.seat(state, i))
			end
			dispatch(env, state, event, i, info, now, nil)
		end
	end
	if index and ALLY_OF[event] then
		fanOut(env, state, event, index, info)
	end
end

-- Pick the type BEFORE Board.Merge so quests, mirror, traits and merge effects all see the same result.
-- No eligible neighbour means an ordinary roll. Equal pips follow Board.Neighbours order.
function Moveset.MergeType(state, board, from: number, to: number): string?
	local source = board[from]
	if state.mode == "Duel" or source.type ~= board[to].type then
		return nil
	end
	local def = defOf(source.type)
	for _, move in if def then def.moves else {} do
		if move.copyNeighbour and source.pip >= move.pip then
			local best
			for _, cell in Board.Neighbours(to) do
				local die = board[cell]
				if
					cell ~= from
					and die
					and die.type ~= source.type
					and not locked(die, state.lastNow)
					and (not best or die.pip > best.pip)
				then
					best = die
				end
			end
			return if best then best.type else nil
		end
	end
	return nil
end

-- Merge: the dice that were merged (`snaps` = { {type, pip} } of both, taken before the merge wiped them) run their Merged moves as
-- they were, acting on the result die at `to`. Counters live on the result (wiped by the merge), so `every` > 1 never accumulates.
function Moveset.FireMerged(env, state, index: number, snaps: { any }, to: number)
	local seat = env.seat(state, index)
	local result = seat.board[to]
	if result == nil then
		return
	end
	local pair = state.mode ~= "Duel" and snaps[1].type == snaps[2].type
	for i, snap in snaps do
		local def = defOf(snap.type)
		if def and hasMove(def, "Merged") then
			mvOf(result) -- the proxy shares it
			local proxy = setmetatable({ type = snap.type, pip = snap.pip }, { __index = result })
			local now = state.lastNow
			local ctx = newCtx(
				env,
				state,
				index,
				to,
				proxy,
				env.cfgOf(seat, snap.type),
				env.classMul(seat, snap.type),
				env.trait(seat, snap.type),
				now,
				env.reach(state, index, now)
			)
			ctx.trigCell = to
			for _, move in def.moves do
				if move.on == "Merged" and (not move.pvePair or (pair and i == 1)) and gate(ctx, move) then
					run(ctx, move)
				end
			end
		end
	end
end

-- Cd and Lane triggers, shadows and Auto Ultimate; Match calls it once per Step before the dice attack.
function Moveset.Tick(env, state, now: number)
	for index = 1, if state.partner then 2 else 1 do
		local seat = env.seat(state, index)
		tickShadows(env, state, index, seat, now)
		More.TickMorph(state, seat, now)
		local reach
		for cell = 1, Balance.BoardCells do
			for _, die in Board.Bodies(seat.board[cell]) do
				local def = defOf(die.type)
				if def and not locked(die, now) and not silenced(seat, now) then
					reach = reach or env.reach(state, index, now)
					local ctx
					for _, move in def.moves do
						if (move.on == "Cd" or move.on == "Lane") and active(seat, die, move) then
							ctx = ctx or bodyCtx(env, state, index, cell, die, now, reach)
							ctx.target, ctx.amount, ctx.shot, ctx.enemy = nil, nil, nil, nil
							if move.on == "Cd" then
								local m = mvOf(die)
								local at = m.at[move.id]
								if at == nil then
									m.at[move.id] = now + tag("cd", move.every)
								elseif now >= at and #lane(ctx) > 0 then
									m.at[move.id] = now + tag("cd", move.every)
									if gate(ctx, move) then -- `when`, `chance`, `cooldown`, `armed`, `after`, `spend` are honoured
										run(ctx, move)
									end
								end
							else
								local len, key = env.pathLength(state), die.type .. "." .. move.id
								local crosser
								for _, e in state.enemies do -- every tick: no list, the cheap checks first
									local fired = e.mvLane and e.mvLane[key]
									if
										e.hp > 0
										and e.seat == index
										and not fired
										and e.dist >= move.at * len
										and (crosser == nil or e.dist > crosser.dist)
										and ctx.reach(e)
									then
										crosser = e
									end
								end
								if crosser then
									ctx.enemy = crosser
									if gate(ctx, move) then
										crosser.mvLane = crosser.mvLane or {}
										crosser.mvLane[key] = true
										run(ctx, move)
									end
								end
							end
						end
					end
				end
			end
		end
		if autoOn(state, seat) then
			autoCast(env, state, index, seat, now)
		end
	end
	More.TickZones(env, state, now, H)
end

-- Deck-slot rows for the State snapshot (tap buttons and the in-match info panel), one per deck die type in deck order:
-- { Id, Pip (highest copy on the board, 0 = none), Tier (pip rows on: 0..3), Evo (stage), Tap (has a tap move), CdLeft and ReadyAt
-- (sim time) and CdTotal for the ring, Charge / Max / Need (the tap meter), Meters = { {Key, Value, Max} } }. Display only.
function Moveset.View(state, index: number, now: number): { any }
	local seat = if index == 2 then state.partner else state
	local rows, seen = {}, {}
	for _, typeId in seat.deck do
		if not seen[typeId] then
			seen[typeId] = true
			local def = defOf(typeId)
			local move = if def then tapMove(def) else nil
			local _, die = caster(seat, typeId, { pip = 1 }, now)
			local pip = if die then die.pip else 0
			local key = if move and move.need then move.need.key else nil
			local readyAt = if move then math.max(seat.castAt and seat.castAt[typeId] or 0, seat.castGap or 0) else nil
			local have = if seat.meters and seat.meters[typeId] then seat.meters[typeId] else {} -- read only: metersOf would create it
			local meters = {}
			for k, m in if def and def.meters then def.meters else {} do
				table.insert(meters, { Key = k, Value = have[k] or 0, Max = m.max })
			end
			table.sort(meters, function(x, y)
				return x.Key < y.Key
			end)
			table.insert(rows, {
				Id = typeId,
				Pip = pip,
				Tier = (if pip >= 3 then 1 else 0) + (if pip >= 5 then 1 else 0) + (if pip >= 7 then 1 else 0),
				Evo = seat.evo and seat.evo[typeId] or 0,
				Tap = move ~= nil,
				TapPip = if move then Data.TapPip(move, seat.evo and seat.evo[typeId]) else nil,
				CdLeft = if readyAt then math.max(0, readyAt - now) else nil,
				ReadyAt = readyAt,
				CdTotal = if move then math.max(Data.CastGap, tag("cd", move.cooldown or 0)) else nil,
				Charge = if key then have[key] or 0 else nil,
				Max = if key then def.meters[key].max else nil,
				Need = if move and move.need then move.need.n else nil,
				Meters = if #meters > 0 then meters else nil,
			})
		end
	end
	return rows
end

local TRIGGERS =
	{ Hit = true, Crit = true, Kill = true, Nth = true, Atk = true, Cd = true, Lane = true, Tap = true, Passive = true }
for name in EVENTS do
	TRIGGERS[name] = true
end
local TAGGED = {
	mul = "dmg",
	dps = "dmg",
	add = "buff",
	amount = "buff",
	slow = "buff",
	bossSlow = "buff",
	secs = "dur",
	count = "count",
	pct = "pct",
	share = "share",
	frac = "frac",
	cost = "mp",
}
local SCALE_KEYS = {
	dmg = true,
	buff = true,
	dur = true,
	count = true,
	radius = true,
	pct = true,
	share = true,
	frac = true,
	cd = true,
}
local WHO = {
	Self = true,
	Nei = true,
	Row = true,
	Col = true,
	All = true,
	Rand = true,
	High = true,
	Low = true,
	Mate = true,
	Trig = true,
	Merged = true,
}
local OF = { Summon = true, MergeA = true, KillA = true, PU = true, Cast = true }
local PICK = { Enemy = true, Cell = true, Cells = true, Row = true }

-- Sorted names of every effect the engine runs (for the text vocabulary spec).
function Moveset.EffectNames(): { string }
	local names = {}
	for name in FX do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

-- Data check of one entry: every trigger, effect, tag, scale key and field resolves. Returns a list of problems (empty when sound).
function Moveset.ValidateDef(typeId: string, def: any): { string }
	local errors = {}
	Data.Normalize(def)
	local seenId = {}
	for _, move in def.moves do
		local where = typeId .. "." .. tostring(move.id)
		local function bad(msg: string)
			table.insert(errors, where .. ": " .. msg)
		end
		if seenId[move.id] then
			bad("duplicate id")
		end
		seenId[move.id] = true
		if not (move.pip == 1 or move.pip == 3 or move.pip == 5 or move.pip == 7) then
			bad("pip must be 1, 3, 5 or 7")
		end
		if move.evo ~= nil and not (move.pip == 7 and (move.evo == 1 or move.evo == 2)) then
			bad("evo must be 1 or 2 and sits on the pip 7 row")
		end
		if not TRIGGERS[move.on] then
			bad("unknown trigger " .. tostring(move.on))
		end
		if move.pvePair and move.on ~= "Merged" then
			bad("pvePair requires Merged")
		end
		if move.copyNeighbour and not move.pvePair then
			bad("copyNeighbour requires a PvE pair")
		end
		if (move.on == "Nth" or move.on == "Atk") and not move.every then
			bad("needs every")
		end
		if (move.on == "Ally" or move.on == "Opp") and not OF[move.of] then
			bad("needs of = Summon | MergeA | KillA | PU | Cast")
		end
		if move.after and not (move.after.id and move.after.within) then
			bad("after needs id and within")
		end
		if move.on == "Lane" and not move.at then
			bad("needs at")
		end
		if move.cooldown and tag("cd", move.cooldown) == nil then
			bad("unknown cd tag " .. tostring(move.cooldown))
		end
		if move.on == "Cd" and tag("cd", move.every) == nil then
			bad("unknown cd tag " .. tostring(move.every))
		end
		if move.spend and type(move.spend.n) ~= "number" then
			bad("spend needs n")
		end
		if move.chance ~= nil and not (type(move.chance) == "number" and move.chance > 0 and move.chance < 1) then
			bad("chance must be between 0 and 1")
		end
		if move.pick ~= nil and not (move.on == "Tap" and PICK[move.pick]) then
			bad("pick belongs to a Tap move: Enemy | Cell | Cells | Row")
		end
		if move.on == "Passive" then
			if move.effects ~= nil or not (move.dmg or move.spd or move.vs or move.pu) then
				bad("a Passive row has dmg / spd / vs / pu and no effects")
			end
			if move.per ~= nil and not (More.PER[move.per] and type(move.max) == "number") then
				bad("per must be Same, Empty or Types and needs max")
			end
			if move.who ~= nil and not (WHO[move.who] and move.who ~= "Rand") then
				bad("unknown who " .. tostring(move.who))
			end
		elseif move.effects == nil or #move.effects == 0 then
			bad("needs effects")
		end
		for _, e in move.effects or {} do
			if FX[e.fx] == nil then
				bad("unknown effect " .. tostring(e.fx))
			end
			if e.copyResult and not (move.pvePair and e.fx == "Spawn") then
				bad("copyResult requires Spawn on a PvE pair")
			end
			if e.evo ~= nil and not (e.evo == 1 or e.evo == 2) then
				bad("effect evo must be 1 or 2")
			end
			if e.who ~= nil and not WHO[e.who] then
				bad("unknown who " .. tostring(e.who))
			end
			for field, group in TAGGED do
				if e[field] ~= nil and tag(group, e[field]) == nil then
					bad("unknown " .. group .. " tag " .. tostring(e[field]))
				end
			end
			if e.fx == "Charge" and not (def.meters and def.meters[e.key]) then
				bad("Charge on an undeclared meter " .. tostring(e.key))
			end
		end
	end
	for key, x in if def.capstone then (def.capstone.scale or {}) else {} do
		if not SCALE_KEYS[key] or type(x) ~= "number" or x <= 0 then
			table.insert(
				errors,
				typeId
					.. ": capstone scale "
					.. tostring(key)
					.. " must be a positive multiplier of dmg, buff, dur, count, radius, pct, share, frac or cd"
			)
		end
	end
	return errors
end

-- Data check for specs: every entry of Config/Movesets. Returns a list of problems (empty when sound).
function Moveset.Validate(): { string }
	local errors = {}
	for typeId, def in Data.Dice do
		for _, msg in Moveset.ValidateDef(typeId, def) do
			table.insert(errors, msg)
		end
	end
	return errors
end

return Moveset
