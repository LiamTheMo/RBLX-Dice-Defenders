-- Tab player list: slides in from the right edge between the settings and Quests buttons. One row per player (rank
-- emblem, name, gems), scrollable. Lobby players list everyone in the server (players in a match read "In match"), players
-- in a match list that match (server attribute InMatch). Display only; the server sets the Rank / Gems / InMatch attributes.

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

local make = UiKit.make
local DESIGN = Vector2.new(1672, 941)
local PANEL_W, PANEL_H, TOP, MARGIN = 350, 330, 96, 16 -- design px: clear of the gear (top) and the Quests tile (below)
local ROW_H, GAP = 52, 8
local INK = Color3.fromRGB(14, 16, 30)
local SLIDE_SPREAD, SLIDE_TIME = 0.1, 0.35 -- each row slides in from the right edge this long after the previous one
local OUT_TIME = 0.2

local TabList = {}

local gui, scale, panel, scroll
local open = false
local dirty = false
local watched = {}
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
	local mine = Players.LocalPlayer:GetAttribute("InMatch") == true
	local rows = {}
	for _, player in Players:GetPlayers() do
		if not mine or player:GetAttribute("InMatch") == true then -- the lobby sees everyone; a match sees only itself
			table.insert(rows, player)
		end
	end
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
		text(frame, {
			Text = player.DisplayName,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(54, 0),
			Size = UDim2.new(1, -54 - 110, 1, 0),
		})
		if mine then -- in a match the list shows each player's total damage instead of gems
			text(frame, {
				Text = NumberFormat.Compact(damage[player.UserId] or 0),
				TextColor3 = Color3.fromRGB(255, 190, 90),
				TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -118, 0, 0),
				Size = UDim2.new(0, 104, 1, 0),
			})
		elseif player:GetAttribute("InMatch") == true then -- seen from the lobby
			text(frame, {
				Text = "In match",
				TextColor3 = Color3.fromRGB(255, 190, 90),
				TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -118, 0, 0),
				Size = UDim2.new(0, 104, 1, 0),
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
			text(frame, {
				Text = NumberFormat.Compact(player:GetAttribute("Gems") or 0),
				TextColor3 = Color3.fromRGB(215, 170, 255),
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.new(1, -70, 0, 0),
				Size = UDim2.new(0, 60, 1, 0),
			})
		end
	end
end

local function markDirty()
	if open and not dirty then
		dirty = true
		task.defer(rebuild)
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
		s = math.max(s, 0.5)
	else
		s *= SettingsLogic.get("uiScale") / 100
	end
	scale.Scale = math.min(s, 1.5)
end

local function setOpen(on: boolean)
	if on == open then
		return
	end
	open = on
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
			table.clear(damage)
			for _, row in snap.Scores or {} do
				damage[row.UserId] = row.Damage
			end
			markDirty()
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
