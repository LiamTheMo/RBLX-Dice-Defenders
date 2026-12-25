-- What a boss of a raid asks of the players between his attacks (Config/Raids phase field Play). Each one is another way to win an opening:
--   Reels    drums fall on cells and show a pip count; stand a die with exactly that many pips on every one of them before the clock runs out.
--   Laws     Count laws, one after the other (Shared/RaidRules.Laws): a ban must not be broken, an order must be done in time.
--   Circuit  the boss walks at the base; an unbroken chain of dice from the left rod to the right one throws him back to where he started.
-- Pure; ticked by RaidFight. In Co-op both boards get the same task and both players have to do it. Tick returns how it ended, or nil:
-- { won = share of the task that was done 0..1, hits = { [seat] = cells his blow lands on }? }. play.guilty = seats that just broke a law.
local Balance = require(script.Parent.Parent.Config.Balance)
local Formulas = require(script.Parent.Formulas)
local Validate = require(script.Parent.Validate)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Rules = require(game:GetService("ReplicatedStorage").Shared.RaidRules)

local RaidPlay = {}

local COLS, ROWS, CELLS = Layout.COLS, Layout.ROWS, Balance.BoardCells
local Kinds: { [string]: any } = { Reels = {}, Laws = {}, Circuit = {} }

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

-- Snapshot field Fight.Play for seat `index`; Ally = the same task as the other board stands.
function RaidPlay.View(state, play, paused: number, index: number): any
	local seats = seatsOf(state)
	local view = Kinds[play.kind].View(play, index, seats[index])
	view.Kind, view.At = play.kind, play.at + paused
	if #seats == 2 then
		view.Ally = Kinds[play.kind].View(play, 3 - index, seats[3 - index])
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
	end
	return false
end

return RaidPlay
