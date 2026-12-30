-- Geometry only (docs/GDD.md): where the maps put the 5x3 boards and the enemy routes.
-- Every function that takes an arena `key` accepts 1/2 (legacy player count: Solo/Coop) or "Solo"|"Coop"|"Duel".
-- The maps are models in ReplicatedStorage.Maps (Solo, Coop, Duel), built far from the lobby map (workspace.Lobby,
-- around the world origin, where players walk between runs); BoardView clones the one a run needs. Server and
-- client share this, so an enemy's position is a pure function of its path distance.
-- Y is constant everywhere: the height a die centre and an enemy walk at above the map's pads and route.

local RaidRoads = require(script.Parent.RaidRoads)
local Worlds = require(script.Parent.Worlds)

local Layout = {}

Layout.COLS = 5
Layout.ROWS = 3
Layout.CELL_SIZE = 6 -- studs between cell centres
Layout.Y = 4 -- route top 3.2 + 0.8
Layout.PadTop = 3.4 -- top face of a map pad: dice stand here
-- Where a run's arena is shown (X/Z only; the centre cell of the board). Streaming pauses the picture when the camera
-- is beyond the streaming radius of the lobby, so arenas stay within ~1000 studs of the world origin.
Layout.ORIGIN = Vector3.new(1000, 0, 0)
Layout.COOP_ORIGIN = Vector3.new(1000, 0, 0)
Layout.DUEL_ORIGIN = Vector3.new(1000, 0, 0)
-- Where the maps were authored in ReplicatedStorage.Maps (X of each model's centre); BoardView moves a clone to the origin.
Layout.SOLO_MAP_X = 5000
Layout.COOP_MAP_X = 5800
Layout.DUEL_MAP_X = 5400
-- World 2 maps (ReplicatedStorage.Maps.World2.*) are authored >= 2000 studs from World 1 and drop into the same origins.
Layout.W2_MAP_X = table.freeze({ Solo = 9000, Duel = 9400, Coop = 9800 })
-- World 3 (Spiral Town, ReplicatedStorage.Maps.World3.*)
Layout.W3_MAP_X = table.freeze({ Solo = 13000, Duel = 13400, Coop = 13800 })
-- World 4 (Cursed School, ReplicatedStorage.Maps.World4.*)
Layout.W4_MAP_X = table.freeze({ Solo = 17000, Duel = 17400, Coop = 17800 })
-- The raid maps (Worlds.RaidMaps, ReplicatedStorage.Maps.World5.* to World8.*): no Duel is played there
Layout.RAID_MAP_X = table.freeze({
	[5] = table.freeze({ Solo = 21000, Coop = 21800 }),
	[6] = table.freeze({ Solo = 25000, Coop = 25800 }),
	[7] = table.freeze({ Solo = 29000, Coop = 29800 }),
	[8] = table.freeze({ Solo = 33000, Coop = 33800 }),
})

-- Map model to clone for a run (world 1: Maps[arenaKey], unchanged) and the X shift that moves it to its arena origin.
function Layout.MapPath(arenaKey: string, world: number?): { string }
	return if world and world >= 2 then { "World" .. world, arenaKey } else { arenaKey }
end

function Layout.MapShift(arenaKey: string, world: number?): number
	local origin = if arenaKey == "Duel"
		then Layout.DUEL_ORIGIN
		elseif arenaKey == "Coop" then Layout.COOP_ORIGIN
		else Layout.ORIGIN
	local authored = if world == 2
		then Layout.W2_MAP_X[arenaKey]
		elseif world == 3 then Layout.W3_MAP_X[arenaKey]
		elseif world == 4 then Layout.W4_MAP_X[arenaKey]
		elseif Layout.RAID_MAP_X[world] then Layout.RAID_MAP_X[world][arenaKey]
		elseif arenaKey == "Duel" then Layout.DUEL_MAP_X
		elseif arenaKey == "Coop" then Layout.COOP_MAP_X
		else Layout.SOLO_MAP_X
	return origin.X - authored
end

-- The Layout world (Worlds.Info[w].Map) whose routes Path/PositionAt use (client: set by BoardView per run). Default 1.
local activeWorld = 1

local Y = Layout.Y
local O = Layout.ORIGIN
local CO = Layout.COOP_ORIGIN
local DO = Layout.DUEL_ORIGIN

-- The roads of the travelling raids by RaidStops.Key ("Solo/Twin/1"), filled below: an enemy record names its road as its arena.
local roads: { [any]: any } = {}

-- "Solo" | "Coop" | "Duel" for an arena key (1/2 legacy numbers, the names, or a road; anything else is Solo).
local function arenaOf(key: (number | string)?): string
	local road = roads[key]
	if road then
		return road.mode
	elseif key == 2 or key == "Coop" then
		return "Coop"
	elseif key == "Duel" then
		return "Duel"
	end
	return "Solo"
end
Layout.ArenaOf = arenaOf

-- Every world: Solo's board is centred on the origin; Coop and Duel put the seats side by side (seat 1 west,
-- seat 2 east), both looking the same way. Board centres (x, z) relative to the arena origin.
local BOARDS = { Solo = { { 0, 0 } }, Coop = { { -20, 2 }, { 20, 2 } }, Duel = { { -28, 0 }, { 28, 0 } } }

-- Cell i in 1..15, row-major (row 1 is the top/back row, z negative).
function Layout.CellPosition(i: number, seat: number?, arenaKey: (number | string)?): Vector3
	local col = (i - 1) % Layout.COLS
	local row = (i - 1) // Layout.COLS
	local arena = arenaOf(arenaKey)
	local board = BOARDS[arena][if seat == 2 then 2 else 1] or BOARDS[arena][1]
	return O
		+ Vector3.new(
			board[1] + (col - (Layout.COLS - 1) / 2) * Layout.CELL_SIZE,
			Y,
			board[2] + (row - (Layout.ROWS - 1) / 2) * Layout.CELL_SIZE
		)
end

-- The cell a screen ray points at. The camera looks down at a slant, so the top of a die covers the pad behind it: the dice themselves
-- (`size`-stud cubes on the pads of the cells in `standing`) are tried first, nearest to the camera, then the pads at half a die's height.
function Layout.CellOnRay(
	origin: Vector3,
	direction: Vector3,
	size: number,
	standing: { [number]: any },
	seat: number?,
	arenaKey: (number | string)?
): number?
	local best, nearest = nil, math.huge
	for i = 1, Layout.COLS * Layout.ROWS do
		if not standing[i] then
			continue
		end
		local c = Layout.CellPosition(i, seat, arenaKey)
		local enter, leave = 0, math.huge
		for axis, mid in { X = c.X, Y = Layout.PadTop + size / 2, Z = c.Z } do
			local o, d = (origin :: any)[axis], (direction :: any)[axis]
			if math.abs(d) < 1e-9 then
				if math.abs(o - mid) > size / 2 then
					leave = -1 -- runs beside the die
				end
			else
				local a, b = (mid - size / 2 - o) / d, (mid + size / 2 - o) / d
				enter, leave = math.max(enter, math.min(a, b)), math.min(leave, math.max(a, b))
			end
		end
		if enter <= leave and enter < nearest then
			best, nearest = i, enter
		end
	end
	if best or direction.Y >= 0 then
		return best
	end
	local t = (Layout.PadTop + size / 2 - origin.Y) / direction.Y
	local x, z = origin.X + direction.X * t, origin.Z + direction.Z * t
	for i = 1, Layout.COLS * Layout.ROWS do
		local c = Layout.CellPosition(i, seat, arenaKey)
		if math.abs(x - c.X) <= Layout.CELL_SIZE / 2 and math.abs(z - c.Z) <= Layout.CELL_SIZE / 2 then
			return i
		end
	end
	return nil
end

-- The walked route is the middle of each map's route strip. The server balances waves against a fixed
-- 124-stud route (VIRTUAL_LENGTH); the maps' routes are shorter, so path distance stays in those balance
-- studs and PositionAt scales it onto the real route. Enemies take the same time to cross either way.
local VIRTUAL_LENGTH = 124

-- Rift Dungeon routes (bottom leg z=13) (world 1), measured on the map's path pieces: portal, round the board with radius-6 corners, exit
-- gate. Each is a list of {x, z} on the walked centre line. (Generated by Assets/Models/Worlds/_v2/RiftDungeon/map/layouts.py.)
local function line(origin: Vector3, points: { { number } })
	local out = {}
	for i, p in points do
		out[i] = origin + Vector3.new(p[1], Y, p[2])
	end
	return table.freeze(out)
end

Layout.Waypoints = line(O, {
	{ -28, -20 },
	{ -27.543, -17.704 },
	{ -26.243, -15.757 },
	{ -24.296, -14.457 },
	{ -22, -14 },
	{ 14, -14 },
	{ 16.296, -13.543 },
	{ 18.243, -12.243 },
	{ 19.543, -10.296 },
	{ 20, -8 },
	{ 20, 7 },
	{ 19.543, 9.296 },
	{ 18.243, 11.243 },
	{ 16.296, 12.543 },
	{ 14, 13 },
	{ -16, 13 },
	{ -18.296, 12.543 },
	{ -20.243, 11.243 },
	{ -21.543, 9.296 },
	{ -22, 7 },
	{ -22, 4 },
})
local COOP_JUNCTION_INDEX = 6 -- waypoint where the two co-op lanes meet

-- cumulative[i] = real distance (studs) of waypoint i along the route.
local function distances(points)
	local cumulative = { 0 }
	for i = 2, #points do
		cumulative[i] = cumulative[i - 1] + (points[i] - points[i - 1]).Magnitude
	end
	return cumulative
end

-- One route set per world: paths per mode, cumulative real distances and the balance-studs-per-real-stud scale.
local function route(paths)
	local walked = distances(paths[1])
	return { paths = paths, walked = walked, scale = VIRTUAL_LENGTH / walked[#walked] }
end

local worlds = {
	{
		Solo = route({ Layout.Waypoints }),
		Coop = route({
			line(CO, {
				{ -36, -18 },
				{ -35.543, -15.704 },
				{ -34.243, -13.757 },
				{ -32.296, -12.457 },
				{ -30, -12 },
				{
					0,
					-12,
				},
				{
					0,
					14,
				},
			}),
			line(CO, {
				{ 36, -18 },
				{ 35.543, -15.704 },
				{ 34.243, -13.757 },
				{ 32.296, -12.457 },
				{ 30, -12 },
				{ 0, -12 },
				{
					0,
					14,
				},
			}),
		}),
		Duel = route({
			line(DO, {
				{ -56, -20 },
				{ -55.543, -17.704 },
				{ -54.243, -15.757 },
				{ -52.296, -14.457 },
				{ -50, -14 },
				{ -14, -14 },
				{ -11.704, -13.543 },
				{ -9.757, -12.243 },
				{ -8.457, -10.296 },
				{ -8, -8 },
				{ -8, 7 },
				{ -8.457, 9.296 },
				{ -9.757, 11.243 },
				{ -11.704, 12.543 },
				{ -14, 13 },
				{ -44, 13 },
				{ -46.296, 12.543 },
				{ -48.243, 11.243 },
				{ -49.543, 9.296 },
				{ -50, 7 },
				{ -50, 4 },
			}),
			line(DO, {
				{ 56, -20 },
				{ 55.543, -17.704 },
				{ 54.243, -15.757 },
				{ 52.296, -14.457 },
				{ 50, -14 },
				{ 14, -14 },
				{ 11.704, -13.543 },
				{ 9.757, -12.243 },
				{ 8.457, -10.296 },
				{ 8, -8 },
				{ 8, 7 },
				{ 8.457, 9.296 },
				{ 9.757, 11.243 },
				{ 11.704, 12.543 },
				{ 14, 13 },
				{ 44, 13 },
				{ 46.296, 12.543 },
				{ 48.243, 11.243 },
				{ 49.543, 9.296 },
				{ 50, 7 },
				{ 50, 4 },
			}),
		}),
	},
	{
		-- Infinite Rooms: World 1's way round on straight planks, corners cut by 2 studs.
		-- (Generated by Assets/Models/Worlds/_v2/InfiniteRooms/map/layouts.py.)
		Solo = route({
			line(O, {
				{ -28, -20 },
				{ -28, -16 },
				{ -26, -14 },
				{ 18, -14 },
				{ 20, -12 },
				{ 20, 11 },
				{ 18, 13 },
				{ -20, 13 },
				{ -22, 11 },
				{ -22, 4 },
			}),
		}),
		Coop = route({
			line(CO, { { -36, -18 }, { -36, -14 }, { -34, -12 }, { 0, -12 }, { 0, 14.97 } }),
			line(CO, { { 36, -18 }, { 36, -14 }, { 34, -12 }, { 0, -12 }, { 0, 14.97 } }),
		}),
		Duel = route({
			line(DO, {
				{ -56, -20 },
				{ -56, -16 },
				{ -54, -14 },
				{ -10, -14 },
				{ -8, -12 },
				{ -8, 11 },
				{ -10, 13 },
				{ -48, 13 },
				{ -50, 11 },
				{ -50, 4 },
			}),
			line(DO, {
				{ 56, -20 },
				{ 56, -16 },
				{ 54, -14 },
				{ 10, -14 },
				{ 8, -12 },
				{ 8, 11 },
				{ 10, 13 },
				{ 48, 13 },
				{ 50, 11 },
				{ 50, 4 },
			}),
		}),
	},
	-- Spiral Town. Solo and Co-op walk World 1's shape (tunnel -> round the board -> spiral gate; two lanes meeting at the
	-- same junction). Duel: one upside-down U per seat, in at the bottom left, out at the bottom right.
	-- (Generated by Assets/Models/Worlds/_v2/W3_SpiralTown/build/layouts.py.)
	{
		Solo = route({
			line(O, {
				{ -28, -20 },
				{ -27.706, -18.146 },
				{ -26.854, -16.473 },
				{ -25.527, -15.146 },
				{ -23.854, -14.294 },
				{ -22, -14 },
				{ 14, -14 },
				{ 15.854, -13.706 },
				{ 17.527, -12.854 },
				{ 18.854, -11.527 },
				{ 19.706, -9.854 },
				{ 20, -8 },
				{ 20, 7 },
				{ 19.706, 8.854 },
				{ 18.854, 10.527 },
				{ 17.527, 11.854 },
				{ 15.854, 12.706 },
				{ 14, 13 },
				{ -16, 13 },
				{ -17.854, 12.706 },
				{ -19.527, 11.854 },
				{ -20.854, 10.527 },
				{ -21.706, 8.854 },
				{ -22, 7 },
				{ -22, 4 },
			}),
		}),
		Coop = route({
			line(CO, {
				{ -36, -18 },
				{ -35.706, -16.146 },
				{ -34.854, -14.473 },
				{ -33.527, -13.146 },
				{ -31.854, -12.294 },
				{ -30, -12 },
				{ 0, -12 },
				{ 0, 14 },
			}),
			line(CO, {
				{ 36, -18 },
				{ 35.706, -16.146 },
				{ 34.854, -14.473 },
				{ 33.527, -13.146 },
				{ 31.854, -12.294 },
				{ 30, -12 },
				{ 0, -12 },
				{ 0, 14 },
			}),
		}),
		Duel = route({
			line(DO, {
				{ -47, 15 },
				{ -47, -8 },
				{ -46.706, -9.854 },
				{ -45.854, -11.527 },
				{ -44.527, -12.854 },
				{ -42.854, -13.706 },
				{ -41, -14 },
				{ -15, -14 },
				{ -13.146, -13.706 },
				{ -11.473, -12.854 },
				{ -10.146, -11.527 },
				{ -9.294, -9.854 },
				{ -9, -8 },
				{ -9, 15 },
			}),
			line(DO, {
				{ 9, 15 },
				{ 9, -8 },
				{ 9.294, -9.854 },
				{ 10.146, -11.527 },
				{ 11.473, -12.854 },
				{ 13.146, -13.706 },
				{ 15, -14 },
				{ 41, -14 },
				{ 42.854, -13.706 },
				{ 44.527, -12.854 },
				{ 45.854, -11.527 },
				{ 46.706, -9.854 },
				{ 47, -8 },
				{ 47, 15 },
			}),
		}),
	},
}
worlds[4] = worlds[3] -- Cursed School's paths follow the same lines (its RoutePlan.png)
for map in Layout.RAID_MAP_X do
	worlds[map] = worlds[3] -- and so do the raid maps'
end
for shape, modes in RaidRoads do
	for mode, list in modes do
		for n, road in list do
			local r = route({ line(O, road.Points) }) :: any
			r.mode = mode
			roads[`{mode}/{shape}/{n}`] = r
		end
	end
end
Layout.PathLength = VIRTUAL_LENGTH
Layout.CoopJunction = worlds[1].Coop.walked[COOP_JUNCTION_INDEX] * worlds[1].Coop.scale -- server balance: World 1 values
Layout.CoopPathLength = VIRTUAL_LENGTH

function Layout.SetWorld(world: number?)
	activeWorld = Worlds.LayoutOf(world)
end
function Layout.World(): number
	return activeWorld
end

-- Client: the raid stands at a stop with these roads (nil = no travelling raid); first and second = the roads that whatever only knows a seat
-- uses (effects that draw along "the lane").
local stop: { [number]: any }? = nil
function Layout.SetStop(mode: string?, shape: string?, first: number?, second: number?)
	stop = if mode and shape
		then { roads[`{mode}/{shape}/{first or 1}`], roads[`{mode}/{shape}/{second or first or 1}`] }
		else nil
end

local function routeOf(seat: number?, arenaKey: (number | string)?, world: number?): (any, any)
	local road = roads[arenaKey] or (stop and world == nil and stop[if seat == 2 then 2 else 1])
	if road then
		return road, road.paths[1]
	end
	local r = worlds[world or activeWorld][arenaOf(arenaKey)]
	return r, r.paths[if seat == 2 and r.paths[2] then 2 else 1]
end

function Layout.Path(seat: number?, arenaKey: (number | string)?, world: number?)
	local _, points = routeOf(seat, arenaKey, world)
	return points
end

-- World position at `dist` balance studs along the path, clamped to [0, PathLength].
function Layout.PositionAt(dist: number, seat: number?, arenaKey: (number | string)?, world: number?): Vector3
	local r, waypoints = routeOf(seat, arenaKey, world)
	local walked, scale = r.walked, r.scale
	if dist ~= dist or dist <= 0 then
		return waypoints[1]
	end
	dist /= scale
	if dist >= walked[#walked] or dist * scale >= VIRTUAL_LENGTH then
		return waypoints[#waypoints]
	end
	for i = 2, #waypoints do
		if dist <= walked[i] then
			local t = (dist - walked[i - 1]) / (walked[i] - walked[i - 1])
			return waypoints[i - 1] + (waypoints[i] - waypoints[i - 1]) * t
		end
	end
	return waypoints[#waypoints]
end

-- Where a player's body may walk during a run, as X/Z limits around ORIGIN (CameraController clamps the body to it).
-- MaxX keeps the whole body on screen at the bottom corners of a 16:10 window.
Layout.WalkBounds = table.freeze({
	Solo = table.freeze({ MinX = -30, MaxX = 30, MinZ = -17, MaxZ = 16 }),
	Coop = table.freeze({ MinX = -40, MaxX = 40, MinZ = -17, MaxZ = 16 }),
	Duel = table.freeze({ MinX = -54, MaxX = 54, MinZ = -17, MaxZ = 16 }),
})
-- World 2 (Infinite Rooms): the deck inside its rails.
local W2_BOUNDS = table.freeze({
	Solo = table.freeze({ MinX = -30, MaxX = 30, MinZ = -17, MaxZ = 16 }),
	Coop = table.freeze({ MinX = -40, MaxX = 40, MinZ = -17, MaxZ = 16 }),
	Duel = table.freeze({ MinX = -54, MaxX = 54, MinZ = -17, MaxZ = 16 }),
})
-- World 3 (Spiral Town): the street between the back row, the garden / shrine sides and the foreground roofs.
local W3_BOUNDS = table.freeze({
	Solo = table.freeze({ MinX = -25, MaxX = 25, MinZ = -18.5, MaxZ = 16 }),
	Coop = table.freeze({ MinX = -40, MaxX = 40, MinZ = -18.5, MaxZ = 16 }),
	Duel = table.freeze({ MinX = -52, MaxX = 52, MinZ = -18.5, MaxZ = 16 }),
})
-- World 4 (Cursed School): the yard between the class wings, the garden walls and the foreground roofs.
local W4_BOUNDS = table.freeze({
	Solo = table.freeze({ MinX = -25, MaxX = 25, MinZ = -17.5, MaxZ = 16 }),
	Coop = table.freeze({ MinX = -40, MaxX = 40, MinZ = -17, MaxZ = 16 }),
	Duel = table.freeze({ MinX = -52, MaxX = 52, MinZ = -18.5, MaxZ = 16 }),
})
local BOUNDS = { Layout.WalkBounds, W2_BOUNDS, W3_BOUNDS, W4_BOUNDS }
for map in Layout.RAID_MAP_X do
	BOUNDS[map] = W4_BOUNDS -- the same yard
end
function Layout.BoundsFor(arenaKey: (number | string)?, world: number?)
	return (BOUNDS[world or activeWorld] or W2_BOUNDS)[arenaOf(arenaKey)]
end

-- Fixed top-down-ish views framing each map's route, board and back wall (tuned for phones: 844x390 and 667x375). Both seats of a
-- mode see the same side-by-side map from the south.
local function view(origin: Vector3, height: number, back: number, lookZ: number, fov: number)
	return table.freeze({
		Position = origin + Vector3.new(0, height, back),
		LookAt = origin + Vector3.new(0, 3.2, lookZ),
		FieldOfView = fov,
	})
end
local views = {
	table.freeze({ Solo = view(O, 46, 32, -5, 54), Coop = view(CO, 56, 38, -4, 54), Duel = view(DO, 68, 44, -3.5, 56) }),
	table.freeze({ Solo = view(O, 45, 33, -5, 54), Coop = view(CO, 55, 40, -4, 54), Duel = view(DO, 67, 46, -3.5, 56) }),
	table.freeze({ Solo = view(O, 45, 33, -5, 54), Coop = view(CO, 55, 40, -4, 54), Duel = view(DO, 66, 47, -4, 56) }),
}
views[4] = views[3]
for map in Layout.RAID_MAP_X do
	views[map] = views[3]
end
-- The travelling boards: a boss can stand on the road behind the board, so the view is wider and higher (his head under the call-out ribbon).
views[7] = table.freeze({ Solo = view(O, 45, 33, -8, 58), Coop = view(CO, 55, 40, -6, 56), Duel = views[3].Duel })
views[8] = views[7]
Layout.Camera = views[1].Solo

function Layout.CameraFor(arenaKey: (number | string)?, _seat: number?, world: number?)
	return (views[world or activeWorld] or views[1])[arenaOf(arenaKey)]
end
function Layout.CoopCameraFor(seat: number?)
	return Layout.CameraFor("Coop", seat)
end

-- Yaw (radians) to turn dice by so their faces read upright: the uploaded models face away from the camera.
function Layout.DiceYaw(_arenaKey: (number | string)?, _seat: number?): number
	return math.pi
end

function Layout.DuelCamera(seat: number?)
	return Layout.CameraFor("Duel", seat)
end

return table.freeze(Layout)
