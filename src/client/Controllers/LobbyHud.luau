-- Lobby HUD (Assets/UI/new/lobby hud/mockup.png): Lv. pill + XP bar, gear, tile grid, coin / gem pills and the 5 deck slots,
-- laid out in design px (1672x941) under one UIScale (no Init/Start). Menu open: the coin / gem row and the slots move down and the slots shrink.
-- LobbyHud.build(parent, { open = (panel, tab?) -> (), toast = (text) -> () }) -> hud; hud:SetGold(n), hud:SetGems(n), hud:SetXp(level, into, need),
-- hud:SetDeck(ids), hud:SetBagMode(on, menu), hud:GetBagInsets(). cb.key(name): the tile's keyboard shortcut was pressed.

local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NumberFormat"))
local CurrencyPicker = require(script.Parent.CurrencyPicker)
local Scroller = require(script.Parent.Scroller)
local Sprites = require(script.Parent.Sprites)
local SharedSprites = require(script.Parent.SharedSprites)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local UiKit = require(script.Parent.UiKit)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local RarityCell = require(script.Parent.RarityCell)
local TraitVisual = require(script.Parent.TraitVisual)
local UnlockDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UnlockDefs"))
local UnlockLooks = require(script.Parent.UnlockLooks)
local Parts = require(script.Parent.Bag.Parts) -- RarityColor: the Bag's rarity palette

local make = UiKit.make
local FONT = Enum.Font.FredokaOne
local WHITE = UiKit.WHITE
local STROKE = Color3.fromRGB(9, 14, 24) -- near-black outline on all HUD text
local DESIGN = Vector2.new(1672, 941)

-- Sampled from the mockup: dark translucent pills, navy XP track, purple fill.
local PILL = Color3.fromRGB(36, 35, 42)

-- Measured on the mockup (design px). Tiles: export px x 0.389 (80 x 84 on screen), never upscaled past native.
local NATIVE = { -- export size per HUD sprite (manifest.json)
	Shop = { 206, 215 },
	Roll = { 202, 215 },
	Bag = { 201, 214 },
	Play = { 201, 215 },
	Codes = { 201, 215 },
	Daily = { 203, 216 },
	Quests = { 203, 216 },
	Gear = { 166, 162 },
	Plus = { 187, 187 },
	Slot = { 244, 249 },
	SlotGlow = { 251, 255 },
}
-- Menu cells are the hotbar slot's size (OPEN.slot wide, Slot aspect), 12 apart, 20 from the edge. Rows after the wide Shop: { HUD name, label }.
local CELL_W = 100
local CELL_H = math.floor(CELL_W * NATIVE.Slot[2] / NATIVE.Slot[1] + 0.5)
local CELL_GAP, CELL_MARGIN, SHOP_H = 12, 20, 84
local DAILY_H, DAILY_TIMER = 62, 30 -- the wide Daily Rewards under the rows, its countdown below it (the owner's reference)
local LEFT_ROWS = {
	{ { "Bag", "Dice" }, { "Play", "Play" } },
	{ { "Roll", "Items" }, { "Quests", "Quests" } },
	{ { "Areas", "Areas" }, { "Guide", "Guide" } },
}
local RIGHT = { { "Pass", "Pass" }, { "Codes", "Codes" }, { "Index", "Index" }, { "Profile", "Profile" } } -- one column; Pass only while the Odyssey Pass runs (SetPass)
-- Keyboard shortcuts, printed on their tiles (the owner: only these three).
local KEYS = {
	Shop = Enum.KeyCode.F,
	Bag = Enum.KeyCode.H,
	Roll = Enum.KeyCode.J, -- the Items tile
}
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 230, 40)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 190, 40)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 60, 150)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(70, 120, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 230, 40)), -- ends where it starts: the spin has no seam
})
local CELL_HUE = { -- rim colour per cell (reference); Shop is the rainbow
	Bag = Color3.fromRGB(255, 200, 60),
	Play = Color3.fromRGB(255, 110, 110),
	Roll = Color3.fromRGB(120, 235, 120),
	Quests = Color3.fromRGB(255, 170, 70),
	Profile = Color3.fromRGB(100, 170, 255),
	Guide = Color3.fromRGB(255, 205, 70),
	Codes = Color3.fromRGB(70, 200, 255),
	Daily = Color3.fromRGB(255, 62, 100),
	Areas = Color3.fromRGB(50, 215, 200),
	Index = Color3.fromRGB(255, 105, 175),
	Pass = Color3.fromRGB(225, 40, 50),
}
local GEAR_RIGHT, GEAR_Y = 64.5, 51 -- gear centre: from the right edge / the top

-- Closed / menu open: coin row centre and slot centre as distance above the bottom edge, slot width, slot pitch.
-- Closed uses the menu-open look too, so the bottom row never shifts when a menu opens.
local OPEN = { row = 182, deck = 84, slot = 100, pitch = 116 } -- 26 px higher than the old look: the XP bar runs along the bottom edge
local CLOSED = OPEN
-- The Shell window (1112x666) sits at y 86..752 at 941 tall: its region ends 103 design px above the bottom.
local WINDOW_BOTTOM_GAP, WINDOW_LEFT = 103, 274
local XP_PRIZE = 52 -- the next level's reward at the end of it (design px)
local XP_W, XP_H, XP_GAP = 500, 12, 8 -- about the hotbar width; thin, as in the reference -- the XP bar along the bottom edge (design px): width, height, gap under it

local LobbyHud = {}
LobbyHud.__index = LobbyHud

-- One Heartbeat for every looping HUD effect (it used to be a dozen). `always` runs each frame (number scrollers: display state must
-- keep stepping); `fast` runs each frame and `slow` ~20 Hz, both only while the HUD is on screen (not hidden by a menu, not in a match).
local SLOW_STEP = 1 / 20
local always, fast, slow = {}, {}, {}
local hudGui: Frame? -- set by build
local beatConn: RBXScriptConnection?
local slowAcc = 0

local function hudShown(): boolean
	local h = hudGui
	if not (h and h.Visible) then
		return false
	end
	local p = h.Parent
	return p ~= nil and (not p:IsA("GuiObject") or p.Visible)
end

local function beat(dt: number)
	local now = os.clock()
	for _, fn in always do
		fn(dt, now)
	end
	if not hudShown() then
		return
	end
	for _, fn in fast do
		fn(dt, now)
	end
	slowAcc += dt
	if slowAcc >= SLOW_STEP then
		slowAcc %= SLOW_STEP
		for _, fn in slow do
			fn(now)
		end
	end
end

local function register(list, fn)
	table.insert(list, fn)
	if not beatConn then
		beatConn = RunService.Heartbeat:Connect(beat)
	end
end

-- The Shop icon's diagonal rainbow: 64 phases built on first use and reused (no per-frame ColorSequence).
local SWEEP_PHASES = 64
local sweepCache = {}
local function sweepColors(now: number): ColorSequence
	local i = math.floor(((now * 0.35) % 1) * SWEEP_PHASES)
	local cs = sweepCache[i]
	if not cs then
		local phase, keys = i / SWEEP_PHASES, table.create(9)
		for k = 1, 9 do
			local t = (k - 1) / 8
			keys[k] = ColorSequenceKeypoint.new(t, Color3.fromHSV((t - phase) % 1, 0.7, 1))
		end
		cs = ColorSequence.new(keys)
		sweepCache[i] = cs
	end
	return cs
end

-- 2450 -> "2,450"; from 10,000,000 up 12.3M / 1.2B (decimal drops when 0, rounded down).
local function formatGold(value: number?): string
	local n = math.max(0, math.floor(value or 0))
	if n < 1e7 then
		return NumberFormat.Commas(n)
	end
	local div, suffix = 1e6, "M"
	if n >= 1e9 then
		div, suffix = 1e9, "B"
	end
	local tenths = math.floor(n / div * 10) / 10
	return (if tenths >= 100 or tenths % 1 == 0 then ("%d"):format(tenths) else ("%.1f"):format(tenths)) .. suffix
end

local function text(props, parent)
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or WHITE
	local stroke = props.StrokeColor or STROKE
	props.StrokeColor = nil
	local l = make("TextLabel", props, parent)
	make("UIStroke", { Color = stroke, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, l)
	return l
end

local function corner(inst, radius)
	make("UICorner", { CornerRadius = radius }, inst)
end

local function size(name: string, k: number): UDim2
	local n = NATIVE[name]
	return UDim2.fromOffset(n[1] * k, n[2] * k)
end

-- Tile / gear button: a transparent hit box with the whole art inside. Normal, hover (scale), pressed (scale + dim), disabled (grey).
local function artButton(parent, o)
	local btn = make("ImageButton", {
		Name = o.Name,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = o.Position,
		Size = UDim2.fromOffset(o.Hit, o.Hit),
		ZIndex = 2,
	}, parent)
	local art = make("ImageLabel", {
		Name = "Art",
		BackgroundTransparency = 1,
		Image = Sprites.Hud[o.Name],
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size(o.Name, o.K),
		ZIndex = 3,
	}, btn)
	local scale = make("UIScale", {}, art)
	UiKit.wire(btn, function(state)
		UiKit.feel(art, scale, state, btn.Interactable)
	end)
	btn.Activated:Connect(o.OnClick)
	return btn
end

-- Menu cell (reference): dark patterned cell in a coloured rim, icon over a bottom label. Placeholder icon (the label's first letter)
-- until Sprites.HudIcon[name] has an id. Hover / press scale the whole cell.
local function cell(parent, o)
	local wide = o.Size.X > CELL_W * 1.5
	local hue = CELL_HUE[o.Name] or Color3.fromRGB(255, 255, 255)
	local btn = make("ImageButton", {
		Name = o.Name,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Position = o.Position,
		Size = UDim2.fromOffset(o.Size.X, o.Size.Y),
		ZIndex = 2,
	}, parent)
	local art = make("Frame", { -- centred: UIScale grows a frame about its anchor, so hover grows outward evenly
		Name = "Art",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
	}, btn)
	local scale = make("UIScale", {}, art)
	local rim = make("Frame", { Name = "Rim", BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, art)
	corner(rim, UDim.new(0, 16))
	make("UIStroke", { Color = STROKE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, rim)
	if o.Name == "Shop" then
		local spin = make("UIGradient", { Color = RAINBOW }, rim)
		register(slow, function(now) -- the colours snake around the border
			spin.Rotation = (now * 120) % 360
		end)
	else
		local pal = RarityCell.palette(hue)
		make("UIGradient", { Color = ColorSequence.new(pal.Rim[2], pal.Rim[1]), Rotation = 90 }, rim)
	end
	local tint = make("Frame", {
		Name = "Tint",
		BackgroundColor3 = WHITE,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -8, 1, -8),
		ZIndex = 4,
	}, rim)
	corner(tint, UDim.new(0, 12))
	local fill = RarityCell.palette(if o.Name == "Shop" then Color3.fromRGB(150, 70, 235) else hue).Fill
	make("UIGradient", { Color = ColorSequence.new(fill[2], fill[1]), Rotation = 45 }, tint)
	local pattern = make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = RarityCell.PatternImage,
		ImageTransparency = 0.72,
		ScaleType = Enum.ScaleType.Stretch,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 5,
	}, tint)
	corner(pattern, UDim.new(0, 12))
	local id = Sprites.HudIcon[o.Name]
	local iconPos = if wide then UDim2.fromScale(0.2, 0.5) else UDim2.fromScale(0.5, 0.43) -- exactly centred across; up a touch for the label
	local wideIcon = math.min(74, o.Size.Y - 8)
	local iconSize = if wide then UDim2.fromOffset(wideIcon, wideIcon) else UDim2.fromOffset(80, 80)
	local lifted -- the art icon: it tilts up and to the right on hover
	if id and id ~= "" then
		local icon = make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Image = id,
			ImageColor3 = if o.Name == "Shop" then WHITE else hue:Lerp(WHITE, 0.3), -- the icons are grey: the cell's hue colours them
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = iconPos,
			Size = iconSize,
			ZIndex = 7,
		}, art)
		lifted = icon
		if o.Name == "Shop" then -- rainbow that runs diagonally, top left to bottom right
			local sweep = make("UIGradient", { Rotation = 45 }, icon)
			sweep.Color = sweepColors(os.clock())
			register(slow, function(now)
				sweep.Color = sweepColors(now)
			end)
		end
	else -- placeholder: a soft rounded square in the rim colour with the first letter
		local ph = make("Frame", {
			Name = "Icon",
			BackgroundColor3 = hue,
			BackgroundTransparency = 0.45,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = iconPos,
			Size = iconSize,
			ZIndex = 7,
		}, art)
		corner(ph, UDim.new(0, 14))
		text({ Text = string.sub(o.Label, 1, 1), TextSize = 38, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, ph)
	end
	text({
		Name = "Label",
		Text = o.Label,
		TextSize = if wide then Parts.fitSize(o.Label, o.Size.X * 0.6, 40, 16) else 22,
		AnchorPoint = if wide then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 1),
		Position = if wide then UDim2.fromScale(0.65, 0.5) else UDim2.new(0.5, 0, 1, -4),
		Size = if wide then UDim2.fromScale(0.62, 0.6) else UDim2.new(1, -6, 0, 26),
		ZIndex = 9,
	}, art)
	local key = KEYS[o.Name]
	if key then -- a small key cap in the top right corner; hidden without a keyboard (LobbyHud.build)
		local cap = make("Frame", {
			Name = "Key",
			BackgroundColor3 = hue:Lerp(STROKE, 0.35), -- the lip under the face
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -9, 0, 9),
			Size = UDim2.fromOffset(24, 26),
			ZIndex = 12,
		}, art)
		corner(cap, UDim.new(0, 7))
		make("UIStroke", { Color = STROKE, Thickness = 2 }, cap)
		local face = make("Frame", { BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 1, -4), ZIndex = 13 }, cap)
		corner(face, UDim.new(0, 7))
		make("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(78, 80, 98), Color3.fromRGB(40, 41, 54)),
			Rotation = 90,
		}, face)
		make("TextLabel", {
			BackgroundTransparency = 1,
			Font = FONT,
			Text = key.Name,
			TextColor3 = WHITE,
			TextSize = 18,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 14,
		}, face)
	end
	UiKit.wire(btn, function(state)
		scale.Scale = if state == "Pressed" then 0.93 elseif state == "Hover" then 1.07 else 1
		if lifted then
			local on = state ~= "Normal"
			TweenService:Create(lifted, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
				Rotation = if on then 8 else 0,
				Position = iconPos - (if on then UDim2.fromOffset(0, 4) else UDim2.new()),
			}):Play()
		end
	end)
	btn.Activated:Connect(o.OnClick)
	return btn
end

-- Coin / gem box: icon over a dark pill that starts at the icon's centre; the pill grows with the number.
-- palette = { top, bottom, glow }: the number is a vertical gradient with a faint glow of the same hue (no background frame).
local function counter(parent, order, name, icon, iconSize: Vector2, palette)
	local box = make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		LayoutOrder = order,
		ZIndex = 2,
	}, parent)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, -iconSize.X / 2),
	}, box)
	make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = icon,
		ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromOffset(iconSize.X, iconSize.Y),
		LayoutOrder = 1,
		ZIndex = 4,
	}, box)
	local pill = make("Frame", {
		Name = "Pill",
		BackgroundColor3 = PILL,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 32),
		LayoutOrder = 2,
		ZIndex = 3,
	}, box)
	corner(pill, UDim.new(0.5, 0))
	make("UIPadding", { PaddingLeft = UDim.new(0, iconSize.X / 2 + 12), PaddingRight = UDim.new(0, 16) }, pill)
	local pad = iconSize.X / 2 + 12
	local function halo(label: string, col: Color3, tr: number, pos: UDim2, dim: UDim2, z: number) -- soft glow image (RarityCell.glow's art)
		local g = RarityCell.glow(pill, col, 0, z)
		g.Name, g.ImageTransparency, g.AnchorPoint, g.Position, g.Size = label, tr, Vector2.new(0.5, 0.5), pos, dim
	end
	halo(
		"IconGlow",
		palette[3],
		0.35,
		UDim2.new(0, -pad, 0.5, 0),
		UDim2.fromOffset(72, 72), -- one size for every currency: a bigger icon (the crystal) must not smear the glow
		3
	) -- the icon's colour
	halo("TextGlow", Color3.new(0, 0, 0), 0.3, UDim2.fromScale(0.5, 0.5), UDim2.new(1, 34, 0, 52), 4) -- black, for contrast behind the number
	local value = text({
		Name = "Value",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 32),
		TextSize = 25, -- FredokaOne renders ~0.7 of its nominal size
		ZIndex = 5,
	}, pill)
	make("UIGradient", { Color = ColorSequence.new(palette[1], palette[2]), Rotation = 90 }, value)
	make(
		"UIStroke",
		{ Color = palette[3], Thickness = 5, Transparency = 0.72, LineJoinMode = Enum.LineJoinMode.Round },
		value
	) -- the glow
	local reach = iconSize.X / 2 + 12 -- the line starts under the icon and runs to the end of the number
	local line = make("Frame", { -- thin underline in the number's colours, fading out to the right (reference)
		Name = "Underline",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Position = UDim2.new(0, -reach, 1, 5),
		Size = UDim2.new(1, reach, 0, 3),
		ZIndex = 4,
	}, value)
	corner(line, UDim.new(0.5, 0))
	make("UIGradient", {
		Color = ColorSequence.new(palette[3], palette[2]),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.6, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, line)
	return value
end

function LobbyHud.build(parent, cb)
	local self = setmetatable({}, LobbyHud)
	local open = cb.open

	local hud = make("Frame", { Name = "Hud", BackgroundTransparency = 1 }, parent)
	self.Hud = hud
	hudGui = hud
	local uiScale = make("UIScale", {}, hud)
	self.UiScale = uiScale
	local function rescale()
		local screen = UiKit.screenSize(parent)
		if screen.X <= 0 or screen.Y <= 0 then
			return
		end
		local s = math.min(screen.X / DESIGN.X, screen.Y / DESIGN.Y)
		-- Phone floor: tiles stay ~40 px, the regions still clear each other down to 568x276.
		if screen.Y < UiKit.PHONE_H then
			s = math.max(s, 0.5)
		end
		s = math.min(s, 1.5)
		-- Settings UI Scale: desktop only, phones are already at the touch-size floor (same rule as Shell).
		if screen.Y >= UiKit.PHONE_H then
			s *= SettingsLogic.get("uiScale") / 100
		end
		uiScale.Scale = s
		hud.Size = UDim2.fromScale(1 / s, 1 / s)
		if self.BagOn then
			self:SetBagMode(true, self.BagMenu) -- re-apply the phone rule after a resize/rotation
		end
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	parent:GetAttributeChangedSignal("EmulateSize"):Connect(rescale)
	-- Registered before any menu Shell, so the insets they read are already rescaled.
	hud.Destroying:Connect(SettingsLogic.onChanged(function(id)
		if id == "uiScale" then
			rescale()
		end
	end))
	rescale()

	-- Left: the wide Shop on top, then two cells per row. Right: one column. Each cell is the hotbar slot's size.
	local block =
		Vector2.new(2 * CELL_W + CELL_GAP, SHOP_H + #LEFT_ROWS * (CELL_H + CELL_GAP) + CELL_GAP + DAILY_H + DAILY_TIMER)
	local function column(name, anchorX, x, w, h)
		local f = make("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(anchorX, 0.5),
			Position = UDim2.new(anchorX, x, 0.5, 0),
			Size = UDim2.fromOffset(w, h),
		}, hud)
		return f
	end
	local grid = column("LeftGrid", 0, CELL_MARGIN, block.X, block.Y)
	self.LeftGrid = grid
	local rightH = #RIGHT * (CELL_H + CELL_GAP) - CELL_GAP
	local rightCol = column("RightCol", 1, -CELL_MARGIN, CELL_W, rightH)
	local buttons = {}
	local function addCell(holder, name, label, x, y, w, h)
		buttons[name] = cell(holder, {
			Name = name,
			Label = label,
			Position = UDim2.fromOffset(x, y),
			Size = Vector2.new(w, h),
			OnClick = function()
				open(name)
			end,
		})
	end
	addCell(grid, "Shop", "Shop", 0, 0, block.X, SHOP_H)
	for r, rowNames in LEFT_ROWS do
		for c, entry in rowNames do
			local x, y = (c - 1) * (CELL_W + CELL_GAP), SHOP_H + CELL_GAP + (r - 1) * (CELL_H + CELL_GAP)
			addCell(grid, entry[1], entry[2], x, y, CELL_W, CELL_H)
		end
	end
	local dailyY = SHOP_H + CELL_GAP + #LEFT_ROWS * (CELL_H + CELL_GAP)
	addCell(grid, "Daily", "Daily Rewards", 0, dailyY, block.X, DAILY_H)
	self.DailyTimer = text({
		Name = "DailyTimer",
		TextSize = 22,
		Position = UDim2.fromOffset(0, dailyY + DAILY_H + 3),
		Size = UDim2.fromOffset(block.X, DAILY_TIMER - 4),
		TextColor3 = Color3.fromRGB(255, 176, 190),
		ZIndex = 3,
	}, grid)
	for r, entry in RIGHT do
		addCell(rightCol, entry[1], entry[2], 0, (r - 1) * (CELL_H + CELL_GAP), CELL_W, CELL_H)
	end
	local keys = make("InputContext", { Name = "LobbyKeys" }, hud)
	for name, code in KEYS do
		local action = make("InputAction", { Name = name, Type = Enum.InputActionType.Bool }, keys)
		make("InputBinding", { KeyCode = code }, action)
		action.Pressed:Connect(function()
			if hudShown() and not UserInputService:GetFocusedTextBox() then
				cb.key(name)
			end
		end)
	end
	local function showKeys()
		local on = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		for name in KEYS do
			buttons[name].Art.Key.Visible = on
		end
	end
	local inputConn = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showKeys)
	hud.Destroying:Connect(function()
		inputConn:Disconnect()
	end)
	showKeys()
	local quests = buttons.Quests
	local gear = artButton(hud, {
		Name = "Gear",
		K = 52 / NATIVE.Gear[1], -- 52 x 51 on screen
		Hit = 88,
		Radius = 12,
		Position = UDim2.new(1, -GEAR_RIGHT, 0, GEAR_Y),
		OnClick = function()
			open("Settings")
		end,
	})
	buttons.Settings = gear
	-- Top-right inlet bar in Roblox's own topbar look (dark translucent capsules): event + timer, player list, update, settings.
	local BAR_H, BAR_INK, BAR_ALPHA = 54, Color3.fromRGB(12, 12, 14), 0.12 -- darker than before: Roblox's own top bar is nearly black
	local BAR_FONT = Enum.Font.GothamBold
	local bar = make("Frame", {
		Name = "TopBar",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0, GEAR_Y - 5), -- 5 up: level with Roblox's own buttons on the left
		Size = UDim2.fromOffset(0, BAR_H),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 2,
	}, hud)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, bar)
	local barScale = make("UIScale", {}, bar)
	local function fitBar() -- Roblox's top bar is 58 px at 1x: buttons 44 px tall, 12 px down and 12 px in from the edge, all scaling together
		local inset = GuiService.TopbarInset.Height
		local k = (if inset > 0 then inset else 58) / 58 -- Roblox's own scale on this screen
		barScale.Scale = math.clamp(44 * k / (BAR_H * uiScale.Scale), 0.3, 2)
		bar.Position = UDim2.new(1, -12 * k / uiScale.Scale, 0, 34 * k / uiScale.Scale)
	end
	uiScale:GetPropertyChangedSignal("Scale"):Connect(fitBar)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitBar)
	fitBar()
	local function capsule(class, name, order)
		local c = make(class, {
			Name = name,
			BackgroundColor3 = BAR_INK,
			BackgroundTransparency = BAR_ALPHA,
			Size = UDim2.fromOffset(0, BAR_H),
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = order,
			ZIndex = 2,
		}, bar)
		if class == "TextButton" then
			c.Text, c.AutoButtonColor = "", false
		end
		corner(c, UDim.new(0.5, 0))
		make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, c)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
		}, c)
		return c
	end
	local function barIcon(host, image, px)
		return make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = image,
			Size = UDim2.fromOffset(px, px),
			LayoutOrder = 1,
			ZIndex = 3,
		}, host)
	end
	local function barLabel(host, props)
		props.BackgroundTransparency = 1
		props.Font = BAR_FONT
		props.AutomaticSize = Enum.AutomaticSize.XY
		props.TextXAlignment = Enum.TextXAlignment.Left
		props.ZIndex = 3
		return make("TextLabel", props, host)
	end
	-- Event: hidden until hud:SetEvent(name, endsAtEpoch) is called.
	local eventPill = capsule("Frame", "Event", 1)
	eventPill.Visible = false
	barIcon(eventPill, Sprites.TopBar.Timer, 32)
	local eventText = make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		LayoutOrder = 2,
		ZIndex = 3,
	}, eventPill)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, eventText)
	local eventName =
		barLabel(eventText, { LayoutOrder = 1, TextSize = 13, TextColor3 = Color3.fromRGB(190, 150, 255) })
	local eventTimer = barLabel(eventText, { LayoutOrder = 2, TextSize = 19, TextColor3 = WHITE, RichText = true })
	self._event = { Pill = eventPill, Name = eventName, Timer = eventTimer }
	local function round(name, order, image) -- a capsule as wide as it is tall, its icon in the middle
		local b = capsule("TextButton", name, order)
		b.AutomaticSize = Enum.AutomaticSize.None
		b.Size = UDim2.fromOffset(BAR_H, BAR_H)
		b:FindFirstChildOfClass("UIPadding"):Destroy()
		b:FindFirstChildOfClass("UIListLayout"):Destroy()
		local icon = barIcon(b, image, 32)
		icon.AnchorPoint, icon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		return b
	end
	-- Player list (the custom TabList).
	local players = round("Players", 2, Sprites.TopBar.Players)
	players.Activated:Connect(function()
		require(script.Parent.TabList).Toggle()
	end)
	-- Update notes.
	local update = round("Update", 3, Sprites.TopBar.Megaphone)
	update.Activated:Connect(function()
		cb.open("UpdateLog")
	end)
	-- Settings: the existing gear, moved into the bar.
	gear.Parent = bar
	gear.Size = UDim2.fromOffset(BAR_H, BAR_H)
	gear.LayoutOrder = 4
	gear.BackgroundColor3, gear.BackgroundTransparency = BAR_INK, BAR_ALPHA
	corner(gear, UDim.new(0.5, 0))
	gear.Art.Image = Sprites.TopBar.Settings
	gear.Art.Size = UDim2.fromOffset(34, 34)
	for _, b in { players, update, gear } do
		UiKit.wire(b, function(state)
			b.BackgroundColor3 = BAR_INK:Lerp(
				Color3.new(1, 1, 1),
				if state == "Hover" then 0.14 elseif state == "Pressed" then 0.22 else 0
			)
		end)
	end
	-- Starter Pack promo under the right block: a gold pill that opens the Shop's Featured tab while the pack is unbought
	-- (SetStarterOffer shows it; Lobby decides when).
	local promo = make("TextButton", {
		Name = "StarterPromo",
		BackgroundColor3 = Color3.fromRGB(255, 196, 40),
		AutoButtonColor = false,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -(CELL_MARGIN + block.X / 2), 0.5, rightH / 2 + CELL_GAP + 36),
		Size = UDim2.fromOffset(block.X, 72),
		Visible = false,
	}, hud)
	corner(promo, UDim.new(0, 14))
	make("UIStroke", { Color = Color3.fromRGB(120, 60, 10), Thickness = 3 }, promo)
	make("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(255, 226, 90), Color3.fromRGB(255, 150, 30)),
		Rotation = 90,
	}, promo)
	text({
		Text = "STARTER PACK",
		TextSize = 22,
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.new(1, 0, 0, 26),
		ZIndex = 3,
	}, promo)
	text({
		Text = "10K GEMS +",
		TextSize = 19,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		Position = UDim2.fromOffset(0, 33),
		Size = UDim2.new(1, 0, 0, 24),
		ZIndex = 3,
	}, promo)
	promo.Activated:Connect(function()
		open("Shop")
	end)
	self.StarterPromo = promo
	self.Buttons, self.Gear, self.Quests = buttons, gear, quests
	-- Red "!" on a tile's top right corner (hidden until set); a child of the hit box, so hover scale skips it.
	-- The tile itself rises above its neighbours (ZIndex) so the badge is never drawn under them.
	local function makeBadge(tile)
		tile.ZIndex = 10
		local badge = make("Frame", {
			Name = "Badge",
			BackgroundColor3 = Color3.new(1, 1, 1), -- the gradient below carries the red
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -14, 0, 12),
			Size = UDim2.fromOffset(38, 38),
			Visible = false,
			ZIndex = 16,
		}, tile)
		corner(badge, UDim.new(0.5, 0))
		make("UIStroke", { Color = Color3.fromRGB(40, 8, 16), Thickness = 3 }, badge) -- thick dark outline (reference)
		make("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(236, 74, 92), Color3.fromRGB(186, 30, 52)),
			Rotation = 90,
		}, badge)
		local shine = make("Frame", { -- the soft lighter ring just inside the edge
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -6, 1, -6),
			ZIndex = 16,
		}, badge)
		corner(shine, UDim.new(0.5, 0))
		make("UIStroke", { Color = Color3.fromRGB(255, 140, 150), Transparency = 0.5, Thickness = 2 }, shine)
		text({ Size = UDim2.fromScale(1, 1), Text = "!", TextSize = 28, ZIndex = 17 }, badge)
		-- Attention pulse (reference): two red rings swell and fade out while the marker itself swells and settles, ~1.4 s a beat.
		local grow = make("UIScale", {}, badge)
		local rings = {}
		for k = 1, 1 do -- one ring per beat
			local ring = make("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 15,
			}, badge)
			corner(ring, UDim.new(0.5, 0))
			rings[k] = {
				Frame = ring,
				Stroke = make("UIStroke", { Color = Color3.fromRGB(236, 74, 92), Thickness = 3 }, ring),
			}
		end
		local PERIOD, SWELL = 2.2, 0.6 -- one beat; the swell (marker up and back down, rings out and faded) takes this share of it
		register(fast, function(_, now)
			if not badge.Visible then
				return
			end
			local into = (now / PERIOD) % 1
			local swell = math.min(1, into / SWELL) -- 0 -> 1 across the swell, then rest
			grow.Scale = 1 + 0.18 * math.sin(math.pi * swell) -- big, then small again
			for k, r in rings do
				local delay = (k - 1) * 0.45
				local p = math.clamp((swell - delay) / (1 - delay), 0, 1) -- the rings leave with the marker's swell
				r.Frame.Size = UDim2.fromOffset(38 + 64 * p, 38 + 64 * p)
				r.Stroke.Transparency = if p <= 0 or p >= 1 then 1 else p ^ 0.6
			end
		end)
		return badge
	end
	self.QuestBadge = makeBadge(quests)
	self.GuideBadge = makeBadge(buttons.Guide)
	-- A bobbing arrow beside the Guide tile: until the Guide has been opened once, and whenever a Chapter I step waits to be claimed.
	local arrow = make("ImageLabel", {
		Name = "GuideArrow",
		BackgroundTransparency = 1,
		Image = SharedSprites.MenuArrowRight.Image,
		ImageColor3 = Color3.fromRGB(255, 40, 40),
		ScaleType = Enum.ScaleType.Fit,
		Rotation = 180, -- the art points right; this one points left at the tile
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(1, 6, 0.5, 0),
		Size = UDim2.fromOffset(44, 44),
		Visible = false,
		ZIndex = 30,
	}, buttons.Guide)
	register(fast, function(_, now)
		if arrow.Visible then
			-- never over a menu that wants something else pressed; a finished step still points from the menu it was done in
			local hide = self.BagOn and (self.BagMenu == "Guide" or not self.GuideArrowReady)
			arrow.ImageTransparency = if hide then 1 else 0
			arrow.Position = UDim2.new(1, 6 + math.abs(math.sin(now * 4)) * 10, 0.5, 0)
		end
	end)
	self.GuideArrow = arrow
	self.DailyBadge = makeBadge(buttons.Daily)
	self.RightCol, self.PassTile, self.PassBadge = rightCol, buttons.Pass, makeBadge(buttons.Pass)
	self:SetPass(false, false)

	-- XP bar along the bottom edge (below the hotbar): a dark rounded track, an orange fill and "Lvl N (into/need XP)" centred.
	-- One hit box opens Profile. XpBar is also where XP reward icons fly to.
	local xp = make("TextButton", {
		Name = "XpBar",
		BackgroundColor3 = Color3.fromRGB(28, 28, 32),
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -XP_GAP),
		Size = UDim2.fromOffset(XP_W, XP_H),
		ZIndex = 2,
	}, hud)
	corner(xp, UDim.new(0.5, 0))
	make(
		"UIStroke",
		{ Color = Color3.fromRGB(8, 8, 10), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		xp
	) -- the thick black outline
	xp.Activated:Connect(function()
		open("Profile")
	end)
	self.XpBar = xp
	-- The fill is a pill with a round right end; below one cap's width it stays a circle instead of squashing.
	self.XpFill = make("Frame", {
		Name = "Fill",
		BackgroundColor3 = Color3.new(1, 1, 1), -- the gradient below carries the colour
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		Visible = false,
		ZIndex = 3,
	}, xp)
	corner(self.XpFill, UDim.new(0.5, 0))
	make("UISizeConstraint", { MinSize = Vector2.new(XP_H, 0) }, self.XpFill)
	make("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(255, 226, 90), Color3.fromRGB(255, 130, 20)),
		Rotation = 90,
	}, self.XpFill)
	for i = 1, 3 do -- the segment dividers
		make("Frame", {
			Name = "Tick",
			BackgroundColor3 = Color3.fromRGB(8, 8, 10),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(i / 4, 0),
			Size = UDim2.new(0, 2, 1, 0),
			ZIndex = 4,
		}, xp)
	end
	self.XpLabel = text({
		Name = "XpLabel",
		Text = "LVL \u{2014}",
		TextSize = 26, -- bigger than the bar: the text overflows it, outlined (reference)
		Size = UDim2.fromScale(1, 1),
		ZIndex = 6,
	}, xp)
	self.XpPrize = make("Frame", {
		Name = "Prize",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(1, 40, 1, 0),
		Size = UDim2.fromOffset(XP_PRIZE, XP_PRIZE),
		ZIndex = 4,
	}, xp)
	self.XpFraction = 0 -- until the first Meta (SetXp): 0 fill (hidden)

	-- Coin / gem row (bottom centre): one hit box opens Profile.
	local currencies = make("TextButton", {
		Name = "Currencies",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 88),
		ZIndex = 1,
	}, hud)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 51),
	}, currencies)
	currencies.Activated:Connect(function()
		open("Profile")
	end)
	self.Currencies = currencies
	self.GoldLabel = counter(currencies, 1, "Gold", Sprites.Coin, Vector2.new(42, 43), {
		Color3.fromRGB(255, 244, 140),
		Color3.fromRGB(255, 170, 30),
		Color3.fromRGB(255, 190, 60),
	})
	self.GemLabel = counter(currencies, 2, "Gems", Sprites.Gem, Vector2.new(42, 41), {
		Color3.fromRGB(206, 150, 255),
		Color3.fromRGB(150, 70, 235),
		Color3.fromRGB(176, 100, 255),
	})
	self.GemLabel.Text = "\u{2014}" -- until the first Meta (SetGems)
	self.CrystalLabel = counter(
		currencies,
		3,
		"TraitCrystals",
		Sprites.TraitCrystal,
		Vector2.new(50, 50),
		{ -- the star is thinner than the coin and gem: drawn larger to read the same
			Color3.fromRGB(255, 232, 110), -- the star's yellow top to its pink bottom; the glow is the orange between
			Color3.fromRGB(255, 70, 150),
			Color3.fromRGB(255, 120, 60),
		}
	)
	self.CrystalLabel.Text = "\u{2014}" -- until the first Meta (SetTraitCrystals)
	self.TokenLabel = counter(currencies, 4, "RaidTokens", Sprites.RaidToken, Vector2.new(42, 42), {
		Color3.fromRGB(255, 190, 170),
		Color3.fromRGB(235, 45, 45),
		Color3.fromRGB(230, 40, 40),
	})
	self.LapisLabel = counter(currencies, 5, "Lapis", Sprites.Lapis, Vector2.new(42, 42), {
		Color3.fromRGB(170, 205, 255),
		Color3.fromRGB(45, 95, 215),
		Color3.fromRGB(70, 130, 255),
	})
	self.Picker = CurrencyPicker.build(currencies, {
		{ Id = "showGold", Name = "Gold", Icon = Sprites.Coin, Box = currencies.Gold },
		{ Id = "showGems", Name = "Gems", Icon = Sprites.Gem, Box = currencies.Gems },
		{
			Id = "showTraitCrystals",
			Name = "Trait Crystals",
			Icon = Sprites.TraitCrystal,
			Box = currencies.TraitCrystals,
		},
		{
			Id = "showRaidTokens",
			Name = "Raid Tokens",
			Icon = Sprites.RaidToken,
			Box = currencies.RaidTokens,
			Hide0 = true,
		},
		{ Id = "showLapis", Name = "Lapis", Icon = Sprites.Lapis, Box = currencies.Lapis, Hide0 = true },
	})
	-- Gem bonus tag (Premium / VIP): "+N%" on the pill's top right, hidden until Meta says there is one (SetGemBonus).
	self.GemBonusTag = text({
		Name = "GemBonus",
		Text = "",
		TextSize = 20,
		TextColor3 = Color3.fromRGB(120, 255, 130),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -2, 0, 4),
		Size = UDim2.fromOffset(60, 22),
		Visible = false,
		ZIndex = 8,
	}, self.GemLabel.Parent.Parent:FindFirstChild("Icon")) -- the gem icon: the tag sits on its top right
	self.GoldLabel.Text = formatGold(0)
	-- The numbers scroll to the server value (RewardFx drives the climb while icons fly in; spending drops fast).
	-- Hotbar stripes: every filled cell's gradients slide one stripe per 1.3 s (cols set by SetDeck).
	register(slow, function(now)
		local t = now / RarityCell.Period
		for _, fx in self.SlotFx or {} do
			if fx.Tint.Visible and fx.Fill then
				fx.Gradient.Color = RarityCell.stripes(fx.Fill[1], fx.Fill[2], t + fx.Phase)
				fx.StrokeGradient.Color = RarityCell.stripes(fx.Rim[1], fx.Rim[2], t + fx.Phase)
			end
		end
	end)
	self.Scrollers = {
		Coin = Scroller.new(),
		Gem = Scroller.new(),
		Crystal = Scroller.new(),
		RaidToken = Scroller.new(),
		Lapis = Scroller.new(),
		Xp = Scroller.new(0.002),
	}
	self._lastShown = {}
	local numberLabels = { -- hoisted: no per-frame table
		Coin = self.GoldLabel,
		Gem = self.GemLabel,
		Crystal = self.CrystalLabel,
		RaidToken = self.TokenLabel,
		Lapis = self.LapisLabel,
	}
	register(always, function(dt, now)
		for kind, label in numberLabels do
			local value = self.Scrollers[kind]:Step(dt, now)
			if value then
				local n = math.floor(value + 0.5)
				if n ~= self._lastShown[kind] then
					self._lastShown[kind] = n
					label.Text = formatGold(n)
				end
			end
		end
		local p = self.Scrollers.Xp:Step(dt, now)
		if p and p ~= self._lastP then
			self:_paintXp(p)
		end
	end)

	-- Deck slots: a zero-size anchor centred above the bottom edge; each slot is placed from its centre.
	local deck = make("Frame", {
		Name = "DeckBar",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
	}, hud)
	self.DeckBar = deck
	self.Slots, self.SlotParts = {}, {}
	self._dragEnd, self._pick, self._ghost, self._onSwap = -math.huge, nil, nil, nil
	for i = 1, 5 do
		local slot = make("ImageButton", {
			Name = "Slot" .. i,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 2,
		}, deck)
		local body = make("Frame", {
			Name = "Body",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5), -- centred so the hover UIScale grows outward evenly
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 3,
		}, slot)
		local bodyScale = make("UIScale", {}, body)
		local frame = make("ImageLabel", {
			Name = "Frame",
			BackgroundTransparency = 1,
			Image = Sprites.Hud.SlotGrey, -- loading until the first Meta (SetDeck)
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 4,
		}, body)
		-- Rarity look of the equipped die (SetDeck): a rim (bright pair of the rarity colour) with the cell (dark pair) inset in it. Both are
		-- plain 45 deg gradients whose stripes (two shades trading places) the Heartbeat below slides top left to bottom right,
		-- by rewriting the colours with a moving phase: it loops with no seam and nothing is rotated or clipped.
		local glow = RarityCell.glow(body, Color3.new(1, 1, 1), 0, 3)
		glow.Visible = false
		local rim = make("Frame", {
			Name = "RarityRim",
			BackgroundColor3 = Color3.new(1, 1, 1),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			ZIndex = 4,
		}, body)
		corner(rim, UDim.new(0, 16))
		local rimGradient = make("UIGradient", { Rotation = 45 }, rim)
		local tint = make("Frame", {
			Name = "RarityTint",
			BackgroundColor3 = Color3.new(1, 1, 1),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -8, 1, -8), -- 4 px rim
			ZIndex = 5,
		}, rim)
		corner(tint, UDim.new(0, 12))
		local tintGradient = make("UIGradient", { Rotation = 45 }, tint)
		local pattern =
			make("ImageLabel", { -- asanoha star pattern (ChatGPT-made, white lines): the reference cells carry one
				Name = "Pattern",
				BackgroundTransparency = 1,
				Image = RarityCell.PatternImage,
				ImageTransparency = 0.72,
				ScaleType = Enum.ScaleType.Stretch,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 6,
			}, tint)
		corner(pattern, UDim.new(0, 12))
		self.SlotFx = self.SlotFx or {}
		self.SlotFx[i] = {
			Frame = frame,
			Tint = rim,
			Glow = glow,
			Gradient = tintGradient,
			StrokeGradient = rimGradient,
			Phase = i * 0.2,
		}
		local level = text({ -- the die's mastery level, top left of the cell
			Name = "DieLevel",
			Text = "",
			RichText = true,
			TextSize = 22, -- the Bag cell's level: same size and place
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(10, 4),
			Size = UDim2.fromOffset(90, 26),
			Visible = false,
			ZIndex = 9,
		}, body)
		self.SlotFx[i].Level = level
		self.SlotFx[i].TraitIcon = TraitVisual.Create(body, UDim2.fromOffset(5, 31), UDim2.fromOffset(36, 36), 9)
		TraitVisual.Set(self.SlotFx[i].TraitIcon, nil)
		local plus = make("ImageLabel", {
			Name = "Plus",
			BackgroundTransparency = 1,
			Image = Sprites.Hud.Plus,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.375, 0.375),
			Visible = false,
			ZIndex = 5,
		}, body)
		local icon = make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.74, 0.74),
			Visible = false,
			ZIndex = 8, -- above the cell pattern (6),
		}, body)
		slot:SetAttribute("Empty", true)
		slot:SetAttribute("Loading", true)
		local refresh = UiKit.wire(slot, function(state)
			local loading = slot:GetAttribute("Loading")
			frame.Image = if loading then Sprites.Hud.SlotGrey else Sprites.Hud.Slot
			UiKit.feel(frame, bodyScale, state, true)
			if loading then -- the grey frame is the loading look: no tint, no hover
				frame.ImageColor3, bodyScale.Scale = WHITE, 1
			end
			plus.Visible = not loading and slot:GetAttribute("Empty") == true
		end)
		slot:GetAttributeChangedSignal("Empty"):Connect(refresh)
		slot:GetAttributeChangedSignal("Loading"):Connect(refresh)
		-- Replace-a-slot mode (the Bag asks for it): a gold ring on every slot.
		local ring = make("Frame", {
			Name = "PickRing",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			ZIndex = 6,
		}, body)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, ring)
		make("UIStroke", { Color = Color3.fromRGB(252, 205, 10), Thickness = 4 }, ring)
		slot.Activated:Connect(function()
			if os.clock() - self._dragEnd < 0.3 then -- the release that dropped a dragged die is not a click
				return
			end
			if self._pick then
				self._pick(i)
			else
				open("Bag", 1)
			end
		end)
		-- Hold (or drag) a filled slot to pick its die up as a ghost; drop it on another slot to swap them.
		slot.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
				return
			end
			if slot:GetAttribute("Empty") or slot:GetAttribute("Loading") or self._ghost then
				return
			end
			self:_armDrag(i, input)
		end)
		self.Slots[i], self.SlotParts[i] = icon, slot
	end
	self:_layoutBottom(CLOSED)
	return self
end

local HOLD_TIME, DRAG_PX = 0.25, 10 -- hold this long, or move this far, with the button down to lift a die

-- A press on filled slot `from`: after HOLD_TIME or DRAG_PX of travel the die lifts as a ghost that follows the pointer.
function LobbyHud:_armDrag(from: number, input: InputObject)
	local startPos = input.Position
	local armed = true
	local conns = {}
	local function stop()
		armed = false
		for _, c in conns do
			c:Disconnect()
		end
	end
	local function lift()
		if not armed then
			return
		end
		stop()
		self:_lift(from, startPos)
	end
	table.insert(
		conns,
		UserInputService.InputChanged:Connect(function(changed)
			local t = changed.UserInputType
			if
				(t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch)
				and (changed.Position - startPos).Magnitude >= DRAG_PX
			then
				lift()
			end
		end)
	)
	table.insert(
		conns,
		UserInputService.InputEnded:Connect(function(ended)
			local t = ended.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				stop()
			end
		end)
	)
	task.delay(HOLD_TIME, lift)
end

function LobbyHud:_lift(from: number, startPos: Vector3)
	local slot, icon = self.SlotParts[from], self.Slots[from]
	if not icon.Visible then
		return
	end
	local root = self.Hud.Parent
	local box = slot.AbsoluteSize
	local origin = slot.AbsolutePosition + box / 2
	local ghost = make("ImageLabel", {
		Name = "DragGhost",
		BackgroundTransparency = 1,
		Image = icon.Image,
		ImageColor3 = icon.ImageColor3,
		ImageTransparency = 0.15,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(box.X * 0.8, box.Y * 0.8),
		ZIndex = 200,
		Active = false,
	}, root)
	icon.ImageTransparency = 0.65 -- the slot the die left shows it faded
	self._ghost = ghost
	local center = origin
	local function place(pos: Vector3)
		center = origin + Vector2.new(pos.X - startPos.X, pos.Y - startPos.Y)
		ghost.Position = UDim2.fromOffset(center.X - root.AbsolutePosition.X, center.Y - root.AbsolutePosition.Y)
	end
	place(startPos)
	local conns = {}
	local function finish(drop: boolean)
		for _, c in conns do
			c:Disconnect()
		end
		ghost:Destroy()
		self._ghost = nil
		icon.ImageTransparency = 0
		self._dragEnd = os.clock()
		if not drop then
			return
		end
		for j, other in self.SlotParts do
			local p, s = other.AbsolutePosition, other.AbsoluteSize
			if
				j ~= from
				and center.X >= p.X
				and center.X <= p.X + s.X
				and center.Y >= p.Y
				and center.Y <= p.Y + s.Y
			then
				if self._onSwap then
					self._onSwap(from, j)
				end
				return
			end
		end
	end
	table.insert(
		conns,
		UserInputService.InputChanged:Connect(function(changed)
			local t = changed.UserInputType
			if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
				place(changed.Position)
			end
		end)
	)
	table.insert(
		conns,
		UserInputService.InputEnded:Connect(function(ended)
			local t = ended.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				finish(true)
			end
		end)
	)
end

-- cb(from, to) when a die is dropped from one filled slot onto another.
function LobbyHud:OnSwap(cb)
	self._onSwap = cb
end

-- cb(slotIndex) takes over slot clicks (the Bag's replace-a-slot flow) and rings the slots; nil restores "click opens the Bag".
function LobbyHud:SetPickMode(cb)
	self._pick = cb
	for _, slot in self.SlotParts do
		local ring = slot:FindFirstChild("PickRing", true)
		if ring then
			ring.Visible = cb ~= nil
		end
	end
end

-- Coin row, deck anchor and the 5 slots for the closed (CLOSED) or menu-open (OPEN) look.
function LobbyHud:_layoutBottom(m)
	self.Currencies.Position = UDim2.new(0.5, 0, 1, -m.row)
	self.DeckBar.Position = UDim2.new(0.5, 0, 1, -m.deck)
	for i, slot in self.SlotParts do
		slot.Size = UDim2.fromOffset(m.slot, m.slot * NATIVE.Slot[2] / NATIVE.Slot[1])
		slot.Position = UDim2.fromOffset((i - 3) * m.pitch, 0)
	end
end

-- Purple fill = the fraction of the track (0 = hidden; at least a round cap wide).
function LobbyHud:_layoutXp()
	local f = self.XpFraction
	self.XpFill.Visible = f > 0
	self.XpFill.Size = UDim2.fromScale(f, 1)
end

-- A menu open: the coin row and the slots move down and the slots shrink (mockups). Phones: the menu takes that strip, so the coin row and slots hide
-- (the six left buttons stay: menus start to their right); they return on close. menu = the HUD button of the open menu.
function LobbyHud:SetBagMode(on: boolean, menu: string?)
	self.BagOn, self.BagMenu = on, menu
	local phone = UiKit.screenSize(self.Hud.Parent).Y < UiKit.PHONE_H
	self:_layoutBottom(if on then OPEN else CLOSED)
	self.Currencies.Visible = not (on and phone)
	self.Picker.SetMenuOpen(on)
	self.DeckBar.Visible = not (on and phone)
	self.XpBar.Visible = not (on and phone)
end

-- Real px (Root space) the menu window must stay clear of: icon columns on the left (the window overlaps column 2's edge as
-- in the mockup), and the bottom (window region ends WINDOW_BOTTOM_GAP design px above the bottom: the mockup's window y 86..752).
function LobbyHud:GetBagInsets()
	local screen, s = UiKit.screenSize(self.Hud.Parent), self.UiScale.Scale
	local grid = self.LeftGrid -- phones: menus start to the right of the left button column, never over it
	local left = grid.AbsolutePosition.X - self.Hud.AbsolutePosition.X + grid.AbsoluteSize.X + 6
	return {
		leftReal = if screen.Y < UiKit.PHONE_H then left else WINDOW_LEFT * s,
		bottomTopReal = if screen.Y < UiKit.PHONE_H then screen.Y else screen.Y - WINDOW_BOTTOM_GAP * s,
		topReal = if screen.Y < UiKit.PHONE_H then math.max(GuiService.TopbarInset.Height, 58) else 0, -- phones: menu windows start below Roblox's 58 px top band (the Update pill and gear live there)
	}
end

function LobbyHud:SetGold(gold: number?)
	if gold == nil then
		self.GoldLabel.Text = formatGold(nil)
		return
	end
	self.Scrollers.Coin:Set(gold, os.clock())
end

-- The red "!" on the Quests tile: shown while `n` > 0 quests are finished.
function LobbyHud:SetQuestBadge(n: number)
	self.QuestBadge.Visible = n > 0
end

-- The Odyssey Pass tile, and the red "!" on it while a level waits to be claimed. Without the tile the others stay centred.
function LobbyHud:SetPass(on: boolean, ready: boolean)
	self.PassTile.Visible, self.PassBadge.Visible = on, ready
	self.RightCol.Position = UDim2.new(1, -CELL_MARGIN, 0.5, if on then 0 else -(CELL_H + CELL_GAP) / 2)
end

-- The Daily Rewards button: the red "!" and "Ready to claim!", or the time left until `nextAt` (os.time; nil = the whole week is claimed).
function LobbyHud:SetDaily(ready: boolean, nextAt: number?)
	self.DailyBadge.Visible = ready
	self._daily = { Ready = ready, NextAt = nextAt }
	if self._dailyLoop == nil then
		self._dailyLoop = task.spawn(function()
			while self.Hud.Parent do
				self:_paintDaily()
				task.wait(1)
			end
		end)
	end
	self:_paintDaily()
end

function LobbyHud:_paintDaily()
	local d = self._daily
	local left = if d.NextAt then math.max(0, d.NextAt - os.time()) else 0
	self.DailyTimer.Text = if d.Ready
		then "Ready to claim!"
		elseif left > 0 then ("Next in %dh %02dm %02ds"):format(left // 3600, left % 3600 // 60, left % 60)
		else ""
end

-- The red "!" on the Guide tile: shown while a guide step's reward is waiting to be claimed.
function LobbyHud:SetGuideArrow(on: boolean, ready: boolean)
	self.GuideArrow.Visible = on or ready
	self.GuideArrowReady = ready
end

function LobbyHud:SetGuideBadge(on: boolean)
	self.GuideBadge.Visible = on
end

-- `bonus` = Meta.GemBonus { Total, Sources }: the percent extra run gems earned (Roblox Premium, VIP); hidden at 0 or nil.
function LobbyHud:SetGemBonus(bonus: any)
	local total = if type(bonus) == "table" and type(bonus.Total) == "number" then bonus.Total else 0
	self.GemBonusTag.Visible = total > 0
	self.GemBonusTag.Text = `+{total}%`
end

-- Event capsule in the top bar: name + live countdown to endsAt (os.time epoch); nil name hides it.
function LobbyHud:SetEvent(name: string?, endsAt: number?)
	local e = self._event
	e.EndsAt = endsAt
	e.Name.Text = string.upper(name or "")
	e.Active = name ~= nil and endsAt ~= nil
	if e.Active and not e.Loop then
		e.Loop = task.spawn(function()
			while self.Hud.Parent do
				local left = if e.EndsAt then e.EndsAt - os.time() else 0
				e.Pill.Visible = e.Active and left > 0
				if left > 0 then
					local t = if left >= 86400
						then ("%dd %dh"):format(left // 86400, left % 86400 // 3600)
						elseif left >= 3600 then ("%dh %dm"):format(left // 3600, left % 3600 // 60)
						else ("%dm %ds"):format(left // 60, left % 60)
					e.Timer.Text = `Ends in <font color="#FFD23C">{t}</font>`
				end
				task.wait(1)
			end
		end)
	end
	e.Pill.Visible = e.Active
end

function LobbyHud:SetStarterOffer(show: boolean)
	self.StarterPromo.Visible = false and show -- hidden for now (the owner); restore to `show` to bring the promo back
end

function LobbyHud:SetGems(gems: number?)
	if gems == nil then
		self.GemLabel.Text = formatGold(nil)
		return
	end
	self.Scrollers.Gem:Set(gems, os.clock())
end

function LobbyHud:SetTraitCrystals(n: number?)
	if n == nil then
		self.CrystalLabel.Text = formatGold(nil)
		return
	end
	self.Scrollers.Crystal:Set(n, os.clock())
end

-- Raid Tokens: the counter shows only while the player has some.
function LobbyHud:SetRaidTokens(n: number)
	self.Picker.SetCount("showRaidTokens", n)
	self.Scrollers.RaidToken:Set(n, os.clock())
end

-- Lapis (event currency): shown like the Raid Tokens.
function LobbyHud:SetLapis(n: number)
	self.Picker.SetCount("showLapis", n)
	self.Scrollers.Lapis:Set(n, os.clock())
end

-- RewardFx hooks: `count` icons of that kind (Coin / Gem / Xp) are flying in; each landing hands out a share of the rise.
-- Held while the results screen is up: the numbers wait there and climb when the reward icons fly in (or the lobby shows).
function LobbyHud:SetHold(on: boolean)
	for _, s in self.Scrollers do
		s:Hold(on, os.clock())
	end
end

function LobbyHud:Expect(kind: string, count: number)
	local s = self.Scrollers[kind]
	if s then
		s:Expect(count, os.clock())
	end
end

function LobbyHud:Arrive(kind: string)
	local s = self.Scrollers[kind]
	if s then
		s:Arrive()
	end
end

function LobbyHud:Finish(kind: string)
	local s = self.Scrollers[kind]
	if s then
		s:Finish()
	end
end

-- Meta Level / XpInto / XpNeed; XpNeed = 0 at max level: full bar, "MAX".
-- locked = Meta.Locked: what the levels to come still open (the cell at the end of the bar)
function LobbyHud:SetXp(level: number?, into: number?, need: number?, locked: any?)
	self.XpLocked = locked
	into, need = into or 0, need or 0
	level = level or 1
	self.XpNeed, self.XpMaxed, self.XpMetaLevel = need, need <= 0, level
	self.XpNeeds = self.XpNeeds or {}
	self.XpNeeds[level] = need -- the bar text uses the need of the level it is showing, not the newest one
	local frac = if need > 0 then math.clamp(into / need, 0, 1) else 0.999999
	self.Scrollers.Xp:Set(level - 1 + frac, os.clock())
	local shown = self.Scrollers.Xp.shown
	if shown then
		self:_paintXp(shown)
	end
end

-- The bar scrolls through one continuous progress number, (level - 1) + fraction, so a gain that crosses a level fills the
-- bar, passes the level and carries on, with no need to know the earlier levels' XP needs. (The level-up show itself is Lobby's.)
function LobbyHud:_paintXp(p: number)
	self._lastP = p
	local level = math.floor(p + 1e-9) + 1
	local frac = p - (level - 1)
	local maxed = self.XpMaxed and level >= self.XpMetaLevel
	if maxed then
		level, frac = self.XpMetaLevel, 1
	end
	local need = (self.XpNeeds and self.XpNeeds[level]) or self.XpNeed or 0
	self.XpLabel.Text = if maxed
		then ("LVL %d (MAX)"):format(level)
		else ("LVL %d (%s/%s XP)"):format(level, formatGold(math.floor(frac * need + 0.5)), formatGold(need))
	self.XpFraction = math.clamp(frac, 0, 1)
	self:_layoutXp()
	local goal = UnlockDefs.Next(level, self.XpLocked)
	local prize = if goal and goal.Unlock then goal.Unlock else ""
	if prize ~= self._prize then
		self._prize = prize
		self:_paintPrize(goal)
	end
end

-- The cell at the end of the XP bar: what the next levels unlock, and at which one (Shared/UnlockDefs). Hidden once only titles are left.
function LobbyHud:_paintPrize(goal: any?)
	self.XpPrize:ClearAllChildren()
	if not (goal and goal.Unlock) then
		return
	end
	local art = make("ImageLabel", {
		Name = "Art",
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 4,
	}, self.XpPrize)
	UnlockLooks.Square(art, goal.Unlock)
	art.ImageColor3 = Color3.fromRGB(170, 166, 190) -- still locked
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, art)
	make("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Color3.fromRGB(255, 214, 90),
		Thickness = 2.5,
	}, art)
	text({
		Name = "Level",
		Text = `LVL {goal.Level}`,
		TextSize = 19,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 6),
		Size = UDim2.new(1, 24, 0, 22),
		ZIndex = 6,
	}, self.XpPrize)
end

-- ids: array of up to 5 die ids. Dice with art use it; others show Icon.Roll tinted by their Display colour; no id = the "+" slot.
-- levels = { [dieId] = mastery level } (Meta.Mastery); omitted: the last ones stay.
function LobbyHud:SetDeck(ids, levels, traits)
	self.DieLevels = levels or self.DieLevels or {}
	self.DieTraits = traits or self.DieTraits or {}
	for i, icon in self.Slots do
		local id = ids and ids[i]
		local slot = self.SlotParts[i]
		slot:SetAttribute("Loading", nil)
		slot:SetAttribute("Empty", not id)
		local fx = self.SlotFx[i]
		TraitVisual.Set(fx.TraitIcon, id and self.DieTraits[id])
		if not id then
			icon.Visible = false
			local grey, black = Color3.fromRGB(150, 150, 165), Color3.new(0, 0, 0) -- an empty cell: the same new cell, neutral grey, no shine
			fx.Tint.Visible = true
			fx.Glow.Visible = false
			fx.Frame.Visible = false
			fx.Fill = nil -- static: the Heartbeat leaves it alone
			fx.Gradient.Color = ColorSequence.new(grey:Lerp(black, 0.55), grey:Lerp(black, 0.8))
			fx.StrokeGradient.Color = ColorSequence.new(grey)
			fx.Level.Visible = false
		else
			local rarity = Display.Dice[id] and Display.Dice[id].Rarity
			local col = Parts.RarityColor[rarity or ""]
			fx.Tint.Visible = col ~= nil
			fx.Glow.Visible = col ~= nil
			if col then
				fx.Glow.ImageColor3 = col
			end
			fx.Frame.Visible = col == nil -- the grey sprite frame only shows where there is no rarity look
			if col then
				-- two shades of the rarity trading places (fill darker, rim brighter), never white
				local pal = RarityCell.palette(col)
				fx.Fill, fx.Rim = pal.Fill, pal.Rim
			else
				fx.Fill = nil
			end
			local lv = self.DieLevels[id]
			fx.Level.Visible = lv ~= nil
			fx.Level.Text = if lv then `Lvl <font color="#FFC72E">{lv}</font>` else ""
			local art = Sprites.DieArt[id]
			local mapped = art and Sprites.Dice[art]
			if mapped == "" then
				mapped = nil -- not uploaded yet
			end
			local info = Display.Dice[id]
			icon.Visible = true
			icon.Image = mapped or Sprites.Icon.Roll
			icon.ImageColor3 = mapped and WHITE or (info and info.Color or WHITE)
			local k = 0.74 * ((mapped and Sprites.DiceScale[art]) or 1)
			icon.Size = UDim2.fromScale(k, k)
		end
	end
end

return LobbyHud
