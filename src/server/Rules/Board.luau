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

-- Turns a die on the board into `newType` with fresh ability state; its pips and cell stay.
function Board.Retype(die: any, newType: string)
	die.type = newType
	die.hits = 0
	die.mirror, die.nextAt, die.rifts = nil, nil, nil -- a new type starts with fresh ability state
	die.wild, die.morphFrom, die.morphUntil = nil, nil, nil -- a used wildcard / a morph ends with the merge
	die.growAt = nil -- Growth's timer starts over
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
