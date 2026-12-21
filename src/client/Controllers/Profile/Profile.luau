-- Profile menu (Anime-Reborn style layout on the shared window): avatar + name + level / XP bar, Top Used Dice, 1v1 rank, lifetime stats.
-- Profile.new(parent, { hud = LobbyHud }) -> SimpleMenu (:Open :Close :Toggle :IsOpen :Destroy). Reads NetClient.Last / LastMeta only.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local RewardCell = require(script.Parent.Parent.RewardCell)
local NetClient = require(script.Parent.Parent.NetClient)
local Parts = require(script.Parent.Parent.Bag.Parts)
local RankSprites = require(script.Parent.Parent.RankSprites)
local RatingLogic = require(script.Parent.Parent.RatingLogic)
local SimpleMenu = require(script.Parent.Parent.SimpleMenu)
local TitlesPopup = require(script.Parent.TitlesPopup)
local UiKit = require(script.Parent.Parent.UiKit)
local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))
local TitleDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TitleDefs"))

local make = UiKit.make
local W, H = 1060, 580
local GOLD = Color3.fromRGB(255, 199, 46)
local DIM = Color3.fromRGB(190, 190, 205)
local COL_W, COL2_X = 330, 346
local STATS = { "Runs Played", "Best Wave", "1v1 Wins", "1v1 Losses", "Win Rate", "Best Win Streak", "Play Time" }

local function build(root, Z)
	local player = Players.LocalPlayer
	local function text(props, stroke)
		props.ZIndex = props.ZIndex or Z + 4
		props.TextTruncate = Enum.TextTruncate.None
		props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
		return Parts.text(root, props, stroke)
	end
	local function box(x, y, w, h, strip)
		local props = { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = Z + 1 }
		return if strip then Chrome.strip(root, props) else Chrome.panel(root, props)
	end
	local function rect(x, y, w, h)
		return { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }
	end

	-- Header: avatar, name, handle, level pill + XP bar.
	local avatarBox = box(0, 0, 140, 140)
	local avatar = make("ImageLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 1, -16),
		ZIndex = Z + 3,
	}, avatarBox)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, avatar)
	task.spawn(function()
		local ok, img = pcall(
			Players.GetUserThumbnailAsync,
			Players,
			player.UserId,
			Enum.ThumbnailType.HeadShot,
			Enum.ThumbnailSize.Size150x150
		)
		if ok and avatar.Parent then
			avatar.Image = img
		end
	end)
	local nameProps = rect(160, 2, W - 400, 58)
	nameProps.Text, nameProps.TextSize = player.DisplayName, 52
	text(nameProps, 3)
	local handleProps = rect(160, 58, 500, 30)
	handleProps.Text, handleProps.TextSize, handleProps.TextColor3 = "@" .. player.Name, 24, DIM
	text(handleProps, 2)
	box(160, 98, 120, 40, true)
	local levelProps = rect(160, 98, 120, 40)
	levelProps.TextSize, levelProps.TextXAlignment, levelProps.TextColor3 = 26, Enum.TextXAlignment.Center, GOLD
	local level = text(levelProps, 2)
	local _, xpFill = Chrome.track(root, {
		Position = UDim2.fromOffset(292, 104),
		Size = UDim2.fromOffset(560, 28),
		ZIndex = Z + 3,
	}, Color3.fromRGB(255, 160, 40))
	local xpTextProps = rect(292, 104, 560, 28)
	xpTextProps.TextSize, xpTextProps.TextXAlignment, xpTextProps.ZIndex = 20, Enum.TextXAlignment.Center, Z + 6
	local xpText = text(xpTextProps, 2)

	-- Titles: the button (top right, 190 x 52 design px, icon + label) opens the popup; the equipped title sits under it.
	local titlesBtn = Parts.button(root, {
		Name = "TitlesButton",
		Style = "TabOn",
		Label = "TITLES",
		TextSize = 26,
		Size = UDim2.fromOffset(190, 52),
	})
	titlesBtn.Position = UDim2.fromOffset(W - 190, 6)
	titlesBtn.ZIndex = Z + 4
	titlesBtn.Label.ZIndex = Z + 5
	titlesBtn.Label.Position, titlesBtn.Label.Size = UDim2.fromOffset(62, 4), UDim2.new(1, -70, 1, -8)
	local plate = make("Frame", { -- code-drawn name plate: a ribbon with two text lines
		Name = "TitleGlyph",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromRGB(255, 244, 205),
		Position = UDim2.new(0, 14, 0.5, 0),
		Size = UDim2.fromOffset(40, 28),
		ZIndex = Z + 5,
	}, titlesBtn)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, plate)
	make("UIStroke", { Color = Color3.fromRGB(120, 70, 10), Thickness = 2 }, plate)
	for i, w in { 26, 16 } do
		make("Frame", {
			BackgroundColor3 = Color3.fromRGB(150, 90, 20),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(7, 6 + (i - 1) * 8),
			Size = UDim2.fromOffset(w, 4),
			ZIndex = Z + 6,
		}, plate)
	end
	local equippedTitleProps = rect(W - 380, 62, 380, 32)
	equippedTitleProps.TextSize, equippedTitleProps.TextXAlignment = 24, Enum.TextXAlignment.Right
	local equippedTitle = text(equippedTitleProps, 2)
	local popup = TitlesPopup.new(root, Z + 10)
	titlesBtn.Activated:Connect(function()
		popup:Show()
	end)
	popup:OnEquip(function(id)
		task.spawn(NetClient.Request, "EquipTitle", id) -- the next Meta redraws the rows and the header
	end)
	local bag = root:FindFirstAncestor("Profile")
	if bag then
		bag:GetPropertyChangedSignal("Visible"):Connect(function()
			if not bag.Visible then
				popup:Hide()
			end
		end)
	end

	-- Top Used Dice (left column, top): the equipped dice.
	local TOP, DICE_H, RANK_Y = 170, 190, 372
	box(0, TOP, COL_W, DICE_H)
	local diceTitle = rect(20, TOP + 8, COL_W - 40, 36)
	diceTitle.Text, diceTitle.TextSize = "Top Used Dice", 28
	text(diceTitle, 2)
	local diceHolder = make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(15, TOP + 62),
		Size = UDim2.fromOffset(COL_W - 30, 92),
		ZIndex = Z + 2,
	}, root)

	-- 1v1 rank (left column, bottom).
	box(0, RANK_Y, COL_W, 208)
	local rankTitle = rect(20, RANK_Y + 8, COL_W - 40, 36)
	rankTitle.Text, rankTitle.TextSize = "1v1 Rank", 28
	text(rankTitle, 2)
	local emblem = make("ImageLabel", {
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromOffset(20, RANK_Y + 52),
		Size = UDim2.fromOffset(96, 96),
		ZIndex = Z + 3,
	}, root)
	local tierProps = rect(130, RANK_Y + 62, COL_W - 140, 40)
	tierProps.TextSize = 32
	local tier = text(tierProps, 3)
	local streakProps = rect(130, RANK_Y + 106, COL_W - 140, 30)
	streakProps.TextSize, streakProps.TextColor3 = 20, DIM
	local streak = text(streakProps, 2)
	local _, drFill = Chrome.track(root, {
		Position = UDim2.fromOffset(20, RANK_Y + 160),
		Size = UDim2.fromOffset(COL_W - 40, 26),
		ZIndex = Z + 3,
	})
	local drTextProps = rect(20, RANK_Y + 160, COL_W - 40, 26)
	drTextProps.TextSize, drTextProps.TextXAlignment, drTextProps.ZIndex = 18, Enum.TextXAlignment.Center, Z + 6
	local drText = text(drTextProps, 2)

	-- Lifetime stats (right): 2 columns x 3 rows.
	local statsW = W - COL2_X
	box(COL2_X, TOP, statsW, 410)
	local statsTitle = rect(COL2_X + 20, TOP + 8, 400, 36)
	statsTitle.Text, statsTitle.TextSize = "Lifetime Stats", 28
	text(statsTitle, 2)
	local tileW = (statsW - 2 * 20 - 16) // 2
	local values = {}
	for i, name in STATS do
		local x = COL2_X + 20 + (i - 1) % 2 * (tileW + 16)
		local y = TOP + 56 + (i - 1) // 2 * 88
		local w = if i == #STATS then 2 * tileW + 16 else tileW -- the lone last tile spans the row
		box(x, y, w, 78, true)
		local label = rect(x + 18, y, w - 36, 78)
		label.Text, label.TextSize, label.TextColor3 = name, 24, DIM
		text(label, 2)
		local value = rect(x + 18, y, w - 36, 78)
		value.TextSize, value.TextXAlignment = 40, Enum.TextXAlignment.Right
		values[name] = text(value, 3)
	end

	return function()
		local meta, snap = NetClient.LastMeta or {}, NetClient.Last or {}
		level.Text = `Lv {meta.Level or 1}`
		popup:Set(meta.Titles)
		local current = TitleDefs.ById[meta.Titles and meta.Titles.Equipped or ""]
		equippedTitle.Text = if current then current.text else ""
		equippedTitle.TextColor3 = if current then current.color else DIM
		local need = meta.XpNeed or 0
		xpFill.Size = UDim2.fromScale(if need > 0 then math.clamp((meta.XpInto or 0) / need, 0, 1) else 1, 1)
		xpText.Text = if need > 0 then `{meta.XpInto or 0} / {need} XP` else "MAX"
		diceHolder:ClearAllChildren()
		local levels, traits = {}, {}
		for _, d in meta.Dice or {} do
			levels[d.Id], traits[d.Id] = d.Level, d.Trait
		end
		for i = 1, 3 do
			local id = meta.Deck and meta.Deck[i]
			local info = id and Display.Dice[id]
			if info then
				RewardCell.Build(
					diceHolder,
					{ Kind = "Die", Id = id, Text = `Lvl {levels[id] or 1}`, Label = info.Name, Trait = traits[id] },
					(i - 1) * 108,
					0,
					92,
					Z + 2,
					i,
					true
				)
			end
		end
		local rating = RatingLogic.rating(meta.Rating)
		if rating then
			local c = RatingLogic.rankColor(rating.Rank)
			local color = Color3.fromRGB(c[1], c[2], c[3])
			local art = RankSprites[rating.Rank .. rating.Tier]
			emblem.Image = if art then art.Image else ""
			tier.Text, tier.TextColor3 = RatingLogic.tierLabel(rating), color
			local p = RatingLogic.progress(meta.Rating)
			drFill.Size, drFill.BackgroundColor3, drText.Text = UDim2.fromScale(p.Frac, 1), color, p.Text
			streak.Text = RatingLogic.streakText(rating.Streak)
			values["1v1 Wins"].Text, values["1v1 Losses"].Text = tostring(rating.Wins), tostring(rating.Losses)
			values["Win Rate"].Text = `{RatingLogic.winPercent(rating)}%`
			values["Best Win Streak"].Text = tostring(rating.BestStreak)
		else
			emblem.Image, tier.Text, drText.Text, streak.Text = "", "UNRANKED", "", ""
			tier.TextColor3 = DIM
			drFill.Size = UDim2.fromScale(0, 1)
			for _, k in { "1v1 Wins", "1v1 Losses", "Win Rate", "Best Win Streak" } do
				values[k].Text = "-"
			end
		end
		values["Best Wave"].Text = tostring(snap.BestWave or 0)
		values["Runs Played"].Text = tostring(snap.RunsPlayed or 0)
		local secs = meta.PlaySeconds or 0
		values["Play Time"].Text = if secs >= 3600 then ("%.1f hrs"):format(secs / 3600) else `{secs // 60} min`
	end
end

local Profile = {}

function Profile.new(parent, deps)
	return SimpleMenu.new(
		parent,
		{ hud = deps.hud, name = "Profile", title = "PROFILE", W = W, H = H, build = build, Up = 14 }
	)
end

return Profile
