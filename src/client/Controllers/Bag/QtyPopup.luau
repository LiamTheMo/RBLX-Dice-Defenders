-- Quantity popup for Items: opened by SELL or USE, and by USE on a tablet (then with a die of the tablet's rarity to
-- copy; shown as icon tiles). Pure view: it reports the pick through OnConfirm; the Bag sends BagAction.
-- QtyPopup.new(parent, z) -> popup :Open({ Title, Max, Confirm, Dice?, Empty? }) :OnConfirm(cb(qty, dieId?)) :Hide() :IsOpen()
-- parent is the Bag window (design px); the popup dims everything under it and a click outside closes it.

local Chrome = require(script.Parent.Chrome)
local Parts = require(script.Parent.Parts)
local UiKit = require(script.Parent.Parent.UiKit)
local Shared = require(script.Parent.Parent.SharedSprites)
local BagLogic = require(script.Parent.BagLogic)

local make = UiKit.make
local PANEL_W, HEAD_H, PAD = 450, 64, 20
local STEP_H = 56
local DICE_H = 250
local CONFIRM_H = 60
local DIE_W, DIE_H, DIE_GAP = 116, 140, 10

local QtyPopup = {}
QtyPopup.__index = QtyPopup

function QtyPopup.new(parent: GuiObject, z: number)
	local self = setmetatable({}, QtyPopup)
	self._open, self._onConfirm = false, nil
	self._cap, self._qty, self._die = 1, 1, nil

	local backdrop = make("TextButton", {
		Name = "QtyBackdrop",
		Text = "",
		AutoButtonColor = false,
		Active = true,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = z,
	}, parent)
	backdrop.Activated:Connect(function()
		self:Hide()
	end)
	self._backdrop = backdrop

	local panel = Chrome.panel(backdrop, {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(PANEL_W, 300),
		ZIndex = z + 1,
		Radius = 18,
	})
	self._panel = panel
	local sink = make("TextButton", { -- a click on the panel itself must not reach the backdrop
		Name = "Sink",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 1,
	}, panel)
	sink.Active = true

	self._title = Parts.text(panel, {
		Name = "Title",
		Text = "",
		TextSize = 34,
		Size = UDim2.new(1, -90, 0, 50),
		Position = UDim2.fromOffset(PAD, 8),
		ZIndex = z + 3,
	}, 3)
	self._title.TextXAlignment = Enum.TextXAlignment.Left

	-- Close X: the Bag's own close art (normal / hover / pressed), a square.
	local close = make("ImageButton", {
		Name = "Close",
		BackgroundTransparency = 1,
		Image = Shared.Close.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 9),
		Size = UDim2.fromOffset(46, 46),
		ZIndex = z + 4,
	}, panel)
	Parts.interact(close, function(state)
		close.Image = Shared[if state == "Pressed"
			then "ClosePressed"
			elseif state == "Hover" then "CloseHover"
			else "Close"].Image
	end)
	close.Activated:Connect(function()
		self:Hide()
	end)

	-- Quantity row: [-] [x n] [+] [MAX], centred under the title.
	local stepRow = make("Frame", {
		Name = "Step",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(PAD, HEAD_H),
		Size = UDim2.new(1, -2 * PAD, 0, STEP_H),
		ZIndex = z + 2,
	}, panel)
	self._stepRow = stepRow
	self._minus = Parts.button(
		stepRow,
		{ Name = "Minus", Style = "Purple", Label = "-", TextSize = 34, Size = UDim2.fromOffset(60, STEP_H) }
	)
	self._minus.Position = UDim2.fromOffset(0, 0)
	self._value = Parts.text(stepRow, {
		Name = "Value",
		Text = "x1",
		TextSize = 32,
		Size = UDim2.fromOffset(120, STEP_H),
		Position = UDim2.fromOffset(70, 0),
	}, 2)
	self._plus = Parts.button(
		stepRow,
		{ Name = "Plus", Style = "Purple", Label = "+", TextSize = 34, Size = UDim2.fromOffset(60, STEP_H) }
	)
	self._plus.Position = UDim2.fromOffset(200, 0)
	self._maxBtn = Parts.button(
		stepRow,
		{ Name = "Max", Style = "Purple", Label = "MAX", TextSize = 26, Size = UDim2.fromOffset(80, STEP_H) }
	)
	self._maxBtn.Position = UDim2.fromOffset(280, 0)
	self._minus.ZIndex, self._plus.ZIndex, self._maxBtn.ZIndex = z + 3, z + 3, z + 3
	self._minus.Activated:Connect(function()
		self:_setQty(self._qty - 1)
	end)
	self._plus.Activated:Connect(function()
		self:_setQty(self._qty + 1)
	end)
	self._maxBtn.Activated:Connect(function()
		self:_setQty(self._cap)
	end)

	-- Dice (tablets only): a framed box holding the hint and a scrolling grid of owned dice of the tablet's rarity.
	self._frame = Chrome.panel(panel, {
		Name = "DiceFrame",
		BackgroundColor3 = Color3.fromRGB(21, 21, 24),
		NoGradient = true,
		Radius = 14,
		Rim = 3,
		Position = UDim2.fromOffset(PAD, HEAD_H),
		Size = UDim2.new(1, -2 * PAD, 0, 100),
		Visible = false,
		ZIndex = z + 1,
	})
	self._hint = Parts.text(panel, {
		Name = "Hint",
		Text = "",
		TextSize = 24,
		Size = UDim2.new(1, -2 * PAD, 0, 30),
		Position = UDim2.fromOffset(PAD, HEAD_H + 3), -- inside the frame's top rim
		ZIndex = z + 2,
	}, 2)
	local dice = make("ScrollingFrame", {
		Name = "Dice",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(PAD + 6, HEAD_H + 34),
		Size = UDim2.new(1, -2 * PAD - 12, 0, DICE_H),
		Visible = false,
		ZIndex = z + 2,
	}, panel)
	Chrome.scrollBar(dice)
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(DIE_W, DIE_H),
		CellPadding = UDim2.fromOffset(DIE_GAP, DIE_GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, dice)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 20),
	}, dice) -- room for the rims, which a scroller clips; the right 20 px hold the scrollbar so it never covers a tile
	self._dice = dice
	self._dieButtons = {}
	self._z = z
	self._tone = Parts.Tone.Common

	-- Confirm row.
	self._confirm = Parts.button(
		panel,
		{ Name = "Confirm", Style = "Green", Label = "CONFIRM", TextSize = 30, Size = UDim2.fromOffset(220, CONFIRM_H) }
	)
	self._confirm.ZIndex = z + 3
	self._confirm.Label.ZIndex = z + 4
	self._confirm.Activated:Connect(function()
		if not self:_ready() then
			return
		end
		local cb, qty, die = self._onConfirm, self._qty, self._die
		self:Hide()
		if cb then
			cb(qty, die)
		end
	end)

	return self
end

function QtyPopup:_ready(): boolean
	return self._qty >= 1 and (self._dice.Visible == false or self._die ~= nil)
end

function QtyPopup:_refresh()
	self._value.Text = "x" .. BagLogic.formatCount(self._qty)
	Parts.setButton(self._minus, { Enabled = self._qty > 1 })
	Parts.setButton(self._plus, { Enabled = self._qty < self._cap })
	Parts.setButton(self._maxBtn, { Enabled = self._qty < self._cap })
	local ok = self:_ready()
	Parts.setButton(self._confirm, { Enabled = ok })
	for id, b in self._dieButtons do
		local on = id == self._die -- selected: the Bag's gold rim; otherwise the rarity-tinted rim
		b.UIStroke.Color = if on then Color3.fromRGB(252, 205, 10) else self._tone:Lerp(Color3.new(1, 1, 1), 0.15)
		b.UIStroke.Thickness = if on then 5 else 3
	end
end

function QtyPopup:_setQty(n: number)
	self._qty = math.clamp(math.floor(n), 1, self._cap)
	self:_refresh()
end

-- opts: { Title, Max, Confirm, Rarity? (tints the die tiles), Dice = { {Id, Name} }? (tablets: pick one), Empty? (text when no dice) }
function QtyPopup:Open(opts)
	self._open = true
	self._tone = Parts.Tone[opts.Rarity or ""] or Parts.Tone.Common
	self._cap = math.max(1, opts.Max or 1)
	self._qty, self._die = 1, nil
	self._title.Text = opts.Title or ""
	Parts.setButton(self._confirm, { Label = opts.Confirm or "CONTINUE" })
	local hasDice = opts.Dice ~= nil
	self._dice.Visible = hasDice
	self._frame.Visible = hasDice
	self._hint.Visible = hasDice
	self._hint.Text = if hasDice then "Pick the die to copy" else ""
	if hasDice then
		if #opts.Dice == 0 then
			self._hint.Text = opts.Empty or "You own no dice of that rarity"
		end
		for _, b in self._dieButtons do
			b:Destroy()
		end
		table.clear(self._dieButtons)
		for i, d in opts.Dice do
			local b = make("TextButton", {
				Name = "Die" .. i,
				Text = "",
				AutoButtonColor = false,
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				LayoutOrder = i,
				ZIndex = self._z + 3,
			}, self._dice)
			make("UICorner", { CornerRadius = UDim.new(0, 14) }, b)
			local base = self._tone:Lerp(Color3.new(0, 0, 0), 0.7) -- Bag cell face: dark rarity tint, light top to darker bottom
			make("UIGradient", {
				Color = ColorSequence.new(base:Lerp(Color3.new(1, 1, 1), 0.06), base:Lerp(Color3.new(0, 0, 0), 0.25)),
				Rotation = 90,
			}, b)
			Chrome.stroke(b, self._tone:Lerp(Color3.new(1, 1, 1), 0.15), 3) -- Border mode: a plain UIStroke on a button strokes its text
			make("ImageLabel", {
				Name = "Icon",
				BackgroundTransparency = 1,
				Image = d.Icon or "",
				ImageColor3 = d.Tint or Color3.new(1, 1, 1),
				ScaleType = Enum.ScaleType.Fit,
				Position = UDim2.fromOffset(12, 8),
				Size = UDim2.fromOffset(DIE_W - 24, 76),
				ZIndex = self._z + 4,
			}, b)
			Parts.text(b, {
				Name = "Name",
				Text = d.Name,
				TextSize = 20,
				Position = UDim2.fromOffset(0, 86),
				Size = UDim2.new(1, 0, 0, 24),
				ZIndex = self._z + 5,
			}, 2)
			local pill = Parts.Pill(
				b,
				opts.Rarity or "Common",
				string.upper(opts.Rarity or "Common"),
				{ Name = "Rarity", H = 22, TextSize = 14, W = DIE_W - 24 }
			)
			pill.AnchorPoint = Vector2.new(0.5, 0)
			pill.Position = UDim2.new(0.5, 0, 0, 112)
			b.Activated:Connect(function()
				self._die = d.Id
				self:_refresh()
			end)
			self._dieButtons[d.Id] = b
		end
	end
	-- top to bottom: [hint + dice], quantity row, confirm
	local rows = if hasDice then math.max(1, math.ceil(#opts.Dice / 3)) else 0 -- 3 tiles per row
	local diceH = math.min(DICE_H, rows * (DIE_H + DIE_GAP) + 8)
	self._dice.Size = UDim2.new(1, -2 * PAD - 12, 0, diceH)
	self._frame.Size = UDim2.new(1, -2 * PAD, 0, 34 + diceH + 8)
	local stepY = HEAD_H + (if hasDice then 34 + diceH + 18 else 8)
	self._stepRow.Position = UDim2.fromOffset(PAD, stepY)
	self._confirm.Position = UDim2.new(0.5, -110, 0, stepY + STEP_H + 14)
	self._panel.Size = UDim2.fromOffset(PANEL_W, stepY + STEP_H + 14 + CONFIRM_H + PAD)
	self._backdrop.Visible = true
	self:_setQty(1)
end

function QtyPopup:OnConfirm(cb)
	self._onConfirm = cb
end

function QtyPopup:Hide()
	self._open = false
	self._backdrop.Visible = false
end

function QtyPopup:IsOpen(): boolean
	return self._open
end

return QtyPopup
