-- The lobby's "Update 1" pedestal: a hologram name and a live countdown floating over workspace.UpdatePedestal.Holo
-- (move that model / part in Studio to move it). Same look as the Trait NPC's hologram text.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LobbyBeacons = require(script.Parent.LobbyBeacons)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make

local RELEASE_AT = 1797619531 -- epoch seconds: 2026-12-18 12:45 ADT. One fixed moment for everyone.
local TITLE = "UPDATE 1: JJK"
local BOB = 0.3 -- studs
local ORBIT_R, ORBIT_LOW, ORBIT_HIGH, ORBIT_SPEED = 4.4, 2.6, 9, 1.7 -- studs from the pedestal axis; rad/s; the orbs ride up and down in a spiral
local ORBS = { { Color3.fromRGB(255, 10, 25), 0 }, { Color3.fromRGB(15, 80, 255), math.pi } } -- red and blue, opposite sides

-- A glowing orb with a soft halo and a fading trail; parented to the pedestal model, local to this player.
local function makeOrb(model: Model, color: Color3): (Part, Attachment)
	local orb = Instance.new("Part")
	orb.Name, orb.Shape, orb.Size = "SpiralOrb", Enum.PartType.Ball, Vector3.one * 0.9
	orb.Anchored, orb.CanCollide, orb.CanQuery, orb.CanTouch, orb.CastShadow = true, false, false, false, false
	orb.Material, orb.Color, orb.Transparency = Enum.Material.Neon, color, 1 -- invisible: the orb itself is made of particles
	orb.Parent = model
	-- the ball: a dense, soft, bright core that rides with the part (LockedToPart), flickering as it re-spawns
	local core = Instance.new("ParticleEmitter")
	core.Texture = "rbxasset://textures/particles/smoke_main.dds"
	core.Color = ColorSequence.new(color) -- pure hue, no white: full light emission would wash it out
	core.LightEmission, core.LightInfluence, core.LockedToPart = 0.45, 0, true
	core.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.1), NumberSequenceKeypoint.new(1, 0.8) })
	core.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) })
	core.Lifetime, core.Rate, core.Speed = NumberRange.new(0.25, 0.4), 55, NumberRange.new(0)
	core.Rotation, core.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-120, 120)
	core.Parent = orb
	-- a bright small heart so the hue still reads as glowing, kept tinted (not white)
	local heart = Instance.new("ParticleEmitter")
	heart.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	heart.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.2))
	heart.LightEmission, heart.LightInfluence, heart.LockedToPart = 1, 0, true
	heart.Size = NumberSequence.new(1.1)
	heart.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	heart.Lifetime, heart.Rate, heart.Speed = NumberRange.new(0.2, 0.3), 20, NumberRange.new(0)
	heart.Parent = orb
	-- sparks flung off the ball
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(color)
	sparks.LightEmission, sparks.LightInfluence = 0.7, 0
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	sparks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	sparks.Lifetime, sparks.Rate, sparks.Speed = NumberRange.new(0.5, 0.9), 26, NumberRange.new(1.5, 3.5)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Parent = orb
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, 0.35, 0)
	top.Parent = orb
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -0.35, 0)
	bottom.Parent = orb
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = top, bottom
	trail.Color = ColorSequence.new(color)
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.LightEmission, trail.Lifetime, trail.MinLength = 1, 0.9, 0.02
	trail.Parent = orb
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, 9, 1.8
	light.Parent = orb
	return orb, top
end

-- Roblox's synced server clock (UTC epoch): every server and player agrees, whatever their own computer clock says.
local function serverNow(): number
	return math.floor(workspace:GetServerTimeNow())
end

local function countdown(left: number): string
	if left <= 0 then
		return "Out now!"
	end
	local d, h, m, s = left // 86400, left % 86400 // 3600, left % 3600 // 60, left % 60
	return `In {d}d {h}h {m}m {s}s`
end

local UpdatePedestal = {}

function UpdatePedestal.Start()
	task.spawn(function()
		local model = workspace:WaitForChild("UpdatePedestal", 90)
		local holo = model and model:WaitForChild("Holo", 30)
		if holo == nil then
			return
		end
		local board = make("BillboardGui", {
			Name = "UpdateHologram",
			Adornee = holo,
			AlwaysOnTop = true,
			LightInfluence = 0,
			MaxDistance = 160,
			Size = UDim2.fromScale(12, 4.4), -- studs: shrinks with distance like the other holograms
			ResetOnSpawn = false,
		}, Players.LocalPlayer:WaitForChild("PlayerGui"))
		local title = make("TextLabel", {
			Text = TITLE,
			TextColor3 = Color3.new(1, 1, 1),
			Size = UDim2.fromScale(1, 0.62),
			BackgroundTransparency = 1,
			Font = Enum.Font.FredokaOne,
			TextScaled = true,
			TextTransparency = 0.12,
		}, board)
		make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.12 }, title)
		make("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 232, 110), Color3.fromRGB(255, 150, 40)),
			Rotation = 90,
		}, title)
		local timer = make("TextLabel", {
			Text = countdown(RELEASE_AT - serverNow()),
			TextColor3 = Color3.new(1, 1, 1),
			Position = UDim2.fromScale(0, 0.64),
			Size = UDim2.fromScale(1, 0.34),
			BackgroundTransparency = 1,
			Font = Enum.Font.FredokaOne,
			TextScaled = true,
			TextTransparency = 0.12,
		}, board)
		make("UIStroke", { Color = Color3.fromRGB(120, 60, 220), Thickness = 1.5, Transparency = 0.4 }, timer)
		local orbs = {}
		for _, o in ORBS do
			orbs[#orbs + 1] = { Part = makeOrb(model, o[1]), Phase = o[2] }
		end
		local axis = model:FindFirstChild("Base") :: BasePart
		local focus = Players.LocalPlayer
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if not model.Parent then
				conn:Disconnect()
				return
			end
			local character = focus.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and (root.Position - axis.Position).Magnitude > 150 then
				return -- too far to see: skip the work
			end
			local t = os.clock() * ORBIT_SPEED
			local base = axis.Position - Vector3.new(0, 0.5, 0) -- the floor: Base is a 1-stud-thick disc
			for _, orb in orbs do
				local a = t + orb.Phase
				local rise = (math.sin(t * 0.6 + orb.Phase) + 1) / 2 -- 0..1: down and up the cone
				orb.Part.Position = base + Vector3.new(math.cos(a) * ORBIT_R, ORBIT_LOW + (ORBIT_HIGH - ORBIT_LOW) * rise, math.sin(a) * ORBIT_R)
			end
		end)
		local phase, shown = math.random() * 6, nil
		LobbyBeacons.OnTick(function(player, now)
			if player and (player.Position - holo.Position).Magnitude > 170 then
				return
			end
			board.StudsOffsetWorldSpace = Vector3.new(0, math.sin(now * 2 + phase) * BOB, 0)
			local left = RELEASE_AT - serverNow()
			if left ~= shown then -- the text only changes once a second
				shown = left
				timer.Text = countdown(left)
			end
		end, function() end)
	end)
end

return UpdatePedestal
