-- Quantity window for Items: opened by SELL or USE, and by USE on a shard (then with a die of the shard's rarity to
-- copy; shown with the Bag's own Dice-tab cells). Pure view: it reports the pick through OnConfirm; the Bag sends BagAction.
-- QtyPopup.new(shell) -> :Open({ Title, Max, Confirm, Rarity?, Dice?, Empty? }) :OnConfirm(cb(qty, dieId?)) :Hide() :IsOpen()
-- Dice = { {Id, Name, Icon?, Tint?, Level?} }. Its own window (Shell:Sub): it replaces the Bag window while open.

local Chrome = require(script.Parent.Chrome)
local Parts = require(script.Parent.Parts)
local UiKit = require(script.Parent.Parent.UiKit)
local BagLogic = require(script.Parent.BagLogic)
local RewardCell = require(script.Parent.Parent.RewardCell)

local make = UiKit.make
local W, H = 1068, 582 -- the window's content box
local GRID_PAD, CELL, CGAP = 10, 110, 16
local STEP_W, STEP_H = 272, 60 -- [-] 56, x n 64, [+] 56, MAX 72, 8 px gaps
local CONFIRM_W, CONFIRM_H = 280, 68
local Z = 22 -- the shell's Content slot

local QtyPopup = {}
QtyPopup.__index = QtyPopup

function QtyPopup.new(shell)
	local self = setmetatable({}, QtyPopup)
	self._onConfirm = nil
	self._cap, self._qty, self._die, self._hasDice = 1, 1, nil, false
	self._window = shell:Sub("Quantity", "Select Dice")
	local z = Z
	local body = make(
		"Frame",
		{ Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromOffset(W, H), ZIndex = z }, -- fixed size: scales with the window
		self._window.Slots.Content
	)

	-- Dice (shards only): hint, then the Bag's own framed grid of cells (same cards, glow, selection rim, styled scrollbar).
	self._hint = Parts.text(
		body,
		{
			Name = "Hint",
			Text = "Pick the die to copy",
			TextSize = 22,
			TextColor3 = Color3.fromRGB(175, 175, 185),
			Size = UDim2.fromOffset(W, 30),
			ZIndex = z + 4,
		},
		2
	)
	self._frame = Chrome.panel(body, { Name = "GridFrame", ZIndex = z + 4, Visible = false })
	self._frame:SetAttribute("GuideTarget", "GuideTabletPick") -- the Guidebook outlines the dice area
	local slot = make("Frame", { Name = "Slot", BackgroundTransparency = 1, ZIndex = z + 5 }, self._frame)
	self._slot = slot
	-- The Trait Reroll picker's cells: square RewardCells with the die's name, a white rim on the pick, the Bag's styled scrollbar.
	local scroll = make("ScrollingFrame", {
		Name = "Dice",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = z + 5,
	}, slot)
	Chrome.scrollBar(scroll)
	self._scroll, self._cells, self._z = scroll, {}, z
	self._empty = Parts.text(
		slot,
		{ Name = "Empty", Text = "", TextSize = 20, Visible = false, Size = UDim2.fromScale(1, 1), ZIndex = z + 6 },
		2
	)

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
	self._confirm:SetAttribute("GuideTarget", "GuideConfirm") -- the Guidebook points here once a die is picked (GuideReady)
	self._confirm:SetAttribute("TextMax", 42) -- the label fits the button up to this size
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

-- Rebuilds the die cells (the lists are small: at most the player's dice of one rarity) and clears the pick.
function QtyPopup:_setDice(items, emptyText: string)
	for _, c in self._cells do
		c:Destroy()
	end
	table.clear(self._cells)
	local z, cols = self._z, self._cols or 1
	local slotW = self._slot.Size.X.Offset -- design px, set by _layout; the right 14 px hold the scrollbar
	local sideGap = math.max(8, math.floor((slotW - 14 - (cols * CELL + (cols - 1) * CGAP)) / 2))
	for i, d in items do
		local x = ((i - 1) % cols) * (CELL + CGAP) + sideGap
		local y = math.floor((i - 1) / cols) * (CELL + CGAP) + 14
		local holder = make("Frame", {
			Name = "Die_" .. d.Id,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(CELL, CELL),
			ZIndex = z + 6,
		}, self._scroll)
		RewardCell.Build(
			holder,
			{ Kind = "Die", Id = d.Id, Text = `Lv. {d.Level or 1}`, Label = d.Name, Trait = d.Trait },
			0,
			0,
			CELL,
			z + 6,
			i
		)
		local hit = make(
			"TextButton",
			{ Name = "Hit", BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = z + 12 },
			holder
		)
		local id = d.Id
		hit.Activated:Connect(function()
			self._die = id
			for cid, h in self._cells do
				local rim = h:FindFirstChild("SelRim")
				if rim then
					rim:Destroy()
				end
				if cid == id then
					local sel = make(
						"Frame",
						{
							Name = "SelRim",
							BackgroundTransparency = 1,
							Position = UDim2.fromOffset(-9, -9),
							Size = UDim2.fromOffset(CELL + 16, CELL + 16),
							ZIndex = z + 11,
						},
						h
					)
					make("UICorner", { CornerRadius = UDim.new(0, 10) }, sel)
					make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 5 }, sel)
				end
			end
			self:_refresh()
		end)
		self._cells[d.Id] = holder
	end
	self._scroll.CanvasSize = UDim2.fromOffset(0, math.ceil(#items / cols) * (CELL + CGAP) + 14)
	self._scroll.CanvasPosition = Vector2.zero
	self._empty.Text, self._empty.Visible = emptyText, #items == 0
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
	self._confirm:SetAttribute("GuideReady", self:_ready())
end

function QtyPopup:_setQty(n: number)
	self._qty = math.clamp(math.floor(n), 1, self._cap)
	self:_refresh()
end

-- Places everything for this open: die cells above the quantity row and CONFIRM, or just those two, centred.
function QtyPopup:_layout()
	local dice = self._hasDice
	self._hint.Visible, self._frame.Visible = dice, dice
	local confirmY = if dice then H - CONFIRM_H else 320
	local stepY = if dice then confirmY - STEP_H - 10 else 220
	if dice then
		local fh = stepY - 10 - 36
		self._frame.Position, self._frame.Size = UDim2.fromOffset(0, 36), UDim2.fromOffset(W, fh)
		self._slot.Position, self._slot.Size = UDim2.fromOffset(GRID_PAD, 2), UDim2.fromOffset(W - 2 * GRID_PAD, fh - 6)
		self._cols = math.floor((W - 2 * GRID_PAD - 14 + CGAP) / (CELL + CGAP))
	end
	self._step.Position, self._step.Size = UDim2.fromOffset((W - STEP_W) / 2, stepY), UDim2.fromOffset(STEP_W, STEP_H)
	self._minus.Size, self._minus.Position = UDim2.fromOffset(56, STEP_H), UDim2.fromOffset(0, 0)
	self._value.Size, self._value.Position = UDim2.fromOffset(64, STEP_H), UDim2.fromOffset(64, 0)
	self._plus.Size, self._plus.Position = UDim2.fromOffset(56, STEP_H), UDim2.fromOffset(136, 0)
	self._maxBtn.Size, self._maxBtn.Position = UDim2.fromOffset(72, STEP_H), UDim2.fromOffset(200, 0)
	self._confirmRow.Position = UDim2.fromOffset((W - CONFIRM_W) / 2, confirmY)
	self._confirmRow.Size = UDim2.fromOffset(CONFIRM_W, CONFIRM_H)
	self._confirm.Size = UDim2.fromOffset(CONFIRM_W, CONFIRM_H) -- real offsets: the label fit reads them
end

-- opts: { Title, Max, Confirm, Rarity? (rarity of the die cells), Dice = { {Id, Name, Icon?, Tint?, Level?} }? (shards: pick one), Empty? }
function QtyPopup:Open(opts)
	self._cap = math.max(1, opts.Max or 1)
	self._qty, self._die = 1, nil
	self._hasDice = opts.Dice ~= nil
	local n = if opts.Dice then #opts.Dice else 0
	self._window:SetTitle(if self._hasDice then "Select Dice" else (opts.Title or ""))
	self:_layout() -- before the cells, so the grid builds once at its final size
	if opts.Dice then
		local rarity = opts.Rarity or "Common"
		local items = table.create(n)
		for i, d in opts.Dice do
			items[i] = {
				Id = d.Id,
				Name = d.Name,
				Icon = d.Icon,
				Tint = d.Tint,
				Rarity = rarity,
				Level = d.Level,
				Trait = d.Trait,
			}
		end
		self:_setDice(items, opts.Empty or "You own no dice of that rarity")
	end
	Parts.setButton(self._confirm, { Label = opts.Confirm or "CONTINUE" })
	self:_setQty(1)
	self._window:Open()
end

function QtyPopup:OnConfirm(cb)
	self._onConfirm = cb
end

function QtyPopup:Hide()
	self._window:Close()
end

function QtyPopup:IsOpen(): boolean
	return self._window:IsOpen()
end

return QtyPopup
