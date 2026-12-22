--!strict
-- S04 Sanguine oath blades: up to 8 blades fanned around the floating helm, one per oath held (the server meter
-- `Mt.oath` of every S04 marker). Brighten on oathedge, go dark and re-form on crimsonvow. Each sword uses a luminous
-- spine and guard plus a tapered red edge on Full, one shared Heartbeat while any blade lives, anchored to the die
-- anchor (so they follow its scale and vanish with it). Low quality and reduced motion: no bob, 20 updates per second.
-- slot() is pure (tests/luau/dice_overhaul.spec.luau).

local RunService = game:GetService("RunService")
local Spike = require(script.Parent.Parent.FxMeshes).FxShared_Spike

local OathBlades = {}

OathBlades.MAX = 8
local HELM = { x = 1.0, y = 3.3, z = 1.69 } -- OrnamentData S04 hover, die-local
local ARC_DEG = 70 -- half fan angle
local BASE = Color3.fromHex("#D81D3F")
local HOT = Color3.fromHex("#FFE3E8")
local DARK = Color3.fromHex("#2A0710")
local BLADE = Vector3.new(0.125, 1.7, 0.135)
local GUARD = Vector3.new(0.62, 0.135, 0.18)
local EDGE = Vector3.new(0.38, 1.85, 0.105)
local GRIP_Y = -0.51
local EDGE_Y = GRIP_Y + EDGE.Y * 0.5

type Edge = { part: Part, mesh: SpecialMesh }
type Blade = { part: Part, guard: Part, slot: number, edge: Edge? }
type Entry = { anchor: BasePart, blades: { Blade }, count: number, hotAt: number?, vowAt: number?, t0: number }

local entries: { [BasePart]: Entry } = {}
local conn: RBXScriptConnection? = nil
local lowMotion = false
local MAX_FLIGHTS = 24
local flights: { [Part]: () -> () } = {}
local flightCount = 0

-- Slot i of n (1-based; the first oath hangs in the middle, the next ones alternate right and left): die-local offset
-- from the die centre (studs for the 4-stud die) and the roll in degrees.
function OathBlades.slot(i: number, n: number): (number, number, number, number)
	local order = (if i % 2 == 1 then (i - 1) / 2 else -i / 2) -- 0, -1, 1, -2, 2 ...
	local spread = ARC_DEG / math.max(1, math.min(OathBlades.MAX, math.max(n, 3)) / 2)
	local deg = math.clamp(order * math.min(spread, 20), -ARC_DEG, ARC_DEG)
	local rad = math.rad(deg)
	return math.sin(rad) * 2.55, HELM.y + 0.15 + math.cos(rad) * 0.85, HELM.z + 0.45, deg
end

-- A shallow horseshoe in the board camera's image plane. The die model's
-- extra half turn and the steep camera both hide a world-vertical fan.
-- Keep the tips nearly upright and leave the center open for the pip count.
function OathBlades.arc(i: number, n: number): (number, number, number)
	local rank = if i % 2 == 1 then (i - 1) / 2 else -i / 2
	local centered = rank + (if n % 2 == 0 then 0.5 else 0)
	-- Even horizontal pitch keeps the two outermost uprights from stacking.
	local u = centered / math.max(1.5, (n - 1) / 2)
	return 2.84 * u, 2.35 - 2.15 * u * u, -15 * u
end

function OathBlades.SetQuality(isLow: boolean, reduced: boolean)
	lowMotion = isLow or reduced
end

local function newPart(anchor: BasePart, name: string, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Material = Enum.Material.Neon
	p.Color = BASE
	p.Size = size
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow, p.Massless = true, false, false, false, false, true
	p.Transparency = 1
	p.Parent = anchor
	return p
end

-- Keep the bright central fuller readable through both faces. The spine also
-- serves as a grip, and carries the silhouette if the mesh is still loading.
local function newEdge(spine: Part): Edge
	local part = newPart(spine, "OathEdge", EDGE)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = Spike.MeshId
	mesh.Parent = part
	return { part = part, mesh = mesh }
end

local function poseEdge(edge: Edge, frame: CFrame, scale: number, transparency: number)
	edge.mesh.Scale = EDGE * scale / Spike.Size
	edge.part.CFrame = frame * CFrame.new(0, EDGE_Y * scale, 0)
	edge.part.Transparency = transparency
end

local function pose(e: Entry, now: number)
	local k = e.anchor.Size.X / 4
	local n = #e.blades
	local fade = 1
	if e.vowAt then
		local u = (now - e.vowAt) / 1.4
		fade = if u < 0.25 then 1 - u / 0.25 else math.min(1, (u - 0.25) / 0.75) -- dark, then re-form
		if u >= 1 then
			e.vowAt = nil
		end
	end
	local hot = 0
	if e.hotAt then
		hot = math.max(0, 1 - (now - e.hotAt) / 0.35)
		if hot <= 0 then
			e.hotAt = nil
		end
	end
	local camera = workspace.CurrentCamera
	local face = if camera and not lowMotion then CFrame.new(e.anchor.Position) * camera.CFrame.Rotation else nil
	local scale = if face then 1.24 * k else k
	for _, b in e.blades do
		local frame: CFrame
		if face then
			local x, y, tilt = OathBlades.arc(b.slot, n)
			local bob = math.sin((now - e.t0) * 2 + b.slot) * 0.07
			frame = face * CFrame.new(x * k, (y + bob) * k, 2.65 * k) * CFrame.Angles(0, 0, math.rad(tilt))
		else
			local x, y, z, roll = OathBlades.slot(b.slot, n)
			frame = e.anchor.CFrame * CFrame.new(x * k, y * k, z * k) * CFrame.Angles(0, 0, math.rad(-roll * 0.64))
		end
		b.part.CFrame = frame
		b.guard.CFrame = frame * CFrame.new(0, GRIP_Y * scale, 0)
		b.part.Size = BLADE * scale
		b.guard.Size = GUARD * scale
		local color = BASE:Lerp(HOT, math.min(1, 0.5 + 0.03 * n + hot * 0.5))
			:Lerp(DARK, if e.vowAt and fade < 1 then 1 - fade else 0)
		local transparency = math.clamp(0.1 + (1 - fade) * 0.9, 0, 1)
		b.part.Color, b.guard.Color = color, BASE:Lerp(HOT, hot)
		b.part.Transparency, b.guard.Transparency = transparency, transparency
		if lowMotion then
			if b.edge then
				b.edge.part:Destroy()
				b.edge = nil
			end
		else
			local edge = b.edge or newEdge(b.part)
			b.edge = edge
			poseEdge(edge, frame, scale, transparency)
		end
	end
end

local lastUpdate = 0
local function step()
	local now = os.clock()
	if lowMotion and now - lastUpdate < 0.05 then
		return
	end
	lastUpdate = now
	for anchor, e in entries do
		if not anchor:IsDescendantOf(game) then
			OathBlades.Remove(anchor) -- die removed / sold / destroyed
		elseif anchor:IsDescendantOf(workspace) then
			pose(e, now)
		end
	end
	if next(entries) == nil and conn then
		conn:Disconnect()
		conn = nil
	end
end

function OathBlades.Remove(anchor: BasePart)
	local e = entries[anchor]
	if e then
		for _, b in e.blades do
			b.part:Destroy()
			b.guard:Destroy()
		end
		entries[anchor] = nil
	end
end

-- Match the blade count to the oath meter (0 removes them all).
function OathBlades.Set(anchor: BasePart, oaths: number)
	local count = math.clamp(math.floor(oaths + 0.5), 0, OathBlades.MAX)
	local e = entries[anchor]
	if count == 0 then
		OathBlades.Remove(anchor)
		return
	end
	if e == nil then
		e = { anchor = anchor, blades = {}, count = 0, t0 = os.clock() }
		entries[anchor] = e
	end
	local entry = e :: Entry
	while #entry.blades < count do
		table.insert(entry.blades, {
			part = newPart(anchor, "OathBlade", BLADE),
			guard = newPart(anchor, "OathGuard", GUARD),
			edge = nil,
			slot = #entry.blades + 1,
		})
	end
	while #entry.blades > count do
		local b = table.remove(entry.blades) :: Blade
		b.part:Destroy()
		b.guard:Destroy()
	end
	entry.count = count
	pose(entry, os.clock())
	if conn == nil then
		conn = RunService.Heartbeat:Connect(step)
	end
end

-- "edge": oathedge brightens the blades for a moment; "vow": crimsonvow darkens them and they re-form.
function OathBlades.Pulse(anchor: BasePart, kind: string)
	local e = entries[anchor]
	if e then
		if kind == "edge" then
			e.hotAt = os.clock()
		elseif kind == "vow" then
			e.vowAt = os.clock()
		end
	end
end

-- Each flight uses the same blade and guard as the meter. Sample the server's
-- target list once so a kill or a despawn cannot break a chain in midair.
local function fly(
	anchor: BasePart,
	points: { Vector3 },
	bend: Vector3,
	duration: number,
	delay: number,
	width: number,
	orb: boolean
)
	if flightCount >= MAX_FLIGHTS or not anchor:IsDescendantOf(workspace) then
		return
	end
	local k = anchor.Size.X / 4
	local blade = newPart(anchor, "OathFlight", if orb then Vector3.one * (0.45 * k) else BLADE * (1.45 * k))
	if orb then
		blade.Shape = Enum.PartType.Ball
	end
	local guard = if orb then nil else newPart(blade, "FlightGuard", GUARD * (1.45 * k))
	local edge = if orb then nil else newEdge(blade)
	blade.Color = HOT
	local trail = Instance.new("Trail")
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.xAxis * (width * k / 2), -Vector3.xAxis * (width * k / 2)
	a.Parent, b.Parent = blade, blade
	trail.Attachment0, trail.Attachment1 = a, b
	trail.FaceCamera = true
	trail.Lifetime = 0.14
	trail.LightEmission = 0.72
	trail.Color = ColorSequence.new(HOT, BASE)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Transparency = NumberSequence.new(0.05, 1)
	trail.Enabled = false
	trail.Parent = blade
	local start = os.clock() + delay
	local function path(u: number): Vector3
		local t = math.clamp(u, 0, 1) * (#points - 1)
		local i = math.min(math.floor(t) + 1, #points - 1)
		return points[i]:Lerp(points[i + 1], t - i + 1) + bend * (4 * u * (1 - u))
	end
	local connection: RBXScriptConnection
	local function stop()
		if not flights[blade] then
			return
		end
		flights[blade] = nil
		flightCount -= 1
		connection:Disconnect()
		blade:Destroy()
	end
	flights[blade] = stop
	flightCount += 1
	connection = RunService.Heartbeat:Connect(function()
		local u = (os.clock() - start) / duration
		if not blade:IsDescendantOf(workspace) or u >= 1 + trail.Lifetime / duration then
			stop()
			return
		end
		if u >= 1 then
			blade.Transparency = 1
			if guard then
				guard.Transparency = 1
			end
			if edge then
				edge.part.Transparency = 1
			end
			trail.Enabled = false
			return
		end
		if u < 0 then
			return
		end
		local p = path(u)
		local dir = path(math.min(1, u + 0.01)) - p
		local frame = CFrame.lookAlong(p, if dir.Magnitude > 0.001 then dir else Vector3.zAxis)
			* CFrame.Angles(-math.pi / 2, 0, 0)
		blade.CFrame, blade.Transparency = frame, 0
		if guard then
			guard.CFrame, guard.Transparency = frame * CFrame.new(0, GRIP_Y * 1.45 * k, 0), 0
		end
		if edge then
			poseEdge(edge, frame, 1.45 * k, 0)
		end
		trail.Enabled = true
	end)
end

function OathBlades.Flight(anchor: BasePart, move: string, rec: any, world: any)
	if lowMotion or move == "oathedge" or move == "challenge" then
		return
	end
	local k = anchor.Size.X / 4
	local origin = anchor.CFrame:PointToWorldSpace(Vector3.yAxis * (2.5 * k))
	if move == "retort" then
		local lane = world.lane and world.lane(rec.Seat or 1, rec.Arena or rec.PlayerCount)
		if lane and lane.segments then
			local route = {}
			for _, cf in lane.segments(24) do
				table.insert(route, cf.Position + Vector3.yAxis * k)
			end
			if #route > 1 then
				fly(anchor, route, Vector3.zero, 0.42, 0, 2.4, false)
			end
		end
		return
	end
	local targets: { Vector3 } = {}
	local seen = {}
	local function append(id: number?)
		if not id or (move ~= "bladestorm" and seen[id]) then
			return
		end
		seen[id] = true
		local enemy = world.enemy and world.enemy(id)
		if enemy and enemy.part and enemy.part.Parent then
			table.insert(targets, enemy.part.Position)
		end
	end
	-- Random hits can select the same enemy six times. Keep each strike.
	if move ~= "bladestorm" then
		append(rec.Tg)
	end
	for _, id in rec.Ids or {} do
		append(id)
	end
	local target = targets[1]
	if not target then
		return
	end
	local up = Vector3.yAxis * k
	local side = up:Cross(target - origin)
	side = if side.Magnitude > 0.01 then side.Unit * k else Vector3.xAxis * k
	if move == "bladeoath" then
		fly(anchor, { target, origin }, up * 3 + side, 0.38, 0, 0.5, true)
	elseif move == "flyingblade" then
		local chain = { origin }
		for i = 1, math.min(3, #targets) do
			table.insert(chain, targets[i])
		end
		fly(anchor, chain, Vector3.zero, 0.5, 0, 0.46, false)
	elseif move == "slash" then
		fly(anchor, { origin, target }, side * 3 + up, 0.21, 0, 1.35, false)
	elseif move == "bladestorm" or move == "crimsonvow" then
		local vow = move == "crimsonvow"
		local entry = entries[anchor]
		local n = if vow then (if entry then #entry.blades else 0) else math.min(6, #targets)
		for i = 1, n do
			local theta = 2 * math.pi * (i - 1) / n
			local from = if vow and entry then entry.blades[i].part.Position else origin
			local arc = side * math.cos(theta) * 4 + up * (2 + math.sin(theta) * 3)
			fly(
				anchor,
				{ from, if vow then target else targets[i] },
				arc,
				if vow then 0.6 else 0.46,
				if vow then 0.35 else 0.03 * i,
				0.34,
				false
			)
		end
	end
end

function OathBlades.Count(): number
	local n = 0
	for _, e in entries do
		n += #e.blades
	end
	return n
end

function OathBlades.Clear()
	for _, stop in flights do
		stop()
	end
	for anchor in entries do
		OathBlades.Remove(anchor)
	end
	if conn then
		conn:Disconnect()
		conn = nil
	end
end

return OathBlades
