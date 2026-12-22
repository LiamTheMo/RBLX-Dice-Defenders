-- Compact popup with another player's PUBLIC profile (server remote ViewPlayer, Rules/PublicProfile).
-- PlayerCard.Show(player: Player) -> opens (or refreshes) the card; shows "Loading" first, a toast on "Player left".
-- PlayerCard.Hide() / PlayerCard.IsOpen(). Design size 440 x 356 px, scaled down to fit the screen (never up).
-- Close: X button, tapping the dim, gamepad B (ContextActionService, like SimpleMenu).

local ContextActionService = game:GetService("ContextActionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetClient = require(script.Parent.Parent.NetClient)
local RatingLogic = require(script.Parent.Parent.RatingLogic)
local RewardCell = require(script.Parent.Parent.RewardCell)
local TitleFx = require(script.Parent.Parent.TitleFx)
local UiKit = require(script.Parent.Parent.UiKit)
local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))
local TitleDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TitleDefs"))

local make = UiKit.make
local W, H = 440, 356
local MARGIN = 12 -- screen px kept free around the card
local GOLD = Color3.fromRGB(255, 199, 46)
local DIM = Color3.fromRGB(190, 190, 205)
local FONT = Enum.Font.FredokaOne
local ACTION = "PlayerCardClose"
local CELL, GAP = 76, 7 -- 5 dice cells fill the 408 px content width

local PlayerCard = {}

local gui, card, scale, fields, toastLabel
local shownFor = 0 -- user id of the card on screen (a late reply for another id is dropped)
local toastToken = 0

local function text(parent: Instance, props)
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or UiKit.WHITE
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextTruncate = Enum.TextTruncate.AtEnd
	props.ZIndex = props.ZIndex or 3
	local l = make("TextLabel", props, parent)
	make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, l)
	return l
end

local function fit()
	if not (gui and scale) then
		return
	end
	local screen = gui.AbsoluteSize
	scale.Scale = math.min(1, (screen.X - 2 * MARGIN) / W, (screen.Y - 2 * MARGIN) / H)
end

function PlayerCard.IsOpen(): boolean
	return gui ~= nil and gui.Enabled
end

function PlayerCard.Hide()
	shownFor = 0
	if gui then
		gui.Enabled = false
	end
	ContextActionService:UnbindAction(ACTION)
end

local function build()
	gui = make("ScreenGui", {
		Name = "PlayerCard",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 20, -- above the lobby (6), its menus and the Walkthrough (9)
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local dim = make("TextButton", { -- tap outside the card to dismiss
		Name = "Dim",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Text = "",
	}, gui)
	dim.Activated:Connect(PlayerCard.Hide)
	card = UiKit.panel({
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		Active = true, -- swallow taps so they never reach the dim
	}, gui)
	scale = make("UIScale", {}, card)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	fields = {}
	local avatarBox = make("Frame", {
		BackgroundColor3 = UiKit.NAVY_LIGHT,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.fromOffset(96, 96),
		ZIndex = 2,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, avatarBox)
	fields.Avatar = make("ImageLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
	}, avatarBox)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, fields.Avatar)
	fields.Name = text(card, { Position = UDim2.fromOffset(124, 12), Size = UDim2.fromOffset(250, 38), TextSize = 30 })
	fields.Handle = text(
		card,
		{ Position = UDim2.fromOffset(124, 50), Size = UDim2.fromOffset(250, 24), TextSize = 20, TextColor3 = DIM }
	)
	fields.Title = text(card, { Position = UDim2.fromOffset(124, 76), Size = UDim2.fromOffset(300, 26), TextSize = 22 })
	local pill = make("Frame", {
		BackgroundColor3 = UiKit.NAVY_LIGHT,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(124, 106),
		Size = UDim2.fromOffset(84, 32),
		ZIndex = 2,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, 16) }, pill)
	fields.Level = text(pill, {
		Size = UDim2.fromScale(1, 1),
		TextSize = 22,
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	fields.Rank = text(card, { Position = UDim2.fromOffset(218, 106), Size = UDim2.fromOffset(206, 32), TextSize = 22 })

	-- Three stat tiles: Best Wave, Runs, 1v1 record.
	fields.Stats = {}
	local tileW = (W - 32 - 2 * GAP) // 3
	for i, name in { "Best Wave", "Runs", "1v1 W / L" } do
		local x = 16 + (i - 1) * (tileW + GAP)
		local tile = make("Frame", {
			BackgroundColor3 = UiKit.NAVY_LIGHT,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(x, 152),
			Size = UDim2.fromOffset(tileW, 64),
			ZIndex = 2,
		}, card)
		make("UICorner", { CornerRadius = UDim.new(0, 10) }, tile)
		text(tile, {
			Position = UDim2.fromOffset(8, 2),
			Size = UDim2.new(1, -16, 0, 24),
			Text = name,
			TextSize = 18,
			TextColor3 = DIM,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		fields.Stats[i] = text(tile, {
			Position = UDim2.fromOffset(8, 24),
			Size = UDim2.new(1, -16, 0, 36),
			TextSize = 28,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end

	text(card, { Position = UDim2.fromOffset(16, 226), Size = UDim2.fromOffset(300, 28), Text = "Deck", TextSize = 22 })
	fields.Dice = make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(16, 262),
		Size = UDim2.fromOffset(W - 32, CELL),
		ZIndex = 2,
	}, card)
	fields.Message = text(card, { -- "Loading..." and errors
		Position = UDim2.fromOffset(16, 150),
		Size = UDim2.fromOffset(W - 32, 60),
		TextSize = 26,
		TextColor3 = DIM,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	})

	local close = UiKit.button({
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(48, 48), -- 44 px touch minimum even at the smallest scale (0.9)
		Text = "X",
		ZIndex = 6,
	}, card, Color3.fromRGB(235, 90, 90), PlayerCard.Hide)
	close.TextColor3 = UiKit.WHITE
	toastLabel = text(gui, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 70),
		Size = UDim2.fromOffset(320, 36),
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 30,
	})
	fit()
end

local function clearBody(message: string)
	for _, f in fields.Stats do
		f.Text = ""
	end
	fields.Dice:ClearAllChildren()
	fields.Message.Text = message
	fields.Name.Text, fields.Handle.Text, fields.Title.Text, fields.Level.Text, fields.Rank.Text = "", "", "", "", ""
end

local function toast(message: string)
	if not gui then
		build()
	end
	toastToken += 1
	local mine = toastToken
	toastLabel.Text, toastLabel.Visible = message, true
	gui.Enabled = true -- the toast lives in the card's gui
	card.Visible = false
	task.delay(1.6, function()
		if toastToken == mine then
			toastLabel.Visible = false
			if card then
				card.Visible = true
			end
			if shownFor == 0 then
				gui.Enabled = false
			end
		end
	end)
end

local function fill(data)
	fields.Message.Text = ""
	local def = TitleDefs.ById[TitleDefs.clean(data.TitleId)]
	fields.Name.Text = tostring(data.DisplayName or data.Name or "")
	fields.Handle.Text = "@" .. tostring(data.Name or "")
	fields.Title.Text = if def then def.text else ""
	TitleFx.apply(fields.Title, data.TitleId)
	fields.Level.Text = `Lv {tonumber(data.Level) or 1}`
	local rating = data.Rating
	if type(rating) == "table" and type(rating.Rank) == "string" then
		local c = RatingLogic.rankColor(rating.Rank)
		fields.Rank.Text = RatingLogic.tierLabel(rating)
		fields.Rank.TextColor3 = Color3.fromRGB(c[1], c[2], c[3])
		fields.Stats[3].Text = `{tonumber(rating.Wins) or 0} / {tonumber(rating.Losses) or 0}`
	else
		fields.Rank.Text, fields.Rank.TextColor3 = "UNRANKED", DIM
		fields.Stats[3].Text = "-"
	end
	fields.Stats[1].Text = tostring(tonumber(data.BestWave) or 0)
	fields.Stats[2].Text = tostring(tonumber(data.RunsPlayed) or 0)
	fields.Dice:ClearAllChildren()
	for i, d in data.TopDice or {} do
		local info = Display.Dice[tostring(d.Id)]
		if info and i <= 5 then
			RewardCell.Build(
				fields.Dice,
				{ Kind = "Die", Id = d.Id, Text = `Lvl {tonumber(d.Level) or 1}`, Label = info.Name },
				(i - 1) * (CELL + GAP),
				0,
				CELL,
				2,
				i,
				true
			)
		end
	end
end

function PlayerCard.Show(player: Player)
	if player == Players.LocalPlayer then
		return
	end
	if not gui then
		build()
	end
	toastToken += 1 -- cancels a pending toast
	toastLabel.Visible, card.Visible = false, true
	local userId = player.UserId
	shownFor = userId
	gui.Enabled = true
	clearBody("Loading...")
	fields.Name.Text, fields.Handle.Text = player.DisplayName, "@" .. player.Name
	fields.Avatar.Image = ""
	task.spawn(function()
		local ok, img = pcall(
			Players.GetUserThumbnailAsync,
			Players,
			userId,
			Enum.ThumbnailType.HeadShot,
			Enum.ThumbnailSize.Size150x150
		)
		if ok and shownFor == userId then
			fields.Avatar.Image = img
		end
	end)
	ContextActionService:BindActionAtPriority(ACTION, function(_, state)
		if state == Enum.UserInputState.Begin then
			PlayerCard.Hide()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	task.spawn(function()
		local ok, reply = NetClient.Request("ViewPlayer", userId)
		if shownFor ~= userId then
			return -- closed, or another player's card is open now
		end
		local decoded = nil
		if ok and type(reply) == "string" then
			local parsed, value = pcall(HttpService.JSONDecode, HttpService, reply)
			decoded = if parsed and type(value) == "table" then value else nil
		end
		if decoded then
			fill(decoded)
		elseif reply == "Throttled" or reply == "Network" then
			fields.Message.Text = "Try again"
		else
			PlayerCard.Hide()
			toast("Player left")
		end
	end)
end

return PlayerCard
