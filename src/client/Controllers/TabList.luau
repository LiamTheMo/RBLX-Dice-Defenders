-- Tab player list: slides in from the right edge between the settings and Quests buttons. One row per player (rank
-- emblem, name, gems), scrollable. Everyone in the server is listed, from the lobby and from a match alike: where they are
-- (Lobby or the map) under the name, then gems (lobby) or damage and wave (match). Display only; the server sets the attributes
-- Rank, Gems, InMatch, MatchWorld, MatchWaves, MatchWave and MatchDamage.

local Chrome = require(script.Parent.Bag.Chrome)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local NetClient = require(script.Parent.NetClient)
local RankSprites = require(script.Parent.RankSprites)
local Sprites = require(script.Parent.Sprites)
local UiKit = require(script.Parent.UiKit)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local NumberFormat = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NumberFormat"))
local Worlds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Worlds"))

local make = UiKit.make
local DESIGN = Vector2.new(1672, 941)
local PANEL_W, PANEL_H, TOP, MARGIN = 350, 330, 96, 16 -- design px: clear of the gear (top) and the Quests tile (below)
local ROW_H, GAP = 52, 8
local INK = Color3.fromRGB(14, 16, 30)
local SLIDE_SPREAD, SLIDE_TIME = 0.1, 0.35 -- each row slides in from the right edge this long after the previous one
local OUT_TIME = 0.2

local TabList = {}

local gui, scale, panel, scroll, toggle
local arms: { Frame } = {} -- the chevron's two strokes
local ARM_W, ARM_H, ARM_T = 12, 30, 6 -- design px: a steep chevron (tip to open ends: 12 across, 30 tall), stroke thickness
local EDGE_X, LIST_X = -4, -(PANEL_W + MARGIN + 2) -- the chevron's x from the right edge: shut at the edge, open beside the list
local open = false
local dirty = false
local watched = {}
local myWave: number? = nil -- the wave the list last showed for you
local damage: { [number]: number } = {} -- UserId -> total damage this match (State.Scores)
local connections = {}

local function hideCorePlayerList()
	for _ = 1, 10 do -- the core scripts register late
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false) then
			return
		end
		task.wait(0.5)
	end
end

local function text(parent: Instance, props)
	props.BackgroundTransparency = 1
	props.Font = Enum.Font.FredokaOne
	props.TextSize = props.TextSize or 22
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	local label = make("TextLabel", props, parent)
	make("UIStroke", { Color = INK, Thickness = 1.5 }, label)
	return label
end

local function rebuild(animate: boolean?)
	dirty = false
	for _, child in scroll:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local rows = Players:GetPlayers()
	table.sort(rows, function(a, b)
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	local fit = #rows * ROW_H + math.max(0, #rows - 1) * GAP -- the list hugs its rows, up to PANEL_H, then scrolls
	panel.Size = UDim2.fromOffset(PANEL_W + MARGIN, math.min(PANEL_H, fit))
	for i, player in rows do
		local holder = make("Frame", { -- keeps the row's slot in the list while the pill inside slides
			BackgroundTransparency = 1,
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, ROW_H),
		}, scroll)
		local frame = make("Frame", {
			Name = "Pill",
			BackgroundColor3 = INK,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Position = if animate then UDim2.new(1, 80, 0, 0) else UDim2.new(),
			Size = UDim2.fromScale(1, 1),
		}, holder)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, frame)
		if animate then
			task.delay((i - 1) * SLIDE_SPREAD, function()
				if frame.Parent then
					TweenService:Create(
						frame,
						TweenInfo.new(SLIDE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ Position = UDim2.new() }
					):Play()
				end
			end)
		end
		local art = RankSprites[player:GetAttribute("Rank") or "Bronze1"] or RankSprites.Bronze1
		make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = art.Image,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(34, 40),
		}, frame)
		local inMatch = player:GetAttribute("InMatch") == true
		text(frame, {
			Text = player.DisplayName,
			AutoLocalize = false, -- a name is never translated
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(54, 4),
			Size = UDim2.new(1, -54 - 120, 0.55, 0),
		})
		local map = Worlds.PlaceName(player:GetAttribute("MatchWorld") or 1)
		text(frame, {
			Name = "Location",
			Text = if inMatch and map then map else "Lobby",
			TextSize = 14,
			TextColor3 = Color3.fromRGB(190, 196, 220),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.new(0, 54, 0.52, 0),
			Size = UDim2.new(1, -54 - 120, 0.4, 0),
		})
		if inMatch then -- total damage and current wave instead of gems
			local snap = NetClient.Last
			local wave = player:GetAttribute("MatchWave")
			local waves = player:GetAttribute("MatchWaves") -- nil = no last wave (Infinite)
			if player == Players.LocalPlayer and snap and snap.Wave then
				wave = snap.Wave -- your own wave is live, not a second old
			end
			text(frame, {
				Text = NumberFormat.Compact(damage[player.UserId] or player:GetAttribute("MatchDamage") or 0),
				TextColor3 = Color3.fromRGB(255, 190, 90),
				TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -118, 0, 4),
				Size = UDim2.new(0, 104, 0.55, 0),
			})
			text(frame, {
				Text = if Worlds.RaidMaps[player:GetAttribute("MatchWorld")]
					then "Raid" -- one boss fight, no waves
					else `Wave {wave or 0}{if waves then `/{waves}` else ""}`,
				TextSize = 16,
				TextColor3 = Color3.fromRGB(190, 220, 255),
				TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -118, 0.52, 0),
				Size = UDim2.new(0, 104, 0.4, 0),
			})
		else
			make("ImageLabel", {
				BackgroundTransparency = 1,
				Image = Sprites.Gem,
				ScaleType = Enum.ScaleType.Fit,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -78, 0.5, 0),
				Size = UDim2.fromOffset(26, 26),
			}, frame)
			local gems = text(frame, {
				Text = NumberFormat.Compact(player:GetAttribute("Gems") or 0),
				TextScaled = true, -- a long amount shrinks instead of being cut off
				TextColor3 = Color3.fromRGB(215, 170, 255),
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.new(1, -70, 0, 0),
				Size = UDim2.new(0, 60, 1, 0),
			})
			make("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 8 }, gems)
		end
	end
end

local function markDirty()
	if open and not dirty then
		dirty = true
		task.delay(0.25, function() -- damage moves with every hit: at most four rebuilds a second
			dirty = false
			if open then
				rebuild()
			end
		end)
	end
end

local function watch(player: Player)
	if not watched[player] then
		watched[player] = player.AttributeChanged:Connect(markDirty)
	end
end

local function rescale()
	local screen = UiKit.screenSize(gui)
	if screen.X <= 0 or screen.Y <= 0 then
		return
	end
	local s = math.min(screen.X / DESIGN.X, screen.Y / DESIGN.Y)
	if screen.Y < UiKit.PHONE_H then
		s = math.max(s, 0.5) -- phones: the same floor as the lobby HUD
	else
		s *= SettingsLogic.get("uiScale") / 100
	end
	scale.Scale = math.min(s, 1.5)
	panel.Position = UDim2.new(1, 0, 0, math.max(TOP, math.ceil(62 / scale.Scale))) -- the top bar's buttons keep their real size (58 px)
	toggle.Visible = false -- the chevron is gone: Tab or the top bar's player button opens the list
end

local function setOpen(on: boolean)
	if on == open then
		return
	end
	open = on
	local tilt = math.deg(math.atan2(ARM_H / 2, ARM_W)) * (if on then -1 else 1) -- "<" to open, ">" to close
	arms[1].Rotation, arms[2].Rotation = -tilt, tilt
	TweenService:Create(
		toggle,
		TweenInfo.new(
			if on then SLIDE_TIME else OUT_TIME,
			Enum.EasingStyle.Quad,
			if on then Enum.EasingDirection.Out else Enum.EasingDirection.In
		),
		{ Position = UDim2.new(1, if on then LIST_X else EDGE_X, 0, TOP + ROW_H / 2) }
	):Play() -- rides along on the left side of the list
	if on then
		rebuild(true)
		panel.Visible = true
	end
	if not on then
		for _, holder in scroll:GetChildren() do
			local pill = holder:FindFirstChild("Pill")
			if pill then
				TweenService:Create(
					pill,
					TweenInfo.new(OUT_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Position = UDim2.new(1, 80, 0, 0) }
				):Play()
			end
		end
		task.delay(OUT_TIME, function()
			if not open then
				panel.Visible = false
			end
		end)
	end
end

function TabList.Start()
	task.spawn(hideCorePlayerList)
	table.insert(
		connections,
		NetClient.State:Connect(function(snap)
			local changed = snap.Wave ~= myWave -- State comes many times a second: rebuild only when a shown number moved
			myWave = snap.Wave
			local scores = {}
			for _, row in snap.Scores or {} do
				scores[row.UserId] = row.Damage
				changed = changed or damage[row.UserId] ~= row.Damage
			end
			for userId in damage do
				changed = changed or scores[userId] == nil
			end
			damage = scores
			if changed then
				markDirty()
			end
		end)
	)
	gui = make("ScreenGui", {
		Name = "TabList",
		ResetOnSpawn = false,
		DisplayOrder = 5, -- under the Lobby (6) and the match HUD (7): every menu covers the list, never the reverse
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		IgnoreGuiInset = true,
	})
	scale = make("UIScale", {}, gui)
	panel = make("Frame", {
		Name = "Panel",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, TOP), -- flush with the screen edge so the rows slide in from it
		Size = UDim2.fromOffset(PANEL_W + MARGIN, PANEL_H),
		Visible = false,
	}, gui)
	toggle =
		make("TextButton", { -- touch screens have no Tab key: just a thin chevron beside the list opens and closes it
			Name = "Toggle",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, EDGE_X, 0, TOP + ROW_H / 2),
			Size = UDim2.fromOffset(ARM_W + 12, ROW_H),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			Visible = false,
		}, gui)
	local armLen = math.sqrt(ARM_W ^ 2 + (ARM_H / 2) ^ 2)
	for i = 1, 2 do
		arms[i] = make("Frame", { -- the pills' colour and transparency, no outline
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, if i == 1 then -ARM_H / 4 else ARM_H / 4),
			Size = UDim2.fromOffset(armLen, ARM_T),
			BackgroundColor3 = INK,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		}, toggle)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, arms[i])
	end
	local tilt0 = math.deg(math.atan2(ARM_H / 2, ARM_W))
	arms[1].Rotation, arms[2].Rotation = -tilt0, tilt0 -- starts as "<"
	toggle.Activated:Connect(function()
		setOpen(not open)
	end)
	scroll = make("ScrollingFrame", {
		Name = "Rows",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4,
		ScrollBarImageTransparency = 0.4,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, panel)
	Chrome.scrollBar(scroll)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, GAP) }, scroll)
	make("UIPadding", { PaddingRight = UDim.new(0, MARGIN) }, scroll)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	rescale()
	table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale))
	table.insert(connections, gui:GetAttributeChangedSignal("EmulateSize"):Connect(rescale))
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	table.insert(
		connections,
		Players.PlayerAdded:Connect(function(player)
			watch(player)
			markDirty()
		end)
	)
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player)
			if watched[player] then
				watched[player]:Disconnect()
				watched[player] = nil
			end
			task.defer(markDirty)
		end)
	)
	table.insert(
		connections,
		UserInputService.InputBegan:Connect(function(input, processed)
			if input.KeyCode == Enum.KeyCode.Tab and not processed then
				setOpen(not open)
			end
		end)
	)
end

function TabList.Toggle()
	if gui then
		setOpen(not open)
	end
end

function TabList.Destroy()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, connection in watched do
		connection:Disconnect()
	end
	table.clear(watched)
	if gui then
		gui:Destroy()
	end
end

return TabList
