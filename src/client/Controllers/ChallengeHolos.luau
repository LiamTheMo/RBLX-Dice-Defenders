-- The five floating challenge holograms of the lobby's challenge hall (workspace.Lobby_v3.Pois.Challenges.Holo1..5): each shows one live
-- challenge (half-hourly, three dailies, weekly) with its map's picture, the countdown and its reward cells. A click opens the
-- Play menu on that challenge; walking up to them does the same (Lobby.watchZones). The pictures are only built near the hall.

local Players = game:GetService("Players")

local Logic = require(script.Parent.ChallengeHoloLogic)
local Lobby = require(script.Parent.Lobby)
local LobbyBeacons = require(script.Parent.LobbyBeacons)
local NetClient = require(script.Parent.NetClient)
local PlayLogic = require(script.Parent.Play.PlayLogic)
local PlaySprites = require(script.Parent.Play.PlaySprites)
local RewardCell = require(script.Parent.RewardCell)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make

local ChallengeHolos = {}

local NEAR, FAR = 130, 150 -- studs from the middle panel: drawn inside NEAR, dropped past FAR
local W, H, PAD, GAP, CELL = Logic.W, Logic.H, Logic.PAD, Logic.GAP, Logic.CELL
local CLOCK_H = 62
local PICTURE_H = Logic.CELLS_Y - 2 * GAP - CLOCK_H - PAD
local TINT = {
	Half = Color3.fromRGB(80, 200, 255),
	Daily = Color3.fromRGB(190, 120, 255),
	Weekly = Color3.fromRGB(255, 190, 70),
}

local function text(parent: GuiObject, props): TextLabel
	props.BackgroundTransparency = 1
	props.Font = Enum.Font.FredokaOne
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	local l = make("TextLabel", props, parent)
	make("UIStroke", { Color = Color3.fromRGB(20, 10, 50), Thickness = 3 }, l)
	return l
end

-- Draws one challenge into `gui`; returns its countdown label.
local function draw(gui: SurfaceGui, data, row): TextLabel
	local tint = TINT[row.Kind] or TINT.Daily
	local hit = make("ImageButton", {
		Size = UDim2.fromScale(1, 1),
		AutoButtonColor = false,
		BackgroundTransparency = 1, -- the panel's own navy face shows
		BorderSizePixel = 0,
	}, gui)
	hit.Activated:Connect(function()
		Lobby.OpenChallenges(row.Id)
	end)
	local picture = make("ImageLabel", {
		Name = "Map",
		Image = PlaySprites[PlayLogic.BANNER[PlayLogic.worldId(row.World or 1)] or "BannerDice"].Image,
		ScaleType = Enum.ScaleType.Crop,
		Position = UDim2.fromOffset(PAD, PAD),
		Size = UDim2.fromOffset(W - 2 * PAD, PICTURE_H),
		BackgroundColor3 = Color3.fromRGB(30, 20, 80),
	}, hit)
	make("UICorner", { CornerRadius = UDim.new(0, 40) }, picture)
	make("UIStroke", { Color = tint, Thickness = 4 }, picture)
	local shade = make(
		"Frame",
		{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 6, 40), ZIndex = 2 },
		picture
	)
	make("UICorner", { CornerRadius = UDim.new(0, 40) }, shade)
	make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.35, 1),
			NumberSequenceKeypoint.new(0.55, 0.9),
			NumberSequenceKeypoint.new(1, 0.15),
		}),
	}, shade)
	text(picture, {
		Name = "Title",
		Text = row.Title,
		TextColor3 = tint:Lerp(Color3.new(1, 1, 1), 0.45),
		Position = UDim2.fromScale(0.04, 0.1),
		Size = UDim2.fromScale(0.92, 0.2),
		ZIndex = 3,
	})
	text(picture, {
		Name = "Modifier",
		Text = row.Name,
		Position = UDim2.fromScale(0.04, 0.6),
		Size = UDim2.fromScale(0.92, 0.2),
		ZIndex = 3,
	})
	text(picture, {
		Name = "World",
		Text = row.Map,
		TextColor3 = Color3.fromRGB(215, 205, 255),
		Position = UDim2.fromScale(0.04, 0.8),
		Size = UDim2.fromScale(0.92, 0.15),
		ZIndex = 3,
	})
	local badge = Logic.badge(data, row)
	if badge then
		local pill = make("Frame", {
			Name = "Badge",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromScale(0.74, 0.22),
			BackgroundColor3 = if badge == "DONE" then Color3.fromRGB(40, 170, 90) else Color3.fromRGB(245, 140, 30),
			ZIndex = 4,
		}, picture)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
		make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3 }, pill)
		text(pill, {
			Text = badge,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.88, 0.72),
			ZIndex = 5,
		})
	end
	local bar = make("Frame", {
		Name = "Clock",
		Position = UDim2.fromOffset(PAD, PAD + PICTURE_H + GAP),
		Size = UDim2.fromOffset(W - 2 * PAD, CLOCK_H),
		BackgroundColor3 = Color3.fromRGB(14, 8, 46),
	}, hit)
	make("UICorner", { CornerRadius = UDim.new(0, 18) }, bar)
	make("UIStroke", { Color = tint, Thickness = 3 }, bar)
	local clock = text(bar, {
		Name = "Time",
		Text = data.Clocks[row.Id] or "",
		Position = UDim2.fromScale(0.04, 0.12),
		Size = UDim2.fromScale(0.92, 0.76),
	})
	-- shortcut: 9 cells fit (today's most is 9), add a row to the panel if a tier ever pays more kinds
	local n = math.min(#row.Chips, Logic.COLS * Logic.ROWS)
	for i = 1, n do
		local x, y = Logic.cellAt(i, n)
		RewardCell.Build(hit, row.Chips[i], x, y, CELL, 2, i)
	end
	local sheen = make("Frame", { -- the slow bright band that makes the panel read as a projection
		Name = "Sheen",
		Size = UDim2.fromScale(1, 0.16),
		BackgroundColor3 = tint,
		BorderSizePixel = 0,
		ZIndex = 20,
	}, hit)
	make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.78),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, sheen)
	return clock
end

function ChallengeHolos.Start()
	task.spawn(function()
		local lobby = workspace:WaitForChild("Lobby_v3", 60)
		local pois = lobby and lobby:WaitForChild("Pois", 30)
		local folder = pois and pois:WaitForChild("Challenges", 30)
		if not folder then
			return
		end
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		local guis = {}
		for i = 1, 5 do
			local holo = folder:WaitForChild("Holo" .. i, 30)
			local screen = holo and holo:WaitForChild("Screen", 30)
			if not screen then
				return
			end
			guis[i] = make("SurfaceGui", {
				Name = "ChallengeHolo" .. i,
				Adornee = screen,
				Face = Enum.NormalId.Front,
				CanvasSize = Vector2.new(W, H),
				SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
				LightInfluence = 0,
				ClipsDescendants = true,
				MaxDistance = 330, -- from the camera: the loading view (LoadingScreen) looks on from 276
				ResetOnSpawn = false,
			}, playerGui)
		end
		local centre = guis[3].Adornee.Position
		local near, key, second = false, nil, nil
		local clocks: { [string]: TextLabel } = {}
		local function clear()
			key = nil
			table.clear(clocks)
			for _, gui in guis do
				gui:ClearAllChildren()
			end
		end
		LobbyBeacons.OnTick(function(root, now)
			local d = if root then (root.Position - centre).Magnitude else math.huge
			if near and d > FAR then
				near = false
				clear()
			elseif not near and d < NEAR then
				near = true
				second = nil
			end
			if not near then
				return
			end
			local t = os.time()
			if t ~= second then -- once a second: the countdowns, and a redraw when the set, the lock or a "done" changed
				second = t
				local data = PlayLogic.challenges(NetClient.LastMeta, t, NetClient.Last)
				if data and data.Key ~= key then
					clear()
					key = data.Key
					for i, gui in guis do
						local row = data.Rows[i]
						if row then
							clocks[row.Id] = draw(gui, data, row)
						end
					end
				elseif data then
					for id, label in clocks do
						label.Text = data.Clocks[id] or ""
					end
				end
			end
			for i, gui in guis do
				local hit = gui:FindFirstChildOfClass("ImageButton")
				local sheen = hit and hit:FindFirstChild("Sheen")
				if sheen then
					sheen.Position = UDim2.fromScale(0, (now * 0.22 + i * 0.17) % 1.5 - 0.25)
				end
			end
		end, function()
			near = false
			clear()
		end)
	end)
end

return ChallengeHolos
