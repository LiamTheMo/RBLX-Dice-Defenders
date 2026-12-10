-- Lobby HUD (Assets/UI/new/lobby hud/mockup.png): Lv. pill + XP bar, gear, tile grid, coin / gem pills and the 5 deck slots,
-- laid out in design px (1672x941) under one UIScale (no Init/Start). Menu open: the coin / gem row and the slots move down and the slots shrink.
-- LobbyHud.build(parent, { open = (panel, tab?) -> (), toast = (text) -> () }) -> hud; hud:SetGold(n), hud:SetGems(n), hud:SetXp(level, into, need),
-- hud:SetDeck(ids), hud:SetBagMode(on, menu), hud:GetBagInsets().

local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LevelUpFx = require(script.Parent.LevelUpFx)
local Scroller = require(script.Parent.Scroller)
local Sprites = require(script.Parent.Sprites)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local UiKit = require(script.Parent.UiKit)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local RarityCell = require(script.Parent.RarityCell)
local Parts = require(script.Parent.Bag.Parts) -- RarityColor: the Bag's rarity palette

local make = UiKit.make
local FONT = Enum.Font.FredokaOne
local WHITE = UiKit.WHITE
local STROKE = Color3.fromRGB(9, 14, 24) -- near-black outline on all HUD text
local DESIGN = Vector2.new(1672, 941)

-- Sampled from the mockup: dark translucent pills, navy XP track, purple fill.
local PILL = Color3.fromRGB(36, 35, 42)

-- Measured on the mockup (design px). Tiles: export px x 0.389 (80 x 84 on screen), never upscaled past native.
local TILE_K = 0.389
local NATIVE = { -- export size per HUD sprite (manifest.json)
	Shop = { 206, 215 },
	Roll = { 202, 215 },
	Bag = { 201, 214 },
	Play = { 201, 215 },
	Codes = { 201, 215 },
	Daily = { 203, 216 },
	Quests = { 203, 216 },
	Gear = { 166, 162 },
	Plus = { 187, 187 },
	Slot = { 244, 249 },
	SlotGlow = { 251, 255 },
}
local GRID = { { "Shop", "Roll" }, { "Bag", "Play" }, { "Codes", "Daily" } }
local GRID_X, GRID_PITCH, GRID_Y = 75, 95, 385 -- first tile centre x / y (y at 941 tall), pitch both ways
local QUESTS_POS = { 1595, 491.5 } -- centre x, y (y at 941 tall)
local GEAR_RIGHT, GEAR_Y = 64.5, 51 -- gear centre: from the right edge / the top
local HIT = 95 -- touch box of every tile (>= 44 real px down to the 0.5 phone floor)

-- Closed / menu open: coin row centre and slot centre as distance above the bottom edge, slot width, slot pitch.
-- Closed uses the menu-open look too, so the bottom row never shifts when a menu opens.
local OPEN = { row = 182, deck = 84, slot = 100, pitch = 116 } -- 26 px higher than the old look: the XP bar runs along the bottom edge
local CLOSED = OPEN
-- The Shell window (1112x666) sits at y 86..752 at 941 tall: its region ends 103 design px above the bottom.
local WINDOW_BOTTOM_GAP, WINDOW_LEFT = 103, 274
local XP_W, XP_H, XP_GAP = 500, 12, 8 -- about the hotbar width; thin, as in the reference -- the XP bar along the bottom edge (design px): width, height, gap under it

local LobbyHud = {}
LobbyHud.__index = LobbyHud

-- 2450 -> "2,450"; from 10,000,000 up 12.3M / 1.2B (decimal drops when 0, rounded down).
local function formatGold(value: number?): string
	local n = math.max(0, math.floor(value or 0))
	if n < 1e7 then
		return (tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
	end
	local div, suffix = 1e6, "M"
	if n >= 1e9 then
		div, suffix = 1e9, "B"
	end
	local tenths = math.floor(n / div * 10) / 10
	return (if tenths >= 100 or tenths % 1 == 0 then ("%d"):format(tenths) else ("%.1f"):format(tenths)) .. suffix
end

local function text(props, parent)
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or WHITE
	local stroke = props.StrokeColor or STROKE
	props.StrokeColor = nil
	local l = make("TextLabel", props, parent)
	make("UIStroke", { Color = stroke, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, l)
	return l
end

local function corner(inst, radius)
	make("UICorner", { CornerRadius = radius }, inst)
end

local function size(name: string, k: number): UDim2
	local n = NATIVE[name]
	return UDim2.fromOffset(n[1] * k, n[2] * k)
end

-- Tile / gear button: a transparent hit box with the whole art inside. Normal, hover (scale), pressed (scale + dim), disabled (grey).
local function artButton(parent, o)
	local btn = make("ImageButton", {
		Name = o.Name,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = o.Position,
		Size = UDim2.fromOffset(o.Hit, o.Hit),
		ZIndex = 2,
	}, parent)
	local art = make("ImageLabel", {
		Name = "Art",
		BackgroundTransparency = 1,
		Image = Sprites.Hud[o.Name],
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size(o.Name, o.K),
		ZIndex = 3,
	}, btn)
	local scale = make("UIScale", {}, art)
	UiKit.wire(btn, function(state)
		UiKit.feel(art, scale, state, btn.Interactable)
	end)
	btn.Activated:Connect(o.OnClick)
	return btn
end

-- Coin / gem box: icon over a dark pill that starts at the icon's centre; the pill grows with the number.
-- palette = { top, bottom, glow }: the number is a vertical gradient with a faint glow of the same hue (no background frame).
local function counter(parent, order, name, icon, iconSize: Vector2, palette)
	local box = make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		LayoutOrder = order,
		ZIndex = 2,
	}, parent)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, -iconSize.X / 2),
	}, box)
	make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = icon,
		ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromOffset(iconSize.X, iconSize.Y),
		LayoutOrder = 1,
		ZIndex = 4,
	}, box)
	local pill = make("Frame", {
		Name = "Pill",
		BackgroundColor3 = PILL,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 32),
		LayoutOrder = 2,
		ZIndex = 3,
	}, box)
	corner(pill, UDim.new(0.5, 0))
	make("UIPadding", { PaddingLeft = UDim.new(0, iconSize.X / 2 + 12), PaddingRight = UDim.new(0, 16) }, pill)
	local pad = iconSize.X / 2 + 12
	local function halo(label: string, col: Color3, tr: number, pos: UDim2, dim: UDim2, z: number) -- soft glow image (RarityCell.glow's art)
		local g = RarityCell.glow(pill, col, 0, z)
		g.Name, g.ImageTransparency, g.AnchorPoint, g.Position, g.Size = label, tr, Vector2.new(0.5, 0.5), pos, dim
	end
	halo(
		"IconGlow",
		palette[3],
		0.35,
		UDim2.new(0, -pad, 0.5, 0),
		UDim2.fromOffset(iconSize.X + 30, iconSize.Y + 30),
		3
	) -- the icon's colour
	halo("TextGlow", Color3.new(0, 0, 0), 0.3, UDim2.fromScale(0.5, 0.5), UDim2.new(1, 34, 0, 52), 4) -- black, for contrast behind the number
	local value = text({
		Name = "Value",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 32),
		TextSize = 25, -- FredokaOne renders ~0.7 of its nominal size
		ZIndex = 5,
	}, pill)
	make("UIGradient", { Color = ColorSequence.new(palette[1], palette[2]), Rotation = 90 }, value)
	make(
		"UIStroke",
		{ Color = palette[3], Thickness = 5, Transparency = 0.72, LineJoinMode = Enum.LineJoinMode.Round },
		value
	) -- the glow
	local reach = iconSize.X / 2 + 12 -- the line starts under the icon and runs to the end of the number
	local line = make("Frame", { -- thin underline in the number's colours, fading out to the right (reference)
		Name = "Underline",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Position = UDim2.new(0, -reach, 1, 5),
		Size = UDim2.new(1, reach, 0, 3),
		ZIndex = 4,
	}, value)
	corner(line, UDim.new(0.5, 0))
	make("UIGradient", {
		Color = ColorSequence.new(palette[3], palette[2]),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.6, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, line)
	return value
end

function LobbyHud.build(parent, cb)
	local self = setmetatable({}, LobbyHud)
	local open = cb.open

	local hud = make("Frame", { Name = "Hud", BackgroundTransparency = 1 }, parent)
	self.Hud = hud
	local uiScale = make("UIScale", {}, hud)
	self.UiScale = uiScale
	local function rescale()
		local screen = UiKit.screenSize(parent)
		if screen.X <= 0 or screen.Y <= 0 then
			return
		end
		local s = math.min(screen.X / DESIGN.X, screen.Y / DESIGN.Y)
		-- Phone floor: tiles stay ~40 px, the regions still clear each other down to 568x276.
		if screen.Y < UiKit.PHONE_H then
			s = math.max(s, 0.5)
		end
		s = math.min(s, 1.5)
		-- Settings UI Scale: desktop only, phones are already at the touch-size floor (same rule as Shell).
		if screen.Y >= UiKit.PHONE_H then
			s *= SettingsLogic.get("uiScale") / 100
		end
		uiScale.Scale = s
		hud.Size = UDim2.fromScale(1 / s, 1 / s)
		if self.BagOn then
			self:SetBagMode(true, self.BagMenu) -- re-apply the phone rule after a resize/rotation
		end
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	parent:GetAttributeChangedSignal("EmulateSize"):Connect(rescale)
	-- Registered before any menu Shell, so the insets they read are already rescaled.
	hud.Destroying:Connect(SettingsLogic.onChanged(function(id)
		if id == "uiScale" then
			rescale()
		end
	end))
	rescale()

	-- Left grid: six tiles at the mockup's pitch, centred on the same line as QUESTS.
	local grid = make("Frame", {
		Name = "LeftGrid",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, GRID_Y - DESIGN.Y / 2 + GRID_PITCH),
		Size = UDim2.fromOffset(2 * GRID_X + GRID_PITCH, 0),
	}, hud)
	self.LeftGrid = grid
	local buttons = {}
	for r, rowNames in GRID do
		for c, name in rowNames do
			buttons[name] = artButton(grid, {
				Name = name,
				K = TILE_K,
				Hit = HIT,
				Radius = 18,
				Position = UDim2.fromOffset(GRID_X + (c - 1) * GRID_PITCH, (r - 2) * GRID_PITCH),
				OnClick = function()
					open(name)
				end,
			})
		end
	end
	local quests = artButton(hud, {
		Name = "Quests",
		K = TILE_K,
		Hit = HIT,
		Radius = 18,
		Position = UDim2.new(1, QUESTS_POS[1] - DESIGN.X, 0.5, QUESTS_POS[2] - DESIGN.Y / 2),
		OnClick = function()
			open("Quests")
		end,
	})
	local gear = artButton(hud, {
		Name = "Gear",
		K = 52 / NATIVE.Gear[1], -- 52 x 51 on screen
		Hit = 88,
		Radius = 12,
		Position = UDim2.new(1, -GEAR_RIGHT, 0, GEAR_Y),
		OnClick = function()
			open("Settings")
		end,
	})
	buttons.Quests, buttons.Settings = quests, gear
	-- Starter Pack promo under the Quests tile: a gold pill that opens the Shop's Featured tab while the pack is unbought
	-- (SetStarterOffer shows it; Lobby decides when).
	local promo = make("TextButton", {
		Name = "StarterPromo",
		BackgroundColor3 = Color3.fromRGB(255, 196, 40),
		AutoButtonColor = false,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, QUESTS_POS[1] - DESIGN.X, 0.5, QUESTS_POS[2] - DESIGN.Y / 2 + 118),
		Size = UDim2.fromOffset(150, 64),
		Visible = false,
	}, hud)
	corner(promo, UDim.new(0, 14))
	make("UIStroke", { Color = Color3.fromRGB(120, 60, 10), Thickness = 3 }, promo)
	make("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(255, 226, 90), Color3.fromRGB(255, 150, 30)),
		Rotation = 90,
	}, promo)
	text({
		Text = "STARTER PACK",
		TextSize = 22,
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.new(1, 0, 0, 26),
		ZIndex = 3,
	}, promo)
	text({
		Text = "10K GEMS +",
		TextSize = 19,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		Position = UDim2.fromOffset(0, 33),
		Size = UDim2.new(1, 0, 0, 24),
		ZIndex = 3,
	}, promo)
	promo.Activated:Connect(function()
		open("Shop")
	end)
	self.StarterPromo = promo
	self.Buttons, self.Gear, self.Quests = buttons, gear, quests
	-- Red count of finished quests on the Quests tile's top left corner (hidden at 0); a child of the hit box, so hover scale skips it.
	local badge = make("Frame", {
		Name = "Badge",
		BackgroundColor3 = Color3.fromRGB(226, 36, 36),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.fromOffset(30, 30),
		Visible = false,
		ZIndex = 6,
	}, quests)
	corner(badge, UDim.new(0.5, 0))
	make("UIStroke", { Color = Color3.fromRGB(140, 14, 14), Thickness = 2 }, badge)
	self.QuestBadge = badge
	self.QuestBadgeLabel = text({ Size = UDim2.fromScale(1, 1), Text = "", TextSize = 20, ZIndex = 7 }, badge)

	-- XP bar along the bottom edge (below the hotbar): a dark rounded track, an orange fill and "Lvl N (into/need XP)" centred.
	-- One hit box opens Profile. XpBar is also where XP reward icons fly to.
	local xp = make("TextButton", {
		Name = "XpBar",
		BackgroundColor3 = Color3.fromRGB(28, 28, 32),
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -XP_GAP),
		Size = UDim2.fromOffset(XP_W, XP_H),
		ZIndex = 2,
	}, hud)
	corner(xp, UDim.new(0.5, 0))
	make(
		"UIStroke",
		{ Color = Color3.fromRGB(8, 8, 10), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		xp
	) -- the thick black outline
	xp.Activated:Connect(function()
		open("Profile")
	end)
	self.XpBar = xp
	-- The fill is a pill with a round right end; below one cap's width it stays a circle instead of squashing.
	self.XpFill = make("Frame", {
		Name = "Fill",
		BackgroundColor3 = Color3.new(1, 1, 1), -- the gradient below carries the colour
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		Visible = false,
		ZIndex = 3,
	}, xp)
	corner(self.XpFill, UDim.new(0.5, 0))
	make("UISizeConstraint", { MinSize = Vector2.new(XP_H, 0) }, self.XpFill)
	make("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(255, 226, 90), Color3.fromRGB(255, 130, 20)),
		Rotation = 90,
	}, self.XpFill)
	for i = 1, 3 do -- the segment dividers
		make("Frame", {
			Name = "Tick",
			BackgroundColor3 = Color3.fromRGB(8, 8, 10),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(i / 4, 0),
			Size = UDim2.new(0, 2, 1, 0),
			ZIndex = 4,
		}, xp)
	end
	self.XpLabel = text({
		Name = "XpLabel",
		Text = "LVL \u{2014}",
		TextSize = 26, -- bigger than the bar: the text overflows it, outlined (reference)
		Size = UDim2.fromScale(1, 1),
		ZIndex = 6,
	}, xp)
	self.XpFraction = 0 -- until the first Meta (SetXp): 0 fill (hidden)

	-- Coin / gem row (bottom centre): one hit box opens Profile.
	local currencies = make("TextButton", {
		Name = "Currencies",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 88),
		ZIndex = 1,
	}, hud)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 51),
	}, currencies)
	currencies.Activated:Connect(function()
		open("Profile")
	end)
	self.Currencies = currencies
	self.GoldLabel = counter(currencies, 1, "Gold", Sprites.Coin, Vector2.new(42, 43), {
		Color3.fromRGB(255, 244, 140),
		Color3.fromRGB(255, 170, 30),
		Color3.fromRGB(255, 190, 60),
	})
	self.GemLabel = counter(currencies, 2, "Gems", Sprites.Gem, Vector2.new(42, 41), {
		Color3.fromRGB(206, 150, 255),
		Color3.fromRGB(150, 70, 235),
		Color3.fromRGB(176, 100, 255),
	})
	self.GemLabel.Text = "\u{2014}" -- until the first Meta (SetGems)
	self.CrystalLabel = counter(currencies, 3, "TraitCrystals", Sprites.TraitCrystal, Vector2.new(44, 44), {
		Color3.fromRGB(190, 245, 255),
		Color3.fromRGB(40, 170, 235),
		Color3.fromRGB(90, 210, 255),
	})
	self.CrystalLabel.Text = "\u{2014}" -- until the first Meta (SetTraitCrystals)
	-- Gem bonus tag (Premium / VIP): "+N%" on the pill's top right, hidden until Meta says there is one (SetGemBonus).
	self.GemBonusTag = text({
		Name = "GemBonus",
		Text = "",
		TextSize = 20,
		TextColor3 = Color3.fromRGB(120, 255, 130),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -2, 0, 4),
		Size = UDim2.fromOffset(60, 22),
		Visible = false,
		ZIndex = 8,
	}, self.GemLabel.Parent.Parent:FindFirstChild("Icon")) -- the gem icon: the tag sits on its top right
	self.GoldLabel.Text = formatGold(0)
	-- The numbers scroll to the server value (RewardFx drives the climb while icons fly in; spending drops fast).
	-- Hotbar stripes: every filled cell's gradients slide one stripe per 1.3 s (cols set by SetDeck).
	RunService.Heartbeat:Connect(function()
		local t = os.clock() / RarityCell.Period
		for _, fx in self.SlotFx or {} do
			if fx.Tint.Visible and fx.Fill then
				fx.Gradient.Color = RarityCell.stripes(fx.Fill[1], fx.Fill[2], t + fx.Phase)
				fx.StrokeGradient.Color = RarityCell.stripes(fx.Rim[1], fx.Rim[2], t + fx.Phase)
			end
		end
	end)
	self.Scrollers = { Coin = Scroller.new(), Gem = Scroller.new(), Crystal = Scroller.new(), Xp = Scroller.new(0.002) }
	self._lastShown = {}
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for kind, label in { Coin = self.GoldLabel, Gem = self.GemLabel, Crystal = self.CrystalLabel } do
			local value = self.Scrollers[kind]:Step(dt, now)
			if value then
				local n = math.floor(value + 0.5)
				if n ~= self._lastShown[kind] then
					self._lastShown[kind] = n
					label.Text = formatGold(n)
				end
			end
		end
		local p = self.Scrollers.Xp:Step(dt, now)
		if p and p ~= self._lastP then
			self:_paintXp(p)
		end
	end)

	-- Deck slots: a zero-size anchor centred above the bottom edge; each slot is placed from its centre.
	local deck = make("Frame", {
		Name = "DeckBar",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
	}, hud)
	self.DeckBar = deck
	self.Slots, self.SlotParts = {}, {}
	self._dragEnd, self._pick, self._ghost, self._onSwap = -math.huge, nil, nil, nil
	for i = 1, 5 do
		local slot = make("ImageButton", {
			Name = "Slot" .. i,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 2,
		}, deck)
		local body = make("Frame", {
			Name = "Body",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 3,
		}, slot)
		local bodyScale = make("UIScale", {}, body)
		local frame = make("ImageLabel", {
			Name = "Frame",
			BackgroundTransparency = 1,
			Image = Sprites.Hud.SlotGrey, -- loading until the first Meta (SetDeck)
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 4,
		}, body)
		-- Rarity look of the equipped die (SetDeck): a rim (bright pair of the rarity colour) with the cell (dark pair) inset in it. Both are
		-- plain 45 deg gradients whose stripes (two shades trading places) the Heartbeat below slides top left to bottom right,
		-- by rewriting the colours with a moving phase: it loops with no seam and nothing is rotated or clipped.
		local glow = RarityCell.glow(body, Color3.new(1, 1, 1), 0, 3)
		glow.Visible = false
		local rim = make("Frame", {
			Name = "RarityRim",
			BackgroundColor3 = Color3.new(1, 1, 1),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			ZIndex = 4,
		}, body)
		corner(rim, UDim.new(0, 16))
		local rimGradient = make("UIGradient", { Rotation = 45 }, rim)
		local tint = make("Frame", {
			Name = "RarityTint",
			BackgroundColor3 = Color3.new(1, 1, 1),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -8, 1, -8), -- 4 px rim
			ZIndex = 5,
		}, rim)
		corner(tint, UDim.new(0, 12))
		local tintGradient = make("UIGradient", { Rotation = 45 }, tint)
		local pattern =
			make("ImageLabel", { -- asanoha star pattern (ChatGPT-made, white lines): the reference cells carry one
				Name = "Pattern",
				BackgroundTransparency = 1,
				Image = RarityCell.PatternImage,
				ImageTransparency = 0.72,
				ScaleType = Enum.ScaleType.Stretch,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 6,
			}, tint)
		corner(pattern, UDim.new(0, 12))
		self.SlotFx = self.SlotFx or {}
		self.SlotFx[i] = {
			Frame = frame,
			Tint = rim,
			Glow = glow,
			Gradient = tintGradient,
			StrokeGradient = rimGradient,
			Phase = i * 0.2,
		}
		local level = text({ -- the die's mastery level, top left of the cell
			Name = "DieLevel",
			Text = "",
			RichText = true,
			TextSize = 22, -- the Bag cell's level: same size and place
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(10, 4),
			Size = UDim2.fromOffset(90, 26),
			Visible = false,
			ZIndex = 9,
		}, body)
		self.SlotFx[i].Level = level
		local plus = make("ImageLabel", {
			Name = "Plus",
			BackgroundTransparency = 1,
			Image = Sprites.Hud.Plus,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.375, 0.375),
			Visible = false,
			ZIndex = 5,
		}, body)
		local icon = make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.74, 0.74),
			Visible = false,
			ZIndex = 8, -- above the cell pattern (6),
		}, body)
		slot:SetAttribute("Empty", true)
		slot:SetAttribute("Loading", true)
		local refresh = UiKit.wire(slot, function(state)
			local loading = slot:GetAttribute("Loading")
			frame.Image = if loading then Sprites.Hud.SlotGrey else Sprites.Hud.Slot
			UiKit.feel(frame, bodyScale, state, true)
			if loading then -- the grey frame is the loading look: no tint, no hover
				frame.ImageColor3, bodyScale.Scale = WHITE, 1
			end
			plus.Visible = not loading and slot:GetAttribute("Empty") == true
		end)
		slot:GetAttributeChangedSignal("Empty"):Connect(refresh)
		slot:GetAttributeChangedSignal("Loading"):Connect(refresh)
		-- Replace-a-slot mode (the Bag asks for it): a gold ring on every slot.
		local ring = make("Frame", {
			Name = "PickRing",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			ZIndex = 6,
		}, body)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, ring)
		make("UIStroke", { Color = Color3.fromRGB(252, 205, 10), Thickness = 4 }, ring)
		slot.Activated:Connect(function()
			if os.clock() - self._dragEnd < 0.3 then -- the release that dropped a dragged die is not a click
				return
			end
			if self._pick then
				self._pick(i)
			else
				open("Bag", 1)
			end
		end)
		-- Hold (or drag) a filled slot to pick its die up as a ghost; drop it on another slot to swap them.
		slot.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
				return
			end
			if slot:GetAttribute("Empty") or slot:GetAttribute("Loading") or self._ghost then
				return
			end
			self:_armDrag(i, input)
		end)
		self.Slots[i], self.SlotParts[i] = icon, slot
	end
	self:_layoutBottom(CLOSED)
	return self
end

local HOLD_TIME, DRAG_PX = 0.25, 10 -- hold this long, or move this far, with the button down to lift a die

-- A press on filled slot `from`: after HOLD_TIME or DRAG_PX of travel the die lifts as a ghost that follows the pointer.
function LobbyHud:_armDrag(from: number, input: InputObject)
	local startPos = input.Position
	local armed = true
	local conns = {}
	local function stop()
		armed = false
		for _, c in conns do
			c:Disconnect()
		end
	end
	local function lift()
		if not armed then
			return
		end
		stop()
		self:_lift(from, startPos)
	end
	table.insert(
		conns,
		UserInputService.InputChanged:Connect(function(changed)
			local t = changed.UserInputType
			if
				(t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch)
				and (changed.Position - startPos).Magnitude >= DRAG_PX
			then
				lift()
			end
		end)
	)
	table.insert(
		conns,
		UserInputService.InputEnded:Connect(function(ended)
			local t = ended.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				stop()
			end
		end)
	)
	task.delay(HOLD_TIME, lift)
end

function LobbyHud:_lift(from: number, startPos: Vector3)
	local slot, icon = self.SlotParts[from], self.Slots[from]
	if not icon.Visible then
		return
	end
	local root = self.Hud.Parent
	local box = slot.AbsoluteSize
	local origin = slot.AbsolutePosition + box / 2
	local ghost = make("ImageLabel", {
		Name = "DragGhost",
		BackgroundTransparency = 1,
		Image = icon.Image,
		ImageColor3 = icon.ImageColor3,
		ImageTransparency = 0.15,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(box.X * 0.8, box.Y * 0.8),
		ZIndex = 200,
		Active = false,
	}, root)
	icon.ImageTransparency = 0.65 -- the slot the die left shows it faded
	self._ghost = ghost
	local center = origin
	local function place(pos: Vector3)
		center = origin + Vector2.new(pos.X - startPos.X, pos.Y - startPos.Y)
		ghost.Position = UDim2.fromOffset(center.X - root.AbsolutePosition.X, center.Y - root.AbsolutePosition.Y)
	end
	place(startPos)
	local conns = {}
	local function finish(drop: boolean)
		for _, c in conns do
			c:Disconnect()
		end
		ghost:Destroy()
		self._ghost = nil
		icon.ImageTransparency = 0
		self._dragEnd = os.clock()
		if not drop then
			return
		end
		for j, other in self.SlotParts do
			local p, s = other.AbsolutePosition, other.AbsoluteSize
			if
				j ~= from
				and center.X >= p.X
				and center.X <= p.X + s.X
				and center.Y >= p.Y
				and center.Y <= p.Y + s.Y
			then
				if self._onSwap then
					self._onSwap(from, j)
				end
				return
			end
		end
	end
	table.insert(
		conns,
		UserInputService.InputChanged:Connect(function(changed)
			local t = changed.UserInputType
			if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
				place(changed.Position)
			end
		end)
	)
	table.insert(
		conns,
		UserInputService.InputEnded:Connect(function(ended)
			local t = ended.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				finish(true)
			end
		end)
	)
end

-- cb(from, to) when a die is dropped from one filled slot onto another.
function LobbyHud:OnSwap(cb)
	self._onSwap = cb
end

-- cb(slotIndex) takes over slot clicks (the Bag's replace-a-slot flow) and rings the slots; nil restores "click opens the Bag".
function LobbyHud:SetPickMode(cb)
	self._pick = cb
	for _, slot in self.SlotParts do
		local ring = slot:FindFirstChild("PickRing", true)
		if ring then
			ring.Visible = cb ~= nil
		end
	end
end

-- Coin row, deck anchor and the 5 slots for the closed (CLOSED) or menu-open (OPEN) look.
function LobbyHud:_layoutBottom(m)
	self.Currencies.Position = UDim2.new(0.5, 0, 1, -m.row)
	self.DeckBar.Position = UDim2.new(0.5, 0, 1, -m.deck)
	for i, slot in self.SlotParts do
		slot.Size = UDim2.fromOffset(m.slot, m.slot * NATIVE.Slot[2] / NATIVE.Slot[1])
		slot.Position = UDim2.fromOffset((i - 3) * m.pitch, 0)
	end
end

-- Purple fill = the fraction of the track (0 = hidden; at least a round cap wide).
function LobbyHud:_layoutXp()
	local f = self.XpFraction
	self.XpFill.Visible = f > 0
	self.XpFill.Size = UDim2.fromScale(f, 1)
end

-- A menu open: the coin row and the slots move down and the slots shrink (mockups). Phones: the menu takes that strip, so the coin row and slots hide
-- (the six left buttons stay: menus start to their right); they return on close. menu = the HUD button of the open menu.
function LobbyHud:SetBagMode(on: boolean, menu: string?)
	self.BagOn, self.BagMenu = on, menu
	local phone = UiKit.screenSize(self.Hud.Parent).Y < UiKit.PHONE_H
	self:_layoutBottom(if on then OPEN else CLOSED)
	self.Currencies.Visible = not (on and phone)
	self.DeckBar.Visible = not (on and phone)
	self.XpBar.Visible = not (on and phone)
end

-- Real px (Root space) the menu window must stay clear of: icon columns on the left (the window overlaps column 2's edge as
-- in the mockup), and the bottom (window region ends WINDOW_BOTTOM_GAP design px above the bottom: the mockup's window y 86..752).
function LobbyHud:GetBagInsets()
	local screen, s = UiKit.screenSize(self.Hud.Parent), self.UiScale.Scale
	local left = 144 * s - 2
	if screen.Y < UiKit.PHONE_H then -- phones: menus start to the right of the six menu buttons, never over them
		local gui = self.Hud:FindFirstAncestorOfClass("ScreenGui")
		local right = 0
		for _, name in { "Shop", "Roll", "Play", "Bag", "Codes", "Daily" } do
			local b = self.Buttons[name]
			if typeof(b) == "Instance" and b:IsA("GuiObject") and b.Visible then
				right = math.max(
					right,
					b.AbsolutePosition.X + b.AbsoluteSize.X - (if gui then gui.AbsolutePosition.X else 0)
				)
			end
		end
		if right > 0 then
			left = right + 6
		end
	end
	return {
		leftReal = if screen.Y < UiKit.PHONE_H then left else WINDOW_LEFT * s,
		bottomTopReal = if screen.Y < UiKit.PHONE_H then screen.Y else screen.Y - WINDOW_BOTTOM_GAP * s,
	}
end

function LobbyHud:SetGold(gold: number?)
	if gold == nil then
		self.GoldLabel.Text = formatGold(nil)
		return
	end
	self.Scrollers.Coin:Set(gold, os.clock())
end

-- The red number on the Quests tile: `n` finished quests (0 hides it, 100+ shows 99+).
function LobbyHud:SetQuestBadge(n: number)
	self.QuestBadge.Visible = n > 0
	if n > 0 then
		self.QuestBadgeLabel.Text = if n > 99 then "99+" else tostring(n)
		self.QuestBadge.Size = UDim2.fromOffset(if n > 9 then 40 else 30, 30)
	end
end

-- `bonus` = Meta.GemBonus { Total, Sources }: the percent extra run gems earned (Roblox Premium, VIP); hidden at 0 or nil.
function LobbyHud:SetGemBonus(bonus: any)
	local total = if type(bonus) == "table" and type(bonus.Total) == "number" then bonus.Total else 0
	self.GemBonusTag.Visible = total > 0
	self.GemBonusTag.Text = `+{total}%`
end

function LobbyHud:SetStarterOffer(show: boolean)
	self.StarterPromo.Visible = false and show -- hidden for now (the owner); restore to `show` to bring the promo back
end

function LobbyHud:SetGems(gems: number?)
	if gems == nil then
		self.GemLabel.Text = formatGold(nil)
		return
	end
	self.Scrollers.Gem:Set(gems, os.clock())
end

function LobbyHud:SetTraitCrystals(n: number?)
	if n == nil then
		self.CrystalLabel.Text = formatGold(nil)
		return
	end
	self.Scrollers.Crystal:Set(n, os.clock())
end

-- RewardFx hooks: `count` icons of that kind (Coin / Gem / Xp) are flying in; each landing hands out a share of the rise.
-- Held while the results screen is up: the numbers wait there and climb when the reward icons fly in (or the lobby shows).
function LobbyHud:SetHold(on: boolean)
	for _, s in self.Scrollers do
		s:Hold(on, os.clock())
	end
end

function LobbyHud:Expect(kind: string, count: number)
	local s = self.Scrollers[kind]
	if s then
		s:Expect(count, os.clock())
	end
end

function LobbyHud:Arrive(kind: string)
	local s = self.Scrollers[kind]
	if s then
		s:Arrive()
	end
end

function LobbyHud:Finish(kind: string)
	local s = self.Scrollers[kind]
	if s then
		s:Finish()
	end
end

-- Meta Level / XpInto / XpNeed; XpNeed = 0 at max level: full bar, "MAX".
function LobbyHud:SetXp(level: number?, into: number?, need: number?)
	into, need = into or 0, need or 0
	level = level or 1
	self.XpNeed, self.XpMaxed, self.XpMetaLevel = need, need <= 0, level
	self.XpNeeds = self.XpNeeds or {}
	self.XpNeeds[level] = need -- the bar text uses the need of the level it is showing, not the newest one
	local frac = if need > 0 then math.clamp(into / need, 0, 1) else 0.999999
	self.Scrollers.Xp:Set(level - 1 + frac, os.clock())
	local shown = self.Scrollers.Xp.shown
	if shown then
		self:_paintXp(shown)
	end
end

-- The bar scrolls through one continuous progress number, (level - 1) + fraction, so a gain that crosses a level fills the
-- bar, passes the level (the level-up animation) and carries on, with no need to know the earlier levels' XP needs.
function LobbyHud:_paintXp(p: number)
	self._lastP = p
	local level = math.floor(p + 1e-9) + 1
	local frac = p - (level - 1)
	local maxed = self.XpMaxed and level >= self.XpMetaLevel
	if maxed then
		level, frac = self.XpMetaLevel, 1
	end
	local need = (self.XpNeeds and self.XpNeeds[level]) or self.XpNeed or 0
	self.XpLabel.Text = if maxed
		then ("LVL %d (MAX)"):format(level)
		else ("LVL %d (%s/%s XP)"):format(level, formatGold(math.floor(frac * need + 0.5)), formatGold(need))
	self.XpFraction = math.clamp(frac, 0, 1)
	self:_layoutXp()
	if self._lastLevel and level > self._lastLevel then
		LevelUpFx.Play(level)
	end
	self._lastLevel = level
end

-- Meta.Rating: the profile block that showed the DR and rank emblem is gone from the lobby HUD (the Profile menu has them).
function LobbyHud:SetRating(_rating) end

-- ids: array of up to 5 die ids. Dice with art use it; others show Icon.Roll tinted by their Display colour; no id = the "+" slot.
-- levels = { [dieId] = mastery level } (Meta.Mastery); omitted: the last ones stay.
function LobbyHud:SetDeck(ids, levels)
	self.DieLevels = levels or self.DieLevels or {}
	for i, icon in self.Slots do
		local id = ids and ids[i]
		local slot = self.SlotParts[i]
		slot:SetAttribute("Loading", nil)
		slot:SetAttribute("Empty", not id)
		local fx = self.SlotFx[i]
		if not id then
			icon.Visible = false
			local grey, black = Color3.fromRGB(150, 150, 165), Color3.new(0, 0, 0) -- an empty cell: the same new cell, neutral grey, no shine
			fx.Tint.Visible = true
			fx.Glow.Visible = false
			fx.Frame.Visible = false
			fx.Fill = nil -- static: the Heartbeat leaves it alone
			fx.Gradient.Color = ColorSequence.new(grey:Lerp(black, 0.55), grey:Lerp(black, 0.8))
			fx.StrokeGradient.Color = ColorSequence.new(grey)
			fx.Level.Visible = false
		else
			local rarity = Display.Dice[id] and Display.Dice[id].Rarity
			local col = Parts.RarityColor[rarity or ""]
			fx.Tint.Visible = col ~= nil
			fx.Glow.Visible = col ~= nil
			if col then
				fx.Glow.ImageColor3 = col
			end
			fx.Frame.Visible = col == nil -- the grey sprite frame only shows where there is no rarity look
			if col then
				-- two shades of the rarity trading places (fill darker, rim brighter), never white
				local pal = RarityCell.palette(col)
				fx.Fill, fx.Rim = pal.Fill, pal.Rim
			else
				fx.Fill = nil
			end
			local lv = self.DieLevels[id]
			fx.Level.Visible = lv ~= nil
			fx.Level.Text = if lv then `Lvl <font color="#FFC72E">{lv}</font>` else ""
			local art = Sprites.DieArt[id]
			local mapped = art and Sprites.Dice[art]
			if mapped == "" then
				mapped = nil -- not uploaded yet
			end
			local info = Display.Dice[id]
			icon.Visible = true
			icon.Image = mapped or Sprites.Icon.Roll
			icon.ImageColor3 = mapped and WHITE or (info and info.Color or WHITE)
			local k = 0.74 * ((mapped and Sprites.DiceScale[art]) or 1)
			icon.Size = UDim2.fromScale(k, k)
		end
	end
end

return LobbyHud
