-- Draws the two lobby leaderboards on the map's panels (Workspace.Lobby_v3.Leaderboards.<Board>.Leaderboard_PanelBack).
-- The server publishes the top 100 as JSON in ReplicatedStorage.Leaderboards.<DR|Wave|Wave2|Wave3|Wave4> (Services/LeaderboardService).
-- Each panel's BoardGui is moved to PlayerGui with the panel as Adornee so its list can be scrolled with the mouse/touch.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chrome = require(script.Parent.Bag.Chrome)
local Parts = require(script.Parent.Bag.Parts)
local PlayLogic = require(script.Parent.Play.PlayLogic)
local RankSprites = require(script.Parent.RankSprites)
local Shared = require(script.Parent.SharedSprites)
local Worlds = require(ReplicatedStorage.Shared.Worlds)
local make = require(script.Parent.UiKit).make

local Leaderboards = {}

-- The menus' look (Bag/Chrome, Bag/Parts) on black: gold rim, title ribbon, tab pills, dark rounded rows. Canvas px, 800 wide.
local BLACK = Color3.fromRGB(9, 9, 11)
local ROW = Color3.fromRGB(22, 22, 26)
local GOLD = Color3.fromRGB(255, 200, 40)
local GREY = Color3.fromRGB(150, 150, 162)
local TOP = { Color3.fromRGB(255, 205, 50), Color3.fromRGB(205, 212, 226), Color3.fromRGB(222, 142, 80) }
local ROW_H, ROW_GAP = 88, 10
local TITLE_STROKE = Color3.fromRGB(120, 54, 0) -- as the menus' ribbon title

local BOARDS = {
	DR = { Model = "Leaderboard_DR", Title = "Top Dice Rating", Unit = "DR" },
	Wave = {
		Model = "Leaderboard_Wave",
		Title = "Top Waves",
		Unit = "Wave",
		Tabs = {
			{ "Wave", Worlds.Info[1].Name },
			{ "Wave2", Worlds.Info[2].Name },
			{ "Wave3", Worlds.Info[3].Name },
			{ "Wave4", Worlds.Info[4].Name },
		},
	},
}

-- One line of text that shrinks to fit its box, at most `size` px.
local function text(parent, props, size: number, stroke: number?)
	local label = Parts.text(parent, props, stroke)
	label.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = size }, label)
	return label
end

local function rowFrame(list, rank: number)
	local medal = TOP[rank]
	local frame = Chrome.strip(list, {
		LayoutOrder = rank,
		Size = UDim2.new(1, -18, 0, ROW_H), -- clear of the scrollbar
		BackgroundColor3 = if medal then ROW:Lerp(medal, 0.14) else ROW,
		Radius = 16,
	})
	if medal then
		frame.UIStroke.Color = medal
	end
	text(frame, {
		Text = tostring(rank),
		TextColor3 = medal,
		Position = UDim2.fromOffset(8, 20),
		Size = UDim2.fromOffset(64, 48),
	}, if medal then 46 else 36)
	return frame
end

local function draw(list: ScrollingFrame, config, rows)
	list:ClearAllChildren()
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, ROW_GAP) }, list)
	make("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3) }, list) -- room for the first row's rim
	for rank, row in rows do
		local frame = rowFrame(list, rank)
		local head = make("ImageLabel", {
			BackgroundColor3 = BLACK,
			Image = `rbxthumb://type=AvatarHeadShot&id={row.U}&w=150&h=150`,
			Position = UDim2.fromOffset(80, 11),
			Size = UDim2.fromOffset(66, 66),
			ZIndex = frame.ZIndex + 1,
		}, frame)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, head)
		make("UIStroke", { Color = TOP[rank] or Chrome.PanelRim, Thickness = 3 }, head)
		local isDr = config.Unit == "DR"
		text(frame, {
			Text = row.N,
			AutoLocalize = false, -- a name is never translated
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(162, 20),
			Size = UDim2.new(1, if isDr then -446 else -376, 0, 48),
		}, 36)
		text(frame, {
			Text = if row.M then `Wave {row.V}` else `{row.V} {config.Unit}`,
			TextColor3 = GOLD,
			TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -18, 0, if row.M then 10 else 20),
			Size = UDim2.fromOffset(190, if row.M then 42 else 48),
		}, 36)
		if row.M then -- the mode the wave was reached on
			text(frame, {
				Text = row.M,
				TextColor3 = GREY,
				TextXAlignment = Enum.TextXAlignment.Right,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -18, 0, 51),
				Size = UDim2.fromOffset(190, 26),
			}, 24)
		end
		if isDr then -- the rank shield sits left of the rating
			local name, tier = PlayLogic.rankAt(row.V)
			make("ImageLabel", {
				BackgroundTransparency = 1,
				Image = RankSprites[name .. tier].Image,
				ScaleType = Enum.ScaleType.Fit,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -214, 0, 12),
				Size = UDim2.fromOffset(64, 64),
				ZIndex = frame.ZIndex + 1,
			}, frame)
		end
	end
	-- Places nobody holds yet: dim rows down to the foot of the board, so a short list does not leave a black hole.
	local step = ROW_H + ROW_GAP
	for rank = #rows + 1, math.floor(list:GetAttribute("Height") / step) do
		local frame = make("CanvasGroup", {
			LayoutOrder = rank,
			BackgroundTransparency = 1,
			GroupTransparency = 0.6,
			Size = UDim2.new(1, 0, 0, ROW_H),
		}, list)
		local empty = rowFrame(frame, rank)
		empty.Size = UDim2.new(1, -22, 1, -4)
		empty.Position = UDim2.fromOffset(2, 2)
		text(empty, {
			Text = "Unclaimed",
			TextColor3 = GREY,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(92, 20),
			Size = UDim2.new(1, -120, 0, 48),
		}, 30)
	end
	list.CanvasSize = UDim2.fromOffset(0, #rows * step)
end

local function setup(board: string, config)
	local lobby = workspace:WaitForChild("Lobby_v3", 60)
	local model = lobby and lobby:WaitForChild("Leaderboards"):WaitForChild(config.Model, 30)
	local panel = model and model:WaitForChild("Leaderboard_PanelBack", 30)
	local gui = panel and panel:WaitForChild("BoardGui", 30)
	if gui == nil then
		return
	end
	gui:ClearAllChildren()
	gui.Adornee = panel
	gui.Active = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local back = make("Frame", { BackgroundColor3 = BLACK, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, gui)
	local window = make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 14),
		Size = UDim2.new(1, -28, 1, -28),
	}, back)
	local fill = Chrome.window(window, 1)
	fill.BackgroundColor3 = BLACK
	fill.UIGradient:Destroy()

	local ribbon = make("ImageLabel", {
		Name = "Ribbon",
		BackgroundTransparency = 1,
		Image = Shared.Banner.Image,
		Position = UDim2.fromOffset(20, 24),
		Size = UDim2.fromOffset(600, 80), -- the art's own proportions
		ZIndex = 3,
	}, window)
	make(
		"UIGradient",
		{ Color = ColorSequence.new(Color3.fromRGB(255, 214, 40), Color3.fromRGB(255, 124, 15)) },
		ribbon
	)
	local title = text(ribbon, {
		Text = config.Title,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromScale(0.1, 0.1),
		Size = UDim2.fromScale(0.66, 0.8),
	}, 54, 3)
	title.UIStroke.Color = TITLE_STROKE

	local top = if config.Tabs then 196 else 122
	local canvas = gui.CanvasSize.Y
	local list = make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(20, top),
		Size = UDim2.new(1, -32, 1, -top - 18),
		ZIndex = 3,
	}, window)
	list:SetAttribute("Height", canvas - 28 - top - 18)
	Chrome.scrollBar(list, 8)
	local folder = ReplicatedStorage:WaitForChild("Leaderboards")
	local current = board -- the value shown; a tab switches it
	local function show()
		local value = folder:FindFirstChild(current)
		local ok, rows = pcall(HttpService.JSONDecode, HttpService, if value then value.Value else "[]")
		if ok then
			draw(list, config, rows)
		end
	end
	local buttons = {}
	local tabW = 728 / #(config.Tabs or { 1 }) -- the tabs share the row, 10 px between two
	for i, tab in config.Tabs or {} do
		local b = Parts.button(window, {
			Name = tab[1],
			Style = if tab[1] == current then "TabOn" else "TabOff",
			Label = string.upper(tab[2]),
			TextSize = 21, -- the longest world name fits, so all tabs match
			Size = UDim2.fromOffset(tabW - 10, 62),
		})
		b.Position = UDim2.fromOffset(22 + (i - 1) * tabW, 120)
		b.ZIndex = 3
		b.Activated:Connect(function()
			current = tab[1]
			for id, other in buttons do
				Parts.setButton(other, { Style = if id == current then "TabOn" else "TabOff" })
			end
			show()
		end)
		buttons[tab[1]] = b
	end
	for _, tab in config.Tabs or { { board } } do
		local id = tab[1]
		task.spawn(function()
			local value = folder:WaitForChild(id)
			value.Changed:Connect(function()
				if id == current then
					show()
				end
			end)
		end)
	end
	show()
end

function Leaderboards.Start()
	for board, config in BOARDS do
		task.spawn(setup, board, config)
	end
end

return Leaderboards
