-- CameraFit: the match view on phones and tablets (big enough dice, nothing of the player's own under the HUD).
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local C = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local CameraFit = require(C.CameraFit)
local HudLogic = require(C.HudLogic)

local SCREENS = { -- w, h, notch, smallest cell allowed per mode (px): an iPhone's dice were 35 / 29 / 23 px wide before
	{ 749, 388, 0, { Solo = 42, Coop = 34, Duel = 34 } }, -- the same phone as the engine reports it: the notch already cut off
	{ 844, 390, 47, { Solo = 42, Coop = 36, Duel = 36 } },
	{ 667, 375, 0, { Solo = 36, Coop = 30, Duel = 30 } },
	{ 640, 360, 0, { Solo = 33, Coop = 28, Duel = 28 } },
	{ 932, 430, 59, { Solo = 46, Coop = 39, Duel = 39 } },
	{ 1180, 820, 0, { Solo = 80, Coop = 60, Duel = 55 } },
	{ 1024, 768, 0, { Solo = 70, Coop = 55, Duel = 50 } },
}

local function each(fn)
	for _, screen in SCREENS do
		for world = 1, 8 do
			for arena, seats in { Solo = 1, Coop = 2, Duel = 2 } do
				for seat = 1, seats do
					local base = Layout.CameraFor(arena, seat, world)
					local v = CameraFit.View(base, arena, seat, world, screen[1], screen[2], screen[3], screen[3])
					fn(v, screen, world, arena, seat, `{screen[1]}x{screen[2]} world {world} {arena} seat {seat}`)
				end
			end
		end
	end
end

test("the dice are big enough to grab, and never bigger than the screen can take", function()
	each(function(v, screen, world, arena, seat, name)
		local a = CameraFit.Project(
			Layout.CellPosition(8, seat, arena),
			v.Position,
			v.LookAt,
			v.FieldOfView,
			screen[1],
			screen[2]
		)
		local b = CameraFit.Project(
			Layout.CellPosition(9, seat, arena),
			v.Position,
			v.LookAt,
			v.FieldOfView,
			screen[1],
			screen[2]
		)
		local least = screen[4][arena] - (if world > 6 then 2 else 0) -- an Odyssey also shows the boss behind the board
		expect(b - a >= least, `{name}: a cell is {b - a} px`)
		expect((b - a) * 5 <= screen[1] * 0.5, `{name}: the board takes {(b - a) * 5} px`)
	end)
end)

test("every cell of the own board and the own route is on the screen and clear of the HUD", function()
	each(function(v, screen, world, arena, seat, name)
		local blocks = HudLogic.blocks(screen[1], screen[2], screen[3], screen[3])
		local points = table.clone(Layout.Path(seat, arena, world))
		for cell = 1, Layout.COLS * Layout.ROWS do
			table.insert(points, Layout.CellPosition(cell, seat, arena))
		end
		for _, p in points do
			local x, y = CameraFit.Project(p, v.Position, v.LookAt, v.FieldOfView, screen[1], screen[2])
			expect(x > 0 and x < screen[1] and y > blocks.Top and y < blocks.Bottom, `{name}: {x}, {y}`)
			for _, r in blocks.Corners do
				expect(not (x > r.X0 and x < r.X1 and y > r.Y0), `{name}: under the HUD at {x}, {y}`)
			end
		end
	end)
end)

test("a PC keeps the view the maps were built for", function()
	local base = Layout.CameraFor("Solo", 1, 3)
	expect(CameraFit.View(base, "Solo", 1, 3, 1920, 1080, 0, 0) == base, "16:9")
	expect(CameraFit.View(base, "Solo", 1, 3, 1280, 800, 0, 0) == base, "16:10")
end)

test("a raid boss stands on the screen under his health bar, not behind it", function()
	each(function(v, screen, world, arena, seat, name)
		if world < 5 or world > 6 or arena == "Duel" then
			return
		end
		local stand = Layout.PositionAt(if arena == "Coop" then Layout.CoopJunction + 1 else 32, seat, arena, world)
		local _, y =
			CameraFit.Project(stand + Vector3.new(0, 13, 0), v.Position, v.LookAt, v.FieldOfView, screen[1], screen[2])
		expect(y >= HudLogic.blocks(screen[1], screen[2], screen[3], screen[3]).RaidTop, `{name}: his head is at {y}`)
	end)
end)

-- The two Odyssey maps: a boss may stand on the road behind the board. PC sizes count here too, the maps have a view of their own.
test("an Odyssey boss shows his face at every place he can stand at", function()
	local screens = table.clone(SCREENS)
	for _, pc in { { 1920, 1080, 0 }, { 1232, 751, 0 }, { 1280, 800, 0 } } do
		table.insert(screens, pc)
	end
	for _, screen in screens do
		for arena, seats in { Solo = 1, Coop = 2 } do
			for seat = 1, seats do
				local w, h = screen[1], screen[2]
				local v = CameraFit.View(Layout.CameraFor(arena, seat, 7), arena, seat, 7, w, h, screen[3], screen[3])
				local top = HudLogic.blocks(w, h, screen[3], screen[3]).RaidTop
				for _, p in CameraFit.Stands(arena, seat) do
					local x, y = CameraFit.Project(p + Vector3.new(0, 12, 0), v.Position, v.LookAt, v.FieldOfView, w, h)
					local under = x > w * 0.3 and x < w * 0.7
					expect(y >= (if under then top else 0), `{w}x{h} {arena} seat {seat}: his chin is at {x}, {y}`)
				end
			end
		end
	end
end)
