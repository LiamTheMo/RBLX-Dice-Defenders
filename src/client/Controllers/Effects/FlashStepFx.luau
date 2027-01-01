--!strict
-- Client-only. The controller supplies the actual displacement, including shortened steps.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Textures = require(script.Parent.FxTextures)

local FlashStepFx = {}
local INK = Color3.fromRGB(5, 6, 10)
local fade = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local function intangible(part: BasePart)
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
end

-- Copy geometry only. Never parent avatar scripts, joints, clothing, decals or held gear.
local function silhouette(character: Model, root: BasePart): Model
	local ghost = Instance.new("Model")
	ghost.Name = "Afterimage"
	ghost.WorldPivot = root.CFrame
	for _, item in character:GetChildren() do
		local source = if item:IsA("Accessory") then item:FindFirstChild("Handle") else item
		if
			not source
			or not source:IsA("BasePart")
			or source == root
			or source.Transparency >= 1
			or not source.Archivable
		then
			continue
		end
		local part = source:Clone()
		part:ClearAllChildren()
		intangible(part)
		-- Dark Neon avoids warm specular reflections on bare R6 parts.
		part.Color, part.Material, part.MaterialVariant = INK, Enum.Material.Neon, ""
		part.LocalTransparencyModifier, part.Reflectance = 0, 0
		if part:IsA("MeshPart") then
			part.TextureID = ""
		elseif part:IsA("UnionOperation") then
			part.UsePartColor = true
		end
		local mesh = source:FindFirstChildOfClass("SpecialMesh")
		if mesh and mesh.Archivable then
			local shape = mesh:Clone()
			shape:ClearAllChildren()
			shape.TextureId, shape.VertexColor = "", Vector3.new(INK.R, INK.G, INK.B)
			shape.Parent = part
		end
		part.Parent = ghost
	end
	return ghost
end

local function reveal(ghost: Model, host: BasePart, position: Vector3, alpha: number)
	ghost:PivotTo(CFrame.new(position) * host.CFrame.Rotation * CFrame.Angles(math.rad(-30), 0, 0))
	for _, part in ghost:GetChildren() do
		if part:IsA("BasePart") then
			part.Transparency = alpha
			TweenService:Create(part, fade, { Transparency = 1 }):Play()
		end
	end
	local edge = Instance.new("Highlight")
	edge.DepthMode = Enum.HighlightDepthMode.Occluded
	edge.FillColor, edge.FillTransparency = INK, alpha
	edge.OutlineColor, edge.OutlineTransparency = Color3.fromRGB(181, 193, 210), alpha
	edge.Parent = ghost
	ghost.Parent = host
	TweenService:Create(edge, fade, { FillTransparency = 1, OutlineTransparency = 1 }):Play()
end

local function attachment(host: BasePart, offset: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Position = offset
	a.Parent = host
	return a
end

local function burst(at: Attachment, ring: boolean)
	local p = Instance.new("ParticleEmitter")
	p.Enabled = false
	p.Texture = (if ring then Textures.FxTex_C11_DashRing.Texture else Textures.FxTex_Chip.Texture) or ""
	p.Color = ColorSequence.new(INK)
	p.LightInfluence = 0
	p.Lifetime = NumberRange.new(0.32)
	p.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.04),
		NumberSequenceKeypoint.new(0.52, 0.12),
		NumberSequenceKeypoint.new(1, 1),
	})
	if ring then
		p.Speed = NumberRange.new(0)
		p.Size = NumberSequence.new(2.5, 4.6)
		p.RotSpeed = NumberRange.new(95)
	else
		p.Speed = NumberRange.new(4, 11)
		p.SpreadAngle = Vector2.new(180, 180)
		p.Size = NumberSequence.new(0.51, 0.16)
		p.Rotation = NumberRange.new(58, 112)
		p.Squash = NumberSequence.new(-0.45)
	end
	p.Parent = at
	p:Emit(if ring then 1 else 5)
end

function FlashStepFx.Start(character: Model, root: BasePart, direction: Vector3, length: number, high: boolean)
	local host = Instance.new("Part")
	host.Name, host.Size, host.Transparency = "FlashStepTrail", Vector3.one, 1
	intangible(host)
	host.CFrame = CFrame.lookAlong(root.Position, direction)
	host.Parent = workspace
	Debris:AddItem(host, 0.8)
	burst(attachment(host, -Vector3.yAxis), true)

	local ghost = if length >= 5 then silhouette(character, root) else nil
	local second = if ghost and length >= 9 then ghost:Clone() else nil
	local lines = {}
	local function slash(tail: Vector3, tip: Vector3, start: number, width: number, alpha: number)
		local a, b = attachment(host, tail), attachment(host, tip)
		local line = Instance.new("Beam")
		line.Attachment0, line.Attachment1 = a, b
		line.Width0, line.Width1 = 0, width
		line.FaceCamera, line.Segments = true, 1
		line.Color, line.Transparency = ColorSequence.new(INK), NumberSequence.new(alpha)
		line.Parent = host
		table.insert(lines, { a = a, b = b, tail = tail, tip = tip, start = start, beam = line })
	end
	for i = 1, if high then 14 else 8 do
		local angle = i * 2.4
		local rim = Vector3.new(math.cos(angle) * 1.6, math.sin(angle) * 2.25, 0)
		slash(rim * 1.18, rim * 0.8, i % 5 * 0.14, 0.12 + i % 3 * 0.11, 0.06)
		if high and i % 3 == 0 then
			slash(rim, rim * 0.68, i % 4 * 0.13, 0.66, 0.71)
		end
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local floor = workspace:Raycast(root.Position, -Vector3.yAxis * 4, params)
	if floor then
		local foot = Vector3.yAxis * (0.09 - floor.Distance)
		slash(foot, foot, 0, 1.15, 0.5)
		for i = -2, 2 do
			slash(foot + Vector3.new(i * 0.5, math.abs(i) * 0.13, 0), foot, math.abs(i) * 0.16, 0.42, 0.36)
		end
	end

	local function advance(position: Vector3, progress: number)
		local delta = host.CFrame:PointToObjectSpace(position)
		for _, line in lines do
			line.a.Position = line.tail + delta * line.start
			line.b.Position = line.tip + delta
		end
		if ghost and progress >= 0.35 then
			local point = delta * (0.35 / progress)
			reveal(ghost, host, host.CFrame:PointToWorldSpace(point), 0.6)
			burst(attachment(host, point), false)
			ghost = nil
		end
		if second and progress >= 0.68 then
			local point = delta * (0.68 / progress)
			reveal(second, host, host.CFrame:PointToWorldSpace(point), 0.36)
			burst(attachment(host, point), false)
			second = nil
		end
	end
	local function finish(cancelled: boolean)
		if cancelled then
			host:Destroy()
			return
		end
		for _, line in lines do
			TweenService:Create(line.beam, TweenInfo.new(0.2), { Width1 = 0 }):Play()
		end
	end
	return { advance = advance, finish = finish }
end

return FlashStepFx
