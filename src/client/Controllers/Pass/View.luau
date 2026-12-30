-- Odyssey Pass view: the level and its XP bar on top, then one card per level that slides sideways (the free reward above the Premium one, the
-- tiers named on the left), Tiamat, the level 50 prize, floating over the basin on the right, and SKIP / PREMIUM / CLAIM ALL below.
-- View.new(slot, { claim, buy = (offer id) -> (), say = (level, paid) -> (), item = (id) -> name? })
--   -> :Render(PassLogic.state?) :SetActive(on) :Focus() :Destroy()
-- Visual only: no NetClient, no game data. The cards are a pool of COLUMNS columns that move along as the row slides.

local RunService = game:GetService("RunService")

local BagSprites = require(script.Parent.Parent.Bag.BagSprites)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local DailySprites = require(script.Parent.Parent.Daily.DailySprites)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local Parts = require(script.Parent.Parent.Bag.Parts)
local PassLogic = require(script.Parent.PassLogic)
local PassSprites = require(script.Parent.PassSprites)
local RarityCell = require(script.Parent.Parent.RarityCell)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Scene = require(script.Parent.Parent.Scene)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local SharedSprites = require(script.Parent.Parent.SharedSprites)
local ShopSprites = require(script.Parent.Parent.Shop.ShopSprites)
local ShinySprites = require(script.Parent.Parent.Dice.ShinySprites)
local Showcase = require(script.Parent.Parent.Dice.Showcase)
local Sprites = require(script.Parent.Parent.Sprites)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GOLD, GREEN, SILVER = rgb(255, 202, 64), rgb(110, 240, 80), rgb(222, 230, 246)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local PRIZE = "S12" -- the level 50 die
local HERO_X, HERO_W = 924, 256 -- its middle: over the picture's basin
local W = 796 -- the level cards end here
local TIER_W, SCROLL_X = 126, 131
local SCROLL_W = W - SCROLL_X
local COLUMNS_SHOWN = 5
local COL = SCROLL_W / COLUMNS_SHOWN
local CARD_W, CELL = COL - 8, 108
local COLUMNS = COLUMNS_SHOWN + 2
local CARD_Y, CARD_H = 86, 358
local HEAD_H, FREE_Y, PAID_Y = 36, 54, 206 -- inside a card
local GOLD_LOOK = { rgb(255, 200, 48), rgb(222, 130, 8), rgb(255, 240, 170) }
local BLUE_LOOK = { rgb(74, 164, 255), rgb(24, 78, 200), rgb(178, 222, 255) }

-- A card's top, bottom, rim and header.
local CARD = {
	Now = { rgb(52, 126, 232), rgb(20, 52, 140), rgb(196, 236, 255), rgb(18, 66, 168) },
	Other = { rgb(20, 32, 80), rgb(8, 12, 36), rgb(58, 86, 164), rgb(28, 50, 120) },
}

local View = setmetatable({}, Scene)
View.__index = View
View.PRIZE = PRIZE

function View.new(slot, on)
	local self = setmetatable({}, View)
	local root = self:Build(slot, "PassView", PassSprites.Back.Image)
	self._on = on
	self:_header(root)
	self:_tiers(root)
	self:_row(root)
	self:_hero(root)
	self._skip = self:Button({ Name = "Skip", At = { 262, 248 }, Look = BLUE_LOOK })
	self._premium = self:Button({ Name = "Premium", At = { 520, 256 }, Look = GOLD_LOOK })
	self._claim = self:Button({ Name = "ClaimAll", At = { 786, 282 }, Look = Scene.LOOK.Green })
	self._claim.Button.Activated:Connect(function()
		on.claim()
	end)
	self._premium.Button.Activated:Connect(function()
		self:_buyPremium()
	end)
	self._skip.Button.Activated:Connect(function()
		if self._state and self._state.CanSkip then
			on.buy("PassSkip10")
		end
	end)
	return self
end

function View:_buyPremium()
	if self._state and self._state.CanBuy then
		self._on.buy("PassPremium")
	end
end

function View:_image(parent, name: string, ref, x: number, y: number, side: number, z: number)
	local img = make("ImageLabel", {
		Name = name,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(side, side),
		ZIndex = self._z + z,
	}, parent)
	Parts.image(img, ref)
	img.ScaleType = Enum.ScaleType.Fit
	return img
end

function View:_header(root)
	self._level = self:Text(root, "Level", 44, 2, 22, 400, { Text = "", RichText = true, TextXAlignment = LEFT }, 3)
	self._xp = self:Text(root, "Xp", 28, W - 402, 30, 400, { Text = "", RichText = true, TextXAlignment = RIGHT }, 3)
	local _, fill = Chrome.track(root, {
		Name = "Bar",
		Position = UDim2.fromOffset(0, 54),
		Size = UDim2.fromOffset(W, 16),
		ZIndex = self._z + 3,
	}, rgb(60, 204, 255))
	self._fill = fill
	self:Text(root, "Hint", 19, 4, 488, W, {
		Text = "Clear waves and finish quests for Pass XP. Odyssey waves count double!",
		TextColor3 = rgb(206, 222, 250),
		TextXAlignment = LEFT,
	}, 2)
	self:_image(root, "Clock", DailySprites.Stopwatch, 24, 550, 44, 6)
	self._ends = self:Text(root, "Ends", 27, 54, 550, 200, { Text = "", RichText = true, TextXAlignment = LEFT }, 3)
end

-- A card's body and its header plate; paint(now, reached) colours them.
function View:_face(parent, name: string, x: number, y: number, w: number)
	local Z = self._z
	local card = make("Frame", {
		Name = name,
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.1,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, CARD_H),
		ZIndex = Z + 1,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, card)
	local tint, rim = make("UIGradient", { Rotation = 90 }, card), Chrome.stroke(card, WHITE, 3)
	local head = make("Frame", {
		Name = "Head",
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.fromOffset(w - 12, HEAD_H),
		ZIndex = Z + 2,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, head)
	local label = self:Text(head, "Label", 24, 0, HEAD_H / 2, w - 12, { Text = "" }, 2.5)
	return card,
		label,
		function(now: boolean, reached: boolean)
			local look = if now then CARD.Now else CARD.Other
			tint.Color = ColorSequence.new(look[1], look[2])
			rim.Color, head.BackgroundColor3 = look[3], look[4]
			label.TextColor3 = if reached then WHITE else rgb(158, 180, 232)
		end
end

function View:_tiers(root)
	local Z = self._z
	local card, label, paint = self:_face(root, "Tiers", 0, CARD_Y, TIER_W)
	paint(false, true)
	label.Text = "Tier"
	local function tier(name: string, colour: Color3, y: number)
		local btn = make("TextButton", {
			Name = name,
			Text = "",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(6, y),
			Size = UDim2.fromOffset(TIER_W - 12, CELL + 30),
			ZIndex = Z + 2,
		}, card)
		self:_image(btn, "Ticket", Sprites.HudIcon.Pass, (TIER_W - 12) / 2, CELL / 2 - 2, 96, 3).ImageColor3 = colour
		self:Text(btn, "Name", 25, 0, CELL + 4, TIER_W - 12, { Text = name, TextColor3 = colour }, 3)
		return btn
	end
	tier("Free", SILVER, FREE_Y)
	local premium = tier("Premium", GOLD, PAID_Y)
	Parts.interact(premium)
	premium.Activated:Connect(function()
		self:_buyPremium()
	end)
	self._lock = self:_image(premium, "Lock", SharedSprites.Ability.Locked, TIER_W - 32, CELL - 30, 36, 5)
end

-- One reward at (…, y) of its card; the returned set(level) fills it.
function View:_cell(card, y: number, paid: boolean)
	local Z = self._z
	local body = make("TextButton", {
		Name = if paid then "Paid" else "Free",
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset((CARD_W - CELL) / 2, y),
		Size = UDim2.fromOffset(CELL, CELL),
		ZIndex = Z + 2,
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, body)
	local look = RarityCell.apply(body, GOLD, 14, if paid then 0.4 else 0, 3)
	local icon = self:_image(body, "Icon", "", CELL / 2, 47, 74, 3)
	local star = self:_image(body, "ShinyStar", ShinySprites.Star, CELL - 22, 24, 40, 4)
	local shade = make("Frame", {
		Name = "Shade",
		BackgroundColor3 = BLACK,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z + 5,
	}, body)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, shade)
	local amount = self:Text(body, "Amount", 30, 0, CELL - 19, CELL, { Text = "" }, 3)
	local lock = self:_image(body, "Lock", SharedSprites.Ability.Locked, 20, 20, 28, 8)
	local tick = self:_image(body, "Tick", BagSprites.EquippedCheck, CELL / 2, CELL / 2, 60, 8)
	local ready = make("Frame", { -- outside the rim, so it shows on every rarity
		Name = "Ready",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(-3, -3),
		Size = UDim2.new(1, 6, 1, 6),
		ZIndex = Z + 6,
	}, body)
	make("UICorner", { CornerRadius = UDim.new(0, 17) }, ready)
	Chrome.stroke(ready, GREEN, 3)
	local name = self:Text(card, "Name", 18, 2, y + CELL + 16, CARD_W - 4, { Text = "" }, 2)
	Parts.interact(body)
	local level, state = 1, ""
	body.Activated:Connect(function()
		if state == "Ready" then
			self._on.claim()
		else
			self._on.say(level, paid)
		end
	end)
	return function(n: number)
		level = n
		state = PassLogic.cell(self._state.Pass, n, paid)
		local chip = PassLogic.chip(self._state.Levels[n][if paid then "Paid" else "Free"])
		local _, colour, palette = RewardCell.Look(chip)
		look.P = palette or RarityCell.palette(colour)
		look.Fill.Color = RarityCell.stripes(look.P.Fill[1], look.P.Fill[2], look.Phase)
		look.Rim.Color = RarityCell.stripes(look.P.Rim[1], look.P.Rim[2], look.Phase)
		Parts.image(icon, RewardCell.Art(chip))
		icon.ScaleType = Enum.ScaleType.Fit
		star.Visible = chip.Kind == "ShinyDie"
		local claimed = state == "Claimed"
		shade.BackgroundTransparency = if state == "Ready" then 1 elseif claimed then 0.45 else 0.66
		lock.Visible, tick.Visible, ready.Visible = state == "Locked" or state == "Ahead", claimed, state == "Ready"
		amount.Visible = not claimed
		amount.Text = chip.Text
		Parts.fit(amount, CELL - 12, 30, 14)
		name.Text = if state == "Ready" then "CLAIM" else PassLogic.name(chip.Line, self._on.item)
		name.TextColor3 = if state == "Ready" then GREEN else rgb(214, 226, 250)
		Parts.fit(name, CARD_W - 8, if state == "Ready" then 22 else 18, 11)
	end
end

function View:_row(root)
	local scroll = make("ScrollingFrame", {
		Name = "Levels",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(SCROLL_X, CARD_Y - 4), -- 4: the rims
		Size = UDim2.fromOffset(SCROLL_W, CARD_H + 24),
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 7,
		ScrollBarImageColor3 = rgb(150, 200, 255),
		HorizontalScrollBarInset = Enum.ScrollBarInset.None,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		CanvasSize = UDim2.fromOffset(0, 0),
		ZIndex = self._z + 1,
	}, root)
	self._scroll, self._columns = scroll, {}
	for i = 1, COLUMNS do
		local card, label, paint = self:_face(scroll, "Card" .. i, 0, 4, CARD_W)
		self._columns[i] = {
			Frame = card,
			Label = label,
			Paint = paint,
			Free = self:_cell(card, FREE_Y, false),
			Paid = self:_cell(card, PAID_Y, true),
		}
	end
	local wide = 0 -- CanvasPosition counts real px: the same cards stay in view while the window grows (its opening pop, a resize)
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local now = scroll.AbsoluteSize.X
		if wide > 0 and now > 0 then
			scroll.CanvasPosition *= now / wide
		end
		wide = if now > 0 then now else wide
	end)
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		self:_slide(false)
	end)
end

function View:_hero(root)
	local Z, d = self._z, Display.Dice[PRIZE]
	local colour = Display.RarityColor[d.Rarity]
	local x = HERO_X - HERO_W / 2
	self:Text(root, "PrizeLevel", 24, x, 4, HERO_W, { Text = "LEVEL 50 REWARD", TextColor3 = GOLD }, 3)
	self:Text(root, "PrizeName", 54, x, 44, HERO_W, { Text = d.Name }, 4)
	local pill = make("Frame", {
		Name = "PrizeRarity",
		BackgroundColor3 = colour,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(HERO_X, 92),
		Size = UDim2.fromOffset(146, 34),
		ZIndex = Z + 6,
	}, root)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
	Chrome.stroke(pill, colour:Lerp(WHITE, 0.55), 2)
	self:Text(pill, "Label", 24, 0, 17, 146, { Text = d.Rarity }, 3)
	local at = { X = HERO_X, Y = 272, Edge = 108 }
	self:Glow(root, at).ImageColor3 = colour
	local world = self:Viewport()
	local view = world.Parent -- stands over the basin instead of the stage: the same camera, only narrower
	view.Position, view.Size = UDim2.fromOffset(HERO_X - 160, Scene.TOP), UDim2.fromOffset(320, view.Size.Y.Offset)
	self._die = Showcase.new(world, Scene.Spot({ X = Scene.STAGE.W / 2, Y = at.Y }), at.Edge / 100, 0)
	self._die.set(PRIZE)
end

-- Puts the pool under the visible part of the row. all = every card again (a new state), else only those that changed level.
function View:_slide(all: boolean)
	local state = self._state
	if state == nil then
		return
	end
	local scale = self._scroll.AbsoluteSize.X / SCROLL_W -- CanvasPosition counts real px
	local first = math.floor(self._scroll.CanvasPosition.X / math.max(0.01, scale) / COL)
	local count, reached = #state.Levels, state.Pass.Level
	for n = first + 1, first + COLUMNS do
		local c = self._columns[n % COLUMNS + 1]
		c.Frame.Visible = n >= 1 and n <= count
		if c.Frame.Visible and (all or c.Level ~= n) then
			c.Level = n
			c.Frame.Position = UDim2.fromOffset((n - 1) * COL + 4, 4)
			c.Label.Text = "Lv. " .. n
			c.Paint(n == reached, n <= reached)
			c.Free(n)
			c.Paid(n)
		end
	end
end

function View:Render(state)
	if state == nil then
		if not self._loading then
			self._loading = self:Text(self._root, "Loading", 34, SCROLL_X, 270, SCROLL_W, { Text = "Loading..." }, 3)
		end
		return
	elseif self._loading then
		self._loading:Destroy()
		self._loading = nil
	end
	self._state = state
	local pass, robux = state.Pass, ShopSprites.Robux.Image
	self._level.Text = `<font size="30">Pass Lv.</font> {pass.Level}`
	self._xp.Text = string.gsub(state.XpText, "^[%d,]+", '<font color="#6EE4FF">%0</font>')
	self._ends.Text = string.gsub(state.Ends, "in (.+)$", 'in <font color="#8CF46E">%1</font>')
	self._fill.Size = UDim2.fromScale(math.clamp(pass.Into / state.Need, 0, 1), 1)
	self._lock.Visible = not pass.Premium
	self._scroll.CanvasSize = UDim2.fromOffset(#state.Levels * COL, 0)
	self:Paint(
		self._claim,
		state.Claimable > 0,
		"CLAIM ALL",
		if state.Claimable > 0 then `{state.Claimable} ready` else ""
	)
	self:Paint(
		self._premium,
		state.CanBuy or pass.Premium,
		if pass.Premium then "PREMIUM ACTIVE" else "GET PREMIUM",
		if pass.Premium then "" else tostring(state.PremiumPrice or "Soon"),
		if state.PremiumPrice and not pass.Premium then robux else nil
	)
	self:Paint(
		self._skip,
		state.CanSkip,
		`SKIP {state.SkipLevels} LEVELS`,
		tostring(state.SkipPrice or "Soon"),
		if state.SkipPrice then robux else nil
	)
	self:_slide(true)
end

-- Slides the row to the first level that waits, else to the current one, which then stands second.
function View:Focus()
	local state = self._state
	if state then
		local pass = state.Pass
		local at = math.min(pass.Level, pass.Free + 1, if pass.Premium then pass.Paid + 1 else pass.Level)
		local scale = self._scroll.AbsoluteSize.X / SCROLL_W
		self._scroll.CanvasPosition = Vector2.new(math.max(0, (at - 2) * COL * scale), 0)
		self:_slide(true)
	end
end

function View:SetActive(on: boolean)
	if self._beat then
		self._beat:Disconnect()
		self._beat = nil
	end
	self._die.props(on)
	if on then
		self._beat = RunService.Heartbeat:Connect(function()
			if SettingsLogic.get("reducedMotion") ~= true then
				self._die.pose(os.clock())
			end
		end)
	end
end

function View:Destroy()
	self:SetActive(false)
	for _, c in self._conns do
		c:Disconnect()
	end
	self._root:Destroy()
end

return View
