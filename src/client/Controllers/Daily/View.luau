-- Daily menu view (daily-revised.png): two rows of day cards (1-4, 5-7), and the PROGRESS | CLAIM | timer bar, in the shell's slot.
-- Visual only: no NetClient. Design px under the shell's UIScale; the slot's Size offset and "Compact" attribute pick the numbers
-- (one code path: Full = the mockup's 1068 x 582 content box, Compact = fixed-height strip and bar, the cards take the rest of the height).
-- View.new(slot) -> :SetDays(DailyLogic.days(Catalog.Daily.Days)) :SetLogin(Meta.Login) :SetTimer(prefix?, value?)
--   :SetClaimState("Ready" | "Claimed" | "Soon") :SetSoon(on) (the loading card) :OnAction(cb()) (a CLAIM press while "Ready") :Destroy()
-- Setters only store state; one deferred rebuild draws it (also on every slot size / Compact / scale change).
-- GUI paths under the slot: DailyRoot.Main.{Cards.Day1..Day7, Bar}, DailyRoot.Soon. Layers: cards 24, content 25-27.

local Bag = require(script.Parent.Parent.Bag.BagSprites)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local DailyLogic = require(script.Parent.DailyLogic)
local DailySprites = require(script.Parent.DailySprites)
local Parts = require(script.Parent.Parent.Bag.Parts)
local Shared = require(script.Parent.Parent.SharedSprites)
local Sprites = require(script.Parent.Parent.Sprites)
local RarityCell = require(script.Parent.Parent.RarityCell)
local UiKit = require(script.Parent.Parent.UiKit)

local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))

local make = UiKit.make

local WHITE = Color3.fromRGB(250, 248, 245)
local GOLD = Color3.fromRGB(252, 213, 26)
local LINE = Color3.fromRGB(18, 18, 22) -- text outline
local ORANGE = Color3.fromRGB(255, 152, 32) -- today's glow, plate and rim
local MAX_SCALE = 1.5 -- the Shell's largest UIScale: art is never drawn past native / MAX_SCALE design px (no upscale at 2560x1440)
local MIN_PX = 12 -- smallest text, real px

-- Per state: card fill, rim, plate fill, plate rim, pill fill and rim (CLAIM uses the shared green pill art), sampled from the mockup.
local STATE = {
	Upcoming = {
		fill = Color3.fromRGB(23, 22, 24),
		rim = Color3.fromRGB(72, 70, 73),
		plate = Color3.fromRGB(36, 35, 37),
		plateRim = Color3.fromRGB(63, 62, 62),
		pill = Color3.fromRGB(43, 43, 45),
		pillRim = Color3.fromRGB(75, 74, 76),
	},
	Claimed = {
		fill = Color3.fromRGB(38, 59, 33),
		rim = Color3.fromRGB(130, 143, 130),
		plate = Color3.fromRGB(44, 105, 16),
		plateRim = Color3.fromRGB(112, 191, 87),
		pill = Color3.fromRGB(42, 92, 31),
		pillRim = Color3.fromRGB(112, 191, 87),
	},
	Today = {
		fill = Color3.fromRGB(21, 21, 22),
		rim = Color3.fromRGB(255, 190, 90),
		plate = Color3.fromRGB(33, 32, 31),
		plateRim = ORANGE,
	},
}

local COIN, GEM = Shared.Coin, Shared.Gem -- the HUD currency icons (owner rule)
local ROLL = { Image = Sprites.Icon.Roll, Size = Vector2.new(256, 185) } -- dice without art, tinted
local DIE = Vector2.new(202, 213) -- the 10 elemental die icons are 200-205 x 211-215 (lobby hud/export/manifest.json); drawn with Fit

local round = UiKit.round

-- Currency cells keep their own colours (as in the Play menu); tablets and dice take their rarity colour.
local TILE_COL = { Coins = Color3.fromRGB(255, 150, 20), Gems = Color3.fromRGB(150, 70, 255) }
local POTION_COL = Color3.fromRGB(30, 214, 176) -- the Codes menu potion cell: teal, whatever the potion
local NAME = { Coins = "Gold", Gems = "Gems", RollPotion = "Potion", TabletPotion = "Potion", RandomDie = "Dice", Die = "Dice", Crystals = "Crystals" }

local function rewardName(r): string
	if r.Kind == "Potion" then
		return if type(r.Id) == "string" and string.sub(r.Id, 1, 6) == "Tablet" then "Tablet" else "Item"
	end
	return NAME[r.Kind] or r.Kind
end

local K = 1 -- real px per design px under the shell's UIScales (set per build)

local function minText(): number
	return math.ceil(MIN_PX / K)
end

-- Live text centred at (cx, cy) in a w-wide box, shrunk (>= the 12 real px floor) to fit.
local function txt(parent, name: string, text: string, size: number, cx: number, cy: number, w: number, z: number, o)
	o = o or {}
	local floor = minText()
	size = Parts.fitSize(o.plain or text, w, math.max(size, floor), floor)
	local l = Parts.text(parent, {
		Name = name,
		Text = text,
		RichText = o.rich == true,
		TextSize = size,
		TextColor3 = o.fill or WHITE,
		TextTruncate = Enum.TextTruncate.None,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(round(cx), round(cy)),
		Size = UDim2.fromOffset(
			math.min(round(w), math.ceil(Parts.measure(o.plain or text, size)) + 6),
			math.ceil(size * 1.05)
		),
		ZIndex = z,
	}, o.px or 2)
	l.UIStroke.Color = LINE
	return l
end

-- A whole icon, aspect kept (Fit), at most maxW x maxH and never past native / MAX_SCALE, centred at (cx, cy).
local function icon(parent, rec, cx: number, cy: number, maxW: number, maxH: number, z: number, name: string)
	local size = rec.Size
	local s = math.min(maxW / size.X, maxH / size.Y, 1 / MAX_SCALE)
	return make("ImageLabel", {
		Name = name,
		BackgroundTransparency = 1,
		Image = rec.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(round(cx), round(cy)),
		Size = UDim2.fromOffset(round(size.X * s), round(size.Y * s)),
		ZIndex = z,
	}, parent)
end

-- Reward Kind -> its icon record and tint. Dice: elemental art, else the Roll glyph tinted by Display colour.
local function rewardRec(r): (any, Color3?)
	local kind = r.Kind
	if kind == "Coins" then
		return COIN
	elseif kind == "Gems" then
		return GEM
	elseif kind == "Potion" then
		local tablet = if type(r.Id) == "string" and string.sub(r.Id, 1, 6) == "Tablet" then Bag["Mat" .. r.Id] else nil
		return tablet or DailySprites.Potion
	elseif kind == "RollPotion" then
		return Bag.PotionRoll
	elseif kind == "TabletPotion" then
		return Bag.PotionTablet
	elseif kind == "Crystals" then
		return Bag.IconCrystals
	elseif kind == "RandomDie" then
		return Bag["RandomDie" .. tostring(r.Id)] or ROLL
	end
	local art = Sprites.Dice[Sprites.DieArt[r.Id]]
	if art then
		return { Image = art, Size = DIE }
	end
	local info = Display.Dice[r.Id]
	return ROLL, info and info.Color
end

local View = {}
View.__index = View

-- Layout ----------------------------------------------------------------------------------------------------

local function compute(W: number, H: number, compact: boolean)
	local L = { W = W, H = H, compact = compact }
	L.touch = math.ceil(44 / K) -- smallest button height that is >= 44 real px
	if compact then
		L.top, L.barH, L.g2, L.bottom = 0, 46, 4, 0
		L.gap, L.inset = 4, 4
	else
		local k = math.min(1, H / 582)
		L.top, L.barH, L.g2, L.bottom = 12 * k, 101 * k, 30 * k, 15 * k
		L.gap, L.inset = 9, 3
	end
	L.top, L.barH = round(L.top), round(L.barH)
	L.cardsY = L.top
	L.cardH = round((H - L.cardsY - L.g2 - L.barH - L.bottom - L.gap) / 2) -- two rows: Days 1-4, then Days 5-7 (wider cards)
	L.barY = L.cardsY + 2 * L.cardH + L.gap + round(L.g2)
	L.tg = if compact then 8 else 14 -- the gap between the cells of a card
	local pad = if compact then 8 else 20 -- card side padding around the cells
	-- one cell size (and one line count) per row of cards: the height under the plate, or the tightest card's width, sets it; two lines
	-- of cells are used when that makes them bigger
	L.plateTop = math.max(if compact then 4 else 5, round(L.cardH * 0.04))
	L.plateH = if compact then 22 else math.clamp(round(L.cardH * 0.19), 24, 36)
	local th = L.cardH - L.plateTop - L.plateH - 14
	L.sideRow, L.linesRow = { th, th }, { 1, 1 }
	for r = 1, 2 do
		local s1, s2 = th, (th - L.tg) / 2
		for i, n in { 3, 3, 3, 3, 3, 3, 4 } do -- most rewards per day; Days 1-4 sit in 4-wide cards, Days 5-7 in 3-wide
			if (i <= 4) == (r == 1) then
				local w = (W - 2 * L.inset - ((if i <= 4 then 3 else 2) * L.gap)) / (if i <= 4 then 4 else 3)
				local per = math.ceil(n / 2)
				s1 = math.min(s1, (w - pad - (n - 1) * L.tg) / n)
				s2 = math.min(s2, (w - pad - (per - 1) * L.tg) / per)
			end
		end
		if compact and s2 > s1 then
			L.sideRow[r], L.linesRow[r] = math.floor(s2), 2
		else
			L.sideRow[r] = math.floor(s1)
		end
	end
	L.f = math.min(1, L.cardH / 190) -- text and icon scale of the card contents
	return L
end

-- Build -----------------------------------------------------------------------------------------------------

function View:_card(L, parent, day, state: string, x: number, y: number, w: number)
	local c = STATE[state]
	local h, f = L.cardH, L.f
	local today = state == "Today"
	local card = make("Frame", {
		Name = "Day" .. day.Day,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(round(x + w / 2), y + round(h / 2)),
		Size = UDim2.fromOffset(round(w), h),
		ZIndex = 24,
	}, parent)
	if today then
		local glow = make("Frame", {
			Name = "Glow",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(-4, -4),
			Size = UDim2.new(1, 8, 1, 8),
			ZIndex = 23,
		}, card)
		make("UICorner", { CornerRadius = UDim.new(0, 24) }, glow)
		Chrome.stroke(glow, ORANGE, 5).Transparency = 0.55
	end
	local panel = Chrome.panel(card, {
		Name = "Panel",
		Size = UDim2.fromScale(1, 1),
		Radius = 20,
		BackgroundColor3 = c.fill,
		ZIndex = 24,
	})
	panel.UIStroke.Color = c.rim

	-- DAY n plate
	local inset = round(w * 0.11)
	local plateTop = L.plateTop
	local ph = L.plateH
	local plate = Chrome.strip(card, {
		Name = "Plate",
		Position = UDim2.fromOffset(inset, plateTop),
		Size = UDim2.fromOffset(w - 2 * inset, ph),
		Radius = 999,
		BackgroundColor3 = c.plate,
		ZIndex = 25,
	})
	plate.UIStroke.Color = c.plateRim
	txt(plate, "DayLabel", "DAY " .. day.Day, round(30 * f), (w - 2 * inset) / 2, ph / 2 + 1, w - 2 * inset - 12, 27)

	-- rewards: the Play menu's rewards cells (rarity cell + glow, amount top left, name bottom right), side by side under the plate
	local areaTop = plateTop + ph + 6
	local th = h - areaTop - 8
	local n = #day.Rewards
	local tg = L.tg
	local rowIx = if day.Day <= 4 then 1 else 2
	local side = L.sideRow[rowIx] -- one square size per row of cards
	local lines = if n >= 3 then L.linesRow[rowIx] else 1
	local per = math.ceil(n / lines)
	local blockH = lines * side + (lines - 1) * tg
	local y0 = areaTop + (th - blockH) / 2
	for i, r in day.Rewards do
		local ln = math.floor((i - 1) / per)
		local inLine = math.min(per, n - ln * per)
		local lx = (w - (inLine * side + (inLine - 1) * tg)) / 2
		self:_tile(card, r, lx + ((i - 1) % per) * (side + tg), y0 + ln * (side + tg), side, side, day.Day * 0.3 + i * 0.2)
	end
end

function View:_tile(card, r, x: number, y: number, tw: number, th: number, phase: number)
	local rec, tint = rewardRec(r)
	local rarity = if r.Kind == "RandomDie" then r.Id elseif type(r.Id) == "string" then string.match(r.Id, "^Tablet(%a+)$") else nil
	local col = TILE_COL[r.Kind] or (if r.Kind == "RollPotion" or r.Kind == "TabletPotion" then POTION_COL else nil) or Parts.RarityColor[rarity or "Common"] or Parts.RarityColor.Common
	local tile = Chrome.panel(card, {
		Name = "Tile",
		Position = UDim2.fromOffset(round(x), round(y)),
		Size = UDim2.fromOffset(round(tw), round(th)),
		ZIndex = 26,
		Radius = 10,
		Rim = 2,
	})
	local glow = RarityCell.glow(card, col, 0, 25)
	glow.Position = UDim2.fromOffset(round(x) - 16, round(y) - 16)
	glow.Size = UDim2.fromOffset(round(tw) + 32, round(th) + 32)
	RarityCell.apply(tile, col, 10, phase, 3)
	local sc = math.clamp(tw / 140, 0.72, 1)
	local floor = minText()
	local amt = Parts.text(tile, {
		Name = "Amount",
		Text = DailyLogic.amountText(r),
		TextSize = math.max(floor, round(24 * sc)),
		Position = UDim2.fromOffset(round(7 * sc), round(3 * sc)),
		Size = UDim2.fromOffset(round(tw - 10 * sc), round(28 * sc)),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.None,
		ZIndex = 29,
	}, 2)
	Parts.fit(amt, tw - 12 * sc, math.max(floor, round(24 * sc)), floor)
	local nm = Parts.text(tile, {
		Name = "RewardName",
		Text = rewardName(r),
		TextSize = math.max(floor, round(22 * sc)),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -round(6 * sc), 1, -round(3 * sc)),
		Size = UDim2.fromOffset(round(tw - 12 * sc), round(26 * sc)),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 29,
	}, 2)
	Parts.fit(nm, tw - 12 * sc, math.max(floor, round(22 * sc)), floor)
	local side = math.min(tw - 14, th * 0.5)
	icon(tile, rec, tw / 2, th * 0.48, side, side, 28, "Icon").ImageColor3 = tint or Color3.new(1, 1, 1)
end

-- The bottom bar: calendar + PROGRESS + track | CLAIM | stopwatch + timer. Full segments sit at the mockup's offsets scaled with the bar width.
function View:_bar(L, parent)
	local c = L.compact
	local bw, bh = L.W - 2 * L.inset, L.barH
	local bar = Chrome.strip(parent, {
		Name = "Bar",
		Position = UDim2.fromOffset(L.inset, L.barY),
		Size = UDim2.fromOffset(bw, bh),
		Radius = 20,
		BackgroundColor3 = Color3.fromRGB(27, 27, 29),
		ZIndex = 24,
	})
	local u = if c then 1 else bw / 1062 -- Full positions are measured on the mockup's 1062 wide bar
	local v = math.min(1, bh / 101)
	local mid = bh / 2
	-- left segment: calendar, PROGRESS title, track with "n / 7 DAYS"
	icon(bar, DailySprites.Calendar, (if c then 40 else 66) * u, mid, 60 * v, 66 * v, 26, "Calendar")
	local streak = if self._login then self._login.Streak else 0
	local px = (if c then 70 else 113) * u
	local pw = if c then math.clamp(bw * 0.2, 110, 150) else 202 * u
	local pcx = px + pw / 2
	txt(bar, "ProgressTitle", "PROGRESS", round(31 * v), pcx - 8, bh * 0.25 - 3, pw, 27)
	local th = math.max(round(40 * v), 26)
	local track, fill = Chrome.track(bar, {
		Name = "Track",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(round(pcx), round(bh * 0.63)),
		Size = UDim2.fromOffset(round(pw), th),
		ZIndex = 25,
	}, Color3.fromRGB(254, 172, 28))
	-- inset pill fill: never narrower than it is tall, so a short fill is a round pill, not a squashed ellipse
	local fh, inner = th - 8, round(pw) - 8
	fill.Position = UDim2.fromOffset(4, 4)
	fill.Size = UDim2.fromOffset(if streak > 0 then math.max(fh, round(inner * math.clamp(streak / DailyLogic.DAYS, 0, 1))) else 0, fh)
	txt(track, "ProgressText", DailyLogic.progressText(streak), round(28 * v), pw / 2, th / 2, pw - 8, 28)
	local div1 = px + pw + (if c then 10 else 33 * u)
	local div2 = bw - (if c then math.clamp(bw * 0.27, 170, 270) else 340 * u)
	for i, x in { div1, div2 } do
		Chrome.divider(bar, {
			Name = "Divider" .. i,
			BackgroundColor3 = GOLD,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(round(x), round(mid)),
			Size = UDim2.fromOffset(3, round(bh * 0.64)),
			ZIndex = 25,
		})
	end
	-- the CLAIM button fills the middle segment (>= 44 real px tall)
	if self._claim ~= "Soon" then
		local ready = self._claim == "Ready"
		local cw = math.min(div2 - div1 - 2 * (if c then 14 else 40 * u), if c then 160 else 258)
		local btn = Parts.button(bar, {
			Name = "Claim",
			Style = if ready then "Green" else "Grey",
			Label = if ready then "CLAIM" else "CLAIMED",
			TextSize = round(52 * v),
			Enabled = ready,
			Size = UDim2.fromOffset(round(cw), if c then math.min(math.ceil(30 / K), bh - 10) else math.min(math.max(round(63 * v), L.touch), bh - 8)),
		})
		btn.AnchorPoint = Vector2.new(0.5, 0.5)
		btn.Position = UDim2.fromOffset(round((div1 + div2) / 2), round(mid))
		btn.ZIndex = 26
		btn.Label.ZIndex = 27
		table.insert(
			self._connsBuild,
			btn.Activated:Connect(function()
				if self._claim == "Ready" and self._onAction then
					self._onAction()
				end
			end)
		)
	end
	-- timer: stopwatch + two lines, hidden while a day can be claimed
	self._timerLive = nil
	if self._timer then
		local prefix, value = self._timer[1], self._timer[2]
		local tl, tr = div2 + (if c then 8 else 60 * u), bw - 14
		local sw = (if c then 36 else 50) * v
		icon(bar, DailySprites.Stopwatch, tl + sw / 2, mid, sw, sw * 1.05, 26, "Stopwatch")
		local textW = tr - (tl + sw + 8)
		local tx = tl + sw + 8 + textW / 2
		txt(bar, "TimerPrefix", prefix, round(28 * v), tx, mid - bh * 0.17, textW, 27)
		local vsize = round(40 * v)
		self._timerLive = {
			Label = txt(bar, "TimerValue", value, vsize, tx, mid + bh * 0.17, textW, 27, { fill = GOLD }),
			Fit = function(s: string): number
				return Parts.fitSize(s, textW, math.max(vsize, minText()), minText())
			end,
		}
	end
end

function View:_drawSoon(L)
	local W, H = L.W, L.H
	local w, h = math.min(if L.compact then 340 else 520, W - 20), math.min(if L.compact then 150 else 240, H - 10)
	local panel = Chrome.panel(self._soon, {
		Name = "SoonCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(round(W / 2), round(H / 2)),
		Size = UDim2.fromOffset(w, h),
		ZIndex = 30,
	})
	local ih = round(h * 0.4)
	icon(panel, DailySprites.Calendar, w / 2, h * 0.28, ih, ih, 31, "Icon")
	txt(panel, "Title", "DAILY REWARDS", if L.compact then 24 else 36, w / 2, h * 0.64, w - 30, 32)
	txt(
		panel,
		"Sub",
		"Loading...",
		if L.compact then 18 else 26,
		w / 2,
		h * 0.84,
		w - 30,
		32,
		{ fill = Color3.fromRGB(205, 210, 235) }
	)
end

function View:_build()
	local L = self._L
	if not L or not self._root.Parent then
		return
	end
	for _, conn in self._connsBuild do
		conn:Disconnect()
	end
	table.clear(self._connsBuild)
	for _, parent in { self._main, self._soon } do
		for _, ch in parent:GetChildren() do
			ch:Destroy()
		end
	end
	self._main.Visible, self._soon.Visible = not self._soonOn, self._soonOn
	if self._soonOn then
		self:_drawSoon(L)
	else
		local cards = make(
			"Frame",
			{ Name = "Cards", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 24 },
			self._main
		)
		for i = 1, 7 do
			local day = self._days[i]
			if day then
				local perRow = if i <= 4 then 4 else 3
				local col = if i <= 4 then i - 1 else i - 5
				local w = (L.W - 2 * L.inset - (perRow - 1) * L.gap) / perRow
				local x = L.inset + col * (w + L.gap)
				local y = L.cardsY + (if i <= 4 then 0 else L.cardH + L.gap)
				self:_card(L, cards, day, DailyLogic.cardState(day.Day, self._login), x, y, w)
			end
		end
		self:_bar(L, self._main)
	end
	Chrome.restroke(self._root, K)
end

-- Public ----------------------------------------------------------------------------------------------------

function View.new(slot)
	local self = setmetatable({}, View)
	self._conns, self._connsBuild, self._days = {}, {}, {}
	self._login, self._claim, self._soonOn = nil, "Soon", true
	local z = slot.ZIndex + 1
	local root = make(
		"Frame",
		{ Name = "DailyRoot", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z },
		slot
	)
	self._main =
		make("Frame", { Name = "Main", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z }, root)
	self._soon = make(
		"Frame",
		{ Name = "Soon", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = z },
		root
	)
	self._root = root
	local pending = false
	local scaleSeen = {}
	local function rebuild()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			if not root.Parent then
				return
			end
			local w, h = slot.Size.X.Offset, slot.Size.Y.Offset
			if w <= 0 or h <= 0 then
				return
			end
			local k = 1
			local a = slot
			while a and a.Name ~= "Root" do -- real px per design px: every UIScale above the slot except the open animation's Pop
				for _, ch in a:GetChildren() do
					if ch:IsA("UIScale") and ch.Name ~= "Pop" then
						k *= ch.Scale
						if not scaleSeen[ch] then -- a later scale change (window resize) must rebuild: K sizes the hit boxes
							scaleSeen[ch] = true
							table.insert(self._conns, ch:GetPropertyChangedSignal("Scale"):Connect(rebuild))
						end
					end
				end
				a = a.Parent
			end
			K = k
			self._L = compute(w, h, slot:GetAttribute("Compact") == true)
			self:_build()
		end)
	end
	self._rebuild = rebuild
	table.insert(self._conns, slot:GetPropertyChangedSignal("Size"):Connect(rebuild))
	table.insert(self._conns, slot:GetAttributeChangedSignal("Compact"):Connect(rebuild))
	rebuild()
	return self
end

function View:SetDays(days)
	self._days = days
	self._rebuild()
end

-- Meta.Login {Streak, NextDay?, ...}: card states and the progress bar.
function View:SetLogin(login)
	self._login = login
	self._rebuild()
end

-- prefix / value nil hides the timer.
-- Same prefix while shown: only the value text changes, so it is updated in place (no rebuild per tick).
function View:SetTimer(prefix: string?, value: string?)
	local was = self._timer
	self._timer = if prefix and value then { prefix, value } else nil
	local live = self._timerLive
	if was and self._timer and was[1] == prefix and live and live.Label.Parent then
		local l = live.Label
		local size = live.Fit(value :: string)
		l.Text, l.TextSize = value :: string, size
		l.Size = UDim2.fromOffset(
			math.min(l.Size.X.Offset, math.ceil(Parts.measure(value :: string, size)) + 6),
			math.ceil(size * 1.05)
		)
		return
	end
	self._rebuild()
end

function View:SetClaimState(state: string)
	self._claim = state
	self._rebuild()
end

function View:SetSoon(on: boolean)
	self._soonOn = on
	self._rebuild()
end

function View:OnAction(cb)
	self._onAction = cb
end

function View:Destroy()
	for _, conn in self._conns do
		conn:Disconnect()
	end
	for _, conn in self._connsBuild do
		conn:Disconnect()
	end
	table.clear(self._conns)
	table.clear(self._connsBuild)
	self._root:Destroy()
end

return View
