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
local RaidHud = require(script.Parent.RaidHud)
local RaidAudio = require(script.Parent.Effects.RaidAudio)
local RatingLogic = require(script.Parent.RatingLogic)
local PlayLogic = require(script.Parent.Play.PlayLogic)
local SharedSprites = require(script.Parent.SharedSprites)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local Sprites = require(script.Parent.Sprites)
local StarArt = require(script.Parent.Roll.RollSprites).StarCommon -- white: a stage star, tinted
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
	NotCastable = "Merge this die higher first",
	Throttled = "Too fast, try again", -- client throttle is per remote, so a 2nd tap within its interval is dropped
}
local MESSAGES = {
	Failed = "Couldn't load your save. Rejoin to try again.",
	NotOwner = "This server is in use. Join another server.",
}

-- Layout (design px). Positions are the mockup's pixel-scanned boxes.
local MAX_SCALE = 1.5
local STATUS_W, STATUS_H = 726, 88 -- status plate (Assets/UI/game hud/v2/mockup.png)
local BOSS_W, BOSS_H = 800, 104 -- the raid boss plate under it
local SLOT_K = 158 / 140 -- die tile art (128x140) scaled uniformly
local SLOT_W, SLOT_H, SLOT_GAP = HudLogic.SLOT.W, HudLogic.SLOT.H, HudLogic.SLOT.Gap
local TRACK_GAP = 18 -- design px between wave dots
local SUMMON_W, SUMMON_H = HudLogic.SUMMON.W, HudLogic.SUMMON.H
local LIP = 9 -- design px: the darker underside of the Summon button
local SEND_H, SEND_BTN_W, SEND_BTN_H = 50, 74, 36 -- design px: the SKIP WAVE? card
local SEND_PHONE = 1.9 -- its scale on a phone: buttons a thumb can hit
local BOTTOM_W = 1152 -- design px: the bottom group (tiles + Summon) box
local GROUP_K = HudLogic.GROUP_K
local CONFIRM_W, CONFIRM_H, CONFIRM_BTN_W, CONFIRM_BTN_H = 600, 300, 250, 92
local PRESS_NUDGE = 3 -- sheet scale: the pressed row's text sits 3 px lower

local CYAN = Color3.fromRGB(80, 240, 244) -- sampled from the mockup MP text
local INK = Color3.fromRGB(14, 16, 30) -- text outline
local SALMON = Color3.fromRGB(255, 140, 130) -- insufficient MP text
local GOLD_TEXT = Color3.fromRGB(250, 215, 130)
local CALL_COLORS = { -- the raid's call-out ribbon, by HudLogic.fight Kind
	Dodge = Color3.fromRGB(255, 52, 56),
	Clash = Color3.fromRGB(178, 74, 255),
	Open = Color3.fromRGB(70, 214, 96),
	Tap = Color3.fromRGB(255, 176, 30),
	Task = Color3.fromRGB(40, 170, 255),
	Ban = Color3.fromRGB(255, 52, 56),
}
local TASK_TIPS = { -- the first time a raid boss sets his task
	Reels = "Drag dice onto the drums. The pips must match. Drop a die on another to swap them",
	Laws = "Obey every law. Break one and your best die loses a pip",
	Circuit = "He walks to your base! Link the two rods with dice to throw him back",
	Auras = "His lights settle on your dice. Merge a lit die to put its light out",
	Scales = "Move your dice until both sides carry enough pips",
	Charge = "He runs at one column! Stack your strongest dice in it to throw him back",
	Flood = "Put strong dice on the lamps before the water comes. Tainted dice deal half damage until you merge them",
	Twins = "Two linked stars want two dice with the same pips. Drag dice onto them",
	Herd = "His clay animals jump from die to die. Move or merge the die on the marked cell and they fall into the gap",
	Gates = "Each gate wants a strong die and keeps it until the last gate. Open them all and the last die comes back a pip stronger",
}

local Hud = {}

local connections = {}
local gui, ui
local sendK = 1 -- the SKIP WAVE? card's scale on this screen
local answeredWave: number? -- the wave whose SKIP WAVE? the player has answered: it asks again in the next one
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

local SUMMON_LOOK = { -- Face, Rim, Lip
	Idle = {
		ColorSequence.new(Color3.fromRGB(255, 214, 70), Color3.fromRGB(250, 148, 14)),
		Color3.fromRGB(255, 240, 160),
		Color3.fromRGB(168, 84, 6),
	},
	Dim = {
		ColorSequence.new(Color3.fromRGB(122, 116, 126), Color3.fromRGB(82, 77, 86)),
		Color3.fromRGB(160, 154, 164),
		Color3.fromRGB(46, 42, 50),
	},
}

local function paintSummon()
	local s = ui.Summon
	local insufficient = s.State == "insufficient"
	local mode = s.Mode
	UiKit.feel(s.Art, s.Scale, mode, true)
	-- greyed when it can't be afforded, still pressable (the server answers with a toast)
	local look = if insufficient then SUMMON_LOOK.Dim else SUMMON_LOOK.Idle
	s.Gradient.Color, s.Rim.Color, s.Lip.BackgroundColor3 = look[1], look[2], look[3]
	local down = if mode == "Pressed" then LIP - 2 else 0 -- the face sinks onto its lip
	s.Face.Position = UDim2.fromOffset(0, down)
	s.Content.Position = UDim2.fromOffset(0, down)
	s.Icon.ImageColor3 = if insufficient then Color3.fromRGB(200, 195, 205) else WHITE
	s.Cost.TextColor3 = if insufficient then SALMON else WHITE
	s.Crystal.ImageTransparency = if insufficient then 0.35 else 0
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
	local pitch = math.min(48, 156 / math.max(n, 1))
	local size = math.min(44, pitch - 2)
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
local movesTold = false -- this raid's dodge was explained
local tasksTold: { [string]: boolean } = {}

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
		Size = UDim2.fromOffset(STATUS_W, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, ui.Root)
	ui.Top = top
	make("UIScale", { Scale = GROUP_K }, top)
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 5),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, top)

	ui.Bar = make("ImageLabel", { -- lives on the left wing, wave or raid clock on the medallion, MP on the right wing
		Name = "StatusBar",
		BackgroundTransparency = 1,
		Image = Sprites.Hud.Status,
		Size = UDim2.fromOffset(STATUS_W, STATUS_H),
		LayoutOrder = 1,
	}, top)
	ui.WaveClip = make("Frame", { -- clips the old and new wave number while one rolls up into the other
		Name = "WaveClip",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(STATUS_W / 2, 44),
		Size = UDim2.fromOffset(200, 68),
	}, ui.Bar)
	ui.Wave = text(ui.WaveClip, { Position = UDim2.fromScale(0.5, 0.5) }, 52, 192)
	make("ImageLabel", {
		Name = "Crystal",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(507, 43),
		Size = UDim2.fromOffset(46, 46),
		Image = Sprites.Hud.MpCrystal,
		ScaleType = Enum.ScaleType.Fit,
	}, ui.Bar)
	ui.MP = text(ui.Bar, {
		Name = "MpText", -- MintHud and MpFlight find it by name and place
		Position = UDim2.fromOffset(590, 42),
		TextColor3 = CYAN,
	}, 38, 118)
	ui.Hearts = make("Frame", {
		Name = "Hearts",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(156, 43),
		Size = UDim2.fromOffset(160, 48),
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
	-- The stage's third star under the track: gold while it can still be won, dark once it is lost (HudLogic.starGoal).
	ui.GoalBox, ui.Goal = line(top, { Name = "StarGoal", LayoutOrder = 5, Visible = false }, "", 20)
	ui.Goal.LayoutOrder = 1
	ui.GoalStar = make("ImageLabel", {
		Name = "Star",
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = StarArt.Image,
		Size = UDim2.fromOffset(26, 26),
		ZIndex = 3,
	}, ui.GoalBox)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, ui.GoalBox)

	-- The raid's boss fight, in the wave track's place: portrait, name, his health with a notch where each phase begins, the break bar
	-- players' taps fill, and what to do now.
	ui.FightBox = make("Frame", {
		Name = "BossFight",
		BackgroundTransparency = 1,
		LayoutOrder = 4,
		Visible = false,
		Size = UDim2.fromOffset(BOSS_W, BOSS_H + 52),
	}, top)
	make("ImageLabel", {
		Name = "Plate",
		BackgroundTransparency = 1,
		Image = Sprites.Hud.Boss,
		Size = UDim2.fromOffset(BOSS_W, BOSS_H),
	}, ui.FightBox)
	ui.FightFace = make("ImageLabel", {
		Name = "Portrait",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(53, 52),
		Size = UDim2.fromOffset(82, 82),
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 2,
	}, ui.FightBox)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ui.FightFace)
	local function rounded(parent: Instance, props: { [string]: any }): Frame
		props.BorderSizePixel = 0
		local f = make("Frame", props, parent)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
		return f
	end
	local fightTrack = rounded(ui.FightBox, {
		Name = "Track",
		BackgroundColor3 = Color3.fromRGB(84, 12, 18),
		Position = UDim2.fromOffset(112, 48),
		Size = UDim2.fromOffset(570, 25),
		ZIndex = 2,
	})
	Chrome.stroke(fightTrack, INK, 2)
	ui.FightFill =
		rounded(fightTrack, { Name = "Fill", BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 122, 112)),
			ColorSequenceKeypoint.new(0.35, Color3.fromRGB(250, 48, 52)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(192, 14, 30)),
		}),
		Rotation = 90,
	}, ui.FightFill)
	ui.FightNotches =
		make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, fightTrack)
	ui.FightName = make("TextLabel", {
		Name = "BossName",
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 27,
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(112, 17),
		Size = UDim2.fromOffset(500, 28),
		ZIndex = 4,
	}, ui.FightBox)
	make("UIStroke", { Color = INK, Thickness = 2 }, ui.FightName):SetAttribute("Rim", 2)
	ui.FightLeft = text(ui.FightBox, { Position = UDim2.fromOffset(730, 60), ZIndex = 3 }, 32, 76)
	local breakTrack = rounded(ui.FightBox, {
		Name = "Break",
		BackgroundColor3 = Color3.fromRGB(66, 48, 10),
		Position = UDim2.fromOffset(116, 79),
		Size = UDim2.fromOffset(562, 9),
		Visible = require(game:GetService("ReplicatedStorage").Shared.TapConfig).On,
		ZIndex = 2,
	})
	Chrome.stroke(breakTrack, INK, 2)
	ui.FightBreak = rounded(breakTrack, {
		Name = "Fill",
		BackgroundColor3 = Color3.fromRGB(255, 210, 40),
		Size = UDim2.fromScale(0, 1),
		ZIndex = 3,
	})
	ui.FightCallBox = make("ImageLabel", {
		Name = "Call",
		BackgroundTransparency = 1,
		Visible = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, BOSS_H + 2),
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		Image = Sprites.Hud.Ribbon,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(56, 24, 344, 64),
		SliceScale = 0.52,
	}, ui.FightBox)
	make("UIPadding", { PaddingLeft = UDim.new(0, 34), PaddingRight = UDim.new(0, 34) }, ui.FightCallBox)
	ui.FightCall = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		Text = "",
		TextSize = 27,
		TextColor3 = WHITE,
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 2,
	}, ui.FightCallBox)
	make("UIStroke", { Color = INK, Thickness = 2 }, ui.FightCall):SetAttribute("Rim", 2)

	ui.Raid = RaidHud.new(ui.Root)

	-- Top right: the lobby's inlet bar (match speed, player list) with the flag in the gear's place: it opens the surrender
	-- confirm (Solo, Co-op and Duel). Same dark capsules and the same sizing rule as LobbyHud (Roblox's own top bar scale).
	local BAR_H, BAR_INK = 54, Color3.fromRGB(12, 12, 14)
	local inlet = make("Frame", {
		Name = "TopBar",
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
	}, inlet)
	local function capsule(name: string, order: number, width: number)
		local c = make("TextButton", {
			Name = name,
			BackgroundColor3 = BAR_INK,
			BackgroundTransparency = 0.12,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = order,
			Size = UDim2.fromOffset(width, BAR_H),
		}, inlet)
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

	-- Speed: one pill with a cell per rate. The lit cell is this player's vote, gold is the speed the match runs at; 3x needs the 3x
	-- Speed pass. With a partner the votes so far ("1/2") hang under a cell: a speed runs only once all agree (Co-op: a 2x vote also backs 3x).
	local CELL_W, PAD = 50, 4
	local cellH = BAR_H - 2 * PAD
	local pill = make("Frame", {
		Name = "SpeedPill",
		BackgroundColor3 = BAR_INK,
		BackgroundTransparency = 0.12,
		Visible = false,
		LayoutOrder = 1,
		Size = UDim2.fromOffset(3 * CELL_W + 2 * PAD, BAR_H),
	}, inlet)
	ui.Inlet = {
		Frame = inlet,
		Scale = make("UIScale", {}, inlet),
		H = BAR_H,
		W = pill.Size.X.Offset + 2 * (BAR_H + 10), -- all three: speed, player list, flag
	}
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
	ui.Speed = { Pill = pill, Cells = {} }
	for rate, name in { "Normal", "Speed", "TripleSpeed" } do -- "Speed" is the first-run hint's target
		local hit = make("TextButton", {
			Name = name,
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = `{rate}x`,
			Font = Enum.Font.GothamBlack,
			TextSize = 20,
			TextColor3 = WHITE,
			Position = UDim2.fromOffset(PAD + (rate - 1) * CELL_W, PAD),
			Size = UDim2.fromOffset(CELL_W, cellH),
		}, pill)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, hit)
		ui.Speed.Cells[rate] = {
			Hit = hit,
			Refresh = UiKit.wire(hit, function(mode)
				local lit = if hit:GetAttribute("Mine") then 0.24 else 0
				hit.BackgroundTransparency = 1
					- lit
					- (if mode == "Hover" then 0.1 elseif mode == "Pressed" then 0.18 else 0)
			end),
			Votes = text(
				hit,
				{ Position = UDim2.new(0.5, 0, 1, 18), Text = "", Visible = false, TextColor3 = GOLD_TEXT },
				22,
				CELL_W
			),
		}
	end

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
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Visible = false, -- sized by rescale(): one row, or the phone's stack
	}, ui.Bottom)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Wraps = true,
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
	local function plate(name: string, z: number, props: { [string]: any })
		props.Name, props.ZIndex, props.BorderSizePixel = name, z, 0
		local f = make("Frame", props, art)
		make("UICorner", { CornerRadius = UDim.new(0, 26) }, f)
		return f
	end
	local lip = plate("Lip", 1, { Position = UDim2.fromOffset(0, LIP), Size = UDim2.new(1, 0, 1, -LIP) })
	Chrome.stroke(lip, INK, 4)
	local face = plate("Face", 2, { BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 1, -LIP) })
	local faceGradient = make("UIGradient", { Color = SUMMON_LOOK.Idle[1], Rotation = 90 }, face)
	local rim = make("Frame", { -- a light line just inside the edge
		Name = "Rim",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(1, -6, 1, -6),
		ZIndex = 3,
	}, face)
	make("UICorner", { CornerRadius = UDim.new(0, 23) }, rim)
	local rimStroke = Chrome.stroke(rim, SUMMON_LOOK.Idle[2], 3)
	local content =
		make("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, art)
	local icon = make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(72, 64),
		Size = UDim2.fromOffset(112, 112),
		Image = Sprites.Icon.Roll,
		ScaleType = Enum.ScaleType.Fit,
	}, content)
	text(content, { Position = UDim2.fromOffset(230, 40), Text = HudLogic.SUMMON_TEXT }, 48, 200)
	local pill = make("Frame", { -- the cost
		BackgroundColor3 = Chrome.Fill.Bottom,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(230, 91),
		Size = UDim2.fromOffset(168, 44),
	}, content)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
	local crystal = make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(180, 91),
		Size = UDim2.fromOffset(36, 36),
		Image = Sprites.Hud.MpCrystal,
		ScaleType = Enum.ScaleType.Fit,
	}, content)
	local cost = text(content, { Position = UDim2.fromOffset(246, 90) }, 36, 100)
	for _, d in content:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 6
		end
	end
	ui.Summon = {
		Gradient = faceGradient,
		Face = face,
		Rim = rimStroke,
		Lip = lip,
		Crystal = crystal,
		State = "idle",
		Mode = "Normal",
		Art = art,
		Scale = scale,
		Content = content,
		Icon = icon,
		Cost = cost,
	}
	UiKit.wire(summon, function(mode)
		ui.Summon.Mode = mode
		paintSummon()
	end)
	summon.Activated:Connect(function()
		request("Summon")
	end)

	-- SKIP WAVE?: one small row under the wave track that asks once per wave while the server allows it (snapshot.Send).
	ui.SendAsk = Chrome.panel(ui.Top, {
		Name = "SendAsk",
		LayoutOrder = 6,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, SEND_H),
		Active = true, -- a tap beside the buttons must not reach the board
		Visible = false,
		Radius = 16,
	})
	ui.SendScale = make("UIScale", {}, ui.SendAsk)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 7) }, ui.SendAsk)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, ui.SendAsk)
	local function askText(name: string, order: number)
		return Parts.text(ui.SendAsk, {
			Name = name,
			LayoutOrder = order,
			TextSize = 24,
			TextTruncate = Enum.TextTruncate.None,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, SEND_BTN_H),
		})
	end
	ui.SendText = askText("Question", 1)
	make("ImageLabel", {
		Name = "Crystal",
		LayoutOrder = 2,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(22, 22),
		Image = Sprites.Hud.MpCrystal,
		ScaleType = Enum.ScaleType.Fit,
	}, ui.SendAsk)
	ui.SendPay = askText("Pay", 3)
	local function answer(name: string, style: string, order: number, onPress: () -> ())
		local b = Parts.button(ui.SendAsk, {
			Name = name,
			Style = style,
			Label = string.upper(name),
			TextSize = 22,
			Size = UDim2.fromOffset(SEND_BTN_W, SEND_BTN_H),
			Order = order,
		})
		b.Activated:Connect(function()
			if b:GetAttribute("Enabled") ~= false then
				answeredWave = NetClient.Last and NetClient.Last.Wave
				ui.SendAsk.Visible = false
				onPress()
			end
		end)
		return b
	end
	-- SPECTATING <name>, in the same place: an admin looks on at somebody's match (snapshot.Watching).
	ui.Watch = Chrome.panel(ui.Top, {
		Name = "Watch",
		LayoutOrder = 6,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, SEND_H),
		Active = true,
		Visible = false,
		Radius = 16,
	})
	ui.WatchScale = make("UIScale", {}, ui.Watch)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 7) }, ui.Watch)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, ui.Watch)
	ui.WatchText = Parts.text(ui.Watch, {
		Name = "Who",
		LayoutOrder = 1,
		TextSize = 24,
		TextTruncate = Enum.TextTruncate.None,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, SEND_BTN_H),
		AutoLocalize = false, -- a player's name is in it
	})
	Parts.button(ui.Watch, {
		Name = "Stop",
		Style = "Red",
		Label = "STOP",
		TextSize = 22,
		Size = UDim2.fromOffset(SEND_BTN_W + 16, SEND_BTN_H),
		Order = 2,
	}).Activated
		:Connect(function()
			task.spawn(NetClient.Request, "Spectate", 0)
		end)

	ui.SendNo = answer("No", "Red", 5, function() end)
	ui.SendYes = answer("Yes", "Green", 4, function()
		request("SendWave")
	end)

	ui.ToastFrame, ui.Toast = line(ui.Root, {
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 1),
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
	local phone = HudLogic.isPhone(screen.Y)
	local s = math.min(HudLogic.scale(screen.X, screen.Y), MAX_SCALE)
	if not phone then
		s *= SettingsLogic.get("uiScale") / 100 -- Settings UI Scale: desktop only, like the lobby HUD
	end
	ui.Scale.Scale = s
	ui.Root.Size = UDim2.fromOffset(screen.X / s, screen.Y / s) -- the emulated screen when EmulateSize is set
	local bw, bx, bgap = HudLogic.bottomBox(screen.X, s, phone, GROUP_K, BOTTOM_W)
	ui.Bottom.Size = UDim2.fromOffset(bw, SLOT_H)
	ui.Bottom.Position = UDim2.new(0.5, bx, 1, -bgap)
	local slotsW, slotsH = HudLogic.slotsSize(if phone then HudLogic.PHONE_COLS else 5)
	ui.Slots.Size = UDim2.fromOffset(slotsW + 1, slotsH) -- + 1: rounding must not wrap the last column
	-- phones: the bottom middle is free, and any higher these would cover the board
	ui.ToastFrame.Position = UDim2.new(0.5, 0, 1, if phone then -14 else -(SLOT_H * GROUP_K + 28 + 14 + 54))
	ui.NextWaveBox.Position = UDim2.new(0.5, 12, 1, if phone then -58 else -(SLOT_H * GROUP_K + 28 + 6))
	-- phones: in the empty place beside the fifth tile
	ui.GemBonus.Hit.Position = UDim2.new(0, if phone then 24 + (SLOT_W + SLOT_GAP) * GROUP_K else 12, 1, -12)
	ui.GemBonus.Tip.Position = UDim2.new(0, 12, 1, if phone then -(slotsH * GROUP_K + 24) else -82)
	sendK = if phone then SEND_PHONE else 1
	ui.SendScale.Scale, ui.WatchScale.Scale = sendK, sendK
	ui.Raid:Place(phone)
	local inset = GuiService.TopbarInset.Height -- the bar copies Roblox's own top bar: buttons 44 px tall, 12 px in from the edge
	local k = (if inset > 0 then inset else 58) / 58
	local room = screen.X / 2 - STATUS_W * GROUP_K * s / 2 - 12 * k - 8 -- small phones: the bar shrinks to stay clear of the status plate
	ui.Inlet.Scale.Scale = math.clamp(math.min(44 * k / ui.Inlet.H, room / ui.Inlet.W) / s, 0.3, 2)
	ui.Inlet.Frame.Position = UDim2.new(1, -12 * k / s, 0, 34 * k / s)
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
			ui.NextWave.Text = (if snap.CanMove
				then "The boss wakes in %ds"
				elseif showNext then "Next wave in %ds"
				else "Boss in %ds"):format(secs)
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
	ui.TrackBox.Visible = snap.Phase == "Playing" and mode ~= "Duel" and not snap.CanMove -- a Duel has a boss every round: nothing to track
	local fight = snap.Phase == "Playing" and snap.Fight or nil
	ui.FightBox.Visible = fight ~= nil
	if fight then
		local info = HudLogic.fight(fight, now, mult)
		if ui.Wave.Text ~= info.Clock then
			setText(ui.Wave, info.Clock)
		end
		if ui.FightCall.Text ~= (info.Text or "") then
			ui.FightCall.Text = info.Text or ""
			ui.FightCallBox.Visible = info.Text ~= nil
			ui.FightCallBox.ImageColor3 = CALL_COLORS[info.Kind] or WHITE
		end
		ui.Raid:Tick(now, mult)
		RaidAudio.Tick(now, mult)
	end
end

-- The raid boss plate: who he is, his health and the break bar.
local function paintFight(fight)
	local variant = fight.Boss or "HexEmperor"
	if ui.FightBoss ~= variant then
		ui.FightBoss = variant
		local info = Bosses.Info[variant]
		local art = info and BossPortraits[info.Portrait]
		ui.FightFace.Image = if art then art.Image else ""
		ui.FightName.Text = string.upper(if info then info.Name else variant)
		ui.FightNotches:ClearAllChildren()
		for _, x in fight.Notches or {} do
			make("Frame", {
				BackgroundColor3 = WHITE,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(x, 0),
				Size = UDim2.new(0, 4, 1, 0),
				ZIndex = 4,
			}, ui.FightNotches)
		end
	end
	setText(ui.FightLeft, `{math.ceil(fight.Left * 100)}%`)
	TweenService:Create(ui.FightFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(fight.Left, 1) }):Play()
	ui.FightBreak.Size = UDim2.fromScale(math.clamp(fight.Break or 0, 0, 1), 1)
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
	local moves = snap.Phase == "Playing" and snap.CanMove == true
	if moves and not movesTold then
		showToast(
			if snap.CanSwap
				then "Drag a die to any cell. Drop it on another die to swap them"
				else "Drag a die to an empty cell to dodge the red cuts",
			7
		)
	end
	local task = moves and snap.Fight and snap.Fight.Play
	if task and not tasksTold[task.Kind] then
		showToast(TASK_TIPS[task.Kind], 8)
		tasksTold[task.Kind] = true
	elseif not moves then
		table.clear(tasksTold)
	end
	movesTold = moves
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
	ui.Inlet.Frame.Visible = vis.Bar -- the lobby has its own bar
	if snap.CanMove then -- the raid: no waves, updateCountdowns writes his clock here
		if not snap.Fight then
			setText(ui.Wave, string.upper(Worlds.RunName(snap.Map) or "Raid"))
		end
	else
		rollWave(HudLogic.waveText(snap.Wave, snap.StageWaves))
	end
	if snap.Fight and vis.Bar then
		paintFight(snap.Fight)
	end
	local raid = vis.Bar and snap.Fight or nil
	ui.Raid:Sync(raid and raid.Score, raid and raid.Travel)
	setText(ui.MP, HudLogic.mpText(snap.MP))
	setHearts(HudLogic.hearts(snap.Lives, snap.MaxLives))
	local goal = if vis.Bar then HudLogic.starGoal(snap) else nil
	ui.GoalBox.Visible = goal ~= nil
	if goal then
		ui.Goal.Text = goal.Text -- a `line` sizes itself
		ui.Goal.TextColor3 = if goal.Lost then TRACK_DIM else WHITE
		ui.GoalStar.ImageColor3 = if goal.Lit then GOLD_TEXT else TRACK_DIM
	end
	local duel = RatingLogic.hud(snap)
	ui.OpponentBox.Visible = vis.Bar and duel.Show
	local canSurrender = vis.Bar and snap.CanSurrender == true
	ui.Gear.Hit.Visible = canSurrender
	ui.WaitBox.Visible = snap.DuelWaiting == true -- 1v1 server, before the match: the opponent is still travelling or loading
	local speed = snap.Speed
	ui.Watch.Visible = vis.Bar and snap.Watching ~= nil
	if snap.Watching then
		ui.WatchText.Text = "SPECTATING " .. snap.Watching
	end
	local showSpeed = vis.Bar and not snap.Watching and snap.Phase == "Playing" and type(speed) == "table"
	ui.Speed.Pill.Visible = showSpeed
	if showSpeed then
		for rate, cell in ui.Speed.Cells do
			local votes = if rate == 2 then speed.Votes elseif rate == 3 then speed.TripleVotes else 0
			cell.Hit.TextColor3 = if speed.Rate == rate then GOLD_TEXT else WHITE
			cell.Hit:SetAttribute("Mine", speed.Mine == rate)
			cell.Refresh()
			cell.Votes.Visible = speed.Need > 1 and votes > 0
			setText(cell.Votes, `{votes}/{speed.Need}`)
		end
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

	ui.SummonButton.Visible = vis.Summon and not snap.Watching
	ui.Summon.State = HudLogic.summonState(snap.SummonCost, snap.MP)
	setText(ui.Summon.Cost, HudLogic.summonCostText(snap.SummonCost))
	paintSummon()
	if answeredWave ~= snap.Wave then
		answeredWave = nil
	end
	local send = if vis.Summon then snap.Send else nil
	local ask = HudLogic.sendAsk(send, snap.Wave, answeredWave)
	if ask then
		ui.SendText.Text = ask
		ui.SendPay.Text = "+" .. send.Mp
		for _, b in { ui.SendNo, ui.SendYes } do
			Parts.setButton(b, { Enabled = not send.Mine })
		end
		if not ui.SendAsk.Visible and not SettingsLogic.get("reducedMotion") then
			ui.SendScale.Scale = sendK * 0.7
			TweenService:Create(ui.SendScale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = sendK }):Play()
		end
	end
	ui.SendAsk.Visible = ask ~= nil

	renderPowerUps(snap, vis.Slots)

	updateCountdowns()
end

function Hud.Start()
	build()
	ui.Popup = DiceStatsPopup.new(ui.Root, {
		scaleOf = function()
			return ui.Scale.Scale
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
		NetClient.Rejected:Connect(function(name, code)
			if TOASTS[code] and name ~= "Tap" then -- a tap that came too early or too late needs no words
				showToast(TOASTS[code])
			end
		end)
	)
	for rate, cell in ui.Speed.Cells do
		table.insert(
			connections,
			cell.Hit.Activated:Connect(function()
				local speed, meta = NetClient.Last and NetClient.Last.Speed, NetClient.LastMeta
				if not speed or not meta or speed.Mine == rate then
					return
				end
				if rate < 3 or meta.TripleSpeedOwned then
					task.spawn(NetClient.Request, "SetSpeed", rate)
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
	end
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
