-- Another player's PUBLIC profile (server remote ViewPlayer, Rules/PublicProfile) on the shared menu window, laid out like the Profile menu.
-- PlayerCard.new(parent, { hud = LobbyHud, toast, trade = (Player) -> () }) -> SimpleMenu plus :Load(player), which fetches and fills it ("Loading..." first).
-- Lobby.OpenPlayerCard loads and opens it; a player who left closes it with a toast.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local NetClient = require(script.Parent.Parent.NetClient)
local Parts = require(script.Parent.Parent.Bag.Parts)
local RankSprites = require(script.Parent.Parent.RankSprites)
local RatingLogic = require(script.Parent.Parent.RatingLogic)
local RewardCell = require(script.Parent.Parent.RewardCell)
local SimpleMenu = require(script.Parent.Parent.SimpleMenu)
local TitleFx = require(script.Parent.Parent.TitleFx)
local UiKit = require(script.Parent.Parent.UiKit)
local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))
local TitleDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TitleDefs"))

local make = UiKit.make
local W, H = 1060, 580
local GOLD = Color3.fromRGB(255, 199, 46)
local DIM = Color3.fromRGB(190, 190, 205)
local DECK_Y, DECK_H, CELL, SLOTS = 160, 220, 144, 5
local LOW_Y, LOW_H, RANK_W = 392, 188, 330
local STATS = { "Best Wave", "Runs Played", "Win Rate", "1v1 Wins", "1v1 Losses", "Best Win Streak" }

local PlayerCard = {}

function PlayerCard.new(parent, deps)
	local fields = { Stats = {} }
	local cellsZ = 0

	local function build(root, Z)
		cellsZ = Z + 2
		local function text(x, y, w, h, size, props, stroke)
			props = props or {}
			props.Position, props.Size, props.TextSize = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), size
			props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
			props.Text = props.Text or ""
			props.ZIndex = Z + 4
			return Parts.text(root, props, stroke)
		end
		local function box(x, y, w, h, strip)
			local props = { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = Z + 1 }
			return if strip then Chrome.strip(root, props) else Chrome.panel(root, props)
		end

		-- Header: avatar, name, handle, level pill, equipped title.
		fields.Avatar = make("ImageLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.new(1, -16, 1, -16),
			ZIndex = Z + 3,
		}, box(0, 0, 140, 140))
		make("UICorner", { CornerRadius = UDim.new(0, 10) }, fields.Avatar)
		fields.Name = text(160, 2, W - 360, 58, 52, nil, 3)
		local trade = Parts.button(root, {
			Name = "Trade",
			Style = "Green",
			Label = "TRADE",
			TextSize = 30,
			Size = UDim2.fromOffset(180, 60),
		})
		trade.Position, trade.ZIndex, trade.Label.ZIndex = UDim2.fromOffset(W - 180, 4), Z + 4, Z + 5
		trade.Activated:Connect(function()
			if fields.Player and fields.Player.Parent then
				deps.trade(fields.Player)
			end
		end)
		fields.Trade = trade
		fields.Handle = text(160, 58, 500, 30, 24, { TextColor3 = DIM })
		box(160, 98, 120, 40, true)
		fields.Level = text(160, 98, 120, 40, 26, { TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Center })
		fields.Title = text(298, 98, W - 298, 40, 28)

		-- Deck: the equipped dice in one row.
		box(0, DECK_Y, W, DECK_H)
		text(20, DECK_Y + 8, 400, 36, 28, { Text = "Deck" })
		fields.Dice = make("Frame", {
			Name = "Dice",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, DECK_Y + 56),
			Size = UDim2.fromOffset(W, CELL),
			ZIndex = Z + 2,
		}, root)
		fields.Message =
			text(0, DECK_Y + 56, W, CELL, 32, { TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Center })

		-- 1v1 rank (bottom left).
		box(0, LOW_Y, RANK_W, LOW_H)
		text(20, LOW_Y + 8, RANK_W - 40, 36, 28, { Text = "1v1 Rank" })
		fields.Emblem = make("ImageLabel", {
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.fromOffset(20, LOW_Y + 56),
			Size = UDim2.fromOffset(112, 112),
			ZIndex = Z + 3,
		}, root)
		fields.Rank = text(144, LOW_Y + 70, RANK_W - 154, 40, 32, nil, 3)
		fields.DR = text(144, LOW_Y + 112, RANK_W - 154, 30, 22, { TextColor3 = DIM })

		-- Stats (bottom right): 3 columns x 2 rows, level with the rank panel.
		local x0, gap = RANK_W + 16, 14
		local tileW, tileH = (W - x0 - 2 * gap) // 3, (LOW_H - gap) // 2
		for i, name in STATS do
			local x, y = x0 + (i - 1) % 3 * (tileW + gap), LOW_Y + (i - 1) // 3 * (tileH + gap)
			box(x, y, tileW, tileH, true)
			local centre = Enum.TextXAlignment.Center
			text(x, y + 8, tileW, 26, 22, { Text = name, TextColor3 = DIM, TextXAlignment = centre })
			fields.Stats[name] = text(x, y + 34, tileW, 46, 40, { TextXAlignment = centre }, 3)
		end
		return function() end -- Load fills it: another player's card does not follow this player's Meta / State
	end

	local menu = SimpleMenu.new(
		parent,
		{ hud = deps.hud, name = "PlayerCard", title = "PLAYER PROFILE", W = W, H = H, build = build, Up = 14 }
	)
	local shownFor = 0 -- user id on screen (a late reply for another id is dropped)
	menu.Shell:OnClose(function()
		shownFor = 0
	end)

	local function clear()
		for _, stat in fields.Stats do
			stat.Text = ""
		end
		fields.Dice:ClearAllChildren()
		fields.Title.Text, fields.Level.Text, fields.Rank.Text, fields.DR.Text = "", "", "", ""
		fields.Emblem.Image, fields.Avatar.Image = "", ""
	end

	local function fill(data)
		local def = TitleDefs.ById[TitleDefs.clean(data.TitleId)]
		fields.Title.Text = if def then def.text else ""
		TitleFx.apply(fields.Title, data.TitleId)
		fields.Level.Text = `Lv {tonumber(data.Level) or 1}`
		local stats = fields.Stats
		stats["Best Wave"].Text = tostring(tonumber(data.BestWave) or 0)
		stats["Runs Played"].Text = tostring(tonumber(data.RunsPlayed) or 0)
		local rating = RatingLogic.rating(data.Rating)
		if rating then
			local c = RatingLogic.rankColor(rating.Rank)
			local art = RankSprites[rating.Rank .. rating.Tier]
			fields.Emblem.Image = if art then art.Image else ""
			fields.Rank.Text, fields.Rank.TextColor3 = RatingLogic.tierLabel(rating), Color3.fromRGB(c[1], c[2], c[3])
			fields.DR.Text = `{rating.DR} DR`
			stats["Win Rate"].Text = `{RatingLogic.winPercent(rating)}%`
			stats["1v1 Wins"].Text, stats["1v1 Losses"].Text = tostring(rating.Wins), tostring(rating.Losses)
			stats["Best Win Streak"].Text = tostring(rating.BestStreak)
		else
			fields.Rank.Text, fields.Rank.TextColor3 = "UNRANKED", DIM
			for _, name in { "Win Rate", "1v1 Wins", "1v1 Losses", "Best Win Streak" } do
				stats[name].Text = "-"
			end
		end
		local gap = (W - SLOTS * CELL) / (SLOTS + 1)
		local shown = 0
		for _, d in data.TopDice or {} do
			local info = Display.Dice[tostring(d.Id)]
			if info and shown < SLOTS then
				RewardCell.Build(
					fields.Dice,
					{ Kind = "Die", Id = d.Id, Text = `Lvl {tonumber(d.Level) or 1}`, Label = info.Name },
					gap + shown * (CELL + gap),
					0,
					CELL,
					cellsZ,
					shown + 1,
					true
				)
				shown += 1
			end
		end
		fields.Message.Text = if shown == 0 then "No dice equipped" else ""
		menu.Shell:Fit() -- the new cells' rims and text get the phone minimums too
	end

	function menu:Load(player: Player)
		local userId = player.UserId
		shownFor, fields.Player = userId, player
		local access = NetClient.Last and NetClient.Last.FeatureAccess
		fields.Trade.Visible = player ~= Players.LocalPlayer and access ~= nil and access.Trading == true
		clear()
		fields.Message.Text = "Loading..."
		fields.Name.AutoLocalize, fields.Handle.AutoLocalize = false, false -- names are never translated
		fields.Name.Text, fields.Handle.Text = player.DisplayName, "@" .. player.Name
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
			elseif reply == "Private" then
				fields.Message.Text = "This profile is private"
			else
				menu:Close()
				deps.toast("Player left")
			end
		end)
	end

	return menu
end

return PlayerCard
