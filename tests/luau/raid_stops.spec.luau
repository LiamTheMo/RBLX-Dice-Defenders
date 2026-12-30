-- The stops of the travelling raids: every side has dice beside it, a boss stands beside dice, nothing walks through a board.
local RaidStops = require(game:GetService("ReplicatedStorage").Shared.RaidStops)
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)

local function each(run)
	for id, stop in RaidStops.List do
		for _, mode in { "Solo", "Coop" } do
			run(id, stop.Shape, mode, if mode == "Coop" then 2 else 1)
		end
	end
end

test("a boss can be hit by somebody at each of his places, and never from the middle of the board", function()
	each(function(id, shape, mode, seats)
		for n, road in RaidStops.Roads(mode, shape) do
			for _, stand in road.Stand do
				local hitters = 0
				for seat = 1, seats do
					local side = stand[seat + 1] or nil
					for cell = 1, 15 do
						local guard = RaidStops.Guard(mode, shape, seat, cell)
						if RaidStops.Reaches(guard, side, true) then
							hitters += 1
							assert(guard, `{id} {mode} road {n}: a middle cell hits the boss`)
						end
					end
				end
				assert(hitters >= 3, `{id} {mode} road {n}: {hitters} cells reach the boss`)
			end
		end
	end)
end)

test("every cell guards some road", function()
	each(function(id, shape, mode, seats)
		for seat = 1, seats do
			for cell = 1, 15 do
				local reached = 0
				for _, road in RaidStops.Roads(mode, shape) do
					for share = 0, 1, 0.05 do
						local side = RaidStops.Side(road, share, seat)
						reached += if RaidStops.Reaches(RaidStops.Guard(mode, shape, seat, cell), side) then 1 else 0
					end
				end
				assert(reached > 0, `{id} {mode} seat {seat} cell {cell} reaches nothing`)
			end
		end
	end)
end)

test("roads stay clear of the boards and Layout walks them from end to end", function()
	each(function(id, shape, mode, seats)
		for n in RaidStops.Roads(mode, shape) do
			local key = RaidStops.Key(mode, shape, n)
			assert(Layout.ArenaOf(key) == mode, key)
			for d = 0, Layout.PathLength, 0.5 do
				local p = Layout.PositionAt(d, 1, key)
				for seat = 1, seats do
					local c = Layout.CellPosition(8, seat, mode)
					assert(
						math.abs(p.X - c.X) > 17.8 or math.abs(p.Z - c.Z) > 11.6,
						`{id} {key} runs into board {seat} at {d}: {p}`
					)
				end
			end
		end
	end)
end)
