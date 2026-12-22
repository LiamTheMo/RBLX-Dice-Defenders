--!strict
-- Each cast owns one tree of local-only parts. The server supplies all targets and object lifetimes.
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local HIT_HEIGHT = Layout.PadTop + 4.15 - Layout.Y -- CellPosition is on the route plane, not the top of a die
local Effects = script.Parent.Parent
local Clock = require(Effects.Parent.MatchClock)
local RigJoint = require(Effects.Parent.RigJoint)
local Settings = require(Effects.Parent.Settings.SettingsLogic)
local Fx = require(Effects.FxLib)
local Counter = require(Effects.HitCounter)
local Data = require(Effects.BossFxData)
local RunService = game:GetService("RunService")

local Lord = {}
local red = Color3.fromRGB(255, 18, 56)
local acid = Color3.fromRGB(66, 255, 44)
local white = Color3.fromRGB(255, 222, 224)
local ink = Color3.fromRGB(74, 3, 27)
local up = Vector3.yAxis
local tau = math.pi * 2
local active: { [Folder]: (number) -> boolean } = {}
local objects: { [number]: any } = {}
local connection: RBXScriptConnection?
local liveCount = 0
local function full(): boolean
	return liveCount >= (if Fx.Tier(Settings.get("reducedMotion") == true) == "Low" then 16 else 26)
end

local function part(parent: Instance, pos: Vector3, size: Vector3, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Shape = shape or Enum.PartType.Block
	p.Material, p.Color, p.Size, p.Position = Enum.Material.Neon, color, size, pos
	p.Parent = parent
	return p
end

local function animate(group: Folder, draw: (number) -> boolean)
	liveCount += 1
	group.Name = "CrescentLordFx"
	group.Parent = workspace
	local elapsed = 0
	active[group] = function(dt)
		elapsed += dt * Clock.Mult()
		return draw(elapsed)
	end
	if connection then return end
	connection = RunService.Heartbeat:Connect(function(dt)
		for folder, step in active do
			if not step(dt) then
				active[folder] = nil
				liveCount -= 1
				folder:Destroy()
			end
		end
		if not next(active) and connection then
			connection:Disconnect()
			connection = nil
		end
	end)
end

local function disc(group: Folder, pos: Vector3, color: Color3): Part
	local pad = part(group, pos, Vector3.one, color, Enum.PartType.Cylinder)
	pad.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	pad.Transparency = 0.65
	return pad
end

local function pulse(pos: Vector3, color: Color3, diameter: number)
	if full() then return end
	local group = Instance.new("Folder")
	local pad = disc(group, pos + up * 0.18, color)
	local still = Settings.get("reducedMotion") == true
	animate(group, function(t)
		local u = math.min(t / 0.42, 1)
		local d = diameter * (if still then 1 else 0.15 + 0.85 * u)
		pad.Size = Vector3.new(0.12, d, d)
		pad.Transparency = 0.56 + 0.44 * u
		return u < 1
	end)
end

-- Two cubic arcs per layer taper from a common shoulder to pointed tips.
local function sickle(group: Folder, length: number, low: boolean, trail: boolean): Part
	local root = part(group, Vector3.zero, Vector3.one * 0.1, red)
	root.Transparency = 1
	local function pin(x: number, z: number, yaw: number)
		local a = Instance.new("Attachment")
		a.CFrame = CFrame.new(x * length, 0, z * length) * CFrame.Angles(0, yaw, 0)
		a.Parent = root
		return a
	end
	for _, side in { -1, 1 } do
		local tip = pin(0.5 * side, 0.24, -side * 1.45)
		local function arc(offset: number, width: number, color: Color3)
			local beam = Instance.new("Beam")
			beam.Attachment0 = pin(0, offset, 0)
			beam.Attachment1 = tip
			beam.CurveSize0, beam.CurveSize1 = length * side * 0.26, length * side * 0.21
			beam.Width0, beam.Width1 = length * width, 0.01
			beam.Color, beam.Transparency = ColorSequence.new(color), NumberSequence.new(0)
			beam.Segments, beam.FaceCamera = if low then 6 else 12, true
			beam.LightEmission = if color == ink then 0 else 0.7
			beam.Parent = root
		end
		if not low then
			arc(0.105, 0.085, ink)
		end
		arc(0, 0.14, red)
		arc(-0.08, 0.046, white)
	end
	if trail and not low then
		local ribbon = Instance.new("Trail")
		ribbon.Attachment0, ribbon.Attachment1 = pin(-0.12, 0, 0), pin(0.12, 0, 0)
		ribbon.Color, ribbon.Lifetime = ColorSequence.new(red, ink), 0.16
		ribbon.Transparency = NumberSequence.new(0.35, 1)
		ribbon.FaceCamera = true
		ribbon.Parent = root
	end
	return root
end

local function orbit(pos: Vector3, n: number, duration: number, color: Color3, burst: boolean, obj: any?)
	if full() then return end
	local group = Instance.new("Folder")
	local still = Settings.get("reducedMotion") == true
	local low = Fx.Tier(still) == "Low"
	local blades = {}
	if low then
		n = math.min(n, 3)
	end
	for i = 1, n do
		blades[i] = sickle(group, if burst then 7 elseif obj then 3.6 else 4.2, low, not still)
		blades[i].CFrame = CFrame.new(pos) * CFrame.Angles(0, tau * i / n, 0)
			* CFrame.new(0, 1.5 + i % 2, if burst then -2 elseif obj then -3.2 else -5)
	end
	local pad = disc(group, pos + up * 0.15, color)
	animate(group, function(t)
		local u = math.min(1, t / duration)
		local r = if burst then 2 + 14 * u else 5 - 2 * u
		if still then
			r = 4
		elseif obj and not burst then
			r = 3.2 - 0.65 * u
		end
		pad.Size = Vector3.new(0.1, r * 2, r * 2)
		pad.Transparency = if burst then 0.86 + 0.14 * u else 0.91 - 0.16 * u
		for i, blade in blades do
			local angle = tau * i / n + (if still then 0 else t * (3 + 4 * u))
			blade.CFrame = CFrame.new(pos) * CFrame.Angles(0, angle, 0)
				* CFrame.new(0, 1.5 + i % 2, -r) * CFrame.Angles(-0.35, 0.4, 0)
		end
		return u < 1 and (obj == nil or obj.live)
	end)
end

local function launch(from: Vector3, to: Vector3, side: number)
	if full() then return end
	if Settings.get("reducedMotion") then
		pulse(to, red, 5)
		return
	end
	local group = Instance.new("Folder")
	local blade = sickle(group, 6, Fx.Tier(false) == "Low", true)
	local delta = to - from
	local bend = up * 4 + delta:Cross(up) * (side * 0.24)
	blade.CFrame = CFrame.lookAt(from, to)
	animate(group, function(t)
		local u = math.min(1, t / 0.34)
		local p = from:Lerp(to, u) + bend * (4 * u * (1 - u))
		blade.CFrame = CFrame.lookAt(p, p + delta + bend * (4 - 8 * u)) * CFrame.Angles(0, 0, side * 0.45)
		if u >= 1 then
			pulse(to, red, 5)
		end
		return u < 1
	end)
end

local function poison(pos: Vector3, duration: number, obj: any?)
	if full() then return end
	local group = Instance.new("Folder")
	local pool = disc(group, pos + up * 0.15, acid)
	pool.Size = Vector3.new(0.12, Layout.CELL_SIZE * 0.96, Layout.CELL_SIZE * 0.96)
	pool.Material = Enum.Material.SmoothPlastic
	pool.Transparency = 0.48
	local bubbles = {}
	local still = Settings.get("reducedMotion") == true
	if not still then
		if obj and (obj.pos - pos).Magnitude > 1 and Fx.Tier(false) ~= "Low" then
			local seed = Instance.new("Attachment")
			seed.Position = Vector3.new(0, -0.55, 0)
			seed.Parent = obj.gem
			local target = Instance.new("Attachment")
			target.Parent = pool
			local vine = Instance.new("Beam")
			vine.Attachment0, vine.Attachment1 = seed, target
			vine.Color, vine.Transparency = ColorSequence.new(red, ink), NumberSequence.new(0.15)
			vine.Width0, vine.Width1 = 0.32, 0.09
			vine.FaceCamera, vine.CurveSize0, vine.CurveSize1 = true, 2, 2
			vine.Parent = pool
		end
		for i = 1, if Fx.Tier(false) == "Low" then 2 else 5 do
			bubbles[i] = part(group, pos, Vector3.one * 0.42, acid, Enum.PartType.Ball)
		end
	end
	animate(group, function(t)
		for i, b in bubbles do
			local u = (i * 0.37 + t * 0.8) % 1
			b.Position = pos + Vector3.new(math.sin(i * 4) * 2.65, u * 5, math.cos(i * 4) * 2.65)
			b.Transparency = u
		end
		return t < duration and (obj == nil or obj.live)
	end)
end

function Lord.Ability(id: string, hook: string, _model: Model, rig: any, info: any)
	local data = info.Info or {}
	local pos = Vector3.new(info.Position.X, Layout.Y, info.Position.Z)
	local color = if id == "VenomBloom" then acid else red
	if hook == "Windup" then
		local n = if id == "CrimsonGyre" then 6 elseif id == "TwinReap" then 2 else 3
		orbit(pos, n, math.max(0.2, info.CastAt - Clock.Now()), color, false, objects[data.ObjectId])
	elseif hook == "Cast" and not data.Cancelled then
		if id == "CrimsonGyre" then
			orbit(pos, 6, 0.65, red, true, nil)
			for _, cell in data.Cells or {} do
				pulse(Layout.CellPosition(cell, info.Seat, info.Arena), red, 5)
			end
			for _, other in data.Also or {} do
				if other.Op == "Slow" then
					for _, cell in other.Cells do
						poison(Layout.CellPosition(cell, info.Seat, info.Arena), other.Seconds, nil)
					end
				end
			end
		elseif id == "ReapingGuard" then
			pulse(pos, red, 10)
		else
			for i, cell in data.Cells or {} do
				local p = Layout.CellPosition(cell, info.Seat, info.Arena)
				if id == "TwinReap" then
					local hand = RigJoint.Position(rig, if i == 1 then "Hand_L" else "Hand_R")
					launch(hand or pos + up * 4, p + up * HIT_HEIGHT, if i == 1 then -1 else 1)
				else
					poison(p, data.Seconds, objects[data.ObjectId])
				end
			end
		end
	end
end

local function remove(id: number)
	local old = objects[id]
	if old then
		old.live = false
		objects[id] = nil
		Counter.Set("obj" .. id, nil, nil, nil)
	end
end

function Lord.Object(record: any)
	local info = record.Info
	local id = info.ObjectId
	local obj = objects[id]
	if info.Op == "spawn" then
		remove(id)
		local pos = if info.Cell then Layout.CellPosition(info.Cell, info.Seat, info.Arena)
			else Data.Socket(info.Arena, info.Seat, info.Socket)
		if not pos then return end
		local group = Instance.new("Folder")
		local color = if info.Kind == "VenomSeed" then acid else red
		-- A cell anchor shares its pad with a die about four studs tall.
		local center = pos + up * (if info.Cell then 5.7 else 3)
		local gem = part(group, center, Vector3.one * 2.1, color)
		gem.Transparency = 0.4
		local core = part(group, gem.Position, Vector3.one * 1.4, if color == acid then red else white)
		if info.Kind == "VenomSeed" then
			gem.Material = Enum.Material.SmoothPlastic
			gem.Transparency = 0.56
		end
		obj = { live = true, pos = pos, center = center, gem = gem, color = color, flash = 0 }
		objects[id] = obj
		local life = math.clamp(info.ExpireAt - Clock.Now(), 0.2, 40)
		local still = Settings.get("reducedMotion") == true
		if info.Kind ~= "VenomSeed" then
			orbit(pos, if info.Kind == "GyreHeart" then 5 else 3, life, red, false, obj)
		end
		-- The interactable gem and counter must remain visible even when cosmetic effects are capped.
		animate(group, function(t)
			if not obj.live then return false end
			if t > life + 1 then
				remove(id)
				return false
			end
			gem.CFrame = CFrame.new(center) * CFrame.Angles(0, if still then 0 else t * 2, 0)
				* CFrame.Angles(0.62, 0, 0.78)
			core.CFrame = gem.CFrame
			gem.Color = if obj.flash > Clock.Now() then white else color
			return true
		end)
	elseif obj then
		if info.Op ~= "hit" then
			remove(id)
			pulse(obj.pos, if info.Op == "break" then white else obj.color, if info.Op == "break" then 9 else 4)
			return
		end
		obj.flash = Clock.Now() + 0.14
	else
		return
	end
	Counter.Set("obj" .. id, CFrame.new(obj.center + up * 2.5), info.Hits, info.MaxHits)
end

function Lord.Clear()
	for id in objects do
		remove(id)
	end
	for group in active do
		group:Destroy()
	end
	table.clear(active)
	liveCount = 0
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

return Lord
