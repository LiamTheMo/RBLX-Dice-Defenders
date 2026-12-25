-- Daily menu view: the 28-day calendar as one row of day cards that scrolls sideways, three on screen (claimed days to the left,
-- coming days to the right), under a road of 28 pips that always shows the four milestones (Days 7, 14, 21, 28; a press scrolls there). Each
-- card ends in a countdown pill, today's in a CLAIM button.
-- Visual only: no NetClient. Design px under the shell's UIScale; the slot's Size offset and "Compact" attribute pick the numbers
-- (one code path: Full = the mockup's 1068 x 582 content box, Compact = fixed-height strip and bar, the cards take the rest of the height).
-- View.new(slot) -> :SetDays(DailyLogic.days(Catalog.Daily.Days)) :SetLogin(Meta.Login) :SetTimes({[day] = seconds until it opens})
--   :SetClaimState("Ready" | "Claimed" | "Soon") :SetSoon(on) (the loading card) :OnAction(cb()) (a CLAIM press while "Ready") :Destroy()
-- Setters only store state; one deferred rebuild draws it (also on every slot size / Compact / scale change).
--   :Focus() (scroll to the open day)
-- GUI paths under the slot: DailyRoot.Main.Milestones.Day7.., DailyRoot.Main.Cards.Day1..Day28, DailyRoot.Soon. Layers: cards 24, content 25-27.

local TweenService = game:GetService("TweenService")

local Bag = require(script.Parent.Parent.Bag.BagSprites)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local DailyLogic = require(script.Parent.DailyLogic)
local DailySprites = require(script.Parent.DailySprites)
local FxCore = require(script.Parent.Parent.Effects.FxCore)
local Parts = require(script.Parent.Parent.Bag.Parts)
local QuestSprites = require(script.Parent.Parent.QuestLog.QuestSprites)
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

local DONE_GREEN = Color3.fromRGB(62, 200, 40)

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
		fill = Color3.fromRGB(23, 22, 24), -- as the Guidebook's done rows: the dark card with a green outline
		rim = DONE_GREEN,
		plate = Color3.fromRGB(36, 35, 37),
		plateRim = DONE_GREEN,
		pill = Color3.fromRGB(15, 15, 18),
		pillRim = DONE_GREEN,
	},
	Today = {
		fill = Color3.fromRGB(21, 21, 22),
		rim = Color3.fromRGB(72, 70, 73),
		plate = Color3.fromRGB(33, 32, 31),
		plateRim = ORANGE,
	},
}

local COIN, GEM = Shared.Coin, Shared.Gem -- the HUD currency icons (owner rule)
local ROLL = { Image = Sprites.Icon.Roll, Size = Vector2.new(256, 185) } -- dice without art, tinted
local DIE = Vector2.new(202, 213) -- the 10 elemental die icons are 200-205 x 211-215 (lobby hud/export/manifest.json); drawn with Fit

local round = UiKit.round

-- Currency cells keep their own colours (as in the Play menu); shards and dice take their rarity colour.
local TILE_COL = {
	Coins = Color3.fromRGB(255, 150, 20),
	Gems = Color3.fromRGB(150, 70, 255),
	TraitCrystals = Color3.fromRGB(255, 120, 60),
}
local CRYSTAL_PALETTE = { -- the Trait Crystal cell of the other menus (RewardCell)
	Fill = { Color3.fromRGB(120, 24, 78), Color3.fromRGB(168, 74, 20) },
	Rim = { Color3.fromRGB(255, 64, 160), Color3.fromRGB(255, 206, 60) },
}
local POTION_COL = Color3.fromRGB(30, 214, 176) -- the Codes menu potion cell: teal, whatever the potion
local NAME = {
	Coins = "Gold",
	Gems = "Gems",
	RollPotion = "Potion",
	TabletPotion = "Potion",
	RandomDie = "Dice",
	Die = "Dice",
	Crystals = "Crystals",
	TraitCrystals = "Trait",
}

local function rewardName(r): string
	if r.Kind == "Potion" then
		return if type(r.Id) == "string" and string.sub(r.Id, 1, 6) == "Tablet" then "Shard" else "Item"
	end
	return NAME[r.Kind] or r.Kind
end

local K = 1 -- real px per design px under the shell's UIScales (set per build)

local function minText(): number
	return math.ceil(MIN_PX / UiKit.PC_SCALE)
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
	elseif kind == "TraitCrystals" then
		return { Image = Sprites.TraitCrystal, Size = Vector2.new(256, 256) } -- native size caps the icon (Daily icon())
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
	L.touch = math.ceil(44 / UiKit.PC_SCALE) -- smallest button height
	if compact then
		L.top, L.bottom, L.footH = 0, 0, 26
		L.gap, L.inset = 4, 4
	else
		local k = math.min(1, H / 582)
		L.top, L.bottom, L.footH = 2 * k, 4 * k, round(44 * k) -- the window frame already pads: use the room
		L.gap, L.inset = 16, 6
	end
	L.noteH = if compact then 16 else 22 -- the progress / tomorrow line under the cards
	L.barH = if compact then 5 else 8 -- the sideways scroll bar
	L.bottom += L.noteH + L.barH + 4
	L.railY = round(L.top) + 3
	L.railH = math.max(L.touch, round(H * (if compact then 0.22 else 0.21)))
	L.cardsY = L.railY + L.railH + (if compact then 6 else 14)
	L.cardH = round(H - L.cardsY - L.bottom)
	L.cardW = math.floor((W - 2 * L.inset - 2 * L.gap) / 3)
	L.tg = if compact then 6 else 12 -- the gap between the cells of a card
	local pad = if compact then 12 else 28 -- card side padding around the cells
	L.plateTop = math.max(if compact then 4 else 6, round(L.cardH * 0.03))
	L.plateH = if compact then 22 else math.clamp(round(L.cardH * 0.13), 28, 44)
	-- every cell of the calendar has one size: a full card (six rewards) is two lines of three
	local th = L.cardH - L.plateTop - L.plateH - 14 - L.footH
	L.side = math.floor(math.min((L.cardW - pad - 2 * L.tg) / 3, (th - L.tg) / 2))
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
		RarityCell.glow(card, ORANGE, 0, 23).Name = "Glow" -- a soft glow, not a second outline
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
	local th = h - areaTop - 8 - L.footH
	local n = #day.Rewards
	local tg = L.tg
	local side = L.side
	local lines = if n > 3 then 2 else 1
	local per = math.ceil(n / lines)
	local blockH = lines * side + (lines - 1) * tg
	local y0 = areaTop + (th - blockH) / 2
	for i, r in day.Rewards do
		local ln = math.floor((i - 1) / per)
		local inLine = math.min(per, n - ln * per)
		local lx = (w - (inLine * side + (inLine - 1) * tg)) / 2
		self:_tile(
			card,
			r,
			lx + ((i - 1) % per) * (side + tg),
			y0 + ln * (side + tg),
			side,
			side,
			day.Day * 0.3 + i * 0.2
		)
	end
	self:_footer(L, card, day.Day, state, w)
end

-- Card foot: CLAIM while today is open, "Claimed" once taken, otherwise a pill counting down to the day (as the Quests timers).
function View:_footer(L, card, dayNo: number, state: string, w: number)
	local fh = L.footH
	local fw = round(w - 2 * round(w * 0.11))
	local fx, fy = round(w / 2), round(L.cardH - 8 - fh / 2)
	if state == "Today" and self._claim == "Ready" then
		local btn = Parts.button(card, {
			Name = "Claim",
			Style = "Green",
			Label = "CLAIM",
			TextSize = round(fh * 0.62),
			Enabled = true,
			Size = UDim2.fromOffset(fw, fh),
		})
		btn.AnchorPoint = Vector2.new(0.5, 0.5)
		btn.Position = UDim2.fromOffset(fx, fy)
		btn.ZIndex = 27
		btn.Label.ZIndex = 28
		table.insert(
			self._connsBuild,
			btn.Activated:Connect(function()
				if self._claim == "Ready" and self._onAction then
					self._onAction()
				end
			end)
		)
		return
	end
	local left = self._times and self._times[dayNo]
	local claimed = state == "Claimed"
	local pill = Chrome.strip(card, {
		Name = "Timer",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(fx, fy),
		Size = UDim2.fromOffset(fw, round(fh * 0.8)),
		Radius = 999,
		BackgroundColor3 = Color3.fromRGB(15, 15, 18),
		ZIndex = 25,
	})
	if claimed then
		pill.UIStroke.Color = DONE_GREEN
	end
	if claimed then
		txt(
			pill,
			"Label",
			"\u{2713} CLAIMED",
			round(fh * 0.5),
			fw / 2,
			round(fh * 0.4),
			fw - 12,
			27,
			{ fill = DONE_GREEN }
		)
	elseif left then
		local sw = round(fh * 0.5)
		icon(pill, DailySprites.Stopwatch, 14 + sw / 2, round(fh * 0.4), sw, sw, 27, "Stopwatch")
		local label = txt(
			pill,
			"Value",
			DailyLogic.timerText(left),
			round(fh * 0.5),
			(fw + sw + 8) / 2,
			round(fh * 0.4),
			fw - sw - 28,
			27,
			{ fill = GOLD }
		)
		self._timerLabels[dayNo] = label
	else
		pill:Destroy()
	end
end

function View:_tile(card, r, x: number, y: number, tw: number, th: number, phase: number)
	local rec, tint = rewardRec(r)
	local rarity = if r.Kind == "RandomDie"
		then r.Id
		elseif type(r.Id) == "string" then string.match(r.Id, "^Tablet(%a+)$")
		else nil
	local col = TILE_COL[r.Kind]
		or (if r.Kind == "RollPotion" or r.Kind == "TabletPotion" then POTION_COL else nil)
		or Parts.RarityColor[rarity or "Common"]
		or Parts.RarityColor.Common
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
	local look = RarityCell.apply(tile, col, 10, phase, 3)
	if r.Kind == "TraitCrystals" then
		look.P = CRYSTAL_PALETTE
	end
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
	nm.Visible = Parts.measure(nm.Text, nm.TextSize) <= tw - 12 * sc -- the icon says it; a name that cannot fit is dropped, not cut
	-- the Codes menu's cell: the icon fits a 0.66 x cell box (84 of 128) centred in the cell, drawn at that size (no native cap)
	local box = math.floor(math.min(tw, th) * 0.66)
	local k = math.min(box / rec.Size.X, box / rec.Size.Y)
	make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = rec.Image,
		ImageColor3 = tint or Color3.new(1, 1, 1),
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(round(tw / 2), round(th / 2)),
		Size = UDim2.fromOffset(round(rec.Size.X * k), round(rec.Size.Y * k)),
		ZIndex = 28,
	}, tile)
end

-- The milestone road, always in view: one pip per day (claimed ones gold, today's orange) and, at Days 7, 14, 21 and 28, the
-- die that day pays standing on it, the last one biggest. A press on a die scrolls to its day.
function View:_milestones(L)
	local W, H = L.W - 2 * L.inset, L.railH
	local rail = make("Frame", {
		Name = "Milestones",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(L.inset, L.railY),
		Size = UDim2.fromOffset(W, H),
		ZIndex = 24,
	}, self._main)
	local total = #self._days
	local textH = math.max(minText(), round(H * 0.24))
	local dieH = H - textH - 2 -- the room above the labels
	local lineY = round(dieH * 0.56)
	local pip = math.max(math.ceil(6 / UiKit.PC_SCALE), round(H * 0.11))
	local half = W / 9 -- half a label: Day 28's stays inside the row
	local x0, x1 = pip, W - half
	local function at(dayNo: number): number
		return x0 + (dayNo - 1) / math.max(1, total - 1) * (x1 - x0)
	end
	local function round999(o, z: number)
		o.BorderSizePixel, o.AnchorPoint, o.ZIndex = 0, Vector2.new(0.5, 0.5), z
		local f = make("Frame", o, rail)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
		return f
	end
	local function line(name: string, to: number, colour: Color3, z: number)
		round999({
			Name = name,
			Position = UDim2.fromOffset(round((x0 + to) / 2), lineY),
			Size = UDim2.fromOffset(round(to - x0) + pip, math.max(2, round(pip * 0.4))),
			BackgroundColor3 = colour,
		}, z)
	end
	line("Line", x1, STATE.Upcoming.rim, 24)
	local reached = 0
	for i, day in self._days do
		local state = DailyLogic.cardState(day.Day, self._login)
		if state ~= "Upcoming" then
			reached = i
		end
		if i % DailyLogic.WEEK ~= 0 then
			local size = if state == "Today" then round(pip * 1.6) else pip
			local dot = round999({
				Name = "Pip" .. day.Day,
				Position = UDim2.fromOffset(round(at(i)), lineY),
				Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = if state == "Claimed"
					then GOLD
					elseif state == "Today" then ORANGE
					else STATE.Upcoming.rim,
			}, 26)
			if state == "Today" then
				make("UIStroke", { Color = WHITE, Thickness = 2 }, dot)
			end
		end
	end
	if reached > 1 then
		line("Done", at(reached), GOLD, 25)
	end
	local goal = false -- the next milestone is found: it is lit up and says how many days away it is
	for i = DailyLogic.WEEK, total, DailyLogic.WEEK do
		local day = self._days[i]
		local claimed = DailyLogic.cardState(day.Day, self._login) == "Claimed"
		local best = DailyLogic.headline(day)
		local colour = Parts.RarityColor[best.Id] or GOLD
		local last = i == total
		local aim = not claimed and not goal
		goal = goal or aim
		local btn = make("TextButton", {
			Name = "Day" .. day.Day,
			Text = "",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(round(at(i) - half), 0),
			Size = UDim2.fromOffset(round(2 * half), H),
			ZIndex = 26,
		}, rail)
		local size = dieH * (if last or aim then 1.12 else 0.9)
		local cy = dieH - size / 2 -- every die stands on the same floor
		local function light(name: string, image: string, scale: number, clear: number)
			make("ImageLabel", {
				Name = name,
				BackgroundTransparency = 1,
				Image = image,
				ImageColor3 = colour,
				ImageTransparency = clear,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(round(half), round(cy)),
				Size = UDim2.fromOffset(round(size * scale), round(size * scale)),
				ZIndex = 26,
			}, btn)
		end
		if not claimed then
			light("Glow", FxCore.EMITTER_TEXTURES.FxTex_SoftGlow, 1.7, 0.45)
			if last or aim then
				light("Rays", QuestSprites.RaysBurst.Image, 1.9, 0.5)
			end
		end
		local rec, tint = rewardRec(best)
		local art = icon(btn, rec, half, cy, size, size, 27, "Icon")
		art.ImageColor3 = if claimed then Color3.fromRGB(95, 95, 100) else tint or Color3.new(1, 1, 1) -- darkened, not faded: the line runs behind it
		local name = if best.Kind == "RandomDie" then best.Id else rewardName(best)
		local sub = if claimed then "\u{2713}" else `{DailyLogic.amountText(best)} {name}`
		local away = i - DailyLogic.focusDay(self._login)
		if aim and away > 0 then
			sub = `{name} ` .. if away == 1 then "TOMORROW" else `in {away} days`
		end
		local subColour = if claimed then DONE_GREEN else colour:Lerp(WHITE, 0.3)
		txt(
			btn,
			"Title",
			`DAY {day.Day} <font color="#{subColour:ToHex()}">{sub}</font>`,
			textH,
			half,
			H - textH / 2,
			2 * half,
			28,
			{ rich = true, plain = `DAY {day.Day} {sub}` }
		)
		Parts.interact(btn)
		table.insert(
			self._connsBuild,
			btn.Activated:Connect(function()
				self:_scrollTo(day.Day, true)
			end)
		)
	end
end

-- Brings `dayNo` to the middle of the row.
function View:_scrollTo(dayNo: number, smooth: boolean?)
	local L, cards = self._L, self._cards
	if not (L and cards and cards.Parent) then
		return
	end
	local x = math.clamp((dayNo - 2) * (L.cardW + L.gap), 0, math.max(0, cards.CanvasSize.X.Offset - L.W)) * K
	if smooth then
		TweenService:Create(cards, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { CanvasPosition = Vector2.new(x, 0) })
			:Play()
	else
		cards.CanvasPosition = Vector2.new(x, 0)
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
	-- Everything the cards draw, as one string: Meta / Catalog pushes that change nothing visible skip the rebuild
	-- (countdown values are updated in place by SetTimes).
	local note = DailyLogic.noteText(self._days, self._login)
	local parts = { L.W, L.H, tostring(L.compact), K, tostring(self._soonOn), self._claim, tostring(note) }
	if not self._soonOn then
		for _, day in self._days do
			do
				local state = DailyLogic.cardState(day.Day, self._login)
				table.insert(
					parts,
					table.concat({ day.Day, state, tostring(self._times ~= nil and self._times[day.Day] ~= nil) }, ":")
				)
				for _, r in day.Rewards do
					table.insert(parts, r.Kind .. "." .. tostring(r.Id) .. "." .. DailyLogic.amountText(r))
				end
			end
		end
	end
	local sig = table.concat(parts, "|")
	if sig == self._sig then
		return
	end
	self._sig = sig
	for _, conn in self._connsBuild do
		conn:Disconnect()
	end
	table.clear(self._connsBuild)
	table.clear(self._timerLabels)
	local at = self._scrollX -- design px: the shell's scale may have changed since the last draw
	for _, parent in { self._main, self._soon } do
		for _, ch in parent:GetChildren() do
			ch:Destroy()
		end
	end
	self._main.Visible, self._soon.Visible = not self._soonOn, self._soonOn
	if self._soonOn then
		self:_drawSoon(L)
	else
		self:_milestones(L)
		local step = L.cardW + L.gap
		local cards = make("ScrollingFrame", {
			Name = "Cards",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, L.cardsY - 4),
			Size = UDim2.fromOffset(L.W, L.cardH + 8 + L.barH + 2),
			CanvasSize = UDim2.fromOffset(2 * L.inset + #self._days * step - L.gap, 0),
			ScrollingDirection = Enum.ScrollingDirection.X,
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
			ScrollBarThickness = L.barH,
			ScrollBarImageColor3 = GOLD,
			ZIndex = 24,
		}, self._main)
		self._cards = cards
		for i, day in self._days do
			local x = L.inset + (i - 1) * step
			self:_card(L, cards, day, DailyLogic.cardState(day.Day, self._login), x, 4, L.cardW)
		end
		local function cull() -- only the days near the screen draw: a card's cells are animated
			local left = cards.CanvasPosition.X / K
			self._scrollX = left
			for i, day in self._days do
				local x = (i - 1) * step
				cards["Day" .. day.Day].Visible = x + 2 * step > left and x - step < left + L.W
			end
		end
		table.insert(self._connsBuild, cards:GetPropertyChangedSignal("CanvasPosition"):Connect(cull))
		if self._focus or at == nil then
			self._focus = false
			self:_scrollTo(DailyLogic.focusDay(self._login))
		else
			cards.CanvasPosition = Vector2.new(at * K, 0) -- a redraw (claimed, resized) keeps the place
		end
		cull()
	end
	if note and not self._soonOn then
		txt(self._main, "Note", note, round(L.noteH * 0.8), L.W / 2, L.H - L.noteH / 2, L.W - 16, 27, { fill = GOLD })
	end
	Chrome.restroke(self._root, K)
end

-- Public ----------------------------------------------------------------------------------------------------

function View.new(slot)
	local self = setmetatable({}, View)
	self._conns, self._connsBuild, self._days, self._timerLabels = {}, {}, {}, {}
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
						if not scaleSeen[ch] then -- a later scale change (window resize) must rebuild: the scroll position is in real px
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

-- Scrolls to the open day at the next draw (the menu was opened).
function View:Focus()
	self._focus, self._sig = true, nil
	self._rebuild()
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

-- times = { [day] = seconds until that day opens } (days already open or claimed absent). A countdown that only changes its
-- value is updated in place; one that appears or ends rebuilds.
function View:SetTimes(times)
	local function sig(t): string
		local keys = {}
		for day, secs in t or {} do
			if secs > 0 then
				table.insert(keys, day)
			end
		end
		table.sort(keys)
		return table.concat(keys, ",")
	end
	local same = sig(self._times) == sig(times)
	self._times = times
	if same then
		for day, label in self._timerLabels do
			if label.Parent and times[day] then
				label.Text = DailyLogic.timerText(times[day])
			end
		end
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
