-- Pure board rules: 15 cells, each a Die {id, type, pip, cd, hits} or false.
-- Every function validates fully before it mutates; a rejected call leaves the
-- board untouched. Randomness (cell, type) is chosen by the caller.
local Balance = require(script.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Config.Dice)
local Validate = require(script.Parent.Validate)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local Board = {}

Board.MAX_PIP = 7 -- shown as 7 star

function Board.New(): { any }
	local board = {}
	for i = 1, Balance.BoardCells do
		board[i] = false
	end
	return board
end

-- Up to `n` distinct entries of `list`, in the stream's order (partial Fisher-Yates on a copy).
function Board.Pick(rng, list: { number }, n: number): { number }
	local pool, picked = table.clone(list), {}
	for _ = 1, math.min(n, #pool) do
		local at = rng:NextInteger(1, #pool)
		table.insert(picked, pool[at])
		pool[at] = pool[#pool]
		pool[#pool] = nil
	end
	return picked
end

function Board.EmptyCells(board: { any }): { number }
	local cells = {}
	for i = 1, Balance.BoardCells do
		if not board[i] then
			table.insert(cells, i)
		end
	end
	return cells
end

-- Cells orthogonally adjacent to `cell` on the Layout.COLS-wide row-major grid (no wrap across rows).
function Board.Neighbours(cell: number): { number }
	local cols = Layout.COLS
	local col = (cell - 1) % cols
	local out = {}
	if col > 0 then
		table.insert(out, cell - 1)
	end
	if col < cols - 1 then
		table.insert(out, cell + 1)
	end
	if cell - cols >= 1 then
		table.insert(out, cell - cols)
	end
	if cell + cols <= Balance.BoardCells then
		table.insert(out, cell + cols)
	end
	return out
end

-- Places a pip-1 die. Codes: BadCell, CellTaken, BadType.
function Board.Summon(board: { any }, cell: any, typeId: any, id: number): (boolean, string?)
	if not Validate.IsInt(cell, 1, Balance.BoardCells) then
		return false, "BadCell"
	end
	if board[cell] then
		return false, "CellTaken"
	end
	if type(typeId) ~= "string" or Dice.Types[typeId] == nil then
		return false, "BadType"
	end
	board[cell] = { id = id, type = typeId, pip = 1, cd = 0, hits = 0 }
	return true, nil
end

-- Code IllegalMerge for anything outside: both cells occupied, from ~= to, same
-- type, same pip, pip <= 6, neither die locked by a boss.
function Board.CheckMerge(board: { any }, from: any, to: any): (boolean, string?)
	if not (Validate.IsInt(from, 1, Balance.BoardCells) and Validate.IsInt(to, 1, Balance.BoardCells)) then
		return false, "IllegalMerge"
	end
	local a, b = board[from], board[to]
	if
		from == to
		or not a
		or not b
		or (a.type ~= b.type and not a.wild and not b.wild) -- a wildcard (Moveset Wild) merges with any die
		or a.pip ~= b.pip
		or a.pip >= Board.MAX_PIP
		or a.lockedBy
		or b.lockedBy
	then
		return false, "IllegalMerge"
	end
	return true, nil
end

-- Whether any two dice on the board merge.
function Board.HasMerge(board: { any }): boolean
	for from = 1, Balance.BoardCells - 1 do
		for to = from + 1, Balance.BoardCells do
			if Board.CheckMerge(board, from, to) then
				return true
			end
		end
	end
	return false
end

-- Joker (Dice.Types[id].joker): exactly one of the two is a Joker and both show the same pips. It turns into the other die, both stay and no
-- pip is gained, so pip 7 is fine. Returns (joker cell, copied cell), or nil when this is not a copy (two Jokers merge as usual).
function Board.CheckCopy(board: { any }, from: any, to: any): (number?, number?)
	if not (Validate.IsInt(from, 1, Balance.BoardCells) and Validate.IsInt(to, 1, Balance.BoardCells)) then
		return nil
	end
	local a, b = board[from], board[to]
	if from == to or not a or not b or a.pip ~= b.pip or a.lockedBy or b.lockedBy then
		return nil
	end
	local ja, jb = Dice.Types[a.type].joker == true, Dice.Types[b.type].joker == true
	if ja == jb then
		return nil
	end
	return if ja then from else to, if ja then to else from
end

-- Patchwork (Dice.Types[id].sews): of two dice with the same pips at least one sews. Not when one is a Joker (that is a copy).
function Board.CheckSew(board: { any }, from: any, to: any): boolean
	if
		not (Validate.IsInt(from, 1, Balance.BoardCells) and Validate.IsInt(to, 1, Balance.BoardCells))
		or from == to
	then
		return false
	end
	local a, b = board[from], board[to]
	if not a or not b or a.pip ~= b.pip or a.lockedBy or b.lockedBy then
		return false
	end
	local x, y = Dice.Types[a.type], Dice.Types[b.type]
	return (x.sews ~= nil or y.sews ~= nil) and not x.joker and not y.joker
end

-- Sews the other die into the one that sews: it ends on `to`, keeps its type, gains a pip (up to 7) and carries the last `cap` types sewn in
-- (die.sewn). Each sewn die is a body that reads and writes the die that carries it, under its own type, so its moves run as its own.
-- shortcut: two sewn dice with a move of the same id share its counter; give each body its own `mv` when that matters.
function Board.Sew(board: { any }, from: number, to: number, cap: number)
	local die, food = board[to], board[from]
	if Dice.Types[die.type].sews == nil then
		die, food = food, die
	end
	local types = {}
	for _, list in { food.sewn or {}, { food }, die.sewn or {} } do
		for _, body in list do
			if Dice.Types[body.type].sews == nil and not table.find(types, body.type) then
				table.insert(types, body.type)
			end
		end
	end
	die.sewn = {}
	for i = 1, math.min(#types, cap) do
		die.sewn[i] = setmetatable({ type = types[i] }, { __index = die, __newindex = die })
	end
	die.pip = math.min(die.pip + 1, Board.MAX_PIP)
	board[from], board[to] = false, die
end

-- The types sewn into a die, newest first, or nil.
function Board.SewnTypes(die: any): { string }?
	local out = nil
	for i, body in die.sewn or {} do
		out = out or {}
		out[i] = body.type
	end
	return out
end

local function nextBody(die, i: number?)
	if i == nil then
		return 0, die
	end
	local body = die.sewn and die.sewn[i + 1]
	if body then
		return i + 1, body
	end
	return nil, nil
end

-- for _, body in Board.Bodies(die): the die itself, then every die sewn into it. An empty cell has none.
function Board.Bodies(die: any): (any, any, any)
	return if die then nextBody else next, die or {}, nil
end

-- Moves a die to an empty cell (the raid's boss fight). False, and nothing changes, for anything else; a die locked by a boss stays.
function Board.Move(board: { any }, from: any, to: any): boolean
	if not (Validate.IsInt(from, 1, Balance.BoardCells) and Validate.IsInt(to, 1, Balance.BoardCells)) then
		return false
	end
	local die = board[from]
	if not die or board[to] or die.lockedBy then
		return false
	end
	board[from], board[to] = false, die
	return true
end

-- Swaps two dice that cannot merge (a raid with Fight.Swap). False, and nothing changes, for anything else.
function Board.Swap(board: { any }, from: any, to: any): boolean
	if
		not (Validate.IsInt(from, 1, Balance.BoardCells) and Validate.IsInt(to, 1, Balance.BoardCells))
		or from == to
	then
		return false
	end
	local a, b = board[from], board[to]
	if not a or not b or a.lockedBy or b.lockedBy then
		return false
	end
	board[from], board[to] = b, a
	return true
end

-- Turns a die on the board into `newType` with fresh ability state; its pips and cell stay.
function Board.Retype(die: any, newType: string)
	die.type = newType
	die.hits = 0
	die.mirror, die.nextAt, die.rifts = nil, nil, nil -- a new type starts with fresh ability state
	die.wild, die.morphFrom, die.morphUntil = nil, nil, nil -- a used wildcard / a morph ends with the merge
	die.growAt = nil -- Growth's timer starts over
	die.sewn = nil -- a changed Patchwork drops its patches
	die.mv = nil -- Moveset counters, haste and forced crit (meters live on the seat and survive)
	-- per-die effects of the old type (Tether set, Eclipse window/clock, Doomsday countdown, Surge buff, Mint hold, web)
	die.pillar = nil -- a changed die leaves its Whiteout Pillar
	die.tether, die.web, die.mintHold = nil, nil, nil
	die.eclNext, die.eclOn, die.eclOff, die.eclBonus, die.eclBoss, die.doomAt = nil, nil, nil, nil, nil, nil
	die.surgeFrom, die.surgeUntil, die.surgeSpeed = nil, nil, nil
end

-- `from` is cleared; `to` gains a pip and takes `newType` (re-rolled by the caller).
function Board.Merge(board: { any }, from: any, to: any, newType: any): (boolean, string?)
	local ok, code = Board.CheckMerge(board, from, to)
	if not ok then
		return false, code
	end
	if type(newType) ~= "string" or Dice.Types[newType] == nil then
		return false, "BadType"
	end
	local die = board[to]
	die.pip += 1
	Board.Retype(die, newType)
	board[from] = false
	return true, nil
end

return Board
