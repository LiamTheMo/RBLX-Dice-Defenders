-- Shop menu view: one long page to scroll, section under section (every bundle as a banner, then passes and packs as cards). The rail on the
-- left names the section in view; pressing an entry scrolls there. Visual only: no NetClient, no game data.
-- Design px under the shell's UIScale (the window is W x H on every screen).
-- View.new(slot, shell) -> :SetSections(ShopLogic.sections(...), keepPage?) :OnAction(cb(offerId)) :Destroy()
-- Layers: slot z 22, panels 24, art and glow 25-27, text and buttons 28-31.

local TweenService = game:GetService("TweenService")

local BagSprites = require(script.Parent.Parent.Bag.BagSprites)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Parts = require(script.Parent.Parent.Bag.Parts)
local PlaySprites = require(script.Parent.Parent.Play.PlaySprites)
local QuestSprites = require(script.Parent.Parent.QuestLog.QuestSprites)
local RarityCell = require(script.Parent.Parent.RarityCell)
local RewardCell = require(script.Parent.Parent.RewardCell)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local Shared = require(script.Parent.Parent.SharedSprites)
local ShopLogic = require(script.Parent.ShopLogic)
local ShopSprites = require(script.Parent.ShopSprites)
local Sprites = require(script.Parent.Parent.Sprites)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local round = UiKit.round
local C = Color3.fromRGB
local WHITE, SOFT, GOLD = Color3.new(1, 1, 1), C(196, 200, 220), C(255, 205, 70)

local View = {}
View.__index = View
View.W, View.H = 1200, 650 -- the window (Shop.luau hands it to the shell)

local INNER_W, INNER_H = View.W - 44, View.H - 84 -- the shell's content slot
local RAIL_W, RAIL_H, RAIL_GAP = 214, 62, 10
local X0, GAP = RAIL_W + 18, 16 -- where the page starts
local PAGE_W = INNER_W - X0
local PAD, HEAD_H = 5, 58 -- room for the rims at the page's edges; a section's heading
local ROW_W = PAGE_W - 18 - PAD -- the cards' width; the rest is the scrollbar's
local BANNER_H, PASS_H, PACK_H, NOTE_H = 300, 196, 286, 90

local ICON = { -- price icons: the HUD coin and gem
	Gems = { Image = Sprites.Gem, Size = Shared.Gem.Size },
	Gold = { Image = Sprites.Coin, Size = Shared.Coin.Size },
	Robux = ShopSprites.Robux,
}
local Q = QuestSprites
local ART = { -- product art per ShopLogic ART key
	HeroArt = ShopSprites.HeroArt,
	MythArt = ShopSprites.MythArt,
	ShibuyaArt = ShopSprites.ShibuyaArt,
	CullingArt = ShopSprites.CullingArt,
	VipPass = ShopSprites.VipPass,
	AutoRollPass = ShopSprites.AutoRollPass,
	DisplayAllPass = ShopSprites.DisplayAllPass,
	TripleSpeedPass = ShopSprites.TripleSpeedPass,
	Potion = Q.Potion,
	RollPotion = BagSprites.PotionRoll,
	SuperPotion = BagSprites.PotionSuper,
	Clover = ShopSprites.Clover,
	BundleGemGroup = ShopSprites.BundleGemGroup,
	BundleGemPouch = ShopSprites.BundleGemPouch,
	BundleGemBarrel = ShopSprites.BundleGemBarrel,
	BundleGemChest = ShopSprites.BundleGemChest,
	BundleLapisGroup = ShopSprites.BundleLapisGroup,
	BundleLapisPouch = ShopSprites.BundleLapisPouch,
	BundleLapisBarrel = ShopSprites.BundleLapisBarrel,
	BundleLapisChest = ShopSprites.BundleLapisChest,
	BundleGoldPouch = ShopSprites.BundleGoldPouch,
	BundleGoldBarrel = ShopSprites.BundleGoldBarrel,
	BundleGoldChest = ShopSprites.BundleGoldChest,
	BundleTraitGroup = ShopSprites.BundleTraitGroup,
	BundleTraitPouch = ShopSprites.BundleTraitPouch,
	BundleTraitBarrel = ShopSprites.BundleTraitBarrel,
	BundleTraitChest = ShopSprites.BundleTraitChest,
	BundleGoldGroup = ShopSprites.BundleGoldGroup,
	Gem = ICON.Gems, -- the first pack of a currency: its single icon
	GemBag = ShopSprites.GemBag,
	ChestOpenGems = ShopSprites.ChestOpenGems,
	Coin = ICON.Gold, -- Gold packs: the HUD coin
	Chest = Q.IconChest,
	TraitCrystal = Sprites.TraitCrystal,
	TabletCommon = BagSprites.MatTabletCommon, -- the real shard icons (the Bag's)
	TabletRare = BagSprites.MatTabletRare,
	TabletEpic = BagSprites.MatTabletEpic,
	TabletLegendary = BagSprites.MatTabletLegendary,
	TabletMythic = BagSprites.MatTabletMythic,
	TabletSecret = BagSprites.MatTabletSecret,
	TabletExclusive = BagSprites.MatTabletExclusive,
	RandomDieCommon = BagSprites.RandomDieCommon,
	RandomDieRare = BagSprites.RandomDieRare,
	RandomDieEpic = BagSprites.RandomDieEpic,
	RandomDieLegendary = BagSprites.RandomDieLegendary,
	RandomDieMythic = BagSprites.RandomDieMythic,
	RandomDieSecret = BagSprites.RandomDieSecret,
}
local TONE = { -- the colour of a card, by what it sells
	Gems = C(150, 70, 255),
	Gold = C(255, 150, 20),
	Crystals = C(255, 110, 70),
	Lapis = C(90, 150, 255),
	Potion = C(30, 214, 176),
	VipPass = C(255, 80, 60), -- each pass: its badge's colour
	AutoRollPass = C(60, 140, 255),
	DisplayAllPass = C(190, 80, 255),
	TripleSpeedPass = C(80, 205, 80),
	HeroArt = C(255, 176, 50),
	MythArt = C(255, 80, 200),
	ShibuyaArt = C(255, 84, 60),
	CullingArt = C(50, 210, 200),
}
local BACK = { ShibuyaArt = PlaySprites.BannerShibuya, CullingArt = PlaySprites.BannerCulling } -- the raid's own picture behind its bundle
local RAIL = { -- section heading -> rail label, picture
	BUNDLES = { "BUNDLES", ShopSprites.HeroArt },
	GAMEPASSES = { "PASSES", ShopSprites.Crown },
	["TRAIT CRYSTALS"] = { "CRYSTALS", Sprites.TraitCrystal },
	LAPIS = { "LAPIS", Sprites.Lapis },
	GEMS = { "GEMS", ICON.Gems },
	GOLD = { "GOLD", ICON.Gold },
	["DICE SHARDS"] = { "SHARDS", BagSprites.MatTabletEpic },
	BOOSTS = { "BOOSTS", BagSprites.PotionRoll },
	OFFERS = { "OFFERS", ShopSprites.Clover },
}
local CHIP = { Gem = "Gem", Coin = "Coin", Crystal = "TraitCrystal", RaidToken = "RaidToken", Lapis = "Lapis" } -- bullet icon -> RewardCell kind

-- A sprite record fitted by aspect into bw x bh centred at (cx, cy), by its ink; a raw id is a Fit image in that box.
local function pic(parent, rec, cx: number, cy: number, bw: number, bh: number, z: number, name: string?)
	local i = make("ImageLabel", {
		Name = name or "Art",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = z,
	}, parent)
	if type(rec) == "string" then
		i.Image, i.ScaleType = rec, Enum.ScaleType.Fit
		i.Position, i.Size = UDim2.fromOffset(round(cx), round(cy)), UDim2.fromOffset(round(bw), round(bh))
		return i
	end
	local ink = rec.Ink or Rect.new(0, 0, rec.Size.X, rec.Size.Y)
	local s = math.min(bw / ink.Width, bh / ink.Height)
	i.Image, i.ScaleType = rec.Image, Enum.ScaleType.Stretch
	i.Size = UDim2.fromOffset(round(rec.Size.X * s), round(rec.Size.Y * s))
	i.Position = UDim2.fromOffset(
		round(cx + (rec.Size.X / 2 - (ink.Min.X + ink.Max.X) / 2) * s),
		round(cy + (rec.Size.Y / 2 - (ink.Min.Y + ink.Max.Y) / 2) * s)
	)
	return i
end

-- `art` in a bw x bh box: one sprite, or for item.Pile > 1 a small stack of three (two below, one on top, each tilted).
local PILE = { { -0.2, 0.16, -9 }, { 0.2, 0.16, 8 }, { 0, -0.1, 0 } } -- x / y in box halves from the centre, rotation
local function art(parent, rec, pile: number?, cx: number, cy: number, bw: number, bh: number, z: number)
	if (pile or 1) <= 1 then
		return pic(parent, rec, cx, cy, bw, bh, z, "Art")
	end
	for _, o in PILE do -- same ZIndex: the later one draws on top
		local i = pic(parent, rec, cx + o[1] * bw / 2, cy + o[2] * bh / 2, bw * 0.62, bh * 0.62, z, "Art")
		i.Rotation = o[3]
	end
	return nil
end

local function say(
	parent,
	name: string,
	str: string,
	size: number,
	x: number,
	y: number,
	w: number,
	props,
	stroke: number?
)
	props = props or {}
	props.Name, props.Text, props.TextSize = name, str, size
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextTruncate = Enum.TextTruncate.None
	props.Position = UDim2.fromOffset(round(x), round(y))
	props.Size = props.Size or UDim2.fromOffset(round(w), math.ceil(size * 1.2))
	props.ZIndex = props.ZIndex or 29
	local l = Parts.text(parent, props, stroke or 2)
	l.TextSize = Parts.fitSize(str, w * 0.97, size, 12)
	return l
end

local function toneOf(item): Color3
	local a = item.Art
	local rarity = string.match(a, "^Tablet(%a+)$")
	if rarity then
		return Parts.RarityColor[rarity]
	elseif TONE[a] then
		return TONE[a]
	elseif string.find(a, "Gem") then
		return TONE.Gems
	elseif string.find(a, "Gold") or a == "Coin" then
		return TONE.Gold
	elseif string.find(a, "Trait") then
		return TONE.Crystals
	elseif string.find(a, "Lapis") then
		return TONE.Lapis
	end
	return TONE.Potion
end

-- A soft light in `colour` behind a picture.
local function light(parent, cx: number, cy: number, d: number, colour: Color3, alpha: number)
	local g = make("ImageLabel", {
		Name = "Light",
		BackgroundTransparency = 1,
		Image = Q.GlowRadial.Image,
		ImageColor3 = colour,
		ImageTransparency = alpha,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(round(cx), round(cy)),
		Size = UDim2.fromOffset(round(d), round(d)),
		ZIndex = 25,
	}, parent)
	return g
end

-- A card in a product's colour: the look of the dice cells (moving stripes, star pattern, bright rim), rays behind its picture.
local function tinted(parent, name: string, colour: Color3, x: number, y: number, w: number, h: number)
	local panel = Chrome.panel(parent, {
		Name = name,
		Position = UDim2.fromOffset(round(x), round(y)),
		Size = UDim2.fromOffset(round(w), round(h)),
		ZIndex = 24,
		Radius = 18,
		ClipsDescendants = true,
	})
	RarityCell.apply(panel, colour, 18, 0, 4)
	return panel
end

local function rays(parent, cx: number, cy: number, d: number, colour: Color3)
	light(parent, cx, cy, d, colour:Lerp(WHITE, 0.35), 0.35)
	local g = pic(parent, BagSprites.GlowCommon, cx, cy, d * 0.5, d * 0.5, 25, "Rays")
	g.ImageColor3 = colour:Lerp(WHITE, 0.5)
end

-- The picture of a banner floats up and down a little.
local function float(image: GuiObject)
	if SettingsLogic.get("reducedMotion") then
		return
	end
	local info = TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(image, info, { Position = image.Position - UDim2.fromOffset(0, 10) }):Play()
end

-- Orange "+300% VALUE" pill, its right edge at rightX.
local function valuePill(parent, text: string, rightX: number, y: number)
	local w = math.ceil(Parts.measure(text, 19)) + 24
	local pill = make("Frame", {
		Name = "ValuePill",
		BackgroundColor3 = WHITE,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(round(rightX), y),
		Size = UDim2.fromOffset(w, 30),
		ZIndex = 30,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
	make("UIStroke", { Color = C(70, 36, 8), Thickness = 2.5 }, pill)
	make("UIGradient", { Color = ColorSequence.new(C(255, 214, 80), C(255, 140, 20)), Rotation = 90 }, pill)
	say(pill, "Text", text, 19, 0, 3, w, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 31 })
end

-- The price button: currency icon and price, or a status in words.
function View:_price(parent, item, x: number, y: number, w: number, h: number)
	local btn = Parts.button(parent, {
		Name = "Price",
		Style = if item.Label == "Owned" or item.Label == "Purchased" then "Grey" else "Green",
		Icon = if item.Label then nil else ICON[item.Currency],
		Label = item.Label or ShopLogic.priceText(item.Price),
		TextSize = math.floor(h * 0.58),
		Size = UDim2.fromOffset(w, h),
		Enabled = item.Enabled ~= false,
	})
	btn.Position, btn.ZIndex, btn.Label.ZIndex = UDim2.fromOffset(round(x), round(y)), 30, 31
	if btn:FindFirstChild("Icon") then
		btn.Icon.ZIndex, btn.Icon.ScaleType = 31, Enum.ScaleType.Fit
	end
	btn.Activated:Connect(function()
		if self._onAction then
			self._onAction(item.Id)
		end
	end)
	return btn
end

-- Sections --------------------------------------------------------------------------------------------------

-- A bundle: its picture on the left, everything in it in the middle, value and price on the right.
function View:_banner(item, x: number, y: number, w: number, h: number)
	local colour = toneOf(item)
	local panel = tinted(self._page, "Bundle_" .. item.Id, colour, x, y, w, h)
	local back = BACK[item.Art]
	if back then
		local scene = make("ImageLabel", {
			Name = "Scene",
			BackgroundTransparency = 1,
			Image = back.Image,
			ImageTransparency = 0.25,
			ScaleType = Enum.ScaleType.Crop,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 24,
		}, panel)
		make("UICorner", { CornerRadius = UDim.new(0, 18) }, scene)
		make("UIGradient", { -- fades out under the rewards
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.3, 0.2),
				NumberSequenceKeypoint.new(0.6, 0.85),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, scene)
	end
	rays(panel, 140, h / 2, 520, colour)
	float(pic(panel, ART[item.Art], 140, h / 2 + 4, 262, 262, 26))
	local left, right, side = 282, w - 18, 172 -- the rewards' left edge; the right column's edge and width
	say(
		panel,
		"Title",
		string.upper(item.Name),
		42,
		left,
		14,
		right - side - 12 - left + (if item.Value then 0 else side),
		nil,
		4
	)
	if item.Value then
		valuePill(panel, item.Value, right, 22)
	end
	local columns = if #item.Bullets > 8 then 5 else 4
	local room = right - side - 16 - left
	local rows = math.ceil(#item.Bullets / columns)
	local cell = math.min((room - (columns - 1) * 12) / columns, (h - 74 - 20 - (rows - 1) * 12) / rows, 124)
	local top = 74 + (h - 74 - 20 - rows * cell - (rows - 1) * 12) / 2
	for i, b in item.Bullets do
		local col, row = (i - 1) % columns, (i - 1) // columns
		local chip = {
			Kind = CHIP[b.Icon] or (if b.RandomRarity then "RandomDie" elseif b.DieId then "Die" else "Item"),
			Id = b.RandomRarity or b.DieId or b.ArtKey or "PotionRoll",
			Text = b.Qty,
			Label = b.Name,
			Rarity = b.Rarity,
		}
		RewardCell.Build(panel, chip, left + col * (cell + 12), top + row * (cell + 12), cell, 27, i)
	end
	local buttonY = h - 20 - 68
	self:_price(panel, item, right - side, buttonY, side, 68)
	local above = buttonY - 12
	if item.RandomPool then -- paid random item: its outcomes and their odds must be one press away before the purchase
		local odds = Parts.button(panel, {
			Name = "Odds",
			Style = "Purple",
			Label = "ODDS",
			TextSize = 24,
			Size = UDim2.fromOffset(side, 46),
		})
		odds.Position = UDim2.fromOffset(right - side, above - 46)
		odds.ZIndex, odds.Label.ZIndex = 30, 31
		odds.Activated:Connect(function()
			self:_showOdds(item)
		end)
		above -= 58
	end
	if item.Left then
		say(panel, "Left", item.Left, 24, right - side, above - 28, side, {
			TextColor3 = GOLD,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
end

-- A game pass: the badge on the left, what it does and the price on the right.
function View:_pass(item, x: number, y: number, w: number, h: number)
	local colour = toneOf(item)
	local panel = tinted(self._page, "Pass_" .. item.Id, colour, x, y, w, h)
	local side = h - 28
	rays(panel, side / 2 + 14, h / 2, side * 1.9, colour)
	pic(panel, ART[item.Art], side / 2 + 14, h / 2, side, side, 26)
	local tx = side + 30
	local tw = w - tx - 18
	say(panel, "Name", string.upper(item.Name), 34, tx, 16, tw, nil, 3)
	for n, line in string.split(item.Desc or "", "\n") do
		say(panel, "Desc" .. n, line, 21, tx, 60 + (n - 1) * 26, tw, { TextColor3 = C(236, 236, 246) })
	end
	self:_price(panel, item, tx, h - 18 - 56, tw, 56)
end

-- A pack: its picture over its name, the price at the bottom.
function View:_pack(item, x: number, y: number, w: number, h: number)
	local colour = toneOf(item)
	local panel = tinted(self._page, "Pack_" .. item.Id, colour, x, y, w, h)
	local lines = string.split(item.Desc or "", "\n")
	local descH = if item.Desc then #lines * 24 + 2 else 0
	local buttonY = h - 16 - 54
	local nameY = buttonY - 12 - descH - 36
	local cy = (nameY + 8) / 2 + 4
	local size = math.min(nameY - 22, w * 0.62, 250)
	local single = item.Art == "Gem" or item.Art == "Coin" or item.Art == "TraitCrystal" -- a lone icon fills its box: draw it smaller
	rays(panel, w / 2, cy, size * 2, colour)
	local side = if single then size * 0.74 else size
	art(panel, ART[item.Art] or ART.GemBag, item.Pile, w / 2, cy, side, side, 26)
	local centred = function(props)
		props.TextXAlignment = Enum.TextXAlignment.Center
		return props
	end
	say(panel, "Name", item.Name, 31, 12, nameY, w - 24, centred({}), 3)
	for n, line in if item.Desc then lines else {} do
		say(
			panel,
			"Desc" .. n,
			line,
			20,
			12,
			nameY + 38 + (n - 1) * 24,
			w - 24,
			centred({ TextColor3 = C(236, 236, 246) })
		)
	end
	if item.Value or item.Struck then
		valuePill(panel, if item.Struck then "2X FIRST BUY" else item.Value, w - 12, 12)
	end
	local bw = math.min(w - 32, 280)
	self:_price(panel, item, (w - bw) / 2, buttonY, bw, 54)
end

-- The rows of a section under its heading at `y`; returns where it ends. A short last row grows to the full width.
function View:_section(tab, y: number): number
	local look = RAIL[tab.Heading]
	if look then
		pic(self._page, look[2], PAD + 24, y + 26, 46, 46, 26, "HeadIcon")
		say(self._page, "Head_" .. look[1], look[1], 36, PAD + 58, y + 4, 400, nil, 3)
		local from = PAD + 58 + Parts.measure(look[1], 36) + 20
		local rule = make("Frame", {
			Name = "HeadRule",
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(from, y + 26),
			Size = UDim2.fromOffset(PAD + ROW_W - from, 3),
			ZIndex = 24,
		}, self._page)
		make("UIGradient", { Transparency = NumberSequence.new(0.35, 1) }, rule)
		y += HEAD_H
	end
	if tab.Items == nil then
		say(self._page, "Notice", tab.Notice, 34, PAD, y + 24, ROW_W, {
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = SOFT,
		}, 3)
		return y + NOTE_H
	end
	local n = #tab.Items
	local columns, h, draw = if n % 4 == 0 then 4 else 3, PACK_H, View._pack
	if tab.Heading == "BUNDLES" then
		columns, h, draw = 1, BANNER_H, View._banner
	elseif tab.Heading == "GAMEPASSES" then
		columns, h, draw = 2, PASS_H, View._pass
	end
	for i, it in tab.Items do
		local row, col = (i - 1) // columns, (i - 1) % columns
		local inRow = math.min(columns, n - row * columns)
		local w = (ROW_W - (inRow - 1) * GAP) / inRow
		draw(self, it, PAD + col * (w + GAP), y + row * (h + GAP), w, h)
	end
	return y + math.ceil(n / columns) * (h + GAP)
end

function View:_draw()
	self._page:ClearAllChildren()
	local y = PAD
	for _, tab in self._tabs do
		tab.Y = y
		y = self:_section(tab, y) + 14
	end
	self._page.CanvasSize = UDim2.fromOffset(0, y - 14)
	self:_mark()
end

-- Real px per design px of the scrolled page.
function View:_scale(): number
	return self._page.AbsoluteCanvasSize.Y / math.max(1, self._page.CanvasSize.Y.Offset)
end

-- The rail entry of the section in view is lit.
function View:_mark()
	local page, k = self._page, self:_scale()
	local at, on = page.CanvasPosition.Y / k, 1
	for i, tab in self._tabs do
		if tab.Y <= at + INNER_H * 0.35 then
			on = i
		end
	end
	if
		page.CanvasPosition.Y > 0
		and page.CanvasPosition.Y + page.AbsoluteWindowSize.Y >= page.AbsoluteCanvasSize.Y - 2
	then
		on = #self._tabs -- the end of the page
	end
	for i, b in self._rail do
		if (i == on) ~= (self._lit == b) then
			Parts.setButton(b, { Style = if i == on then "TabOn" else "TabOff" })
		end
	end
	self._lit = self._rail[on]
end

function View:_buildRail()
	for _, b in self._rail do
		b:Destroy()
	end
	table.clear(self._rail)
	self._lit = nil
	for i, tab in self._tabs do
		local look = RAIL[tab.Heading]
		if look then -- the loading page has no rail
			local b = Parts.button(self._slot, {
				Name = "Tab_" .. look[1],
				Style = "TabOff",
				Label = look[1],
				TextSize = 27,
				Size = UDim2.fromOffset(RAIL_W, RAIL_H),
			})
			b.Position = UDim2.fromOffset(0, (i - 1) * (RAIL_H + RAIL_GAP))
			b.Label.Position, b.Label.Size = UDim2.fromOffset(68, 4), UDim2.new(1, -76, 1, -8)
			b.Label.TextXAlignment = Enum.TextXAlignment.Left
			pic(b, look[2], 38, RAIL_H / 2, 46, 46, b.Label.ZIndex, "TabIcon")
			b.Activated:Connect(function()
				local to = Vector2.new(0, if i == 1 then 0 else (tab.Y - PAD) * self:_scale())
				local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				TweenService:Create(self._page, info, { CanvasPosition = to }):Play()
			end)
			self._rail[i] = b
		end
	end
end

-- 100 / n as a percentage with up to four decimals, trailing zeros dropped: 3 -> "33.3333%", 4 -> "25%".
local function oddsText(n: number): string
	local s = string.format("%.4f", 100 / n)
	s = string.gsub(s, "0+$", "")
	s = string.gsub(s, "%.$", "")
	return s .. "%"
end

-- Odds window of a paid random item: every possible die with its probability (equal odds, so one line says it for the list).
function View:_showOdds(item)
	self._odds = self._odds or self._shell:Sub("ShopOdds", "Odds")
	local pool = item.RandomPool
	local n = math.max(#pool, 1)
	local z = 22 -- the shell's Content slot
	local panel = self._odds.Slots.Content
	panel:ClearAllChildren()
	self._odds:SetTitle(item.Name .. " Odds")
	local rounded = math.abs(tonumber(string.format("%.4f", 100 / n)) * n - 100) > 1e-9
	local listH = if rounded then 490 else 536
	Parts.text(panel, {
		Name = "Sub",
		Text = `Random die. Odds for each die listed below: {oddsText(n)}`,
		TextSize = 24,
		Size = UDim2.fromOffset(1068, 32),
		ZIndex = z + 3,
	}, 2)
	local list = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(0, 42),
		Size = UDim2.fromOffset(1068, listH),
		ZIndex = z + 2,
	}, panel)
	Chrome.scrollBar(list)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
	for i, die in pool do
		local row = make("Frame", {
			Name = "Row" .. i,
			BackgroundTransparency = 1,
			LayoutOrder = i,
			Size = UDim2.new(1, -8, 0, 38),
			ZIndex = z + 3,
		}, list)
		local icon = Sprites.Dice[Sprites.DieArt[die.Id] or ""]
		if icon then
			pic(row, icon, 20, 19, 32, 32, z + 4, "Icon")
		end
		Parts.text(row, {
			Name = "Name",
			Text = die.Name,
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(46, 0),
			Size = UDim2.new(1, -150, 1, 0),
			ZIndex = z + 4,
		}, 2)
		Parts.text(row, {
			Name = "Pct",
			Text = oddsText(n),
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.new(1, -100, 0, 0),
			Size = UDim2.fromOffset(100, 38),
			ZIndex = z + 4,
		}, 2)
	end
	if rounded then
		Parts.text(panel, {
			Name = "Note",
			Text = "Probabilities are rounded; the total of the displayed probabilities may not equal 100%.",
			TextSize = 20,
			TextWrapped = true,
			Size = UDim2.fromOffset(1068, 44),
			Position = UDim2.fromOffset(0, 538),
			ZIndex = z + 3,
		}, 1)
	end
	self._odds:Open()
end

-- Public ----------------------------------------------------------------------------------------------------

function View.new(slot, shell)
	local self = setmetatable({}, View)
	self._slot, self._shell = slot, shell
	self._tabs, self._rail = {}, {}
	self._page = make("ScrollingFrame", {
		Name = "Page",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Position = UDim2.fromOffset(X0, 0),
		Size = UDim2.fromOffset(PAGE_W, INNER_H),
		ZIndex = 23,
	}, slot)
	Chrome.scrollBar(self._page)
	self._page:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		self:_mark()
	end)
	return self
end

-- keepPage: a redraw after a purchase stays where it is; otherwise the shop opens at the top.
function View:SetSections(sections, keepPage: boolean?)
	local tabs, bundles = {}, {}
	for _, sec in sections do
		if sec.Kind == "Hero" then
			table.insert(bundles, sec.Items[1])
		else
			table.insert(tabs, {
				Heading = sec.Heading,
				Items = sec.Items,
				Notice = if sec.Kind == "Loading" then sec.Heading else "Coming soon",
			})
		end
	end
	if #bundles > 0 then
		table.insert(tabs, 1, { Heading = "BUNDLES", Items = bundles })
	end
	self._tabs = tabs
	if not keepPage then
		self._page.CanvasPosition = Vector2.zero
	end
	self:_buildRail()
	self:_draw()
end

function View:OnAction(cb)
	self._onAction = cb
end

function View:Destroy()
	self._page:Destroy()
end

return View
