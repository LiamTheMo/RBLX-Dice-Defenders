-- Shop menu view: the Starter hero, a row of offer cards and a row of gem packs (or a "Coming soon" card), drawn inside the shared
-- shell's content slot to the shop mockup. Visual only: no NetClient, no game data. Design px under the shell's UIScale; the slot's
-- Size picks the layout (one code path: the mockup's x positions scale with the row width, heights and text sizes do not).
-- View.new(slot) -> :SetSections(ShopLogic.sections(...), keepScroll?) :OnAction(cb(offerId)) :Destroy()
-- Setters only store state; one deferred rebuild draws it (also on every slot size change).
-- Layers (slot z 22): scroll 23, panels 24, art and glow 25-27, text and buttons 28-31, scroll bar 31-32, Soon card 29-31.
-- Coordinates are slot-relative: mockup (x, y) minus (302, 225) at 1672x941.

local BagSprites = require(script.Parent.Parent.Bag.BagSprites)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Parts = require(script.Parent.Parent.Bag.Parts)
local QuestSprites = require(script.Parent.Parent.QuestLog.QuestSprites)
local Shared = require(script.Parent.Parent.SharedSprites)
local LazyFill = require(script.Parent.Parent.LazyFill)
local ShopLogic = require(script.Parent.ShopLogic)
local ShopSprites = require(script.Parent.ShopSprites)
local Sprites = require(script.Parent.Parent.Sprites)
local RarityCell = require(script.Parent.Parent.RarityCell)
-- Gold, Gems and XP cells use their icons' colours instead of a rarity colour (as in the Play menu rewards)
local CURRENCY = {
	Gold = { Glow = Color3.fromRGB(255, 150, 20), P = RarityCell.palette(Color3.fromRGB(255, 150, 20)) },
	Gems = { Glow = Color3.fromRGB(150, 70, 255), P = RarityCell.palette(Color3.fromRGB(150, 70, 255)) },
	Potion = { -- the Codes menu's potion cell: teal, whatever the potion
		Glow = Color3.fromRGB(30, 214, 176),
		P = RarityCell.palette(Color3.fromRGB(30, 214, 176)),
	},
	XP = {
		Glow = Color3.fromRGB(255, 205, 70),
		P = {
			Fill = { Color3.fromRGB(46, 24, 96), Color3.fromRGB(122, 88, 28) },
			Rim = { Color3.fromRGB(148, 108, 38), Color3.fromRGB(255, 226, 120) },
		},
	},
}
local CRYSTAL = Color3.fromRGB(255, 120, 60) -- the HUD Trait Crystal counter's glow
CURRENCY["Trait Crystals"] = { -- yellow / pink / orange, as the hotbar counter
	Glow = CRYSTAL,
	P = {
		Fill = { Color3.fromRGB(70, 22, 58), Color3.fromRGB(150, 66, 40) },
		Rim = { Color3.fromRGB(255, 70, 150), Color3.fromRGB(255, 232, 110) },
	},
}
local UiKit = require(script.Parent.Parent.UiKit)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))

local make = UiKit.make

local SPARK = Color3.fromRGB(255, 230, 150)
local ROW_W = 1058 -- the mockup's panel width (x 308..1366)
local HERO_H, OFFER_H, PACK_H, BTN_H = 252, 155, 252, 42 -- panel heights and the unscaled price button height
local ROW_GAP, BAR_W, PACK_GAP = 14, 10, 26
local UP = 30 -- design px the whole page sits higher than the slot top (the slot starts 64 / 52 px under the window top, below the title ribbon)
-- text roles: size (design px), minimum, outline px (cap heights measured on the mockup)
local ROLE = {
	title = { 31, 20, 3, { "STARTER PACK", 242 } }, -- 4th = mockup string and its measured text width: the size is calibrated to it
	bullet = { 24, 15, 2, { "1,200 Gems", 119 } },
	name = { 27, 15, 3, { "AUTO ROLL", 145 } }, -- offer name
	pack = { 22, 15, 2, { "1,200 Gems", 120 } }, -- gem pack name
	heroPrice = { 40, 15, 3, { "399", 65 } },
	price = { 34, 15, 2, { "299", 58 } },
	soonSub = { 26, 15, 2 },
}
local ICON = { -- price and bullet currency icons: the HUD coin and gem
	Gems = { Image = Sprites.Gem, Size = Shared.Gem.Size },
	Gold = { Image = Sprites.Coin, Size = Shared.Coin.Size },
	Robux = ShopSprites.Robux,
}
local ROLL = { Image = Sprites.Icon.Roll, Size = Vector2.new(256, 185), Ink = Rect.new(4, 7, 252, 181) } -- dice without art, tinted
local Q = QuestSprites
local ART = { -- product art per ShopLogic ART key
	HeroArt = ShopSprites.HeroArt,
	MythArt = ShopSprites.MythArt,
	VipPass = ShopSprites.VipPass,
	AutoRollPass = ShopSprites.AutoRollPass,
	Potion = Q.Potion,
	RollPotion = BagSprites.PotionRoll,
	TabletPotion = BagSprites.PotionTablet,
	Clover = ShopSprites.Clover,
	BundleGemGroup = ShopSprites.BundleGemGroup,
	BundleGemPouch = ShopSprites.BundleGemPouch,
	BundleGemBarrel = ShopSprites.BundleGemBarrel,
	BundleGemChest = ShopSprites.BundleGemChest,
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
	RandomDieCommon = BagSprites.RandomDieCommon,
	RandomDieRare = BagSprites.RandomDieRare,
	RandomDieEpic = BagSprites.RandomDieEpic,
	RandomDieLegendary = BagSprites.RandomDieLegendary,
	RandomDieMythic = BagSprites.RandomDieMythic,
	RandomDieSecret = BagSprites.RandomDieSecret,
}
local BULLET = {
	Gem = ICON.Gems,
	Coin = ICON.Gold,
	Potion = Q.Potion,
	RollPotion = BagSprites.PotionRoll,
	Chest = Q.IconChest,
	Crystal = Sprites.TraitCrystal,
}
local SPARKS = { -- x / y in art half sizes from its centre, box
	{ Q.Sparkle1, -0.85, -0.6, 20 },
	{ Q.Sparkle2, 0.85, -0.65, 20 },
	{ Q.Sparkle3, -0.9, 0.55, 14 },
	{ Q.Sparkle4, 0.9, 0.5, 14 },
}

local K = 1 -- real px per design px of the current build

local round = UiKit.round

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

-- The glow sprite of an art key's rarity ("TabletEpic", "RandomDieMythic" -> "GlowEpic", "GlowMythic"); `default` otherwise.
local function glowKey(art: string?, default: string): string
	local rarity = art and (art:match("^Tablet(%a+)$") or art:match("^RandomDie(%a+)$"))
	return if rarity and BagSprites["Glow" .. rarity] then "Glow" .. rarity else default
end

-- Soft round rarity glow (fades to nothing at its own edge), d wide at its own aspect.
local function glow(parent, key: string, cx: number, cy: number, d: number, z: number)
	local rec = BagSprites[key]
	local g = make("ImageLabel", {
		Name = "Glow",
		BackgroundTransparency = 1,
		Image = rec.Image,
		ScaleType = Enum.ScaleType.Stretch,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(round(cx), round(cy)),
		Size = UDim2.fromOffset(round(d), round(d * rec.Size.Y / rec.Size.X)),
		ZIndex = z,
	}, parent)
	return g
end

local function sparkles(parent, cx: number, cy: number, w: number, h: number, z: number)
	for _, s in SPARKS do
		local p = pic(parent, s[1], cx + s[2] * w / 2, cy + s[3] * h / 2, s[4], s[4], z, "Sparkle")
		p.ImageColor3 = SPARK
	end
end

local HEAD_ICON = { -- a picture before each section title
	BUNDLES = ART.HeroArt,
	OFFERS = ShopSprites.Clover,
	GAMEPASSES = ShopSprites.Crown,
	["TRAIT CRYSTALS"] = Sprites.TraitCrystal,
	GEMS = ICON.Gems,
	GOLD = ICON.Gold,
	["DICE SHARDS"] = BagSprites.MatTabletEpic,
	BOOSTS = BagSprites.PotionRoll,
}

local View = {}
View.__index = View

-- Text ------------------------------------------------------------------------------------------------------

-- Live text centred (ax 0.5) or left (ax 0) on y in a box w wide, one-line. size is already fitted by roleSize.
local function label(
	parent,
	name: string,
	text: string,
	role,
	size: number,
	x: number,
	y: number,
	w: number,
	z: number,
	ax: number?
)
	ax = ax or 0.5
	return Parts.text(parent, {
		Name = name,
		Text = text,
		TextSize = size,
		AnchorPoint = Vector2.new(ax, 0.5),
		Position = UDim2.fromOffset(round(x), round(y)),
		Size = UDim2.fromOffset(math.min(round(w), math.ceil(Parts.measure(text, size)) + 2), round(size * 0.75)), -- tight box: cap height
		TextXAlignment = if ax == 0 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
		ZIndex = z,
	}, role[3])
end

-- One text role = one size: the largest <= role size at which every string fits w (never under the minimum, 12 real px at least).
local function roleSize(role, strs: { string }, w: number, k: number): number
	local min = math.max(role[2], math.ceil(12 / k))
	local size = role[1]
	if role[4] then -- Roblox TextSize is the line height (cap ~0.7 x size): match the mockup text width instead
		size = math.floor(100 * role[4][2] / Parts.measure(role[4][1], 100))
	end
	for _, s in strs do
		size = math.min(size, Parts.fitSize(s, w, size, min))
	end
	return size
end

-- Price button: Parts.button Green (shared pill) + the currency icon + the live number (or status label) as one centred group.
local function priceButton(
	parent,
	item,
	role,
	size: number,
	icon: number,
	x: number,
	y: number,
	w: number,
	h: number,
	z: number
)
	local text = item.Label or ShopLogic.priceText(item.Price)
	if item.Label then -- a status label never has to fit beside an icon: the price's size class, shorter wording when it would be tiny
		local one = Parts.fitSize(text, w - 16, size, 12)
		if text == "Not available yet" then -- the first wording that fits one line at >= 16 real px
			for _, cand in { "Not available yet", "Unavailable", "Soon" } do
				text = cand
				one = Parts.fitSize(text, w - 16, size, 12)
				if one * K >= 16 then
					break
				end
			end
		end
		size = one
	end
	local btn = Parts.button(parent, {
		Name = "Price",
		Style = "Green",
		Size = UDim2.fromOffset(w, h),
		TextSize = size,
		Label = text,
	})
	btn.AnchorPoint, btn.Position, btn.ZIndex = Vector2.new(0, 0), UDim2.fromOffset(round(x), round(y)), z
	local ref = ICON[item.Currency]
	local iw, gap = 0, 0
	if ref and not item.Label then
		iw, gap = icon * ref.Size.X / ref.Size.Y, math.max(4, icon * 0.2)
	end
	local tw = Parts.measure(text, size)
	local x0 = (w - (iw + gap + tw)) / 2
	local l = btn.Label
	l.TextSize, l.TextXAlignment, l.TextTruncate = size, Enum.TextXAlignment.Left, Enum.TextTruncate.None
	l.Position, l.Size, l.ZIndex =
		UDim2.fromOffset(round(x0 + iw + gap), 0), UDim2.fromOffset(math.ceil(tw) + 4, h), z + 1
	l.UIStroke.Thickness = role[3]
	if iw > 0 then
		pic(btn, ref, x0 + iw / 2, h / 2, iw, icon, z + 1, "CurrencyIcon")
	end
	Parts.setButton(btn, { Enabled = item.Enabled ~= false }) -- also redraws now: the dim must not wait for a hover
	return btn
end

-- Build -----------------------------------------------------------------------------------------------------

function View:_buy(btn, item)
	table.insert(
		self._connsBuild,
		btn.Activated:Connect(function()
			if self._onAction then
				self._onAction(item.Id)
			end
		end)
	)
end

-- Die bullet art: the elemental art (Sprites.DieArt) else the Roll glyph tinted with the Display colour.
local function bulletIcon(parent, b, cx: number, cy: number, z: number, bw: number?, bh: number?)
	bw, bh = bw or 40, bh or 30
	if b.Icon == "Crystal" then -- the star fills less of its square than a coin or gem: draw it larger
		bw, bh = bw * 1.15, bh * 1.15
	end
	if b.ArtKey and ART[b.ArtKey] then
		return pic(parent, ART[b.ArtKey], cx, cy, bw, bh, z, "BulletIcon") -- the shard's own icon
	elseif b.RandomRarity and BagSprites["RandomDie" .. b.RandomRarity] then
		return pic(parent, BagSprites["RandomDie" .. b.RandomRarity], cx, cy, bw, bh, z, "BulletIcon")
	elseif b.Icon == "Dice3" then
		local art = Sprites.Dice[Sprites.DieArt[b.DieId or ""] or ""]
		if art then
			return pic(parent, art, cx, cy, bw, bh, z, "BulletIcon")
		end
		local info = Display.Dice[b.DieId or ""]
		local i = pic(parent, ROLL, cx, cy, bw, bh, z, "BulletIcon")
		if info then
			i.ImageColor3 = info.Color
		end
		return i
	end
	return pic(parent, BULLET[b.Icon] or Q.IconChest, cx, cy, bw, bh, z, "BulletIcon")
end

-- Orange "10X VALUE" pill with a dark outline on a card's top right (inside the panel: panels clip their children).
local function valuePill(parent, text: string, rightX: number, z: number)
	local w = math.ceil(Parts.measure(text, 18)) + 22
	local pill = make("Frame", {
		Name = "ValuePill",
		BackgroundColor3 = Color3.fromRGB(255, 168, 28),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(round(rightX), 8),
		Size = UDim2.fromOffset(w, 28),
		ZIndex = z,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
	make("UIStroke", { Color = Color3.fromRGB(70, 36, 8), Thickness = 2.5 }, pill)
	make(
		"UIGradient",
		{ Color = ColorSequence.new(Color3.fromRGB(255, 214, 80), Color3.fromRGB(255, 140, 20)), Rotation = 90 },
		pill
	)
	label(pill, "Text", text, ROLE.bullet, 18, w / 2, 14, w, z + 1)
	return pill
end

-- A bundle card: the art on one side (it alternates down the page), the title, one rarity-tinted cell per reward (quantity
-- tab on top, the reward's art, its name below), then ODDS DETAILS and the price at the bottom.
function View:_drawHero(L, item, y: number, artLeft: boolean)
	local fx = L.fx
	local iconW = math.floor(L.heroH * 0.9) -- every bundle: its picture stands left of the frame, the frame holds just the rewards
	local rowW = L.rowW - iconW
	local panel = Chrome.panel(self._canvas, {
		Name = "Hero",
		Position = UDim2.fromOffset(L.x0 + (if artLeft then iconW else 0), y), -- bundles alternate: picture left, then picture right
		Size = UDim2.fromOffset(rowW, L.heroH),
		ZIndex = 24,
		Radius = 18,
	})
	panel.ClipsDescendants = true -- the glow stays inside the bundle frame
	local cy = L.heroH / 2
	local ox, oy, k = (if artLeft then L.x0 + iconW / 2 else L.x0 + L.rowW - iconW / 2), y + cy, iconW / 300 -- the picture's centre and its width factor (as fx inside the frame)
	for _, d in { iconW * 1.1, iconW * 0.85 } do
		glow(self._canvas, glowKey(item.Art, "GlowLegendary"), ox, oy, d, 25)
	end
	if item.Art == "HeroArt" or item.Art == "MythArt" then
		pic(self._canvas, ART[item.Art], ox, oy, iconW - 8, iconW - 8, 26, "Art")
	elseif ART[item.Extra] then -- a bundle: the random die centred, its shards tucked close around it
		for _, o in { { -88, -26 }, { -78, 46 }, { 88, 20 } } do
			pic(self._canvas, ART[item.Art], ox + o[1] * k, oy + o[2] * k, 74 * k, 74 * k, 26, "Art")
		end
		pic(self._canvas, ART[item.Extra], ox, oy + 2, 150 * k, 150 * k, 27, "Art2")
	else
		art(self._canvas, ART[item.Art], item.Pile, ox, oy + 2, 300 * k, 150 * k, 26)
	end
	sparkles(self._canvas, ox, oy, iconW, iconW * 0.5, 27)
	local textX0 = 26 * fx
	local textW = rowW - 50 * fx
	label(panel, "Title", string.upper(item.Name), ROLE.title, L.titleSize, textX0, 28, textW, 29, 0)
	if item.Value then
		valuePill(panel, item.Value, textX0 + textW, 30)
	end
	local bullets = item.Bullets or {}
	local gap = ShopLogic.HERO_GAP -- the widest bundle (Starter Pack) has HERO_SLOTS cells: every bundle's cells are this one square size
	local cw = ShopLogic.heroCell(rowW, fx)
	local phone = L.fx < 0.85
	local ch, cellY = math.min(108, cw), ShopLogic.HERO_CELL_Y -- square cells
	for i, b in bullets do
		-- the Play menu's reward cell (= the Bag cell): rarity cell + glow, quantity top left (the Bag level's spot), name bottom right
		local cur = CURRENCY[b.Name or ""]
			or (if b.Icon == "RollPotion" or b.Icon == "TabletPotion" then CURRENCY.Potion else nil)
		local col = if cur then cur.Glow else Parts.RarityColor[b.Rarity] or Parts.RarityColor.Common
		local x = textX0 + (i - 1) * (cw + gap)
		local sc = math.clamp(cw / 140, 0.72, 1)
		local function px(n: number): number
			return math.max(1, math.floor(n * sc + 0.5))
		end
		local cg = RarityCell.glow(panel, col, 0, 27)
		cg.Position = UDim2.fromOffset(round(x) - 16, cellY - 16)
		cg.Size = UDim2.fromOffset(cw + 32, ch + 32)
		local cell = make("Frame", {
			Name = "Cell" .. i,
			BackgroundColor3 = Color3.new(1, 1, 1),
			Position = UDim2.fromOffset(round(x), cellY),
			Size = UDim2.fromOffset(cw, ch),
			ZIndex = 28,
		}, panel)
		make("UICorner", { CornerRadius = UDim.new(0, px(14)) }, cell)
		local look = RarityCell.apply(cell, col, px(14), i * 0.2, 3)
		if cur then
			look.P = cur.P
		end
		bulletIcon(cell, b, cw / 2, ch / 2, 29, cw * 0.6, ch * 0.6)
		local qty = label(cell, "Qty", b.Qty or "", ROLE.bullet, px(24), 0, 0, math.floor(cw * 0.6), 30)
		qty.AnchorPoint, qty.TextXAlignment = Vector2.zero, Enum.TextXAlignment.Left
		qty.Position, qty.Size = UDim2.fromOffset(px(9), px(4) - 1), UDim2.fromOffset(math.floor(cw * 0.6), px(28))
		qty.TextSize = px(24)
		local name = string.gsub(b.Name or "", "^%a+ Shard$", "Shard") -- the cell colour already shows the rarity
		local nm = label(cell, "Name", name, ROLE.bullet, px(24), 0, 0, cw - px(12), 30)
		nm.AnchorPoint, nm.TextXAlignment = Vector2.one, Enum.TextXAlignment.Right
		nm.Position, nm.Size = UDim2.new(1, -px(6), 1, -px(3)), UDim2.fromOffset(cw - px(12), px(26))
		Parts.fit(nm, cw - px(14), px(24), 10)
	end
	local rowY = L.heroH - L.heroBtnH - 14
	if item.RandomPool then -- paid random item: the possible outcomes and their odds must be one tap away before purchase
		local odds = Parts.button(panel, {
			Name = "Odds",
			Style = "Purple",
			Label = "ODDS DETAILS",
			TextSize = if phone then 14 else 18,
			Size = UDim2.fromOffset(
				if phone then math.min(130, math.floor(textW * 0.5)) else 170,
				if phone then 26 else 34
			),
		})
		odds.AnchorPoint = Vector2.new(0, 0.5)
		odds.Position = UDim2.fromOffset(round(textX0), rowY + L.heroBtnH / 2)
		odds.ZIndex, odds.Label.ZIndex = 30, 31
		table.insert(
			self._connsBuild,
			odds.Activated:Connect(function()
				self:_showOdds(item)
			end)
		)
	end
	local bw = L.heroBw
	local priceX = textX0 + (textW - bw) / 2 -- centred under the reward cells
	if item.RandomPool and priceX < textX0 + (if phone then 138 else 178) then
		priceX = textX0 + textW - bw -- no room beside the ODDS button: the price goes to the right edge
	end
	local btn = priceButton(panel, item, ROLE.heroPrice, L.heroPriceSize, L.heroIcon, priceX, rowY, bw, L.heroBtnH, 30)
	self:_buy(btn, item)
end

-- 100 / n as a percentage with up to four decimals, trailing zeros dropped: 3 -> "33.3333%", 4 -> "25%".
local function oddsText(n: number): string
	local s = string.format("%.4f", 100 / n)
	s = string.gsub(s, "0+$", "")
	s = string.gsub(s, "%.$", "")
	return s .. "%"
end

-- Odds popup of a paid random item: every possible die with its probability (equal odds, so one line says it for the list).
function View:_hideOdds()
	if self._odds then
		self._odds:Destroy()
		self._odds = nil
	end
end

function View:_showOdds(item)
	self:_hideOdds()
	local pool = item.RandomPool
	local n = math.max(#pool, 1)
	local z = 60
	local back = make("TextButton", {
		Name = "OddsBackdrop",
		Text = "",
		AutoButtonColor = false,
		Active = true,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z,
	}, self._slot)
	back.Activated:Connect(function()
		self:_hideOdds()
	end)
	self._odds = back
	local rounded = math.abs(tonumber(string.format("%.4f", 100 / n)) * n - 100) > 1e-9
	local listH = math.min(n, 6) * 38
	local panelH = 150 + listH + (if rounded then 34 else 0)
	local panel = Chrome.panel(back, {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(380, panelH),
		ZIndex = z + 1,
		Radius = 18,
	})
	make("TextButton", { -- a tap on the panel must not reach the backdrop
		Name = "Sink",
		Text = "",
		AutoButtonColor = false,
		Active = true,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 1,
	}, panel)
	Parts.text(panel, {
		Name = "Title",
		Text = string.upper(item.Name) .. " ODDS",
		TextSize = 28,
		Size = UDim2.new(1, -24, 0, 36),
		Position = UDim2.fromOffset(12, 10),
		ZIndex = z + 3,
	}, 3)
	Parts.text(panel, {
		Name = "Sub",
		Text = `Random die. Odds for each die listed below: {oddsText(n)}`,
		TextSize = 18,
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.fromOffset(12, 50),
		ZIndex = z + 3,
	}, 2)
	local list = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(16, 84),
		Size = UDim2.new(1, -32, 0, listH),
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
			TextSize = 14,
			TextWrapped = true,
			Size = UDim2.new(1, -32, 0, 30),
			Position = UDim2.fromOffset(16, 90 + listH),
			ZIndex = z + 3,
		}, 1)
	end
	local close = Parts.button(panel, {
		Name = "Close",
		Style = "Grey",
		Label = "CLOSE",
		TextSize = 26,
		Size = UDim2.fromOffset(160, 44),
	})
	close.AnchorPoint = Vector2.new(0.5, 1)
	close.Position = UDim2.new(0.5, 0, 1, -16)
	close.ZIndex, close.Label.ZIndex = z + 3, z + 4
	close.Activated:Connect(function()
		self:_hideOdds()
	end)
end

-- A card: Full offer panel (tall, text column right of the art) or a gem pack (short).
-- Card height: offer 155 with the price pill at 97; pack 138 with the pill at 84, under the name and the two-line FIRST BUY note; taller only for a 44 real px pill.
local function cardH(L, pack: boolean): number
	return if pack then PACK_H + math.max(0, L.btnH - BTN_H) else math.max(OFFER_H, 97 + L.btnH + 12)
end

-- A product card's whole frame in the Bag's animated reward-cell look: grey Common by default, the currencies keep their colours.
local function cardLook(panel, item)
	local cur = if string.find(item.Art, "Gem")
		then CURRENCY.Gems
		elseif string.find(item.Art, "Gold") or item.Art == "Coin" then CURRENCY.Gold
		elseif string.find(item.Art, "Trait") then CURRENCY["Trait Crystals"]
		else nil
	local look = RarityCell.apply(panel, if cur then cur.Glow else Parts.RarityColor.Common, 16, 0, 3)
	if cur then
		look.P = cur.P
	end
end

-- The radial glow behind a product's art, always the grey Common one.
local function commonGlow(panel, key: string, cx: number, cy: number, d: number)
	for _ = 1, 2 do
		glow(panel, key, cx, cy, d, 25).ImageColor3 = Parts.RarityColor.Common
	end
end

-- Gem pack card (reference layout): name and "Instantly receive" line top left, the art on the right, a full-width price button below.
function View:_drawPack(L, panel, item, w: number, h: number)
	local btnH = math.max(30, L.btnH - 10) -- a slim price button: the art takes the room
	local artCx, cy = w * 0.5, (h - btnH - 12) / 2 + 2 -- the art sits in the card's centre, over the name if need be
	commonGlow(panel, glowKey(item.Art, "GlowMythic"), artCx, cy, math.min(w * 0.64, 270))
	local u = 1.15
	if item.Art == "Gems3" then
		local gl = pic(panel, ICON.Gems, artCx - 36 * u, cy + 16 * u, 56 * u, 56 * u, 26, "GemL")
		local gr = pic(panel, ICON.Gems, artCx + 36 * u, cy + 16 * u, 56 * u, 56 * u, 26, "GemR")
		gl.Rotation, gr.Rotation = -14, 14
		gl.ImageColor3, gr.ImageColor3 = Color3.fromRGB(205, 195, 225), Color3.fromRGB(205, 195, 225)
		pic(panel, ICON.Gems, artCx, cy - 8 * u, 80 * u, 80 * u, 27, "Art")
	else
		local single = item.Art == "Gem" or item.Art == "Coin" or item.Art == "TraitCrystal" -- a lone icon fills its box: draw it smaller
		art(
			panel,
			ART[item.Art] or ART.GemBag,
			item.Pile,
			artCx,
			cy,
			if single then 124 else 190,
			if single then 112 else 170,
			26
		)
	end
	sparkles(panel, artCx, cy, 190, 170, 27)
	local textW = w * 0.5
	local size = math.min(L.packSize + 4, Parts.fitSize(item.Name, textW, 40, ROLE.pack[2]))
	label(panel, "Name", item.Name, ROLE.pack, size, 14, 26, textW, 29, 0)
	label(
		panel,
		"Desc1",
		"Instantly receive +" .. item.Name .. "!",
		ROLE.bullet,
		15,
		14,
		26 + size * 0.5 + 12,
		textW,
		29,
		0
	)
	local bw = math.floor(w * 0.6)
	local btn = priceButton(
		panel,
		item,
		ROLE.price,
		L.priceSize,
		math.floor(btnH * 0.64),
		math.floor((w - bw) / 2),
		h - btnH - 10,
		bw,
		btnH,
		30
	)
	self:_buy(btn, item)
end

function View:_drawCard(L, item, x: number, y: number, pack: boolean, w: number, bw: number)
	local fx = L.fx
	local h = cardH(L, pack)
	local panel = Chrome.panel(self._canvas, {
		Name = (if pack then "Pack_" else "Offer_") .. item.Id,
		Position = UDim2.fromOffset(round(x), y),
		Size = UDim2.fromOffset(round(w), h),
		ZIndex = 24,
		Radius = 16,
	})
	panel:SetAttribute("OfferId", item.Id)
	cardLook(panel, item)
	panel.ClipsDescendants = true -- the glow stays inside the card frame
	if item.Value then
		valuePill(panel, item.Value, w - 8, 30)
	end
	if pack then
		return self:_drawPack(L, panel, item, w, h)
	end
	local artZone = (if pack then 129 else 162) * fx -- the pill and text column start here (mockup card x 129 / 162)
	local colCx = artZone + (w - (if pack then 8 else 15) - artZone) / 2
	local artCx = artZone / 2 + 2
	local cy = h / 2
	local gd = math.min(if pack then 150 else 190, 2 * (artCx - 6))
	commonGlow(panel, glowKey(item.Art, "GlowLegendary"), artCx, cy, gd)
	local aw, ah = (if pack then 108 else 133) * fx, if pack then 96 else 123
	if item.Art == "Coin" or item.Art == "Gem" or item.Art == "TraitCrystal" then -- a lone icon fills its box: draw it smaller
		aw, ah = aw * 0.68, ah * 0.68
	end
	if item.Art == "Gems3" then -- three HUD gems: the big one over two tilted, darker ones
		local u = 0.77 -- the mockup's trio: 98 x 69
		local gl = pic(panel, ICON.Gems, artCx - 36 * u, cy + 16 * u, 56 * u, 56 * u, 26, "GemL")
		local gr = pic(panel, ICON.Gems, artCx + 36 * u, cy + 16 * u, 56 * u, 56 * u, 26, "GemR")
		gl.Rotation, gr.Rotation = -14, 14
		gl.ImageColor3, gr.ImageColor3 = Color3.fromRGB(205, 195, 225), Color3.fromRGB(205, 195, 225)
		pic(panel, ICON.Gems, artCx, cy - 8 * u, 80 * u, 80 * u, 27, "Art")
	else
		art(panel, ART[item.Art] or ART.GemBag, item.Pile, artCx, cy, aw, ah, 26)
	end
	sparkles(panel, artCx, cy, aw, ah, 27)
	local role = if pack then ROLE.pack else ROLE.name
	local nameY = if item.Struck then 20 else if pack then 24 else 25
	local nameText = if pack then item.Name else string.upper(item.Name)
	local nameSize = if pack then L.packSize else L.nameSize
	local nameCx, nameW = colCx, w - artZone + 12 * fx
	local firstTag = item.Struck ~= nil and item.Desc == "FIRST TIME" -- first-buy pack: the tag sits left of the new amount, on its row
	if firstTag then -- the new amount sits right over the crossed-out one ("3k Gems" is centred below); FIRST TIME sits on its left, same size
		local amountW = Parts.measure(nameText, nameSize)
		local oldW = Parts.measure(string.match(item.Struck, "^%S+") or item.Struck, nameSize)
		local oldLeft = colCx - Parts.measure(item.Struck, nameSize) / 2
		nameCx, nameW = oldLeft + oldW / 2, amountW + 8
		local tagRight = nameCx - amountW / 2 - 8
		local tagSize = nameSize -- exactly the amount's font and size; it may overlap the art
		local tagW = Parts.measure("FIRST TIME", tagSize)
		label(panel, "Desc1", "FIRST TIME", role, tagSize, tagRight - tagW / 2, nameY, tagW + 8, 29)
	end
	if pack then
		label(panel, "Name", nameText, role, nameSize, nameCx, nameY, nameW, 29)
	else -- Gold / shard cards: the name starts at the left of the text column (the value pill may overlap its right end)
		label(panel, "Name", nameText, role, nameSize, artZone + 4 * fx, nameY, nameW, 29, 0)
	end
	if item.Struck then -- first time: the real (doubled) amount above, the normal amount crossed out in red under it
		local struck = label(panel, "Struck", item.Struck, role, L.packSize, colCx, 43, w - artZone + 12 * fx, 29)
		struck.TextColor3 = Color3.new(1, 1, 1)
		struck.RichText = true -- the crossed-out amount stays grey, the currency word is white
		local amount, word = string.match(item.Struck, "^(%S+)%s+(.+)$")
		if amount then
			struck.Text = `<font color="#BEBEC6">{amount}</font> {word}`
		end
		-- the line crosses only the amount ("1k"), not the currency word; the text is centred, so offset from its left edge
		local full = Parts.measure(item.Struck, struck.TextSize)
		local tw = Parts.measure(string.match(item.Struck, "^%S+") or item.Struck, struck.TextSize) + 8
		local slash = make("Frame", {
			Name = "Cross",
			BackgroundColor3 = Color3.fromRGB(255, 52, 52),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(round(colCx - full / 2 + (tw - 8) / 2), 43),
			Size = UDim2.fromOffset(round(tw), 4),
			Rotation = -14,
			ZIndex = 30,
		}, panel)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, slash)
	end
	for n, line in string.split(item.Desc or "", "\n") do -- the Catalog gives no description today; the mockup's two lines at y 57 / 77
		if line ~= "" and not firstTag then
			label(
				panel,
				"Desc" .. n,
				line,
				ROLE.bullet,
				20,
				colCx,
				(if item.Struck then 64 elseif pack then 47 else 57) + (n - 1) * 19,
				w - artZone,
				29
			)
		end
	end
	local btn = priceButton(
		panel,
		item,
		ROLE.price,
		L.priceSize,
		L.cardIcon,
		colCx - bw / 2,
		if pack then 84 else 97,
		bw,
		L.btnH,
		30
	)
	self:_buy(btn, item)
end

function View:_drawNotice(L, sec, y: number, height: number)
	local panel = Chrome.strip(self._canvas, {
		Name = sec.Kind,
		Position = UDim2.fromOffset(L.x0, y),
		Size = UDim2.fromOffset(L.rowW, height),
		ZIndex = 24,
	})
	local text = if sec.Kind == "Loading" then sec.Heading else "Coming soon"
	local size = roleSize(ROLE.soonSub, { text }, L.rowW - 24, L.k)
	label(panel, "Notice", text, ROLE.soonSub, size, L.rowW / 2, height / 2, L.rowW - 24, 29)
end

local function strings(items, f)
	local out = {}
	for _, it in items do
		table.insert(out, f(it))
	end
	return out
end

-- One layout for every size: the slot's width scales the x positions (fx), heights and text sizes stay; price buttons grow to 44 real px.
function View:_build()
	local slot, k = self._slot, self._k
	K = k
	local W, H = slot.Size.X.Offset, slot.Size.Y.Offset
	if W <= 0 or H <= 0 or not self._canvas.Parent then
		return
	end
	for _, conn in self._connsBuild do
		conn:Disconnect()
	end
	table.clear(self._connsBuild)
	if self._fill then
		self._fill:Cancel()
		self._fill = nil
	end
	for _, ch in self._canvas:GetChildren() do
		ch:Destroy()
	end
	-- Cards inside (or just around) the scroll window draw now; the rest fill in over the next frames. All cards are
	-- absolutely placed and the canvas height is set below, so the layout never moves while they arrive.
	local lazy = {}
	local winTop = self._scroll.CanvasPosition.Y
	local function emit(top: number, height: number, draw: () -> ())
		if top < winTop + H * 1.25 and top + height > winTop - H * 0.25 then
			draw()
		else
			table.insert(lazy, draw)
		end
	end
	local sections = self._sections
	self._bar.Layout(H, BAR_W, 4)
	local L = { W = W, H = H, k = k }
	local reserve = if W < 1068 then 18 else 0 -- narrower slots keep a lane for the scroll bar
	L.rowW = math.min(ROW_W, W - 10 - reserve)
	L.fx = L.rowW / ROW_W
	L.x0 = if reserve > 0 then 5 else math.floor((W - L.rowW) / 2)
	L.btnH = math.max(BTN_H, math.ceil(44 / k)) -- >= 44 real px
	L.heroBtnH = math.max(54, L.btnH)
	L.heroBw = math.floor(211 * L.fx)
	-- phones: a shorter bundle card (the cells are squares), but never so short that the price row overlaps the cells
	local heroBase = if L.fx < 0.85 then 200 else HERO_H
	L.heroH = ShopLogic.heroHeight(heroBase, L.rowW - math.floor(heroBase * 0.9), L.fx, L.heroBtnH) -- cells measured at the base picture width: the real one is wider, so its cells are never taller
	L.cols = 3
	L.colW = (L.rowW - 2 * ROW_GAP) / 3
	-- text sizes: one per role across everything it labels
	local hero, offers, packs = nil, {}, {}
	for _, sec in sections do
		if sec.Kind == "Hero" then
			hero = sec.Items[1]
		elseif sec.Kind == "Cards" and (sec.Heading == "GEMS" or sec.Heading == "TRAIT CRYSTALS") then
			packs = table.clone(packs)
			table.move(sec.Items, 1, #sec.Items, #packs + 1, packs)
		elseif sec.Kind == "Cards" then
			offers = table.clone(offers)
			table.move(sec.Items, 1, #sec.Items, #offers + 1, offers) -- OFFERS and GAMEPASSES share the card role sizes
		end
	end
	local fx = L.fx
	if hero then
		L.titleSize = roleSize(ROLE.title, { string.upper(hero.Name) }, 300 * fx, k)
		L.bulletSize = roleSize(
			ROLE.bullet,
			strings(hero.Bullets or {}, function(b)
				return b.Text
			end),
			224 * fx,
			k
		)
		L.heroIcon = math.floor(L.heroBtnH * 0.6)
		L.heroPriceSize =
			roleSize(ROLE.heroPrice, { ShopLogic.priceText(hero.Price) }, L.heroBw - 20 - L.heroIcon * 1.3, k)
	end
	L.packW = (L.rowW - 2 * ROW_GAP) / 3 -- reference: 3 pack columns, the last row wider
	local textW = L.colW - 8 - 150 * fx
	local packTextW = L.packW * 0.5
	L.nameSize = roleSize(
		ROLE.name,
		strings(offers, function(i)
			return string.upper(i.Name)
		end),
		textW,
		k
	)
	L.packSize = roleSize(
		ROLE.pack,
		strings(packs, function(i)
			return i.Name
		end),
		packTextW,
		k
	)
	local all = {}
	for _, i in offers do
		table.insert(all, ShopLogic.priceText(i.Price))
	end
	for _, i in packs do
		table.insert(all, ShopLogic.priceText(i.Price))
	end
	L.cardIcon = math.floor(L.btnH * 0.64)
	L.priceSize = roleSize(ROLE.price, all, 118 * fx - 16 - L.cardIcon * 1.3, k)
	local y = 4
	local heroes = 0
	for _, sec in sections do
		local head = if sec.Kind == "Hero" then sec.Title elseif sec.Kind ~= "Loading" then sec.Heading else nil
		if head then
			local titleSize = roleSize(ROLE.name, { head }, L.rowW - 12, k)
			local rec = HEAD_ICON[head]
			local iconH = if rec then math.floor(titleSize * 1.5) else 0
			local textX = L.x0 + 4 + (if rec then iconH + 10 else 0)
			if rec then
				pic(self._canvas, rec, L.x0 + 4 + iconH / 2, y + iconH / 2, iconH, iconH, 29, "SectionIcon")
			end
			label(self._canvas, "Section_" .. head, head, ROLE.name, titleSize, textX, y + iconH / 2, L.rowW - 8, 29, 0)
			local lineX = textX + Parts.measure(head, titleSize) + 14
			local rule = make("Frame", { -- the rule after the title
				Name = "SectionLine",
				BackgroundColor3 = Color3.fromRGB(150, 130, 220),
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(lineX, y + iconH / 2 - 1),
				Size = UDim2.fromOffset(math.max(0, L.x0 + L.rowW - 4 - lineX), 3),
				ZIndex = 29,
			}, self._canvas)
			make("UIGradient", { -- the rule fades out towards the right
				Transparency = NumberSequence.new(0, 1),
			}, rule)
			y += math.max(titleSize, iconH) + 8
		end
		if sec.Kind == "Hero" then
			heroes += 1
			local hy, odd = y, heroes % 2 == 1
			emit(hy, L.heroH, function()
				self:_drawHero(L, sec.Items[1], hy, odd)
			end)
			y += L.heroH
		elseif sec.Kind == "Loading" or sec.Kind == "Soon" then
			local h = math.max(54, math.ceil(34 / k))
			self:_drawNotice(L, sec, y, h)
			y += h
		else
			local items = sec.Items or {}
			local pack = sec.Heading == "GEMS" or sec.Heading == "TRAIT CRYSTALS"
			local labelW = 0
			for _, it in items do
				if it.Label then
					labelW = math.max(labelW, Parts.measure(it.Label, 18) + 28)
				end
			end
			local cw = if pack then L.packW else L.colW
			local colText = cw - (if pack then 8 else 15) - (if pack then 129 else 162) * fx
			local bw = math.floor(math.min(colText, math.max((if pack then 118 else 167) * fx, labelW)))
			local columns = 3
			local h = cardH(L, pack)
			local n = #items
			local gap = if pack then PACK_GAP else ROW_GAP -- the reference spaces its gem cards wide
			for j, item in items do
				local row, col = (j - 1) // columns, (j - 1) % columns
				local inRow = math.min(columns, n - row * columns)
				local w = if pack then (L.rowW - (inRow - 1) * gap) / inRow else cw -- gem packs: the last row's cards widen to fill it
				local cx, cy = L.x0 + col * (w + gap), y + row * (h + gap)
				emit(cy, h, function()
					self:_drawCard(L, item, cx, cy, pack, w, bw)
				end)
			end
			y += math.ceil(n / columns) * (h + gap) - gap
		end
		y += ROW_GAP
	end
	local canvasH = math.ceil(y - ROW_GAP + 6)
	self._canvas.Size = UDim2.new(1, 0, 0, canvasH)
	self._bar.Track.Visible = canvasH > H
	if #lazy > 0 then
		self._fill = LazyFill.run(self._scroll, lazy, function(draw)
			draw()
		end)
	end
end

-- Public ----------------------------------------------------------------------------------------------------

function View.new(slot)
	local self = setmetatable({}, View)
	self._conns, self._connsBuild, self._sections, self._slot, self._k = {}, {}, {}, slot, 1
	local scroll = make("ScrollingFrame", {
		Name = "ShopScroll",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0, -- the styled bar replaces the native one; wheel, touch and drag still scroll
		ScrollBarImageTransparency = 1,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(0, -UP), -- the page starts a little higher in the window (desktop and phone)
		Size = UDim2.new(1, 0, 1, UP),
		ZIndex = slot.ZIndex + 1,
	}, slot)
	local canvas = make(
		"Frame",
		{ Name = "Canvas", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), ZIndex = scroll.ZIndex },
		scroll
	)
	self._scroll, self._canvas = scroll, canvas
	self._bar = Parts.scrollBar(slot, scroll, scroll.ZIndex + 8)
	local pending = false
	local scaleSeen = {}
	local function rebuild()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			if not scroll.Parent then
				return
			end
			local k = 1
			local a = slot
			while a and a.Name ~= "Root" do -- real px per design px: every UIScale above the slot except the open animation's Pop
				for _, ch in a:GetChildren() do
					if ch:IsA("UIScale") and ch.Name ~= "Pop" then
						k *= ch.Scale
						if not scaleSeen[ch] then -- a later scale change (window resize) must rebuild: k sizes the hit boxes
							scaleSeen[ch] = true
							table.insert(self._conns, ch:GetPropertyChangedSignal("Scale"):Connect(rebuild))
						end
					end
				end
				a = a.Parent
			end
			self._k = math.max(k, 0.01)
			self:_build()
		end)
	end
	self._rebuild = rebuild
	table.insert(self._conns, slot:GetPropertyChangedSignal("Size"):Connect(rebuild))
	table.insert(self._conns, slot:GetAttributeChangedSignal("Compact"):Connect(rebuild))
	rebuild()
	return self
end

function View:SetSections(sections, keepScroll: boolean?)
	self._sections = sections
	if not keepScroll then
		self._scroll.CanvasPosition = Vector2.zero
	end
	self._rebuild()
end

function View:OnAction(cb)
	self._onAction = cb
end

function View:Destroy()
	if self._fill then
		self._fill:Cancel()
		self._fill = nil
	end
	for _, conn in self._conns do
		conn:Disconnect()
	end
	for _, conn in self._connsBuild do
		conn:Disconnect()
	end
	table.clear(self._conns)
	table.clear(self._connsBuild)
	self._bar.Track:Destroy()
	self._scroll:Destroy()
end

return View
