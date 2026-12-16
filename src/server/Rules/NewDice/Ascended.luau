local Balance = require(script.Parent.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Parent.Config.Dice)
local DiceClasses = require(script.Parent.Parent.Parent.Config.DiceClasses)
local Progression = require(script.Parent.Parent.Parent.Config.Progression)
local Board = require(script.Parent.Parent.Board)
local Economy = require(script.Parent.Parent.Economy)
local Formulas = require(script.Parent.Parent.Formulas)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

-- L04 Meridian, XL04 Pillar, XL05 Mosaic, XL06 Pantheon (board-fill / variety bonuses, Amount hook) and XM03 Gavel, XM04 Harlequin,
-- XM05 Marauder (a merge made one, Merge hook: a hit on the opponent in Duel, a boon for the owner in Solo / Co-op). Hooks are
-- documented in Rules/NewDice. Bonuses are read off the board at shot time, so selling or merging a die ends them; the only
-- state kept is on the seat (seat.gavelMerges) and on a die (die.lockedUntil, read by Match).
-- Marker records (Id = 0, Damage = 0, Type = die id, Cell/Seat of the die) for the client:
--   Gv  Gavel:     { Cells, Seat, Until } Duel locks (cells of seat `Seat` until the server time), or { Decree, Speed, Until } Co-op / Solo
--   Hq  Harlequin: { Cells, Pips, Seat } the cells whose pip changed and what they are now
--   Mr  Marauder:  { Grunts, Seat } Duel raid into lane `Seat`, or { Mp } Co-op payout

local Ascended = {}

local COLS = Layout.COLS
local ROWS = Balance.BoardCells // COLS
local GAVEL_COOP = { speed = 0.075, bonus = 0.15 } -- the retired Oath Chain's per-merge boon (no die has `gavel` now: gavelSteps stays 0)
local LANE_GAP = 0.35 -- seconds between raiders entering the lane

local function viewOfType(seat, typeId: string)
	return DiceClasses.View(typeId, Progression.Class(Dice.Types[typeId].rarity, seat.levels[typeId] or 1))
end

local function viewOf(seat, die)
	return viewOfType(seat, die.type)
end

local function seatsOf(state): { any }
	return if state.partner then { state, state.partner } else { state }
end

-- (seat, cell) holding `die`; Duel seats are never shared, so a die only ever buffs its own board.
local function owner(state, die): (any, number)
	for _, seat in seatsOf(state) do
		for cell, d in seat.board do
			if d == die then
				return seat, cell
			end
		end
	end
	return state, 0
end

local function marker(state, die, cell: number, index: number, fields)
	local rec = {
		Cell = cell,
		Seat = index,
		PlayerCount = state.playerCount,
		Arena = state.mode,
		Id = 0,
		Type = die.type,
		Damage = 0,
	}
	for key, value in fields do
		rec[key] = value
	end
	table.insert(state.out.F, rec)
end

local function rowFull(board, row: number): boolean
	for col = 1, COLS do
		if not board[(row - 1) * COLS + col] then
			return false
		end
	end
	return true
end

local function colFull(board, col: number): boolean
	for row = 1, ROWS do
		if not board[(row - 1) * COLS + col] then
			return false
		end
	end
	return true
end

-- Damage multiplier and attack-speed fraction the board gives the die at `cell` against `target` (mul 1 / speed 0 = none; a nil
-- target skips the Brute / Boss-only column damage). Damage sources multiply, speeds add; one source never stacks with itself
-- (the best copy on the board counts).
local function grown(c, waves: number): number
	return c.bonus + (c.perWave or 0) * math.max(0, waves - (c.from or 0))
end

local function boardMul(seat, cell: number, target, waves: number): (number, number)
	local board = seat.board
	local row, col = (cell - 1) // COLS + 1, (cell - 1) % COLS + 1
	local rowBonus, colBonus, fillBonus, perType, typeCap = 0, 0, 0, 0, 0
	local rowSpeed, colSpeed, fillSpeed, typeSpeed = 0, 0, 0, 0
	local kinds, kindCount, full = {}, 0, true
	local rowOk, colOk
	for at = 1, Balance.BoardCells do
		local die = board[at]
		if not die then
			full = false
			continue
		end
		if not kinds[die.type] then
			kinds[die.type] = true
			kindCount += 1
		end
		local t = Dice.Types[die.type]
		if t.rowFill and (at - 1) // COLS + 1 == row then
			if rowOk == nil then
				rowOk = rowFull(board, row)
			end
			if rowOk then
				local c = viewOf(seat, die).rowFill
				rowBonus = math.max(rowBonus, grown(c, waves))
				rowSpeed = math.max(rowSpeed, c.speed or 0)
			end
		end
		if t.colFill and (at - 1) % COLS + 1 == col then
			if colOk == nil then
				colOk = colFull(board, col)
			end
			if colOk then
				local c = viewOf(seat, die).colFill
				if target and (target.kind == "Brute" or target.kind == "Boss") then
					colBonus = math.max(colBonus, grown(c, waves))
				end
				colSpeed = math.max(colSpeed, c.speed or 0)
			end
		end
		if t.boardFill then
			local c = viewOf(seat, die).boardFill
			fillBonus = math.max(fillBonus, grown(c, waves))
			fillSpeed = math.max(fillSpeed, c.speed or 0)
		end
		if t.variety then
			local v = viewOf(seat, die).variety
			perType = math.max(perType, v.perType + (v.perWave or 0) * math.max(0, waves - (v.from or 0)))
			typeCap = math.max(typeCap, v.max)
			typeSpeed = math.max(typeSpeed, v.speedPerType or 0)
		end
	end
	local mul = 1 + rowBonus + colBonus -- every Ascended bonus adds to the others (Gavel too, in Amount); none multiplies
	if full then
		mul += fillBonus
	end
	local speed = rowSpeed + colSpeed
	if full then
		speed += fillSpeed
	end
	if perType > 0 then
		mul += perType * math.min(kindCount, typeCap)
		speed += typeSpeed * math.min(kindCount, typeCap)
	end
	return mul, speed
end

-- Gavel merges so far this match (every seat gets each one, up to the cap): +coopBonus damage and +coopSpeed attack speed each.
local function gavelSteps(seat): number
	return seat.gavelMerges or 0
end

-- Attack-speed fraction added to Formulas.Period (Match passes the seat and cell of the die).
function Ascended.Speed(die, now: number, seat, cell: number): number
	if not seat then
		return 0
	end
	local _, speed = boardMul(seat, cell, nil, 0)
	return speed + gavelSteps(seat) * GAVEL_COOP.speed
end

function Ascended.Amount(_env, state, die, _ab, target, amount: number, extra)
	if not die then
		return amount
	end
	local seat, cell = owner(state, die)
	local mul = boardMul(seat, cell, target, state.wavesCompleted or 0)
	mul += gavelSteps(seat) * GAVEL_COOP.bonus
	if mul == 1 then
		return amount
	end
	extra.Bm = math.floor(mul * 100 + 0.5) / 100 -- client info: the board multiplier on this shot
	return math.max(1, math.floor(amount * mul + 1e-9))
end

-- Merge ---------------------------------------------------------------------------------------

local function pick(rng, list: { number }, n: number): { number }
	local pool, picked = table.clone(list), {}
	for _ = 1, math.min(n, #pool) do
		local at = rng:NextInteger(1, #pool)
		table.insert(picked, pool[at])
		pool[at] = pool[#pool]
		pool[#pool] = nil
	end
	return picked
end

-- `typeId` is the type of the two dice that were merged (the die the merge made is random): merging two Gavels is what fires Gavel.
function Ascended.Merge(state, index: number, cell: number, now: number, typeId: string)
	local seat = if index == 2 then state.partner else state
	if not (seat and typeId) then
		return
	end
	local die = { type = typeId }
	local t = Dice.Types[typeId]
	if not (t.gavel or t.harlequin or t.marauder) then
		return
	end
	local view = viewOfType(seat, typeId)
	local duel = state.mode == "Duel"
	local oppIndex = 3 - index
	local opp = if duel then (if index == 2 then state else state.partner) else nil
	if t.gavel then
		local g = view.gavel
		if duel then
			local free = {}
			for at = 1, Balance.BoardCells do
				local d = opp.board[at]
				if d and not d.lockedBy and not (d.lockedUntil and now < d.lockedUntil) then
					table.insert(free, at)
				end
			end
			local cells = pick(state.rng, free, g.locks)
			for _, at in cells do
				opp.board[at].lockedUntil = now + g.lockFor
			end
			marker(state, die, cell, index, { Gv = { Cells = cells, Seat = oppIndex, Until = now + g.lockFor } })
		else
			local steps = 0
			for _, s in seatsOf(state) do
				steps = math.min(g.cap, gavelSteps(s) + 1)
				s.gavelMerges = steps
			end
			-- Until: a short flash on the dice (the buff itself lasts the whole match)
			marker(
				state,
				die,
				cell,
				index,
				{ Gv = { Decree = steps * g.coopBonus, Speed = steps * g.coopSpeed, Until = now + 2 } }
			)
		end
	elseif t.harlequin then
		local h = view.harlequin
		local cells, pips = {}, {}
		-- Duel: the opponent's board; Co-op: the teammate's; Solo: your own (not the die just made)
		local mate = if duel then opp elseif state.partner then (if index == 2 then state else state.partner) else nil
		local board = if mate then mate.board else seat.board
		local list = {}
		for at = 1, Balance.BoardCells do
			local d = board[at]
			if d and (mate or at ~= cell) and ((duel and d.pip > 1) or (not duel and d.pip < Board.MAX_PIP)) then
				table.insert(list, at)
			end
		end
		if duel then
			table.sort(list, function(a, b)
				local pa, pb = board[a].pip, board[b].pip
				if pa ~= pb then
					return pa > pb -- the highest first
				end
				return a < b
			end)
		else
			list = pick(state.rng, list, h.dice) -- random dice, each lifted by 1 or 2 pips
		end
		for i = 1, math.min(h.dice, #list) do
			local d = board[list[i]]
			d.pip = if duel
				then state.rng:NextInteger(1, d.pip - 1)
				else math.min(Board.MAX_PIP, d.pip + state.rng:NextInteger(1, h.coopPips))
			table.insert(cells, list[i])
			table.insert(pips, d.pip)
		end
		marker(state, die, cell, index, {
			Hq = {
				Cells = cells,
				Pips = pips,
				Seat = if mate then (if duel then oppIndex else 3 - index) else index,
			},
		})
	else
		local m = view.marauder
		if duel then
			for i = 1, m.grunts do
				table.insert(
					state.pending,
					{ at = now + LANE_GAP * (i - 1), dist = 0, kind = "Grunt", seat = oppIndex }
				)
			end
			marker(state, die, cell, index, { Mr = { Grunts = m.grunts, Seat = oppIndex } })
		else
			local mp = m.coopMp * Formulas.SummonCost(seat.summons)
			Economy.TryChange(seat, "mp", mp)
			marker(state, die, cell, index, { Mr = { Mp = mp } })
		end
	end
	state.out.dirty = true
end

return Ascended
