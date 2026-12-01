-- Quantity popup for Items: opened by SELL or USE, and by USE on a tablet (then with a die of the tablet's rarity to
-- copy). Pure view: it reports the pick through OnConfirm; the Bag sends BagAction.
-- QtyPopup.new(parent, z) -> popup :Open({ Title, Max, Confirm, Dice?, Empty? }) :OnConfirm(cb(qty, dieId?)) :Hide() :IsOpen()
-- parent is the Bag window (design px); the popup dims everything under it and a click outside closes it.

local Chrome = require(script.Parent.Chrome)
local Parts = require(script.Parent.Parts)
local UiKit = require(script.Parent.Parent.UiKit)
local BagLogic = require(script.Parent.BagLogic)

local make = UiKit.make
local PANEL_W, HEAD_H, PAD = 420, 64, 20
local STEP_H = 56
local DICE_H = 210
local CONFIRM_H = 60
local DIE_W, DIE_H, DIE_GAP = 124, 44, 8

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

	local close = Parts.button(panel, {
		Name = "Close",
		Style = "Red",
		Label = "X",
		TextSize = 26,
		Size = UDim2.fromOffset(52, 42),
	})
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -14, 0, 11)
	close.ZIndex = z + 4
	close.Label.ZIndex = z + 5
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
	self._minus = Parts.button(stepRow, { Name = "Minus", Style = "Purple", Label = "-", TextSize = 34, Size = UDim2.fromOffset(60, STEP_H) })
	self._minus.Position = UDim2.fromOffset(0, 0)
	self._value = Parts.text(stepRow, { Name = "Value", Text = "x1", TextSize = 32, Size = UDim2.fromOffset(120, STEP_H), Position = UDim2.fromOffset(70, 0) }, 2)
	self._plus = Parts.button(stepRow, { Name = "Plus", Style = "Purple", Label = "+", TextSize = 34, Size = UDim2.fromOffset(60, STEP_H) })
	self._plus.Position = UDim2.fromOffset(200, 0)
	self._maxBtn = Parts.button(stepRow, { Name = "Max", Style = "Purple", Label = "MAX", TextSize = 26, Size = UDim2.fromOffset(80, STEP_H) })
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

	-- Dice (tablets only): a scrolling grid of owned dice of the tablet's rarity.
	self._hint = Parts.text(panel, {
		Name = "Hint",
		Text = "",
		TextSize = 24,
		Size = UDim2.new(1, -2 * PAD, 0, 30),
		Position = UDim2.fromOffset(PAD, HEAD_H + STEP_H + 12),
		ZIndex = z + 2,
	}, 2)
	local dice = make("ScrollingFrame", {
		Name = "Dice",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(PAD, HEAD_H + STEP_H + 46),
		Size = UDim2.new(1, -2 * PAD, 0, DICE_H),
		Visible = false,
		ZIndex = z + 2,
	}, panel)
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(DIE_W, DIE_H),
		CellPadding = UDim2.fromOffset(DIE_GAP, DIE_GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, dice)
	self._dice = dice
	self._dieButtons = {}

	-- Confirm row.
	self._confirm = Parts.button(panel, { Name = "Confirm", Style = "Green", Label = "CONTINUE", TextSize = 30, Size = UDim2.fromOffset(220, CONFIRM_H) })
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
		Parts.setButton(b, { Style = if id == self._die then "Green" else "Grey" })
	end
end

function QtyPopup:_setQty(n: number)
	self._qty = math.clamp(math.floor(n), 1, self._cap)
	self:_refresh()
end

-- opts: { Title, Max, Confirm, Dice = { {Id, Name} }? (tablets: pick one), Empty? (text when no dice) }
function QtyPopup:Open(opts)
	self._open = true
	self._cap = math.max(1, opts.Max or 1)
	self._qty, self._die = 1, nil
	self._title.Text = opts.Title or ""
	Parts.setButton(self._confirm, { Label = opts.Confirm or "CONTINUE" })
	local hasDice = opts.Dice ~= nil
	self._dice.Visible = hasDice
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
			local b = Parts.button(self._dice, { Name = "Die" .. i, Style = "Grey", Label = d.Name, TextSize = 24, Size = UDim2.fromOffset(DIE_W, DIE_H) })
			b.LayoutOrder = i
			b.Activated:Connect(function()
				self._die = d.Id
				self:_refresh()
			end)
			self._dieButtons[d.Id] = b
		end
	end
	local h = HEAD_H + STEP_H + 12 + (if hasDice then 34 + DICE_H + 12 else 0) + CONFIRM_H + PAD
	self._panel.Size = UDim2.fromOffset(PANEL_W, h)
	self._confirm.Position = UDim2.new(0.5, -110, 1, -(CONFIRM_H + PAD))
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
