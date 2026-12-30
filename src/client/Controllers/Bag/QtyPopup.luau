-- Quantity window for Items: opened by SELL or USE, and by USE on a shard (then with a die of the shard's rarity to copy). Right: the panel of
-- the Items menu (art, name, amount, green button), for a shard with the picked die and its copies; left: the dice. Without dice the panel
-- stands in the middle. Pure view: it reports the pick through OnConfirm; the Bag sends BagAction.
-- QtyPopup.new(shell) -> :Open({ Title, Max, Confirm, Icon, Rarity, Dice?, Empty? }) :OnConfirm(cb(qty, dieId?)) :Hide() :IsOpen()
-- Dice = { {Id, Name, Icon, Level, Trait?, Copies, Cost?} }, Cost = copies to the next level (nil at the cap). Its own window (Shell:Sub): it
-- replaces the Bag window while open.

local Chrome = require(script.Parent.Chrome)
local Parts = require(script.Parent.Parts)
local UiKit = require(script.Parent.Parent.UiKit)
local BagLogic = require(script.Parent.BagLogic)
local RewardCell = require(script.Parent.Parent.RewardCell)

local make = UiKit.make
local W, H = 1068, 582 -- the window's content box
local PANEL_W, GAP, PAD = 366, 14, 18
local COLS, CELL, FOOT, CGAP = 4, 144, 28, 16
local Z = 26
local WHITE, SOFT, GREEN = Color3.new(1, 1, 1), Color3.fromRGB(178, 184, 208), Color3.fromRGB(150, 236, 120)

local QtyPopup = {}
QtyPopup.__index = QtyPopup

function QtyPopup.new(shell)
	local self = setmetatable({}, QtyPopup)
	self._onConfirm = nil
	self._cap, self._qty, self._die, self._opts, self._cells = 1, 1, nil, {}, {}
	self._window = shell:Sub("Quantity", "Select Dice")
	local body = make(
		"Frame",
		{ Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromOffset(W, H), ZIndex = Z }, -- fixed size: scales with the window
		self._window.Slots.Content
	)

	local frame = Chrome.panel(body, {
		Name = "GridFrame",
		Size = UDim2.fromOffset(W - PANEL_W - GAP, H),
		ZIndex = Z,
	})
	frame:SetAttribute("GuideTarget", "GuideTabletPick") -- the Guidebook outlines the dice area
	self._frame = frame
	self._scroll = make("ScrollingFrame", {
		Name = "Dice",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 4),
		Size = UDim2.new(1, -8, 1, -8),
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z + 1,
	}, frame)
	Chrome.scrollBar(self._scroll)
	self._empty = Parts.text(
		frame,
		{ Name = "Empty", Text = "", TextSize = 24, TextColor3 = SOFT, Size = UDim2.fromScale(1, 1), ZIndex = Z + 2 },
		2
	)

	local panel = Chrome.panel(body, { Name = "Pick", Size = UDim2.fromOffset(PANEL_W, H), ZIndex = Z })
	self._panel = panel
	local inner = PANEL_W - 2 * PAD
	local function line(name: string, y: number, h: number, size: number, color: Color3): TextLabel
		return Parts.text(panel, {
			Name = name,
			TextSize = size,
			TextColor3 = color,
			Position = UDim2.fromOffset(PAD, y),
			Size = UDim2.fromOffset(inner, h),
			ZIndex = Z + 3,
		}, 2)
	end
	local function picture(name: string, size: number, z: number): ImageLabel
		return make("ImageLabel", {
			Name = name,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(PANEL_W / 2, 112),
			Size = UDim2.fromOffset(size, size),
			ZIndex = z,
		}, panel)
	end
	self._glow, self._art = picture("Glow", 230, Z + 1), picture("Art", 156, Z + 2)
	self._name = line("DieName", 204, 44, 38, WHITE)
	self._sub = line("Sub", 248, 28, 22, SOFT)
	self._track, self._fill = Chrome.track(panel, {
		Name = "Copies",
		Position = UDim2.fromOffset(PAD + 4, 292),
		Size = UDim2.fromOffset(inner - 8, 30),
		ZIndex = Z + 1,
	}, Color3.fromRGB(96, 214, 80))
	self._copies =
		Parts.text(self._track, { Name = "Text", TextSize = 20, Size = UDim2.fromScale(1, 1), ZIndex = Z + 4 }, 2)

	-- [-] [x n] [+] [MAX] over the green button
	local function step(name: string, label: string, x: number, w: number, change: () -> number)
		local b = Parts.button(panel, {
			Name = name,
			Style = "Purple",
			Label = label,
			TextSize = if w > 60 then 24 else 34,
			Size = UDim2.fromOffset(w, 58),
		})
		b.Position = UDim2.fromOffset(x, H - PAD - 72 - 12 - 58)
		b.Activated:Connect(function()
			self:_setQty(change())
		end)
		return b
	end
	self._minus = step("Minus", "-", PAD, 60, function()
		return self._qty - 1
	end)
	self._plus = step("Plus", "+", PAD + inner - 60 - 8 - 84, 60, function()
		return self._qty + 1
	end)
	self._maxBtn = step("Max", "MAX", PAD + inner - 84, 84, function()
		return self._cap
	end)
	self._value = line("Value", H - PAD - 72 - 12 - 58, 58, 34, WHITE)
	self._value.Position += UDim2.fromOffset(60, 0)
	self._value.Size = UDim2.fromOffset(inner - 60 - 60 - 8 - 84, 58)
	self._confirm = Parts.button(panel, {
		Name = "Confirm",
		Style = "Green",
		Label = "CONFIRM",
		TextSize = 34,
		Size = UDim2.fromOffset(inner, 72), -- real offsets: the label fit reads them
	})
	self._confirm.Position = UDim2.fromOffset(PAD, H - PAD - 72)
	self._confirm:SetAttribute("GuideTarget", "GuideConfirm") -- the Guidebook points here once a die is picked (GuideReady)
	self._confirm.Activated:Connect(function()
		if not self:_ready() then
			return
		end
		local cb, qty, die = self._onConfirm, self._qty, self._die and self._die.Id
		self:Hide()
		if cb then
			cb(qty, die)
		end
	end)
	return self
end

-- The die cells (the list is small: at most the player's dice of one rarity): the reward square, the copies toward the next level below it.
function QtyPopup:_setDice(items)
	for _, c in self._cells do
		c:Destroy()
	end
	table.clear(self._cells)
	local side = (W - PANEL_W - GAP - 8 - COLS * CELL - (COLS - 1) * CGAP) / 2
	local rowH = CELL + FOOT + CGAP
	for i, d in items do
		local holder = make("TextButton", {
			Name = "Die_" .. d.Id,
			Text = "",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(
				side + (i - 1) % COLS * (CELL + CGAP) + CELL / 2,
				20 + (i - 1) // COLS * rowH + (CELL + FOOT) / 2
			),
			Size = UDim2.fromOffset(CELL, CELL + FOOT),
			ZIndex = Z + 1,
		}, self._scroll)
		local chip = { Kind = "Die", Id = d.Id, Text = `Lv. {d.Level}`, Label = d.Name, Trait = d.Trait }
		RewardCell.Build(holder, chip, 0, 0, CELL, Z + 2, i)
		local enough = d.Cost ~= nil and d.Copies >= d.Cost
		Parts.text(holder, {
			Name = "Foot",
			Text = if d.Cost then `{BagLogic.formatCount(d.Copies)} / {d.Cost}` else "MAX LEVEL",
			TextSize = 20,
			TextColor3 = if enough then GREEN else SOFT,
			Position = UDim2.fromOffset(0, CELL + 4),
			Size = UDim2.fromOffset(CELL, FOOT - 4),
			ZIndex = Z + 3,
		}, 2)
		local rim = make("Frame", {
			Name = "SelRim",
			BackgroundTransparency = 1,
			Visible = false,
			Position = UDim2.fromOffset(-3, -3),
			Size = UDim2.fromOffset(CELL + 6, CELL + 6),
			ZIndex = Z + 11,
		}, holder)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, rim)
		make("UIStroke", { Color = WHITE, Thickness = 5 }, rim)
		Parts.interact(holder)
		holder.Activated:Connect(function()
			self._die = d
			for id, cell in self._cells do
				cell.SelRim.Visible = id == d.Id
			end
			self:_refresh()
		end)
		self._cells[d.Id] = holder
	end
	self._scroll.CanvasSize = UDim2.fromOffset(0, math.ceil(#items / COLS) * rowH + 24)
	self._scroll.CanvasPosition = Vector2.zero
end

function QtyPopup:_ready(): boolean
	return self._opts.Dice == nil or self._die ~= nil
end

function QtyPopup:_refresh()
	local o, d, ready = self._opts, self._die, self:_ready()
	local own = BagLogic.formatCount(self._cap)
	Parts.image(self._art, if d then d.Icon else o.Icon)
	self._name.Text = if d then d.Name else o.Title
	self._name.TextSize = Parts.fitSize(self._name.Text, PANEL_W - 2 * PAD, 38, 20)
	self._sub.Text = if d
		then `Level {d.Level}   \u{2022}   {own} shards`
		elseif o.Dice then `You own {own}. Pick a die to copy.`
		else `You own {own}`
	self._sub.TextSize = Parts.fitSize(self._sub.Text, PANEL_W - 2 * PAD, 22, 14)
	self._track.Visible = d ~= nil
	if d then
		local after = d.Copies + self._qty
		self._copies.Text = `Copies {BagLogic.formatCount(d.Copies)} \u{2192} {BagLogic.formatCount(after)}`
			.. (if d.Cost then ` / {d.Cost}` else "")
		self._fill.Size = UDim2.fromScale(if d.Cost then math.min(1, after / d.Cost) else 1, 1)
	end
	self._value.Text = "x" .. BagLogic.formatCount(self._qty)
	Parts.setButton(self._minus, { Enabled = ready and self._qty > 1 })
	Parts.setButton(self._plus, { Enabled = ready and self._qty < self._cap })
	Parts.setButton(self._maxBtn, { Enabled = ready and self._qty < self._cap })
	local label = if o.Dice then (if self._qty == 1 then "GET 1 COPY" else `GET {self._qty} COPIES`) else o.Confirm
	Parts.setButton(self._confirm, { Label = label, Enabled = ready })
	self._confirm:SetAttribute("GuideReady", ready)
end

function QtyPopup:_setQty(n: number)
	self._qty = math.clamp(math.floor(n), 1, self._cap)
	self:_refresh()
end

function QtyPopup:Open(opts)
	self._opts, self._die = opts, nil
	self._cap = math.max(1, opts.Max or 1)
	local dice = opts.Dice
	self._window:SetTitle(if dice then "Select Dice" else opts.Title)
	self._frame.Visible = dice ~= nil
	self._panel.Position = UDim2.fromOffset(if dice then W - PANEL_W else (W - PANEL_W) / 2, 0)
	Parts.skin(self._glow, "Glow" .. opts.Rarity)
	self:_setDice(dice or {})
	self._empty.Text = if dice and #dice == 0 then opts.Empty else ""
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
