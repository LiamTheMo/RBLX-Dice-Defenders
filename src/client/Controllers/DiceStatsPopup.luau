-- In-match die stats popup (docs/DICE_STATS_POPUP.md): a compact scrolling card that opens above the tapped deck tile and shows the
-- die's live stats, ability tiers, buffs, debuffs and totals. Display only: every number comes from the State snapshot
-- (DiceStats, Moves, Tiers) through DiceStatsLogic.
--   DiceStatsPopup.new(root, deps) -> popup; deps = { scaleOf = () -> Hud UIScale, phone = () -> bool, iconOf = (id) -> (image, tint),
--     rarityColor = (rarity) -> Color3 }.  popup:Open(typeId, anchor) / :Close() / :IsOpen() / :Layout() / :Destroy()
-- Closes on the X, a tap outside the card (a full-screen catcher under it), the same tile again, the Roblox menu or the match ending.
-- Laid out in the Hud's design px (root is scaled by the Hud UIScale): text keeps >= 13.5 real px, the X >= 48 real px.

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Chrome = require(script.Parent.Bag.Chrome)
local DiceStatsLogic = require(script.Parent.DiceStatsLogic)
local MatchClock = require(script.Parent.MatchClock)
local NetClient = require(script.Parent.NetClient)
local SharedSprites = require(script.Parent.SharedSprites)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local FONT = Enum.Font.FredokaOne
local BODY_FONT = Enum.Font.Nunito
local WHITE, INK = UiKit.WHITE, Color3.fromRGB(14, 16, 30)
local VALUE = {
	buff = Color3.fromRGB(120, 235, 140),
	debuff = Color3.fromRGB(255, 120, 110),
	base = Color3.fromRGB(255, 226, 150),
	info = WHITE,
}
local DIM = Color3.fromRGB(150, 150, 168)
local REFRESH = 0.25 -- seconds between live refreshes while open
local MARGIN = 12 -- design px from the screen edges
local MAX_H = 560 -- design px: the card never grows past this (it scrolls)
local TOP_BAR = 66 -- real px kept clear on phones (Roblox's 58 px top bar plus a gap)

local DiceStatsPopup = {}
DiceStatsPopup.__index = DiceStatsPopup

local function chip(parent: Instance, iconKey: string, size: number, z: number)
	local icon = DiceStatsLogic.Icons[iconKey] or DiceStatsLogic.Icons.info
	local f = make("Frame", {
		Name = "Chip",
		BackgroundColor3 = icon.Color,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(size, size),
		ZIndex = z,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, math.floor(size * 0.3)) }, f)
	make("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		Text = icon.Glyph,
		TextSize = math.floor(size * 0.72),
		TextColor3 = INK,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 1,
	}, f)
	return f
end

function DiceStatsPopup.new(root: Frame, deps)
	local self = setmetatable({}, DiceStatsPopup)
	self._deps, self._conns, self._open, self._sig = deps, {}, nil, nil
	self._catcher = make("TextButton", {
		Name = "DiceStatsCatcher",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 60,
	}, root)
	self._card = Chrome.panel(self._catcher, {
		Name = "DiceStatsCard",
		AnchorPoint = Vector2.new(0.5, 1),
		Radius = 20,
		Rim = 4,
		Active = true, -- a tap on the card itself does not fall through to the catcher
		ZIndex = 61,
	})
	self._card.Visible = false
	self._content = make(
		"Frame",
		{ Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 62 },
		self._card
	)
	self._conns[#self._conns + 1] = self._catcher.Activated:Connect(function()
		self:Close()
	end)
	self._conns[#self._conns + 1] = NetClient.State:Connect(function(snap)
		if self._open then
			if snap.Phase ~= "Playing" then
				self:Close()
			else
				self:_refresh()
			end
		end
	end)
	self._conns[#self._conns + 1] = GuiService.MenuOpened:Connect(function()
		self:Close()
	end)
	local acc = 0
	self._conns[#self._conns + 1] = RunService.Heartbeat:Connect(function(dt)
		if self._open then
			acc += dt
			if acc >= REFRESH then
				acc = 0
				self:_refresh()
			end
		end
	end)
	return self
end

function DiceStatsPopup:IsOpen(): boolean
	return self._open ~= nil
end

function DiceStatsPopup:Open(typeId: string, anchor: GuiObject)
	if self._open == typeId then
		self:Close() -- the same tile again toggles it shut
		return
	end
	self._open, self._anchor, self._sig = typeId, anchor, nil
	self._catcher.Visible = true
	self._card.Visible = true
	self:_refresh()
end

function DiceStatsPopup:Close()
	if self._open == nil then
		return
	end
	self._open, self._anchor, self._sig = nil, nil, nil
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(self._card) then
		GuiService.SelectedObject = nil
	end
	self._content:ClearAllChildren()
	self._scroll = nil
	self._catcher.Visible = false
	self._card.Visible = false
end

function DiceStatsPopup:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	self._catcher:Destroy()
end

-- Sizes in design px from the Hud scale.
local function metrics(self)
	local s = self._deps.scaleOf()
	local fs = math.max(22, math.ceil(13.5 / s))
	local realW = if self._deps.phone() then 300 else 440
	return {
		s = s,
		fs = fs,
		row = fs + 14,
		chip = fs + 6,
		W = math.floor(realW / s),
		close = math.ceil(48 / s),
	}
end

local function buildHeader(self, m, model)
	local card = self._content
	local head = make("Frame", {
		Name = "Header",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -16, 0, m.close + 8),
		Position = UDim2.fromOffset(8, 4),
		ZIndex = 62,
	}, card)
	local image, tint = self._deps.iconOf(model.Id)
	local iconSize = m.close
	make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = image,
		ImageColor3 = tint,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(iconSize, iconSize),
		ZIndex = 63,
	}, head)
	local color = self._deps.rarityColor(model.Rarity)
	local name = make("TextLabel", {
		Name = "Name",
		BackgroundTransparency = 1,
		Font = FONT,
		Text = model.Name,
		TextSize = m.fs + 6,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, iconSize + 10, 0.5, -(m.fs * 0.5)),
		Size = UDim2.new(1, -(iconSize * 2 + 24), 0, m.fs + 10),
		ZIndex = 63,
	}, head)
	make("UIStroke", { Color = INK, Thickness = 2 }, name):SetAttribute("Rim", 2)
	make("TextLabel", {
		Name = "Rarity",
		BackgroundTransparency = 1,
		Font = FONT,
		Text = string.upper(model.Rarity),
		TextSize = m.fs - 2,
		TextColor3 = DIM,
		TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, iconSize + 10, 0.5, m.fs * 0.55),
		Size = UDim2.new(1, -(iconSize * 2 + 24), 0, m.fs),
		ZIndex = 63,
	}, head)
	local x = make("ImageButton", {
		Name = "Close",
		BackgroundTransparency = 1,
		Image = SharedSprites.CloseX.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(m.close, m.close),
		AutoButtonColor = false,
		ZIndex = 63,
	}, head)
	UiKit.wire(x, function(mode)
		x.Image = if mode == "Pressed"
			then SharedSprites.CloseXPressed.Image
			elseif mode == "Hover" then SharedSprites.CloseXHover.Image
			else SharedSprites.CloseX.Image
	end)
	x.Activated:Connect(function()
		self:Close()
	end)
	return head
end

local function sectionTitle(m, scroll, title: string, order: number)
	local t = make("TextLabel", {
		Name = "Title_" .. title,
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Font = FONT,
		Text = title,
		TextSize = m.fs - 2,
		TextColor3 = DIM,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, m.fs + 8),
		ZIndex = 63,
	}, scroll)
	return t
end

-- One label / value row, or an ability row (label line + wrapped text). Returns the value label so a refresh can rewrite it.
local function buildRow(m, scroll, row, order: number)
	local frame = make("Frame", {
		Name = "Row_" .. row.Key,
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, m.row),
		AutomaticSize = if row.Text then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
		ZIndex = 63,
	}, scroll)
	local line = make("Frame", {
		Name = "Line",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, m.row),
		ZIndex = 63,
	}, frame)
	local c = chip(line, row.Icon or "info", m.chip, 64)
	c.AnchorPoint, c.Position = Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5)
	local dim = row.Locked or row.On == false
	make("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		Font = FONT,
		Text = row.Label,
		TextSize = m.fs,
		TextColor3 = if dim then DIM else WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, m.chip + 8, 0.5, 0),
		Size = UDim2.new(0.5, -(m.chip + 8), 1, 0),
		ZIndex = 64,
	}, line)
	local value = make("TextLabel", {
		Name = "Value",
		BackgroundTransparency = 1,
		Font = FONT,
		Text = "",
		TextSize = m.fs,
		TextColor3 = VALUE[row.Kind] or WHITE,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.new(0.5, 0, 1, 0),
		ZIndex = 64,
	}, line)
	if row.Text then
		make("TextLabel", {
			Name = "Text",
			BackgroundTransparency = 1,
			Font = BODY_FONT,
			Text = row.Text,
			TextSize = m.fs - 2,
			TextColor3 = if dim then DIM else Color3.fromRGB(225, 225, 235),
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(m.chip + 8, m.row),
			Size = UDim2.new(1, -(m.chip + 8), 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ZIndex = 64,
		}, frame)
		make("UIPadding", { PaddingBottom = UDim.new(0, 6) }, frame)
	end
	return value
end

local function valueText(row): string -- ability rows carry no Value: a nil Text would throw and stop the refresh half way
	local v = row.Value or ""
	return if row.Left then `{v}  {row.Left}` else v
end

function DiceStatsPopup:_refresh()
	local id, snap = self._open, NetClient.Last
	if id == nil or snap == nil then
		return
	end
	local stats, move, trait
	for _, r in snap.DiceStats or {} do
		if r.Id == id then
			stats = r
		end
	end
	for _, r in snap.Moves or {} do
		if r.Id == id then
			move = r
		end
	end
	for _, r in snap.Tiers or {} do
		if r.Id == id then
			trait = r.Trait
		end
	end
	local model = DiceStatsLogic.build({
		Id = id,
		Stats = stats,
		Move = move,
		Trait = trait,
		Now = MatchClock.Now(),
		GemBonus = snap.GemBonus,
	})
	local m = metrics(self)
	-- Rebuild only when the rows or the scale change; otherwise just rewrite the numbers (keeps the scroll position).
	local keys = { id, m.fs, m.W }
	for _, section in model.Sections do
		table.insert(keys, section.Id)
		for _, r in section.Rows do
			table.insert(keys, r.Key .. (r.Text or "") .. tostring(r.On))
		end
	end
	local sig = table.concat(keys, "|")
	local card = self._content
	if sig ~= self._sig then
		self._sig = sig
		local keepY = if self._scroll then self._scroll.CanvasPosition.Y else 0
		card:ClearAllChildren()
		buildHeader(self, m, model)
		local body = make("Frame", {
			Name = "Body",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(12, m.close + 16),
			Size = UDim2.new(1, -24, 1, -(m.close + 24)),
			ZIndex = 62,
		}, card)
		local scroll = make("ScrollingFrame", {
			Name = "Scroll",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			ZIndex = 62,
		}, body)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, scroll)
		make("UIPadding", { PaddingRight = UDim.new(0, 14) }, scroll) -- room for the scroll bar
		Chrome.scrollBar(scroll, 6)
		self._scroll, self._values = scroll, {}
		local order = 0
		for _, section in model.Sections do
			if #section.Rows > 0 then
				order += 1
				sectionTitle(m, scroll, section.Title, order)
				for _, r in section.Rows do
					order += 1
					self._values[r.Key] = buildRow(m, scroll, r, order)
				end
			end
		end
		task.defer(function()
			if self._scroll == scroll then
				scroll.CanvasPosition = Vector2.new(0, keepY)
				self:Layout() -- the canvas size is known one frame after the rows exist
			end
		end)
	end
	for _, section in model.Sections do
		for _, r in section.Rows do
			local v = self._values[r.Key]
			if v then
				v.Text = valueText(r)
			end
		end
	end
	self:Layout()
end

-- Places the card above its tile, clamped to the screen and clear of the top bar; its height follows the content up to MAX_H.
function DiceStatsPopup:Layout()
	local anchor = self._anchor
	if not (self._open and anchor and anchor.Parent) then
		return
	end
	local m = metrics(self)
	local root = self._catcher.Parent
	local rootPos = root.AbsolutePosition
	local center = (anchor.AbsolutePosition.X - rootPos.X + anchor.AbsoluteSize.X / 2) / m.s
	local tileTop = (anchor.AbsolutePosition.Y - rootPos.Y) / m.s
	local rootW = root.AbsoluteSize.X / m.s
	local topLimit = math.max(80, TOP_BAR / m.s)
	local avail = math.max(160, tileTop - 8 - topLimit)
	local canvas = if self._scroll then self._scroll.AbsoluteCanvasSize.Y / m.s else 0
	local want = m.close + 24 + canvas + 8
	local h = math.min(MAX_H, avail, want)
	local w = math.min(m.W, rootW - 2 * MARGIN)
	self._card.Size = UDim2.fromOffset(w, h)
	self._card.Position = UDim2.fromOffset(math.clamp(center, MARGIN + w / 2, rootW - MARGIN - w / 2), tileTop - 8)
end

return DiceStatsPopup
