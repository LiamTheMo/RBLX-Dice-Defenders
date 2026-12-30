local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Feedback = require(script.Parent.Effects.GameFeedbackAudio)
local NetClient = require(script.Parent.NetClient)
local Sprites = require(script.Parent.Sprites)
local UiKit = require(script.Parent.UiKit)

-- Map pins floating over the lobby's areas, each in the area's colour with its name underneath. They name the places from
-- far away, and a click (or tap) teleports the player to the spot in front of that place.
local LobbyBeacons = {
	Go = {} :: { [string]: () -> () }, -- place -> puts the player there (the Areas menu uses them too)
}

local ICON_STUDS, CAPTION_STUDS = 9, 2.6 -- world size: the hologram shrinks with distance like any object in the lobby
local PINS = { -- Fade = studs from the player: fully faded at the first, fully shown at the second
	Roll = { Color = Color3.fromRGB(175, 95, 255), Fade = { 45, 75 } },
	Play = { Color = Color3.fromRGB(70, 150, 255), Fade = { 50, 80 } },
	-- Areas of the map that stream in and out, so their places are written down (move them with the map). At = the pin, 16 studs
	-- over the ground in front like the Play one (owner: eye level, never over a roof); Stand = where a
	-- click puts the player, facing the area. Out = the way the area faces (-Z when not written).
	Upgrades = {
		Color = Color3.fromRGB(40, 230, 190),
		Fade = { 30, 55 },
		At = Vector3.new(-77, 37.4, 42), -- between the Trait altar and the Evolution shrine
		Stand = Vector3.new(-77, 21.4, 24),
	},
	Challenges = {
		Color = Color3.fromRGB(255, 95, 200),
		Fade = { 35, 60 },
		At = Vector3.new(-90, 32, -46), -- over the screens: gone before they can be read
		Stand = Vector3.new(-90, 16, -64),
	},
	Market = {
		Color = Color3.fromRGB(255, 190, 50),
		Fade = { 35, 60 },
		At = Vector3.new(86, 32, -45),
		Stand = Vector3.new(86, 16, -66),
	},
	Raids = {
		Color = Color3.fromRGB(255, 60, 60),
		Fade = { 50, 80 },
		At = Vector3.new(112, 37.4, 51), -- on the portal's face, like the Play one
		Stand = Vector3.new(112, 21.4, 27),
	},
	Odyssey = {
		Color = Color3.fromRGB(255, 200, 80),
		Fade = { 50, 80 },
		At = Vector3.new(-214, 33, -3), -- in front of the gate on its island
		Stand = Vector3.new(-190, 17, -3), -- on the great star
		Out = Vector3.xAxis,
	},
	Rewards = { -- no pin of its own: the Areas menu only
		Color = Color3.fromRGB(110, 225, 90),
		Stand = Vector3.new(-29, 18.7, -61), -- inside the Rewards NPC's walk-up ring
	},
}
LobbyBeacons.Pins = PINS
local SHOWN = 0.12 -- a touch of see-through: it is a hologram
local STAND_ROLL = 27 -- studs in front of the Roll station: on its stairs, inside the walk-up trigger (29)
local STAND_PLAY = 22 -- studs in front of the Play arch face (the walk-up box is 8 deep)
local BOB_STUDS, BOB_SPEED = 1.2, 2
local HOLO_UP, HOLO_OUT = 17, 0 -- the Roll hologram hovers this high above the terrace: over the flower, under the die
local ROLL_RING_RADIUS = 29 -- = Lobby's ROLL_RADIUS: the ring marks where the Roll menu opens

local function lobbyPhase(): boolean
	local phase = NetClient.Last and NetClient.Last.Phase
	return phase == "Lobby" or phase == "Ended"
end

-- One shared ~30 Hz Heartbeat for every lobby hologram / ring (and the Trait NPC's bob). Outside the lobby phase it does no work:
-- each item's `off` runs once on the way out (hides it), `tick(root, now)` runs while in the lobby.
local TICK = 1 / 30
local items = {}
local tickConn: RBXScriptConnection?
local acc, wasLobby = 0, true

local function step(dt: number)
	acc += dt
	if acc < TICK then
		return
	end
	acc %= TICK
	if not lobbyPhase() then
		if wasLobby then
			wasLobby = false
			for _, it in items do
				it.off()
			end
		end
		return
	end
	wasLobby = true
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and not root:IsA("BasePart") then
		root = nil
	end
	local now = os.clock()
	for _, it in items do
		it.tick(root, now)
	end
end

function LobbyBeacons.OnTick(tick: (root: BasePart?, now: number) -> (), off: () -> ())
	if not lobbyPhase() then
		off()
	end
	table.insert(items, { tick = tick, off = off })
	if not tickConn then
		tickConn = RunService.Heartbeat:Connect(step)
	end
end

-- Puts the character `distance` studs in front of `front` (a CFrame whose LookVector is the way out), facing it.
local function teleport(front: CFrame, distance: number)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid and lobbyPhase()) then
		return
	end
	local spot = front.Position + front.LookVector * distance
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(spot + Vector3.yAxis * 10, Vector3.yAxis * -40, params)
	local ground = if hit then hit.Position.Y else front.Position.Y
	local at = Vector3.new(
		spot.X,
		ground + (if humanoid.RigType == Enum.HumanoidRigType.R6 then 3 else humanoid.HipHeight + root.Size.Y / 2),
		spot.Z
	)
	character:PivotTo(CFrame.lookAt(at, Vector3.new(front.Position.X, at.Y, front.Position.Z)))
	root.AssemblyLinearVelocity = Vector3.zero
	Feedback.Play("HologramTeleport", "sfxVolume")
end

local function addBeacon(name: string, anchorAt: Vector3, onClick: () -> ())
	local pin = PINS[name]
	local near, far = pin.Fade[1], pin.Fade[2]
	local anchor = Instance.new("Part")
	anchor.Name = "Beacon" .. name
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = anchorAt
	anchor.Parent = workspace

	local board = UiKit.make("BillboardGui", {
		Name = "Beacon" .. name,
		Adornee = anchor,
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 600,
		Size = UDim2.fromScale(ICON_STUDS, ICON_STUDS + CAPTION_STUDS),
		Active = true,
		ResetOnSpawn = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local icon = UiKit.make("ImageButton", {
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Image = Sprites.Landmark,
		ImageColor3 = pin.Color,
		ImageTransparency = SHOWN,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(1, ICON_STUDS / (ICON_STUDS + CAPTION_STUDS)),
	}, board)
	local caption = UiKit.make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = string.upper(name),
		TextScaled = true,
		TextColor3 = pin.Color:Lerp(Color3.new(1, 1, 1), 0.45),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, CAPTION_STUDS / (ICON_STUDS + CAPTION_STUDS)),
	}, board)
	UiKit.make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5 }, caption)

	icon.MouseEnter:Connect(function()
		icon.Size = UDim2.fromScale(1.12, 1.12 * ICON_STUDS / (ICON_STUDS + CAPTION_STUDS))
	end)
	icon.MouseLeave:Connect(function()
		icon.Size = UDim2.fromScale(1, ICON_STUDS / (ICON_STUDS + CAPTION_STUDS))
	end)
	icon:SetAttribute("CustomClickSound", true)
	icon.Activated:Connect(onClick)

	local stroke = caption:FindFirstChildOfClass("UIStroke")
	local phase = math.random() * 6
	LobbyBeacons.OnTick(function(root, now)
		-- 0 right at the place (hidden), 1 from `far` studs out; no character yet: shown
		local k = if root
			then math.clamp((root.Position - anchorAt).Magnitude - near, 0, far - near) / (far - near)
			else 1
		icon.ImageTransparency = 1 - (1 - SHOWN) * k
		caption.TextTransparency = 1 - k
		stroke.Transparency = 1 - k
		icon.Active = k > 0.05 -- a faded hologram does not eat clicks
		board.Enabled = k > 0.01
		board.StudsOffsetWorldSpace = Vector3.yAxis * math.sin(now * BOB_SPEED + phase) * BOB_STUDS
	end, function()
		board.Enabled = false
	end)
end

-- A glowing ring flat on the ground at `centre`: a thin cylinder whose top face carries an animated outline.
local RING_PURPLE = Color3.fromRGB(185, 105, 255)
function LobbyBeacons.AddRing(centre: Vector3, radius: number, colour: Color3?)
	local tint = colour or RING_PURPLE
	local part = Instance.new("Part")
	part.Name = "RollZoneRing"
	part.Shape = Enum.PartType.Cylinder
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, radius * 2, radius * 2)
	part.CFrame = CFrame.new(centre) * CFrame.Angles(0, 0, math.pi / 2) -- the cylinder's axis points up
	part.Parent = workspace
	local gui = UiKit.make("SurfaceGui", {
		Face = Enum.NormalId.Right, -- the cap that faces up
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 24,
		LightInfluence = 0,
		AlwaysOnTop = false,
	}, part)
	local ring = UiKit.make("Frame", {
		BackgroundTransparency = 0.85,
		BackgroundColor3 = tint,
		Size = UDim2.fromScale(1, 1),
	}, gui)
	UiKit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	local edge = UiKit.make("UIStroke", { Color = tint, Thickness = 8 }, ring)
	local sweep = UiKit.make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0.75),
			NumberSequenceKeypoint.new(1, 0),
		}),
	}, edge)
	LobbyBeacons.OnTick(function(_, now)
		gui.Enabled = true
		sweep.Rotation = (now * 60) % 360 -- the bright arc circles the ring
		ring.BackgroundTransparency = 0.88 + 0.06 * math.sin(now * 2)
	end, function()
		gui.Enabled = false
	end)
end

function LobbyBeacons.Start()
	for name, pin in PINS do
		if pin.Stand then
			LobbyBeacons.Go[name] = function()
				local out = pin.Out or -Vector3.zAxis
				teleport(CFrame.lookAlong(pin.Stand - out * 20, out), 20)
			end
		end
		if pin.At then
			addBeacon(name, pin.At, LobbyBeacons.Go[name])
		end
	end
	task.spawn(function()
		local lobby = workspace:WaitForChild("Lobby_v3", 60)
		local pois = lobby and lobby:WaitForChild("Pois", 30)
		local station = pois and pois:WaitForChild("RollingStation", 30)
		local portal = pois and pois:WaitForChild("PlayPortal", 30)
		if not (station and portal) then
			return
		end
		local face = portal:FindFirstChild("PlayPortal_PortalBack", true)
		if station:IsA("Model") and face and face:IsA("BasePart") then
			local pivot = station:GetPivot()
			-- the round terrace the stairs stand on, read beside them
			local stand = pivot.Position + (pivot.LookVector + pivot.RightVector).Unit * ROLL_RING_RADIUS
			local hit = workspace:Raycast(stand + Vector3.yAxis * 10, Vector3.yAxis * -40)
			local ground = if hit then hit.Position.Y else pivot.Position.Y
			local at = pivot.Position + pivot.LookVector * HOLO_OUT -- in front of the station, low over the flower
			at = Vector3.new(at.X, ground + HOLO_UP, at.Z)
			LobbyBeacons.AddRing(Vector3.new(pivot.Position.X, ground + 0.1, pivot.Position.Z), ROLL_RING_RADIUS)
			LobbyBeacons.Go.Roll = function()
				teleport(station:GetPivot(), STAND_ROLL)
			end
			LobbyBeacons.Go.Play = function()
				teleport(face.CFrame, STAND_PLAY)
			end
			addBeacon("Roll", at, LobbyBeacons.Go.Roll)
			addBeacon("Play", face.Position, LobbyBeacons.Go.Play)
		end
	end)
end

return LobbyBeacons
