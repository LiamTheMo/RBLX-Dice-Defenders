local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local sockets = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.PillarSockets)

for _, world in { 1, 2, 3, 4 } do
	test(`World {world} pillars stand on open paving clear of dice, routes and other sockets`, function()
		local oldWorld = Layout.World()
		Layout.SetWorld(world)
		for _, arena in { "Solo", "Coop", "Duel" } do
			local rows = sockets[arena]
			expectEq(#rows, if arena == "Solo" then 1 else 2, arena .. " seats")
			local used = {}
			for seat, row in rows do
				expectEq(#row, 3, arena .. " slots")
				for slot, pos in row do
					local label = `{arena} S{seat} #{slot}`
					local radius = if arena ~= "Duel" then 2 elseif slot == 3 then 1.1 else 1.8
					expectEq(pos.Y, 2.5, label .. " floor")
					for _, other in used do
						expect((pos - other.pos).Magnitude > radius + other.radius, label .. " separate rings")
					end
					table.insert(used, { pos = pos, radius = radius })
					for viewer = 1, #rows do
						for index = 1, Layout.COLS * Layout.ROWS do
							local d = pos - Layout.CellPosition(index, viewer, arena)
							local dx = math.max(0, math.abs(d.X) - Layout.CELL_SIZE / 2)
							local dz = math.max(0, math.abs(d.Z) - Layout.CELL_SIZE / 2)
							expect(dx * dx + dz * dz > radius ^ 2, label .. " grid clearance")
						end
						local route = Layout.Path(viewer, arena)
						for i = 2, #route do
							local a, b = route[i - 1], route[i]
							local diff = pos - a
							local line = b - a
							local offset = diff - line * math.clamp(diff:Dot(line) / line:Dot(line), 0, 1)
							expect(offset.X ^ 2 + offset.Z ^ 2 > (radius + 2) ^ 2, label .. " lane clearance")
						end
					end
				end
			end
		end
		Layout.SetWorld(oldWorld)
	end)
end

test("pillar sockets of every world lie inside the walkable bounds (a player can reach every one)", function()
	local oldWorld = Layout.World()
	for _, world in { 1, 2, 3, 4 } do
		Layout.SetWorld(world)
		for _, arena in { "Solo", "Coop", "Duel" } do
			local b = Layout.BoundsFor(arena, world)
			for seat, row in sockets[arena] do
				for slot, pos in row do
					local x, z = pos.X - Layout.ORIGIN.X, pos.Z - Layout.ORIGIN.Z
					expect(
						x >= b.MinX and x <= b.MaxX and z >= b.MinZ and z <= b.MaxZ,
						`W{world} {arena} S{seat} #{slot} outside walk bounds ({x}, {z})`
					)
				end
			end
		end
	end
	Layout.SetWorld(oldWorld)
end)
