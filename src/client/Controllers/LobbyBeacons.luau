local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local NetClient = require(script.Parent.NetClient)
local Sprites = require(script.Parent.Sprites)
local UiKit = require(script.Parent.UiKit)

-- Hologram icons floating over the Play portal and the Roll station, each with its name underneath. They name the
-- two places from far away, and a click (or tap) teleports the player to the spot in front of that place.
local LobbyBeacons = {}

local ICON_STUDS, CAPTION_STUDS = 12, 3 -- world size: the hologram shrinks with distance like any object in the lobby
local FADE = { Roll = { 55, 85 }, Play = { 40, 70 } } -- studs from the player: fully faded at the first, fully shown at the second
local SHOWN = 0.12 -- a touch of see-through: it is a hologram
local STAND_ROLL = 20 -- studs in front of the Roll station: the flat top of its stairs (z 18..22 out), inside the walk-up trigger (22)
local STAND_PLAY = 14 -- studs in front of the Play arch face (the walk-up box is 5 deep)
local BOB_STUDS, BOB_SPEED = 1.2, 2

local function lobbyPhase(): boolean
	local phase = NetClient.Last and NetClient.Last.Phase
	return phase == "Lobby" or phase == "Ended"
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
	local at = Vector3.new(spot.X, ground + humanoid.HipHeight + root.Size.Y / 2, spot.Z)
	character:PivotTo(CFrame.lookAt(at, Vector3.new(front.Position.X, at.Y, front.Position.Z)))
	root.AssemblyLinearVelocity = Vector3.zero
end

local function addBeacon(name: string, image: string, anchorAt: Vector3, onClick: () -> ())
	local near, far = FADE[name][1], FADE[name][2]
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
		Image = image,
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
		TextColor3 = Color3.fromRGB(150, 240, 255),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, CAPTION_STUDS / (ICON_STUDS + CAPTION_STUDS)),
	}, board)
	UiKit.make("UIStroke", { Color = Color3.fromRGB(40, 10, 90), Thickness = 3 }, caption)

	icon.MouseEnter:Connect(function()
		icon.Size = UDim2.fromScale(1.12, 1.12 * ICON_STUDS / (ICON_STUDS + CAPTION_STUDS))
	end)
	icon.MouseLeave:Connect(function()
		icon.Size = UDim2.fromScale(1, ICON_STUDS / (ICON_STUDS + CAPTION_STUDS))
	end)
	icon.Activated:Connect(onClick)

	local stroke = caption:FindFirstChildOfClass("UIStroke")
	local phase = math.random() * 6
	RunService.Heartbeat:Connect(function()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		-- 0 right at the place (hidden), 1 from `far` studs out; no character yet: shown
		local k = if root and root:IsA("BasePart")
			then math.clamp((root.Position - anchorAt).Magnitude - near, 0, far - near) / (far - near)
			else 1
		icon.ImageTransparency = 1 - (1 - SHOWN) * k
		caption.TextTransparency = 1 - k
		stroke.Transparency = 1 - k
		icon.Active = k > 0.05 -- a faded hologram does not eat clicks
		board.Enabled = lobbyPhase() and k > 0.01
		board.StudsOffsetWorldSpace = Vector3.yAxis * math.sin(os.clock() * BOB_SPEED + phase) * BOB_STUDS
	end)
end

function LobbyBeacons.Start()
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
			local die = station:FindFirstChild("RollingStation_Die", true) -- the hologram floats in the middle of the big die
			local at = if die and die:IsA("BasePart") then die.Position else station:GetPivot().Position
			addBeacon("Roll", Sprites.Beacon.Roll, at, function()
				teleport(station:GetPivot(), STAND_ROLL)
			end)
			addBeacon("Play", Sprites.Beacon.Play, face.Position, function()
				teleport(face.CFrame, STAND_PLAY)
			end)
		end
	end)
end

return LobbyBeacons
