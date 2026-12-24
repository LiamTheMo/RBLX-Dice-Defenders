-- Shell: the one window every menu shares (code-drawn chrome, title, close X, tab row, panel slots) plus Fit(). Visual only.
-- Design px under one UIScale (1672x941 reference, scaled uniformly; phones below UiKit.PHONE_H use the Compact tier).
-- Shell.new(parent, deps) -> shell. deps: fit = () -> { leftReal, bottomTopReal, topReal?, placeRow? } (required), name (root name, default "Bag"),
-- banner = { text } (the title; other banner fields are ignored), free (no left/detail panels: one Slots.Content box),
-- z (the root ZIndex, for a window above the HUD; no tabs then), wideTabs (the tab row lines up with the content), tabW (tabs keep this design-px width, shrunk to leave deps.tabReserve free on phones), tabIconScale. size / popupScale / detail /
-- fullDetail are accepted and ignored: every menu, Codes included, gets the same window.
-- Fields: Bag (root), Scaled, Window, Banner (invisible title anchor), TabBar (Tab<i>.Row.Icon / .Label), CloseButton, Content, Slots, Compact.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local NetClient = require(script.Parent.Parent.NetClient)
local UiKit = require(script.Parent.Parent.UiKit)
local Parts = require(script.Parent.Parts)
local PhoneBox = require(script.Parent.PhoneBox)
local TextFloor = require(script.Parent.TextFloor)
local Chrome = require(script.Parent.Chrome)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local Shared = require(script.Parent.Parent.SharedSprites)
local UiSounds = require(script.Parent.Parent.UiSounds)

local make = UiKit.make
local Z = 20 -- root; Sibling ZIndex (descendants always >= their parent)
local MIN_HIT = 44 -- real px: every touch target

-- Full = the 1672x941 mockup: window box 1112x666 (outer dark edge x 280..1392, y 86..752); numbers are window-relative.
local TIER = {
	Full = {
		W = 1112,
		H = 666,
		side = 22, -- window edge to panels (panel rim at x 302)
		gap = 7,
		tabX = 52, -- tab row left (first tab outline x 332)
		tabTop = 37, -- visible tab top (y 153)
		tabH = 54, -- visible tab 54 tall (y 153..207)
		tabGap = 8,
		tabText = 29, -- round-2 capture: 32 rendered ~10% wider than the mockup labels (MATERIALS 115 vs 106)
		icon = 30,
		iconGap = 8,
		contentTop = 109, -- panels start y 225
		freeTop = 64,
		hiddenTop = 34, -- content top when the tab row is hidden (Bag)
		bottomPad = 20,
		pitch = 142,
		title = { size = 60, stroke = 5, cy = 33 }, -- ROLL: white cap height 33, centre y 119 (size 46 measured 27 px tall, 92 wide vs 124 in engine)
		close = { w = 92, h = 92, dx = 8, cy = 8 }, -- red diamond straddling the top-right corner
	},
	Compact = {
		W = 1160,
		side = 16,
		gap = 8,
		tabX = 24,
		tabTop = 28,
		tabH = 40,
		tabGap = 6,
		tabText = 23,
		icon = 24,
		iconGap = 6,
		contentTop = 78,
		freeTop = 52,
		hiddenTop = 28,
		bottomPad = 12,
		pitch = 96, -- three dice per row on phones
		title = { size = 38, stroke = 3, cy = 24 },
		close = { w = 75, h = 75, dx = 6, cy = 7 },
	},
}
local GAP = 10 -- vertical gap left panel to footer
local TOOLBAR_H, FOOTER_H = 63, 83 -- mockup: grid top y 288 (content y 63), loadout strip 682x83 at y 651
local LINE_Y = -2 -- Full: the search / sort / action row sits this far from the content top (was 4)
local FRAME_TOP, GRID_PAD = 50, 10 -- framed card grid: top below the search row; cards sit GRID_PAD inside the frame's sides
local ACTIONS_W = 368 -- Full tier, tabs with a top bar: the width of the action buttons (TEAMS, UNEQUIP ALL) that now lead the top row
local DETAIL_MAX, DETAIL_MIN = 368, 310 -- mockup detail panel 368 wide
local LEFT_PANEL_BOTTOM_INSET = 41 -- left panel inset on desktop tabs without a footer
local MIN_SCALE, MAX_SCALE = 0.8, 1.5

local Shell = {}
Shell.__index = Shell

function Shell.new(parent, deps)
	local self = setmetatable({}, Shell)
	local Z = deps.z or Z
	local conns = {}
	self._conns, self._deps = conns, deps
	self._tab, self._tabs, self._tabButtons = 0, {}, {}
	self._onTab, self._onClose, self._subs = {}, {}, {}

	local rootName = deps.name or "Bag"
	local bag = make("Frame", {
		Name = rootName,
		BackgroundTransparency = 1,
		Active = false,
		Visible = false,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z,
	}, parent)
	local scaled = make("Frame", { Name = "Scaled", BackgroundTransparency = 1, ZIndex = Z }, bag)
	local uiScale = make("UIScale", { Name = rootName .. "Scale" }, scaled)
	local window = make("Frame", {
		Name = "Window",
		BackgroundTransparency = 1,
		Active = true, -- sinks clicks on the window only
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = Z + 1,
	}, scaled)
	local pop = make("UIScale", { Name = "Pop" }, window)
	self.Bag, self.Scaled, self.Window, self._uiScale, self._pop = bag, scaled, window, uiScale, pop

	local function frame(name, par, z)
		return make("Frame", { Name = name, BackgroundTransparency = 1, ZIndex = z }, par)
	end

	local windowSnake
	self.Chrome, windowSnake = Chrome.window(
		window,
		Z + 1,
		if deps.snakeColors then deps.snakeColors elseif deps.rainbow then Chrome.Rainbow else nil
	)

	-- Content: left column (toolbar, grid, footer) + detail panel; free mode: the bare content box only.
	local free = deps.free
	local content = frame("Content", window, Z + 2)
	self.Content, self.Slots = content, { Content = content }
	local left, leftPanel, toolbar, grid, footer, detail, detailSlot
	if not free then
		left = frame("Left", content, Z + 3)
		leftPanel = frame("LeftPanel", left, Z + 2) -- the Bag mockup draws no frame around the grid column
		leftPanel.Size = UDim2.fromScale(1, 1)
		toolbar = frame("Toolbar", left, Z + 5)
		self.GridFrame = Chrome.panel(left, { Name = "GridFrame", ZIndex = Z + 2 })
		grid = frame("Grid", left, Z + 3)
		footer = frame("Footer", left, Z + 14) -- above grid and detail (Global ZIndex gui); below popups (45)
		detail = Chrome.panel(content, { Name = "Detail", ZIndex = Z + 2 })
		detailSlot = frame("Slot", detail, Z + 3)
		detailSlot.Size = UDim2.fromScale(1, 1)
		local topBar = frame("TopBar", content, Z + 5) -- action row above the detail panel (tabs that ask for it: SetTopBar)
		topBar.Visible = false
		self.LeftPanel, self.Left = leftPanel, left
		self.Slots = { Toolbar = toolbar, Grid = grid, Footer = footer, Detail = detailSlot, TopBar = topBar }
		self._detail = detail
	end

	-- Tab row (left-aligned like the mockups; other children with a high LayoutOrder share the row).
	local tabBar = frame("TabBar", window, Z + 3)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, tabBar)
	self.TabBar = tabBar

	-- Title: white text, dark outline, centred at the top; Banner is the invisible box that holds it.
	-- Title ribbon (the white banner art, Assets/UI/new icons/menus/banner.png) on the window's top left corner, overhanging it. Its
	-- gradient is re-fed every frame with the window outline's colours sampled along the top edge (same rotation, fading out slowly),
	-- orange toward yellow; the art's grey stripes multiply into it as the highlights. A white shine band sweeps along it.
	local function ribbonLayer(name: string)
		return make("ImageLabel", {
			Name = name,
			BackgroundTransparency = 1,
			Image = Shared.Banner.Image,
			ScaleType = Enum.ScaleType.Stretch,
			AnchorPoint = Vector2.new(0, 0.5),
			ZIndex = Z + 9,
		}, window)
	end
	local ribbon = ribbonLayer("Ribbon")
	local colors = make("UIGradient", { Color = Chrome.Snake }, ribbon)
	local shine = ribbonLayer("Shine")
	local sweep = make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 1),
			NumberSequenceKeypoint.new(0.45, 0.6),
			NumberSequenceKeypoint.new(0.8, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)
	local slabSpan, slabCentre = 0, 0 -- the colour gradient's length and middle across the ribbon, in ribbon px
	local function layoutRibbon(w: number, h: number)
		slabSpan, slabCentre = w, w / 2
		for _, layer in { ribbon, shine } do
			layer.Position = ribbon.Position
			layer.Size = UDim2.fromOffset(w, h)
		end
	end
	local function snakeAt(t: number): Color3
		-- the outline's arc fades from t 0.7 to 1; the ribbon lets it die out over 0.25 to 1 instead (a slower dissipation), eased
		local k = math.clamp((t - 0.25) / 0.75, 0, 1)
		k = k * k * (3 - 2 * k)
		local keys = Chrome.Snake.Keypoints
		return keys[1].Value:Lerp(keys[#keys].Value, k)
	end
	local YELLOW = Color3.fromRGB(255, 214, 40)
	local KEYS = 20 -- ColorSequence's maximum
	local sweepConn = RunService.Heartbeat:Connect(function()
		if not (self.Bag.Visible and ribbon.AbsoluteSize.X > 0 and window.AbsoluteSize.X > 0) then
			return
		end
		local w, h = window.AbsoluteSize.X, window.AbsoluteSize.Y
		local rad = math.rad(windowSnake.Rotation)
		local dx, dy = math.cos(rad), math.sin(rad)
		local span = math.abs(w * dx) + math.abs(h * dy) -- length of the gradient line across the window
		local rwPx = ribbon.AbsoluteSize.X
		local x0 = math.clamp((ribbon.AbsolutePosition.X - window.AbsolutePosition.X) / w, 0, 1)
		local shineAt = (os.clock() % 5) / 5 * 1.6 - 0.3 -- the bright band's centre along the ribbon, 5 s per pass
		local keys = table.create(KEYS)
		for k = 1, KEYS do
			local t = (k - 1) / (KEYS - 1)
			local u = math.clamp((slabCentre - slabSpan / 2 + t * slabSpan) / ribbon.Size.X.Offset, 0, 1) -- along the ribbon
			local px = (x0 + u * rwPx / w - 0.5) * w -- the point on the window's top edge, from its centre
			local c
			if deps.snakeColors then
				local palette = deps.snakeColors.Keypoints
				c = palette[1].Value:Lerp(palette[#palette].Value, u)
			elseif deps.rainbow then
				c = Color3.fromRGB(150, 70, 255):Lerp(Color3.fromRGB(255, 80, 200), u) -- the Shop's ribbon: purple to pink
			else
				c = snakeAt(math.clamp(0.5 + (px * dx - h / 2 * dy) / span, 0, 1))
				c = c:Lerp(YELLOW, 0.75 * u) -- straight colour: orange toward yellow, never darkened
			end
			keys[k] = ColorSequenceKeypoint.new(
				t,
				c:Lerp(Color3.new(1, 1, 1), 0.5 * math.max(0, 1 - math.abs(u - shineAt) / 0.18))
			)
		end
		colors.Color = ColorSequence.new(keys)
		sweep.Offset = Vector2.new(-1 + 2 * ((os.clock() % 5) / 5), 0)
	end)
	ribbon.Destroying:Connect(function()
		sweepConn:Disconnect()
	end)
	local banner = frame("Banner", window, Z + 10)
	banner.AnchorPoint = Vector2.new(0, 0.5)
	self.Banner = banner
	local titleText = Parts.text(banner, {
		Name = "Text",
		Text = string.gsub(string.lower((deps.banner and deps.banner.text) or "Bag"), "%f[%a]%a", string.upper), -- Title Case, as the reference
		TextTruncate = Enum.TextTruncate.None,
		TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z + 12,
	}, 4)

	-- Close X: whole art (normal / hover / pressed), a hit box of at least 44 real px on top.
	local close = make("ImageButton", {
		Name = "Close",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = Z + 11,
	}, window)
	close.Image, close.ScaleType = Shared.CloseX.Image, Enum.ScaleType.Fit
	Parts.interact(close, function(state)
		close.Image = Shared[if state == "Pressed"
			then "CloseXPressed"
			elseif state == "Hover" then "CloseXHover"
			else "CloseX"].Image
	end)
	self.CloseButton = close
	local closeHit = make("TextButton", {
		Name = "Hit",
		BackgroundTransparency = 1,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = Z + 12,
		Selectable = false, -- the X stays the one gamepad stop
	}, close)
	-- Hit covers the X, so its hover/press drives the X's own feedback (Parts.interact reads DebugState)
	UiKit.wire(closeHit, function(state)
		close:SetAttribute("DebugState", if state == "Normal" then nil else state)
	end)
	table.insert(
		conns,
		closeHit.Activated:Connect(function()
			self:Close()
		end)
	)
	table.insert(
		conns,
		close.Activated:Connect(function()
			self:Close()
		end)
	)
	self._closeHit = closeHit

	-- Fit ------------------------------------------------------------------------------------------------
	local function fit()
		local size = UiKit.screenSize(parent)
		if size.X <= 0 or size.Y <= 0 then
			return
		end
		local ins = deps.fit()
		local phone = size.Y < UiKit.PHONE_H
		-- Phones show the desktop layout shrunk to fit (no Compact tier, no minimum scale), for every menu.
		local shrink = phone
		self.Shrunk = shrink
		local availW = size.X - 2 * (ins.leftReal + if phone then 8 else 6)
		local vpad = if phone then 0 else 4 -- the window box may reach the bag row: its bottom margin is transparent
		local availH = (ins.bottomTopReal - 10 + vpad) * (if phone then 0.86 else 1) -- region [4, bottomTop - 6 + vpad]; phone menus stay shorter, centred
		local full = if deps.window then setmetatable(deps.window, { __index = TIER.Full }) else TIER.Full -- deps.window: { W, H } of a smaller menu
		-- Phones: the window (and its close X / ribbon overhang) sits below Roblox's top band, scaled to the rest; a small menu (Codes) stays <= 0.7
		local pbs, ptop
		if phone then
			pbs, ptop = PhoneBox.fit(
				availW,
				(ins.topReal or 0) + PhoneBox.TOP_PAD,
				ins.bottomTopReal - 8,
				full.W,
				full.H,
				PhoneBox.OVER,
				if deps.window then 0.7 else MAX_SCALE
			)
		end
		-- Full tier: the HUD's own uniform design scale (LobbyHud rescale), window at its design rect. Phones: fill the free region.
		local bs = if shrink
			then pbs
			elseif phone then math.clamp(math.min(availW / full.W, availH / full.H), MIN_SCALE, MAX_SCALE)
			else math.min(size.X / 1672, size.Y / 941, MAX_SCALE)
		-- Settings UI Scale: Full tier only, es = bs at 100% (design layout below still uses bs)
		local es = if phone then bs else bs * (SettingsLogic.get("uiScale") / 100)
		uiScale.Scale = es
		scaled.Size = UDim2.fromScale(1 / es, 1 / es)
		local dw, dh = availW / bs, availH / bs -- design px that remain (phones)
		Chrome.restroke(window, es)

		local compact = phone and not shrink
		local t = if compact then TIER.Compact else full
		local winW = if compact then math.min(if deps.window then full.W else t.W, dw) else t.W -- a small menu (deps.window) keeps its own width on phones
		local hf = if compact then math.clamp(dh, 250, full.H) else full.H
		local side, gap = t.side, t.gap
		local inner = winW - 2 * side
		-- phones squeeze the info panel (220 design px) so the grid gets a third column
		local cols = math.clamp(
			math.floor((inner - gap - (if compact then 220 else DETAIL_MIN) - 10) / t.pitch),
			if compact then 3 else 2,
			5
		)
		local leftW = cols * t.pitch + 10
		local detailW = math.min(DETAIL_MAX, inner - gap - leftW)
		if not compact then -- mockup: the detail panel's right edge is fixed, its width differs per tab (SetDetailWidth)
			detailW = self._detailW or DETAIL_MAX
			leftW = inner + 4 - gap - detailW
		elseif detailW == DETAIL_MAX then
			leftW = inner - gap - detailW + (if compact then 0 else 4) -- spare width goes to the grid column (the mockup panel ends 18 px from the window edge)
		else
			winW = 2 * side + gap + leftW + detailW
		end
		local contentTop = if self._hideTabs or deps.tight
			then t.hiddenTop
			elseif free and #self._tabs == 0 then t.freeTop
			else t.contentTop
		local contentH = hf - contentTop - t.bottomPad
		local leftH = if compact
			then contentH
			elseif self._footerOn then contentH - FOOTER_H - GAP
			else contentH - LEFT_PANEL_BOTTOM_INSET

		-- Phones: centred in the free region. Full: horizontally centred at design y 86 (the 1672x941 mockup); on a taller-than-16:9
		-- screen the spare height splits evenly; the window is never lower than the bag row's top nor higher than 4 real px.
		local top
		if phone then
			top = ptop
		else
			top = if deps.window
				then (size.Y - hf * es) / 2 -- a small menu sits in the middle of the screen
				else 86 * es + math.max(0, size.Y - 941 * es) / 2
			top = math.max(4, math.min(top, ins.bottomTopReal - 8 - hf * es))
		end
		local real = if phone then bs else es
		local minD = math.ceil(MIN_HIT / es) -- round design pixels up for the 44 px touch target
		window.Size = UDim2.fromOffset(winW, hf)
		window.Position = UDim2.new(0.5, 0, 0, (top + hf * real / 2) / es)
		if ins.placeRow and self.Bag.Visible then -- the shared bag row follows the OPEN menu only (closed ones refit on resize too)
			ins.placeRow(top + hf * real)
		end

		content.Position = UDim2.fromOffset(side, contentTop)
		content.Size = UDim2.fromOffset(winW - 2 * side, contentH)
		if not free then
			local TOOLBAR_H = if compact then math.ceil(28 / bs) + 8 else TOOLBAR_H -- phones: the thin search strip + its 4 px pads
			left.Size = UDim2.fromOffset(leftW, contentH)
			leftPanel.Size = UDim2.fromOffset(leftW, leftH)
			toolbar.Size = UDim2.fromOffset(leftW, TOOLBAR_H)
			toolbar.Position = UDim2.fromOffset(0, if compact then -8 else LINE_Y - 4) -- phones: up into the window top margin -- the toolbar pads 4 px above its controls
			grid:SetAttribute("FooterInset", FOOTER_H + GAP - LEFT_PANEL_BOTTOM_INSET) -- Cosmetics sizes its cards as if the Dice footer were shown
			local fx = if compact then 0 else 7 -- mockup: grid x 313, strip x 309 (panel x 302)
			local footerY = contentH - FOOTER_H + (if compact then 0 else 2)
			-- Full: the card grid sits inside a framed panel under the search row (same top and bottom as the detail panel).
			local frameY = if compact then TOOLBAR_H else FRAME_TOP -- phones: the frame sits right under the thin search strip
			local frameH = contentH - frameY - (if compact and self._footerOn then minD + 12 else 0)
			local gridFrame = self.GridFrame
			gridFrame.Visible = true
			gridFrame.Position = UDim2.fromOffset(fx, frameY)
			gridFrame.Size = UDim2.fromOffset(leftW - 15, frameH)
			grid.Position = UDim2.fromOffset(fx + GRID_PAD, frameY + 2)
			grid.Size = UDim2.fromOffset(leftW - 15 - 2 * GRID_PAD, frameH - 6)
			footer.Position = UDim2.fromOffset(fx, footerY) -- compact: an overlay on the panel bottom
			footer.Size = UDim2.fromOffset(if compact then leftW else leftW - 15, FOOTER_H)
			local topOn = self._topOn == true
			local topBar = self.Slots.TopBar
			topBar.Visible = topOn
			-- With a top bar the detail panel drops below it and ends where the card grid ends (same height as the inventory).
			-- Phones: the bar is the thin strip row (TEAMS / UNEQUIP ALL), the panel starts where the grid frame does.
			local wideOn = self._wideOn == true and not compact -- Items: category pills left, search over the detail panel
			local detailY = if topOn then (if compact then TOOLBAR_H else FRAME_TOP) elseif wideOn then FRAME_TOP else 0
			local detailH = contentH - detailY
			-- Full: the action buttons lead the row on the left and the toolbar (count, search) spans the whole row, search over the detail panel.
			local wide = topOn and not compact
			toolbar:SetAttribute("ActionsW", if wide then ACTIONS_W else nil)
			if wide or wideOn then
				toolbar.Size = UDim2.fromOffset(leftW + gap + detailW, TOOLBAR_H)
			end
			topBar.Position = UDim2.fromOffset(if wide then 0 else leftW + gap, if compact then -6 else LINE_Y)
			topBar.Size = UDim2.fromOffset(if wide then ACTIONS_W else detailW, if compact then TOOLBAR_H - 6 else 42)
			detail.Position = UDim2.fromOffset(leftW + gap, detailY)
			detail.Size = UDim2.fromOffset(detailW, detailH)
			detailSlot.Size = UDim2.fromOffset(detailW, detailH - 8) -- offsets: Parts read slot widths in design px
		end
		for _, slotFrame in self.Slots do
			slotFrame:SetAttribute("Compact", compact)
		end
		self.Compact = compact

		-- Title: shrinks (>= 14) to stay clear of the close X on both sides.
		local closeBox = t.close
		-- Proportions measured on the reference screenshot (window 1740 wide): ribbon 38% of the window width and 6% tall, its left
		-- edge 3.2% outside the window, centred 0.75% above the window's top edge; the title starts 11% in, white, cap height
		-- 0.45 of the ribbon (TextSize 0.62 x its height), with a thin soft shadow stroke instead of a heavy outline.
		local rw = math.floor(winW * 0.5)
		local rh = math.floor(rw * 112 / 844) -- the art's own proportions
		local rx = -math.floor(winW * 0.045)
		local ry = -math.floor(winW * 0.008)
		ribbon.Position = UDim2.fromOffset(rx, ry)
		layoutRibbon(rw, rh)
		local avail = math.floor(rw * 0.62) -- the text runs left to right across the ribbon body, clear of the tip
		local ts = Parts.fitSize(titleText.Text, avail, math.floor(rh * 0.77), 14)
		banner.Position = UDim2.fromOffset(rx + math.floor(rw * 0.11), ry)
		banner.Size = UDim2.fromOffset(avail, math.ceil(ts * 1.25))
		titleText.TextSize = ts
		titleText.UIStroke.Thickness = math.max(2, math.floor(ts * 0.07))
		titleText.UIStroke.Color = Color3.fromRGB(120, 54, 0)
		titleText.UIStroke.Transparency = 0.35

		-- Close X: visible art at its measured size, hit box >= 44 real px.
		close.Size = UDim2.fromOffset(closeBox.w, closeBox.h)
		close.Position = UDim2.fromOffset(winW - closeBox.dx, closeBox.cy)
		closeHit.Size = UDim2.fromOffset(math.max(closeBox.w, minD), math.max(closeBox.h, minD))

		-- Tabs: equal widths filling the row (or deps.tabW); the label shrinks (>= 15) and the icon drops when narrow.
		local n = math.max(1, #self._tabs)
		local tabX = if deps.wideTabs then t.side else t.tabX -- wideTabs: the row lines up with the panel under it
		local barW = winW - 2 * tabX
		local hitH = math.max(t.tabH, minD)
		tabBar.Position = UDim2.fromOffset(tabX, t.tabTop - (hitH - t.tabH) / 2)
		tabBar.Size = UDim2.fromOffset(barW, hitH)
		tabBar.UIListLayout.Padding = UDim.new(0, t.tabGap)
		local equal = (barW - (n - 1) * t.tabGap) / n
		local tabW = equal
		if deps.tabW then
			tabW = if compact
				then math.min(deps.tabW * t.tabH / full.tabH, (barW - (deps.tabReserve or 0) - (n - 1) * t.tabGap) / n)
				else math.min(deps.tabW, equal)
		end
		tabW = math.floor(tabW)
		local icon = t.icon * (deps.tabIconScale or 1)
		local labelSize = math.huge -- one text size for the whole bar: the largest every label fits at
		for i, tab in self._tabButtons do
			local hasIcon = self._tabs[i].Icon ~= nil
			tab.Size = UDim2.fromOffset(tabW, hitH)
			tab.Art.Size = UDim2.fromOffset(tabW, t.tabH)
			tab.Row.Size = UDim2.fromOffset(tabW, t.tabH)
			tab.Row.Position = UDim2.new(0, 0, 0.5, if compact then 0 else -3) -- label cap centre y 177: 3 px above the tab centre
			tab.Row.UIListLayout.Padding = UDim.new(0, t.iconGap)
			tab.Row.Icon.Size = UDim2.fromOffset(icon, icon)
			tab.Row.Icon.Visible = hasIcon and tabW >= 150
			local room = tabW - (if compact then 16 else 24) - (if hasIcon and tabW >= 150 then icon + t.iconGap else 0)
			tab.Row.Label.UISizeConstraint.MaxSize = Vector2.new(room, t.tabH)
			labelSize = math.min(labelSize, Parts.fitSize(tab.Row.Label.Text, room, t.tabText, 15))
		end
		for _, tab in self._tabButtons do
			tab.Row.Label.TextSize = labelSize
		end
		self._tabH = t.tabH
		self:_skinTabs()
		self._floorPhone, self._floorK = phone, es
		self:_scheduleFloor()
	end
	self._fit = fit
	table.insert(
		conns,
		window.DescendantAdded:Connect(function(d)
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				self:_scheduleFloor()
			end
		end)
	)
	table.insert(conns, {
		Disconnect = SettingsLogic.onChanged(function(id)
			if id == "uiScale" and bag.Visible then
				fit()
			end
		end),
	})
	self._titleText = titleText
	table.insert(conns, parent:GetAttributeChangedSignal("EmulateSize"):Connect(fit))
	table.insert(
		conns,
		bag:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			self:Fit()
		end)
	)
	return self
end

-- Per-tab detail panel width (Full tier); nil = the default.
function Shell:SetDetailWidth(w: number?)
	if self._detailW ~= w then
		self._detailW = w
		self:Fit()
	end
end

-- The action row above the detail panel shows/hides (Full tier only; phones keep the full-height panel).
function Shell:SetTopBar(on: boolean)
	if self._topOn ~= on then
		self._topOn = on
		self:Fit()
	end
end

-- Tabs with category pills: the toolbar spans the row and the detail panel drops below it (Full tier only).
function Shell:SetWideBar(on: boolean)
	if self._wideOn ~= on then
		self._wideOn = on
		self:Fit()
	end
end

-- Phone text floor (TextFloor): after layout, one frame later, once per burst of changes.
function Shell:_scheduleFloor()
	if self._floorQueued or not (self._floorPhone or self._floored) then
		return
	end
	self._floorQueued = true
	task.spawn(function()
		RunService.RenderStepped:Wait() -- AbsoluteSize is only current after the frame that changed the layout
		RunService.RenderStepped:Wait()
		self._floorQueued = false
		if self.Window.Parent == nil then
			return
		end
		self._floored = self._floorPhone
		TextFloor.apply(self.Window, self._floorK, if self._floorPhone then TextFloor.PHONE_PX else 0)
	end)
end

function Shell:Fit()
	self._fit()
end

-- Code-drawn tabs (reference): the selected one is an orange gradient pill, the rest are dark pills with a thin grey outline.
local TAB_LOOK = {
	Selected = { Color3.fromRGB(255, 200, 96), Color3.fromRGB(240, 150, 36), Color3.fromRGB(255, 226, 150) },
	Idle = { Color3.fromRGB(34, 34, 40), Color3.fromRGB(23, 23, 28), Color3.fromRGB(60, 60, 67) },
	Hover = { Color3.fromRGB(46, 46, 54), Color3.fromRGB(31, 31, 37), Color3.fromRGB(86, 86, 95) },
	Pressed = { Color3.fromRGB(24, 24, 29), Color3.fromRGB(17, 17, 21), Color3.fromRGB(60, 60, 67) },
	Disabled = { Color3.fromRGB(26, 26, 30), Color3.fromRGB(20, 20, 24), Color3.fromRGB(44, 44, 49) },
}

-- One tab's art: selected (underline) wins; else pressed / hover / normal. tab.Disabled uses the disabled art.
function Shell:_skinTab(i: number)
	local btn, def = self._tabButtons[i], self._tabs[i]
	local look = if def.Disabled
		then TAB_LOOK.Disabled
		elseif i == self._tab then TAB_LOOK.Selected
		elseif self._tabState[i] == "Pressed" then TAB_LOOK.Pressed
		elseif self._tabState[i] == "Hover" then TAB_LOOK.Hover
		else TAB_LOOK.Idle
	local art = btn.Art
	art.UIGradient.Color = ColorSequence.new(look[1], look[2])
	art.UIStroke.Color = look[3]
end

function Shell:_skinTabs()
	for i in self._tabButtons do
		self:_skinTab(i)
	end
end

-- tabs: { {Id, Label, Icon (BagSprites key or id), Disabled?} }
function Shell:SetTabs(tabs)
	for _, b in self._tabButtons do
		b:Destroy()
	end
	table.clear(self._tabButtons)
	self._tabs, self._tabState = tabs, {}
	for i, tab in tabs do
		local btn = make("ImageButton", {
			Name = "Tab" .. i,
			BackgroundTransparency = 1,
			LayoutOrder = i,
			Size = UDim2.fromOffset(254, 54),
			ZIndex = Z + 4,
		}, self.TabBar)
		local art = make("Frame", {
			Name = "Art",
			BackgroundColor3 = Color3.new(1, 1, 1), -- the gradient carries the colour
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(254, 54),
			ZIndex = Z + 4,
		}, btn)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, art)
		make("UIGradient", { Rotation = 90 }, art)
		local rim = make("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, art)
		rim:SetAttribute("Rim", 2)
		self._tabButtons[i] = btn
		Parts.interact(btn, function(state)
			self._tabState[i] = state
			if self._tabButtons[i] == btn then
				self:_skinTab(i)
			end
		end)
		local row = make("Frame", {
			Name = "Row",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 0.5),
			Size = UDim2.fromScale(1, 1),
			ZIndex = Z + 5,
		}, btn)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}, row)
		local icon = make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(30, 30),
			LayoutOrder = 1,
			ZIndex = Z + 6,
		}, row)
		if tab.Icon then
			Parts.image(icon, tab.Icon)
		end
		local label = Parts.text(row, {
			Name = "Label",
			Text = tab.Label,
			TextSize = 24,
			LayoutOrder = 2,
			ZIndex = Z + 6,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 40),
		}, 3)
		make("UISizeConstraint", {}, label) -- caps the width so long labels truncate; the icon+label group stays centred
		table.insert(
			self._conns,
			btn.Activated:Connect(function()
				self:SetTab(i)
			end)
		)
	end
	self._tab = 0
	self:Fit()
end

-- Cheap and idempotent: only the tab sprites change; callbacks fire when the index changes.
function Shell:SetTab(i: number)
	if i == self._tab or not self._tabButtons[i] then
		return
	end
	self._tab = i
	self:_skinTabs()
	for _, cb in self._onTab do
		cb(i)
	end
end

-- Keeps the tab logic (SetTab/GetTab) but drops the visible tab row; the content moves up into its place.
function Shell:HideTabs()
	self._hideTabs = true
	self.TabBar.Visible = false
	self:Fit()
end

function Shell:SetTitle(text: string)
	self._titleText.Text = string.gsub(string.lower(text), "%f[%a]%a", string.upper)
	self:Fit()
end

function Shell:GetTab(): number
	return self._tab
end

function Shell:OnTab(cb)
	table.insert(self._onTab, cb)
end

-- Closes the window when a match starts or the Roblox menu opens; the two connections join the caller's `conns`.
function Shell:AutoClose(conns: { RBXScriptConnection })
	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if self:IsOpen() and snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				self:Close()
			end
		end)
	)
	table.insert(
		conns,
		GuiService.MenuOpened:Connect(function()
			self:Close()
		end)
	)
end

function Shell:OnClose(cb)
	table.insert(self._onClose, cb)
end

-- A second window that takes this one's place (menus never pop up over each other): the X or gamepad B brings this one
-- back, closing this one closes it too. Its Slots.Content is 1068 x 582 design px.
function Shell:Sub(name: string, title: string)
	local host = self
	local child = Shell.new(host.Bag.Parent, {
		fit = host._deps.fit,
		name = name,
		free = true,
		banner = { text = title },
		rainbow = host._deps.rainbow,
		snakeColors = host._deps.snakeColors,
	})
	local action = name .. "Back"
	child.Open = function()
		if child:IsOpen() then
			return
		end
		host.Scaled.Visible = false
		Shell.Open(child)
		ContextActionService:BindActionAtPriority(action, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				child:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	child:OnClose(function()
		ContextActionService:UnbindAction(action)
		host.Scaled.Visible = true
		if host:IsOpen() then
			host:Fit() -- the shared bag row follows the window on screen
		end
	end)
	host:OnClose(function()
		child:Close()
	end)
	table.insert(host._subs, child)
	return child
end

function Shell:IsOpen(): boolean
	return self.Bag.Visible
end

function Shell:Open()
	if self.Bag.Visible then
		return
	end
	UiSounds.MenuOpened()
	self.Bag.Visible = true -- before Fit (same frame, no flash): only a visible menu places the shared bag row
	self:Fit()
	if SettingsLogic.get("reducedMotion") then
		self._pop.Scale = 1
		return
	end
	self._pop.Scale = 0.94
	self._popTween = TweenService:Create(self._pop, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 })
	self._popTween:Play()
end

function Shell:Close()
	if not self.Bag.Visible then
		return
	end
	if self._popTween then
		self._popTween:Cancel()
	end
	self._pop.Scale = 1
	local focused = UserInputService:GetFocusedTextBox()
	if focused and focused:IsDescendantOf(self.Bag) then
		focused:ReleaseFocus()
	end
	self.Bag.Visible = false
	UiSounds.MenuClosed()
	self.CloseButton:SetAttribute("DebugState", nil) -- a hidden Hit may miss MouseLeave: never reopen with the X stuck in Hover / Pressed
	for _, cb in self._onClose do
		cb()
	end
end

function Shell:Destroy()
	for _, child in self._subs do
		child:Destroy()
	end
	table.clear(self._subs)
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self._popTween then
		self._popTween:Cancel()
	end
	self.Bag:Destroy()
end

return Shell
