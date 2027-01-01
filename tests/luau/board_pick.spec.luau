-- Layout.CellOnRay: the cell under the pointer, from the real match cameras (BoardView's drag and drop).
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local SIZE = 4 -- Dice/Visuals DICE_SIZE
local CELLS = Layout.COLS * Layout.ROWS

local function each(fn)
	for world = 1, 3 do
		for arena, seats in { Solo = 1, Coop = 2, Duel = 2 } do
			for seat = 1, seats do
				fn(Layout.CameraFor(arena, seat, world).Position, seat, arena)
			end
		end
	end
end

local function pick(eye, target, standing, seat, arena)
	return Layout.CellOnRay(eye, target - eye, SIZE, standing, seat, arena)
end

test("every visible part of a die picks that die, on every row, map and seat", function()
	local full = table.create(CELLS, true)
	each(function(eye, seat, arena)
		for cell = 1, CELLS do
			local c = Layout.CellPosition(cell, seat, arena)
			for _, at in { { 0, 4, 0 }, { 0, 4, -1.9 }, { 1.9, 4, -1.9 }, { -1.9, 4, 1.9 }, { 0, 2, 2 } } do
				local target = Vector3.new(c.X + at[1], Layout.PadTop + at[2], c.Z + at[3])
				expectEq(pick(eye, target, full, seat, arena), cell, `{arena} seat {seat} cell {cell}`)
			end
		end
	end)
end)

test(
	"a die alone on the board is picked by its top; the held die's empty pad still answers; off the board is nil",
	function()
		each(function(eye, seat, arena)
			for cell = 1, CELLS do
				local c = Layout.CellPosition(cell, seat, arena)
				local top = Vector3.new(c.X, Layout.PadTop + SIZE, c.Z)
				expectEq(pick(eye, top, { [cell] = true }, seat, arena), cell, "alone")
				expectEq(pick(eye, top - Vector3.new(0, SIZE / 2, 0), {}, seat, arena), cell, "an empty pad")
			end
			local far = Layout.CellPosition(1, seat, arena) - Vector3.new(0, 0, 14)
			expectEq(pick(eye, far, {}, seat, arena), nil, "the route behind the board")
		end)
	end
)
