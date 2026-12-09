-- Play menu view, two pages in the shared window's content box (the Shell draws the title, close X and the WORLDS / 1v1 tabs):
--   WORLDS: world banner cards | first-time milestones | selected world, repeat rewards, START
--   1v1:    DR leaderboard | trophy road (scrolls) | your rank, DR, progress, streak, 1V1 RANKED ready button
-- Visual only. Design px under the shell's UIScale; one layout path from the slot's Size offset (1068 x 507 at the Full tier,
-- smaller on phones, where the lists and the right column scroll). Fixed-shape art is drawn whole at its native aspect.
-- View.new(slot) -> :SetPage(1|2) :SetWorlds(list) :SetSelected(id) :SetMilestones(rows) :SetRepeat(tiles, boss)
--   :SetStartState("Ready"|"Busy"|"Disabled") :OnSelect(cb(id)) :OnLocked(cb(id)) :OnStart(cb()) :OnClaim(cb(row))
--   :SetScroll(0) :Destroy()
-- worlds = PlayLogic.worlds, rows = PlayLogic.milestones, tiles / boss = PlayLogic.repeatTiles.

local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent.Parent.UiKit)
local Parts = require(script.Parent.Parent.Bag.Parts)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local RarityCell = require(script.Parent.Parent.RarityCell)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local Draw = require(script.Parent.Parent.QuestLog.Draw)
local Shared = require(script.Parent.Parent.SharedSprites)
local Sprites = require(script.Parent.Parent.Sprites)
local PlaySprites = require(script.Parent.PlaySprites)
local PlayLogic = require(script.Parent.PlayLogic)
local RatingLogic = require(script.Parent.Parent.RatingLogic)
local RankSprites = require(script.Parent.Parent.RankSprites)
local BagSprites = require(script.Parent.Parent.Bag.BagSprites)
local QuestLogic = require(script.Parent.Parent.QuestLog.QuestLogic)

local Q = Draw.Q
local make = UiKit.make

local WHITE = Color3.new(1, 1, 1)
local YELLOW_HEX = "#FDEA0A"
local GREY = Color3.fromRGB(150, 150, 160)
local ORANGE = Color3.fromRGB(248, 130, 20)
local function rankTint(rank: string): Color3
	local c = RatingLogic.rankColor(rank)
	return Color3.fromRGB(c[1], c[2], c[3])
end
local GLOW_IN = Color3.fromRGB(253, 239, 10)
local GLOW_OUT = Color3.fromRGB(245, 119, 3)

local function whole(size: Vector2) -- sprite record whose ink is the whole (tight) export
	return { Size = size, Ink = Rect.new(0, 0, size.X, size.Y) }
end
-- Gold / Gems always draw the HUD's currency sprites (owner rule); the sizes are the Shared_Coin / Shared_Gem exports.
local COIN = { Image = Sprites.Coin, Size = Shared.Coin.Size, Ink = whole(Shared.Coin.Size).Ink }
local GEM = { Image = Sprites.Gem, Size = Shared.Gem.Size, Ink = whole(Shared.Gem.Size).Ink }
local ICON = { -- PlayLogic icon keys
	Coin = COIN,
	Gem = GEM,
	IconCrystals = PlaySprites.Crystals,
	Crown = PlaySprites.CrownGems,
	Potion = Q.Potion, -- no new-art potion, die or XP icon on the Play sheets: the existing ones stay
	IconGalaxyDie = Q.IconGalaxyDie,
	BadgeXp = Q.BadgeXp,
	WaveRegular = Sprites.Wave.Regular, -- tooltip pay lines: the wave-kind skulls
	WaveElite = Sprites.Wave.Elite,
	WaveBoss = Sprites.Wave.Boss,
}
local BANNER = {
	DiceKingdom = "BannerDice",
	FrostPeaks = "BannerFrost",
	MagmaCitadel = "BannerMagma",
	ShadowRealm = "BannerShadow",
}
local ASP = 413 / 173 -- world banner aspect (w / h)
local START_ASP = 458 / 120
local btnAsp = START_ASP -- phones: a chunkier pill (set per build), the slim art ratio leaves SOLO / CO-OP too small to hit
local MIN_CARD = 76 -- smallest card height before the list scrolls

local round = UiKit.round

local K = 1 -- real px per design px under the shell's UIScales (set per build): text is measured at its real size

local function measure(str: string, size: number): number
	return TextService:GetTextSize(str, size * K, Enum.Font.FredokaOne, Vector2.new(1e5, 1e5)).X / K
end

local function floorSize(): number -- the 12 real px text floor, in design px
	return math.min(math.ceil(12 / K), 14) -- capped: on a phone the text shrinks to fit rather than overflow
end

local function fitSize(str: string, w: number, size: number, min: number): number
	while size > min and measure(str, size) > w do
		size -= 1
	end
	return size
end

-- Live text in a box (centred, or left-anchored with AX = 0); shrinks to fit w, below Min only as a last resort (never "...").
local function label(parent, o)
	local l = Parts.text(parent, {
		Name = o.Name or "Text",
		Text = o.Text,
		RichText = o.Rich,
		TextSize = o.Size,
		TextColor3 = o.Color or WHITE,
		AnchorPoint = Vector2.new(o.AX or 0.5, 0.5),
		Position = UDim2.fromOffset(round(o.X), round(o.Y)),
		Size = UDim2.fromOffset(round(o.W), round(o.H or o.Size * 1.25)),
		TextXAlignment = if o.AX == 0 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		ZIndex = o.Z or parent.ZIndex + 1,
	}, o.Stroke or 3)
	l.TextTruncate = Enum.TextTruncate.None
	local plain = o.Plain or o.Text
	local size = if o.Fixed then o.Size else fitSize(plain, o.W * 0.95, o.Size, o.Min or floorSize())
	local w = 0
	for line in string.gmatch(plain, "[^\n]+") do -- a broken line only needs its widest part to fit (a 2-line popup row was shrunk as if it were one line)
		w = math.max(w, measure(line, size))
	end
	if w > o.W * 0.97 then
		size = math.max(8, math.floor(size * o.W * 0.97 / w))
	end
	l.TextSize = size
	return l
end

-- Sprite drawn by its ink, centred at (cx, cy), fitted into maxW x maxH at its own aspect (never stretched).
-- Rank emblem record for RankSprites[key] (e.g. "Bronze2"): tight art, so no Ink.
local function emblem(key: string)
	local e = RankSprites[key]
	return { Image = e.Image, Size = Vector2.new(e.W, e.H) }
end

local function icon(parent, r, cx, cy, maxW, maxH, z)
	if not r.Ink then -- Shared_* records carry only Image and Size: their exports are tight, so the ink is the whole image
		r = { Image = r.Image, Size = r.Size, Ink = Rect.new(0, 0, r.Size.X, r.Size.Y) }
	end
	local img = Draw.img(parent, { Name = "Icon", ZIndex = z or parent.ZIndex + 1 })
	local w, h = Draw.fitIn(r, maxW, maxH)
	return Draw.apply(img, r, cx, cy, w, h)
end

local function scroll(parent, name, x, y, w, h)
	return make("ScrollingFrame", {
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Chrome.Light,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		ZIndex = parent.ZIndex + 1,
	}, parent)
end

-- Selected card outline: one live stroke hugging the card (rounded like the art).
local function bloom(host, x, y, w, h, radius, z)
	local f = make("Frame", {
		Name = "Selected",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = z + 2,
	}, host)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, f)
	make("UIStroke", {
		Color = GLOW_IN:Lerp(GLOW_OUT, 0.4),
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, f)
end

-- The big green button (Play_Start art, live label): normal / hover / pressed (Parts.interact) and disabled (dim).
local function bigButton(
	parent,
	text: string,
	w: number,
	h: number,
	cx: number,
	cy: number,
	z: number,
	sizeText: string? -- the widest label a live button can show (the Duel timer); also means no play arrow
)
	w = round(w)
	h = math.min(round(h), round(w / btnAsp)) -- the old art's proportions: a slim pill, not a slab
	local size = fitSize(sizeText or text, w * (if sizeText then 0.8 else 0.55), math.floor(h * 0.5), 8)
	local btn = Parts.button(parent, {
		Name = "Start",
		Style = "Green",
		Label = text,
		Icon = if sizeText then nil else PlaySprites.PlayArrow,
		TextSize = size,
		Size = UDim2.fromOffset(w, h),
	})
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.Position = UDim2.fromOffset(round(cx), round(cy))
	btn.ZIndex = z
	btn.Label.ZIndex = z + 1 -- children were made at the default ZIndex: lift them above the button body
	local ic = btn:FindFirstChild("Icon")
	if ic then
		ic.ZIndex = z + 1
	end
	btn:SetAttribute("TextFixed", size) -- one size even when the label changes
	btn.Label.TextSize = size
	btn.Label.TextTruncate = Enum.TextTruncate.None
	return btn, function(on: boolean)
		Parts.setButton(btn, { Enabled = on })
	end, btn.Label
end

local View = {}
View.__index = View

-- Column shares of the free width (the WORLDS mockup, 331 / 399 / 333 of 1060); the 1v1 page uses the same three frames.
local SHARE = { 0.312, 0.316 }
local PHONE_RANKS = { 0.25, 0.29 } -- the phone 1v1 page: a wider road between slimmer side columns
local function compute(W: number, H: number, ranks: boolean?)
	local gap = 8
	local sh = if ranks and H < 440 then PHONE_RANKS else SHARE
	local lw, rw = round((W - 2 * gap) * sh[1]), round((W - 2 * gap) * sh[2])
	return {
		W = W,
		H = H,
		gap = gap,
		lw = lw,
		rw = rw,
		mid = W - lw - rw - 2 * gap,
		midX = lw + gap,
		rightX = W - rw,
		y = 3,
		h = H - 9,
	}
end

local function panel(self, name: string, x: number, w: number)
	local L = self._L
	return Chrome.panel(self._root, {
		Name = name,
		Position = UDim2.fromOffset(x, L.y),
		Size = UDim2.fromOffset(w, L.h),
		ZIndex = self._root.ZIndex + 1,
	})
end

-- Panel header: gold trophy + title, centred on the panel; the bar under it is the list's top.
local HEAD_H = 56
local function header(pnl, text: string, w: number)
	local size = fitSize(text, w - 90, 30, floorSize())
	local tw = measure(text, size)
	local ts = 38
	-- trophy + title are one group, centred in the panel and never starting left of its edge
	local start = math.max(4, (w - (ts + 6 + tw)) / 2)
	icon(pnl, PlaySprites.Trophy, start + ts / 2, HEAD_H / 2, ts, ts)
	label(pnl, {
		Name = "Title",
		Text = text,
		Size = size,
		Fixed = true,
		X = start + ts + 6 + tw / 2,
		Y = HEAD_H / 2,
		W = tw + 12,
	})
end

-- WORLDS: left column ---------------------------------------------------------------------------------------

local function bestPill(card, wd, h: number, z: number, maxW: number)
	local ph = round(h * 0.27)
	local size = math.min(round(ph * 0.62), 24)
	local crownW = round(ph * 0.95)
	local pad = 10
	local form
	for _, f in { "full", "short", "min" } do
		form = f
		if measure(PlayLogic.bestWaveText(wd.Best, f), size) + crownW + 2 * pad + 8 <= maxW then
			break
		end
	end
	local plain = PlayLogic.bestWaveText(wd.Best, form)
	local num = if wd.Best == "--" then wd.Best else `<font color="{YELLOW_HEX}">{wd.Best}</font>`
	local rich = PlayLogic.bestWaveText(wd.Best, form, num)
	size = fitSize(plain, maxW - crownW - 2 * pad - 8, size, 8)
	local pw = math.min(maxW, round(measure(plain, size) + crownW + 2 * pad + 8))
	local x, y = 8, h - ph - 8
	local pill = make("ImageLabel", {
		Name = "BestPill",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(pw, ph),
		ZIndex = z,
	}, card)
	Parts.skinH(pill, Shared.PillGreen, ph)
	icon(pill, PlaySprites.Crown, pad + crownW / 2, ph / 2, crownW, ph * 0.8, z + 1)
	label(pill, {
		Name = "BestText",
		Text = rich,
		Plain = plain,
		Rich = true,
		Size = size,
		Fixed = true,
		AX = 0,
		X = pad + crownW + 4,
		Y = ph / 2 - 1,
		W = pw - crownW - pad - 8,
		Stroke = 2,
		Z = z + 1,
	})
end

function View:_buildLeft(pnl)
	local L = self._L
	local worlds = self._worlds
	local pad, cgap = 15, 12
	if L.h < 440 then -- phones: the cards sit snug in the frame
		pad, cgap = 7, 6
	end
	local n = math.max(1, #worlds)
	local cw = L.lw - 2 * pad
	local fit = (L.h - 2 * pad - (n - 1) * cgap) / n
	local ch = math.min(cw / ASP, math.max(fit, MIN_CARD)) -- D4: the banner scales uniformly to the card width, the card clips its height
	local list = scroll(pnl, "Cards", 0, 0, L.lw, L.h)
	local x = (L.lw - cw) / 2
	local namesSize = round(ch * 0.22)
	for _, wd in worlds do
		namesSize = fitSize(wd.Name, cw - 24, namesSize, floorSize())
	end
	local sel = self._selected
	for i, wd in worlds do
		local y = pad + (i - 1) * (ch + cgap)
		local card = make("ImageButton", {
			Name = "Card_" .. wd.Id,
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(cw, ch),
			ZIndex = list.ZIndex + 3,
		}, list)
		make("UICorner", { CornerRadius = UDim.new(0, cw * 0.05) }, card)
		local banner = PlaySprites[BANNER[wd.Id]]
		local art = make("ImageLabel", {
			Name = "Art",
			BackgroundTransparency = 1,
			Image = banner.Image,
			-- top crop of the banner (the key art, Frost's die, sits in its top half) so the art itself carries the rounded corners
			ImageRectOffset = Vector2.zero,
			ImageRectSize = Vector2.new(banner.Size.X, banner.Size.Y * math.min(1, ch / (cw / ASP))),
			Size = UDim2.fromOffset(cw, ch),
			ZIndex = card.ZIndex,
		}, card)
		make("UICorner", { CornerRadius = UDim.new(0, cw * 0.05) }, art)
		if wd.Id == sel then
			bloom(list, x, y, cw, ch, cw * 0.05, list.ZIndex + 2)
		end
		local zt = card.ZIndex + 1
		label(card, {
			Name = "Title",
			Text = wd.Name,
			Size = namesSize,
			Fixed = true,
			AX = 0,
			X = 12,
			Y = ch * 0.2,
			W = cw - 20,
			Z = zt,
		})
		local lockW = 0
		if wd.Locked then
			lockW = round(ch * 0.26)
			local lock = icon(card, Shared.Padlock, cw - 10 - lockW / 2, ch - 8 - lockW / 2, lockW, lockW, zt)
			lock.Name = "Padlock"
			lockW += 8
		end
		bestPill(card, wd, ch, zt, cw - 16 - lockW)
		Parts.interact(card)
		card.Activated:Connect(function()
			if wd.Locked then
				if self._onLocked then
					self._onLocked(wd.Id)
				end
			elseif self._onSelect then
				self._onSelect(wd.Id)
			end
		end)
	end
	list.CanvasSize = UDim2.fromOffset(0, 2 * pad + n * ch + (n - 1) * cgap)
	self._scrolls.Cards = list
end

-- WORLDS: milestones ------------------------------------------------------------------------------------------

-- Icon (and tint) of a reward chip: the HUD coin / gem, a die's art, a tablet or item, a rarity-coloured die for a random one.
local function chipArt(chip)
	if chip.Kind == "Coin" then
		return Sprites.Coin
	elseif chip.Kind == "Die" then
		return QuestLogic.dieArt(chip.Id or "")
	elseif chip.Kind == "Item" then
		return BagSprites["Mat" .. tostring(chip.Id)] or Sprites.Gem
	elseif chip.Kind == "Xp" then
		return Q.BadgeXp
	elseif chip.Kind == "RandomDie" then
		return BagSprites["RandomDie" .. tostring(chip.Id)] or Sprites.Icon.Roll, nil
	end
	return Sprites.Gem
end

-- Reward cells (the Bag cell look, as the repeat-reward tiles): the amount top left, the icon centred, the name bottom right.
-- Gold, Gems and XP have their own colours; dice, tablets and random dice take their rarity's.
local function chipLook(chip)
	local C = Color3.fromRGB
	if chip.Kind == "Coin" then
		return "Gold", C(255, 150, 20), nil
	elseif chip.Kind == "Gem" then
		return "Gems", C(150, 70, 255), nil
	elseif chip.Kind == "Xp" then
		return "XP", C(255, 205, 70), {
			Fill = { C(46, 24, 96), C(122, 88, 28) },
			Rim = { C(148, 108, 38), C(255, 226, 120) },
		}
	elseif chip.Kind == "Die" then
		local d = Display.Dice[chip.Id or ""]
		return "Dice", Parts.RarityColor[d and d.Rarity or ""] or Parts.RarityColor.Common, nil
	elseif chip.Kind == "RandomDie" then
		return "Dice", Parts.RarityColor[tostring(chip.Id)] or Parts.RarityColor.Common, nil
	end
	local tablet = string.match(tostring(chip.Id), "^Tablet(%a+)$")
	if tablet then
		return "Tablet", Parts.RarityColor[tablet] or Parts.RarityColor.Common, nil
	end
	return "Item", Parts.RarityColor.Common, nil
end

-- Cells spread evenly between x0 and x1, centred on the line y = ly.
local function layoutChips(strip, chips, x0: number, x1: number, ly: number, ch: number, z: number, gapPx: number?)
	local n = #chips
	if n == 0 then
		return
	end
	local gap = gapPx or 10
	local cw = math.min(ch, math.floor((x1 - x0 - gap * (n + 1)) / n)) -- square cells
	local left = x0 + ((x1 - x0) - (n * cw + (n - 1) * gap)) / 2
	local sc = math.clamp(math.min(cw, ch) / 120, 0.42, 1) -- text scales with the cell (the Bag's 24 px level on a 139 px cell)
	local function px(v: number): number
		return math.max(1, math.floor(v * sc + 0.5))
	end
	for i, chip in chips do
		local name, col, pal = chipLook(chip)
		local x = round(left + (i - 1) * (cw + gap))
		local top = round(ly - ch / 2)
		local glow = RarityCell.glow(strip, col, 0, z)
		glow.Position, glow.Size = UDim2.fromOffset(x - 12, top - 12), UDim2.fromOffset(cw + 24, ch + 24)
		local cell = make("Frame", {
			Name = "Chip" .. i,
			BackgroundColor3 = WHITE,
			Position = UDim2.fromOffset(x, top),
			Size = UDim2.fromOffset(cw, ch),
			ZIndex = z + 1,
		}, strip)
		make("UICorner", { CornerRadius = UDim.new(0, px(14)) }, cell)
		local look = RarityCell.apply(cell, col, px(14), i * 0.2, 2)
		if pal then
			look.P = pal
		end
		local img = make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(math.floor(math.min(cw, ch) * 0.64), math.floor(math.min(cw, ch) * 0.64)),
			ZIndex = z + 2,
		}, cell)
		local art = chipArt(chip)
		Parts.image(img, art)
		img.ScaleType = Enum.ScaleType.Fit
		local amt = Parts.text(cell, {
			Name = "Amount",
			Text = chip.Text, -- "+250", top left where the Bag shows the level
			TextSize = px(24),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.None,
			Position = UDim2.fromOffset(px(9), px(4) - 1),
			Size = UDim2.fromOffset(math.floor(cw * 0.7), px(28)),
			ZIndex = z + 3,
		}, 2)
		amt.TextSize = Parts.fitSize(amt.Text, cw * 0.7, px(24), 8)
		local nm = Parts.text(cell, {
			Name = "RewardName",
			Text = name,
			TextSize = px(24),
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -px(6), 1, -px(3)),
			Size = UDim2.fromOffset(cw - px(12), px(26)),
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = z + 3,
		}, 2)
		Parts.fit(nm, cw - px(14), px(24), 8)
	end
end

local function buildRow(list, row, y: number, w: number, h: number, R, onClaim, hitMin: number)
	local strip = Chrome.strip(list, {
		Name = "Row" .. row.Wave,
		Position = UDim2.fromOffset(8, y), -- inset: the strip stroke is half outside the strip, the list would clip it
		Size = UDim2.fromOffset(w, h),
		ZIndex = list.ZIndex + 1,
	})
	local z = strip.ZIndex + 1
	local claim, claimed = row.State == "Claimable", row.State == "Claimed"
	if claim then
		strip.UIStroke.Color = ORANGE
	end
	local tint = if row.State == "Soon" then GREY else WHITE
	local bd = R.bd
	local badge = if claimed then Shared.Tick elseif claim then nil else Shared.Padlock -- no trophy on a claimable row: CLAIM takes its place
	local top = if R.narrow then h * 0.3 else h / 2 -- narrow rows: WAVE and CLAIM on the top line, the rewards under them
	if badge then
		icon(strip, badge, R.badgeX or 10 + bd / 2, top, bd, bd, z).Name = "Badge"
	end
	local dx = if claim and not R.narrow and not R.claimRight then 8 + 76 + 8 else R.dx -- a claimable row has no badge: more room for the rewards
	local claimInSlot = claim and not R.claimRight -- the button takes the WAVE text's place; the reward icon stays
	if not claimInSlot then
		label(strip, {
			Name = "Wave",
			Text = "WAVE " .. row.Wave,
			Size = R.wave,
			Fixed = true,
			AX = 0,
			X = R.waveX,
			Y = top,
			W = R.waveW + 8,
			Color = tint,
			Z = z,
		})
	end
	if claim then
		local hit = make("ImageButton", {
			Name = "Claim",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(
				round(if R.narrow then w - 41 elseif R.claimRight then w - 49 else 8 + 38),
				round(top)
			),
			Size = UDim2.fromOffset(78, if R.narrow then hitMin else math.max(h, hitMin)),
			ZIndex = z + 1,
		}, strip)
		Parts.interact(hit)
		local visual = Parts.button(hit, {
			Name = "Visual",
			Style = "Green",
			Label = "CLAIM",
			TextSize = 20,
			Size = UDim2.fromOffset(76, if R.narrow then 30 else 38),
			Enabled = not row.Busy,
		})
		visual.AnchorPoint = Vector2.new(0.5, 0.5)
		visual.Position = UDim2.fromScale(0.5, 0.5)
		visual.Interactable = false -- the hit box takes the tap
		visual.Selectable = false
		visual.Label.TextTruncate = Enum.TextTruncate.None
		hit.Activated:Connect(function()
			if onClaim then
				onClaim(row)
			end
		end)
	end
	if not R.narrow then
		Chrome.divider(strip, {
			Name = "Divider",
			Position = UDim2.fromOffset(round(dx), round(h / 2 - (h - 20) / 2)),
			Size = UDim2.fromOffset(3, h - 20),
			ZIndex = z,
		})
	end
	local ly = if R.narrow then h * 0.74 else h / 2 -- the rewards' line
	layoutChips(strip, row.Chips, dx + 3, w - 4, ly, if R.narrow then 46 else h - 12, z)
end

-- Row layout: the WAVE size (the widest "WAVE n" fits the 76 px CLAIM slot) and the amount / icon size are shared by every row.
-- phone: CLAIM sits at the right edge (w is already reduced by it) instead of in the WAVE slot.
local function rowRoles(rows, w: number, h: number, hasClaim: boolean, phone: boolean, narrow: boolean)
	local bd = if narrow then 26 else math.min(h - 14, 40)
	local waveX = 8 + bd + 6
	local a, ww = 22, 0
	while a > 10 do
		ww = 0
		for _, r in rows do
			ww = math.max(ww, measure("WAVE " .. r.Wave, a))
		end
		if ww <= 76 then
			break
		end
		a -= 1
	end
	local slot = if hasClaim and not phone then math.max(ww, 76) else ww -- the CLAIM button sits in the WAVE slot
	local dx = if narrow then 5 else waveX + slot + 8 -- narrow: the rewards run the full row width on their own line
	local c, isz = 8, 16 -- one amount size and one icon size for every row: the largest that fits the fullest row
	for try = if narrow then 16 else 26, 8, -1 do
		isz = math.min(if narrow then 22 else h - 14, math.max(16, round(try * 1.6)))
		local fits = true
		for _, r in rows do
			local need = 4 * (#r.Chips + 1)
			for _, chip in r.Chips do
				need += isz + 3 + measure(chip.Text, try) * 1.12 + 4 -- the stroked text renders wider than measured
			end
			fits = fits and w - dx - 9 >= need
		end
		c = try
		if fits then
			break
		end
	end
	return {
		bd = bd,
		badgeX = 8 + bd / 2,
		waveX = waveX,
		waveW = ww,
		slot = slot,
		wave = a,
		dx = dx,
		line = c,
		isz = isz,
		claimRight = phone or narrow,
		narrow = narrow,
	}
end

function View:_buildMid(pnl)
	local L = self._L
	local w = L.mid
	header(pnl, "FIRST-TIME MILESTONES", w)
	local rows = self._rows
	local n = math.max(1, #rows)
	local hasClaim = false
	for _, r in rows do
		hasClaim = hasClaim or r.State == "Claimable"
	end
	local listH = L.h - HEAD_H - 6
	local rw = w - 28 -- the rows sit 14 px from each panel edge (the list's own 6 + the 8 inset on both sides)
	local narrow = rw < 250 -- phones: too narrow for WAVE, rewards and CLAIM on one line; the row grows to two lines
	local rh = if narrow then 98 else 78 -- mockup rows: 58 tall on a 65 pitch (text shrinks to the row, never the reverse)
	local list = scroll(pnl, "Rows", 6, HEAD_H, w - 12, listH)
	list.ScrollBarThickness = 4
	local R =
		rowRoles(rows, if L.h < 440 and hasClaim and not narrow then rw - 84 else rw, rh, hasClaim, L.h < 440, narrow) -- phones: CLAIM takes the right 84 px
	local pitch = rh + 7
	local hitMin = math.ceil(44 / K)
	for i, row in rows do
		buildRow(list, row, 3 + (i - 1) * pitch, rw, rh, R, function(r)
			if self._onClaim then
				self._onClaim(r)
			end
		end, hitMin)
	end
	list.CanvasSize = UDim2.fromOffset(0, 8 + (n - 1) * pitch + rh)
	self._scrolls.Rows = list
end

-- WORLDS: right column ----------------------------------------------------------------------------------------

function View:_buildRight(pnl)
	local L = self._L
	local rw = L.rw
	local pad = 12
	local aw = rw - 2 * pad
	btnAsp = if L.h < 440 then 2.4 else START_ASP
	local startH = math.clamp(math.max(round(L.h * 0.157), math.ceil(46 / K)), 56, 80) -- >= 44 real px tall
	local wd
	for _, w in self._worlds do
		if w.Id == self._selected then
			wd = w
		end
	end
	wd = wd or self._worlds[1]
	local sideW = math.floor((rw - 28) / 2)
	local btnH = math.min(startH, round(sideW / btnAsp)) -- bigButton caps the pill at its art aspect, shorter than startH
	local availH = L.h - btnH - 14 -- the rewards run down to just above SOLO / CO-OP
	local info = scroll(pnl, "Info", 0, 0, rw, availH)
	local tight = L.h < 440 -- phones: no banner preview, shorter tiles, so the repeat rewards fit above START
	local y = if tight then 8 else pad
	if wd then
		local ah = aw / ASP
		-- phones keep the banner too, as a shorter cropped strip so the rewards still fit under it
		ah = if tight then math.min(ah, 62) else ah
		local art = make("ImageLabel", {
			Name = "Preview",
			BackgroundTransparency = 1,
			Image = PlaySprites[BANNER[wd.Id]].Image,
			ScaleType = if tight then Enum.ScaleType.Crop else Enum.ScaleType.Stretch,
			Position = UDim2.fromOffset(pad, y),
			Size = UDim2.fromOffset(aw, ah),
			ZIndex = info.ZIndex + 1,
		}, info)
		if not tight then
			make("UIAspectRatioConstraint", { AspectRatio = ASP }, art)
		end
		y += ah + 6
		local nameSize = fitSize(wd.Name, aw, 30, floorSize())
		label(
			info,
			{ Name = "WorldName", Text = wd.Name, Size = nameSize, Fixed = true, X = rw / 2, Y = y + 19, W = aw }
		)
		y += 40
		local bs = Chrome.strip(info, {
			Name = "BestStrip",
			Position = UDim2.fromOffset(pad, y),
			Size = UDim2.fromOffset(aw, 34),
			ZIndex = info.ZIndex + 1,
		})
		local plain = PlayLogic.bestWaveText(wd.Best, "full")
		local rich = PlayLogic.bestWaveText(
			wd.Best,
			"full",
			if wd.Best == "--" then wd.Best else `<font color="{YELLOW_HEX}">{wd.Best}</font>`
		)
		local bsz = fitSize(plain, aw - 64, 24, floorSize())
		local tw = measure(plain, bsz)
		local bx = math.max(8, (aw - (30 + 6 + tw)) / 2) -- crown + text centred as one group, clear of the strip's edge
		icon(bs, PlaySprites.Crown, bx + 15, 17, 30, 24)
		label(bs, {
			Name = "BestText",
			Text = rich,
			Plain = plain,
			Rich = true,
			Size = bsz,
			Fixed = true,
			X = bx + 36 + tw / 2,
			Y = 16,
			W = tw + 14,
			Stroke = 2,
		})
		y += 34 + (if tight then 10 else 23)
	end
	local head = "REWARDS \u{2022} " .. (if UserInputService.TouchEnabled then "TAP" else "HOVER") .. " FOR DETAILS"
	label(info, {
		Name = "RepeatHeading",
		Text = head:gsub("\u{2022}", `<font color="{YELLOW_HEX}">\u{2022}</font>`),
		Plain = head,
		Rich = true,
		Size = 18,
		X = rw / 2,
		Y = y + 10,
		W = aw,
		Stroke = 2,
	})
	y += if tight then 26 else 36
	local tiles = self._tiles
	local nt = #tiles
	self._cycGen = (self._cycGen or 0) + 1 -- stops the icon-cycling loop of the previous build
	if self._tipConn then
		self._tipConn:Disconnect()
		self._tipConn = nil
	end
	if nt > 0 then
		-- Two rows of small tiles, three columns wide; more tiles scroll sideways. No words: the icons say what pays.
		local tgap = 14
		local inset = 17 -- the scroll frame clips the tile rims and glow: keep them inside
		local tw2 = math.floor((aw - 2 * inset - 2 * tgap) / 3)
		local th = if tight then 54 else tw2 -- square tiles off phones: bigger icons
		local cols = math.ceil(nt / 6) * 3
		local strip = scroll(info, "Tiles", pad, y, aw, 2 * th + tgap + 2 * inset + (if cols > 3 then 6 else 0))
		strip.ScrollingDirection = Enum.ScrollingDirection.X
		strip.ScrollBarThickness = if cols > 3 then 4 else 0
		strip.CanvasSize = UDim2.fromOffset(cols * (tw2 + tgap) - tgap + 2 * inset, 0)
		strip.ZIndex = info.ZIndex + 1
		-- Details popup (hover with a mouse, tap on a phone): lives on the panel so it floats over everything.
		-- phones: the popup also covers the milestones column beside it, so its rows have room to stay at one size
		local wide = true -- everywhere: the popup spreads over the milestones column too, so a Pay row fits on one line
		local tipX = if wide then L.midX - L.rightX + pad + 50 else pad
		local tipOuter = if wide then L.rightX + rw - L.midX - 2 * pad - 50 else aw
		local tip = Chrome.panel(pnl, {
			Name = "RewardTip",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromOffset(tipX, L.h - btnH - 12), -- bottom-anchored above SOLO / CO-OP: grows upward inside the panel
			Size = UDim2.fromOffset(tipOuter, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ZIndex = pnl.ZIndex + 30,
			Visible = false,
			Radius = 10,
			Rim = 2,
		})
		make("UIPadding", {
			PaddingTop = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 8),
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
		}, tip)
		local list = make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tip)
		local tipW = tipOuter - 20
		local payX, colW = 0, {} -- see showTip
		local needed = 0 -- widest row of the popup being shown: the panel shrinks to it instead of leaving empty space on the right
		local function tipRow(r, order: number, size: number)
			local rowH = if tight then 30 else 38
			-- one font size everywhere: a line too long for the popup breaks after the colon instead of shrinking
			local text, avail = r.Text, tipW - rowH - 4
			if measure(text, size) > avail * 0.95 then
				text = string.gsub(text, ": ", ":\n", 1)
			end
			-- then wrap any line still too wide at its spaces, so every row keeps the same size as the Gems / Gold ones
			local wrapped = {}
			for line in string.gmatch(text, "[^\n]+") do
				local cur = ""
				for word in string.gmatch(line, "%S+") do
					local try = if cur == "" then word else cur .. " " .. word
					if cur ~= "" and measure(try, size) > avail * 0.95 then
						table.insert(wrapped, cur)
						cur = word
					else
						cur = try
					end
				end
				table.insert(wrapped, cur)
			end
			text = table.concat(wrapped, "\n")
			for _, line in wrapped do
				needed = math.max(needed, rowH + 4 + measure(line, size) + 8)
			end
			local lines = select(2, string.gsub(text, "\n", "")) + 1
			local top = rowH + (lines - 1) * (size + 2) -- the header (icon + text); a Pay row adds one line of skull icons below
			-- The Pay icons start at the popup's left edge and wrap onto another line when a row is too wide for it.
			-- A Pay row puts its skull icons on the header's line, after the text; they wrap under it only when the popup is full.
			local isz = rowH - 2
			local textW = 0
			for _, line in wrapped do
				textW = math.max(textW, measure(line, size))
			end
			local startX = math.max(rowH + 4 + math.ceil(textW) + 16, payX) -- payX: the popup's widest label, so every row's skulls line up
			local placed, px, py = {}, startX, 0
			for i, seg in r.Pay or {} do
				local w = math.max(math.ceil(measure(seg.Text, size)) + 4, colW[i] or 0)
				local need = isz + 2 + w
				if px > startX and px + need > tipW then
					px, py = rowH + 4, py + rowH
				end
				table.insert(placed, { seg = seg, x = px, y = py, w = w })
				px += need + 12
				needed = math.max(needed, px - 12)
			end
			local rh = if r.Pay then math.max(top, py + rowH) else top
			local row = make("Frame", {
				Name = "Row",
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(tipW, rh),
				LayoutOrder = order,
				ZIndex = tip.ZIndex + 1,
			}, tip)
			if r.Kind or r.Icon then
				local img = make("ImageLabel", {
					Name = "Icon",
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(rowH - 2, rowH - 2),
					Position = UDim2.fromOffset(0, (top - rowH) / 2 + 1),
					ZIndex = tip.ZIndex + 2,
				}, row)
				Parts.image(img, if r.Kind then chipArt(r) else ICON[r.Icon] or PlaySprites.Crystals)
				img.ScaleType = Enum.ScaleType.Fit
			end
			label(row, {
				Name = "Text",
				Text = text,
				H = top,
				Size = size,
				Fixed = true, -- one size for every row of the popup
				AX = 0,
				X = rowH + 4,
				Y = top / 2,
				W = avail,
				Stroke = 2,
				Z = tip.ZIndex + 2,
			})
			for _, p in placed do
				make("ImageLabel", {
					Name = "PayIcon",
					BackgroundTransparency = 1,
					Image = ICON[p.seg.Icon] or "",
					ScaleType = Enum.ScaleType.Fit,
					Size = UDim2.fromOffset(isz, isz),
					Position = UDim2.fromOffset(p.x, 1 + p.y),
					ZIndex = tip.ZIndex + 2,
				}, row)
				label(row, {
					Name = "PayText",
					Text = p.seg.Text,
					H = rowH,
					Size = size,
					Fixed = true,
					AX = 0,
					X = p.x + isz + 2,
					Y = p.y + rowH / 2,
					W = p.w,
					Stroke = 2,
					Z = tip.ZIndex + 2,
				})
			end
		end
		local tipToken = 0
		local function hideTip()
			tipToken += 1
			tip.Visible = false
		end
		local function showTip(t)
			tipToken += 1
			for _, c in tip:GetChildren() do
				if c.Name == "Row" or c.Name == "Title" then
					c:Destroy()
				end
			end
			list.Parent = tip
			needed = measure(t.Tip.Title, 22)
			label(tip, {
				Name = "Title",
				Text = t.Tip.Title,
				Size = 22,
				Min = 9,
				AX = 0,
				X = 0,
				Y = 11,
				W = tipW,
				Color = Color3.fromHex(YELLOW_HEX),
				Stroke = 2,
			}).LayoutOrder =
				0
			local size = 22
			-- a Pay row (label + skull amounts) stays on ONE line like the Gold / Gems rows: the popup text shrinks until it fits
			while true do
				size -= 1
				payX, colW = 0, {} -- shared by all rows: the skull columns start at the widest label and are as wide as their widest amount
				local widest = 0
				local rowH, isz = if tight then 30 else 38, (if tight then 30 else 38) - 2
				for _, r in t.Tip.Rows do
					if r.Pay then
						payX = math.max(payX, rowH + 4 + math.ceil(measure(r.Text, size)) + 16)
						for i, seg in r.Pay do
							colW[i] = math.max(colW[i] or 0, math.ceil(measure(seg.Text, size)) + 4)
						end
					end
				end
				for _, r in t.Tip.Rows do
					if r.Pay then
						local x = payX
						for i in r.Pay do
							x += isz + 2 + colW[i] + 12
						end
						widest = math.max(widest, x - 12)
					end
				end
				if widest <= tipW or size <= 11 then
					break
				end
			end
			for n, r in t.Tip.Rows do
				tipRow(r, n, size)
			end
			tip.Size = UDim2.fromOffset(math.clamp(needed + 24, 140, tipOuter), 0)
			tip.Visible = true -- stays until the mouse leaves or something else is pressed
		end
		-- A press anywhere closes it; a tile's own Activated (fires on release) then reopens it for that tile.
		self._tipConn = UserInputService.InputBegan:Connect(function(input)
			if
				tip.Visible
				and (
					input.UserInputType == Enum.UserInputType.Touch
					or input.UserInputType == Enum.UserInputType.MouseButton1
				)
			then
				hideTip()
			end
		end)
		-- Bag cell look: the rarity cell (moving stripes, star pattern, rim) plus its soft glow; a cycling tile re-tints with its icon.
		local looks = {}
		-- Gold, Gems and XP get their own colours (not rarity ones) that follow their icons: coin orange, gem violet, XP purple + star gold
		local C = Color3.fromRGB
		local CURRENCY = {
			Coin = { Glow = C(255, 150, 20), P = RarityCell.palette(C(255, 150, 20)) },
			Gem = { Glow = C(150, 70, 255), P = RarityCell.palette(C(150, 70, 255)) },
			BadgeXp = {
				Glow = C(255, 205, 70),
				P = {
					Fill = { C(46, 24, 96), C(122, 88, 28) },
					Rim = { C(148, 108, 38), C(255, 226, 120) },
				},
			},
		}
		local function tint(tile, rarity: string?)
			local col = Parts.RarityColor[rarity or "Common"] or Parts.RarityColor.Common
			local look = looks[tile]
			look.Handle.P = RarityCell.palette(col)
			look.Glow.ImageColor3 = col
		end
		for i, t in tiles do
			-- row-major in pages of 3 x 2: gold / gems / xp share the first row; further pages scroll in sideways
			local slotIn = (i - 1) % 6
			local col, row = math.floor((i - 1) / 6) * 3 + slotIn % 3, math.floor(slotIn / 3)
			local tile = Chrome.panel(strip, {
				Name = "Tile" .. i,
				Position = UDim2.fromOffset(inset + col * (tw2 + tgap), inset + row * (th + tgap)),
				Size = UDim2.fromOffset(tw2, th),
				ZIndex = strip.ZIndex + 1,
				Radius = 10,
				Rim = 2,
			})
			local glow = RarityCell.glow(strip, Parts.RarityColor.Common, 0, tile.ZIndex - 1)
			glow.Position = UDim2.fromOffset(tile.Position.X.Offset - 16, tile.Position.Y.Offset - 16)
			glow.Size = UDim2.fromOffset(tw2 + 32, th + 32) -- the glow image's full 16 px reach
			looks[tile] = { Handle = RarityCell.apply(tile, Parts.RarityColor.Common, 10, i * 0.2, 3), Glow = glow }
			tint(tile, if t.Cycle then t.Cycle[1].Rarity else nil)
			local cur = CURRENCY[t.Icon]
			if cur and not t.Cycle then
				looks[tile].Handle.P = cur.P
				looks[tile].Glow.ImageColor3 = cur.Glow
			end
			local isz = math.floor(th * 0.64)
			local longest = t.Text
			for _, c in t.Cycle or {} do
				if #c.Text > #longest then
					longest = c.Text
				end
			end
			local amt = label(tile, {
				Name = "Amount",
				Text = longest,
				Size = if tight then 13 else 16,
				X = tw2 / 2,
				Y = th - (if tight then 9 else 11),
				W = tw2 - 6,
				Stroke = 2,
			})
			amt.Text = t.Text -- "+10", top left where the Bag shows the level
			-- the Bag cell's level text, same place and size rule (card width / 140, clamped); the reward's name sits bottom right like its name
			local sc = math.clamp(tw2 / 140, 0.72, 1)
			local function px(n: number): number
				return math.max(1, math.floor(n * sc + 0.5))
			end
			amt.AnchorPoint, amt.TextXAlignment = Vector2.zero, Enum.TextXAlignment.Left
			amt.Position = UDim2.fromOffset(px(9), px(4) - 1)
			amt.Size = UDim2.fromOffset(math.floor(tw2 * 0.6), px(28))
			amt.TextSize = px(24)
			amt.TextTruncate = Enum.TextTruncate.None
			local NAMES = { GOLD = "Gold", GEMS = "Gems", XP = "XP", TABLETS = "Tablet", ["BOSS DICE"] = "Dice", ITEMS = "Items" }
			local nm = Parts.text(tile, {
				Name = "RewardName",
				Text = NAMES[t.Label] or t.Label,
				TextSize = px(24),
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -px(6), 1, -px(3)),
				Size = UDim2.fromOffset(tw2 - px(12), px(26)),
				TextXAlignment = Enum.TextXAlignment.Right,
				ZIndex = tile.ZIndex + 3,
			})
			Parts.fit(nm, tw2 - px(14), px(24), 11)
			local art
			if t.Cycle then
				art = make("ImageLabel", {
					Name = "Icon",
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(tw2 / 2, th / 2),
					Size = UDim2.fromOffset(isz, isz),
					ZIndex = tile.ZIndex + 1,
				}, tile)
				Parts.image(art, chipArt(t.Cycle[1]))
				art.ScaleType = Enum.ScaleType.Fit
			else
				icon(
					tile,
					ICON[t.Icon] or PlaySprites.Crystals,
					tw2 / 2,
					th / 2,
					math.min(isz + 6, tw2 - 14),
					isz
				)
			end
			if t.Cycle and #t.Cycle > 1 then
				local gen = self._cycGen
				task.spawn(function()
					local n = i % #t.Cycle -- tiles start on different entries
					while self._cycGen == gen and tile.Parent do
						task.wait(2.2)
						if self._cycGen ~= gen or not tile.Parent then
							return
						end
						n = n % #t.Cycle + 1
						local c = t.Cycle[n]
						Parts.image(art, chipArt(c))
						art.ScaleType = Enum.ScaleType.Fit
						amt.Text = c.Text
						tint(tile, c.Rarity)
					end
				end)
			end
			local hit = make("TextButton", {
				Name = "Hit",
				BackgroundTransparency = 1,
				Text = "",
				Size = UDim2.fromScale(1, 1),
				ZIndex = tile.ZIndex + 5,
			}, tile)
			hit.Activated:Connect(function()
				showTip(t)
			end)
			hit.MouseEnter:Connect(function()
				if UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
					showTip(t)
				end
			end)
			hit.MouseLeave:Connect(function()
				if UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
					hideTip()
				end
			end)
		end
		y += 2 * th + tgap + 2 * inset + 8 + (if cols > 3 then 6 else 0)
	end
	info.CanvasSize = UDim2.fromOffset(0, y + 4)
	self._scrolls.Info = info
	local buttonY = L.h - btnH / 2 - 6 -- the buttons sit low in the frame
	local hit, setOn = bigButton(pnl, "SOLO", sideW, startH, rw / 2 - sideW / 2 - 4, buttonY, pnl.ZIndex + 5)
	hit.Activated:Connect(function()
		if self._startState == "Ready" and self._onStart then
			self._onStart()
		end
	end)
	self._startBtn, self._setStartOn = hit, setOn
	setOn(self._startState == "Ready")
	local mode = self._coopState
	local coop, setCoop = bigButton(pnl, "CO-OP", sideW, startH, rw / 2 + sideW / 2 + 4, buttonY, pnl.ZIndex + 5)
	setCoop(mode == "Ready")
	coop.Activated:Connect(function()
		if self._onCoop and mode == "Ready" then
			self._onCoop() -- opens the Co-op popup
		end
	end)
end

-- 1v1 ---------------------------------------------------------------------------------------------------------

-- 1v1 trophy road, a vertical timeline in the middle panel: the future (highest DR) at the top, the past at the bottom, a spine
-- down the left with a node per step (a rank shield on every tier), and a reward card beside each node. The spine is orange
-- from the player's own step down. The list opens centred on that step (and again every time the menu is reopened).
-- The road has 150 steps, so only the rows near the visible part are built; the rest are built as the list scrolls.
local NODE_H, MILE_H, ROAD_GAP = 112, 158, 12
function View:_buildRoad(mid, tint)
	local L = self._L
	local w = L.mid
	local rows = self._road
	local viewH = L.h - 12
	local list = scroll(mid, "Road", 6, 6, w - 12, viewH)
	local lw = w - 12
	local phone = L.h < 440
	local spineX, cardX = if phone then 22 else 34, if phone then 46 else 66
	local cardW = lw - cardX - 10
	local z0 = list.ZIndex + 1
	local order, total = {}, 6 -- top-down: the last (highest DR) row first
	for k = 1, #rows do
		local row = rows[#rows - k + 1]
		local h = if row.Milestone then MILE_H else NODE_H
		order[k] = { row = row, y = total, h = h }
		total += h + ROAD_GAP
	end
	local canvasH = total + 4
	local endY = order[#order].y + order[#order].h / 2 -- the spine stops at the START node: nothing lies below it
	local spine = make("Frame", {
		Name = "Spine",
		BackgroundColor3 = Color3.fromRGB(58, 60, 78),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(spineX, 0),
		Size = UDim2.fromOffset(6, endY),
		ZIndex = z0,
	}, list)
	make("UICorner", { CornerRadius = UDim.new(0, 3) }, spine)
	local focus
	for _, item in order do
		if item.row.Current then
			focus = item.y + item.h / 2
			make("Frame", { -- the part of the spine already travelled
				Name = "Travelled",
				BackgroundColor3 = ORANGE,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromOffset(spineX, focus),
				Size = UDim2.fromOffset(6, endY - focus),
				ZIndex = z0 + 1,
			}, list)
		end
	end

	-- One step: a holder at its slot with the node and the card inside.
	local function buildStep(item)
		local row, h = item.row, item.h
		local claim, claimed, locked = row.State == "Claimable", row.State == "Claimed", row.State == "Locked"
		local rank = tint(row.Rank)
		local holder = make("Frame", {
			Name = "Step" .. row.Id,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, item.y),
			Size = UDim2.fromOffset(lw, h),
			ZIndex = z0,
		}, list)
		local cy = h / 2
		local nodeStroke = if claim then GLOW_IN elseif claimed or row.Current then ORANGE else Chrome.PanelRim
		local nd = if row.Milestone then (if phone then 54 else 66) else (if phone then 20 else 24)
		local node = make("Frame", {
			Name = "Node",
			BackgroundColor3 = Color3.fromRGB(26, 28, 44),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(spineX, round(cy)),
			Size = UDim2.fromOffset(nd, nd),
			ZIndex = z0 + 2,
		}, holder)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, node)
		make("UIStroke", { Color = nodeStroke, Thickness = if row.Current or claim then 4 else 3 }, node)
		if row.Milestone then
			local shield = icon(node, emblem(row.Art), nd / 2, nd / 2, if phone then 40 else 49, if phone then 44 else 54, node.ZIndex + 1)
			shield.ImageTransparency = if locked then 0.45 else 0
		elseif claimed then
			icon(node, Shared.Tick, nd / 2, nd / 2, 16, 16, node.ZIndex + 1)
		end
		local strip = Chrome.strip(holder, {
			Name = "Card" .. row.Id,
			Position = UDim2.fromOffset(cardX, 0),
			Size = UDim2.fromOffset(cardW, h),
			ZIndex = z0 + 1,
		})
		local z = strip.ZIndex + 1
		if row.Milestone then
			-- a rank step is the grand one: the moving rarity-cell fill and rim in the rank colour, a thick frame and a wide glow behind it
			local col = if locked then rank:Lerp(Color3.fromRGB(90, 90, 100), 0.45) else rank
			RarityCell.apply(strip, col, 10, 0, 5)
			local halo = RarityCell.glow(holder, col, 0, z0)
			halo.Position, halo.Size = UDim2.fromOffset(cardX - 16, -16), UDim2.fromOffset(cardW + 32, h + 32)
			if claim then
				strip.UIStroke.Color = GLOW_IN
			end
		else
			strip.UIStroke.Color = if claim then GLOW_IN elseif locked then rank:Lerp(Chrome.PanelRim, 0.6) else rank
		end
		if claim then
			bloom(holder, cardX, 0, cardW, h, 10, z0)
		end
		local lineY = if row.Milestone then 70 else 20
		if row.Milestone then
			label(strip, {
				Name = "Name",
				Text = row.Name,
				Size = if phone then 26 else 34,
				AX = 0,
				X = 14,
				Y = 30,
				W = cardW - (if phone then 60 else 110),
				Color = if locked then rank:Lerp(Color3.fromRGB(90, 90, 100), 0.5) else rank,
				Z = z,
			})
		end
		icon(strip, PlaySprites.Trophy, 21, lineY, 18, 18, z)
		label(strip, {
			Name = "Dr",
			Text = if row.DR == 0 then "START" else `{PlayLogic.short(row.DR)} DR`,
			Size = if row.Milestone then (if phone then 19 else 22) else (if phone then 19 else 22),
			AX = 0,
			X = 36,
			Y = lineY,
			W = 80,
			Color = if locked then GREY else WHITE,
			Stroke = 2,
			Z = z,
		})
		if row.RankUp then
			label(strip, {
				Name = "RankUp",
				Text = "NEW RANK",
				Size = if phone then 12 else 14,
				Fixed = true,
				X = if phone then 132 else 140,
				Y = lineY,
				W = 80,
				Color = rank,
				Stroke = 2,
				Z = z,
			})
		end
		if row.Current then
			label(strip, {
				Name = "YouTag",
				Text = "YOU",
				Size = if phone then 14 else 16,
				Fixed = true,
				X = if phone then cardW - 58 else 206,
				Y = lineY,
				W = 44,
				Stroke = 2,
				Z = z,
			})
		end
		local bx, by = cardW - (if phone then 20 else 48), if row.Milestone then 30 else 21
		if claim then
			local hit = make("ImageButton", {
				Name = "Claim",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(round(bx), by),
				Size = UDim2.fromOffset(78, math.max(34, math.ceil(44 / K))),
				ZIndex = z + 1,
			}, strip)
			Parts.interact(hit)
			local visual = Parts.button(hit, {
				Name = "Visual",
				Style = "Green",
				Label = "CLAIM",
				TextSize = 20,
				Size = UDim2.fromOffset(76, 34),
				Enabled = not row.Busy,
			})
			visual.AnchorPoint = Vector2.new(0.5, 0.5)
			visual.Position = UDim2.fromScale(0.5, 0.5)
			visual.Interactable = false
			visual.Selectable = false
			visual.Label.TextTruncate = Enum.TextTruncate.None
			hit.Activated:Connect(function()
				if self._onRankClaim then
					self._onRankClaim(row)
				end
			end)
		elseif claimed then
			icon(strip, Shared.Tick, bx, by, if phone then 20 else 26, if phone then 20 else 26, z).Name = "Tick"
		elseif locked then
			icon(strip, Shared.Padlock, bx, by, if phone then 20 else 26, if phone then 20 else 26, z).Name = "Padlock"
		end
		if #row.Chips > 0 then
			layoutChips(strip, row.Chips, 8, cardW - 8, if row.Milestone then h - 48 else h - 35, if row.Milestone then 68 else 56, z, 6) -- the same reward cells as the milestones
		end
		return holder
	end

	-- Builds the steps within a screen of the view and drops the ones further than that.
	-- CanvasPosition is in screen pixels and the menu's UIScale changes while it animates open, so positions are kept as a
	-- fraction of the scrollable span (the same at any scale) and turned into design px for the rows.
	local built = {}
	local scrollable = math.max(1, canvasH - viewH)
	local centerTop = if focus then math.clamp(focus - viewH / 2, 0, scrollable) else 0
	local function span(): number
		return list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y
	end
	local function populate()
		local sp = span()
		local top = if sp > 0 then list.CanvasPosition.Y / sp * scrollable else centerTop -- not laid out yet: build around the target
		for i, item in order do
			local near = item.y + item.h >= top - viewH and item.y <= top + 2 * viewH
			local far = item.y + item.h < top - 2 * viewH or item.y > top + 3 * viewH
			if near and not built[i] then
				built[i] = buildStep(item)
			elseif far and built[i] then
				built[i]:Destroy()
				built[i] = nil
			end
		end
	end
	self._centerRoad = function() -- also called each time the menu opens
		local sp = span()
		if sp > 0 and list.Parent then
			list.CanvasPosition = Vector2.new(0, centerTop / scrollable * sp)
		end
		populate()
	end

	-- A road that grew (the Catalog arrived after the first build) or whose current step moved starts centred again; a kept
	-- scroll position would point into the old, shorter list.
	local focusKey = `{#rows}/{if focus then math.floor(focus) else 0}`
	if focusKey ~= self._focusKey then
		self._focusKey = focusKey
		self._recenter = true
	end
	list.CanvasSize = UDim2.fromOffset(0, canvasH)
	self._centerRoad()
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(populate)
	self._scrolls.Road = list
end

-- 1v1 leaderboard, the left panel: the top 100 by Dice Rating (rank, name, DR), the player's own row outlined, and a bar at the
-- bottom with their standing ("YOU - TOP #15312"). Rows are built only near the visible part of the list, like the road.
local BOARD_ROW, BOARD_GAP, BOARD_BAR = 54, 6, 52
local PODIUM = { Color3.fromRGB(252, 213, 26), Color3.fromRGB(205, 210, 220), Color3.fromRGB(214, 140, 80) }
function View:_buildBoard(pnl)
	local L = self._L
	local w = L.lw
	local narrow = w < 190 -- phones: the rows keep the rank, head and name on one line and the DR under the name
	local barH = if narrow then 64 else BOARD_BAR
	header(pnl, "LEADERBOARD", w)
	local rows = self._board
	local viewH = L.h - HEAD_H - barH - 14
	local list = scroll(pnl, "Board", 6, HEAD_H, w - 12, viewH)
	local rowW = w - 28
	local pitch = BOARD_ROW + BOARD_GAP
	local canvasH = 6 + #rows * pitch
	local me = Players.LocalPlayer.UserId
	if #rows == 0 then
		label(list, {
			Name = "Empty",
			Text = "NO RANKED PLAYERS YET",
			Size = 18,
			X = (w - 12) / 2,
			Y = 60,
			W = w - 40,
			Color = GREY,
			Stroke = 2,
		})
	end
	local function buildEntry(i: number)
		local row = rows[i]
		local mine = row.U == me
		local strip = Chrome.strip(list, {
			Name = "Lb" .. i,
			Position = UDim2.fromOffset(8, 6 + (i - 1) * pitch),
			Size = UDim2.fromOffset(rowW, BOARD_ROW),
			ZIndex = list.ZIndex + 1,
		})
		strip.UIStroke.Color = rankTint((PlayLogic.rankAt(row.V)))
		local z = strip.ZIndex + 1
		label(strip, {
			Name = "Rank",
			Text = "#" .. i,
			Size = if narrow then 16 else 20,
			AX = 0,
			X = if narrow then 6 else 10,
			Y = BOARD_ROW / 2,
			W = if narrow then 32 else 54,
			Color = PODIUM[i] or WHITE,
			Z = z,
		})
		local head = make("ImageLabel", {
			Name = "Head",
			BackgroundColor3 = Color3.fromRGB(26, 28, 44),
			Image = `rbxthumb://type=AvatarHeadShot&id={row.U}&w=150&h=150`,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(if narrow then 38 else 58, BOARD_ROW / 2),
			Size = if narrow then UDim2.fromOffset(32, 32) else UDim2.fromOffset(40, 40),
			ZIndex = z,
		}, strip)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, head)
		make("UIStroke", { Color = strip.UIStroke.Color, Thickness = 2 }, head)
		label(strip, {
			Name = "Name",
			Text = tostring(row.N),
			Size = if narrow then 15 else 18,
			AX = 0,
			X = if narrow then 76 else 106,
			Y = if narrow then 16 else BOARD_ROW / 2,
			W = if narrow then rowW - 80 else rowW - 106 - 84,
			Color = if mine then ORANGE else WHITE,
			Stroke = 2,
			Z = z,
		})
		label(strip, {
			Name = "Dr",
			Text = PlayLogic.short(row.V),
			Size = if narrow then 15 else 18,
			AX = if narrow then 0 else nil,
			X = if narrow then 76 else rowW - 44,
			Y = if narrow then 36 else 15,
			W = if narrow then rowW - 76 - 26 else 76,
			Color = GREY,
			Stroke = 2,
			Z = z,
		})
		local rankName, rankTier = PlayLogic.rankAt(row.V)
		icon(strip, emblem(rankName .. rankTier), if narrow then rowW - 16 else rowW - 44, if narrow then 36 else 38, if narrow then 20 else 24, if narrow then 20 else 24, z) -- the rank shield under the DR
		return strip
	end
	local built = {}
	local scrollable = math.max(1, canvasH - viewH)
	local function span(): number
		return list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y
	end
	local function populate() -- the scroll position is in screen pixels and the menu's scale moves: use the fraction
		local sp = span()
		local top = if sp > 0 then list.CanvasPosition.Y / sp * scrollable else 0
		for i = 1, #rows do
			local y = 6 + (i - 1) * pitch
			local near = y + BOARD_ROW >= top - viewH and y <= top + 2 * viewH
			local far = y + BOARD_ROW < top - 2 * viewH or y > top + 3 * viewH
			if near and not built[i] then
				built[i] = buildEntry(i)
			elseif far and built[i] then
				built[i]:Destroy()
				built[i] = nil
			end
		end
	end
	list.CanvasSize = UDim2.fromOffset(0, canvasH)
	populate()
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(populate)
	self._scrolls.Board = list
	-- the player's own standing
	local bar = Chrome.strip(pnl, {
		Name = "Standing",
		Position = UDim2.fromOffset(10, L.h - barH - 8),
		Size = UDim2.fromOffset(w - 20, barH),
		ZIndex = pnl.ZIndex + 2,
		Radius = 12,
	})
	bar.UIStroke.Color = rankTint(if self._rating then self._rating.Rank else "Bronze")
	local dr = if self._rating then self._rating.DR else 0
	local played = self._rating ~= nil and self._rating.Wins + self._rating.Losses > 0
	label(bar, {
		Name = "Me",
		Text = PlayLogic.standing(self._myRank, played),
		Size = if narrow then 15 else 20,
		AX = 0,
		X = if narrow then 8 else 12,
		Y = if narrow then 18 else barH / 2,
		W = if narrow then w - 36 else w - 20 - 24 - 80,
		Color = ORANGE,
	})
	label(bar, {
		Name = "MyDr",
		Text = `{PlayLogic.short(dr)} DR`,
		Size = if narrow then 16 else 18,
		AX = if narrow then 0 else nil,
		X = if narrow then 8 else w - 20 - 46,
		Y = if narrow then 44 else 14,
		W = if narrow then w - 70 else 80,
		Color = WHITE,
		Stroke = 2,
	})
	icon(bar, emblem(`{if self._rating then self._rating.Rank else "Bronze"}{if self._rating then self._rating.Tier else 1}`), if narrow then w - 36 else w - 20 - 46, if narrow then 44 else 37, 24, 24, bar.ZIndex + 1)
end

function View:_buildRanks()
	local L = self._L
	local left = panel(self, "RecordPanel", 0, L.lw)
	local mid = panel(self, "RoadPanel", L.midX, L.mid)
	local right = panel(self, "RankPanel", L.rightX, L.rw)
	local rating = self._rating -- RatingLogic.rating(snap.Rating), nil on an old snapshot
	local mine = if rating then rating.Rank else "Bronze"
	local function tint(rank: string): Color3
		local c = RatingLogic.rankColor(rank)
		return Color3.fromRGB(c[1], c[2], c[3])
	end
	local ranks = PlayLogic.RANKS
	local tier = if rating then rating.Tier else 1
	self:_buildRoad(mid, tint)
	self:_buildBoard(left)
	-- your rank, DR, progress, streak, 1V1 button
	local rk
	for _, r in ranks do
		if r.Id == mine then
			rk = r
		end
	end
	rk = rk or ranks[1]
	local rw = L.rw
	local phone = L.h < 440
	local startH = math.clamp(math.max(round(L.h * 0.157), math.ceil(46 / K)), 56, 80) -- >= 44 real px tall
	local startW = math.min(rw - 24, startH * START_ASP)
	local availH = L.h - startH - 22
	local info = scroll(right, "Info", 0, 0, rw, availH - 26)
	local top = 30 -- the content sits a little lower in the frame
	local art = emblem(rk.Art .. (if rk.Id == mine then tostring(tier) else "1"))
	local sh = math.min(112, availH * 0.36)
	local glow = Draw.img(info, { Name = "Glow", ZIndex = info.ZIndex + 1 })
	Draw.apply(glow, Q.GlowRadial, rw / 2, top + sh / 2, sh * 2.2, sh * 2.2)
	glow.ImageColor3 = tint(rk.Id)
	icon(info, art, rw / 2, top + sh / 2, sh * art.Size.X / art.Size.Y, sh, info.ZIndex + 2).Name = "Shield"
	local y = top + sh + 2
	label(info, {
		Name = "RankName",
		Text = if rk.Id == mine and rating then RatingLogic.tierLabel(rating) else rk.Name .. " I",
		Size = fitSize(rk.Name, rw - 24, 36, floorSize()),
		Fixed = true,
		X = rw / 2,
		Y = y + 18,
		W = rw - 24,
		Color = tint(rk.Id),
	})
	y += 48
	local prog = RatingLogic.progress(self._ratingRaw)
	local bar = make("Frame", {
		Name = "ProgressBar",
		BackgroundColor3 = Color3.fromRGB(20, 22, 38),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(60, y),
		Size = UDim2.fromOffset(rw - 84, 16),
		ZIndex = info.ZIndex + 1,
	}, info)
	icon(info, PlaySprites.Trophy, 40, y + 8, 28, 26, info.ZIndex + 1)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, bar)
	make("UIStroke", { Color = Chrome.PanelRim, Thickness = 2 }, bar)
	local fill = make("Frame", {
		Name = "Fill",
		BackgroundColor3 = tint(rk.Id),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(prog.Frac, 1),
		ZIndex = bar.ZIndex + 1,
	}, bar)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, fill)
	y += 16
	if prog.Text ~= "" then
		label(info, {
			Name = "ProgressText",
			Text = prog.Text,
			Size = 18,
			X = rw / 2,
			Y = y + 14,
			W = rw - 24,
			Color = GREY,
			Stroke = 2,
		})
		y += 28
	end
	-- streak box: the fire, the current win streak, and the best streak / record beside it
	local boxH = if phone then 104 else 76
	y += 30
	local card = Chrome.strip(info, {
		Name = "StreakBox",
		Position = UDim2.fromOffset(if phone then 12 else 24, y),
		Size = UDim2.fromOffset(rw - (if phone then 24 else 48), boxH),
		ZIndex = info.ZIndex + 1,
		Radius = 14,
	})
	card.UIStroke.Color = tint(rk.Id)
	local cz = card.ZIndex + 1
	local streakNow = if rating then rating.Streak else 0
	icon(card, PlaySprites.StreakFire, if phone then 24 else 34, if phone then 30 else boxH / 2, if phone then 28 else 40, if phone then 40 else 58, cz)
	label(card, {
		Name = "StreakNumber",
		Text = tostring(streakNow),
		Size = if phone then 30 else 40,
		X = if phone then 70 else 90,
		Y = if phone then 24 else boxH / 2 - 8,
		W = if phone then 56 else 70,
		Color = if streakNow > 0 then ORANGE else GREY,
		Z = cz,
	})
	label(card, {
		Name = "StreakCaption",
		Text = "WIN STREAK",
		Size = if phone then 12 else 13,
		X = if phone then 78 else 90,
		Y = if phone then 52 else boxH / 2 + 20,
		W = if phone then 96 else 80,
		Color = GREY,
		Stroke = 2,
		Z = cz,
	})
	label(card, {
		Name = "Best",
		Text = `BEST STREAK  {if rating then rating.BestStreak else 0}`,
		Size = if phone then 15 else 16,
		AX = if phone then 0.5 else 0,
		X = if phone then (rw - 24) / 2 else 150,
		Y = if phone then 74 else boxH / 2 - 12,
		W = if phone then rw - 36 else rw - 48 - 150 - 8,
		Color = WHITE,
		Stroke = 2,
		Z = cz,
	})
	label(card, {
		Name = "Record",
		Text = `{RatingLogic.winPercent(rating)}% WIN RATE`,
		Size = if phone then 15 else 16,
		AX = if phone then 0.5 else 0,
		X = if phone then (rw - 24) / 2 else 150,
		Y = if phone then 94 else boxH / 2 + 12,
		W = if phone then rw - 36 else rw - 48 - 150 - 8,
		Color = GREY,
		Stroke = 2,
		Z = cz,
	})
	y += boxH + 8
	local duel = self._duel
	if duel.Note then
		label(info, {
			Name = "DuelNote",
			Text = duel.Note,
			Size = 18,
			X = rw / 2,
			Y = y + 14,
			W = rw - 24,
			Color = GREY,
			Stroke = 2,
		})
		y += 28
	end
	label(right, { -- sits right above the button
		Name = "MatchCaption",
		Text = if phone then "Matched within 1 rank" else "Opponents are within one rank of yours.",
		Size = 18,
		X = rw / 2,
		Y = L.h - startH - 12 - 16,
		W = rw - 24,
		Color = GREY,
		Stroke = 2,
		Z = right.ZIndex + 5,
	})
	info.CanvasSize = UDim2.fromOffset(0, y + 8)
	self._scrolls.Info = info
	local hit, setOn, btnLabel = bigButton(
		right,
		duel.Label or "FIND MATCH",
		startW,
		startH,
		rw / 2,
		L.h - startH / 2 - 12,
		right.ZIndex + 5,
		RatingLogic.QUEUE_WIDEST
	)
	self._duelLabel = btnLabel
	setOn(duel.State == "Find" or duel.State == "Searching")
	hit.Activated:Connect(function()
		local s = self._duel
		if s.State == "Find" or s.State == "Searching" then
			if self._onDuel then
				self._onDuel(s.State == "Find")
			end
		elseif s.Note and self._onDuelBlocked then
			self._onDuelBlocked(s.Note) -- disabled: the controller answers with a toast
		end
	end)
end

-- Build -------------------------------------------------------------------------------------------------------

function View:_build()
	if not self._L or not self._root.Parent then
		return
	end
	local L = compute(self._L.W, self._L.H, self._page == 2)
	self._L = L
	local keep = {}
	for name, s in self._scrolls do
		if s.Parent then
			keep[name] = s.CanvasPosition
		end
	end
	for _, c in self._root:GetChildren() do
		c:Destroy()
	end
	table.clear(self._scrolls)
	self._startBtn, self._setStartOn, self._duelLabel = nil, nil, nil
	if self._page == 2 then
		self:_buildRanks()
	else
		self:_buildLeft(panel(self, "WorldsPanel", 0, L.lw))
		self:_buildMid(panel(self, "MilestonesPanel", L.midX, L.mid))
		self:_buildRight(panel(self, "WorldPanel", L.rightX, L.rw))
	end
	for name, s in self._scrolls do
		if keep[name] and not (name == "Road" and self._recenter) then
			s.CanvasPosition = keep[name]
		end
	end
	self._recenter = false
end

-- Setters arrive together on every render: one rebuild per frame.
function View:_queue()
	if self._queued then
		return
	end
	self._queued = true
	task.defer(function()
		self._queued = false
		self:_build()
	end)
end

function View.new(slot)
	local self = setmetatable({}, View)
	self._conns, self._scrolls = {}, {}
	self._page, self._worlds, self._selected, self._rows, self._road = 1, {}, nil, {}, {}
	self._board, self._myRank = {}, nil
	self._tiles, self._boss, self._startState = {}, nil, "Disabled"
	self._duel, self._ratingRaw, self._rating = { State = "Disabled", Label = "FIND MATCH" }, nil, nil
	self._root = make(
		"Frame",
		{ Name = "PlayView", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = slot.ZIndex + 1 },
		slot
	)
	local pending = false
	local function relayout()
		if pending or slot.Size.X.Offset <= 0 or slot.Size.Y.Offset <= 0 then
			return
		end
		pending = true
		task.defer(function() -- Size and the Compact attribute change together in one Fit: build once
			pending = false
			if not self._root.Parent then
				return
			end
			local w, h = slot.Size.X.Offset, slot.Size.Y.Offset
			local k = 1
			local a = slot
			while a and a.Name ~= "Root" do -- real px per design px: every UIScale above the slot except the open animation's Pop
				for _, c in a:GetChildren() do
					if c:IsA("UIScale") and c.Name ~= "Pop" then
						k *= c.Scale
					end
				end
				a = a.Parent
			end
			local L = self._L
			if L and L.W == w and L.H == h and math.abs(K - k) < 1e-3 then
				return
			end
			K = k
			self._L = compute(w, h, self._page == 2)
			self:_build()
		end)
	end
	table.insert(self._conns, slot:GetPropertyChangedSignal("Size"):Connect(relayout))
	table.insert(self._conns, slot:GetAttributeChangedSignal("Compact"):Connect(relayout))
	relayout()
	return self
end

function View:SetPage(i: number)
	if self._page ~= i then
		self._page = i
		self:_queue()
	end
end

function View:SetWorlds(list)
	self._worlds = list
	self:_queue()
end

function View:SetSelected(id: string?)
	if self._selected ~= id then
		self._selected = id
		self:_queue()
	end
end

function View:SetMilestones(rows)
	self._rows = rows
	self:_queue()
end

-- rows = PlayLogic.rankRoad
function View:SetRoad(rows)
	local parts = table.create(#rows)
	for i, r in rows do -- every render sends the road: rebuild only when something on it changed
		parts[i] = `{r.Id}{r.State}{if r.Current then "*" else ""}{if r.Busy then "!" else ""}`
	end
	local key = table.concat(parts, ",")
	self._road = rows
	if key ~= self._roadKey then
		self._roadKey = key
		self:_queue()
	end
end

function View:OnRankClaim(cb)
	self._onRankClaim = cb
end

function View:SetRepeat(tiles, boss: string?)
	self._tiles, self._boss = tiles, boss
	self:_queue()
end

function View:SetStartState(state: string)
	self._startState = state
	if self._setStartOn and self._startBtn and self._startBtn.Parent then
		self._setStartOn(state == "Ready")
	end
end

function View:OnSelect(cb)
	self._onSelect = cb
end

function View:OnLocked(cb)
	self._onLocked = cb
end

function View:OnStart(cb)
	self._onStart = cb
end

function View:SetCoopState(state: string)
	if self._coopState ~= state then
		self._coopState = state
		self:_queue()
	end
end

-- state = RatingLogic.queueButton(...) ({ State = "Find"|"Searching"|"Matched"|"Disabled", Label, Note }); rating = snap.Rating (nil on an old snapshot).
function View:SetDuel(state, rating)
	self._duel, self._ratingRaw, self._rating = state, rating, RatingLogic.rating(rating)
	self:_queue()
end

-- Live search timer: swaps the button text in place (no rebuild); the next build draws the state's own label.
function View:SetDuelLabel(str: string)
	local l = self._duelLabel
	if l and l.Parent and l.Text ~= str then
		l.Text = str
	end
end

function View:OnDuel(cb)
	self._onDuel = cb
end

function View:OnDuelBlocked(cb)
	self._onDuelBlocked = cb
end

function View:OnCoop(cb)
	self._onCoop = cb
end

function View:OnClaim(cb)
	self._onClaim = cb
end

function View:SetScroll(y: number)
	for name, s in self._scrolls do
		if name ~= "Road" then -- the trophy road reopens on the player's own step instead (RecenterRoad)
			s.CanvasPosition = Vector2.new(0, y)
		end
	end
end

-- rows = the top of the DR board ({ U = userId, N = name, V = DR }, best first); rank = the player's own rank when known.
function View:SetBoard(rows, rank: number?)
	local key = `{#rows}|{if rows[1] then rows[1].U .. rows[1].V else ""}|{if rows[#rows]
		then rows[#rows].U .. rows[#rows].V
		else ""}|{rank}`
	self._board, self._myRank = rows, rank
	if key ~= self._boardKey then
		self._boardKey = key
		self:_queue()
	end
end

-- The menu was (re)opened: put the road back on the player's own step.
function View:CenterRoad()
	if self._centerRoad then
		self._centerRoad()
	end
end

function View:Destroy()
	self._cycGen = (self._cycGen or 0) + 1
	if self._tipConn then
		self._tipConn:Disconnect()
	end
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	self._root:Destroy()
end

return View
