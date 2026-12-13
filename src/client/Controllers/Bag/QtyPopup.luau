-- Quantity popup for Items: opened by SELL or USE, and by USE on a tablet (then with a die of the tablet's rarity to
-- copy; shown with the Bag's own Dice-tab cells). Pure view: it reports the pick through OnConfirm; the Bag sends BagAction.
-- QtyPopup.new(parent, z) -> popup :Open({ Title, Max, Confirm, Rarity?, Dice?, Empty? }) :OnConfirm(cb(qty, dieId?)) :Hide() :IsOpen()
-- Dice = { {Id, Name, Icon?, Tint?, Level?} }. parent is the Bag window (design px); the popup dims everything under it and a
-- click outside closes it. Chrome: the Bag window's (rim, yellow title ribbon, red diamond X); dice: a Parts.Grid instance.

local Chrome = require(script.Parent.Chrome)
local Parts = require(script.Parent.Parts)
local UiKit = require(script.Parent.Parent.UiKit)
local Shared = require(script.Parent.Parent.SharedSprites)
local BagLogic = require(script.Parent.BagLogic)

local make = UiKit.make
local PANEL_W, SIDE, GAP, GRID_PAD = 480, 22, 10, 10
local STEP_W = 272 -- [-] 56, x n 64, [+] 56, MAX 72, 8 px gaps
local YELLOW = Color3.fromRGB(255, 214, 40)

local QtyPopup = {}
QtyPopup.__index = QtyPopup

function QtyPopup.new(parent: GuiObject, z: number)
	local self = setmetatable({}, QtyPopup)
	self._parent = parent
	self._open, self._onConfirm = false, nil
	self._cap, self._qty, self._die, self._hasDice = 1, 1, nil, false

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

	-- Window chrome (the Bag's): outline, gold snake rim, dark gradient body.
	local win = make("Frame", {
		Name = "Panel",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(PANEL_W, 300),
		ZIndex = z + 1,
	}, backdrop)
	Chrome.window(win, z + 1)
	self._panel = win
	local sink = make("TextButton", { -- a click on the panel itself must not reach the backdrop
		Name = "Sink",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 2,
	}, win)
	sink.Active = true
	local body =
		make("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 3 }, win)
	self._body = body

	-- Title ribbon: the Bag's banner art, orange to yellow, the title on it.
	local ribbon = make("ImageLabel", {
		Name = "Ribbon",
		BackgroundTransparency = 1,
		Image = Shared.Banner.Image,
		ScaleType = Enum.ScaleType.Stretch,
		AnchorPoint = Vector2.new(0, 0.5),
		ZIndex = z + 20,
	}, win)
	make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 160, 40), YELLOW) }, ribbon)
	self._ribbon = ribbon
	self._titleBox = make(
		"Frame",
		{ Name = "Banner", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), ZIndex = z + 21 },
		win
	)
	self._title = Parts.text(self._titleBox, {
		Name = "Text",
		Text = "",
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 1),
	}, 4)
	self._title.UIStroke.Color = Color3.fromRGB(120, 54, 0)
	self._title.UIStroke.Transparency = 0.35

	-- Close X: the Bag window's own art (normal / hover / pressed) with a hit box of at least 44 real px.
	local close = make("ImageButton", {
		Name = "Close",
		BackgroundTransparency = 1,
		Image = Shared.CloseX.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(64, 64),
		ZIndex = z + 22,
	}, win)
	Parts.interact(close, function(state)
		close.Image = Shared[if state == "Pressed"
			then "CloseXPressed"
			elseif state == "Hover" then "CloseXHover"
			else "CloseX"].Image
	end)
	local hit = make("TextButton", {
		Name = "Hit",
		BackgroundTransparency = 1,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(64, 64),
		ZIndex = z + 23,
		Selectable = false,
	}, close)
	UiKit.wire(hit, function(state)
		close:SetAttribute("DebugState", if state == "Normal" then nil else state)
	end)
	hit.Activated:Connect(function()
		self:Hide()
	end)
	close.Activated:Connect(function()
		self:Hide()
	end)
	self._close, self._hit = close, hit

	-- Dice (tablets only): hint, then the Bag's own framed grid of cells (same cards, glow, selection rim, styled scrollbar).
	self._hint = Parts.text(body, { Name = "Hint", Text = "Pick the die to copy", TextSize = 22 }, 2)
	self._frame = Chrome.panel(body, { Name = "GridFrame", ZIndex = z + 4, Visible = false })
	local slot = make("Frame", { Name = "Slot", BackgroundTransparency = 1, ZIndex = z + 5 }, self._frame)
	self._slot = slot
	self._grid = Parts.Grid(slot)
	self._grid:SetKind("Dice")
	self._grid:OnSelect(function(item)
		self._die = item.Id
		self._grid:SetSelected(item.Id)
		self:_refresh()
	end)

	-- Quantity row: [-] [x n] [+] [MAX]; buttons are the Items menu's (purple secondary, green primary).
	local step = make("Frame", { Name = "Step", BackgroundTransparency = 1, ZIndex = z + 4 }, body)
	self._step = step
	self._minus = Parts.button(step, { Name = "Minus", Style = "Purple", Label = "-", TextSize = 34 })
	self._value = Parts.text(step, { Name = "Value", Text = "x1", TextSize = 32 }, 2)
	self._plus = Parts.button(step, { Name = "Plus", Style = "Purple", Label = "+", TextSize = 34 })
	self._maxBtn = Parts.button(step, { Name = "Max", Style = "Purple", Label = "MAX", TextSize = 26 })
	self._minus.Activated:Connect(function()
		self:_setQty(self._qty - 1)
	end)
	self._plus.Activated:Connect(function()
		self:_setQty(self._qty + 1)
	end)
	self._maxBtn.Activated:Connect(function()
		self:_setQty(self._cap)
	end)

	local cframe = make("Frame", { Name = "ConfirmRow", BackgroundTransparency = 1, ZIndex = z + 4 }, body)
	self._confirmRow = cframe
	self._confirm = Parts.button(cframe, { Name = "Confirm", Style = "Green", Label = "CONFIRM", TextSize = 30 })
	self._confirm.Size = UDim2.fromScale(1, 1)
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
	return self._qty >= 1 and (not self._hasDice or self._die ~= nil)
end

function QtyPopup:_refresh()
	self._value.Text = "x" .. BagLogic.formatCount(self._qty)
	Parts.setButton(self._minus, { Enabled = self._qty > 1 })
	Parts.setButton(self._plus, { Enabled = self._qty < self._cap })
	Parts.setButton(self._maxBtn, { Enabled = self._qty < self._cap })
	Parts.setButton(self._confirm, { Enabled = self:_ready() })
end

function QtyPopup:_setQty(n: number)
	self._qty = math.clamp(math.floor(n), 1, self._cap)
	self:_refresh()
end

-- Sizes and places everything for this open (design px; k = real px per design px, for the 44 px touch minimum).
function QtyPopup:_layout(nDice: number)
	local parent = self._parent
	local k = if parent.Size.X.Offset > 0 then parent.AbsoluteSize.X / parent.Size.X.Offset else 1
	if k <= 0 then
		k = 1
	end
	local minD = math.ceil(44 / k)
	local availH = parent.Size.Y.Offset - 36 -- the ribbon overhangs the panel top
	local compact = parent.Size.Y.Offset < 600 -- the Bag's phone tier (the full window is 666 tall)
	local W = math.min(PANEL_W, parent.Size.X.Offset - 16)
	local Wf = W - 2 * SIDE
	local top, bot = if compact then 38 else 44, if compact then 14 else 20
	local stepH = math.max(50, minD)
	local oneRow = self._hasDice and availH < 440 -- phones: quantity and CONFIRM share one row to leave room for the cells
	local showHint = self._hasDice and nDice > 0 and not oneRow

	-- title ribbon (the Bag shell's proportions)
	local rw = math.min(W - 40, if compact then 260 else 340)
	local rh = math.floor(rw * 112 / 844)
	local rx, ry = -math.floor(W * 0.045), -math.floor(W * 0.008)
	self._ribbon.Position, self._ribbon.Size = UDim2.fromOffset(rx, ry), UDim2.fromOffset(rw, rh)
	local avail = math.floor(rw * 0.62)
	local ts = Parts.fitSize(self._title.Text, avail, math.floor(rh * 0.77), 14)
	self._titleBox.Position = UDim2.fromOffset(rx + math.floor(rw * 0.11), ry)
	self._titleBox.Size = UDim2.fromOffset(avail, math.ceil(ts * 1.25))
	self._title.TextSize = ts
	self._title.UIStroke.Thickness = math.max(2, math.floor(ts * 0.07))
	self._close.Position = UDim2.fromOffset(W - 6, 6)
	self._hit.Size = UDim2.fromOffset(math.max(64, minD), math.max(64, minD))

	local y = top
	self._hint.Visible = showHint
	if showHint then
		self._hint.Position, self._hint.Size = UDim2.fromOffset(SIDE, y), UDim2.fromOffset(Wf, 26)
		y += 28
	end
	self._frame.Visible = self._hasDice
	if self._hasDice then
		-- same column maths as Parts.Grid (Dice kind) to size the frame to its rows
		local inner = Wf - 2 * GRID_PAD - 13 - 14
		local gx = if compact then 10 else 18
		local cols = if compact then 3 else math.clamp(math.floor((inner + gx) / (96 + gx)), 1, 5)
		local cardW = math.min(139, math.floor((inner - (cols - 1) * gx) / cols))
		local pitch = cardW + gx
		local rows = math.max(1, math.ceil(nDice / cols))
		local want = 6 + 19 + rows * pitch - gx + 15
		local fixed = y + GAP + (if oneRow then 0 else stepH + GAP) + stepH + bot
		local fh = math.floor(math.clamp(want, 100, math.max(100, math.min(3 * pitch + 40, availH - fixed))))
		self._frame.Position, self._frame.Size = UDim2.fromOffset(SIDE, y), UDim2.fromOffset(Wf, fh)
		self._slot.Position, self._slot.Size =
			UDim2.fromOffset(GRID_PAD, 2), UDim2.fromOffset(Wf - 2 * GRID_PAD, fh - 6)
		self._slot:SetAttribute("Compact", compact)
		y += fh + GAP
	end

	local stepX = if oneRow then SIDE else math.floor((W - STEP_W) / 2)
	self._step.Position, self._step.Size = UDim2.fromOffset(stepX, y), UDim2.fromOffset(STEP_W, stepH)
	self._minus.Size, self._minus.Position = UDim2.fromOffset(56, stepH), UDim2.fromOffset(0, 0)
	self._value.Size, self._value.Position = UDim2.fromOffset(64, stepH), UDim2.fromOffset(64, 0)
	self._plus.Size, self._plus.Position = UDim2.fromOffset(56, stepH), UDim2.fromOffset(136, 0)
	self._maxBtn.Size, self._maxBtn.Position = UDim2.fromOffset(72, stepH), UDim2.fromOffset(200, 0)
	local cH = math.max(56, minD)
	if oneRow then
		self._confirmRow.Position = UDim2.fromOffset(SIDE + STEP_W + 12, y)
		self._confirmRow.Size = UDim2.fromOffset(Wf - STEP_W - 12, stepH)
		y += stepH
	else
		y += stepH + GAP
		self._confirmRow.Position = UDim2.fromOffset(math.floor((W - 220) / 2), y)
		self._confirmRow.Size = UDim2.fromOffset(220, cH)
		y += cH
	end
	self._confirm.Size = UDim2.fromScale(1, 1)
	self._panel.Size = UDim2.fromOffset(W, y + bot)
end

-- opts: { Title, Max, Confirm, Rarity? (rarity of the die cells), Dice = { {Id, Name, Icon?, Tint?, Level?} }? (tablets: pick one), Empty? }
function QtyPopup:Open(opts)
	self._open = true
	self._cap = math.max(1, opts.Max or 1)
	self._qty, self._die = 1, nil
	self._title.Text = string.gsub(string.lower(opts.Title or ""), "%f[%a]%a", string.upper) -- Title Case, as the Bag banner
	self._hasDice = opts.Dice ~= nil
	local n = if opts.Dice then #opts.Dice else 0
	self._backdrop.Visible = true -- visible first: the layout reads the parent's real scale
	self:_layout(n) -- before the cells, so the grid builds once at its final size
	if opts.Dice then
		local rarity = opts.Rarity or "Common"
		local items = table.create(n)
		for i, d in opts.Dice do
			items[i] = { Id = d.Id, Name = d.Name, Icon = d.Icon, Tint = d.Tint, Rarity = rarity, Level = d.Level, Trait = d.Trait }
		end
		self._grid:SetEmptyText(opts.Empty or "You own no dice of that rarity")
		self._grid:SetSelected(nil)
		self._grid:SetItems(items)
		self._grid:ResetScroll()
	end
	Parts.setButton(self._confirm, { Label = opts.Confirm or "CONTINUE" })
	self:_setQty(1)
end

function QtyPopup:OnConfirm(cb)
	self._onConfirm = cb
end

function QtyPopup:Hide()
	self._open = false
	self._backdrop.Visible = false
	self._close:SetAttribute("DebugState", nil) -- a hidden Hit may miss MouseLeave: never reopen stuck in Hover / Pressed
end

function QtyPopup:IsOpen(): boolean
	return self._open
end

return QtyPopup
