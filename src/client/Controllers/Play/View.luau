-- Play menu view: the full-screen first page (your team and the mode cards, page 0) and six pages in the shared window's content box over it
-- (the Shell draws the title and the close X):
--   STORY: world title + chips, stage nodes, Drops / Enemies cards, START, world carousel (one scrolling panel)
--   CHALLENGES / RAIDS / ODYSSEY / RANGER: the STORY look for the picked challenge / the picked raid / the picked Ranger level (title, Rewards / Drops, Effects, START, bottom cards)
--   1v1:    DR leaderboard | trophy road (scrolls) | your rank, DR, progress, streak, 1V1 RANKED ready button
-- Visual only. Design px under the shell's UIScale; one layout path from the slot's Size offset (1068 x 507 at the Full tier,
-- smaller on phones, where the lists and the right column scroll). Fixed-shape art is drawn whole at its native aspect.
-- View.new(slot, parent) -> :ShowHub(on) :DimHub(on) :OnHubClose(cb()) :SetPage(0..6) :SetModes(rows) :OnMode(cb(page)) :OnBack(cb()) :SetWorlds(list) :SetSelected(id) :SetMilestones(rows) :SetRepeat(tiles, boss)
--   :SetStartState("Ready"|"Busy"|"Disabled") :OnSelect(cb(id)) :OnLocked(cb(id)) :OnStart(cb()) :OnClaim(cb(row))
--   :SetScroll(0) :Destroy()
-- worlds = PlayLogic.worlds, rows = PlayLogic.milestones, tiles / boss = PlayLogic.repeatTiles.

local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local UiKit = require(script.Parent.Parent.UiKit)
local Parts = require(script.Parent.Parent.Bag.Parts)
local BagSprites = require(script.Parent.Parent.Bag.BagSprites)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local RarityCell = require(script.Parent.Parent.RarityCell)
local Draw = require(script.Parent.Parent.QuestLog.Draw)
local Shared = require(script.Parent.Parent.SharedSprites)
local Sprites = require(script.Parent.Parent.Sprites)
local PlaySprites = require(script.Parent.PlaySprites)
local StarArt = require(script.Parent.Parent.Roll.RollSprites).StarCommon -- white: a stage star, tinted
local CoopLogic = require(script.Parent.CoopLogic)
local PlayLogic = require(script.Parent.PlayLogic)
local RatingLogic = require(script.Parent.Parent.RatingLogic)
local RankSprites = require(script.Parent.Parent.RankSprites)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local RewardCell = require(script.Parent.Parent.RewardCell)
local BossPortraits = require(script.Parent.Parent.BossPortraitSprites)

local Q = Draw.Q
local make = UiKit.make

local WHITE = Color3.new(1, 1, 1)
local YELLOW_HEX = "#FDEA0A"
local YELLOW = Color3.fromRGB(253, 234, 10)
local GREY = Color3.fromRGB(150, 150, 160)
local ORANGE = Color3.fromRGB(248, 130, 20)
local function rankTint(rank: string): Color3
	local c = RatingLogic.rankColor(rank)
	return Color3.fromRGB(c[1], c[2], c[3])
end
local GLOW_IN = Color3.fromRGB(253, 239, 10)

local function whole(size: Vector2) -- sprite record whose ink is the whole (tight) export
	return { Size = size, Ink = Rect.new(0, 0, size.X, size.Y) }
end
-- Gold / Gems always draw the HUD's currency sprites (owner rule); the sizes are the Shared_Coin / Shared_Gem exports.
local COIN = { Image = Sprites.Coin, Size = Shared.Coin.Size, Ink = whole(Shared.Coin.Size).Ink }
local GEM = { Image = Sprites.Gem, Size = Shared.Gem.Size, Ink = whole(Shared.Gem.Size).Ink }
local DUO = { Image = Shared.Moment.Duo, Size = Vector2.new(1, 1), Ink = Rect.new(0, 0, 1, 1) }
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
local BANNER = PlayLogic.BANNER
local ASP = 413 / 173 -- world banner aspect (w / h)
local START_ASP = 458 / 120
local btnAsp = START_ASP -- phones: a chunkier pill (set per build), the slim art ratio leaves START too small to hit

local round = UiKit.round

local K = UiKit.PC_SCALE -- every screen shows the PC layout
local hitK = 1 -- the actual real px per design px (set per build): invisible hit boxes stay 44 real px on phones

local function measure(str: string, size: number): number
	return TextService:GetTextSize(str, size * K, Enum.Font.FredokaOne, Vector2.new(1e5, 1e5)).X / K
end

local function floorSize(): number -- the 12 real px text floor, in design px
	return math.ceil(12 / K)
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
	local sf = make("ScrollingFrame", {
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
	Chrome.scrollBar(sf) -- the Dice menu's bar look
	return sf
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
		Color = Color3.fromRGB(200, 225, 255),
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

-- START on every page: the same small pill under the cards.
local PILL_ASP = 3.2 -- about 112 x 35
local function pillHeight(sc: (number) -> number): number
	return math.max(sc(35), math.min(math.ceil(26 / K), 28))
end

-- To the right of a START button: who plays, or what a friend would add (Balance.CoopFriendGemBonus).
local function teamTag(btn: GuiObject, h: number, size: number)
	local th = math.max(round(h * 0.75), math.ceil(18 / K))
	local px = math.floor(th * 0.62)
	local str = if size > 1 then `CO-OP, {size} PLAYERS` else "+15% WITH A FRIEND"
	local tw = round(Parts.measure(str, px) + th + 18)
	local tag = Chrome.panel(btn, {
		Name = "TeamTag",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(1, 10, 0.5, 0),
		Size = UDim2.fromOffset(tw, th),
		ZIndex = btn.ZIndex + 2,
		Radius = math.floor(th / 2),
		Rim = 2,
	})
	icon(tag, if size > 1 then DUO else GEM, 4 + th / 2, th / 2, th * 0.8, th * 0.8, btn.ZIndex + 3)
	Parts.text(tag, {
		Name = "Label",
		Text = str,
		TextColor3 = Chrome.Gold,
		TextSize = px,
		Position = UDim2.fromOffset(th + 4, 0),
		Size = UDim2.fromOffset(tw - th - 10, th),
		ZIndex = btn.ZIndex + 3,
	}, 2)
end

local View = {}
View.__index = View
local startButton -- with the Challenges page below; the Story page uses it too

-- Column shares of the free width (the STORY mockup, 331 / 399 / 333 of 1060); the 1v1 page uses the same three frames.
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
	return Chrome.panel(self._host, {
		Name = name,
		Position = UDim2.fromOffset(x, L.y),
		Size = UDim2.fromOffset(w, L.h),
		ZIndex = self._host.ZIndex + 1,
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

-- STORY: milestones ------------------------------------------------------------------------------------------

local chipArt = RewardCell.Art

-- Cells spread evenly between x0 and x1, centred on the line y = ly.
local function layoutChips(strip, chips, x0: number, x1: number, ly: number, ch: number, z: number, gapPx: number?)
	local n = #chips
	if n == 0 then
		return
	end
	local gap = gapPx or 10
	local cw = math.min(ch, math.floor((x1 - x0 - gap * (n + 1)) / n)) -- square cells
	ch = cw -- (a narrow row shrinks the height with the width: never a tall slab)
	local left = x0 + ((x1 - x0) - (n * cw + (n - 1) * gap)) / 2
	for i, chip in chips do
		local x = round(left + (i - 1) * (cw + gap))
		RewardCell.Build(strip, chip, x, round(ly - ch / 2), cw, z, i)
	end
end

local function buildRow(list, row, y: number, w: number, h: number, R, onClaim, hitMin: number)
	local strip = Chrome.strip(list, {
		Name = "Row" .. (row.Id or row.Wave),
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
	local slotted = claim or claimed -- a claimable row has CLAIM, a claimed one a greyed CLAIMED, in the same slot (no badge on either)
	local badge = if slotted then nil else Shared.Padlock
	local top = if R.narrow then 20 else h / 2 -- narrow rows: WAVE and CLAIM on the top line, the rewards under them
	if badge then
		icon(strip, badge, R.badgeX or 10 + bd / 2, top, bd, bd, z).Name = "Badge"
	end
	local dx = if slotted and not R.narrow and not R.claimRight then 8 + 76 + 8 else R.dx -- a claimable row has no badge: more room for the rewards
	local claimInSlot = slotted and not R.claimRight -- the button takes the WAVE text's place; the reward icon stays
	if not claimInSlot then
		label(strip, {
			Name = "Wave",
			Text = row.Name or ("WAVE " .. row.Wave), -- stage rows carry their own name
			Size = R.wave,
			Fixed = true,
			AX = 0,
			X = if R.narrow and slotted then 10 else R.waveX, -- no badge on a claimable row: WAVE starts at the edge, clear of CLAIM
			Y = top,
			W = R.waveW + 8,
			Color = tint,
			Z = z,
		})
	end
	if slotted then
		local hit = make("ImageButton", {
			Name = "Claim",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(
				round(if R.narrow then w - 44 elseif R.claimRight then w - 49 else 8 + 38),
				round(top)
			),
			Size = UDim2.fromOffset(if R.narrow then 68 else 78, if R.narrow then hitMin else math.max(h, hitMin)),
			ZIndex = z + 1,
		}, strip)
		Parts.interact(hit)
		local visual = Parts.button(hit, {
			Name = "Visual",
			Style = if claim then "Green" else "Grey",
			Label = row.ButtonLabel or (if claim then "CLAIM" else "CLAIMED"),
			TextSize = if claim then (if R.narrow then 16 else 20) else (if R.narrow then 12 else 14),
			Size = UDim2.fromOffset(if R.narrow then 66 else 76, if R.narrow then 24 else 38),
			Enabled = claim and not row.Busy,
		})
		visual.AnchorPoint = Vector2.new(0.5, 0.5)
		visual.Position = UDim2.fromScale(0.5, 0.5)
		visual.Interactable = false -- the hit box takes the tap
		visual.Selectable = false
		visual.Label.TextTruncate = Enum.TextTruncate.None
		hit.Active = claim
		hit.Activated:Connect(function()
			if claim and onClaim then
				onClaim(row)
			end
		end)
	end
	if not R.narrow then
		Chrome.divider(strip, {
			Name = "Divider",
			Position = UDim2.fromOffset(math.round(dx * K) / K, 10), -- whole real px, so every row's bar is the same thickness
			Size = UDim2.fromOffset(math.max(2, math.round(3 * K)) / K, h - 20),
			ZIndex = z,
		})
	end
	local ly = if R.narrow then h - 37 else h / 2 -- the rewards' line
	layoutChips(strip, row.Chips, dx + 3, w - 4, ly, if R.narrow then 58 else h - 12, z, if R.narrow then 6 else nil)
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
			ww = math.max(ww, measure(r.Name or ("WAVE " .. r.Wave), a))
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

-- STORY page ---------------------------------------------------------------------------------------------------------
-- One panel that scrolls down when the slot is short: world title, chips, stage nodes, Drops / Enemies cards, START and the
-- world carousel. Wide slots put the world art and the buttons in a right column; narrow ones stack them.

local GOLD = Color3.fromRGB(255, 200, 40)
local BLUE = Color3.fromRGB(52, 112, 226)
local DARK = Color3.fromRGB(20, 20, 26)

-- Rounded dark capsule with fitted text; returns its width.
local function pill(
	parent,
	name: string,
	text: string,
	x: number,
	y: number,
	h: number,
	z: number,
	edge: Color3,
	tint: Color3?
)
	local size = math.max(floorSize(), math.round(h * 0.5))
	local pw = round(measure(text, size) + 24)
	local f = make("Frame", {
		Name = name,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(pw, h),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		ZIndex = z,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
	make("UIStroke", { Color = edge, Thickness = 2 }, f)
	label(f, {
		Name = "Text",
		Text = text,
		Size = size,
		Fixed = true,
		Color = tint,
		X = pw / 2,
		Y = h / 2,
		W = pw - 8,
		Stroke = 2,
		Z = z + 1,
	})
	return pw, f
end

-- Shared page pieces (STORY / CHALLENGES / RAIDS) -----------------------------------------------------------------------

-- Text that wraps inside w x h: the largest size from o.Size down to o.Min whose wrapped height fits.
local function wrapLabel(parent, o)
	local size, min = o.Size, o.Min or floorSize()
	while size > min do
		local box = TextService:GetTextSize(o.Text, size * K, Enum.Font.FredokaOne, Vector2.new(o.W * K, 1e5))
		if box.Y / K <= o.H then
			break
		end
		size -= 1
	end
	local l = Parts.text(parent, {
		Name = o.Name,
		Text = o.Text,
		TextSize = size,
		TextColor3 = o.Color or WHITE,
		Position = UDim2.fromOffset(round(o.X), round(o.Y)),
		Size = UDim2.fromOffset(round(o.W), round(o.H)),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		ZIndex = o.Z or parent.ZIndex + 1,
	}, 2)
	l.TextTruncate = Enum.TextTruncate.None
	return l
end

-- A portrait is cut flat at the chest: fade that edge out so it melts into the art behind it.
local function fadeFeet(image)
	make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.6, 0),
			NumberSequenceKeypoint.new(0.95, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, image)
end

-- The shade over a page's picture: dark on the left under the text and at the foot under the cards, clear on the right.
local FADES = {
	FadeLeft = {
		0,
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(0.4, 0.4),
			NumberSequenceKeypoint.new(0.7, 0.85),
			NumberSequenceKeypoint.new(1, 1),
		}),
	},
	FadeBottom = {
		90,
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.55, 0.85),
			NumberSequenceKeypoint.new(1, 0.2),
		}),
	},
}

-- The page frame: `image` (a banner) fills the whole window up to its rim, behind the title ribbon, under a dark left and bottom fade; the
-- body on top holds the text and cards. Everything is sized to fit the slot (only the strips and the carousel scroll sideways). Returns
-- the metrics the pages lay out from.
function View:_stage(image: string?)
	local L = self._L
	local up = self._host.Position.Y.Offset -- the BACK row above this page
	local slot = self._root.Parent
	local window = slot.Parent.Size -- the Shell sets it before the slot's own size
	local radius = UDim.new(0, Chrome.FILL_R)
	local back = make("Frame", {
		Name = "Backdrop",
		BackgroundColor3 = Color3.fromRGB(14, 14, 22),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(
			Chrome.FILL_INSET - slot.Position.X.Offset,
			Chrome.FILL_INSET - slot.Position.Y.Offset - up
		),
		Size = UDim2.fromOffset(window.X.Offset - 2 * Chrome.FILL_INSET, window.Y.Offset - 2 * Chrome.FILL_INSET),
		ZIndex = self._host.ZIndex,
	}, self._host)
	make("UICorner", { CornerRadius = radius }, back)
	if image then
		local art = make("ImageLabel", {
			Name = "Art",
			BackgroundTransparency = 1,
			Image = image,
			ImageTransparency = 0.1,
			ScaleType = Enum.ScaleType.Crop,
			Size = UDim2.fromScale(1, 1),
			ZIndex = back.ZIndex,
		}, back)
		make("UICorner", { CornerRadius = radius }, art)
		for name, fade in FADES do
			local f = make("Frame", {
				Name = name,
				BackgroundColor3 = Color3.fromRGB(8, 8, 16),
				BorderSizePixel = 0,
				Size = UDim2.fromScale(1, 1),
				ZIndex = back.ZIndex,
			}, back)
			make("UICorner", { CornerRadius = radius }, f)
			make("UIGradient", { Rotation = fade[1], Transparency = fade[2] }, f)
		end
	end
	local pnl = make("Frame", {
		Name = "StagePanel",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, -up), -- from the content's top edge, behind the BACK pill
		Size = UDim2.fromOffset(L.W, up + L.y + L.h),
		ZIndex = self._host.ZIndex + 1,
	}, self._host)
	local body = make("Frame", {
		Name = "Info",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, up + L.y),
		Size = UDim2.fromOffset(L.W, L.h),
		ZIndex = pnl.ZIndex + 1,
	}, pnl)
	local tight, wide = L.h < 440, L.W >= 700 -- phones / wide slots
	local pad = if tight then 10 else 18
	return {
		pnl = pnl,
		body = body,
		z = body.ZIndex + 1,
		tight = tight,
		wide = wide,
		pad = pad,
		colW = if wide then math.floor(L.W * 0.62) else L.W - 2 * pad,
	}
end

-- Big title, caption line (Rich = rich text, Plain = the same text for measuring) and a row of pills. Returns the y under them and
-- the pill frames by name.
local function titleBlock(M, sc: (number) -> number, o)
	local body, z, pad, colW = M.body, M.z, M.pad, M.colW
	local y = sc(8)
	local tsz = fitSize(o.Title, colW, sc(40) + 5, floorSize())
	label(body, {
		Name = "PageTitle",
		Text = o.Title,
		Size = tsz,
		Fixed = true,
		AX = 0,
		X = pad,
		Y = y + tsz * 0.65,
		W = colW,
		Stroke = 4,
		Z = z,
	})
	y += sc(46) + 5
	label(body, {
		Name = "PageCaption",
		Text = o.Rich,
		Plain = o.Plain,
		Rich = true,
		Size = sc(17),
		AX = 0,
		X = pad,
		Y = y + sc(10),
		W = colW,
		Stroke = 2,
		Z = z,
	})
	y += sc(22) + 6
	local ph, px, refs = math.max(sc(24), math.min(math.ceil(14 / K), 28)), pad, {}
	for _, p in o.Pills do
		local w, f = pill(body, p.Name, p.Text, px, y, ph, z, p.Edge, p.Tint)
		refs[p.Name] = f
		px += w + 8
	end
	return if #o.Pills > 0 then y + ph + sc(6) + 8 else y + 8, refs -- no pills: no empty row
end

-- Vertical budget under the title block: the cards row (heading + one reward-cell row), a button bh tall under it, and the carousel
-- pinned to the bottom. Spare height becomes air above the cards (at most maxLift), never a taller frame.
local function stack(L, M, y: number, sc: (number) -> number, bh: number, maxLift: number)
	local carH = math.max(64, sc(106))
	local carY = L.h - carH - 6
	local hb = sc(30) -- the heading band of the Drops / Enemies row
	local want = hb + 76 + 14 -- heading + the largest reward cell (76) + its 12 px glow inset
	local free = carY - y - bh - 14 - 6
	local lift = math.min(math.max(0, free - want) / 2, maxLift)
	local colsY = y + lift
	local colsH = math.min(want, free - lift)
	return {
		carH = carH,
		carY = carY,
		hb = hb,
		colsY = colsY,
		colsH = colsH,
		cell = math.clamp(colsH - hb - 14, 34, 76),
		btnY = colsY + colsH + 14 + bh / 2,
	}
end

-- Stage track: diamonds 1..n on one rail that fills with gold up to the last cleared stage, then INFINITE when `inf` is given (sizes
-- from the slot, not from the shell scale). Story stages and Ranger levels. Returns the y under them.
local STAR_ON, STAR_OFF = Color3.fromRGB(255, 208, 64), Color3.fromRGB(58, 62, 88)
local NODE_TONE = { -- top, bottom, rim
	Picked = { Color3.fromRGB(255, 196, 64), Color3.fromRGB(240, 108, 16), Color3.fromRGB(255, 240, 170) },
	Done = { Color3.fromRGB(88, 170, 255), Color3.fromRGB(30, 78, 205), Color3.fromRGB(170, 212, 255) },
	Open = { Color3.fromRGB(74, 78, 112), Color3.fromRGB(38, 40, 64), Color3.fromRGB(150, 156, 200) },
	Infinite = { Color3.fromRGB(176, 104, 255), Color3.fromRGB(84, 34, 190), Color3.fromRGB(220, 186, 255) },
	Locked = { Color3.fromRGB(40, 42, 58), Color3.fromRGB(24, 25, 38), Color3.fromRGB(78, 82, 106) },
}
local function nodeStrip(M, sc: (number) -> number, y: number, stages, inf, onPick): number
	local body, z, pad, colW = M.body, M.z, M.pad, M.colW
	local rows = table.clone(stages)
	if inf then
		table.insert(rows, inf)
	end
	local pitch = math.min(sc(76), math.floor((colW - 8) / #rows))
	local d = math.max(math.min(sc(60), pitch - 6), math.min(math.ceil(24 / K), 32)) -- corner to corner; a small touch floor
	pitch = math.max(pitch, d + 4)
	local cy = (d + 12) / 2 -- room for the picked node, which stands larger
	local starred = false -- Story: a cleared stage carries its stars instead of the check
	for _, row in stages do
		starred = starred or row.Stars ~= nil
	end
	local nodesH = d + 12 + (if starred then round(d * 0.16) else 0)
	local nodes = scroll(body, "Nodes", pad - 4, y, colW + 4, nodesH) -- the first node lines up with the title
	nodes.ScrollingDirection = Enum.ScrollingDirection.X
	nodes.ScrollBarThickness = 0
	nodes.CanvasSize = UDim2.fromOffset((#rows - 1) * pitch + d + 14, 0)
	nodes.ZIndex = z
	local nz = nodes.ZIndex
	local x0 = 6 + d / 2
	local railH = math.max(6, round(d * 0.16))
	local function rail(name: string, w: number, h: number, zi: number, color: Color3)
		local f = make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(x0, cy),
			Size = UDim2.fromOffset(w, h),
			ZIndex = zi,
		}, nodes)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
		return f
	end
	rail("Rail", (#rows - 1) * pitch, railH + 4, nz + 1, Color3.fromRGB(10, 10, 18))
	rail("RailInner", (#rows - 1) * pitch, railH, nz + 2, Color3.fromRGB(56, 60, 84))
	local run = 0 -- cleared from the start: the gold reaches the next node
	while run < #stages and stages[run + 1].Done do
		run += 1
	end
	if run > 0 then
		local fill = rail("RailFill", math.min(run, #rows - 1) * pitch, railH, nz + 3, WHITE)
		make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromRGB(255, 232, 120), Color3.fromRGB(255, 160, 24)),
		}, fill)
	end
	for i, row in rows do
		local sel, done = row.State == "Claimed", row.Done == true
		local locked = row.Open == false -- the padlock stays on a picked locked stage: it is only a rewards preview
		local tone = if sel
			then NODE_TONE.Picked
			elseif done then NODE_TONE.Done
			elseif locked then NODE_TONE.Locked
			elseif row.Stage then NODE_TONE.Open
			else NODE_TONE.Infinite
		local size = if sel then d + 8 else d
		local btn = make("ImageButton", {
			Name = "Node_" .. row.Id,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(x0 + (i - 1) * pitch, cy),
			Size = UDim2.fromOffset(size, size),
			ZIndex = nz + 4,
		}, nodes)
		local bz = btn.ZIndex
		local side = round(size * 0.68) -- a square on its corner, a touch inside the button box (its corners are round)
		local function diamond(name: string, w: number, zi: number, top: Color3, bottom: Color3)
			local f = make("Frame", {
				Name = name,
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = WHITE,
				BorderSizePixel = 0,
				Position = UDim2.fromScale(0.5, 0.5),
				Rotation = 45,
				Size = UDim2.fromOffset(w, w),
				ZIndex = zi,
			}, btn)
			make("UICorner", { CornerRadius = UDim.new(0.2, 0) }, f)
			make("UIGradient", { Rotation = 45, Color = ColorSequence.new(top, bottom) }, f) -- 45 on a 45 turn: straight down on screen
			return f
		end
		if sel then -- a soft halo behind the picked one
			for k = 1, 2 do
				diamond("Halo", side + 5 * k, bz, NODE_TONE.Picked[1], NODE_TONE.Picked[2]).BackgroundTransparency = 0.55
					+ 0.17 * k
			end
		end
		make("UIStroke", {
			Color = tone[3],
			Thickness = if sel then 3 else 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, diamond("Body", side, bz + 1, tone[1], tone[2]))
		diamond("Face", round(side * 0.74), bz + 2, tone[2]:Lerp(tone[1], 0.35), tone[1]:Lerp(tone[2], 0.25)) -- the inner face takes the light from below: a cut gem
		if locked then
			icon(btn, Shared.Padlock, size / 2, size / 2, size * 0.36, size * 0.36, bz + 3).Name = "Padlock"
		else
			label(btn, {
				Name = "Number",
				Text = if row.Stage then tostring(row.Stage) else "\u{221E}",
				Size = round(size * (if row.Stage then 0.42 else 0.56)),
				Fixed = true,
				X = size / 2,
				Y = size / 2,
				W = size,
				Stroke = 3,
				Z = bz + 3,
			})
		end
		if row.Stars then -- three across the lower corner, the middle one lower and larger
			for k = 1, 3 do
				local b = math.max(10, round(d * (if k == 2 then 0.36 else 0.3)))
				local sx, sy = size / 2 + (k - 2) * d * 0.3, size / 2 + d * (if k == 2 then 0.46 else 0.38)
				local star = icon(btn, StarArt, sx, sy, b, b, bz + 4)
				star.Name = `Star{k}`
				star.ImageColor3 = if PlayLogic.hasStar(row.Stars, k) then STAR_ON else STAR_OFF
			end
		elseif done then -- on the lower right edge, clear of the number
			local b = round(size * 0.36)
			local badge = make("Frame", {
				Name = "ClearedBadge",
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.fromRGB(16, 40, 24),
				BorderSizePixel = 0,
				Position = UDim2.fromScale(0.78, 0.78),
				Size = UDim2.fromOffset(b, b),
				ZIndex = bz + 4,
			}, btn)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, badge)
			make("UIStroke", { Color = Color3.fromRGB(110, 235, 90), Thickness = 1.5 }, badge)
			icon(badge, BagSprites.EquippedCheck, b / 2, b / 2, b * 0.62, b * 0.62, bz + 5).Name = "Cleared"
		end
		Parts.interact(btn)
		btn.Activated:Connect(function()
			onPick(row)
		end)
	end
	return y + nodesH + sc(4) + 8
end

-- Drops / Rewards card: heading with a tag pill after it, and (o.Chips) one sideways row of identical square cells.
local function dropsCard(body, o)
	local sc, hb = o.sc, o.hb
	local drops = Chrome.panel(body, {
		Name = o.Name or "Drops",
		Position = UDim2.fromOffset(o.X, o.Y),
		Size = UDim2.fromOffset(o.W, o.H),
		ZIndex = o.Z,
		Radius = 12,
		Rim = 2,
		BackgroundTransparency = 1, -- no frame: the heading and cells sit on the art
	})
	drops:FindFirstChildOfClass("UIStroke"):Destroy()
	label(
		drops,
		{ Name = "Heading", Text = o.Heading, Size = sc(19), AX = 0, X = 0, Y = hb / 2, W = o.W * 0.4, Stroke = 2 }
	)
	local tagH = math.min(24, hb - 4)
	pill(
		drops,
		"Tag",
		o.Tag,
		round(measure(o.Heading, sc(19)) * 1.2) + 12, -- right after the heading
		round((hb - tagH) / 2), -- centred on the heading
		tagH,
		drops.ZIndex + 1,
		o.TagEdge
	)
	if o.Chips then
		local cell, chips = o.Cell, o.Chips
		local strip = scroll(drops, "Chips", -12, hb, o.W + 28, o.H - hb + 12) -- room for the cells' 12 px glow on every side; -12: the cells start at the page margin
		strip.ScrollingDirection = Enum.ScrollingDirection.X
		strip.ScrollBarThickness = 0
		strip.CanvasSize = UDim2.fromOffset(#chips * (cell + 12) - 12 + 24, 0)
		for i, chip in chips do
			RewardCell.Build(strip, chip, 12 + (i - 1) * (cell + 12), 12, cell, strip.ZIndex + 1, i)
		end
	end
	return drops
end

-- Enemies & Effects card: heading above, an icon and a line of text (o.Wrap: wrapped inside the card) in a card level with the cells.
local function effectsCard(body, o)
	local sc, hb, cell = o.sc, o.hb, o.Cell
	local card = Chrome.panel(body, {
		Name = "Enemies",
		Position = UDim2.fromOffset(o.X, o.Y),
		Size = UDim2.fromOffset(o.W, o.H),
		ZIndex = o.Z,
		Radius = 12,
		Rim = 2,
		BackgroundTransparency = 0.3,
	})
	label(body, { -- the heading sits above the card, like Drops
		Name = "EnemiesHeading",
		Text = o.Heading,
		Size = sc(19),
		AX = 0,
		X = o.X,
		Y = o.Y - 12 - hb / 2,
		W = o.W,
		Stroke = 2,
		Z = o.Z,
	})
	if o.Goals then -- a Story stage: what each of its stars asks, the ones already won in gold
		local rh = (o.H - 8) / #o.Goals
		local b = math.floor(math.min(rh, 22))
		for k, str in o.Goals do
			local cy = 4 + (k - 0.5) * rh
			local on = PlayLogic.hasStar(o.Stars, k)
			local star = icon(card, StarArt, 10 + b / 2, cy, b, b, card.ZIndex + 1)
			star.Name = `GoalStar{k}`
			star.ImageColor3 = if on then STAR_ON else STAR_OFF
			local row = label(card, {
				Name = `Goal{k}`,
				Text = str,
				Size = sc(15),
				AX = 0,
				X = 16 + b,
				Y = cy,
				W = o.W - b - 24,
				Stroke = 2,
			})
			row.TextColor3 = if on then STAR_ON else Color3.new(1, 1, 1)
		end
		return card
	end
	local ic = math.clamp(cell - 16, 24, 40)
	make("ImageLabel", { -- the wave icons are bare asset ids, not icon records
		Name = "EffectIcon",
		BackgroundTransparency = 1,
		Image = o.Icon,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(14 + ic / 2, o.H / 2),
		Size = UDim2.fromOffset(ic, ic),
		ZIndex = card.ZIndex + 1,
	}, card)
	local tx, tw = 22 + ic, o.W - ic - 36
	if o.Wrap then
		wrapLabel(card, { Name = "Text", Text = o.Text, Size = sc(16), X = tx, Y = 6, W = tw, H = o.H - 12 })
	else
		label(card, { Name = "Boss", Text = o.Text, Size = sc(15), AX = 0, X = tx, Y = o.H / 2, W = tw, Stroke = 2 })
	end
	return card
end

-- The bottom row of selectable cards, pinned at (0, o.Y) in the page. items = { { Id, Name, Image, Sub, Locked?, Tag?, TagEdge? } };
-- o.Selected = the picked Id (taller, outlined); o.OnPick(item). Returns the scroller and each card's progress label by Id.
function View:_carousel(M, o)
	local L = self._L
	local pad, z = M.pad, M.z
	local items = o.Items
	local chh = o.H - 12 -- the selected outline needs 6 px around the cards
	local gap = 10
	local avail = L.W - 2 * pad + 6
	local cwid = math.min(round(chh * ASP), math.floor((avail - 12 - (#items - 1) * gap) / #items)) -- the banner at its own aspect; a long row narrows (crops) the cards
	local total = #items * (cwid + gap) - gap + 12
	local car = scroll(M.pnl, "Cards", pad - 6, o.Y + self._host.Position.Y.Offset + L.y, avail, o.H) -- -6: the first card (x = 6) lines up with the title
	car.ScrollingDirection = Enum.ScrollingDirection.X
	car.CanvasSize = UDim2.fromOffset(total, 0)
	car.ZIndex = z
	local subs = {}
	for i, it in items do
		local x = 6 + (i - 1) * (cwid + gap)
		local isSel = it.Id == o.Selected
		local ch = if isSel then chh else chh - 8 -- the picked card stands taller; the rest sit lower
		local cy = 6 + chh - ch
		local c = make("ImageButton", {
			Name = "Card_" .. tostring(it.Id),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(x, cy),
			Size = UDim2.fromOffset(cwid, ch),
			ZIndex = car.ZIndex + 3,
		}, car)
		local radius = UDim.new(0, round(cwid * 0.06))
		make("UICorner", { CornerRadius = radius }, c)
		-- the outline is a border stroke on the card itself, so it hugs the rounded art
		make("UIStroke", {
			Color = if isSel then Color3.fromRGB(200, 225, 255) else Color3.fromRGB(20, 22, 34),
			Thickness = if isSel then 3 else 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, c)
		local art = make("ImageLabel", {
			Name = "Art",
			BackgroundTransparency = 1,
			Image = it.Image,
			ScaleType = Enum.ScaleType.Crop,
			Size = UDim2.fromScale(1, 1),
			ZIndex = c.ZIndex,
		}, c)
		make("UICorner", { CornerRadius = radius }, art)
		local shade = make("Frame", {
			Name = "Shade",
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = c.ZIndex + 1,
		}, c)
		make("UICorner", { CornerRadius = radius }, shade)
		make("UIGradient", { Transparency = NumberSequence.new(0.3, 0.85) }, shade)
		local cz = c.ZIndex + 2
		label(c, {
			Name = "Number",
			Text = string.format("%02d", i),
			Size = round(chh * 0.36),
			Fixed = true,
			AX = 1,
			X = cwid - 6,
			Y = round(chh * 0.36) * 0.5 + 6, -- top-right corner: the box hugs the digits (centred text in a wide box floated inward)
			W = round(chh * 0.36 * 1.3),
			Stroke = 3,
			Z = cz,
		})
		label(c, {
			Name = "Title",
			Text = it.Name,
			Size = math.max(11, round(chh * 0.16)),
			AX = 0,
			X = 10,
			Y = ch - round(chh * 0.3),
			W = cwid - 20,
			Stroke = 2,
			Z = cz,
		})
		subs[it.Id] = label(c, {
			Name = "Progress",
			Text = it.Sub,
			Size = math.max(9, round(chh * 0.12)),
			AX = 0,
			X = 10,
			Y = ch - round(chh * 0.13),
			W = cwid - 20,
			Stroke = 2,
			Z = cz,
		})
		if it.Tag then
			pill(c, "Tag", it.Tag, 6, 6, math.max(16, round(chh * 0.2)), cz, it.TagEdge or GOLD)
		end
		if it.Locked then
			local lk = round(chh * 0.28)
			icon(c, Shared.Padlock, cwid / 2, ch * 0.45, lk, lk, cz).Name = "Padlock"
		end
		Parts.interact(c)
		c.Activated:Connect(function()
			o.OnPick(it)
		end)
	end
	self._scrolls.Cards = car
	return car, subs
end

-- STORY page ------------------------------------------------------------------------------------------------------------
-- One page that never scrolls: world title + chips, stage nodes, Drops / Enemies cards, START and the world carousel.

function View:_buildWorlds()
	local L = self._L
	local wd, wi = self._worlds[1], 1
	for i, w in self._worlds do
		if w.Id == self._selected then
			wd, wi = w, i
		end
	end
	local M = self:_stage(if wd and PlaySprites[BANNER[wd.Id]] then PlaySprites[BANNER[wd.Id]].Image else nil)
	if not wd then
		return
	end
	local body, z, pad, colW, tight = M.body, M.z, M.pad, M.colW, M.tight
	btnAsp = PILL_ASP
	local hitMin = math.min(math.ceil(44 / hitK), 60) -- the milestone CLAIM hit box only; nothing else uses a real-px floor this big
	-- One scale factor fits the page to the slot: the fixed budget (design px, s = 1) is 8 top + 40 title + 22 WORLD + 30 pills +
	-- 60 nodes + 6 gaps + 106 carousel + 41 buttons; the Drops / Enemies cards (96 min, 140 max) take what is left.
	local colsMin, fixedH = 110, 8 + 40 + 22 + 30 + 72 + 6 + 22 + 41 + 106 + 6
	local s = math.clamp((L.h - colsMin) / fixedH, 0.6, 1)
	local function sc(v: number): number
		return round(v * s)
	end

	local stages, inf, miles = {}, nil, {}
	for _, r in self._rows do
		if r.Stage then
			table.insert(stages, r)
		elseif r.Id == "INFINITE" then
			inf = r
		else
			table.insert(miles, r)
		end
	end
	inf = inf or { Id = "INFINITE", Name = "INFINITE", State = "Claimed" }
	local picked, cleared, stars = nil, 0, 0
	for _, r in stages do
		stars += PlayLogic.starCount(r.Stars)
		cleared += if r.Done then 1 else 0
		picked = if r.State == "Claimed" then r else picked
	end

	-- title, tagline, chips ---------------------------------------------------------------------------------------
	local tag = if picked then `STAGE {picked.Stage} OF {#stages}` else "INFINITE MODE"
	local pills = {}
	if #stages > 0 then
		table.insert(pills, { Name = "StagesCleared", Text = `{cleared} OF {#stages} STAGES`, Edge = BLUE })
		table.insert(pills, { Name = "Stars", Text = `{stars} OF {#stages * 3} STARS`, Edge = GOLD })
	end
	if not picked then -- the best wave is an Infinite mode number: it only shows there, after the stages pill
		table.insert(
			pills,
			{ Name = "BestWave", Text = `BEST WAVE {if wd.Progress then wd.Progress else "--"}`, Edge = GOLD }
		)
	end
	local y = titleBlock(M, sc, {
		Title = wd.Name,
		Rich = `<font color="#5AA8FF">WORLD {wi}</font>  {tag}`,
		Plain = `WORLD {wi}  {tag}`,
		Pills = pills,
	})

	y = nodeStrip(M, sc, y, stages, inf, function(row)
		if self._onClaim then
			self._onClaim(row) -- the controller picks the run (stage or Infinite; a locked one only previews)
		end
	end)

	-- layout of what is left: cards, buttons, carousel (one path for every size) ------------------------------------------
	local sh = pillHeight(sc)
	local S = stack(L, M, y, sc, sh, 16)
	local colsY, colsH, hb, cell = S.colsY, S.colsH, S.hb, S.cell

	-- START: directly under the Drops card, at its left edge
	local soon = wd.Locked
	S.btnH = sh
	local hit, setOn, held = startButton(self, M, S, if soon then "LOCKED" else "START", not soon, "Start")
	hit:SetAttribute("GuideTarget", "GuideSolo")
	hit.Activated:Connect(function()
		if self._startState == "Ready" and self._onStart then
			self._onStart()
		end
	end)
	if not held then
		self._startBtn, self._setStartOn = hit, setOn
		setOn(self._startState == "Ready")
	end

	-- Drops (left) and Enemies & Effects / milestones (right) -----------------------------------------------------------
	local compact = picked ~= nil or #miles == 0
	local dw = math.floor(colW * 0.6)
	if picked then -- Drops is as wide as its cells: the Enemies card sits right after them, like the reference
		dw = math.max(#picked.Chips * (cell + 12) - 12, 170)
	end
	local ex = pad + dw + (if compact then 20 else 10)
	local ew = if compact then math.min(L.W - ex - pad, 230) else colW - dw - 10 -- compact: may run over the art on the right, so the text stays readable on phones
	local drops = dropsCard(body, {
		X = pad,
		Y = colsY,
		W = dw,
		H = colsH,
		Z = z,
		sc = sc,
		hb = hb,
		Heading = "DROPS",
		Tag = if picked then (if picked.Done then "REPEAT" else "FIRST CLEAR") else "EVERY WAVE",
		TagEdge = if picked and picked.Done then BLUE else GOLD,
		Chips = if picked then picked.Chips else nil,
		Cell = cell,
	})
	if not picked then
		self:_repeatTiles(drops, body, self._tiles, -12, hb, dw + 28, cell, pad, colsY + colsH, tight)
	end

	if compact then
		effectsCard(body, {
			X = ex,
			Y = colsY + hb + 12,
			W = ew,
			H = cell, -- level with the reward cells
			Z = z,
			sc = sc,
			hb = hb,
			Cell = cell,
			Heading = if picked and picked.Goals then "STARS" else "ENEMIES & EFFECTS",
			Goals = picked and picked.Goals,
			Stars = picked and picked.Stars,
			Icon = Sprites.Wave.Boss,
			Text = "BOSS EVERY 5 WAVES",
			Wrap = true,
		})
	else
		local card = Chrome.panel(body, {
			Name = "Enemies",
			Position = UDim2.fromOffset(ex, colsY),
			Size = UDim2.fromOffset(ew, colsH),
			ZIndex = z,
			Radius = 12,
			Rim = 2,
			BackgroundTransparency = 0.3,
		})
		label(card, {
			Name = "Heading",
			Text = "MILESTONES",
			Size = sc(17),
			AX = 0,
			X = 12,
			Y = hb / 2,
			W = ew - 24,
			Stroke = 2,
		})
		local list = scroll(card, "Rows", 6, hb, ew - 12, colsH - hb - 6) -- the only vertical scroll: inside this card
		local rw = ew - 28
		local narrow = rw < 250
		local rh = if narrow then 108 else 78
		local hasClaim = false
		for _, r in miles do
			hasClaim = hasClaim or r.State == "Claimable" or r.State == "Claimed"
		end
		local R =
			rowRoles(miles, if tight and hasClaim and not narrow then rw - 84 else rw, rh, hasClaim, tight, narrow)
		local pitch = rh + 7
		for i, row in miles do
			buildRow(list, row, 3 + (i - 1) * pitch, rw, rh, R, function(r)
				if self._onClaim then
					self._onClaim(r)
				end
			end, hitMin)
		end
		list.CanvasSize = UDim2.fromOffset(0, 8 + (#miles - 1) * pitch + rh)
		self._scrolls.Rows = list
	end

	-- world carousel ---------------------------------------------------------------------------------------------------
	local items = {}
	for _, w in self._worlds do
		table.insert(items, {
			Id = w.Id,
			Name = w.Name,
			Image = PlaySprites[BANNER[w.Id]].Image,
			Locked = w.Locked,
			Sub = if w.Locked
				then (if w.Soon
					then "COMING SOON"
					elseif w.Event then "EVENT"
					elseif tight then ""
					else `CLEAR {w.After} STAGES`) -- phones: the padlock says it (the line was 6 px)
				else `{w.Stages or 0}/{PlayLogic.STAGE_COUNT} STAGES`,
		})
	end
	self:_carousel(M, {
		Items = items,
		Selected = self._selected,
		Y = S.carY,
		H = S.carH,
		OnPick = function(it)
			if it.Locked then
				if self._onLocked then
					self._onLocked(it.Id)
				end
			elseif self._onSelect then
				self._onSelect(it.Id)
			end
		end,
	})
end

-- Infinite mode's repeat rewards: one row of square cells in a sideways strip at (hx, hy) inside `host`; hover (mouse) or tap shows the
-- pay-out popup, drawn in `body` above y = tipBottom from x = tipX. tiles = PlayLogic.repeatTiles.
function View:_repeatTiles(
	host,
	body,
	tiles,
	hx: number,
	hy: number,
	stripW: number,
	th: number,
	tipX: number,
	tipBottom: number,
	tight: boolean
)
	local L = self._L
	local nt = #tiles
	if nt == 0 then
		return
	end
	do
		local tgap, inset = 12, 12 -- the strip clips the cell glow: keep it inside
		local tw2 = th
		local strip = scroll(host, "Tiles", hx, hy, stripW, th + 2 * inset + 6)
		strip.ScrollingDirection = Enum.ScrollingDirection.X
		strip.ScrollBarThickness = 0
		strip.CanvasSize = UDim2.fromOffset(nt * (tw2 + tgap) - tgap + 2 * inset, 0)
		strip.ZIndex = host.ZIndex + 1
		-- Details popup (hover with a mouse, tap on a phone): lives on the panel so it floats over everything.
		-- phones: the popup also covers the milestones column beside it, so its rows have room to stay at one size
		local tipOuter = math.min(L.W - tipX - 12, 520)
		local tip = Chrome.panel(body, {
			Name = "RewardTip",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromOffset(tipX, tipBottom - 8), -- bottom-anchored on the Drops card: grows upward
			Size = UDim2.fromOffset(tipOuter, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ZIndex = body.ZIndex + 30,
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
			Potion = { Glow = C(30, 214, 176), P = RarityCell.palette(C(30, 214, 176)) }, -- as the Codes menu potion cell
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
			local col, row = i - 1, 0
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
			if t.Cycle and t.Cycle[1].Kind == "TraitCrystal" then -- RewardCell's Trait Crystal cell: orange-to-pink fill, rim and glow
				local _, glow, palette = RewardCell.Look(t.Cycle[1])
				looks[tile].Handle.P = palette
				looks[tile].Glow.ImageColor3 = glow
			elseif cur and not t.Cycle then
				looks[tile].Handle.P = cur.P
				looks[tile].Glow.ImageColor3 = cur.Glow
			end
			local isz = math.floor(th * (if t.Cycle and t.Cycle[1].Kind == "TraitCrystal" then 0.74 else 0.64))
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
			local NAMES = {
				GOLD = "Gold",
				GEMS = "Gems",
				XP = "XP",
				SHARDS = "Shard",
				ITEMS = "Items",
				TRAIT = "Trait Crystal",
				ICICLE = "Icicle",
			}
			local nm = Parts.text(tile, {
				Name = "RewardName",
				Text = t.Cycle and t.Cycle[1].Name or NAMES[t.Label] or t.Label, -- a boss die says which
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
				icon(tile, ICON[t.Icon] or PlaySprites.Crystals, tw2 / 2, th / 2, math.min(isz + 6, tw2 - 14), isz)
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
	end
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
		if phone then -- phones: a compact header, the reward cells wrap three to a line under it, each as big as fits
			local cs = math.floor((cardW - 16 - 2 * 6) / 3)
			local head = if row.Milestone then 64 else 40
			h = head + (if #row.Chips > 0 then math.ceil(#row.Chips / 3) * (cs + 6) + 4 else 6)
		end
		order[k] = { row = row, y = total, h = h }
		total += h + ROAD_GAP
	end
	local canvasH = total - ROAD_GAP + 6 -- the last row ends 6 px (as the top pad) above the bottom, no trailing gap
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
			local shield = icon(
				node,
				emblem(row.Art),
				nd / 2,
				nd / 2,
				if phone then 40 else 49,
				if phone then 44 else 54,
				node.ZIndex + 1
			)
			shield.ImageTransparency = if locked then 0.45 else 0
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
		local lineY = if row.Milestone then (if phone then 46 else 70) else 20
		if row.Milestone then
			label(strip, {
				Name = "Name",
				Text = row.Name,
				Size = if phone then 26 else 34,
				AX = 0,
				X = 14,
				Y = if phone then 20 else 30,
				W = cardW - (if phone then 60 else 110),
				Color = if locked then rank:Lerp(Color3.fromRGB(90, 90, 100), 0.5) else rank,
				Z = z,
			})
		end
		icon(strip, PlaySprites.Trophy, 21, lineY, 18, 18, z)
		local drText = if row.DR == 0 then "START" else `{PlayLogic.short(row.DR)} DR`
		local drSize = if phone then 19 else 22
		label(strip, {
			Name = "Dr",
			Text = drText,
			Size = drSize,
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
				-- centred in the gap between the DR text and the CLAIMED button's left edge
				X = (36 + measure(drText, drSize) + (cardW - (if phone then 20 else 48) - 38)) / 2,
				Y = lineY,
				W = 44,
				Stroke = 2,
				Z = z,
			})
		end
		local bx, by = cardW - (if phone then 20 else 48), if row.Milestone then (if phone then 20 else 30) else 21
		if claim then
			local hit = make("ImageButton", {
				Name = "Claim",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(round(bx), by),
				Size = UDim2.fromOffset(78, math.max(34, math.ceil(44 / hitK))),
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
		elseif claimed then -- the greyed CLAIMED button in CLAIM's place (as the milestone rows and the Daily menu)
			local done = Parts.button(strip, {
				Name = "Claimed",
				Style = "Grey",
				Label = "CLAIMED",
				TextSize = 14,
				Size = UDim2.fromOffset(76, 34),
				Enabled = false,
			})
			done.AnchorPoint = Vector2.new(0.5, 0.5)
			done.Position = UDim2.fromOffset(round(bx), by)
			done.ZIndex = z + 1
			done.Interactable = false
			done.Selectable = false
			done.Label.TextTruncate = Enum.TextTruncate.None
		elseif locked then
			icon(
				strip,
				Shared.Padlock,
				cardW - (if phone then 18 else 28),
				by,
				if phone then 20 else 26,
				if phone then 20 else 26,
				z
			).Name =
				"Padlock"
		end
		if #row.Chips > 0 then
			if phone then
				local cs = math.floor((cardW - 16 - 2 * 6) / 3)
				local top0 = if row.Milestone then 64 else 40
				for g = 0, math.ceil(#row.Chips / 3) - 1 do
					local group = table.move(row.Chips, g * 3 + 1, math.min(#row.Chips, g * 3 + 3), 1, {})
					layoutChips(strip, group, 8, cardW - 8, top0 + g * (cs + 6) + cs / 2, cs, z, 6)
				end
			else
				layoutChips(
					strip,
					row.Chips,
					8,
					cardW - 8,
					if row.Milestone then h - 48 else h - 35,
					if row.Milestone then 68 else 56,
					z,
					6
				) -- the same reward cells as the milestones
			end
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
		icon(
			strip,
			emblem(rankName .. rankTier),
			if narrow then rowW - 16 else rowW - 44,
			if narrow then 36 else 38,
			if narrow then 20 else 24,
			if narrow then 20 else 24,
			z
		) -- the rank shield under the DR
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
	icon(
		bar,
		emblem(`{if self._rating then self._rating.Rank else "Bronze"}{if self._rating then self._rating.Tier else 1}`),
		if narrow then w - 36 else w - 20 - 46,
		if narrow then 44 else 37,
		24,
		24,
		bar.ZIndex + 1
	)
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
	local top = if phone then 10 else 30 -- the content sits a little lower in the frame
	local art = emblem(rk.Art .. (if rk.Id == mine then tostring(tier) else "1"))
	local sh = if phone then math.min(60, availH * 0.28) else math.min(112, availH * 0.36)
	local glow = Draw.img(info, { Name = "Glow", ZIndex = info.ZIndex + 1 })
	Draw.apply(glow, Q.GlowRadial, rw / 2, top + sh / 2, sh * 2.2, sh * 2.2)
	glow.ImageColor3 = tint(rk.Id)
	icon(info, art, rw / 2, top + sh / 2, sh * art.Size.X / art.Size.Y, sh, info.ZIndex + 2).Name = "Shield"
	local y = top + sh + 2
	label(info, {
		Name = "RankName",
		Text = if rk.Id == mine and rating then RatingLogic.tierLabel(rating) else rk.Name .. " I",
		Size = fitSize(rk.Name, rw - 24, if phone then 22 else 36, floorSize()),
		Fixed = true,
		X = rw / 2,
		Y = y + (if phone then 12 else 18),
		W = rw - 24,
		Color = tint(rk.Id),
	})
	y += if phone then 32 else 48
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
	icon(
		card,
		PlaySprites.StreakFire,
		if phone then 24 else 34,
		if phone then 30 else boxH / 2,
		if phone then 28 else 40,
		if phone then 40 else 58,
		cz
	)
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
	hit:SetAttribute("GuideTarget", "FindMatch") -- the Guidebook's 1v1 step outlines it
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

-- CHALLENGES page: the Story look for the picked challenge (hourly, one of today's three, or the daily chest) ---------------------------
-- Title = the modifier, Effects = what it does, Rewards = its cells, START on the left; the carousel under it picks the challenge.

-- The one START pill under the cards of every page: the server looks at the team and starts Solo or Co-op. A longer label (a lock note, or why
-- this team cannot start here) widens it. alone = a mode for one player. Returns the button, its on / off switch and whether the team holds it.
function startButton(self, M, S, text: string, on: boolean, name: string, alone: boolean?)
	local team = self._team
	local hold = if not on then nil elseif alone and team.Size > 1 then "1 PLAYER ONLY" else team.Hold
	if hold then
		text, on = hold, false
	end
	local bh = S.btnH
	btnAsp = PILL_ASP -- bigButton clamps the height to width / btnAsp
	local bw = math.ceil(bh * PILL_ASP)
	if not on then
		bw = math.min(M.colW, math.max(bw, math.ceil(measure(text, math.floor(bh * 0.5)) / 0.8)))
	end
	local hit, setOn = bigButton(M.body, text, bw, bh, M.pad + bw / 2, S.btnY, M.z + 5, if on then nil else text)
	hit.Name = name
	setOn(on)
	if on and not alone and (team.Size > 1 or (team.On and not team.Need)) then
		teamTag(hit, bh, team.Size)
	end
	return hit, setOn, hold ~= nil
end

-- Drops / Effects widths for the pages whose cards sit side by side: the cells set the Drops width (<= 62% of the page `pageW`; more
-- cells scroll, the last one showing cut), Effects is Story's card right after them.
local function cardWidths(M, S, n: number, pageW: number, min: number?)
	local total = pageW - 2 * M.pad
	local dw = math.min(math.max(n * (S.cell + 12) - 12, min or 215), math.floor(total * 0.62))
	return dw, M.pad + dw + 20, math.min(total - dw - 20, 260)
end

function View:_buildChallenges()
	local L = self._L
	local data = self._challenges
	if not data then
		local M = self:_stage(nil)
		label(M.body, {
			Name = "Loading",
			Text = "LOADING...",
			Size = 22,
			X = L.W / 2,
			Y = L.h / 2,
			W = L.W - 24,
			Color = GREY,
			Z = M.z,
		})
		return
	end
	local items = data.Rows
	local cur = items[1]
	for _, it in items do
		cur = if it.Id == self._chSel then it else cur
	end
	local row = cur
	local done = row.State == "Done"
	local function status(it, clocks): string -- the card's line: state and the countdown
		return `{string.upper(it.State)}  {clocks[it.Id] or ""}`
	end

	local M = self:_stage(PlaySprites[BANNER[PlayLogic.worldId(row.World or 1)] or "BannerDice"].Image)
	local body, z, pad = M.body, M.z, M.pad
	local colsMin, fixedH = 110, 8 + 40 + 22 + 30 + 72 + 6 + 22 + 41 + 106 + 6
	local s = math.clamp((L.h - colsMin) / fixedH, 0.6, 1)
	local function sc(v: number): number
		return round(v * s)
	end

	local state = if done
		then "DONE"
		elseif data.Soon then "COMING SOON"
		elseif data.Locked or row.State == "Locked" then "LOCKED"
		else "READY"
	local y, refs = titleBlock(M, sc, {
		Title = row.Name,
		Rich = `<font color="#5AA8FF">{row.Title}</font>  {row.Map}`,
		Plain = `{row.Title}  {row.Map}`,
		Pills = {
			{ Name = "State", Text = state, Edge = if done then BLUE elseif data.Soon then ORANGE else GOLD },
			{ Name = "Resets", Text = `RESETS IN {data.Clocks[row.Id] or ""}`, Edge = GREY },
			{ Name = "Hp", Text = row.HpText, Edge = Color3.fromRGB(235, 60, 60) },
			{ Name = "Pay", Text = row.PayText, Edge = GREY },
		},
	})
	-- Story's stage track: one node per challenge, in the order of the cards below it
	local function pick(it)
		if self._chSel ~= it.Id then
			self._chSel = it.Id
			self:_queue()
		end
	end
	local nodeRows = {}
	for i, it in items do
		nodeRows[i] = {
			Id = it.Id,
			Stage = i,
			Done = it.State == "Done",
			Open = not (data.Locked or it.State == "Locked"),
			State = if it == cur then "Claimed" else "Claimable",
		}
	end
	y = nodeStrip(M, sc, y, nodeRows, nil, pick)
	local btnH = pillHeight(sc)
	local S = stack(L, M, y, sc, btnH, 16)
	S.btnH = btnH
	local dw, ex, ew = cardWidths(M, S, #row.Chips, L.W)
	dropsCard(body, {
		X = pad,
		Y = S.colsY,
		W = dw,
		H = S.colsH,
		Z = z,
		sc = sc,
		hb = S.hb,
		Heading = "REWARDS",
		Tag = if done then "CLAIMED" else "ON CLEAR",
		TagEdge = if done then BLUE else GOLD,
		Chips = row.Chips,
		Cell = S.cell,
	})
	effectsCard(body, {
		X = ex,
		Y = S.colsY + S.hb + 12,
		W = ew,
		H = S.cell, -- level with the reward cells
		Z = z,
		sc = sc,
		hb = S.hb,
		Cell = S.cell,
		Heading = "EFFECTS",
		Icon = Sprites.Wave.Elite,
		Text = row.Desc,
		Wrap = true,
	})
	local text = if done
		then "DONE"
		elseif data.Soon then "COMING SOON"
		elseif row.State == "Locked" then data.Need or row.Note
		elseif data.Locked then "LOCKED"
		else "START"
	local ready = row.State == "Ready" and not data.Locked
	local hit = startButton(self, M, S, text, ready, "ChallengeStart")
	hit.Activated:Connect(function()
		if ready and self._onChallenge then
			self._onChallenge(row.Kind, row.Index)
		end
	end)

	local cards = {} -- carousel items (the rows keep their own Name: the modifier)
	for _, it in items do
		cards[it.Id] = {
			Id = it.Id,
			Name = it.Title,
			Image = PlaySprites[BANNER[PlayLogic.worldId(it.World or 1)] or "BannerDice"].Image,
			Sub = status(it, data.Clocks),
			Tag = if it.State == "Done" then "DONE" else nil,
			Locked = it.State == "Locked",
			TagEdge = BLUE,
		}
	end
	local list = {}
	for i, it in items do
		list[i] = cards[it.Id]
	end
	local _, subs = self:_carousel(M, {
		Items = list,
		Selected = cur.Id,
		Y = S.carY,
		H = S.carH,
		OnPick = pick,
	})
	-- the 1 Hz countdown rewrites these in place (no rebuild)
	local resets = refs.Resets:FindFirstChild("Text")
	table.insert(self._clockFns, function(clocks)
		resets.Text = `RESETS IN {clocks[row.Id] or ""}`
		for _, it in items do
			subs[it.Id].Text = status(it, clocks)
		end
	end)
end

-- RANGER page: Story's selection (level nodes, world carousel), Rewards = that level's die relics ----------------------------------------

function View:_buildRanger()
	local L = self._L
	local data = self._ranger
	if not data then
		local M = self:_stage(nil)
		label(M.body, {
			Name = "Loading",
			Text = "LOADING...",
			Size = 22,
			X = L.W / 2,
			Y = L.h / 2,
			W = L.W - 24,
			Color = GREY,
			Z = M.z,
		})
		return
	end
	local cur -- the picked level; by default the first uncleared one, as Story picks its stage
	for _, l in data.Levels do
		if l.Level == self._rgSel then
			cur = l
			break
		end
		cur = cur or (if l.State ~= "Cleared" then l else nil)
	end
	cur = cur or data.Levels[1]
	local locked = cur.State == "Locked"
	local banner = PlaySprites[BANNER[PlayLogic.worldId(data.World)] or "BannerDice"].Image
	local M = self:_stage(banner)
	local body, z, pad = M.body, M.z, M.pad
	local colsMin, fixedH = 110, 8 + 40 + 22 + 30 + 72 + 6 + 22 + 41 + 106 + 6
	local s = math.clamp((L.h - colsMin) / fixedH, 0.6, 1)
	local function sc(v: number): number
		return round(v * s)
	end
	local state = if data.Soon
		then "COMING SOON"
		elseif locked then "LOCKED"
		elseif cur.State == "Cleared" then "CLEARED"
		else "READY"
	local pills = {
		{
			Name = "State",
			Text = state,
			Edge = if data.Soon then ORANGE elseif state == "CLEARED" then BLUE else GOLD,
		},
		{ Name = "Hp", Text = cur.HpText, Edge = Color3.fromRGB(235, 60, 60) },
		{ Name = "Pay", Text = cur.PayText, Edge = GREY },
	}
	local y = titleBlock(M, sc, {
		Title = data.WorldName,
		Rich = `<font color="#5AA8FF">RANGER</font>  LEVEL {cur.Level} OF {#data.Levels}`,
		Plain = `RANGER  LEVEL {cur.Level} OF {#data.Levels}`,
		Pills = pills,
	})
	local nodeRows = {}
	for i, l in data.Levels do
		nodeRows[i] = {
			Id = `LEVEL{l.Level}`,
			Stage = l.Level,
			Done = l.State == "Cleared",
			Open = l.State ~= "Locked",
			State = if l == cur then "Claimed" else "Claimable",
		}
	end
	y = nodeStrip(M, sc, y, nodeRows, nil, function(row)
		if self._rgSel ~= row.Stage then
			self._rgSel = row.Stage
			self:_queue()
		end
	end)
	local btnH = pillHeight(sc)
	local S = stack(L, M, y, sc, btnH, 36)
	S.btnH = btnH
	local dw, ex, ew = cardWidths(M, S, #cur.Chips, L.W, 260) -- 260: the heading and its tag fit with no cells
	dropsCard(body, {
		X = pad,
		Y = S.colsY,
		W = dw,
		H = S.colsH,
		Z = z,
		sc = sc,
		hb = S.hb,
		Heading = "REWARDS",
		Tag = if cur.State == "Cleared" then "REPEAT" else "FIRST CLEAR",
		TagEdge = if cur.State == "Cleared" then BLUE else GOLD,
		Chips = cur.Chips,
		Cell = S.cell,
	})
	effectsCard(body, {
		X = ex,
		Y = S.colsY + S.hb + 12,
		W = ew,
		H = S.cell, -- level with the reward cells
		Z = z,
		sc = sc,
		hb = S.hb,
		Cell = S.cell,
		Heading = "RELICS",
		Icon = Sprites.Wave.Elite,
		Text = if cur.HasRelics then "Relics evolve one specific die." else "No relics drop on this map yet.",
		Wrap = true,
	})
	local text = if data.Soon then "COMING SOON" elseif locked then cur.Note else "START"
	local ready = not data.Soon and not locked and data.CanSolo
	local hit = startButton(self, M, S, text, ready, "RangerStart", true)
	hit.Activated:Connect(function()
		if ready and self._onRanger then
			self._onRanger(data.World, cur.Level)
		end
	end)
	local items = {}
	for _, w in data.Worlds do
		table.insert(items, {
			Id = w.World,
			Name = w.Name,
			Image = PlaySprites[BANNER[w.Id]].Image,
			Locked = w.Locked,
			Sub = if w.Locked and not w.Soon and M.tight then "" else w.Sub, -- phones: the padlock says it
		})
	end
	self:_carousel(M, {
		Items = items,
		Selected = data.World,
		Y = S.carY,
		H = S.carH,
		OnPick = function(it)
			if it.Id ~= data.World and self._onRangerWorld then
				self._rgSel = nil
				self._onRangerWorld(it.Id)
			end
		end,
	})
end

-- RAIDS and ODYSSEY pages: the same look for the picked raid; the boss portrait stands on the right ----------------------------

local RAID_BANNERS = -- Config/Raids Group -> PlaySprites key
	{ CrimsonSiege = "BannerShibuya", Culling = "BannerCulling", Walls = "BannerWalls", Flood = "BannerFlood" }
local function raidBanner(id: string?): string
	return PlaySprites[RAID_BANNERS[id or ""] or "BannerShibuya"].Image
end

function View:_buildRaid()
	local L = self._L
	local data = self._raids[self._page]
	if not data then
		local M = self:_stage(nil)
		label(M.body, {
			Name = "Loading",
			Text = "LOADING...",
			Size = 22,
			X = L.W / 2,
			Y = L.h / 2,
			W = L.W - 24,
			Color = GREY,
			Z = M.z,
		})
		return
	end
	local M = self:_stage(raidBanner(data.Id))
	local body, z, pad = M.body, M.z, M.pad
	local colsMin, fixedH = 110, 8 + 40 + 22 + 30 + 72 + 6 + 22 + 41 + 106 + 6
	local s = math.clamp((L.h - colsMin) / fixedH, 0.6, 1)
	local function sc(v: number): number
		return round(v * s)
	end
	local y = titleBlock(M, sc, {
		Title = data.Name,
		Rich = `<font color="#5AA8FF">STAGE {data.Level} OF {#data.Levels}</font>  {data.Desc}`,
		Plain = `STAGE {data.Level} OF {#data.Levels}  {data.Desc}`,
		Pills = {},
	})
	local nodeRows = {}
	for i, l in data.Levels do
		nodeRows[i] = {
			Id = `STAGE{l.Level}`,
			Stage = l.Level,
			Done = l.Done,
			Open = not l.Locked,
			State = if l.Index == data.Index then "Claimed" else "Claimable",
		}
	end
	y = nodeStrip(M, sc, y, nodeRows, nil, function(row)
		local index = data.Levels[row.Stage].Index
		if index ~= data.Index and self._onRaidPick then
			self._onRaidPick(index)
		end
	end)
	local btnH = pillHeight(sc)
	local S = stack(L, M, y, sc, btnH, 36)
	S.btnH = btnH
	local portrait = BossPortraits[data.Portrait]
	if portrait and M.wide then -- top right corner: beside the title, clear of the ENEMIES & EFFECTS heading
		local top = -(self._host.Position.Y.Offset + L.y) + 6 -- the panel's top edge, up beside the BACK pill
		local ps = math.floor(math.min(S.colsY - top - 4, L.W - M.colW - pad))
		fadeFeet(make("ImageLabel", {
			Name = "RaidBoss",
			BackgroundTransparency = 1,
			Image = portrait.Image,
			ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.fromOffset(L.W - pad - ps, round(top)),
			Size = UDim2.fromOffset(ps, ps),
			ZIndex = z,
		}, body))
	end
	local dw, ex, ew = cardWidths(M, S, #data.Chips, L.W)
	dropsCard(body, {
		X = pad,
		Y = S.colsY,
		W = dw,
		H = S.colsH,
		Z = z,
		sc = sc,
		hb = S.hb,
		Heading = "DROPS",
		Tag = "EVERY CLEAR",
		TagEdge = GOLD,
		Chips = data.Chips,
		Cell = S.cell,
	})
	effectsCard(body, {
		X = ex,
		Y = S.colsY + S.hb + 12,
		W = ew,
		H = S.cell, -- level with the reward cells
		Z = z,
		sc = sc,
		hb = S.hb,
		Cell = S.cell,
		Heading = "ENEMIES & EFFECTS",
		Icon = Sprites.Wave.Boss,
		Text = `{if string.find(data.BossName, ",") then "BOSSES" else "BOSS"}: {string.upper(data.BossName)}`,
		Wrap = true,
	})
	if data.Deck then -- an Odyssey run brings no deck of its own: show the five it is fought with
		local dx = ex + ew + 24
		local room = L.W - pad - dx
		dropsCard(body, {
			Name = "LentDeck",
			X = dx,
			Y = S.colsY,
			W = room,
			H = S.colsH,
			Z = z,
			sc = sc,
			hb = S.hb,
			Heading = "YOUR DECK HERE",
			Tag = data.Deck.Tag,
			TagEdge = GOLD,
			Chips = data.Deck.Chips,
			Cell = math.min(S.cell, math.floor((room - 48) / 5)),
		})
		label(body, {
			Name = "LentNote",
			Text = data.Deck.Note,
			Size = sc(15),
			AX = 0,
			X = dx,
			Y = S.btnY,
			W = room,
			Stroke = 2,
			Z = z,
		})
	end
	local text = if data.Soon then "COMING SOON" elseif data.State == "Locked" then data.Need or "LOCKED" else "START"
	local ready = data.State == "Ready"
	local hit = startButton(self, M, S, text, ready, "RaidStart")
	hit.Activated:Connect(function()
		if ready and self._onRaid then
			self._onRaid(data.Index)
		end
	end)
	local items = {}
	for _, raid in data.List do
		table.insert(items, {
			Id = raid.Id,
			Index = raid.Index,
			Name = raid.Name,
			Image = raidBanner(raid.Id),
			Locked = raid.Need ~= nil,
			Sub = raid.Need or (if raid.Cleared >= raid.Of then "CLEARED" else `{raid.Cleared} OF {raid.Of} STAGES`),
		})
	end
	self:_carousel(M, {
		Items = items,
		Selected = data.Id,
		Y = S.carY,
		H = S.carH,
		OnPick = function(it)
			if it.Id ~= data.Id and self._onRaidPick then
				self._onRaidPick(it.Index)
			end
		end,
	})
end

-- THE FIRST PAGE: the team and the mode cards ---------------------------------------------------------------------------------

local SEAT = { Color3.fromRGB(64, 142, 255), Color3.fromRGB(255, 138, 40) } -- the blue and the orange die of the Duo emblem
local OPEN_SEAT = Color3.fromRGB(96, 214, 84) -- a place that waits for a friend
local CARD_R = 14 -- the mode cards' corner radius: the rim, the art and the fade all use it
local MODE_LOOK = {
	Story = { Color = Color3.fromRGB(90, 160, 255), Art = "BannerDice" },
	Duel = { Color = Color3.fromRGB(255, 110, 90) },
	Challenges = { Color = Color3.fromRGB(90, 220, 110), Art = "BannerFrost" },
	Raids = { Color = Color3.fromRGB(255, 90, 60), Art = "BannerShibuya" },
	Ranger = { Color = Color3.fromRGB(255, 150, 60), Art = "BannerMagma" },
	Odyssey = { Color = Color3.fromRGB(255, 200, 80), Art = "BannerWalls" },
}

-- A heading: a diamond, the title and a thin rule that ends at x + w.
local GROUP_H = 34
local function heading(host, text: string, color: Color3, x: number, y: number, w: number, z: number)
	make("Frame", {
		Name = "GroupDiamond",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x + 10, y + GROUP_H / 2),
		Rotation = 45,
		Size = UDim2.fromOffset(14, 14),
		ZIndex = z,
	}, host)
	local tw = measure(text, 26)
	label(host, {
		Name = "Group",
		Text = text,
		Size = 26,
		Fixed = true,
		AX = 0,
		X = x + 28,
		Y = y + GROUP_H / 2,
		W = tw + 8,
		Z = z,
	})
	local lx = x + 28 + tw + 14
	local rule = make("Frame", {
		Name = "GroupRule",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(lx, y + GROUP_H / 2),
		Size = UDim2.fromOffset(math.max(0, x + w - lx), 2),
		ZIndex = z,
	}, host)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, rule)
end

-- The full-screen first page: your team on its stone stands (left), the mode cards (right), and the buttons under each side. Rebuilt when
-- the screen, the team or a card's content changes. A mode page is the window over it.
local HUB_M, HUB_FOOT = 44, 66 -- margin, button row
function View:_buildHub()
	local size = self._hubSize
	if not size or not self._hub.Visible then
		return
	end
	local host = self._hubBody
	for _, c in host:GetChildren() do
		if c:IsA("GuiObject") then -- not its UIScale
			c:Destroy()
		end
	end
	self._teamLabel = nil
	local z = host.ZIndex + 1
	local W, H, M = size.X, size.Y, HUB_M
	local top = self._hubTop
	local footY = H - 26 - HUB_FOOT
	local bottom = footY - 20 -- where the cards and the stands end
	local leftW = math.floor((W - 2 * M) * 0.39)
	local rx = M + leftW + 34
	local rw = W - M - rx

	-- Mode cards: MODES.Col puts each card in a column, the cards of a column share its height. A heading spans the columns its group starts;
	-- a group that starts lower in a column gets its own line there.
	local cols = {}
	for _, row in self._modes do
		cols[row.Col] = cols[row.Col] or {}
		table.insert(cols[row.Col], row)
	end
	local gap = 16
	local cw = math.floor((rw - (#cols - 1) * gap) / math.max(1, #cols))
	local function color(row): Color3
		return (MODE_LOOK[row.Id] or MODE_LOOK.Story).Color
	end
	for ci, rows in cols do
		local x = rx + (ci - 1) * (cw + gap)
		if ci == 1 or cols[ci - 1][1].Group ~= rows[1].Group then
			local last = ci
			while cols[last + 1] and cols[last + 1][1].Group == rows[1].Group do
				last += 1
			end
			heading(host, rows[1].Group, color(rows[1]), x, top, (last - ci + 1) * (cw + gap) - gap, z)
		end
		local lines = 0
		for i, row in rows do
			lines += if i > 1 and rows[i - 1].Group ~= row.Group then 1 else 0
		end
		local y = top + GROUP_H + 10
		local ch = math.floor((bottom - y - (#rows - 1) * gap - lines * (GROUP_H + 10)) / #rows)
		for i, row in rows do
			if i > 1 and rows[i - 1].Group ~= row.Group then
				heading(host, row.Group, color(row), x, y, cw, z)
				y += GROUP_H + 10
			end
			self:_modeCard(host, row, x, y, cw, ch, z)
			y += ch + gap
		end
	end

	local team = self._team
	local two = team.Size > 1
	local open = team.On and team.Need == nil -- a friend can be asked
	local function button(name: string, style: string, text: string, w: number, x: number, right: boolean, cb)
		local btn = Parts.button(host, {
			Name = name,
			Style = style,
			Label = text,
			TextSize = 28,
			Size = UDim2.fromOffset(w, HUB_FOOT),
		})
		btn.AnchorPoint, btn.Position = Vector2.new(if right then 1 else 0, 0), UDim2.fromOffset(x, footY)
		btn.ZIndex, btn.Label.ZIndex = z + 1, z + 2
		btn:SetAttribute("TextFixed", 28)
		btn.Label.TextSize, btn.Label.TextTruncate = 28, Enum.TextTruncate.None
		btn.Activated:Connect(cb)
		return btn
	end
	local function ask(what: string)
		return function()
			if self._onTeam then
				self._onTeam(what)
			end
		end
	end
	button("Close", "Grey", "BACK", 200, W - M, true, function()
		if self._onHubClose then
			self._onHubClose()
		end
	end)
	if team.On and team.Size < team.Max then
		Parts.setButton(
			button("Invite", "Green", "INVITE PLAYERS", 320, W - M - 216, true, ask("Open")),
			{ Enabled = open }
		)
	end
	heading(host, if team.On then `YOUR TEAM {team.Size}/{team.Max}` else "YOU", SEAT[1], M, top, leftW, z)

	-- The stands: one per place, the first a little lower (nearer) than the next.
	local n = if team.On then team.Max else 1
	local pw = math.min(leftW / math.max(2, n), 400)
	local x0 = M + (leftW - n * pw) / 2
	local standW = pw * 0.96
	local standH = standW * 341 / 1000
	for i = 1, n do
		local member = team.Members[i]
		local tint = if member then SEAT[i] or SEAT[1] elseif open then OPEN_SEAT else GREY
		local cx = x0 + (i - 0.5) * pw
		local feet = bottom - standH * 0.62 - (i - 1) * 26
		local place = make("ImageButton", { -- the whole place asks for the team window
			Name = "Place" .. i,
			AnchorPoint = Vector2.new(0.5, 1),
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(cx, feet + standH * 0.62),
			Size = UDim2.fromOffset(pw, math.max(160, feet + standH * 0.62 - top - GROUP_H - 10)),
			ZIndex = z,
		}, host)
		local ph = place.Size.Y.Offset
		local fy = ph - standH * 0.62 -- the feet, inside the place
		make("ImageLabel", {
			Name = "Stand",
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundTransparency = 1,
			Image = PlaySprites.Platform.Image,
			ImageColor3 = if member then WHITE else Color3.fromRGB(150, 150, 170),
			Position = UDim2.fromOffset(pw / 2, ph),
			Size = UDim2.fromOffset(standW, standH),
			ZIndex = z,
		}, place)
		local halo = Draw.img(place, { Name = "Halo", ZIndex = z + 1 }) -- the place's colour on the stone
		Draw.apply(halo, Q.GlowRadial, pw / 2, fy, standW * 0.95, standH * 0.95)
		halo.ImageColor3 = tint
		if member then
			local ah = math.min(fy - 62, pw * 1.5) -- under the name plate
			make("ImageLabel", {
				Name = "Avatar",
				AnchorPoint = Vector2.new(0.5, 1),
				BackgroundTransparency = 1,
				Image = if member.UserId > 0 then `rbxthumb://type=Avatar&id={member.UserId}&w=720&h=720` else "", -- Studio's test players have none
				ScaleType = Enum.ScaleType.Fit,
				Position = UDim2.fromOffset(pw / 2, fy + ah * 0.05),
				Size = UDim2.fromOffset(ah, ah),
				ZIndex = z + 2,
			}, place)
			local text = member.Name
			local px = fitSize(text, pw - 90, 26, 14)
			local w = math.max(120, measure(text, px) + 36)
			local plate = Chrome.panel(place, {
				Name = "NamePlate",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromOffset(pw / 2, fy - ah * 0.93),
				Size = UDim2.fromOffset(w, 42),
				ZIndex = z + 3,
				Radius = 14,
				Rim = 2,
			})
			label(plate, { Name = "Name", Text = text, Size = px, Fixed = true, X = w / 2, Y = 21, W = w, Z = z + 4 }).AutoLocalize =
				false
			if member.Leader and two then
				icon(plate, PlaySprites.Crown, w / 2, -10, 44, 32, z + 5).Name = "Leader"
			end
		else
			local side = math.min(118, pw * 0.42)
			local cy = fy - side * 0.95
			local box = make("Frame", {
				Name = "Add",
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = tint:Lerp(Color3.new(), 0.7),
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(pw / 2, cy),
				Size = UDim2.fromOffset(side, side),
				ZIndex = z + 2,
			}, place)
			make("UICorner", { CornerRadius = UDim.new(0, 22) }, box)
			make("UIStroke", { Color = tint, Thickness = 4 }, box)
			if team.Need then
				icon(box, Shared.Padlock, side / 2, side / 2, side * 0.6, side * 0.6, z + 3)
			else
				label(box, {
					Name = "Plus",
					Text = "+",
					Size = 88,
					Fixed = true,
					X = side / 2,
					Y = side / 2 - 4,
					W = side,
					Color = tint,
					Z = z + 3,
				})
			end
			label(place, {
				Name = "What",
				Text = if team.Need then team.Need elseif team.Searching then "SEARCHING" else "INVITE A FRIEND",
				Size = 26,
				X = pw / 2,
				Y = cy - side / 2 - 58,
				W = pw - 10,
				Z = z + 3,
			})
			label(place, {
				Name = "Gain",
				Text = "+15% GEMS",
				Size = 22,
				X = pw / 2 + 14,
				Y = cy - side / 2 - 28,
				W = 130,
				Color = YELLOW,
				Z = z + 3,
			})
			icon(place, GEM, pw / 2 - 64, cy - side / 2 - 28, 28, 28, z + 3)
		end
		if team.On then
			Parts.interact(place)
			place.Activated:Connect(ask("Open"))
		end
	end
	if team.On then
		local what = if two then "Leave" elseif team.Searching then "Cancel" else "Search"
		local btn = button(
			"TeamAction",
			if two then "Red" elseif team.Searching then "Grey" else "Purple",
			if two then "LEAVE TEAM" elseif team.Searching then "CANCEL 0:00" else "FIND A PARTNER",
			300,
			M,
			false,
			ask(what)
		)
		Parts.setButton(btn, { Enabled = open or two })
		self._teamLabel = if what == "Cancel" then btn.Label else nil
		if two then
			label(host, {
				Name = "Note",
				Text = if team.Hold then "THE LEADER PICKS THE STAGE" else "PICK A MODE FOR YOUR TEAM",
				Size = 22,
				AX = 0,
				X = M + 318,
				Y = footY + HUB_FOOT / 2,
				W = leftW - 318,
				Color = YELLOW,
				Z = z + 1,
			})
		end
	end
end

-- Shows or hides the first page (Play opens and closes the menu with it). It slides in from both sides.
function View:ShowHub(on: boolean)
	self._hub.Visible, self._backdrop.Enabled = on, on
	self._backdrop.Parent = self._hub:FindFirstAncestorOfClass("ScreenGui").Parent -- not in PlayerGui yet when the lobby is built
	if not on then
		return
	end
	self:_buildHub()
	if SettingsLogic.get("reducedMotion") then
		return
	end
	local mid = self._hubSize and self._hubSize.X * 0.4 or 0
	for _, c in self._hubBody:GetChildren() do
		if not c:IsA("GuiObject") then
			continue
		end
		local goal = c.Position
		c.Position = goal + UDim2.fromOffset(if goal.X.Offset > mid then 90 else -90, 0)
		TweenService:Create(c, TweenInfo.new(0.28, Enum.EasingStyle.Quart), { Position = goal }):Play()
	end
end

-- A window stands over the first page.
function View:DimHub(on: boolean)
	self._hubDim.Visible = on
	self._hubBody.Interactable = not on -- its cards stay in place behind the window, but take no press
end

function View:OnHubClose(cb) -- BACK on the first page
	self._onHubClose = cb
end

-- YOUR TEAM on a mode page: a square tile per place (a face, or +) in the BACK row, right-aligned at x. A press opens the team window.
function View:_buildTeam(x: number, y: number)
	local team = self._team
	if not team.On then
		return -- a Duel server
	end
	local host = self._root
	local z = host.ZIndex + 6
	local size, gap = 40, 8
	local px, cy = x - team.Max * size - (team.Max - 1) * gap, y + size / 2
	label(host, { Name = "TeamTitle", Text = "YOUR TEAM", Size = 20, AX = 1, X = px - 12, Y = cy, W = 160, Z = z }).TextXAlignment =
		Enum.TextXAlignment.Right
	for i = 1, team.Max do
		local member = team.Members[i]
		local color = if member then SEAT[i] or SEAT[1] elseif team.Need then GREY else OPEN_SEAT
		local tile = make("ImageButton", {
			Name = "Place" .. i,
			AnchorPoint = Vector2.new(0, 0.5),
			AutoButtonColor = false,
			BackgroundColor3 = color:Lerp(Color3.new(), if member then 0.55 else 0.72),
			BorderSizePixel = 0,
			Image = if member and member.UserId > 0
				then `rbxthumb://type=AvatarHeadShot&id={member.UserId}&w=150&h=150`
				else "",
			Position = UDim2.fromOffset(px, cy),
			Size = UDim2.fromOffset(size, size),
			ZIndex = z + 1,
		}, host)
		make("UICorner", { CornerRadius = UDim.new(0, 12) }, tile)
		make("UIStroke", { Color = color, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tile)
		if member then
			if member.Leader and team.Size > 1 then
				icon(tile, PlaySprites.Crown, size / 2, 0, size * 0.5, size * 0.36, z + 3).Name = "Leader"
			end
		elseif team.Need then
			icon(tile, Shared.Padlock, size / 2, size / 2, size * 0.56, size * 0.56, z + 2)
		else
			label(tile, {
				Name = "Plus",
				Text = "+",
				Size = 32,
				Fixed = true,
				X = size / 2,
				Y = size / 2,
				W = size,
				Color = color,
				Z = z + 2,
			})
		end
		Parts.interact(tile)
		tile.Activated:Connect(function()
			if self._onTeam then
				self._onTeam("Open")
			end
		end)
		px += size + gap
	end
end

-- One mode card at (x, y) in `host`: art under a bottom fade, (i) badge, COMING SOON or what-unlocks-it ribbon, then name / subtitle / info lines /
-- progress bar / "click to play" stacked up from the bottom.
function View:_modeCard(host, row, x: number, y: number, cw: number, ch: number, z: number)
	local look = MODE_LOOK[row.Id] or MODE_LOOK.Story
	local tall = ch > 400
	local shut = row.Soon or row.Need ~= nil
	local c = make("ImageButton", {
		Name = "Mode_" .. row.Id,
		BackgroundColor3 = look.Color:Lerp(Color3.new(0, 0, 0), 0.75),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(cw, ch),
		ZIndex = z,
		AutoButtonColor = false,
	}, host)
	if row.Id == "Story" then
		c:SetAttribute("GuideTarget", "GuideStory") -- the Guidebook points here before START
	end
	make("UICorner", { CornerRadius = UDim.new(0, CARD_R) }, c)
	make("UIStroke", { Color = look.Color, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, c)
	local cz = z + 1
	-- ClipsDescendants does not follow rounded corners: every layer carries the card's own radius
	local function rounded(inst)
		make("UICorner", { CornerRadius = UDim.new(0, CARD_R) }, inst)
	end
	if look.Art then
		rounded(make("ImageLabel", {
			Name = "Art",
			BackgroundTransparency = 1,
			Image = PlaySprites[look.Art].Image,
			ImageTransparency = if shut then 0.55 else 0.1,
			ScaleType = Enum.ScaleType.Crop,
			Size = UDim2.fromScale(1, 1),
			ZIndex = cz,
		}, c))
	end
	if BossPortraits[row.Portrait or ""] then -- the boss stands in the art, under the fade
		local ps = math.floor(math.min(ch - 20, cw * 0.72))
		fadeFeet(make("ImageLabel", {
			Name = "Boss",
			BackgroundTransparency = 1,
			Image = BossPortraits[row.Portrait].Image,
			ImageTransparency = if shut then 0.5 else 0,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(cw + 4, 14),
			Size = UDim2.fromOffset(ps, ps),
			ZIndex = cz,
		}, c))
	end
	local shade = make("Frame", {
		Name = "Shade",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = cz + 1,
	}, c)
	rounded(shade)
	make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.85),
			NumberSequenceKeypoint.new(0.4, 0.6),
			NumberSequenceKeypoint.new(1, 0.05),
		}),
	}, shade) -- clear on top, dark under the text
	local bz = cz + 2
	-- bottom-up text stack
	local lines = row.Lines
	local bar = row.Frac ~= nil
	local footY = ch - 20
	local base = footY - 28 - (if bar then 16 else 0) -- the last info line
	local firstLine = base - (#lines - 1) * 24
	local subY = firstLine - 30
	local nameSize = if tall then 48 else 40
	local nameY = subY - nameSize * 0.75 - 4
	label(c, {
		Name = "ModeName",
		Text = row.Name,
		Size = nameSize,
		AX = 0,
		X = 14,
		Y = nameY,
		W = cw - 28,
		Stroke = 4,
		Z = bz,
	})
	label(c, {
		Name = "Sub",
		Text = row.Sub,
		Size = 19,
		AX = 0,
		X = 14,
		Y = subY,
		W = cw - 28,
		Color = look.Color:Lerp(WHITE, 0.35),
		Stroke = 2,
		Z = bz,
	})
	for k, line in lines do
		label(c, {
			Name = "Line" .. k,
			Text = line,
			Size = if k == 1 then 18 else 15,
			AX = 0,
			X = 14,
			Y = firstLine + (k - 1) * 24,
			W = cw - 28,
			Color = if k == 1 then WHITE else GREY,
			Stroke = 2,
			Z = bz,
		})
	end
	if bar then
		local track = make("Frame", {
			Name = "Progress",
			BackgroundColor3 = Color3.fromRGB(20, 22, 38),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(14, footY - 30),
			Size = UDim2.fromOffset(cw - 28, 10),
			ZIndex = bz,
		}, c)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, track)
		make("UIStroke", { Color = Chrome.PanelRim, Thickness = 2 }, track)
		local fill = make("Frame", {
			Name = "Fill",
			BackgroundColor3 = look.Color,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(math.clamp(row.Frac, 0, 1), 1),
			ZIndex = bz + 1,
		}, track)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, fill)
	end
	label(c, {
		Name = "Play",
		Text = if shut then "PRESS TO LOOK >" else "PRESS TO PLAY >",
		Size = 16,
		AX = 1,
		X = cw - 14,
		Y = footY,
		W = cw * 0.6,
		Color = YELLOW,
		Stroke = 2,
		Z = bz,
	}).TextXAlignment =
		Enum.TextXAlignment.Right
	-- hero: whatever height the text stack leaves above it, centred there
	local heroH = nameY - nameSize * 0.6 - 40
	local hs = math.min(cw * 0.5, heroH)
	local hasBossArt = BossPortraits[row.Portrait or ""] ~= nil -- the "Boss" layer already shows it
	if row.Need then
		if heroH < 40 then -- no room above the name: beside the text
			icon(c, Shared.Padlock, cw - 46, ch / 2 + 14, 48, 48, bz + 1).Name = "Padlock"
		else
			local lk = math.min(round(heroH), 84) -- between the ribbon and the name
			icon(c, Shared.Padlock, cw / 2, 44 + heroH / 2, lk, lk, bz + 1).Name = "Padlock"
		end
	elseif hs >= 40 and not hasBossArt then
		local cy = 40 + (heroH - 40) / 2
		if row.Id == "Duel" and RankSprites[row.Rank or ""] then
			local glow = Draw.img(c, { Name = "Glow", ZIndex = bz })
			Draw.apply(glow, Q.GlowRadial, cw / 2, cy, hs * 1.7, hs * 1.7)
			glow.ImageColor3 = look.Color
			local art = emblem(row.Rank)
			icon(c, art, cw / 2, cy, hs * art.Size.X / art.Size.Y, hs, bz + 1).Name = "Hero"
		end
	end
	-- (i) badge, top right (visual only: the whole card is the button)
	local badge = make("Frame", {
		Name = "Info",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(cw - 26, 26),
		Size = UDim2.fromOffset(28, 28),
		ZIndex = bz,
	}, c)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, badge)
	make("UIStroke", { Color = look.Color, Thickness = 2 }, badge)
	label(badge, { Name = "I", Text = "i", Size = 18, Fixed = true, X = 14, Y = 14, W = 24, Stroke = 2, Z = bz + 1 })
	if row.Soon then
		local _, ribbon = pill(c, "SoonRibbon", "COMING SOON", 10, 10, 26, bz + 2, ORANGE, ORANGE)
		ribbon.Position = UDim2.fromOffset(10, 10)
	elseif row.Need then
		local _, ribbon = pill(c, "NeedRibbon", row.Need, 10, 10, 32, bz + 2, GOLD, GOLD)
		ribbon.Position = UDim2.fromOffset(10, 10)
	end
	Parts.interact(c)
	c.Activated:Connect(function()
		if self._onMode then
			self._onMode(row.Page)
		end
	end)
end

-- The BACK button over every mode page: a compact pill (about 104 x 40 design px) with a larger invisible hit box that keeps the
-- 44 real px minimum; BACK returns to the select page, the window's X still closes the whole menu.
local BACK_H = 40
function View:_buildBack()
	local pw, ph = 104, BACK_H
	local hw, hh = math.max(pw + 8, math.ceil(44 / hitK)), math.max(ph + 4, math.ceil(44 / hitK))
	local hit = make("ImageButton", {
		Name = "Back",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(hw, hh),
		ZIndex = self._root.ZIndex + 6,
	}, self._root)
	local size = fitSize("BACK", pw * 0.7, math.floor(ph * 0.55), 8)
	local visual = Parts.button(hit, {
		Name = "Visual",
		Style = "Grey",
		Label = "BACK",
		TextSize = size,
		Size = UDim2.fromOffset(pw, ph),
	})
	visual.Position = UDim2.fromOffset(8, 2)
	visual.ZIndex = hit.ZIndex + 1
	visual.Label.ZIndex = visual.ZIndex + 1
	visual.Label.TextSize = size
	visual:SetAttribute("TextFixed", size)
	visual.Label.TextTruncate = Enum.TextTruncate.None
	visual.Interactable = false -- the hit box takes the tap
	visual.Selectable = false
	Parts.interact(hit)
	hit.Activated:Connect(function()
		if self._onBack then
			self._onBack()
		end
	end)
end

-- Build -------------------------------------------------------------------------------------------------------

function View:_build()
	if not self._size or not self._root.Parent then
		return
	end
	local page = self._page
	local keep = {}
	if page == self._builtPage then -- a new page starts at the top / left
		for name, s in self._scrolls do
			if s.Parent then
				keep[name] = s.CanvasPosition
			end
		end
	end
	self._builtPage = page
	for _, c in self._root:GetChildren() do
		c:Destroy()
	end
	table.clear(self._scrolls)
	self._clockFns = {}
	self._cycGen = (self._cycGen or 0) + 1 -- stops the icon-cycling loop of the previous build
	if self._tipConn then
		self._tipConn:Disconnect()
		self._tipConn = nil
	end
	self._startBtn, self._setStartOn, self._duelLabel = nil, nil, nil
	if page == 0 then
		return -- the window is shut: the first page is not in it
	end
	-- mode pages sit under a slim BACK row (the drawn pill is BACK_H tall; its hit box is bigger and overlaps the page's empty corner)
	local top = BACK_H + 6
	self._host = make("Frame", {
		Name = "Page",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, top),
		Size = UDim2.fromOffset(self._size.X, self._size.Y - top),
		ZIndex = self._root.ZIndex,
	}, self._root)
	self:_buildBack()
	self:_buildTeam(self._size.X - 8, 3)
	self._L = compute(self._size.X, self._size.Y - top, page == 2)
	if page == 5 then
		self:_buildRanger()
	elseif page == 4 or page == 6 then
		self:_buildRaid()
	elseif page == 3 then
		self:_buildChallenges()
	elseif page == 2 then
		self:_buildRanks()
	else
		self:_buildWorlds()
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

function View.new(slot, parent)
	local self = setmetatable({}, View)
	-- The first page: its picture in a layer of its own (under the lobby's, over the world and into a phone's notch), the rest over the HUD.
	self._backdrop = make("ScreenGui", {
		Name = "PlayBackdrop",
		DisplayOrder = 5,
		Enabled = false,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.None,
	})
	make("ImageLabel", {
		Name = "Art",
		Active = true, -- no click reaches the world
		BackgroundColor3 = Color3.fromRGB(20, 12, 52),
		BorderSizePixel = 0,
		Image = PlaySprites.Backdrop.Image,
		ScaleType = Enum.ScaleType.Crop,
		Size = UDim2.fromScale(1, 1),
	}, self._backdrop)
	self._hub = make("Frame", { Name = "PlayHub", BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, parent)
	self._hub.Size = UDim2.fromScale(1, 1)
	self._hubBody = make("Frame", { Name = "Body", BackgroundTransparency = 1, ZIndex = 2 }, self._hub)
	local hubScale = make("UIScale", {}, self._hubBody)
	self._hubDim = make("Frame", { -- under the window (Shell Z 20)
		Name = "Dim",
		Active = true,
		BackgroundColor3 = Color3.fromRGB(6, 4, 18),
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 18,
	}, self._hub)
	local function fitHub()
		local screen = UiKit.screenSize(parent)
		if screen.X <= 0 or screen.Y <= 0 then
			return
		end
		local s = math.min(screen.X / 1672, screen.Y / 941)
		hubScale.Scale = s
		self._hubBody.Size = UDim2.fromScale(1 / s, 1 / s)
		self._hubTop = math.max(GuiService.TopbarInset.Height, 40) / s + 6 -- below Roblox's own buttons
		self._hubSize = screen / s
		self:_buildHub()
	end
	self._conns, self._scrolls = {}, {}
	self._page, self._worlds, self._selected, self._rows, self._road = 0, {}, nil, {}, {}
	self._modes, self._clockFns, self._raids, self._raidKeys = {}, {}, {}, {}
	self._board, self._myRank = {}, nil
	self._team = CoopLogic.team(nil, 0)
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
			local size = self._size
			if size and size.X == w and size.Y == h and math.abs(hitK - k) < 1e-3 then
				return
			end
			hitK = k
			self._size = Vector2.new(w, h)
			self:_build()
		end)
	end
	table.insert(self._conns, slot:GetPropertyChangedSignal("Size"):Connect(relayout))
	table.insert(self._conns, slot:GetAttributeChangedSignal("Compact"):Connect(relayout))
	relayout()
	table.insert(self._conns, parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHub))
	table.insert(self._conns, parent:GetAttributeChangedSignal("EmulateSize"):Connect(fitHub))
	fitHub()
	return self
end

-- 0 = the game-mode select page, 1 STORY (worlds), 2 1v1, 3 CHALLENGES, 4 RAIDS, 5 RANGER, 6 ODYSSEY.
function View:SetPage(i: number)
	if self._page ~= i then
		self._page = i
		self:_queue()
	end
end

function View:GetPage(): number
	return self._page
end

-- rows = PlayLogic.modes. Rebuilds only when a card's content changed.
function View:SetModes(rows)
	local keys = table.create(#rows)
	for i, r in rows do
		keys[i] = r.Key
	end
	local key = table.concat(keys, "||")
	self._modes = rows
	if key ~= self._modesKey then
		self._modesKey = key
		self:_buildHub()
	end
end

function View:OnMode(cb) -- cb(page): a mode card was pressed
	self._onMode = cb
end

function View:OnBack(cb)
	self._onBack = cb
end

-- data = PlayLogic.challenges (nil until the first Meta). Rebuilds only when something other than the countdown changed.
function View:SetChallenges(data)
	local key = if data then data.Key else ""
	self._challenges = data
	if key ~= self._challengesKey then
		self._challengesKey = key
		if self._page == 3 then
			self:_queue()
		end
	end
end

-- The 1 Hz countdown: rewrites the countdown texts (the pill and the cards) in place. clocks = PlayLogic.challenges().Clocks.
function View:SetChallengeClock(clocks)
	if self._page == 3 then
		for _, fn in self._clockFns do
			fn(clocks)
		end
	end
end

-- Shows challenge `id` ("Half" | "Daily1".. | "Weekly") when the page is next drawn (a click on its lobby hologram).
function View:PickChallenge(id: string)
	if self._chSel ~= id then
		self._chSel = id
		self:_queue()
	end
end

function View:OnChallenge(cb) -- cb(kind "Half"|"Daily"|"Weekly", index)
	self._onChallenge = cb
end

function View:SetRanger(data)
	local key = if data then data.Key else ""
	self._ranger = data
	if key ~= self._rangerKey then
		self._rangerKey = key
		if self._page == 5 then
			self:_queue()
		end
	end
end

function View:OnRanger(cb) -- cb(world, level)
	self._onRanger = cb
end

function View:OnRangerWorld(cb) -- cb(world)
	self._onRangerWorld = cb
end

-- data = PlayLogic.raid (nil until the first Meta) of the page 4 (Raids) or 6 (Odyssey). Rebuilds only when something changed.
function View:SetRaid(data, page: number)
	local key = if data then data.Key else ""
	self._raids[page] = data
	if key ~= self._raidKeys[page] then
		self._raidKeys[page] = key
		if self._page == page then
			self:_queue()
		end
	end
end

function View:OnRaidPick(cb) -- cb(index)
	self._onRaidPick = cb
end

function View:OnRaid(cb) -- cb(index)
	self._onRaid = cb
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

-- team = CoopLogic.team(...).
function View:SetTeam(team)
	local old = self._team
	self._team = team
	if old.Key ~= team.Key then
		self:_buildHub()
		self:_queue()
	end
end

-- The search time on the CANCEL button, in place (no rebuild).
function View:SetTeamClock(str: string)
	local l = self._teamLabel
	if l and l.Parent then
		l.Text = `CANCEL {str}`
	end
end

-- cb("Open" (a place was pressed) | "Search" | "Cancel" | "Leave")
function View:OnTeam(cb)
	self._onTeam = cb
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
	self._hub:Destroy()
	self._backdrop:Destroy()
end

return View
