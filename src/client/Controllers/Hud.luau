-- Match HUD: display only. All state comes from NetClient snapshots; the server decides everything.
-- Thin view over HudLogic (hearts, texts, states, visibility). Laid out in design px (1672x941 mockup:
-- Assets/UI/new/game hud/mockup.png) under one root UIScale; groups hang off the top-centre, top-right and bottom
-- edges, so the centre of the screen (the board) stays clear. State looks (hover, pressed, insufficient) are
-- drawn in code on the blank tile / pill; no baked state art. The bottom die tiles open the DiceStatsPopup (no in-match upgrades).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local MarketplaceService = game:GetService("MarketplaceService")

local NetClient = require(script.Parent.NetClient)
local MatchClock = require(script.Parent.MatchClock)
local UiSounds = require(script.Parent.UiSounds)
local Chrome = require(script.Parent.Bag.Chrome)
local Parts = require(script.Parent.Bag.Parts)
local RarityCell = require(script.Parent.RarityCell)
local TraitVisual = require(script.Parent.TraitVisual)
local HudLogic = require(script.Parent.HudLogic)
local DiceStatsLogic = require(script.Parent.DiceStatsLogic)
local DiceStatsPopup = require(script.Parent.DiceStatsPopup)
local CastButton = require(script.Parent.CastButton)
local BossPortraits = require(script.Parent.BossPortraitSprites)
local WaveTrackLogic = require(script.Parent.WaveTrackLogic)
local RankSprites = require(script.Parent.RankSprites)
local RatingLogic = require(script.Parent.RatingLogic)
local PlayLogic = require(script.Parent.Play.PlayLogic)
local SharedSprites = require(script.Parent.SharedSprites)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local Sprites = require(script.Parent.Sprites)
local UiKit = require(script.Parent.UiKit)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local Bosses = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bosses"))
local Worlds = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Worlds"))

local make, label = UiKit.make, UiKit.label
local WHITE, NAVY = UiKit.WHITE, UiKit.NAVY
local FONT = Enum.Font.FredokaOne

local TOASTS = {
	NoMP = "Not enough MP",
	Unavailable = "Not available right now",
	BoardFull = "Board is full",
	IllegalMerge = "Those dice can't merge",
	WrongPhase = "Not available now",
	NotInDeck = "That die isn't in your deck",
	NotReady = "Not charged yet", -- tap-to-cast (Cast) codes
	Cooldown = "Still recharging",
	NoTarget = "No enemy in range",
	NotCastable = "Needs a pip 7 copy on the board",
	Throttled = "Too fast, try again", -- client throttle is per remote, so a 2nd tap within its interval is dropped
}
local MESSAGES = {
	Failed = "Couldn't load your save. Rejoin to try again.",
	NotOwner = "This server is in use. Join another server.",
}

-- Layout (design px). Positions are the mockup's pixel-scanned boxes.
local DESIGN = Vector2.new(1672, 941)
local PHONE_FLOOR = 0.5 -- same floor as the lobby HUD
local MAX_SCALE = 1.5
local BAR_K = 717 / 660 -- status bar art (660x74) scaled uniformly
local SLOT_K = 158 / 140 -- die tile art (128x140) scaled uniformly
local SLOT_W, SLOT_H, SLOT_GAP = 128 * SLOT_K, 140, 18
local TRACK_GAP = 18 -- design px between wave dots
local SUMMON_W, SUMMON_H = 347, 122
local BOTTOM_W = 1152 -- design px: the bottom group (tiles + Summon) box
local GROUP_K = 0.8 -- bar, slots and summon sit 10-20% over the lobby equivalents (hotbar slot 104x106 -> 115x126); owner: unify with the lobby
local CONFIRM_W, CONFIRM_H, CONFIRM_BTN_W, CONFIRM_BTN_H = 600, 300, 250, 92
local PRESS_NUDGE = 3 -- sheet scale: the pressed row's text sits 3 px lower

local CYAN = Color3.fromRGB(80, 240, 244) -- sampled from the mockup MP text
local INK = Color3.fromRGB(14, 16, 30) -- text outline
local SALMON = Color3.fromRGB(255, 140, 130) -- insufficient MP text
local GOLD_TEXT = Color3.fromRGB(250, 215, 130)

local Hud = {}

local connections = {}
local gui, ui
local trackKey: boolean? -- wave track drawn (nil forces a rebuild, e.g. after a rescale); the fields below say for what
local trackWave, trackBossWave, trackVariant, trackMode
local shownSecs: number?, shownNext: boolean? -- NextWave text last written
local toastToken = 0

local function request(name: string)
	task.spawn(NetClient.Request, name)
end

-- Outlined label centred on its position; text is shrunk to fit maxW (design px) and never clips.
local function text(parent: Instance, props: { [string]: any }, size: number, maxW: number)
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextSize = size
	props.TextColor3 = props.TextColor3 or WHITE
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.Size = UDim2.fromOffset(maxW, size + 8)
	local t = make("TextLabel", props, parent)
	local stroke = make("UIStroke", { Color = INK, Thickness = 2 }, t)
	stroke:SetAttribute("Rim", 2)
	t:SetAttribute("Base", size)
	t:SetAttribute("MaxW", maxW)
	return t
end

local function setText(t: TextLabel, str: string)
	t.Text = str
	local size, maxW = t:GetAttribute("Base"), t:GetAttribute("MaxW")
	while size > 12 and TextService:GetTextSize(str, size, FONT, Vector2.new(1e5, 1e5)).X > maxW do
		size -= 1
	end
	t.TextSize = size
end

local function bar(parent: Instance, w: number, h: number, x: number, y: number)
	local f = make("Frame", {
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Visible = false,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, h / 2) }, f)
	return f
end

local function dieIcon(id: string)
	local info = Display.Dice[id]
	local art = Sprites.DieArt[id]
	local mapped = art and Sprites.Dice[art]
	if mapped and mapped ~= "" then
		return mapped, WHITE
	end
	return Sprites.Icon.Roll, info and info.Color or WHITE
end

-- Scalable art body: grows from its centre (hover 1.07, pressed 0.93).
local function body(parent: Instance, class: string, props: { [string]: any })
	props.BackgroundTransparency = 1
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.Position = UDim2.fromScale(0.5, 0.5)
	props.Size = UDim2.fromScale(1, 1)
	local f = make(class, props, parent)
	return f, make("UIScale", {}, f)
end

-- Deck strip: one tile per deck die, rebuilt only when the deck ids change. A tile shows the die, its trait and total pips; tapping it opens
-- the stats popup (the in-match MP upgrade is gone).
local function paintSlot(slot)
	local mode = slot.Mode
	UiKit.feel(slot.Tile, slot.Scale, mode, true)
	slot.Content.Position = UDim2.fromOffset(0, if mode == "Pressed" then PRESS_NUDGE * SLOT_K else 0)
end

local function buildSlot(i: number, id: string)
	local hit = make("TextButton", {
		Name = "DieTile_" .. id,
		LayoutOrder = i,
		Size = UDim2.fromOffset(SLOT_W, SLOT_H),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	}, ui.Slots)
	local art, scale = body(hit, "Frame", { Name = "Art" })
	local rarityCol = Parts.RarityColor[Display.Dice[id] and Display.Dice[id].Rarity or ""]
	if rarityCol then -- the new rarity cell (moving gradient, pattern, rim, soft glow) replaces the sprite tile
		local glow = RarityCell.glow(art, rarityCol, 0, 1)
		glow.Name = "Glow"
		local face = make("Frame", { Name = "Face", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, art)
		make("UICorner", { CornerRadius = UDim.new(0, 16) }, face)
		RarityCell.apply(face, rarityCol, 16, i * 0.2, 4)
	end
	local tile = make("ImageLabel", {
		Name = "Tile",
		BackgroundTransparency = 1,
		Image = if rarityCol then "" else Sprites.Hud.UpgradeBlank,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
	}, art)
	local content =
		make("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, art)
	local image, color = dieIcon(id)
	local icon = make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 6), -- centred in the tile (nudged 6 down under the pips tag)
		Size = UDim2.fromOffset(88, 88),
		Image = image,
		ImageColor3 = color,
		ScaleType = Enum.ScaleType.Fit,
	}, content)
	-- Total pips, top left: the lobby dice card's "Lvl N" tag (Bag/Parts DieLevel: outlined white word, gold number) with the word changed.
	local level = Parts.text(content, {
		Name = "TotalPips",
		Text = "",
		RichText = true,
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.fromOffset(SLOT_W - 20, 30),
	})
	for _, d in content:GetDescendants() do -- Global ZIndex: everything in the content sits above the rarity cell
		if d:IsA("GuiObject") then
			d.ZIndex = 6
		end
	end
	icon.ZIndex = 6
	local traitIcon = TraitVisual.Create(content, UDim2.fromOffset(6, 34), UDim2.fromOffset(34, 34), 7) -- the die's trait, under the pips tag (as the lobby card)
	-- Info panel (icons only): the Pip 3+ / 5+ / 7 rows lit for the highest copy on the board (left edge) and a gold star once evolved.
	local dots = {}
	for d = 1, 3 do
		local dot = make("Frame", {
			Name = "Tier" .. d,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(12, 92 + (d - 1) * 14),
			Size = UDim2.fromOffset(10, 10),
			BorderSizePixel = 0,
			ZIndex = 7,
		}, content)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, dot)
		make("UIStroke", { Color = INK, Thickness = 1.5 }, dot)
		dots[d] = dot
	end
	local evoStar = make("TextLabel", {
		Name = "Evo",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(12, 76),
		Size = UDim2.fromOffset(18, 18),
		Font = FONT,
		Text = "\u{2605}",
		TextSize = 18,
		TextColor3 = GOLD_TEXT,
		Visible = false,
		ZIndex = 7,
	}, content)
	local cast = CastButton.Create(content, function()
		task.spawn(NetClient.Request, "Cast", id)
	end)
	cast.Hit.Position = UDim2.fromOffset(SLOT_W - 34, SLOT_H - 34) -- bottom right
	cast.Update(HudLogic.castInfo(nil, 0))
	local slot = {
		Hit = hit,
		Tile = tile,
		Scale = scale,
		Content = content,
		Icon = icon,
		TraitIcon = traitIcon,
		Dots = dots,
		EvoStar = evoStar,
		Cast = cast,
		IconColor = color,
		Level = level,
		Mode = "Normal",
	}
	UiKit.wire(hit, function(mode)
		slot.Mode = mode
		paintSlot(slot)
	end)
	hit.Activated:Connect(function()
		ui.Popup:Open(id, hit)
	end)
	return slot
end

-- Tap buttons (ring + ready glow) from the last snapshot's Moves row of each slot; runs every frame so a cooldown ring fills
-- smoothly on the match clock. The pip tier dots only change with a snapshot (renderPowerUps).
local TIER_ON, TIER_OFF = Color3.fromRGB(255, 226, 150), Color3.fromRGB(52, 56, 78)
local function paintMoves()
	if not (ui and ui.SlotList) then
		return
	end
	local now = MatchClock.Now()
	for _, slot in ui.SlotList do
		slot.Cast.Update(HudLogic.castInfo(slot.Move, now))
	end
end

local function renderPowerUps(snap, show: boolean)
	local rows = snap.Tiers or {}
	ui.Slots.Visible = show
	local key = ""
	for _, row in rows do
		key ..= row.Id .. ","
	end
	if ui.SlotKey ~= key then
		ui.SlotKey = key
		for _, slot in ui.SlotList do
			slot.Hit:Destroy()
		end
		table.clear(ui.SlotList)
		for i, row in rows do
			ui.SlotList[row.Id] = buildSlot(i, row.Id)
		end
	end
	local moves = {}
	for _, move in snap.Moves or {} do
		moves[move.Id] = move
	end
	local stats = {}
	for _, row in snap.DiceStats or {} do
		stats[row.Id] = row
	end
	for _, row in rows do
		ui.SlotList[row.Id].Move = moves[row.Id]
		local slot = ui.SlotList[row.Id]
		local pips = DiceStatsLogic.tile(stats[row.Id])
		TraitVisual.Set(slot.TraitIcon, row.Trait)
		slot.Level.Text = `Pips <font color="#FFC72E">{pips}</font>`
		paintSlot(slot)
		local dots = HudLogic.tierDots(slot.Move)
		for d, dot in slot.Dots do
			dot.BackgroundColor3 = if dots.On[d] then TIER_ON else TIER_OFF
		end
		slot.EvoStar.Visible = dots.Evo > 0
	end
	paintMoves()
end

local SUMMON_RIM = Color3.fromRGB(255, 226, 150)
local SUMMON_LOOK = { -- the selected-tab orange, as the menus
	Idle = ColorSequence.new(Color3.fromRGB(255, 200, 96), Color3.fromRGB(240, 150, 36)),
	Press = ColorSequence.new(Color3.fromRGB(226, 172, 78), Color3.fromRGB(208, 126, 28)),
	Dim = ColorSequence.new(Color3.fromRGB(112, 104, 112), Color3.fromRGB(78, 72, 78)),
}

local function paintSummon()
	local s = ui.Summon
	local insufficient = s.State == "insufficient"
	local mode = s.Mode
	UiKit.feel(s.Art, s.Scale, mode, true)
	-- greyed when it can't be afforded, still pressable (the server answers with a toast)
	s.Gradient.Color = if insufficient
		then SUMMON_LOOK.Dim
		elseif mode == "Pressed" then SUMMON_LOOK.Press
		else SUMMON_LOOK.Idle
	s.Content.Position = UDim2.fromOffset(0, if mode == "Pressed" then PRESS_NUDGE * 1.15 else 0)
	s.Icon.ImageColor3 = if insufficient then Color3.fromRGB(200, 195, 205) else WHITE
	s.Cost.TextColor3 = if insufficient then SALMON else WHITE
	s.Bar.Visible = insufficient
	s.Bar.BackgroundColor3 = Color3.fromRGB(225, 120, 120)
end

local function setHearts(full: number, empty: number)
	local key = full .. ":" .. empty
	if ui.HeartKey == key then
		return
	end
	ui.HeartKey = key
	for _, child in ui.Hearts:GetChildren() do
		if child:IsA("ImageLabel") then
			child:Destroy()
		end
	end
	local n = full + empty
	local pitch = math.min(41, 150 / math.max(n, 1)) * BAR_K
	local size = math.min(37 * BAR_K, pitch - 2)
	ui.HeartLayout.Padding = UDim.new(0, pitch - size)
	for i = 1, n do
		make("ImageLabel", {
			Name = "Heart" .. i,
			LayoutOrder = i,
			BackgroundTransparency = 1,
			Image = if i <= full then Sprites.Hud.HeartFull else Sprites.Hud.HeartEmpty,
			Size = UDim2.fromOffset(size, size),
		}, ui.Hearts)
	end
end

-- The opponent's lives as hearts, like the player's own row.
local function setOppHearts(full: number, empty: number)
	local key = full .. ":" .. empty
	if ui.OppHeartKey == key then
		return
	end
	ui.OppHeartKey = key
	for _, child in ui.OppHearts:GetChildren() do
		if child:IsA("ImageLabel") then
			child:Destroy()
		end
	end
	for i = 1, full + empty do
		make("ImageLabel", {
			Name = "Heart" .. i,
			LayoutOrder = i,
			BackgroundTransparency = 1,
			Image = if i <= full then Sprites.Hud.HeartFull else Sprites.Hud.HeartEmpty,
			Size = UDim2.fromOffset(30, 30),
			ZIndex = 3,
		}, ui.OppHearts)
	end
end

local burnTold = false -- the raid's first fire was explained

local function showToast(str: string, seconds: number?)
	toastToken += 1
	local token = toastToken
	ui.Toast.Text = str
	ui.ToastFrame.Visible = true
	task.delay(seconds or 2, function()
		if token == toastToken then
			ui.ToastFrame.Visible = false
		end
	end)
end

-- Dark chrome strip that grows with its one line of text (countdowns, toast, hint).
local function line(parent: Instance, props: { [string]: any }, str: string, size: number, color: Color3?)
	props.AutomaticSize = Enum.AutomaticSize.XY
	local strip = Chrome.strip(parent, props)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 18),
		PaddingRight = UDim.new(0, 18),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
	}, strip)
	local t = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		Text = str,
		TextSize = size,
		TextColor3 = color or WHITE,
		AutomaticSize = Enum.AutomaticSize.XY,
		ZIndex = (props.ZIndex or 1) + 1,
	}, strip)
	local stroke = make("UIStroke", { Color = INK, Thickness = 2 }, t)
	stroke:SetAttribute("Rim", 2)
	return strip, t
end

local vignette: { Frame } = {} -- leak flash edge strips

local function build()
	gui = make("ScreenGui", {
		Name = "Hud",
		ResetOnSpawn = false,
		DisplayOrder = 7, -- above the Lobby (6), so the full-screen message covers the lobby and menus
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		IgnoreGuiInset = true, -- deliberate: safe-area handled by DeviceSafeInsets; top bar is centred, clear of core buttons
	})
	ui = { SlotList = {} }
	table.clear(vignette)

	ui.Root = make("Frame", { Name = "Root", BackgroundTransparency = 1 }, gui)
	-- Red screen-edge vignette flashed on a leak: four edge strips, each a red gradient fading inward.
	for _, edge in
		{
			{ UDim2.new(1, 0, 0.2, 0), UDim2.fromScale(0, 0), 90 },
			{ UDim2.new(1, 0, 0.2, 0), UDim2.fromScale(0, 0.8), 270 },
			{ UDim2.new(0.12, 0, 1, 0), UDim2.fromScale(0, 0), 0 },
			{ UDim2.new(0.12, 0, 1, 0), UDim2.fromScale(0.88, 0), 180 },
		}
	do
		local strip = make("Frame", {
			Name = "LeakVignette",
			Size = edge[1],
			Position = edge[2],
			BackgroundColor3 = Color3.fromRGB(220, 20, 20),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Active = false,
			ZIndex = 50,
		}, gui)
		make("UIGradient", {
			Rotation = edge[3],
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) }),
		}, strip)
		table.insert(vignette, strip)
	end
	ui.Scale = make("UIScale", {}, ui.Root)

	-- Top centre: status bar, then the wave / boss countdown lines.
	local top = make("Frame", {
		Name = "Top",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(717, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, ui.Root)
	ui.Top = top
	make("UIScale", { Scale = GROUP_K }, top)
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, top)

	ui.Bar = make("Frame", { -- the menus' dark window with the red outline, code-drawn
		Name = "StatusBar",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(660 * BAR_K, 74 * BAR_K),
		LayoutOrder = 1,
	}, top)
	make("UICorner", { CornerRadius = UDim.new(0, 24) }, ui.Bar)
	make("UIGradient", { Color = ColorSequence.new(Chrome.Fill.Top, Chrome.Fill.Bottom), Rotation = 90 }, ui.Bar)
	Chrome.stroke(ui.Bar, Chrome.Frame, 4)
	ui.WaveClip = make("Frame", { -- clips the old and new wave number while one rolls up into the other
		Name = "WaveClip",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(120 * BAR_K, 36 * BAR_K),
		Size = UDim2.fromOffset(190 * BAR_K, 80 * BAR_K), -- 64 clipped the glyph tops/bottoms a hair on phones
	}, ui.Bar)
	ui.Wave = text(ui.WaveClip, { Position = UDim2.fromScale(0.5, 0.5) }, 48, 190 * BAR_K)
	for i, x in { 236, 438 } do -- thin dividers between the wave, lives and MP sections
		Chrome.divider(ui.Bar, {
			Name = "Divider" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x * BAR_K, 37 * BAR_K),
			Size = UDim2.fromOffset(3, 40 * BAR_K),
			BackgroundTransparency = 0.45,
			ZIndex = 2,
		})
	end
	ui.MP = text(ui.Bar, {
		Name = "MpText", -- MpFlight's coin target
		Position = UDim2.fromOffset(548 * BAR_K, 36 * BAR_K),
		TextColor3 = CYAN,
	}, 48, 190 * BAR_K)
	ui.Hearts = make("Frame", {
		Name = "Hearts",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(328 * BAR_K, 35 * BAR_K),
		Size = UDim2.fromOffset(150 * BAR_K, 40 * BAR_K),
	}, ui.Bar)
	ui.HeartLayout = make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, ui.Hearts)

	-- Duel only: the opponent's name, rank and lives under the status bar (hidden in Solo / Co-op).
	ui.OpponentBox, ui.Opponent = line(top, { Name = "Opponent", LayoutOrder = 2, Visible = false }, "", 24)
	ui.Opponent.LayoutOrder = 1
	-- the opponent's rank shield before the name, then their lives as hearts
	ui.OppRank = make("ImageLabel", {
		Name = "OppRank",
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		LayoutOrder = 0,
		Size = UDim2.fromOffset(34, 34),
		ZIndex = 3,
	}, ui.OpponentBox)
	ui.OppHearts = make("Frame", {
		Name = "OppHearts",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		LayoutOrder = 2,
		ZIndex = 3,
	}, ui.OpponentBox)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 2),
	}, ui.OppHearts)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, ui.OpponentBox)
	-- Small BOT tag beside the name (bot opponents only).
	ui.BotTag = make("Frame", {
		Name = "BotTag",
		BackgroundColor3 = Color3.fromRGB(70, 110, 190),
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.XY,
		LayoutOrder = 4,
		Visible = false,
		ZIndex = 3,
	}, ui.OpponentBox)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, ui.BotTag)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 2),
	}, ui.BotTag)
	local botText = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		Text = "BOT",
		TextSize = 20,
		TextColor3 = WHITE,
		AutomaticSize = Enum.AutomaticSize.XY,
		ZIndex = 4,
	}, ui.BotTag)
	make("UIStroke", { Color = INK, Thickness = 2 }, botText):SetAttribute("Rim", 2)
	ui.WaitBox, ui.Wait =
		line(top, { Name = "DuelWait", LayoutOrder = 3, Visible = false }, RatingLogic.WAITING_TEXT, 24)
	ui.NextWaveBox, ui.NextWave =
		line(ui.Root, { -- centred over the hotbar group (its centre sits 12 px right of the screen's)
			Name = "NextWave",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 12, 1, -(SLOT_H * GROUP_K + 28 + 6)),
			Visible = false,
		}, "", 26, Color3.fromRGB(255, 60, 60))
	-- The countdown and the wave dots float on the scene: no panel behind them.
	local function unframe(strip: Frame)
		strip.BackgroundTransparency = 1
		for _, c in strip:GetChildren() do
			if c:IsA("UIStroke") or c:IsA("UIGradient") then
				c:Destroy()
			end
		end
	end
	unframe(ui.NextWaveBox)
	-- Wave track under the status bar: a dot per wave, the boss waves as portrait circles (rebuilt on a wave change).
	ui.TrackBox = Chrome.strip(top, {
		Name = "WaveTrack",
		LayoutOrder = 4,
		Visible = false,
		AutomaticSize = Enum.AutomaticSize.XY,
	})
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 5),
		PaddingBottom = UDim.new(0, 5),
	}, ui.TrackBox)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, TRACK_GAP),
	}, ui.TrackBox)
	unframe(ui.TrackBox)

	-- Top right: the lobby's inlet bar (player list, update notes) with the flag in the gear's place: it opens the surrender
	-- confirm (Solo, Co-op and Duel). Same dark capsules and the same sizing rule as LobbyHud (Roblox's own top bar scale).
	local BAR_H, BAR_INK = 54, Color3.fromRGB(12, 12, 14)
	-- The speed buttons sit in their own row under it, so the status bar keeps the middle on narrow phones.
	local function buttonRow(name: string)
		local row = make("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Size = UDim2.fromOffset(0, BAR_H),
			AutomaticSize = Enum.AutomaticSize.X,
		}, ui.Root)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
		}, row)
		return { Frame = row, Scale = make("UIScale", {}, row), H = BAR_H }
	end
	ui.Inlet, ui.SpeedRow = buttonRow("TopBar"), buttonRow("SpeedRow")
	local function capsule(name: string, order: number, width: number, row: any?)
		local c = make("TextButton", {
			Name = name,
			BackgroundColor3 = BAR_INK,
			BackgroundTransparency = 0.12,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = order,
			Size = UDim2.fromOffset(width, BAR_H),
		}, (row or ui.Inlet).Frame)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, c)
		UiKit.wire(c, function(mode)
			c.BackgroundColor3 =
				BAR_INK:Lerp(WHITE, if mode == "Hover" then 0.14 elseif mode == "Pressed" then 0.22 else 0)
		end)
		return c
	end
	local function capsuleIcon(host: Instance, image: string, px: number, x: number): ImageLabel
		return make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = image,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.5),
			Size = UDim2.fromOffset(px, px),
			ScaleType = Enum.ScaleType.Fit,
		}, host)
	end
	local playersBtn = capsule("Players", 2, BAR_H)
	capsuleIcon(playersBtn, Sprites.TopBar.Players, 32, 0.5)
	playersBtn.Activated:Connect(function()
		require(script.Parent.TabList).Toggle()
	end)
	local gearHit = capsule("Gear", 4, BAR_H)
	local gearImage = make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = SharedSprites.GameFlag.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(34, 34),
	}, gearHit)
	ui.Gear = { Hit = gearHit, Image = gearImage }

	-- Speed votes: "1x" / "2x" and "3x" (the 3x Speed pass) beside it; with a partner the votes so far ("1/2") hang
	-- under them. A speed runs only once all agree (Co-op: a 2x vote also backs 3x). `px` draws each icon's line as thick as the flag's (~1.8 px).
	local function speedCapsule(name: string, order: number, label: string, image: string, width: number, px: number)
		local hit = capsule(name, order, width, ui.SpeedRow)
		hit.Size = UDim2.fromOffset(width, BAR_H - 10) -- smaller than the other capsules
		hit.Visible = false
		return {
			Hit = hit,
			Icon = make("ImageLabel", {
				BackgroundTransparency = 1,
				Image = image,
				ScaleType = Enum.ScaleType.Fit,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -math.floor(px * 0.74), 0.5, 0),
				Size = UDim2.fromOffset(px, px),
			}, hit),
			Label = make("TextLabel", {
				Name = "Rate",
				BackgroundTransparency = 1,
				Text = label,
				Font = Enum.Font.GothamBlack,
				TextSize = 20,
				TextColor3 = WHITE,
				TextXAlignment = Enum.TextXAlignment.Right,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 8, 0.5, 0),
				Size = UDim2.fromOffset(32, 26),
			}, hit),
			Votes = text(
				hit,
				{ Position = UDim2.new(0.5, 0, 1, 14), Text = "", Visible = false, TextColor3 = GOLD_TEXT },
				22,
				80
			),
		}
	end
	ui.Speed = speedCapsule("Speed", 0, "1x", SharedSprites.GamePlay.Image, 88, 34)
	ui.Triple = speedCapsule("TripleSpeed", 1, "3x", SharedSprites.GameFastForward3.Image, 106, 46)

	-- Gem bonus badge under the flag: a gem with "+N%" at its top right; hover / tap lists where the bonus comes from.
	local bonus = make("TextButton", {
		Name = "GemBonus",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
		Size = UDim2.fromOffset(64, 64),
	}, ui.Root)
	make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = Sprites.Gem,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromOffset(44, 44),
	}, bonus)
	local bonusPct =
		text(bonus, { Position = UDim2.new(1, -2, 0, 8), TextColor3 = Color3.fromRGB(120, 255, 130) }, 24, 60)
	bonusPct.AnchorPoint = Vector2.new(1, 0.5)
	bonusPct.TextXAlignment = Enum.TextXAlignment.Right
	local bonusTip = text(ui.Root, {
		Visible = false,
		ZIndex = 50,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		TextWrapped = true,
	}, 22, 300)
	bonusTip.AnchorPoint = Vector2.new(0, 1)
	bonusTip.Position = UDim2.new(0, 12, 1, -82) -- above the badge: to its right it ran over the deck tiles on phones
	ui.GemBonus = { Hit = bonus, Pct = bonusPct, Tip = bonusTip }
	local function showTip(on: boolean)
		bonusTip.Visible = on
	end
	bonus.MouseEnter:Connect(function()
		showTip(true)
	end)
	bonus.MouseLeave:Connect(function()
		showTip(false)
	end)
	bonus.Activated:Connect(function() -- touch has no hover
		showTip(not bonusTip.Visible)
	end)

	-- Confirm dialog: backdrop (tap = cancel) over the whole HUD; Cancel holds the default focus.
	ui.Confirm = make("TextButton", {
		Name = "SurrenderConfirm",
		BackgroundColor3 = NAVY,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 20,
		Selectable = false,
	}, ui.Root)
	local card = Chrome.panel(ui.Confirm, {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CONFIRM_W, CONFIRM_H),
		Active = true, -- sinks taps so they do not reach the backdrop
		ZIndex = 21,
		Radius = 20,
	})
	local prompt = text(card, {
		Name = "Prompt",
		Position = UDim2.fromOffset(CONFIRM_W / 2, 90),
		ZIndex = 22,
	}, 36, CONFIRM_W - 48)
	ui.ConfirmPrompt = prompt
	local function choice(name: string, str: string, x: number, style: string)
		local b = Parts.button(card, {
			Name = name,
			Style = style,
			Label = str,
			TextSize = 30,
			Size = UDim2.fromOffset(CONFIRM_BTN_W, CONFIRM_BTN_H),
		})
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromOffset(x, CONFIRM_H - 70)
		b.ZIndex = 22
		b.Label.ZIndex = 23
		local focus = Instance.new("Frame") -- no default selection box: the pill's own press / hover tint is the feedback
		focus.BackgroundTransparency = 1
		b.SelectionImageObject = focus
		return b
	end
	ui.ConfirmCancel = choice("Cancel", "CANCEL", CONFIRM_W * 0.27, "Grey")
	ui.ConfirmOk = choice("Surrender", "SURRENDER", CONFIRM_W * 0.73, "Red")

	-- Bottom: die tiles on the left, Summon on the right, one group centred on the screen.
	ui.Bottom = make("Frame", {
		Name = "Bottom",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 12, 1, -28), -- mockup centre sits 12 px right of the screen centre (phones: rescale() re-places it)
		Size = UDim2.fromOffset(BOTTOM_W, SLOT_H),
	}, ui.Root)
	make("UIScale", { Scale = GROUP_K }, ui.Bottom)
	ui.Slots = make("Frame", {
		Name = "PowerUps",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(5 * SLOT_W + 4 * SLOT_GAP, SLOT_H),
		Visible = false,
	}, ui.Bottom)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, SLOT_GAP),
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
	}, ui.Slots)

	local summon = make("TextButton", {
		Name = "Summon",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 1, -2),
		Size = UDim2.fromOffset(SUMMON_W, SUMMON_H),
	}, ui.Bottom)
	ui.SummonButton = summon
	local art, scale = body(summon, "ImageLabel", {
		Name = "Art", -- no sprite any more: the code-drawn face below carries the look, this keeps the hover tint and scale hooks
		Image = "",
	})
	local face = make(
		"Frame",
		{ Name = "Face", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1 },
		art
	)
	make("UICorner", { CornerRadius = UDim.new(0, 28) }, face)
	local faceGradient = make("UIGradient", { Color = SUMMON_LOOK.Idle, Rotation = 90 }, face)
	Chrome.stroke(face, SUMMON_RIM, 4)
	local content =
		make("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, art)
	local icon = make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(73, 58),
		Size = UDim2.fromOffset(84, 84),
		Image = Sprites.Icon.Roll,
		ScaleType = Enum.ScaleType.Fit,
	}, content)
	text(content, { Position = UDim2.fromOffset(214, 36), Text = HudLogic.SUMMON_TEXT }, 48, 190)
	local recess = make("Frame", { -- faint dark recess behind the cost line, as in the mockup
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(214, 77),
		Size = UDim2.fromOffset(177, 36),
	}, content)
	make("UICorner", { CornerRadius = UDim.new(0, 18) }, recess)
	local cost = text(content, { Position = UDim2.fromOffset(214, 77), TextColor3 = CYAN }, 42, 190)
	for _, d in content:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 6
		end
	end
	ui.Summon = {
		Gradient = faceGradient,
		State = "idle",
		Mode = "Normal",
		Art = art,
		Scale = scale,
		Content = content,
		Icon = icon,
		Cost = cost,
		Bar = bar(content, 126, 5, 214, 100),
	}
	UiKit.wire(summon, function(mode)
		ui.Summon.Mode = mode
		paintSummon()
	end)
	summon.Activated:Connect(function()
		request("Summon")
	end)

	-- Above the bottom group: toast over the hint.
	local aboveBottom = SLOT_H * GROUP_K + 28 + 14
	ui.ToastFrame, ui.Toast = line(ui.Root, {
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(aboveBottom + 54)),
		Visible = false,
		ZIndex = 3,
	}, "", 26)

	-- Full-screen message (Loading / Failed / NotOwner); swallows input behind it. Outside the scaled root.
	ui.Message = make("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = NAVY,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 10,
	}, gui)
	ui.MessageText = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.7, 0.2),
		ZIndex = 11,
	}, ui.Message, 40)
end

-- One uniform scale for the whole HUD (same rule as the lobby HUD); EmulateSize honoured for captures.
local function rescale()
	local screen = UiKit.screenSize(gui)
	if screen.X <= 0 or screen.Y <= 0 then
		return
	end
	local s = math.min(screen.X / DESIGN.X, screen.Y / DESIGN.Y)
	if screen.Y < UiKit.PHONE_H then
		s = math.max(s, PHONE_FLOOR)
	end
	s = math.min(s, MAX_SCALE)
	if screen.Y >= UiKit.PHONE_H then
		s *= SettingsLogic.get("uiScale") / 100 -- Settings UI Scale: desktop only, like the lobby HUD
	end
	ui.Scale.Scale = s
	ui.Root.Size = UDim2.fromOffset(screen.X / s, screen.Y / s) -- the emulated screen when EmulateSize is set
	local bw, bx, bgap = HudLogic.bottomBox(screen.X, s, screen.Y < UiKit.PHONE_H, GROUP_K, BOTTOM_W)
	ui.Bottom.Size = UDim2.fromOffset(bw, SLOT_H)
	ui.Bottom.Position = UDim2.new(0.5, bx, 1, -bgap)
	local inset = GuiService.TopbarInset.Height -- the bar copies Roblox's own top bar: buttons 44 px tall, 12 px in from the edge
	local k = (if inset > 0 then inset else 58) / 58
	for row, y in { [ui.Inlet] = 34, [ui.SpeedRow] = 82 } do
		row.Scale.Scale = math.clamp(44 * k / (row.H * s), 0.3, 2)
		row.Frame.Position = UDim2.new(1, -12 * k / s, 0, y * k / s)
	end
	local choiceH = math.max(CONFIRM_BTN_H, math.ceil(46 / s))
	for _, choiceHit in { ui.ConfirmCancel, ui.ConfirmOk } do
		choiceHit.Size = UDim2.fromOffset(CONFIRM_BTN_W, choiceH)
	end
	Chrome.restroke(ui.Root, s * GROUP_K)
	if ui.Popup then
		ui.Popup:Close() -- its layout is in design px of the old scale
	end
	-- Phones: real-px minimums (text >= 13, dots >= 8, portraits >= 22) are met by growing the design size and dropping
	-- passed waves from the track, never by shrinking art.
	ui.NextWave.TextSize = math.max(26, math.ceil(13 / (s * GROUP_K)))
	trackKey = nil
end

local SURRENDER_PROMPTS = {
	Duel = RatingLogic.SURRENDER_PROMPT,
	Coop = "Surrender? Your team's run ends.",
	Solo = "Surrender this run?",
}
local surrendering = false -- a Surrender request is in flight or accepted: the button stays off until the match changes
local function closeConfirm()
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(ui.Confirm) then
		GuiService.SelectedObject = nil
	end
	ui.Confirm.Visible = false
end
local function openConfirm()
	if surrendering then
		return
	end
	ui.Confirm.Visible = true
	GuiService.SelectedObject = ui.ConfirmCancel -- default focus is the safe choice
end
local function paintSurrender()
	ui.Gear.Hit.Active = not surrendering
	ui.Gear.Image.ImageTransparency = if surrendering then 0.5 else 0
end

-- Rebuilds the wave track: the dots up to the next boss and its portrait frame at the end (see WaveTrackLogic.window).
local TRACK_DIM = Color3.fromRGB(96, 96, 108)
local TRACK_MAX_W = 700 -- design px (the Top group is 717 wide)
-- Boss variant per boss wave, remembered from the plan while that boss is still upcoming: once it spawns the server's
-- "next boss" moves on, and without this the frame would show the NEXT boss during the boss's own round.
local bossSeen: { [number]: string } = {}
local lastWaveSeen = 0
local function rememberBosses(snap)
	local wave = snap.Wave or 0
	if wave < lastWaveSeen then
		table.clear(bossSeen) -- a new match
	end
	lastWaveSeen = wave
	if type(snap.BossWave) == "number" and type(snap.BossVariant) == "string" then
		bossSeen[snap.BossWave] = snap.BossVariant
	end
	for _, e in if type(snap.BossPlan) == "table" then snap.BossPlan else {} do
		if type(e) == "table" and type(e.Wave) == "number" and type(e.Variant) == "string" then
			bossSeen[e.Wave] = e.Variant
		end
	end
end

local function buildTrack(snap)
	for _, c in ui.TrackBox:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local k = ui.Scale.Scale * GROUP_K
	-- Skull per wave kind, the same skull art in all three, sized regular < elite < boss. A boss wave also keeps its portrait.
	local dotSize = math.max(28, math.ceil(17 / k))
	local eliteSize = math.ceil(dotSize * 1.35)
	local portraitSize = math.max(46, math.ceil(27 / k))
	local bossSkull = math.ceil(portraitSize * 0.9)
	local bossH = portraitSize + math.ceil(bossSkull * 0.6) -- the boss skull sits above the portrait, overlapping its top edge
	local items = WaveTrackLogic.window(snap.Wave, snap.BossPlan)
	local function width(list)
		local w = 32 + TRACK_GAP * (#list - 1)
		for _, it in list do
			w += if it.Boss then portraitSize elseif it.Brute then eliteSize else dotSize
		end
		return w
	end
	while #items > 1 and width(items) > TRACK_MAX_W do -- drop passed waves first, then the far end
		table.remove(items, if items[1].Past then 1 else #items)
	end
	local function skull(parent, art: string, size: number, it)
		return make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = art,
			ScaleType = Enum.ScaleType.Fit,
			ImageColor3 = if it.Past then TRACK_DIM else WHITE,
			ImageTransparency = if it.Past then 0.35 else 0,
			Size = UDim2.fromOffset(size, size),
		}, parent)
	end
	for i, it in items do
		local cell
		if it.Boss then
			cell = make("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(portraitSize, bossH),
			}, ui.TrackBox)
			local frame = make("Frame", {
				BackgroundColor3 = Chrome.FieldFill,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.fromOffset(portraitSize, portraitSize),
				ZIndex = 2,
			}, cell)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, frame)
			local rim = make("UIStroke", {
				Color = if it.Current then CYAN else GOLD_TEXT,
				Thickness = 4,
			}, frame)
			rim:SetAttribute("Rim", rim.Thickness)
			local sk = skull(cell, Sprites.Wave.Boss, bossSkull, it)
			sk.AnchorPoint = Vector2.new(0.5, 0)
			sk.Position = UDim2.fromScale(0.5, 0)
			sk.ZIndex = 4
			local variant = it.Variant or bossSeen[it.Wave] or snap.BossVariant
			local info = Bosses.Info[variant]
			local world = Worlds.Info[snap.World or 1]
			local look = world and world.ById[world.BossLook[variant]]
			local portrait = (look and BossPortraits[look.Model]) or (info and BossPortraits[info.Portrait])
			local art = portrait and portrait.Image or ""
			if art ~= "" then
				local img = make("ImageLabel", {
					BackgroundTransparency = 1,
					Image = art,
					ImageRectOffset = portrait.Offset or Vector2.zero,
					ImageRectSize = portrait.RectSize or Vector2.zero,
					ScaleType = Enum.ScaleType.Crop,
					Size = UDim2.fromScale(1, 1),
					ZIndex = 3,
				}, frame)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, img)
			else
				-- No portrait art for this variant: a generic "?" in the HUD font.
				local q = make("TextLabel", {
					BackgroundTransparency = 1,
					Font = FONT,
					Text = "?",
					TextSize = math.floor(portraitSize * 0.6),
					TextColor3 = GOLD_TEXT,
					Size = UDim2.fromScale(1, 1),
					ZIndex = 3,
				}, frame)
				make("UIStroke", { Color = INK, Thickness = 2 }, q):SetAttribute("Rim", 2)
			end
		else
			local base = if it.Brute then eliteSize else dotSize
			local size = if it.Current then math.ceil(base * 1.2) else base
			cell = make("Frame", {
				BackgroundColor3 = Chrome.FieldFill,
				BackgroundTransparency = if it.Past then 0 else 0.3,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(size, size),
			}, ui.TrackBox)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, cell)
			local rim = make("UIStroke", {
				Color = if it.Current then CYAN elseif it.Past then TRACK_DIM else Chrome.PanelRim,
				Thickness = if it.Current then 3 else 2,
			}, cell)
			rim:SetAttribute("Rim", rim.Thickness)
			local sk = skull(cell, if it.Brute then Sprites.Wave.Elite else Sprites.Wave.Regular, size, it)
			sk.AnchorPoint, sk.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5) -- centred in the circle, not hung from its corner
			sk.Size = UDim2.fromScale(0.86, 0.86)
			sk.ZIndex = 2
		end
		cell.Name = "W" .. it.Wave
		cell.LayoutOrder = i
	end
	Chrome.restroke(ui.TrackBox, k)
end

local function updateCountdowns()
	local snap = NetClient.Last
	if not snap then
		return
	end
	local now = MatchClock.Now()
	local mult = MatchClock.Mult() -- the countdowns show real seconds: sim seconds left / speed
	local nextIn = snap.NextWaveAt and (snap.NextWaveAt - now) / mult
	local bossIn = snap.RoundEndsAt and (snap.RoundEndsAt - now) / mult -- Duel: the round timer, the boss comes when it runs out
	local showNext = nextIn ~= nil and nextIn > 0
	ui.NextWaveBox.Visible = snap.Phase == "Playing" and (showNext or (bossIn ~= nil and bossIn > 0))
	if ui.NextWaveBox.Visible then
		-- only format/write when the displayed second (or kind) changes
		local secs = math.ceil(if showNext then nextIn else bossIn)
		if secs ~= shownSecs or showNext ~= shownNext then
			shownSecs, shownNext = secs, showNext
			ui.NextWave.Text = (if showNext then "Next wave in %ds" else "Boss in %ds"):format(secs)
		end
	else
		shownSecs = nil
	end
	local mode = snap.Mode
	rememberBosses(snap)
	-- compare the fields directly: no per-frame string key
	if
		trackKey == nil
		or snap.Wave ~= trackWave
		or snap.BossWave ~= trackBossWave
		or snap.BossVariant ~= trackVariant
		or mode ~= trackMode
	then
		trackKey, trackWave, trackBossWave, trackVariant, trackMode =
			true, snap.Wave, snap.BossWave, snap.BossVariant, mode
		buildTrack(snap)
	end
	ui.TrackBox.Visible = snap.Phase == "Playing" and mode ~= "Duel" -- a Duel has a boss every round: nothing to track
end

local lastLives: number? -- own lives while Playing; a drop is a leak

local function flashVignette()
	for _, edge in vignette do
		edge.BackgroundTransparency = 0
		TweenService:Create(
			edge,
			TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = 1 }
		):Play()
	end
end

-- The wave number scrolls up into the next one (the old text leaves through the top, the new one comes from below).
local function rollWave(str: string)
	local old = ui.Wave.Text
	if old == str then
		return
	end
	local ghost = if old ~= "" and ui.Bar.Visible then ui.Wave:Clone() else nil
	setText(ui.Wave, str)
	if not ghost then
		return
	end
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	ghost.Parent = ui.WaveClip
	TweenService:Create(ghost, info, { Position = UDim2.fromScale(0.5, -0.5) }):Play()
	task.delay(0.35, function()
		ghost:Destroy()
	end)
	ui.Wave.Position = UDim2.fromScale(0.5, 1.5)
	TweenService:Create(ui.Wave, info, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
end

local function render(snap)
	local lives = if snap.Phase == "Playing" and type(snap.Lives) == "number" then snap.Lives else nil
	if lives and lastLives and lives < lastLives then
		UiSounds.Leak()
		flashVignette()
	end
	lastLives = lives
	if snap.Burn and not burnTold then
		showToast("Fire! Merge on the burning cell to put it out", 5)
	end
	burnTold = snap.Phase == "Playing" and (burnTold or snap.Burn ~= nil) -- once a run
	local phase = snap.Phase
	local message = MESSAGES[phase] -- start-up (profile + art) is the LoadingScreen, not a message
	ui.Message.Visible = message ~= nil
	ui.MessageText.Text = message or ""

	local vis = HudLogic.visibility(phase, snap.Wave, #(snap.Tiers or {}))
	ui.ToastFrame.Visible = ui.ToastFrame.Visible and vis.Bar -- match-only toasts: never over the Lobby's results card
	ui.Bar.Visible = vis.Bar
	ui.Inlet.Frame.Visible, ui.SpeedRow.Frame.Visible = vis.Bar, vis.Bar -- the lobby has its own bar
	rollWave(HudLogic.waveText(snap.Wave, snap.StageWaves))
	setText(ui.MP, HudLogic.mpText(snap.MP))
	setHearts(HudLogic.hearts(snap.Lives, snap.MaxLives))
	local duel = RatingLogic.hud(snap)
	ui.OpponentBox.Visible = vis.Bar and duel.Show
	local canSurrender = vis.Bar and snap.CanSurrender == true
	ui.Gear.Hit.Visible = canSurrender
	ui.WaitBox.Visible = snap.DuelWaiting == true -- 1v1 server, before the match: the opponent is still travelling or loading
	local speed = snap.Speed
	local showSpeed = vis.Bar and snap.Phase == "Playing" and type(speed) == "table"
	ui.Speed.Hit.Visible = showSpeed
	ui.Triple.Hit.Visible = showSpeed
	if showSpeed then
		ui.Speed.Icon.Image = if speed.Mine >= 2
			then SharedSprites.GameFastForward.Image
			else SharedSprites.GamePlay.Image
		ui.Speed.Label.Text = if speed.Mine >= 2 then "2x" else "1x"
		local function paint(button, rate: number, votes: number)
			local tint = if speed.Rate == rate then GOLD_TEXT else WHITE -- gold = running at this speed, white = not (yet)
			button.Label.TextColor3, button.Icon.ImageColor3 = tint, tint
			button.Votes.Visible = speed.Need > 1 and votes > 0
			setText(button.Votes, `{votes}/{speed.Need}`)
		end
		paint(ui.Speed, 2, speed.Votes)
		paint(ui.Triple, 3, speed.TripleVotes)
	end
	ui.BotTag.Visible = duel.Show and duel.IsBot
	if not canSurrender then
		surrendering = false -- the match ended or changed: re-arm for the next one
		closeConfirm()
	end
	paintSurrender()
	local gb = snap.GemBonus
	local gbShow = vis.Bar and type(gb) == "table" and type(gb.Total) == "number" and gb.Total > 0
	ui.GemBonus.Hit.Visible = gbShow
	if gbShow then
		ui.GemBonus.Pct.Text = `+{gb.Total}%`
		local lines = {}
		for _, src in gb.Sources do
			table.insert(lines, `{src.Name}: +{src.Pct}%`)
		end
		ui.GemBonus.Tip.Text = table.concat(lines, "\n")
		ui.GemBonus.Tip.Size = UDim2.fromOffset(300, 30 * #lines)
	else
		ui.GemBonus.Tip.Visible = false
	end
	if duel.Show then
		ui.Opponent.AutoLocalize = false -- a name is never translated
		ui.Opponent.Text = duel.Name
		setOppHearts(HudLogic.hearts(duel.Lives, snap.MaxLives))
		local name, tier = PlayLogic.rankAt(tonumber(snap.Opponent and snap.Opponent.DR) or 0)
		ui.OppRank.Image = RankSprites[name .. tier].Image
	end

	ui.SummonButton.Visible = vis.Summon
	ui.Summon.State = HudLogic.summonState(snap.SummonCost, snap.MP)
	setText(ui.Summon.Cost, HudLogic.summonCostText(snap.SummonCost))
	paintSummon()

	renderPowerUps(snap, vis.Slots)

	updateCountdowns()
end

function Hud.Start()
	build()
	ui.Popup = DiceStatsPopup.new(ui.Root, {
		scaleOf = function()
			return ui.Scale.Scale
		end,
		phone = function()
			return UiKit.screenSize(gui).Y < UiKit.PHONE_H
		end,
		iconOf = dieIcon,
		rarityColor = function(rarity)
			return Parts.RarityColor[rarity] or WHITE
		end,
	})
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	rescale()
	table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale))
	table.insert(connections, gui:GetAttributeChangedSignal("EmulateSize"):Connect(rescale))

	table.insert(
		connections,
		NetClient.State:Connect(function(snap)
			render(snap)
		end)
	)
	table.insert(
		connections,
		NetClient.Rejected:Connect(function(_, code)
			if TOASTS[code] then
				showToast(TOASTS[code])
			end
		end)
	)
	table.insert(
		connections,
		ui.Speed.Hit.Activated:Connect(function()
			local speed = NetClient.Last and NetClient.Last.Speed
			if speed then
				task.spawn(NetClient.Request, "SetSpeed", if speed.Mine == 2 then 1 else 2)
			end
		end)
	)
	table.insert(
		connections,
		ui.Triple.Hit.Activated:Connect(function()
			local speed, meta = NetClient.Last and NetClient.Last.Speed, NetClient.LastMeta
			if not speed or not meta then
				return
			end
			if meta.TripleSpeedOwned then
				task.spawn(NetClient.Request, "SetSpeed", if speed.Mine == 3 then 1 else 3)
			elseif meta.TripleSpeedOffer then -- the server learns of the purchase from PromptGamePassPurchaseFinished
				pcall(
					MarketplaceService.PromptGamePassPurchase,
					MarketplaceService,
					Players.LocalPlayer,
					meta.TripleSpeedOffer.PassId
				)
			end
		end)
	)
	table.insert(
		connections,
		ui.Gear.Hit.Activated:Connect(function()
			setText(
				ui.ConfirmPrompt,
				SURRENDER_PROMPTS[NetClient.Last and NetClient.Last.Mode] or SURRENDER_PROMPTS.Solo
			)
			openConfirm()
		end)
	)
	table.insert(connections, ui.ConfirmCancel.Activated:Connect(closeConfirm))
	table.insert(connections, ui.Confirm.Activated:Connect(closeConfirm))
	table.insert(
		connections,
		ui.ConfirmOk.Activated:Connect(function()
			if surrendering then
				return
			end
			surrendering = true
			closeConfirm()
			paintSurrender()
			task.spawn(function()
				local ok = NetClient.Request("Surrender")
				if not ok then
					surrendering = false -- refused (toasted): the button comes back
					paintSurrender()
				end
			end)
		end)
	)
	table.insert(connections, RunService.Heartbeat:Connect(updateCountdowns))
	table.insert(connections, RunService.Heartbeat:Connect(paintMoves))

	render(NetClient.Last or { Phase = "Loading" })
end

function Hud.Destroy()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if ui and ui.Popup then
		ui.Popup:Destroy()
	end
	if gui then
		gui:Destroy()
	end
end

return Hud
