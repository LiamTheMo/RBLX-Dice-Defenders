-- Draws the two lobby leaderboards on the map's panels (Workspace.Lobby_v3.Leaderboards.<Board>.Leaderboard_PanelBack).
-- The server publishes the top 100 as JSON in ReplicatedStorage.Leaderboards.<DR|Wave> (Services/LeaderboardService).
-- Each panel's BoardGui is moved to PlayerGui with the panel as Adornee so its list can be scrolled with the mouse/touch.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayLogic = require(script.Parent.Play.PlayLogic)
local RankSprites = require(script.Parent.RankSprites)
local UiKit = require(script.Parent.UiKit)
local make = UiKit.make

local Leaderboards = {}

-- Palette of the map's panel (navy back, gold title), so the gui matches the model.
local NAVY = Color3.fromRGB(43, 45, 107)
local ROW = Color3.fromRGB(33, 35, 86)
local ROW_ALT = Color3.fromRGB(38, 40, 97)
local GOLD = Color3.fromRGB(251, 180, 54)
local WHITE = Color3.fromRGB(250, 248, 245)
local TOP = { Color3.fromRGB(252, 213, 26), Color3.fromRGB(205, 210, 220), Color3.fromRGB(214, 140, 80) }
local FONT = Enum.Font.GothamBlack

local BOARDS = {
	DR = { Model = "Leaderboard_DR", Title = "TOP DICE RATING", Unit = "DR" },
	Wave = { Model = "Leaderboard_Wave", Title = "TOP WAVES", Unit = "Wave" },
}

local function text(props, parent)
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextScaled = true
	return make("TextLabel", props, parent)
end

local function draw(list: ScrollingFrame, config, rows)
	list:ClearAllChildren()
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
	for rank, row in rows do
		local frame = make("Frame", {
			LayoutOrder = rank,
			BackgroundColor3 = if rank % 2 == 0 then ROW_ALT else ROW,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 84),
		}, list)
		text({
			Text = tostring(rank),
			TextColor3 = TOP[rank] or WHITE,
			Position = UDim2.fromOffset(8, 22),
			Size = UDim2.fromOffset(64, 40),
		}, frame)
		local head = make("ImageLabel", {
			BackgroundColor3 = NAVY,
			Image = `rbxthumb://type=AvatarHeadShot&id={row.U}&w=150&h=150`,
			Position = UDim2.fromOffset(80, 8),
			Size = UDim2.fromOffset(68, 68),
		}, frame)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, head)
		make("UIStroke", { Color = TOP[rank] or GOLD, Thickness = 2 }, head)
		text({
			Text = row.N,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(160, 14),
			Size = UDim2.fromOffset(330, 56),
		}, frame)
		local score = `{row.V} {config.Unit}`
		if row.M then
			score = `Wave {row.V} · {row.M}` -- the mode the wave was reached on
		end
		text({
			Text = score,
			TextColor3 = GOLD,
			TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.fromOffset(496, if config.Unit == "DR" then 4 else 14),
			Size = UDim2.fromOffset(280, if config.Unit == "DR" then 44 else 56),
		}, frame)
		if config.Unit == "DR" then -- the rank shield lies under the DR
			local name, tier = PlayLogic.rankAt(row.V)
			make("ImageLabel", {
				BackgroundTransparency = 1,
				Image = RankSprites[name .. tier].Image,
				ScaleType = Enum.ScaleType.Fit,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromOffset(636, 48),
				Size = UDim2.fromOffset(40, 34),
			}, frame)
		end
	end
	list.CanvasSize = UDim2.fromOffset(0, #rows * 84)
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
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	make("Frame", { BackgroundColor3 = NAVY, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, gui)
	text({
		Text = config.Title,
		TextColor3 = GOLD,
		Position = UDim2.fromOffset(20, 14),
		Size = UDim2.new(1, -40, 0, 70),
	}, gui)
	local list = make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 96),
		Size = UDim2.new(1, -24, 1, -112),
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = GOLD,
	}, gui)
	local value = ReplicatedStorage:WaitForChild("Leaderboards"):WaitForChild(board)
	local function show()
		local ok, rows = pcall(HttpService.JSONDecode, HttpService, value.Value)
		if ok then
			draw(list, config, rows)
		end
	end
	value.Changed:Connect(show)
	show()
end

function Leaderboards.Start()
	for board, config in BOARDS do
		task.spawn(setup, board, config)
	end
end

return Leaderboards
