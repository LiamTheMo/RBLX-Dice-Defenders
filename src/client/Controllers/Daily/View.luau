-- Daily menu view (mockup Assets/UI/daily menu/mockup_week.png): Days 1-6 as equal cards and Day 7, the week's big prize, on the right.
-- The open day has CLAIM in its card, the next one the time left.
-- View.new(slot) -> :Render({ Days = Catalog.Daily.Days, Login = Meta.Login, Times = DailyLogic.times }?) (nil = still loading)
--   :Tick(times) (the countdown) :OnClaim(cb) :Destroy()
-- Visual only: no NetClient, no game data.

local TweenService = game:GetService("TweenService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local DailyLogic = require(script.Parent.DailyLogic)
local DailySprites = require(script.Parent.DailySprites)
local FxCore = require(script.Parent.Parent.Effects.FxCore)
local Parts = require(script.Parent.Parent.Bag.Parts)
local QuestSprites = require(script.Parent.Parent.QuestLog.QuestSprites)
local RarityCell = require(script.Parent.Parent.RarityCell)
local RewardCell = require(script.Parent.Parent.RewardCell)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local W, H = 1068, 582 -- the shell's content box; the whole view scales with it
local HEAD_H, CARD_W, CARD_H, GAP = 54, 226, 259, 10
local HERO_X = 3 * (CARD_W + GAP)
local CELL, CELL_GAP = 62, 8 -- one size for every reward cell: three fit a card, four the big one
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GOLD, ORANGE = Color3.fromRGB(255, 206, 60), Color3.fromRGB(255, 152, 32)
local GREEN = Color3.fromRGB(86, 220, 60)

local View = {}
View.__index = View

local function tone(chip): Color3
	local _, colour = RewardCell.Look(chip)
	return colour
end

function View.new(slot)
	local self = setmetatable({}, View)
	local Z = slot.ZIndex + 1
	local root = make("Frame", {
		Name = "DailyView",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		ZIndex = Z,
	}, slot)
	local scale = make("UIScale", {}, root)
	local function fit()
		scale.Scale = math.max(0.01, math.min(slot.Size.X.Offset / W, slot.Size.Y.Offset / H))
	end
	fit()
	self._root, self._z = root, Z
	self._conn = slot:GetPropertyChangedSignal("Size"):Connect(fit)
	return self
end

-- Outlined text centred at (x, y) in a box `w` wide, shrunk to fit it.
function View:_text(parent, name: string, text: string, size: number, x: number, y: number, w: number, props)
	props = props or {}
	props.Name, props.Text = name, text
	props.TextSize = Parts.fitSize(text, w, size, 12)
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.Position, props.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, size * 1.3)
	props.TextTruncate = Enum.TextTruncate.None
	props.ZIndex = self._z + 6
	return Parts.text(parent, props, if size > 40 then 4 elseif size > 26 then 3 else 2)
end

function View:_image(parent, name: string, image: string, x: number, y: number, side: number, z: number, props)
	props = props or {}
	props.Name, props.Image, props.ZIndex = name, image, self._z + z
	props.BackgroundTransparency, props.ScaleType = 1, Enum.ScaleType.Fit
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.Position, props.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(side, side)
	return make("ImageLabel", props, parent)
end

local function artOf(chip): string
	local art = RewardCell.Art(chip)
	return if type(art) == "table" then art.Image else art
end

-- One day. `big` = Day 7: the tall card with the temple gate behind its prize.
function View:_card(n: number, x: number, y: number, w: number, h: number, big: boolean)
	local Z, login = self._z, self._state.Login
	local state = DailyLogic.cardState(n, login)
	local best, rest = DailyLogic.headline(self._state.Days[n])
	local chip = DailyLogic.chip(best)
	local colour, mid = tone(chip), w / 2
	local claimed, today = state == "Claimed", state == "Today"
	local timed = state == "Upcoming" and n == DailyLogic.focusDay(login)
	local foot = claimed or today or timed -- a line under the cells
	local card = make("Frame", {
		Name = "Day" .. n,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = Z + 1,
	}, self._cards)
	if today or big then
		RarityCell.glow(card, if today then ORANGE else colour, 0, Z)
	end
	local body = Chrome.panel(card, {
		Name = "Body",
		BackgroundColor3 = if claimed
			then Color3.fromRGB(20, 40, 22)
			else colour:Lerp(BLACK, if today then 0.62 elseif big then 0.7 else 0.82),
		Size = UDim2.fromScale(1, 1),
		Radius = 16,
		ZIndex = Z + 2,
	})
	body.UIStroke.Color = if claimed
		then GREEN:Lerp(BLACK, 0.3)
		elseif today then ORANGE
		else colour:Lerp(BLACK, if big then 0 else 0.3)
	if big then
		local art = make("ImageLabel", {
			Name = "Backdrop",
			BackgroundTransparency = 1,
			Image = DailySprites.Backdrop.Image,
			ImageColor3 = if claimed then Color3.fromRGB(110, 150, 110) else WHITE,
			ScaleType = Enum.ScaleType.Crop,
			Size = UDim2.fromScale(1, 1),
			ZIndex = Z + 2,
		}, card)
		make("UICorner", { CornerRadius = UDim.new(0, 16) }, art)
	end

	local side = if big then (if foot then 200 else 224) elseif foot then 84 else 104
	local artY = if big then (if foot then 204 else 226) elseif foot then 82 else 94
	self:_text(card, "Day", "DAY " .. n, if big then 54 else 30, mid, if big then 46 else 24, w - 20)
	self:_image(card, "Glow", FxCore.EMITTER_TEXTURES.FxTex_SoftGlow, mid, artY, side * 1.9, 3, {
		ImageColor3 = colour,
		ImageTransparency = if claimed then 0.7 else 0.4,
	})
	if big or today then
		local rays = self:_image(card, "Rays", QuestSprites.RaysBurst.Image, mid, artY, side * 1.7, 3, {
			ImageColor3 = colour:Lerp(WHITE, 0.4),
			ImageTransparency = 0.45,
		})
		if SettingsLogic.get("reducedMotion") ~= true then
			TweenService
				:Create(
					rays,
					TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
					{ Rotation = 360 }
				)
				:Play()
		end
	end
	self:_image(card, "Prize", artOf(chip), mid, artY, side, 4)
	local name = DailyLogic.lineText(best)
	self:_text(
		card,
		"PrizeName",
		if big then string.upper(name) else name,
		if big then 38 else 23,
		mid,
		if big then (if foot then 346 else 384) elseif foot then 137 else 162,
		w - 16,
		{ TextColor3 = if big then colour:Lerp(WHITE, 0.25) else WHITE }
	)
	local top = if big then (if foot then 386 else 432) elseif foot then 152 else 184
	local x0 = mid - (#rest * (CELL + CELL_GAP) - CELL_GAP) / 2
	for i, line in rest do
		RewardCell.Build(card, DailyLogic.chip(line), x0 + (i - 1) * (CELL + CELL_GAP), top, CELL, Z + 3, i, true)
	end

	local footW, footH = w - 24, if big then 68 else 34
	local footY = if big then 466 else 219
	if today then
		local claim = Parts.button(card, {
			Name = "Claim",
			Style = "Green",
			Label = "CLAIM",
			TextSize = if big then 44 else 24,
			Size = UDim2.fromOffset(footW, footH),
		})
		claim.Position, claim.ZIndex, claim.Label.ZIndex = UDim2.fromOffset(12, footY), Z + 5, Z + 6
		claim.Activated:Connect(function()
			self._onClaim()
		end)
	elseif claimed then
		local size, y0 = if big then 34 else 22, footY + footH / 2
		local tick = self:_image(card, "Tick", "", mid - size * 2.9, y0, size * 1.2, 6)
		Parts.image(tick, "EquippedCheck")
		self:_text(card, "Claimed", "CLAIMED", size, mid + size * 0.6, y0, size * 5.4, { TextColor3 = GREEN })
	elseif timed then
		local size, y0 = if big then 34 else 24, footY + footH / 2
		self:_image(card, "Stopwatch", DailySprites.Stopwatch.Image, mid - size * 2.7, y0, size * 1.2, 6)
		self._timer = self:_text(card, "Timer", "", size, mid + size * 0.6, y0, size * 5.2, { TextColor3 = GOLD })
	end
end

function View:Render(state)
	self._state = state
	if self._loading then
		self._loading:Destroy()
		self._loading = nil
	end
	if state == nil then
		self._loading = self:_text(self._root, "Loading", "Loading...", 36, W / 2, H / 2, W)
		return
	end
	local key = `{state.Login.Streak}|{state.Login.NextDay}`
	if key == self._key then -- most Meta pushes change nothing here
		self:Tick(state.Times)
		return
	end
	self._key = key
	if self._cards then
		self._cards:Destroy()
	end
	self._cards = make("Frame", {
		Name = "Week",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = self._z,
	}, self._root)
	self._timer = nil
	self:_text(self._cards, "Heading", "WEEKLY REWARDS", 38, 178, 22, 340)
	local pill = Chrome.strip(self._cards, {
		Name = "NewWeek",
		Position = UDim2.fromOffset(W - 324, 3),
		Size = UDim2.fromOffset(320, 38),
		Radius = 19,
		ZIndex = self._z + 1,
	})
	pill.UIStroke.Color = GOLD
	self._pill = self:_text(pill, "Label", "New week after Day 7", 22, 160, 19, 300)
	for n = 1, DailyLogic.DAYS - 1 do
		local col, row = (n - 1) % 3, (n - 1) // 3
		self:_card(n, col * (CARD_W + GAP), HEAD_H + row * (CARD_H + GAP), CARD_W, CARD_H, false)
	end
	self:_card(DailyLogic.DAYS, HERO_X, HEAD_H, W - HERO_X, 2 * CARD_H + GAP, true)
	self:Tick(state.Times)
end

function View:Tick(times)
	if self._state == nil then
		return
	end
	local day = DailyLogic.focusDay(self._state.Login)
	local text = DailyLogic.timerText(times[day] or 0)
	if self._timer then
		self._timer.Text = text
	elseif day > DailyLogic.DAYS then -- the whole week is claimed
		self._pill.Text = "New week in " .. text
	end
end

function View:OnClaim(cb)
	self._onClaim = cb
end

function View:Destroy()
	self._conn:Disconnect()
	self._root:Destroy()
end

return View
