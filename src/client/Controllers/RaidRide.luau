-- The travelling board of the Legends of Uruk raids on screen (server Rules/RaidTravel, snapshot.Fight.Travel; design: docs/EVENT_URUK.md).
-- Board, dice, camera and effects never move: the land does. Every stop is a model of its own (ReplicatedStorage.Maps.World7/8
-- <mode>Stops.<stop id>), LENGTH studs further up the road than the one before; on the river also DROP lower, with the plunge at the gate
-- between them. While the server says the board rides, all stops slide towards the camera. Also drawn here: which dice reach the boss, the
-- road he goes to next, the wagon's wheels, and the black water on the barge.
-- A stop's attributes are Lighting properties ("Brightness", "Atmosphere.Density"): they blend in on the way. The arena map must carry the
-- same names, BoardView puts the lobby's values back from there. Parts of a stop with the attribute "Sink" (a gate in the board's way) go that
-- many studs into the ground as the board leaves.
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Layout = require(ReplicatedStorage.Shared.Layout)
local RaidStops = require(ReplicatedStorage.Shared.RaidStops)
local Feel = require(script.Parent.Effects.Feel)
local FlashStepController = require(script.Parent.FlashStepController)
local MatchClock = require(script.Parent.MatchClock)
local PerformanceMode = require(script.Parent.PerformanceMode)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)

local RaidRide = {}

local LENGTH = 80 -- studs from stop to stop (as the maps are built: _v2/tools/stops.py)
local DROP = 9 -- studs a gate of the river goes down
local PLUNGE = { 0.6, 0.74 } -- the share of the way where it does: once the lip of the fall has passed under the whole board
local OPEN = { 0.02, 0.2 } -- the share of the way in which a gate sinks out of the board's way
local BOARD_Z, BOARD_X = 9, 15.6 -- half a board
local GOLD, NEXT = Color3.fromRGB(255, 190, 40), Color3.fromRGB(255, 92, 40)
local SAND = Color3.fromRGB(214, 176, 120)
local DUST = require(script.Parent.SharedSprites).SoftSmoke
local WATER, FOAM = Color3.fromRGB(6, 34, 34), Color3.fromRGB(84, 236, 190)

local bound: any = nil -- { map, stops, mode, seat, wheels, fx, folder, lights, tiles, sheets }
local pieces: { [number]: any } = {} -- by the number of the stop on the way: { id, model, parts, home, sinks }
local here = 1 -- the number of the stop the board stands at, or is leaving
local ride: { from: number, untilAt: number, fell: boolean? }? = nil
local travel: any = nil -- the last snapshot's
local seenAt = 0 -- sim time it came
local loop: RBXScriptConnection? = nil

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- How far the ride is: along the road, and down.
local function shares(): (number, number)
	if ride == nil then
		return 0, 0
	end
	local along = smooth((MatchClock.Now() - ride.from) / (ride.untilAt - ride.from))
	local fall = math.clamp((along - PLUNGE[1]) / (PLUNGE[2] - PLUNGE[1]), 0, 1)
	return along, if travel and travel.Kind == "Barge" then fall * fall else 0
end

-- Where something of the stop just left, or of the one ahead, is right now, from where it belongs.
function RaidRide.Behind(): Vector3
	local along, down = shares()
	return Vector3.new(0, DROP * down, LENGTH * along)
end

function RaidRide.Ahead(): Vector3
	if ride == nil then
		return Vector3.zero
	end
	return RaidRide.Behind() - Vector3.new(0, if travel and travel.Kind == "Barge" then DROP else 0, LENGTH)
end

function RaidRide.Riding(): boolean
	return ride ~= nil
end

-- The share of the board a player may walk while it rides (Layout.BoundsFor's form); nil: the whole yard.
function RaidRide.Deck(): any
	if ride == nil or bound == nil or MatchClock.Now() - ride.from < 0.5 * MatchClock.Mult() then
		return nil
	end
	local c = Layout.CellPosition(8, bound.seat, bound.mode) - Layout.ORIGIN
	return { MinX = c.X - BOARD_X, MaxX = c.X + BOARD_X, MinZ = c.Z - BOARD_Z, MaxZ = c.Z + BOARD_Z + 1 }
end

local function block(name: string, color: Color3, size: Vector3, transparency: number): Part
	local part = Instance.new("Part")
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
		name, true, false, false, false, false
	part.Material, part.Color, part.Transparency = Enum.Material.Neon, color, transparency
	part.Size = size
	part.Parent = bound.folder
	return part
end

local function drop(n: number)
	pieces[n].model:Destroy()
	pieces[n] = nil
end

local function raise(n: number, id: string?)
	local piece = pieces[n]
	if piece and piece.id ~= id then
		drop(n)
	end
	local source = id and bound.stops and bound.stops:FindFirstChild(id)
	if source == nil or pieces[n] then
		return
	end
	local model = source:Clone()
	PerformanceMode.Watch(model)
	local shift = Vector3.new(Layout.MapShift(bound.mode, bound.world), 0, 0)
	local parts, home, sinks = {}, {}, {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CFrame += shift
			table.insert(parts, part)
			table.insert(home, part.CFrame)
			sinks[#parts] = part:GetAttribute("Sink")
		end
	end
	pieces[n] = { id = id, model = model, parts = parts, home = home, sinks = sinks, at = Vector3.zero, open = 0 }
	model.Parent = bound.folder
end

local moved, goals = {}, {}
local function place()
	table.clear(moved)
	table.clear(goals)
	local along, down = shares()
	local sinks = travel and travel.Kind == "Barge"
	for n, piece in pieces do
		local at = Vector3.new(0, if sinks then -DROP * (n - here - down) else 0, -LENGTH * (n - here - along))
		local open = if n < here then 1 elseif n == here then smooth((along - OPEN[1]) / (OPEN[2] - OPEN[1])) else 0
		if piece.at ~= at or piece.open ~= open then
			piece.at, piece.open = at, open
			for i, part in piece.parts do
				table.insert(moved, part)
				table.insert(goals, piece.home[i] + at - Vector3.yAxis * ((piece.sinks[i] or 0) * open))
			end
		end
	end
	if #moved > 0 then
		workspace:BulkMoveTo(moved, goals, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, wheel in bound.wheels do
		wheel.part.CFrame = wheel.home * CFrame.Angles(-LENGTH * along / wheel.radius, 0, 0)
	end
end

local function blend(id: string, seconds: number)
	local source = bound.stops and bound.stops:FindFirstChild(id)
	local by: { [Instance]: { [string]: any } } = {}
	for name, value in if source then source:GetAttributes() else {} do
		local class, prop = string.match(name, "^(%w+)%.(%w+)$")
		local inst = if class then Lighting:FindFirstChildOfClass(class) else Lighting
		if inst then
			by[inst] = by[inst] or {}
			by[inst][prop or name] = value
		end
	end
	for inst, props in by do
		TweenService:Create(inst, TweenInfo.new(seconds, Enum.EasingStyle.Sine), props):Play()
	end
end

-- The dice that reach a boss standing at this place, as { [cell] = true }.
local function reach(road: number, dist: number): { [number]: boolean }
	local shape = RaidStops.List[travel.RideTo or travel.Stop].Shape
	local side = RaidStops.Side(RaidStops.Roads(bound.mode, shape)[road], dist / Layout.PathLength, bound.seat)
	local cells = {}
	for cell = 1, Layout.COLS * Layout.ROWS do
		cells[cell] = RaidStops.Reaches(RaidStops.Guard(bound.mode, shape, bound.seat, cell), side, not travel.Long)
	end
	return cells
end

-- Red tiles down the stretch of road he is about to stand on.
local function mark()
	for _, tile in bound.tiles do
		tile:Destroy()
	end
	table.clear(bound.tiles)
	local next = travel and travel.Next
	if next == nil then
		return
	end
	local key = RaidStops.Key(bound.mode, RaidStops.List[travel.Stop].Shape, next.Road)
	for i = -4, 4 do
		local at = Layout.PositionAt(next.Dist + i * 1.5, 1, key)
		local ahead = Layout.PositionAt(next.Dist + i * 1.5 + 0.2, 1, key)
		if (ahead - at).Magnitude > 0.01 then
			local tile =
				block("NextRoad", NEXT, Vector3.new(if i == 0 then 7 else 3.4, 0.1, if i == 0 then 3 else 0.9), 0.3)
			tile.CFrame = CFrame.lookAt(at, ahead) - Vector3.yAxis * 0.72
			table.insert(bound.tiles, tile)
		end
	end
end

local function paint()
	local wagon = travel ~= nil and travel.Kind == "Wagon" and ride == nil
	local now = if wagon then reach(travel.Road, travel.Dist) else {}
	local soon = if wagon and travel.Next then reach(travel.Next.Road, travel.Next.Dist) else {}
	for cell, light in bound.lights do
		light.on, light.soon = now[cell] == true, soon[cell] == true
	end
	mark()
end

local function sheet(seat: number)
	local c = Layout.CellPosition(8, seat, bound.mode)
	local body = block("Flood", WATER, Vector3.one, 0.22)
	body.Material, body.Reflectance = Enum.Material.SmoothPlastic, 0.12
	return { middle = c, body = body, edge = block("FloodEdge", FOAM, Vector3.one, 0.15), share = 0 }
end

local clock = 0
local function step(dt: number)
	clock += dt
	if ride then
		place()
		if not ride.fell and select(2, shares()) == 1 then -- the barge hits the water below the fall
			ride.fell = true
			local c = Layout.CellPosition(8, bound.seat, bound.mode)
			for x = -1, 1, 2 do
				RaidRide.Land(Vector3.new(c.X + x * BOARD_X, Layout.PadTop, c.Z - BOARD_Z))
			end
		end
		if MatchClock.Now() >= ride.untilAt and travel.RideUntil == nil then
			ride = nil
		end
	end
	local still = SettingsLogic.get("reducedMotion") == true
	local pulse = if still then 0.5 else 0.5 + 0.5 * math.sin(clock * 9)
	for _, light in bound.lights do
		light.gui.Enabled = light.soon or light.on
		light.fill.BackgroundTransparency = if light.soon then 0.5 + 0.35 * pulse else 0.94
		light.rim.Transparency = if light.soon then 0.6 * pulse else 0.05
		light.fill.BackgroundColor3 = if light.soon then NEXT else GOLD
		light.rim.Color = light.fill.BackgroundColor3
	end
	for _, tile in bound.tiles do
		tile.Transparency = 0.15 + 0.5 * pulse
	end
	for who, water in bound.sheets do
		local share = (if who == 1 then travel.Water else travel.AllyWater) or 0
		if share > 0 and travel.Rise then
			share += travel.Rise * (MatchClock.Now() - seenAt)
		end
		water.share += (math.clamp(share, 0, 1) - water.share) * math.min(1, dt * 5)
		local deep = 2 * BOARD_Z * water.share
		local shown = deep > 0.15
		water.body.Parent = if shown then bound.folder else nil
		water.edge.Parent = water.body.Parent
		if shown then
			local lift = Layout.PadTop + 0.5 + (if still then 0 else 0.1 * math.sin(clock * 2.1))
			local front = water.middle.Z + BOARD_Z
			water.body.Size = Vector3.new(2 * BOARD_X, 1.3, deep)
			water.body.Position = Vector3.new(water.middle.X, lift, front - deep / 2)
			water.edge.Size = Vector3.new(2 * BOARD_X, 0.2, 0.4)
			water.edge.Position = Vector3.new(water.middle.X, lift + 0.6, front - deep)
		end
	end
end

local function start(untilAt: number, seconds: number)
	if ride then
		ride.untilAt = untilAt
		return
	end
	ride = { from = untilAt - seconds, untilAt = untilAt }
	for _, fx in bound.fx do
		fx.Enabled = true
	end
	task.delay(seconds / MatchClock.Mult() * 0.9, function()
		for _, fx in if bound then bound.fx else {} do
			fx.Enabled = false
		end
	end)
	-- everybody back on board
	FlashStepController.DashTo(Layout.CellPosition(13, bound.seat, bound.mode) + Vector3.new(0, 0, 3.4))
end

-- The board has left (an enemy record said so before the snapshot did).
function RaidRide.Begin(untilAt: number)
	if bound and untilAt > MatchClock.Now() then
		start(untilAt, if travel then travel.Ride else untilAt - MatchClock.Now())
	end
end

-- A boss comes down on his new road.
function RaidRide.Land(at: Vector3)
	Feel.Shake(0.32, { Decay = 1.8 })
	local spot = Instance.new("Attachment")
	spot.WorldPosition = at
	spot.Parent = workspace.Terrain
	local dust = Instance.new("ParticleEmitter")
	dust.Texture, dust.LightInfluence, dust.Enabled = DUST, 1, false
	dust.Color = ColorSequence.new(if travel and travel.Kind == "Barge" then WATER else SAND)
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	dust.Lifetime, dust.Speed, dust.Drag = NumberRange.new(0.5, 0.9), NumberRange.new(14, 22), 4
	dust.SpreadAngle, dust.EmissionDirection = Vector2.new(180, 8), Enum.NormalId.Front
	dust.Rotation, dust.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60)
	dust.Parent = spot
	dust:Emit(26)
	task.delay(1.2, spot.Destroy, spot)
end

-- A run on the map `map` begins; stops = the folder its stops are cloned from, nil for every other map.
function RaidRide.Bind(map: Instance, parent: Instance, stops: Instance?, mode: string, seat: number, world: number)
	RaidRide.Clear()
	if stops == nil then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Ride"
	folder.Parent = parent
	bound = {
		stops = stops,
		mode = mode,
		seat = seat,
		world = world,
		folder = folder,
		wheels = {},
		fx = {},
		lights = {},
		tiles = {},
		sheets = {},
	}
	for _, i in map:GetDescendants() do
		if i:IsA("BasePart") and i:GetAttribute("Wheel") then
			table.insert(bound.wheels, { part = i, home = i.CFrame, radius = i:GetAttribute("Wheel") })
		elseif i:IsA("ParticleEmitter") and i:GetAttribute("Ride") then
			table.insert(bound.fx, i)
		end
	end
	for cell = 1, Layout.COLS * Layout.ROWS do
		local at = Layout.CellPosition(cell, seat, mode)
		local plate = block("Reach", GOLD, Vector3.new(5.2, 0.1, 5.2), 1)
		plate.Position = Vector3.new(at.X, Layout.PadTop + 0.03, at.Z)
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.LightInfluence, gui.Brightness = Enum.NormalId.Top, 0, 1.4
		gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 30
		local fill = Instance.new("Frame")
		fill.AnchorPoint, fill.Position, fill.Size =
			Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -44, 1, -44) -- inside the deck's raised borders
		local rim = Instance.new("UIStroke")
		rim.Thickness = 11
		rim.Parent = fill
		fill.Parent = gui
		gui.Parent = plate
		bound.lights[cell] = { gui = gui, fill = fill, rim = rim, on = false, soon = false }
	end
	loop = RunService.RenderStepped:Connect(step)
end

function RaidRide.Clear()
	if loop then
		loop:Disconnect()
		loop = nil
	end
	for n in pieces do
		drop(n)
	end
	if bound then
		bound.folder:Destroy()
	end
	bound, ride, travel, here = nil, nil, nil, 1
	Layout.SetStop(nil)
end

-- The land before the boss stands: view = snapshot.Stops { Kind, Stop, Ahead }. The meshes of the later stops load behind it.
function RaidRide.Open(view: any)
	if bound == nil or travel or pieces[1] then
		return
	end
	local stops = bound.stops
	task.spawn(function()
		for _, list in { { stops:FindFirstChild(view.Stop) }, { stops:FindFirstChild(view.Ahead or "") }, { stops } } do
			pcall(ContentProvider.PreloadAsync, ContentProvider, list)
		end
	end)
	raise(1, view.Stop)
	raise(2, view.Ahead)
	blend(view.Stop, 0)
	travel = view -- place() asks whether the road goes down
	place()
	travel = nil
end

-- A new snapshot: view = Fight.Travel.
function RaidRide.Sync(view: any)
	if bound == nil or not view then
		return
	end
	local first = travel == nil
	local before = travel
	travel, seenAt = view, MatchClock.Now()
	if view.RideUntil then
		here = view.N - 1
		start(view.RideUntil, view.Ride)
		raise(here, view.Stop)
		raise(here + 1, view.RideTo)
		raise(here + 2, view.Ahead)
		if first or before.RideTo ~= view.RideTo then
			blend(view.RideTo, view.Ride / MatchClock.Mult())
		end
	else
		here, ride = view.N, nil
		raise(here, view.Stop)
		raise(here + 1, view.Ahead)
		if first then
			blend(view.Stop, 0)
		end
	end
	for n in pieces do
		if n < here or n > here + 2 then
			drop(n)
		end
	end
	Layout.SetStop(bound.mode, RaidStops.List[view.RideTo or view.Stop].Shape, view.Road, view.Road)
	if view.Water and #bound.sheets == 0 then
		bound.sheets[1] = sheet(bound.seat)
		if view.AllyWater then
			bound.sheets[2] = sheet(3 - bound.seat)
		end
	end
	place()
	paint()
end

return RaidRide
