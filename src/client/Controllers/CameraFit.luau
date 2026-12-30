--!strict
-- Fits the match view to phones and tablets (pure maths, tests/luau/camerafit.spec). Layout's views are drawn for a 16:9 PC; on
-- other screens the board came out tiny (25 px cells in a Duel on an iPhone) or ran under the HUD. This keeps each view's angle and
-- only zooms and slides it: as close as it can get with the player's own route and board clear of the HUD.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout)
local RaidStops = require(ReplicatedStorage.Shared.RaidStops)
local Worlds = require(ReplicatedStorage.Shared.Worlds)
local HudLogic = require(script.Parent.HudLogic)

local CameraFit = {}

export type View = { Position: Vector3, LookAt: Vector3, FieldOfView: number }

local WIDEST_CELL = 0.122 -- times the screen's height: 48 px on a phone, 100 on a tablet (a PC shows 0.115)
local MIN_ZOOM, STEP = 0.6, 0.02 -- times the PC view's zoom
local PC_ASPECT = 1.58 -- wider screens that are not phones keep the PC view
local ROUTE_HALF = 2.4 -- studs: half a route with its kerb
local ENEMY_TOP = 5 -- studs over the route: an enemy's head and health bar
local RAID_STAND = 32 -- balance studs: where a raid boss stands alone (Config/Raids SoloDist); in Co-op where the lanes meet
local RAID_HEAD = 13 -- studs: a raid boss is 15 tall, his hair may touch the ribbon
local BOARD_X, BOARD_Z = 15, 9 -- studs: half a board

-- Screen position of a world point (px from the top left) for a camera at `eye` looking at `at`.
function CameraFit.Project(p: Vector3, eye: Vector3, at: Vector3, fov: number, w: number, h: number): (number, number)
	local fy, fz = at.Y - eye.Y, at.Z - eye.Z -- the match cameras never turn left or right
	local len = math.sqrt(fy * fy + fz * fz)
	fy, fz = fy / len, fz / len
	local dx, dy, dz = p.X - eye.X, p.Y - eye.Y, p.Z - eye.Z
	local depth = dy * fy + dz * fz
	local k = h / 2 / math.tan(math.rad(fov) / 2) / depth
	return w / 2 + dx * k, h / 2 - (dz * fy - dy * fz) * k
end

-- Every place a boss can stand at on a travelling board's map (the shapes its stops use).
function CameraFit.Stands(arena: string, seat: number?): { Vector3 }
	local list, done = {}, {}
	for _, stop in RaidStops.List do
		if not done[stop.Shape] then
			done[stop.Shape] = true
			for n, road in RaidStops.Roads(arena, stop.Shape) do
				for _, stand in road.Stand do
					local key = RaidStops.Key(arena, stop.Shape, n)
					table.insert(list, Layout.PositionAt(stand[1] * Layout.PathLength, seat, key))
				end
			end
		end
	end
	return list
end

-- `left`, `right`: the px a notch takes from either side.
function CameraFit.View(
	base: View,
	arena: string,
	seat: number?,
	world: number?,
	w: number,
	h: number,
	left: number?,
	right: number?
): View
	local phone = HudLogic.isPhone(h)
	if w <= 0 or h <= 0 or (not phone and w / h > PC_ASPECT) then
		return base
	end
	local blocks = HudLogic.blocks(w, h, left or 0, right or 0)

	local clear, inside = {}, {} -- clear of the whole HUD / only inside the screen
	local function route(points, into)
		for _, p in points do
			for _, side in { -ROUTE_HALF, ROUTE_HALF } do
				table.insert(into, p + Vector3.new(side, 0, side))
				table.insert(into, p + Vector3.new(side, 0, -side))
			end
			table.insert(into, p + Vector3.new(0, ENEMY_TOP, 0))
		end
	end
	route(Layout.Path(seat, arena, world), clear)
	if arena == "Coop" then
		route(Layout.Path(if seat == 2 then 1 else 2, arena, world), inside)
	end
	local middle = Layout.CellPosition(8, seat, arena)
	for _, x in { -BOARD_X, BOARD_X } do
		table.insert(clear, middle + Vector3.new(x, 0, BOARD_Z))
	end

	local top, heads = blocks.Top, {}
	if Worlds.RunName(world) == "Odyssey" and arena ~= "Duel" then
		top = blocks.RaidTop
		heads = CameraFit.Stands(arena, seat)
	elseif Worlds.RaidMaps[world :: any] then -- the boss is what a raid is about: all of him stays under his health bar
		top = blocks.RaidTop
		local stand = if arena == "Coop" then Layout.CoopJunction + 1 else RAID_STAND
		table.insert(clear, Layout.PositionAt(stand, seat, arena, world) + Vector3.new(0, RAID_HEAD, 0))
	end

	local function fits(eye: Vector3, at: Vector3, fov: number): boolean
		for _, p in heads do -- beside the health bar there is room to the top of the screen
			local x, y = CameraFit.Project(p + Vector3.new(0, RAID_HEAD, 0), eye, at, fov, w, h)
			if y < (if x > w * 0.3 and x < w * 0.7 then top else 4) then
				return false
			end
		end
		for i, list in { clear, inside } do
			for _, p in list do
				local x, y = CameraFit.Project(p, eye, at, fov, w, h)
				if x < 4 or x > w - 4 or y < top or y > blocks.Bottom then
					return false
				end
				for _, r in if i == 1 then blocks.Corners else {} do
					if x > r.X0 and x < r.X1 and y > r.Y0 then
						return false
					end
				end
			end
		end
		return true
	end

	local aside = middle.X - base.LookAt.X -- how far the player's own board is from the middle of the map
	local here = CameraFit.Project(middle, base.Position, base.LookAt, base.FieldOfView, w, h)
	local next =
		CameraFit.Project(Layout.CellPosition(9, seat, arena), base.Position, base.LookAt, base.FieldOfView, w, h)
	local widest = h * WIDEST_CELL / (next - here)
	for zoom = widest, MIN_ZOOM, -STEP do
		local fov = base.FieldOfView / zoom
		for t = 0, if aside == 0 then 0 else 4 do
			for i = 0, 24 do -- 0, 1, -1, 2, -2 ... studs towards or away from the player
				local slide = Vector3.new(aside * t / 4, 0, if i % 2 == 1 then (i + 1) / 2 else -i / 2)
				local eye, at = base.Position + slide, base.LookAt + slide
				if fits(eye, at, fov) then
					return { Position = eye, LookAt = at, FieldOfView = fov }
				end
			end
		end
	end
	return { Position = base.Position, LookAt = base.LookAt, FieldOfView = base.FieldOfView * 1.15 }
end

return CameraFit
