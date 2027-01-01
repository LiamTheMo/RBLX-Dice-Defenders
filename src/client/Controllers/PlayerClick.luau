-- Lobby only: click (mouse) or tap (touch) another player's character to open their profile (Lobby.OpenPlayerCard).
-- A ray from the camera through the pointer finds the character; if it misses, the nearest remote character whose torso is
-- within PICK_PIXELS of the pointer (and within MAX_STUDS) counts, since a thin body is hard to tap on a phone.
-- On PC the character under the mouse gets one reused white outline Highlight. Touch uses TouchTapInWorld, so a camera
-- swipe never opens a card. Nothing happens in a match, with a lobby menu or the Walkthrough open, or on a UI click.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local NetClient = require(script.Parent.NetClient)

local PlayerClick = {}

local MAX_STUDS = 60
local PICK_PIXELS = 40
local RAY_LENGTH = 400
local DEBOUNCE = 0.5
local HOVER_INTERVAL = 0.05

local lastOpen = 0
local lastHover = 0
local highlight: Highlight? = nil

local function lobbyBusy(): boolean
	local phase = NetClient.Last and NetClient.Last.Phase
	if phase ~= "Lobby" and phase ~= "Ended" then -- after a match the phase stays "Ended" in the lobby
		return true
	end
	local ok, lobby = pcall(require, script.Parent.Lobby)
	if not (ok and type(lobby) == "table") then
		return true
	end
	return (lobby.MenuOpen and lobby.MenuOpen() == true) or (lobby.GuideRunning and lobby.GuideRunning() == true)
end

local function playerOf(instance: Instance?): (Player?, Model?)
	local node = instance
	while node and node ~= workspace do
		if node:IsA("Model") then
			local p = Players:GetPlayerFromCharacter(node)
			if p then
				return p, node
			end
		end
		node = node.Parent
	end
	return nil, nil
end

-- The remote player under screen point (x, y), and the character model.
local function pick(x: number, y: number): (Player?, Model?)
	local camera = workspace.CurrentCamera
	if not camera then
		return nil, nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Players.LocalPlayer.Character :: Instance? }
	local ray = camera:ScreenPointToRay(x, y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * RAY_LENGTH, params)
	local player, model = playerOf(if hit then hit.Instance else nil)
	if player and player ~= Players.LocalPlayer then
		return player, model
	end
	local hitDistance = if hit then hit.Distance else math.huge
	local best, bestModel, bestPixels = nil, nil, PICK_PIXELS
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = character and (character:FindFirstChild("HumanoidRootPart") :: BasePart?)
		if other ~= Players.LocalPlayer and root then
			local depth = (root.Position - camera.CFrame.Position).Magnitude
			if depth <= MAX_STUDS and depth < hitDistance + 2 then -- not hidden behind a wall
				local screen, onScreen = camera:WorldToScreenPoint(root.Position)
				local pixels = (Vector2.new(screen.X, screen.Y) - Vector2.new(x, y)).Magnitude
				if onScreen and pixels < bestPixels then
					best, bestModel, bestPixels = other, character, pixels
				end
			end
		end
	end
	return best, bestModel
end

local function open(x: number, y: number)
	if os.clock() - lastOpen < DEBOUNCE or lobbyBusy() then
		return
	end
	local player = pick(x, y)
	if player then
		lastOpen = os.clock()
		require(script.Parent.Lobby).OpenPlayerCard(player) -- required late: lobbyBusy has just checked that it loads
	end
end

local function setHover(model: Model?)
	if not model then
		if highlight then
			highlight.Adornee = nil
		end
		return
	end
	if not highlight then
		local h = Instance.new("Highlight")
		h.Name = "PlayerClickHover"
		h.FillTransparency = 1
		h.OutlineTransparency = 0.2
		h.OutlineColor = Color3.new(1, 1, 1)
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = workspace
		highlight = h
	end
	(highlight :: Highlight).Adornee = model
end

function PlayerClick.Start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			open(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.TouchTapInWorld:Connect(function(position: Vector2, processed: boolean)
		if not processed then
			open(position.X, position.Y)
		end
	end)
	UserInputService.InputChanged:Connect(function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local now = os.clock()
		if now - lastHover < HOVER_INTERVAL then
			return
		end
		lastHover = now
		if processed or lobbyBusy() then
			setHover(nil)
			return
		end
		local _, model = pick(input.Position.X, input.Position.Y)
		setHover(model)
	end)
end

return PlayerClick
