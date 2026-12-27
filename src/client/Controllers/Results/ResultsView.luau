-- Results window view: the shared menu window (Shell) over a dim, three bands and the buttons. Draws a ResultsLogic view-model;
-- owns no rule, number or remote.
--   Header   Summary (every Solo / Co-op mode): crest, outcome, mode and map. 1v1: both players' cards.
--   Stats    strips: wave, time, enemies (Summary) or DR change, total, time (1v1).
--   Rewards  one cell per reward (RewardCell), popping in one at a time; more than six scroll sideways.
--   Buttons  small: CLAIM DAILY while it waits, else the paid 2x Rewards / Restore DR; then NEXT STAGE after a won stage or the coach's
--            step after a lost one, and CONTINUE on the right (the X does the same).
-- ResultsView.new(parent, { hud, onContinue, onRestore, onNext }) -> :Render(v, animate) :Show() :Hide() :Skip() :Destroy()

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Parts = require(script.Parent.Parent.Bag.Parts)
local PlayLogic = require(script.Parent.Parent.Play.PlayLogic)
local ResultsLogic = require(script.Parent.ResultsLogic)
local RewardCell = require(script.Parent.Parent.RewardCell)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local Shell = require(script.Parent.Parent.Bag.Shell)
local ShopSprites = require(script.Parent.Parent.Shop.ShopSprites)
local Sprites = require(script.Parent.ResultsSprites)
local UiKit = require(script.Parent.Parent.UiKit)
local UiSounds = require(script.Parent.Parent.UiSounds)

local make = UiKit.make

local W, H = 1000, 592 -- the window; its content box is CW x CH
local CW, CH = W - 44, H - 54
local HEAD_Y, HEAD_H = 8, 96
local STAT_Y, STAT_H, GAP = 118, 92, 14
local REW_Y, REW_H = 224, 224
local BTN_Y, BTN_H, BTN_W = 462, 72, 470
local PAID_W, PAID_H = 240, 56 -- the paid button is smaller than the free ones
local CELL, CELL_GAP, CELL_Y, GLOW = 140, 14, 60, 16 -- GLOW: a cell's light reaches this far past it
local Z_ROOT = 300 -- above the lobby HUD (its top item is Z 200 + children) and menus; the toast is at Z 400+
local Z = Z_ROOT + 3 -- the content
local COUNT_TIME = 0.9
local BAND_AT, POP_AT, POP_EVERY = 0.07, 0.4, 0.16 -- seconds: between bands, to the first reward, between rewards

local WHITE = Color3.new(1, 1, 1)
local DIM = Color3.fromRGB(190, 190, 205)
local GOLD = Color3.fromRGB(255, 199, 46)
local GREEN = Color3.fromRGB(130, 235, 110)
local RED = Color3.fromRGB(255, 92, 84)
local STAR_ON, STAR_OFF = Color3.fromRGB(255, 208, 64), Color3.fromRGB(58, 62, 88)
local STARS_W = 400 -- the stars and their line, right of the outcome
local LOSS = ColorSequence.new(Color3.fromRGB(255, 78, 70), Color3.fromRGB(150, 16, 44)) -- the window's frame after a loss
local LEFT, RIGHT, CENTRE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local CELL_KIND = { Coins = "Coin", Gems = "Gem", Xp = "Xp" }

local ResultsView = {}
ResultsView.__index = ResultsView

function ResultsView.new(
	parent: GuiObject,
	handlers: {
		hud: any,
		onContinue: () -> (),
		onRestore: () -> (),
		onNext: () -> (),
		onFriend: () -> (),
		onCoach: () -> (),
		onDaily: () -> (),
	}
)
	local self = setmetatable({ _handlers = handlers, _token = 0, _counts = {}, _pops = {}, _bands = {} }, ResultsView)
	local dim = make("TextButton", {
		Name = "ResultsDim",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Position = UDim2.fromOffset(-3000, -3000), -- the whole screen, top bar included
		Size = UDim2.fromOffset(9000, 9000),
		Selectable = false,
		Visible = false,
		ZIndex = Z_ROOT - 1,
	}, parent)
	local function skip()
		self:Skip()
	end
	dim.Activated:Connect(skip) -- swallows input behind the window; a tap only skips the entrance motion
	self._dim = dim
	self._look = {
		fit = function()
			local insets = handlers.hud:GetBagInsets()
			insets.leftReal = 0 -- the dim covers the HUD: phones may use the whole width
			return insets
		end,
		name = "Results",
		free = true,
		tight = true,
		window = { W = W, H = H },
		banner = { text = "SUMMARY" },
		z = Z_ROOT,
	}
	self.Shell = Shell.new(parent, self._look)
	self.Shell:OnClose(function()
		self:Skip()
		dim.Visible = false
		handlers.onContinue()
	end)
	local slot = self.Shell.Slots.Content
	make("TextButton", {
		Name = "SkipHit",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z - 1,
	}, slot).Activated:Connect(skip)
	return self
end

-- Drawing helpers ------------------------------------------------------------------------------------------

local function text(
	parent,
	str: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	props,
	stroke: number?
)
	props = props or {}
	props.Text = str
	props.Position, props.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	props.TextXAlignment = props.TextXAlignment or LEFT
	props.TextTruncate = props.TextTruncate or Enum.TextTruncate.None
	props.TextSize =
		Parts.fitSize(str, w * 0.97, size, if props.TextTruncate == Enum.TextTruncate.AtEnd then 24 else 14)
	return Parts.text(parent, props, stroke)
end

local function art(parent, sprite, cx: number, cy: number, h: number)
	return make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = sprite.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(h * sprite.Size.X / sprite.Size.Y, h),
		ZIndex = parent.ZIndex + 1,
	}, parent)
end

-- A panel / strip that pops in with its band. Centre-anchored, so it grows from its middle.
function ResultsView:_box(draw, name: string, x: number, y: number, w: number, h: number)
	local f = draw(self._body, {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x + w / 2, y + h / 2),
		Size = UDim2.fromOffset(w, h),
		ZIndex = Z + 1,
	})
	table.insert(self._bands, make("UIScale", { Name = "Pop" }, f))
	return f
end

function ResultsView:_count(label, final: string, from: number, to: number, fmt: (number) -> string)
	table.insert(self._counts, { label = label, final = final, from = from, to = to, fmt = fmt })
end

-- "1,450" counts up from 0; other strings stay as they are.
function ResultsView:_countUp(label, final: string)
	if string.match(final, "^[%d,]+$") then
		self:_count(label, final, 0, tonumber((string.gsub(final, ",", ""))) or 0, ResultsLogic.commas)
	end
end

-- Header ---------------------------------------------------------------------------------------------------

function ResultsView:_outcome(v)
	local box = self:_box(Chrome.panel, "Outcome", 0, HEAD_Y, CW, HEAD_H)
	local tone = if v.Stinger == "Victory" then GREEN elseif v.Failed then RED else WHITE
	art(box, if v.Stinger == "Victory" then Sprites.TrophyGold else Sprites.CrestShieldDie, 74, HEAD_H / 2, 80)
	local right = if v.Stars then STARS_W else 0
	text(box, v.Headline, 146, 8, CW - 170 - right, 50, 46, { Name = "Headline", TextColor3 = tone }, 3)
	text(box, v.Place, 146, 56, CW - 170 - right, 30, 24, { Name = "Place", TextColor3 = DIM })
	if v.Stars then
		for i = 1, 3 do -- the middle one stands larger, as on the stage's node in the Play menu
			local star = art(box, Sprites.Star, CW - 20 - STARS_W / 2 + (i - 2) * 66, 34, if i == 2 then 66 else 54)
			star.Name = `Star{i}`
			star.ImageColor3 = if PlayLogic.hasStar(v.Stars.Best, i) then STAR_ON else STAR_OFF
			table.insert(self._pops, { scale = make("UIScale", { Name = "Pop" }, star) })
		end
		text(box, v.Stars.Line, CW - 20 - STARS_W, 66, STARS_W, 26, 19, {
			Name = "StarLine",
			TextXAlignment = CENTRE,
			TextColor3 = GOLD,
		})
	end
end

local function avatar(parent, who)
	local frame = make("Frame", {
		Name = "Avatar",
		BackgroundColor3 = Chrome.FieldFill,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(76, 76),
		ZIndex = parent.ZIndex + 1,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, frame)
	if not who.UserId or who.Silhouette then -- a bot, or a player whose id did not arrive
		text(frame, "?", 0, 0, 76, 76, 48, { TextXAlignment = CENTRE, TextColor3 = DIM })
		return
	end
	local image = make("ImageLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = frame.ZIndex + 1,
	}, frame)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, image)
	task.spawn(function()
		local ok, content = pcall(
			Players.GetUserThumbnailAsync,
			Players,
			who.UserId,
			Enum.ThumbnailType.HeadShot,
			Enum.ThumbnailSize.Size150x150
		)
		if ok then
			image.Image = content
		end
	end)
end

function ResultsView:_player(name: string, x: number, w: number, who)
	local box = self:_box(Chrome.panel, name, x, HEAD_Y, w, HEAD_H)
	avatar(box, who)
	local tagW = if who.Winner then 120 else 0
	local label = text(box, who.Name or "Player", 102, 12, w - 116 - tagW, 40, 32, {
		Name = "PlayerName",
		AutoLocalize = false, -- names are never translated
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, 3)
	if who.DRText then
		art(box, Sprites.Trophy, 118, 70, 30)
		text(box, who.DRText, 142, 54, w - 156, 32, 26, { Name = "DR", TextColor3 = GOLD })
	end
	if who.Winner then
		box.UIStroke.Color = GOLD
		art(box, Sprites.Crown, w - 66, 32, 38)
		text(box, "WINNER", w - 126, 54, 120, 30, 24, { TextXAlignment = CENTRE, TextColor3 = GOLD })
	end
end

function ResultsView:_players(v)
	local w, mine = (CW - 76) / 2, table.clone(v.Self)
	mine.DRText = v.Duel.DRText
	self:_player("You", 0, w, mine)
	text(self._body, "VS", w, HEAD_Y, 76, HEAD_H, 40, { TextXAlignment = CENTRE, ZIndex = Z + 1 }, 3)
	self:_player("Opponent", w + 76, w, v.Opponent)
end

-- Stats ----------------------------------------------------------------------------------------------------

function ResultsView:_stats(v)
	local cells, d = {}, v.Duel
	local function add(name: string, value: string?, sprite, colour: Color3?)
		if value then
			table.insert(cells, { name, value, sprite, colour })
		end
	end
	if d then
		local tone = if d.DeltaKind == "Gain" then GREEN elseif d.DeltaKind == "Loss" then RED else WHITE
		add("DR Earned", if d.NoDR then "No DR" else d.DeltaText, Sprites.Trophy, tone)
		add("Total DR", d.DRText, Sprites.Trophy, GOLD)
	else
		if v.BossLeft then
			add("Boss Health Left", v.BossLeft, Sprites.ShieldCube)
		else
			add("Wave Reached", v.Wave, Sprites.ShieldCube)
		end
	end
	add(if d then "Match Time" else "Run Time", v.RunTime, Sprites.Stopwatch)
	if not d then
		add("Enemies Defeated", v.Kills, Sprites.Skull)
	end
	local w = (CW - (#cells - 1) * GAP) / math.max(1, #cells)
	for i, cell in cells do
		local box = self:_box(Chrome.strip, cell[1], (i - 1) * (w + GAP), STAT_Y, w, STAT_H)
		art(box, cell[3], 52, STAT_H / 2, 58)
		text(box, cell[1], 96, 10, w - 110, 28, 22, { Name = "Label", TextColor3 = DIM })
		local value = text(box, cell[2], 96, 36, w - 110, 48, 42, { Name = "Value", TextColor3 = cell[4] }, 3)
		if cell[1] == "Total DR" then
			self:_count(value, cell[2], d.TotalFrom, d.TotalTo, function(n)
				return `{ResultsLogic.commas(n)} DR`
			end)
		else
			self:_countUp(value, cell[2])
		end
	end
end

-- Rewards --------------------------------------------------------------------------------------------------

function ResultsView:_rewards(v)
	local box = self:_box(Chrome.panel, "Rewards", 0, REW_Y, CW, REW_H)
	text(box, "Rewards", 20, 8, 300, 36, 28)
	local advice = v.Coach and v.Coach.Text or v.Friend
	local note = advice or v.BonusLine or (v.Duel and v.Duel.InfoLine) or v.Tomorrow
	if note then
		text(box, note, 330, 10, CW - 350, 32, 22, {
			Name = "Note",
			TextXAlignment = RIGHT,
			TextColor3 = if v.BonusLine or advice then GREEN elseif v.Tomorrow then GOLD else DIM,
		})
	end
	local n = #v.Tiles
	if n == 0 then
		text(box, "No rewards this time", 0, CELL_Y, CW, CELL, 30, { TextXAlignment = CENTRE, TextColor3 = DIM })
		return
	end
	local total = n * CELL + (n - 1) * CELL_GAP
	local host, x0, y0, scroll = box, (CW - total) / 2, CELL_Y, nil
	if total > CW - 2 * GLOW then -- the glow needs room inside the scroller too, or its edge is cut
		scroll = make("ScrollingFrame", {
			Name = "Scroll",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(4, CELL_Y - GLOW),
			Size = UDim2.fromOffset(CW - 8, CELL + 2 * GLOW),
			CanvasSize = UDim2.fromOffset(total + 2 * GLOW, 0),
			ScrollingDirection = Enum.ScrollingDirection.X,
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = Chrome.Light,
			ZIndex = Z + 2,
		}, box)
		host, x0, y0 = scroll, GLOW, GLOW
	end
	for i, t in v.Tiles do
		local x = x0 + (i - 1) * (CELL + CELL_GAP)
		local holder = make("Frame", {
			Name = `Reward{i}`,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x + CELL / 2, y0 + CELL / 2),
			Size = UDim2.fromOffset(CELL, CELL),
			ZIndex = Z + 3,
		}, host)
		local drop = t.Kind == "Drop"
		local _, amount = RewardCell.Build(holder, {
			Kind = if not drop then CELL_KIND[t.Kind] elseif t.Cell then t.Cell elseif t.Item then "Item" else "Die",
			Id = t.DieId or t.ArtKey,
			Rarity = t.Rarity,
			Text = if drop then `x{t.Count}` else t.Text,
			Label = if drop and t.Cell ~= "TraitCrystal" and t.Cell ~= "RaidToken" then t.Name else nil,
		}, 0, 0, CELL, Z + 3, i, true)
		if not drop then
			self:_countUp(amount, t.Text)
		end
		table.insert(self._pops, {
			scale = make("UIScale", { Name = "Pop" }, holder),
			scroll = scroll,
			reveal = x + CELL + GLOW - (CW - 8), -- the scroller follows the cell that just landed
		})
	end
end

-- Buttons --------------------------------------------------------------------------------------------------

function ResultsView:_buttons(v)
	local function button(o, x: number, w: number, h: number, size: number, cb: () -> ())
		o.Size, o.TextSize = UDim2.fromOffset(w, h), size
		local btn = Parts.button(self._body, o)
		btn.Position = UDim2.fromOffset(x, BTN_Y + (BTN_H - h) / 2)
		btn.Activated:Connect(cb)
		return btn
	end
	-- Left to right: CLAIM DAILY or paid (small) | NEXT STAGE or, after a Solo loss, the coach's step or BRING A FRIEND (yellow) | CONTINUE
	-- (green), centred as one row.
	local paid = if v.Daily or v.Restore then PAID_W + GAP else 0
	local second = v.Next or v.Coach or v.Friend
	local wide = if second then math.min(BTN_W, (CW - paid - GAP) / 2) else BTN_W
	local x = (CW - paid - wide - (if second then wide + GAP else 0)) / 2
	if v.Daily then
		local size = Parts.fitSize("CLAIM DAILY", PAID_W - 24, 26, 14)
		button(
			{ Name = "Daily", Style = "Blue", Label = "CLAIM DAILY" },
			x,
			PAID_W,
			PAID_H,
			size,
			self._handlers.onDaily
		)
		x += paid
	elseif v.Restore then
		local btn = button(
			{ Name = "Restore", Style = "Purple", Label = v.Restore.Text },
			x,
			PAID_W,
			PAID_H,
			Parts.fitSize(v.Restore.Text, PAID_W - 100, 22, 14),
			self._handlers.onRestore
		)
		local z = { ZIndex = btn.Label.ZIndex } -- the price sits right of the words, on its own
		btn.Label.Size = UDim2.new(1, -88, 1, -8)
		text(btn, tostring(v.Restore.Price), PAID_W - 50, 0, 42, PAID_H, 22, z, 3)
		art(btn, ShopSprites.Robux, PAID_W - 66, PAID_H / 2, 26).ZIndex = z.ZIndex
		x += paid
	end
	if v.Next then
		local label = if v.Next.Stage == 1 then "NEXT WORLD" else "NEXT STAGE"
		button({ Name = "Next", Style = "Yellow", Label = label }, x, wide, BTN_H, 36, self._handlers.onNext)
		x += wide + GAP
	elseif second then
		local str = if v.Coach then v.Coach.Button else "BRING A FRIEND"
		local cb = if v.Coach then self._handlers.onCoach else self._handlers.onFriend
		local size = Parts.fitSize(str, wide - 40, 36, 20)
		button(
			{ Name = if v.Coach then "Coach" else "Friend", Style = "Yellow", Label = str },
			x,
			wide,
			BTN_H,
			size,
			cb
		)
		x += wide + GAP
	end
	button({ Name = "Continue", Style = "Green", Label = "CONTINUE" }, x, wide, BTN_H, 36, function()
		self.Shell:Close()
	end)
end

-- Render ---------------------------------------------------------------------------------------------------

function ResultsView:Render(v, animate: boolean)
	animate = animate or self._animating == true -- a refresh replays a running entrance instead of cutting it off
	self:Skip()
	table.clear(self._counts)
	table.clear(self._pops)
	table.clear(self._bands)
	if self._body then
		self._body:Destroy()
	end
	self._body = make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(CW, CH),
		ZIndex = Z,
	}, self.Shell.Slots.Content)
	-- The frame turns red after a loss (the ribbon reads snakeColors every frame, the rim and glow are set here).
	local lost = v.Failed == true
	self._look.snakeColors = if lost then LOSS else nil
	for _, layer in { "Rim", "Glow" } do
		self.Shell.Window[layer].UIGradient.Color = if lost then LOSS else Chrome.Snake
	end
	if v.Duel then
		self:_players(v)
	else
		self:_outcome(v)
	end
	self:_stats(v)
	self:_rewards(v)
	self:_buttons(v)
	self.Shell:SetTitle(v.Title) -- also refits: rims and small text get their phone minimums
	if animate and not SettingsLogic.get("reducedMotion") then
		self:_animate()
	end
end

-- Ends the entrance: everything at its final size and number.
function ResultsView:Skip()
	self._token += 1
	self._animating = false
	for _, scale in self._bands do
		scale.Scale = 1
	end
	for _, c in self._counts do
		c.label.Text = c.final
	end
	for _, p in self._pops do
		p.scale.Scale = 1
	end
end

function ResultsView:_animate()
	local token = self._token
	self._animating = true
	local function pop(scale, from: number, seconds: number, delay: number, landed: (() -> ())?)
		scale.Scale = from
		task.delay(delay, function()
			if self._token ~= token then
				return
			end
			if landed then
				landed()
			end
			local info = TweenInfo.new(seconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			local tw = TweenService:Create(scale, info, { Scale = 1 })
			tw:Play()
			while tw.PlaybackState ~= Enum.PlaybackState.Completed do
				if self._token ~= token then -- skipped: the tween must not write over the final size
					tw:Cancel()
					scale.Scale = 1
					return
				end
				task.wait()
			end
		end)
	end
	for i, scale in self._bands do
		pop(scale, 0.8, 0.26, BAND_AT * (i - 1))
	end
	for i, p in self._pops do
		pop(p.scale, 0, 0.28, POP_AT + POP_EVERY * (i - 1), function()
			UiSounds.Pop()
			if p.scroll then
				p.scroll.CanvasPosition = Vector2.new(math.max(0, p.reveal), 0)
			end
		end)
	end
	local total = math.max(COUNT_TIME, POP_AT + POP_EVERY * #self._pops + 0.3)
	task.spawn(function()
		local t0 = os.clock()
		while self._token == token and os.clock() - t0 < total do
			local e = 1 - (1 - math.min((os.clock() - t0) / COUNT_TIME, 1)) ^ 3
			for _, c in self._counts do
				c.label.Text = c.fmt(math.floor(c.from + (c.to - c.from) * e + 0.5))
			end
			task.wait()
		end
		if self._token == token then
			self:Skip()
		end
	end)
end

function ResultsView:Show()
	self._dim.Visible = true
	self.Shell:Open()
end

function ResultsView:Hide()
	self.Shell:Close()
end

function ResultsView:Destroy()
	self._token += 1
	self.Shell:Destroy()
	self._dim:Destroy()
end

return ResultsView
