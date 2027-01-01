-- The player list: a panel at the right edge (Tab, or the player button of the top bar), one row per player: picture, level, name, title (in a
-- match: the map), rank, then gems (lobby) or damage and wave (match). In the lobby a press on a row puts a small menu out to
-- the left of it: PROFILE, TRADE (who may trade), INVITE to Co-op and, for admins, SPECTATE. The server sets the attributes Rank, Gems, InMatch, MatchWorld, MatchDuel, MatchWaves, MatchWave and MatchDamage.
-- TabList.Start() .Toggle() .Destroy()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Chrome = require(script.Parent.Bag.Chrome)
local NetClient = require(script.Parent.NetClient)
local Parts = require(script.Parent.Bag.Parts)
local RankSprites = require(script.Parent.RankSprites)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local Sprites = require(script.Parent.Sprites)
local TitleFx = require(script.Parent.TitleFx)
local UiKit = require(script.Parent.UiKit)
local NameTagLogic = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NameTagLogic"))
local NumberFormat = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NumberFormat"))
local Worlds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Worlds"))

local make = UiKit.make
local DESIGN = Vector2.new(1672, 941)
local W, MARGIN = 400, 14 -- design px: the panel
local TOP = 64 -- real px: right under the top bar's buttons, which keep their size on every screen
local ABOVE, UNDER = 8, 4 -- display order: over the lobby's and the match's buttons (6, 7), but under every open menu (5 = the Play picture)
local HEAD_H, MAX_LIST, PAD = 50, 430, 10
local ROW_H, GAP = 66, 7
local MENU_W, MENU_BTN, MENU_PAD = 160, 46, 8 -- the menu beside a pressed row
local ROW_W = W - 2 * PAD
local SLIDE = 0.28
local GOLD, SOFT = Color3.fromRGB(255, 205, 70), Color3.fromRGB(178, 184, 208)
local BLUE, GREEN = Color3.fromRGB(95, 165, 255), Color3.fromRGB(105, 220, 110)
local RED = Color3.fromRGB(255, 110, 110)
local GEMS, DAMAGE = Color3.fromRGB(222, 180, 255), Color3.fromRGB(255, 190, 90)
local WHITE = Color3.new(1, 1, 1)
local GREY, GREY_CLEAR = Color3.fromRGB(36, 37, 41), 0.2 -- the list and its menu: dark grey, 80% opaque
local LINE = Color3.fromRGB(92, 94, 102)
local TILE = { Idle = 0.93, Hover = 0.86, On = 0.8 } -- rows and buttons: a white tint over the grey
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local TabList = {}

local gui, scale, panel, scroll, count
local menu: Frame? = nil -- the pressed row's buttons, left of the panel
local menuOf: Player? = nil
local open = false
local dirty = false
local picked: Player? = nil -- whose menu is out
local rows: { [Player]: any } = {}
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

local function text(parent, name: string, size: number, x: number, y: number, w: number, props)
	props = props or {}
	props.Name, props.TextSize, props.Text = name, size, props.Text or ""
	props.TextXAlignment = props.TextXAlignment or LEFT
	props.TextTruncate = Enum.TextTruncate.AtEnd
	props.Position, props.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, math.ceil(size * 1.25))
	return Parts.text(parent, props, 2)
end

-- The grey of the list and its menu, and a tile on it (a row, a button).
local function plate(parent, props)
	props.BackgroundColor3, props.BackgroundTransparency, props.NoGradient = GREY, GREY_CLEAR, true
	props.Rim = 1.5
	local f = Chrome.panel(parent, props)
	f.UIStroke.Color, f.UIStroke.Transparency = LINE, 0.35
	return f
end
local function tile(parent, props, class: string?)
	props.BackgroundColor3, props.BackgroundTransparency, props.BorderSizePixel = WHITE, TILE.Idle, 0
	local f = make(class or "Frame", props, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, f)
	return f
end
local function accent(parent, color: Color3, h: number) -- the coloured mark at a tile's left edge
	local bar = make("Frame", {
		Name = "Accent",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(4, h),
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bar)
end

local function inLobby(): boolean
	local phase = NetClient.Last and NetClient.Last.Phase
	return phase == "Lobby" or phase == "Ended"
end

local paint: () -> ()

local function buildRow(player: Player)
	local mine = player == Players.LocalPlayer
	local frame = tile(scroll, {
		Name = player.Name,
		Size = UDim2.fromOffset(ROW_W, ROW_H),
		ClipsDescendants = true,
	})
	if mine then
		accent(frame, GOLD, 34)
	end
	local row = { Frame = frame }
	local hit = make("TextButton", {
		Name = "Hit",
		Text = "",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, ROW_H),
		ZIndex = 5,
	}, frame)
	local face = make("ImageLabel", {
		Name = "Face",
		BackgroundColor3 = Color3.fromRGB(24, 25, 28),
		BorderSizePixel = 0,
		Image = if player.UserId > 0 then `rbxthumb://type=AvatarHeadShot&id={player.UserId}&w=150&h=150` else "",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(50, 50),
	}, frame)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, face)
	row.Name = text(frame, "PlayerName", 23, 68, 7, 178, { Text = player.DisplayName, AutoLocalize = false })
	row.Level = text(frame, "Level", 17, 68, 37, 58, { TextColor3 = GOLD })
	row.Line = text(frame, "Line", 17, 124, 37, 122)
	row.Rank = make("ImageLabel", {
		Name = "Rank",
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(268, ROW_H / 2),
		Size = UDim2.fromOffset(34, 42),
	}, frame)
	row.Gem = make("ImageLabel", {
		Name = "Gem",
		BackgroundTransparency = 1,
		Image = Sprites.Gem,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(292, ROW_H / 2),
		Size = UDim2.fromOffset(26, 26),
	}, frame)
	row.Value = text(frame, "Value", 21, 0, 0, 0, { TextXAlignment = RIGHT })
	row.Wave = text(frame, "Wave", 16, 290, 37, 80, { TextXAlignment = RIGHT, TextColor3 = SOFT })
	hit.Activated:Connect(function()
		if inLobby() then
			picked = if picked == player then nil else player
			paint()
		end
	end)
	hit.MouseEnter:Connect(function()
		if inLobby() and picked ~= player then
			frame.BackgroundTransparency = TILE.Hover
		end
	end)
	hit.MouseLeave:Connect(function()
		frame.BackgroundTransparency = if picked == player then TILE.On else TILE.Idle
	end)
	rows[player] = row
	return row
end

-- The menu of a pressed row, beside it. Lobby (required late, it requires this file's neighbours) opens the rest.
local function buildMenu(player: Player, row)
	local Lobby = require(script.Parent.Lobby)
	local list = { { "PROFILE", BLUE, Lobby.OpenPlayerCard } }
	if player ~= Players.LocalPlayer then
		local access = NetClient.Last and NetClient.Last.FeatureAccess
		if access and access.Trading then
			table.insert(list, { "TRADE", GOLD, Lobby.AskTrade })
		end
		table.insert(list, { "INVITE", GREEN, Lobby.InviteCoop })
		if Players.LocalPlayer:GetAttribute("AdminPanelAllowed") == true then
			table.insert(list, { "SPECTATE", RED, Lobby.Spectate, InMatch = true })
		end
	end
	local x = -MARGIN - W - 10
	local y = panel.Position.Y.Offset + (row.Frame.AbsolutePosition.Y - panel.AbsolutePosition.Y) / scale.Scale
	local frame = plate(gui, {
		Name = "PlayerMenu",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, x + 24, 0, y),
		Size = UDim2.fromOffset(MENU_W, MENU_PAD * 2 + #list * (MENU_BTN + 6) - 6),
		Active = true,
		Radius = 16,
	})
	Chrome.restroke(frame, scale.Scale)
	local away = player:GetAttribute("InMatch") == true -- they can answer nothing now
	for k, a in list do
		local on = k == 1 or away == (a.InMatch == true)
		local b = tile(frame, {
			Name = a[1],
			Text = "",
			AutoButtonColor = false,
			Position = UDim2.fromOffset(MENU_PAD, MENU_PAD + (k - 1) * (MENU_BTN + 6)),
			Size = UDim2.fromOffset(MENU_W - 2 * MENU_PAD, MENU_BTN),
		}, "TextButton")
		accent(b, a[2], 24)
		text(
			b,
			"Label",
			21,
			18,
			10,
			MENU_W - 2 * MENU_PAD - 24,
			{ Text = a[1], TextTransparency = if on then 0 else 0.6 }
		)
		UiKit.wire(b, function(state)
			b.BackgroundTransparency = if on and state ~= "Normal" then TILE.On else TILE.Idle
		end)
		b.Activated:Connect(function()
			if on then
				picked = nil
				paint()
				a[3](player)
			end
		end)
	end
	local goal = { Position = UDim2.new(1, x, 0, y) }
	if SettingsLogic.get("reducedMotion") then
		frame.Position = goal.Position
	else
		TweenService:Create(frame, TweenInfo.new(0.16, Enum.EasingStyle.Quad), goal):Play()
	end
	return frame
end

local function paintRow(player: Player, row, order: number)
	local inMatch = player:GetAttribute("InMatch") == true
	row.Frame.LayoutOrder = order
	row.Level.Text = "Lv " .. (player:GetAttribute(NameTagLogic.LEVEL_ATTRIBUTE) or 1)
	local title = NameTagLogic.titleText(player:GetAttribute(NameTagLogic.TITLE_ATTRIBUTE))
	local world = player:GetAttribute("MatchWorld")
	local map = inMatch and (if player:GetAttribute("MatchDuel") then "1v1" else Worlds.PlaceName(world or 1)) -- a 1v1 is on a random world
	TitleFx.apply(row.Line, if map then "" else player:GetAttribute(NameTagLogic.TITLE_ATTRIBUTE), true)
	row.Line.Text = map or (if title ~= "" then title else "Lobby")
	if map or title == "" then
		row.Line.TextColor3 = SOFT
	end
	row.Rank.Image = (RankSprites[player:GetAttribute("Rank") or "Bronze1"] or RankSprites.Bronze1).Image
	row.Gem.Visible, row.Wave.Visible = not inMatch, inMatch
	local value
	if inMatch then -- total damage and current wave instead of gems
		local wave, waves = player:GetAttribute("MatchWave"), player:GetAttribute("MatchWaves") -- nil waves = no last one (Infinite)
		if player == Players.LocalPlayer and myWave then
			wave = myWave -- your own wave is live, not a second old
		end
		row.Wave.Text = Worlds.RunName(world) or `Wave {wave or 0}{if waves then `/{waves}` else ""}` -- RunName: one boss fight, no waves
		value = NumberFormat.Compact(damage[player.UserId] or player:GetAttribute("MatchDamage") or 0)
		row.Value.Position, row.Value.Size = UDim2.fromOffset(286, 7), UDim2.fromOffset(84, 28)
	else
		value = NumberFormat.Compact(player:GetAttribute("Gems") or 0)
		row.Value.Position, row.Value.Size = UDim2.fromOffset(316, 0), UDim2.fromOffset(54, ROW_H)
	end
	row.Value.TextColor3 = if inMatch then DAMAGE else GEMS
	row.Value.Text = value
	row.Value.TextSize = Parts.fitSize(value, row.Value.Size.X.Offset - 2, 21, 11)
	row.Frame.BackgroundTransparency = if picked == player then TILE.On else TILE.Idle
end

function paint()
	local list = Players:GetPlayers()
	table.sort(list, function(a, b) -- you first, then by name
		local mineA, mineB = a == Players.LocalPlayer, b == Players.LocalPlayer
		if mineA ~= mineB then
			return mineA
		end
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	if picked and (picked.Parent == nil or not inLobby()) then
		picked = nil
	end
	for player, row in rows do
		if player.Parent == nil then
			row.Frame:Destroy()
			rows[player] = nil
		end
	end
	for i, player in list do
		paintRow(player, rows[player] or buildRow(player), i)
	end
	count.Text = `{#list}/{Players.MaxPlayers}`
	local h = #list * (ROW_H + GAP) - GAP + 4
	scroll.CanvasSize = UDim2.fromOffset(0, h)
	h = math.min(h, MAX_LIST)
	scroll.Size = UDim2.fromOffset(W - PAD + 4, h) -- the list hugs its rows, up to MAX_LIST, then scrolls
	panel.Size = UDim2.fromOffset(W, HEAD_H + h + PAD)
	if menu and menuOf ~= picked then
		menu:Destroy()
		menu, menuOf = nil, nil
	end
	if picked and not menu then
		menu, menuOf = buildMenu(picked, rows[picked]), picked
	end
end

local function markDirty()
	if open and not dirty then
		dirty = true
		task.delay(0.25, function() -- damage moves with every hit: at most four repaints a second
			dirty = false
			if open then
				paint()
			end
		end)
	end
end

local function watch(player: Player)
	if not watched[player] then
		watched[player] = player.AttributeChanged:Connect(markDirty)
	end
end

local function place(on: boolean): UDim2
	local y = math.ceil(TOP / scale.Scale)
	local goal = UDim2.new(1, if on then -MARGIN else W + 20, 0, y)
	panel.Position = goal
	return goal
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
	Chrome.restroke(panel, scale.Scale)
	place(open)
	if picked then -- its menu was placed for the old size
		picked = nil
		paint()
	end
end

local function setOpen(on: boolean)
	if on == open then
		return
	end
	open = on
	picked = nil
	paint()
	if on then
		panel.Visible = true
		task.spawn(function()
			local covered = require(script.Parent.Lobby).MenuOpen
			while panel.Visible and gui.Parent do -- also while it slides away
				gui.DisplayOrder = if covered() then UNDER else ABOVE
				task.wait()
			end
		end)
	end
	local from = panel.Position
	local goal = place(on)
	if not SettingsLogic.get("reducedMotion") then
		panel.Position = from
		local style = if on then Enum.EasingStyle.Back else Enum.EasingStyle.Quad
		local dir = if on then Enum.EasingDirection.Out else Enum.EasingDirection.In
		TweenService:Create(panel, TweenInfo.new(SLIDE, style, dir), { Position = goal }):Play()
	end
	if not on then
		task.delay(SLIDE, function()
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
			local changed = snap.Wave ~= myWave -- State comes many times a second: repaint only when a shown number moved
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
		DisplayOrder = ABOVE,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
	})
	scale = make("UIScale", {}, gui)
	panel = plate(gui, {
		Name = "Panel",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, W + 20, 0, TOP),
		Size = UDim2.fromOffset(W, HEAD_H),
		Active = true,
		Visible = false,
		Radius = 20,
	})
	text(panel, "Title", 28, 20, 8, 200, { Text = "PLAYERS" })
	count = text(panel, "Count", 22, W - 120, 12, 100, { TextXAlignment = RIGHT, TextColor3 = SOFT })
	scroll = make("ScrollingFrame", {
		Name = "Rows",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(PAD - 2, HEAD_H - 2),
		CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, panel)
	Chrome.scrollBar(scroll)
	scroll
		:GetPropertyChangedSignal("CanvasPosition")
		:Connect(function() -- the menu stands beside its row: scrolling puts it away
			if picked then
				picked = nil
				paint()
			end
		end)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, GAP) }, scroll)
	make("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }, scroll)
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
	table.clear(rows)
	if gui then
		gui:Destroy()
	end
end

return TabList
