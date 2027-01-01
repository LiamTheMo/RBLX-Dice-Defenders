-- What a boss of a raid asks of the players between his attacks (Config/Raids phase field Play). Each one is another way to win an opening:
--   Reels    drums fall on cells and show a pip count; stand a die with exactly that many pips on every one of them before the clock runs out.
--   Laws     Count laws, one after the other (Shared/RaidRules.Laws): a ban must not be broken, an order must be done in time.
--   Circuit  the boss walks at the base; an unbroken chain of dice from the left rod to the right one throws him back to where he started.
--   Auras    lights settle on dice; every merge with a lit die puts its light out. Dice still lit at the end lose a pip.
--   Scales   two groups of cells are the pans of a scale: both need Need pips on them.
--   Charge   the boss runs at one column: enough pips standing together in it throw him back.
--   Flood    a lamp burns in every row the water will reach and keeps moving; a row whose lamp has no strong clean die on it when the water
--            comes is tainted (Balance.TaintMul of the damage until the die is merged), a die that is tainted already loses a pip.
--   Twins    pairs of stars: the two dice under a pair must show the same number of pips. Pairs left open at the end cost their dice a pip.
--   Herd     clay animals jump from die to die, all at once, Every so many seconds; the cell each one jumps to next is marked. Over an empty cell it
--            falls and is caught. The dice under those left at the end lose a pip.
--   Gates    Count gates, one after the other: a die with enough pips on the gate's cell opens it and stays locked behind it until the last one is
--            over. When all of them opened, the die the last one took comes back with a pip more.
-- Pure; ticked by RaidFight. In Co-op both boards get the same task and both players have to do it. Tick returns how it ended, or nil:
-- { won = share of the task that was done 0..1, hits = { [seat] = cells his blow lands on }?, water = the blow is the flood? }.
-- play.guilty = seats that just broke a law or paid no gate.
local Balance = require(script.Parent.Parent.Config.Balance)
local Board = require(script.Parent.Board)
local Formulas = require(script.Parent.Formulas)
local RaidTravel = require(script.Parent.RaidTravel)
local Validate = require(script.Parent.Validate)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Rules = require(game:GetService("ReplicatedStorage").Shared.RaidRules)

local RaidPlay = {}

local COLS, ROWS, CELLS = Layout.COLS, Layout.ROWS, Balance.BoardCells
local Kinds: { [string]: any } = {
	Reels = {},
	Laws = {},
	Circuit = {},
	Auras = {},
	Scales = {},
	Charge = {},
	Flood = {},
	Twins = {},
	Herd = {},
	Gates = {},
}

local function seatsOf(state)
	return if state.partner then { state, state.partner } else { state }
end

local function loose(die, now: number): boolean
	return not die.lockedBy and not (die.lockedUntil and die.lockedUntil > now)
end

-- Takes a random entry out of `list`.
local function draw(rng, list: { any }): any
	return table.remove(list, rng:NextInteger(1, #list))
end

local function cellsWhere(test: (number) -> any): { number }
	local list = {}
	for cell = 1, CELLS do
		if test(cell) then
			table.insert(list, cell)
		end
	end
	return list
end

-- The cells of the `n` dice with the most pips.
function RaidPlay.Top(board, n: number): { number }
	local cells = cellsWhere(function(cell)
		return board[cell]
	end)
	table.sort(cells, function(a, b)
		return if board[a].pip ~= board[b].pip then board[a].pip > board[b].pip else a < b
	end)
	return table.move(cells, 1, math.min(n, #cells), 1, {})
end

-- Reels ---------------------------------------------------------------------------------------------------------------

-- The pip counts come from dice the player has; a drum never falls where its count already stands.
function Kinds.Reels.Start(state, play, cfg, rng, now: number)
	play.at, play.wants = now + cfg.Seconds, {}
	for index, seat in seatsOf(state) do
		local board, wants, pips = seat.board, {}, {}
		local cells = cellsWhere(function(cell)
			return not board[cell] or loose(board[cell], now)
		end)
		for _, cell in cells do
			if board[cell] then
				table.insert(pips, board[cell].pip)
			end
		end
		for _ = 1, cfg.Count do
			local pip = if #pips > 0 then draw(rng, pips) else 1
			local fit = {}
			for _, cell in cells do
				if not (board[cell] and board[cell].pip == pip) then
					table.insert(fit, cell)
				end
			end
			if #fit > 0 then
				local cell = draw(rng, fit)
				table.remove(cells, table.find(cells, cell))
				table.insert(wants, { Cell = cell, Pip = pip })
			end
		end
		play.wants[index] = wants
	end
end

local function lit(seat, want): boolean
	local die = seat.board[want.Cell]
	return die and die.pip == want.Pip or false
end

function Kinds.Reels.Tick(state, play, _cfg, _rng, now: number): any?
	local done, hits = true, {}
	for index, seat in seatsOf(state) do
		hits[index] = {}
		for _, want in play.wants[index] do
			if not lit(seat, want) then
				done = false
				table.insert(hits[index], want.Cell)
			end
		end
	end
	return if done then { won = 1 } elseif now >= play.at then { won = 0, hits = hits } else nil
end

function Kinds.Reels.View(play, index: number, seat): any
	local wants = {}
	for i, want in play.wants[index] do
		wants[i] = { Cell = want.Cell, Pip = want.Pip, Lit = lit(seat, want) }
	end
	return { Wants = wants }
end

-- Laws ----------------------------------------------------------------------------------------------------------------

-- How often the player of a seat has done what a law is about.
local function count(seat, what: string): number
	return if what == "Merge" then seat.merges or 0 elseif what == "Summon" then seat.summons else seat.taps or 0
end

local function pairsOn(board): number
	local half, n = {}, 0
	for cell = 1, CELLS do
		local die = board[cell]
		if die and die.pip < 7 and not die.lockedBy then
			local key = `{die.type}{die.pip}`
			n += if half[key] then 1 else 0
			half[key] = not half[key]
		end
	end
	return n
end

-- An order nobody could carry out is never given.
local function fair(state, law, cells, now: number): boolean
	for _, seat in seatsOf(state) do
		local board = seat.board
		if law.What == "Row" then
			local dice, room = 0, 0
			for cell = 1, CELLS do
				local inside = table.find(cells, cell)
				dice += if inside and board[cell] then 1 else 0
				room += if inside or board[cell] then 0 else 1
				if inside and board[cell] and not loose(board[cell], now) then
					return false
				end
			end
			if room < dice then
				return false
			end
		elseif law.What == "Merge" and not law.Ban and pairsOn(board) < law.Need then
			return false
		elseif law.What == "Summon" and not law.Ban then
			local empty = #cellsWhere(function(cell)
				return not board[cell]
			end)
			if empty < law.Need or seat.mp < law.Need * Formulas.SummonCost(seat.summons + law.Need) then
				return false
			end
		end
	end
	return true
end

local function nextLaw(state, play, cfg, rng, now: number)
	local row, cells = rng:NextInteger(0, ROWS - 1), {}
	for col = 1, COLS do
		cells[col] = row * COLS + col
	end
	local pool = {}
	for _, id in cfg.Pool do
		if not play.used[id] and fair(state, Rules.Laws[id], cells, now) then
			table.insert(pool, id)
		end
	end
	local id = if #pool > 0 then draw(rng, pool) else "NoMerge" -- a ban is always fair
	local law = Rules.Laws[id]
	play.used[id] = true
	play.n += 1
	play.law, play.cells = law, if law.What == "Row" then cells else nil
	play.from, play.at = now + cfg.Grace, now + cfg.Grace + cfg.Seconds
	play.base = {}
	for index, seat in seatsOf(state) do
		play.base[index] = count(seat, law.What)
	end
end

function Kinds.Laws.Start(state, play, cfg, rng, now: number)
	play.used, play.n, play.kept = {}, 0, 0
	nextLaw(state, play, cfg, rng, now)
end

-- What seat `index` has done of the running law.
local function done(play, index: number, seat): number
	return count(seat, play.law.What) - play.base[index]
end

local function clear(play, seat): boolean
	for _, cell in play.cells do
		if seat.board[cell] then
			return false
		end
	end
	return true
end

function Kinds.Laws.Tick(state, play, cfg, rng, now: number): any?
	local law, broken, all = play.law, {}, true
	for index, seat in seatsOf(state) do
		local ok
		if law.Ban then
			if now < play.from then
				play.base[index] = count(seat, law.What) -- being read: nothing counts yet
			end
			ok = done(play, index, seat) == 0
			all = all and now >= play.at
		else
			ok = if law.What == "Row" then clear(play, seat) else done(play, index, seat) >= law.Need
			all = all and ok
			ok = ok or now < play.at
		end
		if not ok then
			broken[index] = true
		end
	end
	local guilty = next(broken) ~= nil
	if not guilty and not all then
		return nil
	end
	play.kept += if guilty then 0 else 1
	play.verdict = if guilty then "Guilty" else "Kept"
	play.guilty = if guilty then broken else nil
	if play.n >= cfg.Count then
		return { won = play.kept / cfg.Count }
	end
	nextLaw(state, play, cfg, rng, now)
	return nil
end

function Kinds.Laws.View(play, index: number, seat): any
	local law = play.law
	return {
		Law = law.Id,
		N = play.n,
		Of = play.of,
		Kept = play.kept,
		Verdict = play.verdict, -- how the law before this one ended
		Reading = play.lastNow < play.from,
		Have = if law.Need then math.clamp(done(play, index, seat), 0, law.Need) else nil,
		Need = law.Need,
		Cells = play.cells,
	}
end

-- Circuit -------------------------------------------------------------------------------------------------------------

-- Cells of every die that hangs together with the left rod, and whether the right rod is one of them.
local function chain(board, left: number, right: number): ({ number }, boolean)
	local seen, list = {}, {}
	local function visit(cell: number)
		if seen[cell] or not board[cell] then
			return
		end
		seen[cell] = true
		table.insert(list, cell)
		local col = (cell - 1) % COLS
		for _, near in
			{ if col > 0 then cell - 1 else 0, if col < COLS - 1 then cell + 1 else 0, cell - COLS, cell + COLS }
		do
			if near >= 1 and near <= CELLS then
				visit(near)
			end
		end
	end
	visit(left)
	return list, seen[right] == true
end

-- Rods where at least one board has no chain yet; Bent = they never share a row.
function Kinds.Circuit.Start(state, play, cfg, rng, now: number)
	play.at = now + cfg.Seconds
	local rods = {}
	for a = 0, ROWS - 1 do
		for b = 0, ROWS - 1 do
			if (a ~= b) == (cfg.Bent == true) then
				table.insert(rods, { a * COLS + 1, b * COLS + COLS })
			end
		end
	end
	repeat
		play.rods = draw(rng, rods)
		local open = false
		for _, seat in seatsOf(state) do
			local _, linked = chain(seat.board, play.rods[1], play.rods[2])
			open = open or not linked
		end
	until open or #rods == 0
	play.from = now + cfg.Grace -- a chain that stands already still gets a moment on screen
end

function Kinds.Circuit.Tick(state, play, cfg, rng, now: number): any?
	local all, hits = true, {}
	for index, seat in seatsOf(state) do
		local _, linked = chain(seat.board, play.rods[1], play.rods[2])
		all = all and linked
		if not linked then
			local dice = cellsWhere(function(cell)
				return seat.board[cell]
			end)
			hits[index] = {}
			for _ = 1, math.min(cfg.Hits, #dice) do
				table.insert(hits[index], draw(rng, dice))
			end
		end
	end
	if all and now >= play.from then
		return { won = 1 }
	end
	return if now >= play.at then { won = 0, hits = hits } else nil
end

function Kinds.Circuit.View(play, _index: number, seat): any
	return { Rods = play.rods, Links = (chain(seat.board, play.rods[1], play.rods[2])) }
end

-- Auras ---------------------------------------------------------------------------------------------------------------

-- Never more lights than there are merges to make, and first on dice that have a partner.
function Kinds.Auras.Start(state, play, cfg, rng, now: number)
	play.at, play.lights = now + cfg.Seconds, {}
	for index, seat in seatsOf(state) do
		local board, twins = seat.board, {}
		local dice = cellsWhere(function(cell)
			return board[cell] and loose(board[cell], now)
		end)
		local function key(cell: number): string
			return `{board[cell].type}{board[cell].pip}`
		end
		for _, cell in dice do
			twins[key(cell)] = (twins[key(cell)] or 0) + 1
		end
		local paired, single = {}, {}
		for _, cell in dice do
			table.insert(if twins[key(cell)] > 1 and board[cell].pip < 7 then paired else single, cell)
		end
		local lights = {}
		for _ = 1, math.min(cfg.Count, math.max(1, pairsOn(board))) do
			local from = if #paired > 0 then paired else single
			table.insert(
				lights,
				{ Cell = if #from > 0 then draw(rng, from) else rng:NextInteger(1, CELLS), Out = false }
			)
		end
		play.lights[index] = lights
	end
end

function Kinds.Auras.Merged(play, index: number, from: number, to: number)
	for _, light in play.lights[index] do
		light.Out = light.Out or light.Cell == from or light.Cell == to
	end
end

function Kinds.Auras.Tick(state, play, _cfg, _rng, now: number): any?
	local out, all, hits = 0, 0, {}
	for index, seat in seatsOf(state) do
		hits[index] = {}
		for _, light in play.lights[index] do
			all += 1
			if light.Out then
				out += 1
			elseif seat.board[light.Cell] then
				table.insert(hits[index], light.Cell)
			end
		end
	end
	return if out == all then { won = 1 } elseif now >= play.at then { won = out / all, hits = hits } else nil
end

function Kinds.Auras.View(play, index: number, _seat): any
	return { Lights = play.lights[index] }
end

-- Scales --------------------------------------------------------------------------------------------------------------

-- The two pans, three ways to lay them out: left and right, front and back, outside and inside.
local function columns(...: number): { number }
	local cols = { ... }
	return cellsWhere(function(cell)
		return table.find(cols, (cell - 1) % COLS + 1)
	end)
end
local function rowOf(row: number): { number }
	return cellsWhere(function(cell)
		return (cell - 1) // COLS == row
	end)
end
local PANS = { { columns(1, 2), columns(4, 5) }, { rowOf(0), rowOf(ROWS - 1) }, { columns(1, 5), columns(2, 4) } }

local function weight(board, cells: { number }): number
	local sum = 0
	for _, cell in cells do
		sum += if board[cell] then board[cell].pip else 0
	end
	return sum
end

-- 1 on a full board of equal dice, else 0: moving them changes nothing there, so the task would be won by doing nothing. A merge (15 dice of
-- 5 kinds always hold several pairs) makes the die that carries the extra pip.
local function even(board): number
	local pip = board[1] and board[1].pip
	for cell = 1, CELLS do
		if not board[cell] or board[cell].pip ~= pip or pip >= Board.MAX_PIP then
			return 0
		end
	end
	return 1
end

-- What both pans can weigh at once with the dice of `board`: the heaviest die first, always onto the lighter pan.
local function fairShare(board, pans): number
	local pips = {}
	for cell = 1, CELLS do
		if board[cell] then
			table.insert(pips, board[cell].pip)
		end
	end
	table.sort(pips, function(a, b)
		return a > b
	end)
	local sum, room = { 0, 0 }, { #pans[1], #pans[2] }
	for _, pip in pips do
		local pan = if room[2] == 0 or (room[1] > 0 and sum[1] <= sum[2]) then 1 else 2
		if room[pan] > 0 then
			sum[pan] += pip
			room[pan] -= 1
		end
	end
	return math.max(1, math.min(sum[1], sum[2]))
end

function Kinds.Scales.Start(state, play, cfg, rng, now: number)
	play.at, play.from = now + cfg.Seconds, now + cfg.Grace
	local rest = table.clone(PANS)
	repeat -- a scale that hangs level already is no task
		play.pans, play.need = draw(rng, rest), {}
		local level = true
		for index, seat in seatsOf(state) do
			local need = fairShare(seat.board, play.pans) + even(seat.board)
			play.need[index] = need
			level = level and weight(seat.board, play.pans[1]) >= need and weight(seat.board, play.pans[2]) >= need
		end
	until not level or #rest == 0
end

function Kinds.Scales.Tick(state, play, cfg, rng, now: number): any?
	local level, hits = true, {}
	for index, seat in seatsOf(state) do
		local a, b = weight(seat.board, play.pans[1]), weight(seat.board, play.pans[2])
		if math.min(a, b) < play.need[index] then
			level = false
			local dice = {}
			for _, cell in play.pans[if a < b then 1 else 2] do
				if seat.board[cell] then
					table.insert(dice, cell)
				end
			end
			hits[index] = {}
			for _ = 1, if now >= play.at then math.min(cfg.Hits, #dice) else 0 do
				table.insert(hits[index], draw(rng, dice))
			end
		end
	end
	if level and now >= play.from then
		return { won = 1 }
	end
	return if now >= play.at then { won = 0, hits = hits } else nil
end

function Kinds.Scales.View(play, index: number, seat): any
	return {
		Pans = play.pans,
		Have = { weight(seat.board, play.pans[1]), weight(seat.board, play.pans[2]) },
		Need = play.need[index],
	}
end

-- Charge --------------------------------------------------------------------------------------------------------------

-- He picks the weakest column; what it takes to stop him is Share of the three best dice, and always more than stands there now.
function Kinds.Charge.Start(state, play, cfg, rng, now: number)
	play.at, play.from, play.lanes = now + cfg.Seconds, now + cfg.Grace, {}
	for index, seat in seatsOf(state) do
		local board, weakest, low = seat.board, {}, math.huge
		local side = RaidTravel.BossSide(state, index) -- a travelling raid: a column beside the road he runs down
		for col = 1, COLS do
			if side == "L" and col > 2 or side == "R" and col < 4 then
				continue
			end
			local cells = columns(col)
			local sum = weight(board, cells)
			if sum < low then
				weakest, low = {}, sum
			end
			if sum == low then
				table.insert(weakest, cells)
			end
		end
		local best = weight(board, RaidPlay.Top(board, ROWS))
		play.lanes[index] = {
			Cells = draw(rng, weakest),
			Need = math.max(1, math.min(best, math.max(low + 1, math.ceil(best * cfg.Share)))) + even(board),
		}
	end
end

function Kinds.Charge.Tick(state, play, _cfg, _rng, now: number): any?
	local all, hits = true, {}
	for index, seat in seatsOf(state) do
		local lane = play.lanes[index]
		if weight(seat.board, lane.Cells) < lane.Need then
			all = false
			hits[index] = {}
			for _, cell in lane.Cells do
				if seat.board[cell] then
					table.insert(hits[index], cell)
				end
			end
		end
	end
	if all and now >= play.from then
		return { won = 1 }
	end
	return if now >= play.at then { won = 0, hits = hits } else nil
end

function Kinds.Charge.View(play, index: number, seat): any
	local lane = play.lanes[index]
	return { Cells = lane.Cells, Have = weight(seat.board, lane.Cells), Need = lane.Need }
end

-- Flood ---------------------------------------------------------------------------------------------------------------

-- `need`, or more while every cell of a full board holds a die that meets it already: a task nobody has to move a die for is none.
local function dear(board, need: number, clean: boolean?): number
	while need < Board.MAX_PIP do
		for cell = 1, CELLS do
			local die = board[cell]
			if not die or die.pip < need or (clean and die.taint) then
				return need
			end
		end
		need += 1
	end
	return need
end

local function burning(seat, cell: number, need: number): boolean
	local die = seat.board[cell]
	return die and die.pip >= need and not die.taint or false
end

-- Moves a lamp to another cell of its row, if it can to one where no die stands that would hold it.
local function shift(seat, lamp, need: number, rng)
	local dark, rest = {}, {}
	for _, cell in rowOf((lamp.Cell - 1) // COLS) do
		if cell ~= lamp.Cell then
			table.insert(if burning(seat, cell, need) then rest else dark, cell)
		end
	end
	lamp.Cell = draw(rng, if #dark > 0 then dark else rest)
end

function Kinds.Flood.Start(state, play, cfg, rng, now: number)
	play.at, play.nextShift, play.lamps, play.need = now + cfg.Seconds, now + cfg.Shift, {}, {}
	for index, seat in seatsOf(state) do
		local pips = {}
		for cell = 1, CELLS do
			local die = seat.board[cell]
			if die and not die.taint then
				table.insert(pips, die.pip)
			end
		end
		table.sort(pips)
		local need = dear(seat.board, pips[math.max(1, #pips - cfg.Rows + 1)] or 1, true) -- the player's strongest dice, one for every lamp
		play.need[index], play.lamps[index] = need, {}
		for n = 1, cfg.Rows do -- the water comes from the front row
			local lamp = { Cell = (ROWS - n) * COLS + rng:NextInteger(1, COLS) }
			shift(seat, lamp, need, rng)
			play.lamps[index][n] = lamp
		end
	end
end

function Kinds.Flood.Tick(state, play, cfg, rng, now: number): any?
	if now >= play.at then
		local kept, all, hits = 0, 0, {}
		for index, seat in seatsOf(state) do
			hits[index] = {}
			for _, lamp in play.lamps[index] do
				all += 1
				if burning(seat, lamp.Cell, play.need[index]) then
					kept += 1
				else
					table.move(rowOf((lamp.Cell - 1) // COLS), 1, COLS, #hits[index] + 1, hits[index])
				end
			end
		end
		return { won = kept / all, hits = hits, water = true }
	end
	if now >= play.nextShift and play.at - now >= cfg.Shift * 0.75 then -- the last move leaves time to answer
		play.nextShift += cfg.Shift
		for index, seat in seatsOf(state) do
			shift(seat, play.lamps[index][rng:NextInteger(1, cfg.Rows)], play.need[index], rng)
		end
	end
	return nil
end

function Kinds.Flood.View(play, index: number, seat): any
	local lamps = {}
	for n, lamp in play.lamps[index] do
		lamps[n] = { Cell = lamp.Cell, Lit = burning(seat, lamp.Cell, play.need[index]) }
	end
	return { Lamps = lamps, Need = play.need[index] }
end

-- Twins ---------------------------------------------------------------------------------------------------------------

-- Do the dice under a pair of stars match? low = the fewest pips that count (above 1 only on a full board of equal dice).
local function twins(board, pair, low: number): boolean
	local a, b = board[pair[1]], board[pair[2]]
	return a and b and a.pip == b.pip and a.pip >= low or false
end

-- Never more pairs than the board has matching dice for, and none that stands already.
function Kinds.Twins.Start(state, play, cfg, rng, now: number)
	play.at, play.from, play.stars, play.low = now + cfg.Seconds, now + cfg.Grace, {}, {}
	for index, seat in seatsOf(state) do
		local board = seat.board
		local low = if even(board) == 1 then board[1].pip + 1 else 1
		local counts, can = {}, 0
		local cells = cellsWhere(function(cell)
			local die = board[cell]
			if die then
				counts[die.pip] = (counts[die.pip] or 0) + 1
				can += if counts[die.pip] % 2 == 0 then 1 else 0
			end
			return not die or loose(die, now)
		end)
		local stars = {}
		for _ = 1, math.min(cfg.Count, math.max(1, can), #cells // 2) do
			local a = draw(rng, cells)
			local fit = {}
			for _, cell in cells do
				if not twins(board, { a, cell }, low) then
					table.insert(fit, cell)
				end
			end
			if #fit > 0 then
				local b = draw(rng, fit)
				table.remove(cells, table.find(cells, b))
				table.insert(stars, { a, b })
			end
		end
		play.stars[index], play.low[index] = stars, low
	end
end

function Kinds.Twins.Tick(state, play, _cfg, _rng, now: number): any?
	local lit, all, hits = 0, 0, {}
	for index, seat in seatsOf(state) do
		hits[index] = {}
		for _, pair in play.stars[index] do
			all += 1
			if twins(seat.board, pair, play.low[index]) then
				lit += 1
			else
				for _, cell in pair do
					if seat.board[cell] then
						table.insert(hits[index], cell)
					end
				end
			end
		end
	end
	if lit == all and now >= play.from then
		return { won = 1 }
	end
	return if now >= play.at then { won = lit / all, hits = hits } else nil
end

function Kinds.Twins.View(play, index: number, seat): any
	local list = {}
	for i, pair in play.stars[index] do
		local a, b = seat.board[pair[1]], seat.board[pair[2]]
		list[i] = {
			A = pair[1],
			B = pair[2],
			Pips = { if a then a.pip else 0, if b then b.pip else 0 },
			Lit = twins(seat.board, pair, play.low[index]),
		}
	end
	return { Twins = list, Low = if play.low[index] > 1 then play.low[index] else nil }
end

-- Herd ----------------------------------------------------------------------------------------------------------------

-- Where an animal jumps next: a die beside it that no other one has taken, else any such die, else any cell. A die that cannot be moved is no goal
-- as long as there is another.
local function aim(seat, herd, beast, rng, now: number)
	local taken = {}
	for _, other in herd do
		if other ~= beast and not other.caught then
			taken[other.cell], taken[other.next] = true, true
		end
	end
	local near, dice, rest = {}, {}, {}
	for cell = 1, CELLS do
		local die = seat.board[cell]
		if cell ~= beast.cell and not taken[cell] then
			local free = die and loose(die, now)
			table.insert(
				if free and table.find(Board.Neighbours(beast.cell), cell) then near elseif free then dice else rest,
				cell
			)
		end
	end
	beast.next = draw(rng, if #near > 0 then near elseif #dice > 0 then dice else rest)
end

-- An animal for every two dice, at most Count.
function Kinds.Herd.Start(state, play, cfg, rng, now: number)
	play.at, play.hop, play.herds = now + cfg.Seconds, now + cfg.Every, {}
	for index, seat in seatsOf(state) do
		local cells = cellsWhere(function(cell)
			return seat.board[cell]
		end)
		local herd = {}
		for i = 1, math.min(cfg.Count, math.max(1, #cells // 2)) do
			herd[i] = { cell = if #cells > 0 then draw(rng, cells) else 1, next = 0, caught = false }
		end
		for _, beast in herd do
			aim(seat, herd, beast, rng, now)
		end
		play.herds[index] = herd
	end
end

function Kinds.Herd.Tick(state, play, cfg, rng, now: number): any?
	if now < play.hop and now < play.at then
		return nil
	end
	play.hop += cfg.Every -- the last jump comes with the end
	local caught, all, hits = 0, 0, {}
	for index, seat in seatsOf(state) do
		hits[index] = {}
		local herd = play.herds[index]
		for _, beast in herd do
			if not beast.caught then
				beast.cell = beast.next
				beast.caught = not seat.board[beast.cell]
				if not beast.caught then
					table.insert(hits[index], beast.cell)
				end
			end
			caught, all = caught + (if beast.caught then 1 else 0), all + 1
		end
		for _, beast in herd do
			beast.next = 0
		end
		for _, beast in herd do
			if not beast.caught then
				aim(seat, herd, beast, rng, now)
			end
		end
	end
	return if caught == all or now >= play.at then { won = caught / all, hits = hits } else nil
end

function Kinds.Herd.View(play, index: number, seat): any
	local list = {}
	for i, beast in play.herds[index] do
		list[i] = {
			Cell = beast.cell,
			Next = if beast.caught then nil else beast.next,
			Lit = beast.caught,
			Clear = not seat.board[beast.next],
			High = seat.board[beast.cell] and true or false, -- it stands on a die
		}
	end
	return { Herd = list, Hop = play.hop }
end

-- Gates ---------------------------------------------------------------------------------------------------------------

-- The price is a die the player has; the gate never opens where one stands that could pay already or that cannot be moved.
local function nextGate(state, play, cfg, rng, now: number)
	play.n += 1
	play.from, play.at, play.gates = now + cfg.Grace, now + cfg.Grace + cfg.Seconds, {}
	for index, seat in seatsOf(state) do
		local board = seat.board
		local rich = {}
		for _, cell in RaidPlay.Top(board, CELLS) do
			if loose(board[cell], now) then
				table.insert(rich, cell)
			end
		end
		rich = table.move(rich, 1, math.ceil(#rich / 2), 1, {})
		local need = dear(board, if #rich > 0 then board[draw(rng, rich)].pip else 1)
		local cells = cellsWhere(function(cell)
			return not (board[cell] and (board[cell].pip >= need or not loose(board[cell], now)))
		end)
		play.gates[index] =
			{ Cell = if #cells > 0 then draw(rng, cells) else rng:NextInteger(1, CELLS), Need = need, Paid = false }
	end
end

function Kinds.Gates.Start(state, play, cfg, rng, now: number)
	play.n, play.kept, play.held = 0, 0, {}
	for index in seatsOf(state) do
		play.held[index] = {}
	end
	nextGate(state, play, cfg, rng, now)
end

function Kinds.Gates.Tick(state, play, cfg, rng, now: number): any?
	local broke, all = {}, true
	for index, seat in seatsOf(state) do
		local gate = play.gates[index]
		local die = seat.board[gate.Cell]
		if not gate.Paid and now >= play.from and die and die.pip >= gate.Need and loose(die, now) then
			gate.Paid = true
			die.lockedBy = state.fight.boss.id -- should she fall before the last gate, Match lets it go
			table.insert(play.held[index], { die = die, cell = gate.Cell })
			state.out.dirty = true
		end
		if not gate.Paid then
			all, broke[index] = false, true
		end
	end
	if not all and now < play.at then
		return nil
	end
	play.kept += if all then 1 else 0
	play.verdict = if all then "Kept" else "Guilty"
	play.guilty = if all then nil else broke
	if play.n >= cfg.Count then
		for _, list in play.held do
			for i, held in list do
				held.die.lockedBy = nil
				if i == cfg.Count and play.kept == cfg.Count then
					held.die.pip = math.min(held.die.pip + 1, Board.MAX_PIP)
				end
			end
		end
		return { won = play.kept / cfg.Count }
	end
	nextGate(state, play, cfg, rng, now)
	return nil
end

function Kinds.Gates.View(play, index: number, _seat): any
	local gate, held = play.gates[index], {}
	for i, taken in play.held[index] do
		held[i] = taken.cell
	end
	return {
		Held = held,
		Cell = gate.Cell,
		Need = gate.Need,
		Paid = gate.Paid,
		N = play.n,
		Of = play.of,
		Kept = play.kept,
		Verdict = play.verdict, -- how the gate before this one ended
		Reading = play.lastNow < play.from,
	}
end

-- ---------------------------------------------------------------------------------------------------------------------

function RaidPlay.Start(state, cfg, rng, now: number): any
	local play = { kind = cfg.Kind, of = cfg.Count, lastNow = now, from = now }
	Kinds[cfg.Kind].Start(state, play, cfg, rng, now)
	return play
end

function RaidPlay.Tick(state, play, cfg, rng, now: number): any?
	play.lastNow, play.guilty = now, nil
	return Kinds[play.kind].Tick(state, play, cfg, rng, now)
end

-- Seat `index` merged the die on `from` into the one on `to` (Match).
function RaidPlay.Merged(play, index: number, from: number, to: number)
	local merged = Kinds[play.kind].Merged
	if merged then
		merged(play, index, from, to)
	end
end

-- Snapshot field Fight.Play for seat `index`; Ally = the same task as the other board stands.
function RaidPlay.View(state, play, paused: number, index: number): any
	local seats = seatsOf(state)
	local function board(seat: number): any -- the client draws both boards from the same fields
		local view = Kinds[play.kind].View(play, seat, seats[seat])
		view.Kind = play.kind
		view.Hop = view.Hop and view.Hop + paused
		return view
	end
	local view = board(index)
	view.At = play.at + paused
	if #seats == 2 then
		view.Ally = board(3 - index)
	end
	return view
end

function RaidPlay.Valid(cfg: any): boolean
	local function num(v: any, low: number, high: number): boolean
		return type(v) == "number" and v >= low and v <= high
	end
	if type(cfg) ~= "table" or not num(cfg.Seconds, 3, 60) then
		return false
	elseif cfg.Kind == "Reels" then
		return Validate.IsInt(cfg.Count, 1, 6)
	elseif cfg.Kind == "Laws" then
		local ok = Validate.IsInt(cfg.Count, 1, 6)
			and num(cfg.Grace, 0.5, 5)
			and Validate.IsInt(cfg.Hits, 1, 5)
			and type(cfg.Pool) == "table"
			and #cfg.Pool >= cfg.Count
		for _, id in ok and cfg.Pool or {} do
			ok = ok and Rules.Laws[id] ~= nil
		end
		return ok
	elseif cfg.Kind == "Circuit" then
		return num(cfg.Grace, 0, 5)
			and Validate.IsInt(cfg.Hits, 1, 5)
			and num(cfg.Stride, 0.1, 10)
			and num(cfg.Surge, 0, 60)
	elseif cfg.Kind == "Auras" then
		return Validate.IsInt(cfg.Count, 1, 6)
	elseif cfg.Kind == "Scales" then
		return num(cfg.Grace, 0, 5) and Validate.IsInt(cfg.Hits, 1, 5)
	elseif cfg.Kind == "Charge" then
		return num(cfg.Grace, 0, 5) and num(cfg.Share, 0.3, 1) and num(cfg.Stride, 0.1, 10) and num(cfg.Surge, 0, 60)
	elseif cfg.Kind == "Flood" then
		return Validate.IsInt(cfg.Rows, 1, ROWS) and num(cfg.Shift, 2, cfg.Seconds)
	elseif cfg.Kind == "Twins" then
		return Validate.IsInt(cfg.Count, 1, 4) and num(cfg.Grace, 0, 5)
	elseif cfg.Kind == "Herd" then
		return Validate.IsInt(cfg.Count, 1, 4) and num(cfg.Every, 1.5, cfg.Seconds)
	elseif cfg.Kind == "Gates" then
		return Validate.IsInt(cfg.Count, 1, 7) and num(cfg.Grace, 0.3, 5) and Validate.IsInt(cfg.Hits, 1, 5)
	end
	return false
end

return RaidPlay
