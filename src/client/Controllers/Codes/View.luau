-- Codes view (mockup Assets/UI/codes menu/mockup_tickets.png): the field for secret codes with REDEEM on top, then the tickets: every
-- public code with its rewards and CLAIM (the best one as a big ticket), and below them the claimed ones, dimmed.
-- Visual only: the controller owns focus, sanitising, the button state machine and the keyboard lift.
-- View.new(slot) -> .Box (TextBox) .Button (ImageButton) .Hit (its >= 44 real px TextButton) :SetButton(mode)
-- :SetCodes(Meta.Codes) :OnClaim((code) -> ()) :SetFieldText(text?, tone?) :SetField(tone) :Destroy()
-- mode "Disabled" | "Ready" | "Waiting" | "Cooldown"; tone "Info" | "Error" | "Success"; field tone "Default" | "Error" | "Success".

local UiKit = require(script.Parent.Parent.UiKit)
local Parts = require(script.Parent.Parent.Bag.Parts)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local CodesLogic = require(script.Parent.CodesLogic)
local CodesSprites = require(script.Parent.CodesSprites)
local DailyLogic = require(script.Parent.Parent.Daily.DailyLogic)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Sprites = require(script.Parent.Parent.Sprites)

local make = UiKit.make

local W, H = 1068, 582 -- the shell's content box; the whole view scales with it
local Z = 22 -- the shell's Content slot
local MIN_HIT = 44 -- real px
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GOLD, GREEN, GREY = Color3.fromRGB(255, 206, 60), Color3.fromRGB(86, 220, 60), Color3.fromRGB(170, 166, 184)
local TONE = {
	Info = UiKit.WHITE,
	Error = Color3.fromRGB(255, 99, 99),
	Success = UiKit.GREEN,
	Warn = Color3.fromRGB(255, 214, 64),
}
local FIELD_RIM = Color3.fromRGB(112, 104, 134)
local FIELD_TONE = { Default = FIELD_RIM, Error = TONE.Error, Success = TONE.Success, Warn = TONE.Warn }
local TEXT_FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local BTN_W, FIELD_H = 236, 58
local FIELD_W = W - BTN_W - 12
local TEXT_X, TEXT_PAD, TEXT_SIZE, TEXT_MIN = 76, 14, 28, 18 -- the text starts after the ticket icon
local TOP = FIELD_H + 14
local LIST_W, GAP = W - 22, 12 -- the scrollbar runs right of the tickets
local BEST_H, CARD_W, CARD_H = 238, (LIST_W - GAP) / 2, 178
local CELL, CELL_GAP = 62, 7 -- one size for every reward cell

local View = {}
View.__index = View

-- Outlined text centred at (x, y) in a box `w` wide, shrunk to fit it; `left` = it starts at x instead.
local function text(
	parent,
	name: string,
	value: string,
	size: number,
	x: number,
	y: number,
	w: number,
	color: Color3?,
	left: boolean?
)
	return Parts.text(parent, {
		Name = name,
		Text = value,
		TextSize = Parts.fitSize(value, w, size, 12),
		TextColor3 = color or WHITE,
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(if left then 0 else 0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, size * 1.3),
		ZIndex = Z + 8,
	}, if size > 34 then 4 elseif size > 24 then 3 else 2)
end

function View.new(slot)
	local self = setmetatable({}, View)
	local conns = {}
	local root = make("Frame", {
		Name = "Codes",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		ZIndex = Z,
	}, slot)
	local scale = make("UIScale", {}, root)

	-- The TextBox spans the field (a tap anywhere focuses) and grows to >= 44 real px tall on phones.
	local field = Chrome.panel(root, {
		Name = "Field",
		Size = UDim2.fromOffset(FIELD_W, FIELD_H),
		BackgroundColor3 = Color3.fromRGB(24, 22, 32),
		NoGradient = true,
		Radius = 16,
		Rim = 3,
		ZIndex = Z + 1,
	})
	local fieldRim = field:FindFirstChildOfClass("UIStroke")
	fieldRim.Color = FIELD_RIM
	make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = Sprites.HudIcon.Codes,
		ImageColor3 = GOLD,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(40, FIELD_H / 2),
		Size = UDim2.fromOffset(44, 44),
		ZIndex = Z + 2,
	}, field)
	local function line(class: string, name: string, z: number)
		local label = make(class, {
			Name = name,
			BackgroundTransparency = 1,
			FontFace = TEXT_FONT,
			TextSize = TEXT_SIZE,
			TextColor3 = WHITE,
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(FIELD_W, FIELD_H),
			ZIndex = z,
		}, field)
		make("UIPadding", { PaddingLeft = UDim.new(0, TEXT_X), PaddingRight = UDim.new(0, TEXT_PAD) }, label)
		return label
	end
	local box = line("TextBox", "Box", Z + 2)
	box.ClearTextOnFocus, box.ClipsDescendants = false, true
	box.PlaceholderText, box.PlaceholderColor3 = "Enter a secret code...", Color3.fromRGB(150, 144, 168)
	box.TextTruncate = Enum.TextTruncate.AtEnd -- unfocused overflow; while typing the box follows the cursor instead
	local note = line("TextLabel", "Note", Z + 3) -- a result: covers the typed code until it is cleared (a timer, or the player typing again)
	note.Visible = false
	table.insert(
		conns,
		box.Focused:Connect(function()
			box.TextTruncate = Enum.TextTruncate.None
		end)
	)
	table.insert(
		conns,
		box.FocusLost:Connect(function()
			box.TextTruncate = Enum.TextTruncate.AtEnd
		end)
	)
	table.insert(
		conns,
		box:GetPropertyChangedSignal("Text"):Connect(function()
			box.TextSize = Parts.fitSize(box.Text, (FIELD_W - TEXT_X - TEXT_PAD) * 0.95, TEXT_SIZE, TEXT_MIN)
		end)
	)

	local button = Parts.button(root, {
		Name = "Redeem",
		Style = "Green",
		Label = "REDEEM",
		TextSize = 32,
		Size = UDim2.fromOffset(BTN_W, FIELD_H),
	})
	button.Position, button.ZIndex, button.Label.ZIndex = UDim2.fromOffset(W - BTN_W, 0), Z + 1, Z + 2
	local hit = make("TextButton", {
		Name = "Hit",
		BackgroundTransparency = 1,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(BTN_W, FIELD_H),
		ZIndex = Z + 3,
		Selectable = false, -- the button stays the one gamepad stop
	}, button)
	UiKit.wire(hit, function(state)
		button:SetAttribute("DebugState", if state == "Normal" then nil else state)
	end)

	local list = make("ScrollingFrame", {
		Name = "Tickets",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, TOP),
		Size = UDim2.fromOffset(W, H - TOP),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z,
	}, root)
	Chrome.scrollBar(list, 8)

	local function fit()
		local s = slot.Size
		scale.Scale = math.max(0.01, math.min(s.X.Offset / W, s.Y.Offset / H))
		local minD = math.ceil(MIN_HIT / math.max(root.AbsoluteSize.X / W, 0.05))
		box.Size = UDim2.fromOffset(FIELD_W, math.max(FIELD_H, minD))
		hit.Size = UDim2.fromOffset(BTN_W, math.max(FIELD_H, minD))
	end
	fit()
	table.insert(conns, slot:GetPropertyChangedSignal("Size"):Connect(fit))
	table.insert(conns, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))

	self._root, self._conns, self._list = root, conns, list
	self._fieldRim, self._note = fieldRim, note
	self.Box, self.Button, self.Hit = box, button, hit
	return self
end

-- One code at (x, y): its name, the rewards, a dashed line and CLAIM; a claimed one is dimmed with a green tick.
function View:_ticket(parent, row, x: number, y: number)
	local big = row.Best == true and not row.Claimed
	local w, h = if big then LIST_W else CARD_W, if big then BEST_H else CARD_H
	local mid = w / 2
	local art = (if big then CodesSprites.TicketBest else CodesSprites.Ticket).Image
	local card = make("ImageLabel", {
		Name = "Ticket_" .. row.Code,
		BackgroundTransparency = 1,
		Image = art,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = Z + 1,
	}, parent)
	text(card, "Code", row.Code, if big then 46 else 30, mid, if big then 38 else 26, w * (if big then 0.5 else 0.8))
	local chips = {}
	for _, reward in row.Rewards do
		local chip = DailyLogic.chip(reward)
		if chip then
			table.insert(chips, chip)
		end
	end
	local x0, top = mid - (#chips * (CELL + CELL_GAP) - CELL_GAP) / 2, if big then 76 else 48
	for i, chip in chips do
		RewardCell.Build(card, chip, x0 + (i - 1) * (CELL + CELL_GAP), top, CELL, Z + 3, i, true)
	end
	if row.Claimed then
		make("ImageLabel", { -- the ticket's own shape, so its corners and notches stay clean
			Name = "Dim",
			BackgroundTransparency = 1,
			Image = art,
			ImageColor3 = BLACK,
			ImageTransparency = 0.35,
			Size = UDim2.fromScale(1, 1),
			ZIndex = Z + 7,
		}, card)
		local tick = make("ImageLabel", {
			Name = "Tick",
			BackgroundTransparency = 1,
			ImageColor3 = GREEN,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(mid - 76, h - 34),
			Size = UDim2.fromOffset(30, 30),
			ZIndex = Z + 8,
		}, card)
		Parts.image(tick, Parts.CheckKey)
		text(card, "Claimed", "CLAIMED", 26, mid + 16, h - 34, 150, GREEN)
		return
	end
	local dashW, y0 = if big then w * 0.56 else w - 72, if big then 152 else 119
	local n = math.floor(dashW / 20)
	for i = 1, n do
		make("Frame", {
			Name = "Dash",
			BackgroundColor3 = GOLD,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(mid - n * 10 + (i - 1) * 20 + 4, y0),
			Size = UDim2.fromOffset(12, 2),
			ZIndex = Z + 2,
		}, card)
	end
	local bw, bh = if big then w * 0.46 else w - 96, if big then 56 else 40
	local claim = Parts.button(card, {
		Name = "Claim_" .. row.Code,
		Style = "Green",
		Label = "CLAIM",
		TextSize = if big then 36 else 26,
		Size = UDim2.fromOffset(bw, bh),
	})
	claim.Position = UDim2.fromOffset(mid - bw / 2, if big then 165 else 127)
	claim.ZIndex, claim.Label.ZIndex = Z + 5, Z + 6
	claim.Activated:Connect(function()
		self._onClaim(row.Code)
	end)
	if big then
		local tag = Chrome.strip(card, {
			Name = "Best",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(255, 160, 30),
			Position = UDim2.fromOffset(98, 30),
			Rotation = -8,
			Size = UDim2.fromOffset(104, 36),
			Radius = 8,
			ZIndex = Z + 5,
		})
		tag.UIStroke.Color = GOLD
		text(tag, "Label", "BEST", 25, 52, 18, 90)
	end
end

function View:SetCodes(codes: { any }?)
	local ready, claimed = CodesLogic.tickets(codes)
	local key = #ready .. "|"
	for _, group in { ready, claimed } do
		for _, row in group do
			key ..= row.Code .. ","
		end
	end
	if key == self._key then -- most Meta pushes change nothing here
		return
	end
	self._key = key
	if self._page then
		self._page:Destroy()
	end
	local page = make("Frame", {
		Name = "Page",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(LIST_W, 0),
		ZIndex = Z,
	}, self._list)
	self._page = page
	local y = 0
	local function place(rows)
		local col = 0
		for _, row in rows do
			local big = row.Best == true and not row.Claimed
			self:_ticket(page, row, col * (CARD_W + GAP), y)
			if big or col == 1 then
				y += (if big then BEST_H else CARD_H) + GAP
				col = 0
			else
				col = 1
			end
		end
		if col == 1 then
			y += CARD_H + GAP
		end
	end
	if codes == nil then
		text(page, "Loading", "Loading...", 32, LIST_W / 2, 120, LIST_W)
	elseif #ready > 0 then
		local head = text(page, "Ready", "READY TO CLAIM", 28, 6, 18, 260, GOLD, true)
		local badge = make("Frame", {
			Name = "Count",
			BackgroundColor3 = GOLD,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(6 + math.ceil(Parts.measure(head.Text, head.TextSize)) + 14, 18),
			Size = UDim2.fromOffset(34, 34),
			ZIndex = Z + 1,
		}, page)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, badge)
		text(badge, "Label", tostring(#ready), 22, 17, 17, 28)
		y = 42
		place(ready)
	else
		text(page, "None", "You claimed every code. New ones come with updates!", 26, LIST_W / 2, 30, LIST_W - 40)
		y = 66
	end
	if #claimed > 0 then
		text(page, "Redeemed", "REDEEMED", 28, 6, y + 20, 260, GREY, true)
		y += 44
		place(claimed)
	end
	self._list.CanvasSize = UDim2.fromOffset(0, y)
end

function View:OnClaim(cb: (string) -> ())
	self._onClaim = cb
end

-- Ready / Waiting keep the green look (Waiting shows a live label); Disabled / Cooldown use the shared disabled look.
function View:SetButton(mode: string)
	local label = if mode == "Waiting" then "REDEEMING..." else "REDEEM"
	Parts.setButton(self.Button, { Label = label, Enabled = mode == "Ready" or mode == "Waiting" })
	self.Button.Interactable = mode ~= "Waiting"
	self.Hit.Interactable = mode ~= "Waiting"
end

-- nil = back to the typed code; otherwise the message replaces what the field shows (the typed code is kept underneath).
function View:SetFieldText(message: string?, tone: string?)
	local note = self._note
	note.Visible = message ~= nil
	self.Box.TextTransparency = if message ~= nil then 1 else 0
	if message then
		note.Text = message
		note.TextColor3 = TONE[tone or "Error"] or TONE.Error
		note.TextSize = Parts.fitSize(message, (FIELD_W - TEXT_X - TEXT_PAD) * 0.98, TEXT_SIZE, TEXT_MIN)
	end
end

-- Field rim tone: Default / Error / Success / Warn.
function View:SetField(tone: string)
	self._fieldRim.Color = FIELD_TONE[tone] or FIELD_RIM
end

function View:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	self._root:Destroy()
end

return View
