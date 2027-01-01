-- The lobby's next-update pedestal (now: Legends of Uruk, in lapis blue and gold): a hologram name and a live countdown floating over workspace.UpdatePedestal.Holo
-- (move that model / part in Studio to move it). Same look as the Trait NPC's hologram text.

local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LobbyBeacons = require(script.Parent.LobbyBeacons)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make

local EVENT_AT = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("FeatureLocks")).ReleaseAt
local function line(text: string) -- one feature per line, in the event colours
	return {
		text,
		{ Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 190, 90), Color3.fromRGB(150, 205, 255) },
		Color3.fromRGB(12, 16, 52),
	}
end
-- Stacked blocks, top to bottom: title, what it brings (text, left-to-right gradient stops, outline colour) and a live countdown.
-- Sizes = studs the block's title / each line / timer take.
local BLOCKS = {
	{
		Title = "LEGENDS OF URUK",
		TitleStops = { Color3.fromRGB(255, 214, 96), Color3.fromRGB(70, 120, 255) },
		TimerStroke = Color3.fromRGB(28, 52, 150),
		At = EVENT_AT,
		Sizes = { 2.4, 0.95, 2 },
		Lines = {
			line("- King Gilga & Ashtara"),
			line("- 14 New Dice"),
			line("- New Mode: Odyssey"),
			line("- Event Banner"),
			line("- Secret Cutscenes"),
		},
	},
}
local BOARD_W, BOARD_H = 15, 9.15 -- studs (title 2.4 + 5 lines x 0.95 + timer 2)
local BOB = 0.3 -- studs
local ORBIT_R, ORBIT_LOW, ORBIT_HIGH, ORBIT_SPEED = 4.4, 2.6, 9, 1.7 -- studs from the pedestal axis; rad/s; the orbs ride up and down in a spiral
local ORBS = { { Color3.fromRGB(45, 95, 255), 0 }, { Color3.fromRGB(255, 176, 30), math.pi } } -- lapis blue and gold, opposite sides
-- The event's colours over the place's own pedestal parts (by name; the light cone fades from CONE_LOW at the bottom to CONE_HIGH).
local PART_COLORS = {
	Base = Color3.fromRGB(44, 46, 66),
	Step = Color3.fromRGB(60, 62, 92),
	TrimInlay = Color3.fromRGB(255, 184, 48),
	TrimInlayIn = Color3.fromRGB(12, 18, 62),
	Core = Color3.fromRGB(80, 130, 255),
}
local RUNE = Color3.fromRGB(70, 120, 255)
local CONE_LOW, CONE_HIGH, CONES = Color3.fromRGB(255, 190, 80), Color3.fromRGB(30, 60, 200), 17

local function paint(part: Instance)
	local spark = part.Parent ~= nil and part.Parent.Name == "Spark" -- the place's own light and sparkle, never the orbs'
	if spark and part:IsA("PointLight") then
		part.Color = RUNE
	elseif spark and part:IsA("ParticleEmitter") and part.Name ~= "Embers" then
		part.Color = ColorSequence.new(CONE_LOW, CONE_HIGH)
	elseif part:IsA("BasePart") then
		local cone = tonumber(string.match(part.Name, "^Cone(%d+)$"))
		local color = if cone
			then CONE_LOW:Lerp(CONE_HIGH, cone / CONES)
			elseif string.match(part.Name, "^Rune%d+$") then RUNE
			else PART_COLORS[part.Name]
		if color then
			part.Color = color
		end
	end
end

-- Embers drifting up out of the light.
local function makeEmbers(parent: Instance)
	local embers = Instance.new("ParticleEmitter")
	embers.Name = "Embers"
	embers.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	embers.Color = ColorSequence.new(Color3.fromRGB(255, 214, 120), Color3.fromRGB(60, 110, 255))
	embers.LightEmission, embers.LightInfluence = 1, 0
	embers.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	embers.Lifetime, embers.Rate, embers.Speed = NumberRange.new(1.6, 2.6), 22, NumberRange.new(3, 5)
	embers.SpreadAngle, embers.Acceleration = Vector2.new(32, 32), Vector3.new(0, 1.5, 0)
	embers.Parent = parent
end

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
		return "NOW!"
	end
	local d, h, m, s = left // 86400, left % 86400 // 3600, left % 3600 // 60, left % 60
	return `In {d}d {h}h {m}m {s}s`
end

local UpdatePedestal = {}

function UpdatePedestal.Start()
	task.spawn(function()
		local model = workspace:WaitForChild("UpdatePedestal", 90)
		local holo = model and model:WaitForChild("Holo", 30)
		local axis = model and model:WaitForChild("Base", 30) -- the floor disc the orbs circle
		if not (holo and holo:IsA("BasePart") and axis and axis:IsA("BasePart")) then
			return -- a missing or renamed part used to error every frame (73k reports); no pedestal is better than a broken one
		end
		local board = make("BillboardGui", {
			Name = "UpdateHologram",
			Adornee = holo,
			AlwaysOnTop = true,
			LightInfluence = 0,
			MaxDistance = 160,
			Size = UDim2.fromScale(BOARD_W, BOARD_H), -- studs: shrinks with distance like the other holograms
			StudsOffset = Vector3.new(0, 4.4 - BOARD_H / 2, 0), -- the board grows downward: its top edge stays 4.4 studs over the hologram
			ResetOnSpawn = false,
		}, Players.LocalPlayer:WaitForChild("PlayerGui"))
		local timers = {}
		local y = 0 -- studs from the top of the board
		for _, block in BLOCKS do
			local tH, lH, mH = block.Sizes[1], block.Sizes[2], block.Sizes[3]
			local title = make("TextLabel", {
				Text = block.Title,
				TextColor3 = Color3.new(1, 1, 1),
				Position = UDim2.fromScale(0, y / BOARD_H),
				Size = UDim2.fromScale(1, tH / BOARD_H),
				BackgroundTransparency = 1,
				Font = Enum.Font.FredokaOne,
				TextScaled = true,
				TextTransparency = 0.12,
			}, board)
			make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.12 }, title)
			make(
				"UIGradient",
				{ Color = ColorSequence.new(block.TitleStops[1], block.TitleStops[2]), Rotation = 90 },
				title
			)
			y += tH
			for _, line in block.Lines do
				local label = make("TextLabel", {
					Text = line[1],
					TextColor3 = Color3.new(1, 1, 1), -- the gradient carries the colour
					Position = UDim2.fromScale(0, y / BOARD_H),
					Size = UDim2.fromScale(1, lH / BOARD_H),
					BackgroundTransparency = 1,
					Font = Enum.Font.FredokaOne,
					TextScaled = true,
				}, board)
				make("UIStroke", { Color = line[3], Thickness = 2 }, label)
				local stops = line[2]
				make("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, stops[1]),
						ColorSequenceKeypoint.new(0.5, stops[2]),
						ColorSequenceKeypoint.new(1, stops[3]),
					}),
				}, label)
				y += lH
			end
			local timer = make("TextLabel", {
				Text = countdown(block.At - serverNow()),
				TextColor3 = Color3.new(1, 1, 1),
				Position = UDim2.fromScale(0, y / BOARD_H),
				Size = UDim2.fromScale(1, mH / BOARD_H),
				BackgroundTransparency = 1,
				Font = Enum.Font.FredokaOne,
				TextScaled = true,
				TextTransparency = 0.12,
			}, board)
			make("UIStroke", { Color = block.TimerStroke, Thickness = 1.5, Transparency = 0.4 }, timer)
			timers[#timers + 1] = { Label = timer, At = block.At }
			y += mH
		end
		-- Come close and a "Get notified" prompt offers the platform's opt-in for out-of-game notifications (skipped when it cannot be shown,
		-- e.g. the player already opted in).
		task.spawn(function()
			local okCan, can = pcall(ExperienceNotificationService.CanPromptOptInAsync, ExperienceNotificationService)
			if not (okCan and can) then
				return
			end
			local prompt = make("ProximityPrompt", {
				ActionText = "Get notified",
				ObjectText = "Updates",
				HoldDuration = 0,
				MaxActivationDistance = 14,
				RequiresLineOfSight = false,
				KeyboardKeyCode = Enum.KeyCode.E,
			}, axis) -- the floor disc: the hologram floats well above where players stand
			prompt.Triggered:Connect(function()
				local ok, still =
					pcall(ExperienceNotificationService.CanPromptOptInAsync, ExperienceNotificationService)
				if ok and still then -- it can change after the prompt was made; asking anyway logs an error
					pcall(ExperienceNotificationService.PromptOptIn, ExperienceNotificationService)
				end
				prompt:Destroy() -- one ask per visit; the platform shows its own dialog
			end)
		end)
		for _, part in model:GetDescendants() do
			paint(part)
		end
		model.DescendantAdded:Connect(paint) -- parts that stream in later
		makeEmbers(holo.Parent:FindFirstChild("Spark") or axis)
		local orbs = {}
		for _, o in ORBS do
			orbs[#orbs + 1] = { Part = makeOrb(model, o[1]), Phase = o[2] }
		end
		local focus = Players.LocalPlayer
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if not (model.Parent and axis.Parent and holo.Parent) then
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
				orb.Part.Position = base
					+ Vector3.new(
						math.cos(a) * ORBIT_R,
						ORBIT_LOW + (ORBIT_HIGH - ORBIT_LOW) * rise,
						math.sin(a) * ORBIT_R
					)
			end
		end)
		local phase = math.random() * 6
		LobbyBeacons.OnTick(function(player, now)
			if player and (player.Position - holo.Position).Magnitude > 170 then
				return
			end
			board.StudsOffsetWorldSpace = Vector3.new(0, math.sin(now * 2 + phase) * BOB, 0)
			for _, t in timers do
				local left = t.At - serverNow()
				if left ~= t.Shown then -- the text only changes once a second
					t.Shown = left
					t.Label.Text = countdown(left)
				end
			end
		end, function() end)
	end)
end

return UpdatePedestal
