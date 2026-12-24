-- Bag parts: Toolbar, Grid (+Card), Footer, Detail (+Pill, Button). Visual only: no NetClient, no game data.
-- Sizes are design px (the Bag shell scales them); slots read the "Compact" attribute the shell sets on their parent.
-- Sprite schema: BagSprites[Name] = { Image, Size, Slice? }; a missing key or Image = "" renders blank.

local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NumberFormat"))
local UiKit = require(script.Parent.Parent.UiKit)
local Sprites = require(script.Parent.BagSprites)
local Chrome = require(script.Parent.Chrome)
local RarityCell = require(script.Parent.Parent.RarityCell)
local TraitVisual = require(script.Parent.Parent.TraitVisual)
local Shared = require(script.Parent.Parent.SharedSprites)
local LazyFill = require(script.Parent.Parent.LazyFill)
local BagLogic = require(script.Parent.BagLogic)

local make = UiKit.make
local FONT = Enum.Font.FredokaOne
local STROKE = Color3.fromRGB(9, 14, 24)
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(249, 199, 53)
local SOFT = Color3.fromRGB(205, 210, 235)
local DISABLED_TINT = Color3.new(0.5, 0.5, 0.55)
local DISABLED_FADE = 0.4 -- disabled sprites go dim and let the panel show through: reads disabled on every button colour

-- One disabled look for every button / stepper sprite.
local function dimImage(inst, on: boolean)
	inst.ImageColor3 = if on then WHITE else DISABLED_TINT
	inst.ImageTransparency = if on then 0 else DISABLED_FADE
end

-- Disabled label (same on action buttons and stepper): translucent text and outline.
local function dimLabel(label, on: boolean)
	label.TextTransparency = if on then 0 else 0.45
	local stroke = label:FindFirstChildOfClass("UIStroke") -- gone if a hover refresh fires mid-teardown (resize)
	if stroke then
		stroke.Transparency = if on then 0 else 0.45
	end
end

local Parts = {}
Parts.CheckKey = "CheckWhite" -- white tick with a dark-green outline, sits on the green EQUIPPED pill

Parts.RarityColor = {
	Common = Color3.fromRGB(170, 170, 185),
	Uncommon = Color3.fromRGB(90, 205, 125),
	Rare = Color3.fromRGB(80, 150, 255),
	Epic = Color3.fromRGB(170, 100, 240),
	Legendary = GOLD,
	Mythic = Color3.fromRGB(247, 142, 236),
	Secret = Color3.fromRGB(255, 111, 111),
}
-- Rarity / colour tags are code-drawn (plan D1): fill colour per key; the rim is the same colour lightened.
local PILL = {
	Common = Color3.fromRGB(104, 104, 118),
	Uncommon = Color3.fromRGB(52, 162, 84),
	Rare = Color3.fromRGB(40, 108, 225),
	Epic = Color3.fromRGB(136, 62, 216),
	Legendary = Color3.fromRGB(228, 142, 26),
	Mythic = Color3.fromRGB(222, 62, 162),
	Secret = Color3.fromRGB(198, 37, 49),
	Equipped = Color3.fromRGB(36, 168, 54),
	Grey = Color3.fromRGB(104, 104, 118),
	Green = Color3.fromRGB(36, 168, 54),
	Blue = Color3.fromRGB(40, 108, 225),
	Purple = Color3.fromRGB(136, 62, 216),
	Gold = Color3.fromRGB(228, 142, 26),
	Pink = Color3.fromRGB(222, 62, 162),
	Wide = Color3.fromRGB(136, 62, 216),
}
Parts.Tone = PILL -- rarity -> card colour (QtyPopup's die tiles reuse the Bag cell look)
local GLOW = {
	Common = "GlowCommon",
	Uncommon = "GlowUncommon",
	Rare = "GlowRare",
	Epic = "GlowEpic",
	Legendary = "GlowLegendary",
	Mythic = "GlowMythic",
	Secret = "GlowSecret",
}

-- Sprites ------------------------------------------------------------------------------------------------

-- 9-slice sprites use SliceScale so the rim keeps its design size; others just fit.
function Parts.skin(inst, name: any, sliceScale: number?)
	local s = if type(name) == "table" then name else Sprites[name] -- a sprite record skips the BagSprites lookup
	inst.Image = s and s.Image or ""
	if s and s.Slice then
		inst.ScaleType = Enum.ScaleType.Slice
		inst.SliceCenter = s.Slice
		inst.SliceScale = sliceScale or 0.5
	else
		inst.ScaleType = Enum.ScaleType.Fit
	end
end

-- Fixed-height sliced sprite: the sprite height maps to designH.
function Parts.skinH(inst, name: any, designH: number)
	local s = if type(name) == "table" then name else Sprites[name]
	Parts.skin(inst, name, designH / (s and s.Size.Y > 0 and s.Size.Y or designH))
end

-- Box size that draws sprite `name` with its VISIBLE ink (the Ink rect) at inkW x inkH: returns w, h, k.
-- 9-sliced sprites keep their margins at the slice scale k (default inkH / ink height); plain ones stretch to fit.
function Parts.inkBox(name: string, inkW: number, inkH: number, k: number?)
	local s = Sprites[name]
	local ink = s.Ink
	if not s.Slice then
		return s.Size.X * inkW / ink.Width, s.Size.Y * inkH / ink.Height, nil
	end
	k = k or inkH / ink.Height
	return inkW + (s.Size.X - ink.Width) * k, inkH + (s.Size.Y - ink.Height) * k, k
end

-- ref is a BagSprites key or a raw asset id; nil/"" renders blank.
function Parts.image(inst, ref: any)
	if type(ref) == "table" or (ref and Sprites[ref]) then
		Parts.skin(inst, ref)
	else
		inst.Image = ref or ""
		inst.ScaleType = Enum.ScaleType.Fit
	end
end

-- Builders -------------------------------------------------------------------------------------------------

local function img(parent, props, class)
	props.BackgroundTransparency = 1
	props.ZIndex = props.ZIndex or parent.ZIndex + 1
	return make(class or "ImageLabel", props, parent)
end

function Parts.text(parent, props, strokeThickness: number?)
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextTruncate = props.TextTruncate or Enum.TextTruncate.AtEnd
	props.ZIndex = props.ZIndex or parent.ZIndex + 1
	local label = make("TextLabel", props, parent)
	make(
		"UIStroke",
		{ Color = STROKE, Thickness = strokeThickness or 2, LineJoinMode = Enum.LineJoinMode.Round },
		label
	)
	return label
end

-- Full-box "COMING SOON" cover over a menu page (hidden until shown); it eats clicks so nothing underneath can be used.
function Parts.comingSoon(parent: GuiObject, z: number)
	local cover = Chrome.panel(parent, {
		Name = "ComingSoon",
		Size = UDim2.fromScale(1, 1),
		ZIndex = z,
		Visible = false,
		Active = true,
		Radius = 14,
		Rim = 3,
	})
	local t = Parts.text(cover, {
		Name = "Text",
		Text = "COMING SOON",
		TextSize = 56,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.2),
		ZIndex = z + 1,
	}, 4)
	t.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = 56, MinTextSize = 12 }, t)
	return cover
end

local function measure(str: string, size: number): number
	return TextService:GetTextSize(str, size, FONT, Vector2.new(1e5, 1e5)).X
end

Parts.measure = measure -- text width in design px

-- Shrinks the label's TextSize from maxSize until the text fits availW (never under minSize; AtEnd handles the rest).
function Parts.fitSize(str: string, availW: number, maxSize: number, minSize: number): number
	local w = measure(str, maxSize)
	if w > availW and w > 0 then
		return math.max(minSize, math.floor(maxSize * availW / w))
	end
	return maxSize
end
function Parts.fit(label, availW: number, maxSize: number, minSize: number)
	label.TextSize = Parts.fitSize(label.Text, availW, maxSize, minSize)
end

local rim
-- Hover / press scale for mouse and touch, a gold focus rim for gamepad. extra(state) adds per-widget looks.
function Parts.interact(btn, extra)
	if not rim then
		rim = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
		make("UIStroke", { Color = GOLD, Thickness = 3 }, rim)
	end
	btn.AutoButtonColor = false
	btn.SelectionImageObject = rim
	local scale = make("UIScale", {}, btn)
	UiKit.growFromCentre(scale)
	return UiKit.wire(btn, function(state)
		scale.Scale = if state == "Pressed" then 0.96 elseif state == "Hover" then 1.03 else 1
		if extra then
			extra(state)
		end
	end)
end

-- Pill (rarity tag): code-drawn capsule. o.W / o.InkW fixed width (text fits) else measured; o.H / o.InkH height.
-- "Equipped" style draws the white check (right, or left with o.CheckLeft); o.Icon (BagSprites key) draws a left icon.
function Parts.Pill(parent, style: string, str: string, o)
	o = o or {}
	local size = o.TextSize or 15
	local h = o.InkH or o.H or 22
	local equipped = style == "Equipped" and o.Check == true -- the white tick is opt-in (CLAIMED keeps it, EQUIPPED tags do not)
	local deco = equipped or o.Icon ~= nil
	local left = o.CheckLeft or o.Icon ~= nil
	local markS = if deco then math.floor(h * (if equipped then (o.MarkK or 0.5) + 0.1 else 0.6)) else 0
	local gap = if deco then 6 else 0
	local w = o.InkW or o.W or math.max(o.MinW or 0, measure(str, size) + 28 + (if deco then markS + gap else 0))
	local color = PILL[style] or PILL.Grey
	local pill = img(parent, {
		Name = o.Name or "Pill",
		Size = UDim2.fromOffset(w, h),
		LayoutOrder = o.Order or 0,
		BackgroundColor3 = WHITE, -- the gradient below carries the colour
		BorderSizePixel = 0,
	}, "Frame")
	pill.BackgroundTransparency = 0
	make("UICorner", { CornerRadius = UDim.new(0, 999) }, pill)
	make("UIGradient", { Color = ColorSequence.new(color:Lerp(WHITE, 0.25), color), Rotation = 90 }, pill)
	Chrome.stroke(pill, color:Lerp(WHITE, 0.45), 1.5)
	local label = Parts.text(pill, { Name = "Label", Text = str, TextSize = size, Size = UDim2.fromScale(1, 1) }, 2)
	label.TextSize = Parts.fitSize(str, w - 12 - (if deco then markS + gap else 0), size, 11)
	if deco then -- the icon + text group is centred in the capsule
		local tw = measure(str, label.TextSize)
		local x0 = (w - (tw + gap + markS)) / 2
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextTruncate = Enum.TextTruncate.None
		label.Size = UDim2.fromOffset(tw + 4, h)
		label.Position = UDim2.fromOffset(x0 + (if left then markS + gap else 0), 0)
		local mark = img(pill, {
			Name = if equipped then "Check" else "Icon",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, x0 + (if left then 0 else tw + gap), 0.5, 0),
			Size = UDim2.fromOffset(markS, markS),
		})
		Parts.image(mark, if equipped then Parts.CheckKey else o.Icon)
	end
	return pill
end

-- Buttons: one style for every action. Disabled still fires Activated (the controller toasts the hint).
-- Shared pill art (approved exception X2: horizontal 3-slice, SliceScale = height / native height). Gold has no shared pill: it keeps the Bag art.
local PRESS_TINT = Color3.new(0.82, 0.82, 0.86)
-- Code-drawn buttons (the new look): a vertical colour gradient pill with a lighter rim, instead of the pill sprites.
local BTN_LOOK = {
	Green = { Color3.fromRGB(122, 232, 80), Color3.fromRGB(52, 158, 40), Color3.fromRGB(196, 255, 160) },
	Red = { Color3.fromRGB(255, 96, 96), Color3.fromRGB(196, 28, 44), Color3.fromRGB(255, 170, 170) },
	Purple = { Color3.fromRGB(176, 100, 255), Color3.fromRGB(108, 38, 198), Color3.fromRGB(214, 178, 255) },
	Yellow = { Color3.fromRGB(255, 216, 74), Color3.fromRGB(240, 150, 20), Color3.fromRGB(255, 238, 160) },
	Grey = { Color3.fromRGB(92, 92, 102), Color3.fromRGB(54, 54, 62), Color3.fromRGB(140, 140, 150) },
}
-- Category pills: the same colours as the window tabs (Shell TAB_LOOK) and the Quest Log's Story / Daily row.
BTN_LOOK.TabOn = { Color3.fromRGB(255, 200, 96), Color3.fromRGB(240, 150, 36), Color3.fromRGB(255, 226, 150) }
BTN_LOOK.TabOff = { Color3.fromRGB(34, 34, 40), Color3.fromRGB(23, 23, 28), Color3.fromRGB(60, 60, 67) }
BTN_LOOK.Gold = BTN_LOOK.Grey -- legacy name: the shared grey pill

local function paintButton(btn, style: string)
	local look = BTN_LOOK[style] or BTN_LOOK.Green
	local face = btn:FindFirstChild("Face")
	if not face then
		btn.Image = ""
		face = make(
			"Frame",
			{ Name = "Face", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) },
			btn
		)
		face.ZIndex = math.max(0, (btn:FindFirstChild("Label") and btn.Label.ZIndex or btn.ZIndex) - 1)
		make("UICorner", { CornerRadius = UDim.new(0.3, 0) }, face)
		make("UIGradient", { Rotation = 90 }, face)
		Chrome.stroke(face, look[3], 3)
	end
	face.UIGradient.Color = ColorSequence.new(look[1], look[2])
	face.UIStroke.Color = look[3]
end
local refreshers = setmetatable({}, { __mode = "k" })

function Parts.setButton(btn, o)
	local label = btn.Label
	if o.Style then
		paintButton(btn, o.Style)
	end
	local k = btn:GetAttribute("SliceK") -- action rows: corner scale independent of the height
	if k then
		btn.SliceScale = k
	end
	local ic = btn:FindFirstChild("Icon") -- padlock / coins left of the label
	local inset = 0
	local s = 0
	if ic then
		s = math.floor(btn.Size.Y.Offset * 0.5)
		ic.Size = UDim2.fromOffset(s, s)
		inset = s + 6
	end
	if o.Label then
		label.Text = o.Label
		local fixed = btn:GetAttribute("TextFixed") -- action rows: one label size on every tab
		if fixed then
			label.TextSize = fixed
		else
			Parts.fit(label, btn.Size.X.Offset - 16 - inset, btn:GetAttribute("TextMax"), 15)
		end
	end
	if ic then -- icon and label centred as one group
		local tw = math.min(measure(label.Text, label.TextSize) + 2, btn.Size.X.Offset - 16 - inset)
		local x0 = math.floor((btn.Size.X.Offset - (inset + tw)) / 2)
		ic.Position = UDim2.new(0, x0, 0.5, 0)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Position = UDim2.fromOffset(x0 + inset, 4)
		label.Size = UDim2.new(0, tw, 1, -8)
	end
	if o.Enabled ~= nil then
		btn:SetAttribute("Enabled", o.Enabled)
	end
	refreshers[btn]()
end

function Parts.button(parent, o)
	local btn = img(parent, {
		Name = o.Name or "Button",
		Size = o.Size or UDim2.fromOffset(110, 56),
		LayoutOrder = o.Order or 0,
	}, "ImageButton")
	btn:SetAttribute("TextMax", o.TextSize or 26)
	local label =
		Parts.text(btn, { Name = "Label", Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4) })
	if o.Icon then
		local ic = img(btn, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), ZIndex = label.ZIndex })
		Parts.image(ic, o.Icon)
	end
	btn.Destroying:Connect(function()
		refreshers[btn] = nil -- the refresh closure holds btn strongly: drop it when the button dies
	end)
	refreshers[btn] = Parts.interact(btn, function(state)
		local on = btn:GetAttribute("Enabled") ~= false
		local face = btn:FindFirstChild("Face")
		if face then -- normal / hover / pressed (tint) / disabled (dim)
			face.BackgroundColor3 = if not on then DISABLED_TINT elseif state == "Pressed" then PRESS_TINT else WHITE
			face.BackgroundTransparency = if on then 0 else DISABLED_FADE
		end
		local ic = btn:FindFirstChild("Icon")
		if ic then
			dimImage(ic, on)
			ic.ImageTransparency = if on then 0 else 0.55
		end
		dimLabel(label, on)
	end)
	Parts.setButton(btn, { Style = o.Style, Label = o.Label, Enabled = o.Enabled ~= false })
	return btn
end

local function clearChildren(parent, keepClass)
	for _, c in parent:GetChildren() do
		if not c:IsA(keepClass) then
			c:Destroy()
		end
	end
end

local function connect(conns, signal, fn)
	table.insert(conns, signal:Connect(fn))
end

local function disconnectAll(conns)
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
end

-- Code-drawn field body for any ImageLabel / ImageButton (plan D1; colours sampled from the mockups): fill, rim, round corners.
local FIELD_FILL, FIELD_RIM = Color3.fromRGB(22, 22, 24), Color3.fromRGB(72, 70, 73)
local function skinField(inst, radius: number?)
	inst.Image = ""
	inst.BackgroundTransparency = 0
	inst.BackgroundColor3 = FIELD_FILL
	inst.BorderSizePixel = 0
	if not inst:FindFirstChildOfClass("UICorner") then
		make("UICorner", { CornerRadius = UDim.new(0, radius or 21) }, inst)
		Chrome.stroke(inst, FIELD_RIM, 2)
	end
end

-- Design px that make 44 REAL px under the slot's actual scale (as Shell's close hit box does); 56 until it is laid out.
local function touchMin(slot): number
	local k = slot.AbsoluteSize.X / math.max(1, slot.Size.X.Offset)
	return if k > 0.01 then math.max(56, math.ceil(44 / k)) else 56
end

-- Phone action buttons: 36 REAL px tall (owner: the 44 px ones were too tall).
local function btnMin(slot): number
	local k = slot.AbsoluteSize.X / math.max(1, slot.Size.X.Offset)
	return if k > 0.01 then math.max(30, math.ceil(36 / k)) else 40
end

-- Design px that make 28 REAL px: the phone search / sort boxes are thin strips (owner: the old 44 px ones ate the list).
local THIN_REAL = 28
local function thinMin(slot): number
	local k = slot.AbsoluteSize.X / math.max(1, slot.Size.X.Offset)
	return if k > 0.01 then math.max(24, math.ceil(THIN_REAL / k)) else 30
end

-- Toolbar -----------------------------------------------------------------------------------------------

-- Search/sort: visible ink 40 px tall as in the reference, so the box is 40 / ink fraction (54); menu rows stay touch-size.
local PLACEHOLDER_FONT = Font.fromEnum(FONT) -- the usual game font, same as the typed text
local CONTROL_H = 36 -- Full: the search box matches the ink of the 42 px pill buttons beside it (mockup was 42)
local SEARCH_W, SEARCH_W_TABS = 413, 520 -- search box widths (narrower beside the category pills)
local TAB_W, TAB_W_COMPACT, TAB_GAP = 152, 84, 6 -- category pill widths
local COUNT_W = 84 -- the "24 / 60" counter right of the sort field (Cosmetics)
local COUNT_NUDGE = 6 -- the count text sits this many px right of its box edge, away from the sort field
local COUNT_ROW_SIZE, COUNT_ROW_H, COUNT_LINE, COUNT_GAP = 18, 48, 1.05, 18 -- a two-column count: text size, box height, line spacing, label-to-number gap
local COUNT_ROW_SIZE_FULL, COUNT_ROW_H_FULL = 23, 52 -- desktop: the Dice crit rows have room, so they read larger
local GAIN_RESERVE = 56 -- room kept beside the Dice total for the green "+N%" an UPGRADE hover previews

function Parts.Toolbar(parent)
	local api, conns = {}, {}
	local onSearch, onTab
	local muted = false
	local tabList, activeTab = nil, nil
	local pills = {}

	local root = make("Frame", {
		Name = "Toolbar",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = parent.ZIndex,
	}, parent)
	local rootPad = make("UIPadding", {
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 18),
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 0),
	}, root)

	-- Category pills (the Items tab), left of the row like the Quest Log's Story / Daily tabs; the search field sits top right.
	local tabRow = make("Frame", { Name = "Tabs", BackgroundTransparency = 1, ZIndex = root.ZIndex + 1, Visible = false }, root)
	local search = img(root, { Name = "Search", AnchorPoint = Vector2.new(1, 0) })
	skinField(search)
	local mag = img(search, {
		Name = "Magnifier",
		Size = UDim2.fromOffset(28, 28),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, 0),
	})
	Parts.image(mag, "Magnifier")
	local input = make("TextBox", {
		Name = "Input",
		BackgroundTransparency = 1,
		ClearTextOnFocus = false,
		Font = FONT,
		TextSize = 32,
		TextColor3 = WHITE,
		PlaceholderColor3 = Color3.fromRGB(160, 160, 168), -- neutral gray (same as the quest log search)
		Text = "",
		PlaceholderText = "Search",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = search.ZIndex + 1,
	}, search)
	local countText, countGain, gainRoom = "", nil, false
	local count = Parts.text(root, {
		Name = "Count",
		TextSize = 24,
		Visible = false,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(COUNT_W - 8, CONTROL_H),
		TextXAlignment = Enum.TextXAlignment.Right,
		RichText = true,
	})
	-- the right-aligned numbers of a two-column count (the labels sit left in `count`, same box)
	local countVals = Parts.text(root, {
		Name = "CountValues",
		TextSize = 24,
		Visible = false,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(COUNT_W - 8, CONTROL_H),
		TextXAlignment = Enum.TextXAlignment.Right,
		RichText = true,
	})

	-- Narrow left panels: the placeholder shortens to its first word at 16 px, so the search box stays readable.
	input.FontFace = PLACEHOLDER_FONT
	local ctrlH = CONTROL_H
	local placeholder = "Search"
	local function layout()
		ctrlH = if parent:GetAttribute("Compact") == true then thinMin(parent) else CONTROL_H -- phones: a thin strip
		-- Full: the search box starts at the inventory frame's left edge (7 px in) and grows by the 7 px it gained
		local full = parent:GetAttribute("Compact") ~= true
		local padL = if full then 7 else 14
		local actionsW = if full then parent:GetAttribute("ActionsW") else nil -- Dice: the action buttons lead the row, the count follows them
		rootPad.PaddingLeft = UDim.new(0, padL)
		rootPad.PaddingTop = UDim.new(0, if full then 7 else 4) -- centred on the pill buttons to the right
		local inner = parent.Size.X.Offset - padL - 18 -- design px (the shell sets slot sizes in offsets)
		local wide = inner >= 440 and full
		input.TextSize = if wide then 24 else 16
		input.PlaceholderText = if wide then placeholder else placeholder:match("%S+") or placeholder
		local cw = 0
		-- A count is plain ("24 / 60", right-aligned) or rows of "label<TAB>value": labels left, numbers right, the green gain
		-- trailing the first number.
		local labels, values, rows = {}, {}, 0
		for line in string.gmatch(countText, "[^\n]+") do
			local label, value = string.match(line, "^([^\t]*)\t?(.*)$")
			rows += 1
			labels[rows], values[rows] = label, value
		end
		local tabular = rows > 0 and values[1] ~= ""
		local size = if tabular then (if full then COUNT_ROW_SIZE_FULL else COUNT_ROW_SIZE) else 24
		local boxH = if tabular then (if full then COUNT_ROW_H_FULL else COUNT_ROW_H) else ctrlH
		if tabular and not full then -- the thin phone toolbar: two count rows shrink to fit its height (before measuring)
			boxH = math.min(COUNT_ROW_H, math.max(parent.Size.Y.Offset - 4, 20))
			size = math.min(size, math.max(10, math.floor(boxH / (2 * COUNT_LINE)) - 1))
		end
		local function bare(str: string): string
			return (string.gsub(str, "<[^>]+>", ""))
		end
		if countText ~= "" then
			if tabular then
				local labelW, valueW = 0, 0
				for k = 1, rows do
					labelW = math.max(labelW, measure(bare(labels[k]), size))
					valueW = math.max(valueW, measure(bare(values[k]), size))
				end
				if gainRoom then
					valueW += GAIN_RESERVE
				end
				cw = math.ceil(labelW + COUNT_GAP + valueW) + 16
			else
				-- sized to its text, plus room for the green gain when asked
				cw = math.max(
					COUNT_W,
					math.ceil(measure(bare(countText), 24)) + 16 + (if gainRoom then GAIN_RESERVE else 0)
				)
			end
		end
		for _, box in { count, countVals } do
			box.TextTruncate = Enum.TextTruncate.None
			box.Size = UDim2.fromOffset(math.max(cw - 8, 0), boxH)
			if actionsW then
				box.AnchorPoint = Vector2.new(0, 0)
				box.Position = UDim2.fromOffset(actionsW + 16 - padL, (ctrlH - boxH) / 2)
			else
				box.AnchorPoint = Vector2.new(1, 0)
				box.Position = UDim2.new(1, COUNT_NUDGE, 0, (ctrlH - boxH) / 2)
			end
			box.TextSize = size
			box.LineHeight = COUNT_LINE
		end
		count.Visible = cw > 0
		countVals.Visible = cw > 0 and tabular
		if tabular then
			local gained = table.clone(values)
			if countGain then
				gained[1] = ('%s <font color="#7CFF7C">%s</font>'):format(values[1], countGain)
			end
			count.TextXAlignment = Enum.TextXAlignment.Left
			count.Text = table.concat(labels, "\n")
			countVals.Text = table.concat(gained, "\n")
		else
			count.TextXAlignment = Enum.TextXAlignment.Right
			count.Text = if countGain
				then ('%s <font color="#7CFF7C">%s</font>'):format(countText, countGain)
				else countText
		end
		-- Category pills on the left; the search field takes what is left, up to its mockup width, against the right edge.
		local tabsW = 0
		if tabList then
			local n = #tabList
			local pillW = if full then TAB_W else TAB_W_COMPACT
			tabsW = n * pillW + (n - 1) * TAB_GAP
			tabRow.Position = UDim2.fromOffset(0, 0)
			tabRow.Size = UDim2.fromOffset(tabsW, ctrlH)
			for i, pill in pills do
				pill.Size = UDim2.fromOffset(pillW, ctrlH)
				pill.Position = UDim2.fromOffset((i - 1) * (pillW + TAB_GAP), 0)
				Parts.setButton(pill, { Style = if tabList[i].Id == activeTab then "TabOn" else "TabOff" })
			end
		end
		tabRow.Visible = tabList ~= nil
		local room = if actionsW
			then inner - (actionsW + 16 - padL + cw + 10) -- right of the buttons and the count
			else inner - cw - tabsW - (if tabsW > 0 then 14 else 0) - 8
		local want = if tabList then SEARCH_W_TABS else SEARCH_W
		search.Visible = room >= 90
		search.Size = UDim2.fromOffset(math.min(want, room), ctrlH)
		search.Position = UDim2.new(1, if actionsW then 0 else -cw, 0, 0)
		local icon = if full then 28 else math.max(14, ctrlH - 10)
		mag.Size = UDim2.fromOffset(icon, icon)
		mag.Position = UDim2.new(0, if full then 14 else 8, 0.5, 0)
		local inputX = if full then 60 else icon + 14
		input.Position = UDim2.fromOffset(inputX, 0)
		input.Size = UDim2.new(1, -(inputX + 8), 1, 0)
	end
	connect(conns, parent:GetPropertyChangedSignal("Size"), layout)
	connect(conns, parent:GetPropertyChangedSignal("AbsoluteSize"), layout) -- the real scale changed
	connect(conns, parent:GetAttributeChangedSignal("ActionsW"), layout)
	layout()

	connect(conns, input:GetPropertyChangedSignal("Text"), function()
		input.FontFace = if input.Text == "" then PLACEHOLDER_FONT else Font.fromEnum(FONT)
		if not muted and onSearch then
			onSearch(input.Text)
		end
	end)

	function api:SetKind(_k: string)
		layout()
	end
	function api:SetCount(text: string?, gainRoom_: boolean?) -- "24 / 60" left of the search field; nil hides it
		countText, gainRoom = text or "", gainRoom_ == true
		countGain = nil
		layout()
	end
	function api:SetGain(text: string?) -- the green "+4%" after the count (Dice: what the hovered UPGRADE adds); nil clears it
		countGain = text
		layout()
	end
	function api:SetPlaceholder(s: string)
		placeholder = s
		layout()
	end
	function api:SetQuery(s: string)
		muted = true
		input.Text = s
		muted = false
	end
	function api:OnSearch(cb)
		onSearch = cb
	end
	-- list = { {Id, Label} } or nil (no pills); the pills are rebuilt only when the list changes.
	function api:SetTabs(list, activeId: string?)
		if list ~= tabList then
			for _, pill in pills do
				pill:Destroy()
			end
			pills = {}
			tabList = list
			for i, def in list or {} do
				local pill = Parts.button(tabRow, { Name = "Tab_" .. def.Id, Label = def.Label, TextSize = 22, Order = i })
				Parts.setButton(pill, { Style = "TabOff", Label = def.Label })
				connect(conns, pill.Activated, function()
					if def.Id ~= activeTab and onTab then
						activeTab = def.Id
						layout()
						onTab(def.Id)
					end
				end)
				pills[i] = pill
			end
		end
		activeTab = activeId
		layout()
	end
	function api:OnTab(cb)
		onTab = cb
	end
	function api:Destroy()
		disconnectAll(conns)
		root:Destroy()
	end
	return api
end

-- Grid ----------------------------------------------------------------------------------------------------

local GRID_FADE = 14 -- edge fade (design px)
local MIN_CARD_W = 96
-- Per-tab grid from the references (ink px): columns, rows (card height follows the slot), gaps, side margin.
-- aspect (w/h) only drives the Compact tier. Dice 5x2 (also the Cosmetics cards), Items 5x3 (also the Materials cells).
local function cellLook(
	k: string
): boolean -- the Dice tab's cell look (rarity cell, glow, name bottom right) on these tabs
	return k == "Dice" or k == "Items" or k == "Cosmetics"
end
local GRIDS = {
	Dice = {
		cols = 5,
		rows = 3, -- squarer cells: no rarity pill (the colours show it)
		aspect = 0.73,
		gx = 18,
		gy = 18,
		side = 22,
		icon = 0.6,
		iconY = 0.5,
		maxW = 139,
		ratio = 201 / 139, -- card height / width at the reference size: short windows show a partial row, never a squashed card
	},
	Materials = {
		cols = 4,
		rows = 3,
		aspect = 0.98,
		gx = 8,
		gy = 12,
		side = 20,
		icon = 0.8,
		iconY = 0.53,
		ratio = 0.86,
	},
}
GRIDS.Items, GRIDS.Cosmetics = GRIDS.Dice, GRIDS.Dice -- same cells as the Dice tab
local CARD_M = 5 -- card sprite transparent margin (both sides) at SliceScale 0.5: box = visible card + 5
local DICE_EXTRA = 101 -- Dice grid slot height gained over the old strip layout (350): the framed grid is contentH - 62 tall (Shell)
local GLOW_X, GLOW_Y = 16, 4 -- the CanvasGroup/scroll window extends this far past the cards so the selected glow is never clipped
local FULL_L, FULL_R = 0, 14 -- Full grid: the slot matches the loadout strip, so card ink starts at its left rim; the right 14 px hold the 6 px scrollbar
local BOT, TOP = 4, 13 -- Full: first row starts TOP below the toolbar; visible rows end BOT above the slot bottom

-- Styled scrollbar: ScrollTrack + ScrollThumb under `root`, driven by `scroll` (hide its native bar). api.Layout(visibleH, barW,
-- rightInset) sizes the track (barW x visibleH, rightInset px from root's right edge, top 0), re-skins both pieces and refreshes the
-- thumb; the thumb follows CanvasPosition / AbsoluteCanvasSize itself. The track starts hidden: the caller owns api.Track.Visible.
function Parts.scrollBar(root, scroll, z: number)
	local track =
		img(root, { Name = "ScrollTrack", AnchorPoint = Vector2.new(1, 0), Visible = false, ZIndex = z }, "Frame")
	track.BackgroundTransparency, track.BackgroundColor3 = 0, Chrome.TrackFill
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, track)
	local thumb = img(track, { Name = "Thumb", AnchorPoint = Vector2.new(0.5, 0), ZIndex = z + 1 }, "Frame")
	thumb.BackgroundTransparency, thumb.BackgroundColor3 = 0, Chrome.Light
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, thumb)
	local visibleH, barW = 0, 12
	local api = { Track = track }
	local function update()
		local y, maxY = scroll.CanvasPosition.Y, math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y)
		local win, canvas = scroll.AbsoluteWindowSize.Y, math.max(1, scroll.AbsoluteCanvasSize.Y)
		local thumbH = math.clamp(math.floor(visibleH * win / canvas), 40, math.max(40, visibleH))
		thumb.Size = UDim2.fromOffset(barW, thumbH)
		thumb.Position = UDim2.new(0.5, 0, 0, math.floor((visibleH - thumbH) * (if maxY > 0 then y / maxY else 0)))
	end
	function api.Layout(h: number, w: number, rightInset: number)
		visibleH, barW = h, w
		track.Size = UDim2.fromOffset(w, h)
		track.Position = UDim2.new(1, -rightInset, 0, 0)
		update()
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(update)
	scroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(update)
	return api
end

function Parts.Grid(parent)
	local api, conns = {}, {}
	local items, cards, selected, fallback, kind = {}, {}, nil, nil, "Dice"
	local tinted, cosCard = false, false -- Materials: rarity-tinted cards; Cosmetics: rarity on top, name below
	local onSelect

	local root = make("Frame", {
		Name = "Grid",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = parent.ZIndex,
	}, parent)
	-- Whole rows at rest (sized in rebuild); the CanvasGroup's gradient fades the cut edges while scrolling.
	local fade = make("CanvasGroup", {
		Name = "Fade",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(1, 1),
		ZIndex = root.ZIndex + 1,
	}, root)
	local fadeGradient = make("UIGradient", { Rotation = 90 }, fade)
	local scroll = make("ScrollingFrame", {
		Name = "GridScroll",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 0, -- the styled bar below replaces the native one; wheel, touch and drag still scroll
		ScrollBarImageTransparency = 1, -- thickness 0 still drew a 2 px native thumb in the gutter
		ZIndex = root.ZIndex + 1,
	}, fade)
	scroll:SetAttribute("GuideTarget", "GuideSwapGrid")
	local gridPad = make("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 2),
	}, scroll)
	local layout = make("UIGridLayout", {
		CellSize = UDim2.fromOffset(134, 190),
		CellPadding = UDim2.fromOffset(8, 8),
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, scroll)
	local empty = Parts.text(root, {
		Name = "EmptyLabel",
		Text = "Nothing here yet",
		TextSize = 24,
		TextWrapped = true,
		Size = UDim2.new(1, -60, 0, 80),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		TextColor3 = SOFT,
		Visible = false,
		ZIndex = scroll.ZIndex + 1,
	})
	local bar = Parts.scrollBar(root, scroll, scroll.ZIndex + 2)
	local track = bar.Track
	local emptyText = "Nothing here yet"
	local visibleH = 0
	local updateFade

	-- Edges fade only where content is cut off: nothing at rest on the top row, nothing at the end of the list.
	function updateFade()
		local y, maxY = scroll.CanvasPosition.Y, math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y)
		local f = GRID_FADE / math.max(visibleH, 2 * GRID_FADE + 1)
		local top, bot = f * math.clamp(y / GRID_FADE, 0, 1), f * math.clamp((maxY - y) / GRID_FADE, 0, 1)
		local pts = {}
		table.insert(pts, if top > 0 then NumberSequenceKeypoint.new(0, 1) else NumberSequenceKeypoint.new(0, 0))
		if top > 0 then
			table.insert(pts, NumberSequenceKeypoint.new(top, 0))
		end
		if bot > 0 then
			table.insert(pts, NumberSequenceKeypoint.new(1 - bot, 0))
		end
		table.insert(pts, if bot > 0 then NumberSequenceKeypoint.new(1, 1) else NumberSequenceKeypoint.new(1, 0))
		fadeGradient.Transparency = NumberSequence.new(pts)
		track.Visible = #items > 0 and visibleH > 0 and scroll.AbsoluteCanvasSize.Y > scroll.AbsoluteWindowSize.Y + 1 -- only when rows overflow
	end
	connect(conns, scroll:GetPropertyChangedSignal("CanvasPosition"), updateFade)
	connect(conns, scroll:GetPropertyChangedSignal("AbsoluteCanvasSize"), updateFade)

	local cardW, cardH = 134, 190 -- visible (ink) card size; the cell adds CARD_M
	local compactNow, cellM = false, 0
	local function tsize(full: number, small: number): number -- Full tier text size vs the old size on phones
		return if compactNow then small else full
	end

	-- What each built card was drawn from, so a refresh rebuilds only the cards whose item changed (patching).
	local cardKey: { [Instance]: string } = setmetatable({}, { __mode = "k" })
	local function itemKey(it): string
		return table.concat({
			it.Id,
			tostring(it.Rarity),
			tostring(it.TopTag),
			tostring(it.TopTagStyle),
			tostring(it.Icon),
			tostring(it.Tint),
			tostring(it.Locked),
			tostring(it.Name),
			tostring(it.Equipped),
			tostring(it.SubTag),
			tostring(it.Footer),
			tostring(it.Count),
			tostring(it.CornerBadge),
			tostring(it.Level), -- the "Lvl N" tag
			tostring(it.Trait), -- active trait may change without changing level
		}, "\1")
	end

	local function buildCard(item, order)
		local w, h = cardW + cellM, cardH + cellM
		local sc = math.clamp(cardW / 140, 0.72, 1)
		local function px(n: number): number
			return math.max(1, math.floor(n * sc + 0.5))
		end
		local card = img(scroll, { Name = "Card_" .. item.Id, LayoutOrder = order }, "ImageButton")
		if kind == "Dice" then -- mark eligible dice for the guide walkthroughs
			if not item.Equipped then
				card:SetAttribute("GuideEquipDie", true)
				card:SetAttribute("GuideRank", BagLogic.rarityRank(item.Rarity)) -- the Equip guide points at the highest rarity first
			end
			if item.Upgradable then
				card:SetAttribute("GuideTarget", "GuideDie")
			end
		elseif kind == "Items" and string.sub(tostring(item.Id), 1, 6) == "Tablet" then
			card:SetAttribute("GuideTarget", "GuideTablet")
		end
		local glowCol = Parts.RarityColor[item.Rarity or ""]
		if cellLook(kind) and glowCol and not item.Locked then
			RarityCell.glow(card, glowCol, cellM / 2 - 6, card.ZIndex - 1) -- the hotbar's glow, reaching 6 px further so it reads on the dark panel
		end
		-- Code-drawn card face (plan D1): tinted by rarity on every tab (background and rim), rim 3 px.
		local face = img(card, {
			Name = "Face",
			Position = UDim2.fromOffset(cellM / 2, cellM / 2),
			Size = UDim2.new(1, -cellM, 1, -cellM),
			ZIndex = card.ZIndex,
		}, "Frame")
		local tone = PILL[item.Rarity] or PILL.Common
		local base = if tinted then tone:Lerp(Color3.new(0, 0, 0), 0.7) else Color3.fromRGB(29, 29, 33)
		face.BackgroundTransparency, face.BackgroundColor3 = 0, WHITE
		make("UICorner", { CornerRadius = UDim.new(0, px(14)) }, face)
		make("UIGradient", {
			Color = ColorSequence.new(base:Lerp(WHITE, 0.06), base:Lerp(Color3.new(0, 0, 0), 0.25)),
			Rotation = 90,
		}, face)
		Chrome.stroke(face, if tinted then tone:Lerp(WHITE, 0.15) else Color3.fromRGB(52, 52, 56), 3)
		local rarityCol = Parts.RarityColor[item.Rarity or ""]
		if cellLook(kind) and rarityCol and not item.Locked then -- the hotbar's moving rarity cell (RarityCell)
			RarityCell.apply(face, rarityCol, px(14), order * 0.07, 5)
		end
		Parts.interact(card)
		-- Selected, toggled by SetSelected: the one highlight on the card, a thick gold rim ON the card rim.
		do
			local t = if compactNow then 3 else 5
			local o = if cellLook(kind) then -7 else t -- dice: a white box just outside the cell, as the reference
			local sh = if cellLook(kind) then 2 else 0 -- measured: 3 gave 4 px on every side, but the neighbours' glows brighten the right/bottom gap, so the top/left looked wider
			local sel = img(card, {
				Name = "SelRim",
				Position = UDim2.fromOffset(cellM / 2 + o - sh, cellM / 2 + o - sh),
				Size = UDim2.new(1, -(cellM + 2 * o) + sh, 1, -(cellM + 2 * o) + sh),
				Visible = item.Id == selected,
			}, "Frame")
			sel.ZIndex = card.ZIndex + 8
			make("UICorner", { CornerRadius = UDim.new(0, px(14)) }, sel)
			make("UIStroke", {
				Color = if cellLook(kind) then WHITE else Color3.fromRGB(252, 205, 10),
				Thickness = if cellLook(kind) then 5 else t,
			}, sel)
		end
		local function place(inst, y, pw, ph, anchorY)
			inst.AnchorPoint = Vector2.new(0.5, anchorY or 0)
			inst.Position = UDim2.new(0.5, 0, 0, y)
			inst.Size = UDim2.fromOffset(pw, ph)
		end
		-- top pill: EQUIPPED (dice) or the rarity tag, floating inset ~70% of the card width
		local diceCell = cellLook(kind) and not item.Locked and not (compactNow and kind ~= "Dice")
		if diceCell then
			-- the die's level top left (as on the hotbar) and, when equipped, the green tick top right
			local lv = if kind ~= "Dice"
				then nil
				else Parts.text(card, {
					Name = "DieLevel",
					Text = `Lvl <font color="#FFC72E">{item.Level or 1}</font>`,
					RichText = true,
					TextSize = px(tsize(24, 16)),
					TextXAlignment = Enum.TextXAlignment.Left,
					Position = UDim2.fromOffset(cellM / 2 + px(9), cellM / 2 + px(4) - 1),
					Size = UDim2.fromOffset(math.floor(w * 0.6), px(28)),
				})
			if lv then
				lv.ZIndex = card.ZIndex + 3
			end
			if lv and item.Trait then
				local traitIcon = TraitVisual.Create(card, UDim2.fromOffset(cellM / 2 + px(4), cellM / 2 + px(31)), UDim2.fromOffset(px(38), px(38)), card.ZIndex + 4)
				TraitVisual.Set(traitIcon, item.Trait)
			end
			if item.Equipped then
				local ck = img(card, {
					Name = "EquippedCheck",
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -(cellM / 2 + px(5)), 0, cellM / 2 + px(4)),
					Size = UDim2.fromOffset(px(tsize(38, 28)), math.floor(px(tsize(38, 28)) * 223 / 256 + 0.5)),
					ZIndex = card.ZIndex + 3,
				})
				Parts.image(ck, Sprites.EquippedCheck)
			end
		end
		if item.TopTag and not diceCell then
			local eq = item.TopTagStyle == "Equipped"
			local tagSize = if compactNow and kind == "Dice" then 11 else px(tsize(20, 15))
			local pill = Parts.Pill(card, if eq then "Equipped" else item.Rarity, item.TopTag, {
				Name = "TopTag",
				MarkK = 0.6,
				InkW = if eq
					then math.min(px(100), math.ceil(measure(item.TopTag, tagSize)) + 18) -- hugs the text: little bezel left and right
					elseif kind == "Items" then math.floor(cardW * 0.8)
					else math.floor(cardW * 0.6),
				InkH = if compactNow
					then (if kind == "Dice" then 15 else px(24))
					elseif kind == "Items" and not eq then px(27)
					else px(24),
				TextSize = tagSize,
			})
			pill.AnchorPoint = if eq then Vector2.zero else Vector2.new(0.5, 0)
			-- Equipped: its visible ink starts 7 px inside the card's visible rim (as in the reference), so it never
			-- spills over the rim; both sprites carry a transparent margin. Rarity tags centred.
			-- The card's rim + corner arc keep a fixed ~12 px (SliceScale 0.5 does not shrink with the card) while the pill
			-- shrinks, so below the reference scale the inset grows (1.4 px per px(7) lost) instead of covering the arc.
			local eqIn = math.max(px(7), 7 + 1.4 * (7 - px(7)))
			local eqX = 0
			if eq then
				local cardInkL = cellM / 2 + 2
				eqX = cardInkL + eqIn - (pill.Size.X.Offset - px(100)) / 2
			end
			pill.Position = UDim2.new(if eq then 0 else 0.5, eqX, 0, if eq then eqIn else px(7))
		end
		local icon = img(card, { Name = "Icon" })
		local isz, itop
		-- Phone Dice cells: footer, rarity tag and name stack up from the bottom rim so the whole card is used (owner), and the icon
		-- takes the room between the top tag and the name. Centres: footer, tag, name.
		local stack
		if compactNow and kind == "Dice" then
			local foot = h - 15
			local pill = foot - 16
			stack = { foot = foot, pill = pill, title = pill - 16 }
		end
		if stack then
			local top = 26 -- the EQUIPPED tag's bottom edge (+ a little air)
			local room = stack.title - 7 - 3 - top -- name top is 7 above its centre
			isz = math.floor(math.max(24, math.min(w * 0.7, room)))
			itop = math.floor(top + (room - isz) / 2)
		elseif compactNow then -- phone tier keeps the small icons clear of the tags
			if kind == "Dice" then
				isz, itop = math.floor(math.min(w * 0.55, h * 0.31)), math.floor(h * 0.2)
			elseif kind == "Items" then
				isz, itop = math.floor(h * 0.5), math.floor(h * 0.24)
			else
				isz, itop = math.floor(h * 0.54), math.floor(h * 0.2)
			end
		else
			if cellLook(kind) then
				isz = math.floor(w * GRIDS.Dice.icon)
			else
				isz = math.floor(math.min(w * 0.8, h * GRIDS[kind].icon))
			end
			itop = math.floor(h * GRIDS[if cellLook(kind) then "Dice" else kind].iconY - isz / 2)
		end
		place(icon, itop, isz, isz)
		local has = item.Icon ~= nil and item.Icon ~= ""
		Parts.image(icon, if has then item.Icon else fallback)
		icon.ImageColor3 = if item.Locked
			then Color3.new(0.45, 0.45, 0.45)
			else item.Tint or (if has then WHITE else Parts.RarityColor[item.Rarity] or WHITE)
		local nameCell = cellLook(kind) and not compactNow and not item.Locked
		if cosCard and not nameCell then -- rarity pill on top (TopTag), name underneath, or the green EQUIPPED pill in its place
			if item.Equipped then
				local pill = Parts.Pill(card, "Equipped", "EQUIPPED", {
					Name = "EquippedTag",
					CheckLeft = true,
					MarkK = 0.6,
					InkW = math.floor(cardW * 0.8),
					InkH = tsize(px(24), 16),
					TextSize = tsize(px(19), 11),
				})
				pill.AnchorPoint = Vector2.new(0.5, 0.5)
				pill.Position = UDim2.new(0.5, 0, 0, math.floor(h * tsize(0.865, 0.8)))
			else
				local title =
					Parts.text(card, { Name = "Title", Text = string.upper(item.Name), TextSize = px(tsize(22, 15)) })
				place(title, math.floor(h * tsize(0.865, 0.8)), w - px(12), px(tsize(26, 17)), 0.5)
				Parts.fit(title, (w - px(14)) * 0.92, px(tsize(22, 15)), 9) -- 0.92: a scaled screen renders text a little wider, which cut names off
			end
		elseif kind == "Dice" or nameCell then
			local title = Parts.text(card, { Name = "Title", Text = item.Name, TextSize = px(tsize(24, 16)) })
			place(
				title,
				if stack then stack.title else math.floor(h * tsize(0.75, 0.55)),
				w - px(12),
				px(tsize(26, 17)),
				0.5
			)
			Parts.fit(title, (w - px(14)) * 0.92, px(tsize(24, 16)), 9)
			title.TextTruncate = Enum.TextTruncate.None -- already sized to fit
			local nameBottom = h - cellM / 2 - px(3) -- Full: the name sits bottom right, the count right above it
			if not compactNow then
				title.AnchorPoint = Vector2.new(1, 1)
				title.Position = UDim2.new(1, -(cellM / 2 + px(6)), 0, nameBottom)
				title.Size = UDim2.fromOffset(w - px(24), px(26))
				title.TextXAlignment = Enum.TextXAlignment.Right
			end
			if item.SubTag then
				local pill = Parts.Pill(card, item.Rarity, item.SubTag, {
					Name = "SubTag",
					InkW = math.floor(cardW * (if compactNow then 0.8 else 0.86)),
					InkH = tsize(px(24), 15),
					TextSize = tsize(px(19), 11),
					Pad = if compactNow then nil else px(13), -- ref: 12-14 px between the text and the pill ends
				})
				pill.AnchorPoint = Vector2.new(0.5, 0.5)
				pill.Position = UDim2.new(0.5, 0, 0, if stack then stack.pill else math.floor(h * tsize(0.765, 0.69)))
			end
			if item.Footer and kind == "Dice" then
				-- short cards (small windows) lift the line a little so it keeps clear of the bottom rim
				local lift = if compactNow then 0 else math.clamp(math.floor((206 - h) / 20 + 0.5), 0, 1)
				local foot = Parts.text(
					card,
					{ Name = "Footer", Text = item.Footer, TextSize = tsize(px(22), 13), TextColor3 = WHITE }
				)
				place(
					foot,
					if stack then stack.foot else math.floor(h * tsize(0.91, 0.82)) - lift,
					w - px(12),
					px(tsize(22, 17)),
					0.5
				)
			end
			local countText = item.Count or (if kind ~= "Dice" then item.Footer else nil)
			if countText then -- spare copies: the Items count style, over the icon's bottom-right corner
				local qty = Parts.text(card, { Name = "Qty", Text = countText, TextSize = px(tsize(20, 13)) })
				qty.AnchorPoint = Vector2.new(1, 1)
				local footY = if stack then stack.foot else math.floor(h * tsize(0.91, 0.82))
				qty.Position = UDim2.new(1, -px(14), 0, footY + px(tsize(11, 8))) -- the footer row, right: clear of the die art
				if not compactNow then
					qty.Position = UDim2.new(1, -(cellM / 2 + px(6)), 0, nameBottom - px(20))
				end
				qty.Size = UDim2.fromOffset(math.floor(w * 0.34), px(tsize(22, 14)))
				qty.TextXAlignment = Enum.TextXAlignment.Right
				qty.TextTruncate = Enum.TextTruncate.None -- never "x0(": fit the width instead
				Parts.fit(qty, qty.Size.X.Offset - 4, qty.TextSize, 9)
			end
		elseif item.Footer then -- Items: bold outlined count at the bottom-right, no plate
			local qty = Parts.text(card, { Name = "Qty", Text = item.Footer, TextSize = px(tsize(34, 22)) })
			qty.AnchorPoint = Vector2.new(1, 1)
			qty.Position = UDim2.new(1, -math.floor(w * 0.13), 1, -px(8))
			qty.Size = UDim2.fromOffset(math.floor(w * 0.7), px(34))
			qty.TextXAlignment = Enum.TextXAlignment.Right
		end
		if item.CornerBadge then
			local badge = img(card, {
				Name = "CornerBadge",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -px(14), 0, px(12)),
				Size = UDim2.fromOffset(px(28), px(32)),
			})
			Parts.image(
				badge,
				if item.CornerBadge == "Lock"
					then Shared.Padlock
					elseif item.CornerBadge == "Check" then Shared.Tick
					else item.CornerBadge
			) -- the shared bare padlock / tick
		end
		card.Activated:Connect(function()
			if onSelect then
				onSelect(item)
			end
		end)
		cards[item.Id] = card
		cardKey[card] = itemKey(item)
	end

	-- Everything a card draws, so a changed die level / equip / count rebuilds and an unrelated field (gold, stats) does not.
	local builtKey
	-- Card sets of other tabs, kept off-screen by gridKey so switching back re-parents them instead of rebuilding ~50 cards
	-- (that rebuild was the hitch on a tab switch). Oldest dropped past CACHE_MAX.
	local cache, cacheOrder = {}, {}
	local CACHE_MAX = 4
	local function layoutKey(): string
		return table.concat(
			{ kind, tostring(tinted), tostring(cosCard), tostring(fallback), tostring(compactNow), cardW, cardH },
			"\2"
		)
	end
	local function gridKey(): string
		local parts = { layoutKey() }
		for _, it in items do
			table.insert(parts, itemKey(it))
		end
		return table.concat(parts, "\2")
	end
	local fill -- LazyFill handle while the cards of the current set are still being built
	local builtLayout
	local function rebuild()
		local g = GRIDS[kind]
		local compact = parent:GetAttribute("Compact") == true and not cellLook(kind) -- phones draw the Dice-tab cells too
		compactNow = compact
		local W, H = parent.Size.X.Offset, parent.Size.Y.Offset
		local side = if compact then 6 else g.side
		local phoneCells = cellLook(kind) and parent:GetAttribute("Compact") == true -- phone panel: 3 square columns, tighter gaps
		local gx, gy =
			if compact then 6 elseif phoneCells then 10 else g.gx, if compact then 6 elseif phoneCells then 10 else g.gy
		local m = if compact then 0 else CARD_M -- visible card + margin = cell
		cellM = m
		-- Every tab reserves the scrollbar column the same way: Full centres the card ink in [FULL_L, W - FULL_R]
		-- (bar ink at W - 19, so ~10 px clear of the last column); Compact keeps its own side/reserve.
		local lead = if compact then 7 else 0 -- phones: extra left margin keeps the selected column-1 halo off the panel rim
		local fl = if cellLook(kind) then FULL_L + 13 else FULL_L -- dice: the selection box sits ~9 px outside a cell, keep it clear of the slot edge
		local inner = if compact then W - 2 * side - 21 - lead else W - fl - FULL_R
		local cols = math.min(
			if phoneCells then 3 else g.cols,
			math.max(1, math.floor((inner + gx) / ((if phoneCells then 66 else MIN_CARD_W) + gx)))
		)
		cardW = math.min(if compact then 190 else g.maxW or 190, math.floor((inner - (cols - 1) * gx) / cols))
		local pt = if compact then 10 else TOP + (if cellLook(kind) then 6 else 0) -- compact: 10 px for the selected glow (the thin toolbar sits above the grid slot)
		local rows, c0, capped
		if compact then -- whole rows that fill the height: the row count whose card height stays nearest the aspect height
			c0 = math.floor(cardW / g.aspect)
			local best
			for n = 1, 4 do
				local ch = (H - pt - 2 - GLOW_Y - (n - 1) * gy) / n
				if
					ch >= 40
					and ch >= c0 * 0.85
					and (not best or math.abs(math.log(ch / c0)) < math.abs(math.log(best / c0)))
				then
					best, rows = ch, n
				end
			end
			rows = rows or 1
			cardH = math.floor((H - pt - 2 - GLOW_Y - (rows - 1) * gy) / rows)
			capped = cardH > c0 -- keep the card aspect: the spare height shows the start of the next row
			cardH = math.min(cardH, c0)
		else -- whole rows fill the slot: the last row ends BOT above it
			-- Cosmetics panel is taller by the Dice footer (+ gap): size the cards as on the Dice tab
			-- Dice: the loadout strip is gone and the slot grew by DICE_EXTRA; the cards keep their old size and the spare
			-- height shows the start of a third row (the edge fade hints it scrolls).
			local refH = if kind == "Dice" then H - DICE_EXTRA else H
			cardH = math.floor((refH - BOT - TOP - m - (g.rows - 1) * gy) / g.rows)
			rows = g.rows -- whole rows at rest: the resting view shows g.rows full cards high
			if cellLook(kind) then
				cardH = cardW -- square cells; the spare height shows the start of the next row
			end
			capped = cellLook(kind)
		end
		layout.CellSize = UDim2.fromOffset(cardW + m, cardH + m)
		layout.CellPadding = UDim2.fromOffset(gx - m, gy - m)
		-- Rows are left-aligned (a lone result sits in column 1); the whole column block is centred by padding.
		local pad = (if compact then side + lead else fl - math.floor(m / 2))
			+ (if compact then math.floor((inner - (cols * cardW + (cols - 1) * gx)) / 2) else 0) -- Full: always flush left
		gridPad.PaddingLeft = UDim.new(0, pad + GLOW_X)
		gridPad.PaddingRight = UDim.new(0, GLOW_X) -- the cells need the full width: only the glow margin is kept on the right
		local barW = if compact then 8 else 6 -- Full: a thin thumb at the grid edge
		gridPad.PaddingTop = UDim.new(0, pt)
		local pitch = cardH + gy
		rows = rows or math.max(1, math.floor((H - pt - 2 - m + gy) / pitch))
		visibleH = rows * pitch - gy + pt + 2 + m -- cells overhang the pitch by their margin -- leftover height stays inside the panel
		if capped then
			visibleH = H - GLOW_Y
		end
		fade.Size = UDim2.new(1, 2 * GLOW_X, 0, visibleH + GLOW_Y)
		-- Full: the scrollbar track spans exactly the card ink (first card top to last visible card bottom); phones: thumb
		-- ink ends >= 3 px before the panel rim
		local topOff, trackH = 0, visibleH
		if not compact then
			topOff = pt + math.floor(m / 2)
			local bottom = if capped then H - GLOW_Y - BOT else visibleH - 2 - math.floor(m / 2)
			trackH = math.max(40, bottom - topOff)
		end
		bar.Layout(trackH, barW, if compact then 8 else 0)
		if not compact then
			track.Position = UDim2.new(1, 0, 0, topOff)
		end
		updateFade()
		local key = gridKey()
		if builtKey ~= key then
			local lk = layoutKey()
			local partial = fill ~= nil and not fill:IsDone()
			if fill then
				fill:Cancel()
				fill = nil
			end
			local hit = cache[key]
			local patch = hit == nil and builtKey ~= nil and builtLayout == lk
			if patch then -- same look, other items (a die levelled, a search): keep the cards that still match, rebuild the rest
				local byId = {}
				for _, it in items do
					byId[it.Id] = it
				end
				for id, c in cards do
					local it = byId[id]
					if not it or cardKey[c] ~= itemKey(it) then
						c:Destroy()
						cards[id] = nil
					end
				end
			elseif builtKey ~= nil and not partial then -- park the current set (not destroyed) for a switch back
				for _, c in cards do
					c.Parent = nil
				end
				cache[builtKey] = cards
				table.insert(cacheOrder, builtKey)
				while #cacheOrder > CACHE_MAX do
					local old = table.remove(cacheOrder, 1)
					for _, c in cache[old] do
						c:Destroy()
					end
					cache[old] = nil
				end
				cards = {}
			else -- nothing to keep, or a half-built set that must never be parked
				for _, c in cards do
					c:Destroy()
				end
				cards = {}
			end
			if hit then
				cache[key] = nil
				table.remove(cacheOrder, table.find(cacheOrder, key))
				cards = hit
				for _, c in cards do
					c.Parent = scroll
				end
			else
				local todo = {}
				for i, item in items do
					local c = cards[item.Id]
					if c then
						c.LayoutOrder = i
					else
						table.insert(todo, { item = item, order = i })
					end
				end
				if #todo > 0 then
					-- first screenful now (near the scroll offset), the rest in 4 ms slices; invisible stand-ins hold the layout
					local f
					f = LazyFill.run(scroll, todo, function(e)
						buildCard(e.item, e.order)
					end, {
						sync = cols * (math.ceil(visibleH / pitch) + 1),
						placeholder = function(e)
							return make("Frame", {
								Name = "Slot",
								BackgroundTransparency = 1,
								BorderSizePixel = 0,
								LayoutOrder = e.order,
							})
						end,
						onDone = function()
							if fill == f then
								fill = nil
							end
						end,
					})
					fill = if f:IsDone() then nil else f
				end
			end
		end
		builtLayout = layoutKey()
		builtKey = key
		empty.Text = emptyText
		empty.Visible = #items == 0
		updateFade()
	end
	connect(conns, parent:GetAttributeChangedSignal("Compact"), rebuild)
	connect(conns, parent:GetPropertyChangedSignal("Size"), rebuild)
	connect(conns, parent:GetPropertyChangedSignal("AbsoluteSize"), function()
		if compactNow then
			rebuild()
		end
	end)

	function api:SetKind(k: string)
		-- Every tab's cells are rarity-tinted (border and background); Cosmetics draw as Dice cards
		kind = if GRIDS[k] then k else "Dice"
		tinted, cosCard = true, k == "Cosmetics"
	end
	function api:SetItems(list)
		items = list
		-- Reopening a menu with the same cards (gold ticks do not change a card) keeps them: no rebuild, no hitch.
		if builtKey == nil or gridKey() ~= builtKey then
			rebuild()
		end
	end
	-- Replace mode: the cards in `ids` ({ [id] = true }) shake in small movements and carry a gold ring; nil ends it.
	local pickIds: { [string]: boolean }?
	local pickConn: RBXScriptConnection?
	local pickShaken: { [Instance]: boolean } = {}
	local function endPick(card: Instance)
		if card.Parent then
			(card :: any).Rotation = 0
			local ring = card:FindFirstChild("PickRing")
			if ring then
				(ring :: any).Visible = false
			end
		end
		pickShaken[card] = nil
	end
	local function stepPick()
		local t = os.clock()
		for id, card in cards do
			if pickIds and pickIds[id] then
				local ring = card:FindFirstChild("PickRing")
				if not ring then
					ring = make("Frame", {
						Name = "PickRing",
						BackgroundTransparency = 1,
						Size = UDim2.fromScale(1, 1),
						ZIndex = card.ZIndex + 6,
					}, card)
					make("UICorner", { CornerRadius = UDim.new(0, 12) }, ring)
					make("UIStroke", { Color = GOLD, Thickness = 3 }, ring)
				end
				ring.Visible = true
				card.Rotation = math.sin(t * 26 + #id * 1.7) * 2.2
				pickShaken[card] = true
			elseif pickShaken[card] then
				endPick(card)
			end
			local veil = card:FindFirstChild("PickVeil")
			if pickIds and not pickIds[id] then
				if not veil then
					veil = make("Frame", { Name = "PickVeil", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.48, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Active = false, ZIndex = card.ZIndex + 8 }, card)
					make("UICorner", { CornerRadius = UDim.new(0, 12) }, veil)
				end
				veil.Visible = true
			elseif veil then
				veil.Visible = false
			end
		end
	end
	function api:SetPickTargets(ids: { [string]: boolean }?)
		pickIds = ids
		if ids then
			if not pickConn then
				pickConn = RunService.Heartbeat:Connect(stepPick)
			end
		else
			if pickConn then
				pickConn:Disconnect()
				pickConn = nil
			end
			for card in table.clone(pickShaken) do
				endPick(card)
			end
			for _, card in cards do
				local veil = card:FindFirstChild("PickVeil")
				if veil then veil.Visible = false end
			end
		end
	end
	function api:SetSelected(id: string?)
		selected = id
		for cid, card in cards do
			card.SelRim.Visible = cid == id
			local badge = card:FindFirstChild("SelBadge")
			if badge then
				badge.Visible = cid == id
			end
		end
	end
	function api:OnSelect(cb)
		onSelect = cb
	end
	function api:SetEmptyText(s: string?)
		emptyText = s or "Nothing here yet"
		empty.Text = emptyText
	end
	-- Glyph (BagSprites key or id) for items without art; tinted by rarity.
	function api:SetFallback(ref: string?)
		fallback = ref
	end
	function api:ResetScroll()
		scroll.CanvasPosition = Vector2.zero
	end
	function api:GetScroll(): number
		return scroll.CanvasPosition.Y
	end
	function api:SetScroll(y: number)
		scroll.CanvasPosition = Vector2.new(0, y)
	end
	function api:Destroy()
		api:SetPickTargets(nil)
		if fill then
			fill:Cancel()
			fill = nil
		end
		for _, set in cache do
			for _, c in set do
				c:Destroy()
			end
		end
		disconnectAll(conns)
		root:Destroy()
	end
	return api
end

-- Detail ----------------------------------------------------------------------------------------------------

local STAT_GREEN = Color3.fromRGB(110, 222, 70)
local GOLD_TEXT = "#F9C735"
local GAIN_GREEN = Color3.fromRGB(124, 255, 124) -- the "+N" a level-up adds (the same green as the inventory's crit preview)
-- Action buttons: one size on every tab. Full: ink 120x67 with ~10 px corners (slice scale BTN_K, ref), 8 px ink gap; Compact: 127x48, 8 px gap.
local BTN_W, BTN_H, BTN_GAP = 117, 51, 8 -- mockup action row: 117/100/101 x 51 (equal widths here), 10 px gaps
local BTN_DROP = -10 -- Full: the row ends 10 px above the slot bottom
local MIN_GAP = 8 -- Full: least clear space between blocks and above the action row

-- One template for every tab. Full tier: elements sit at reference offsets from the slot top (art overlaps the tag
-- row, name overlaps the art), later blocks flow with equal gaps (>= MIN_GAP, the last one above the action row); the
-- action row is pinned to the slot bottom. When the panel is short the art shrinks first (to 60%), then the gaps, else
-- the body scrolls above the row. Compact keeps the old stacked flow with a scroll.
function Parts.Detail(parent)
	local api, conns = {}, {}
	local onAction, onStep
	local onPreview: (string?) -> () = function(_gain: string?) end -- the UPGRADE hover/hold tells the toolbar what a level-up adds
	local fallback, lastModel
	local hasHeader, subH, descH, divH, extraH, nameH = false, 0, 0, 0, 0, 44
	local lay = {}
	-- per-model action row: `drop` (Dice sits it a little lower) and `costRise`, the room an UPGRADE cost tag takes above it
	local drop, costRise = BTN_DROP, 0
	local function actionTop(): number
		return BTN_H - drop + 2 + costRise
	end
	local function compact(): boolean
		return parent:GetAttribute("Compact") == true
	end
	local function side(): number
		return if compact() then 14 else 16
	end

	local root = make("Frame", {
		Name = "DetailBody",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = parent.ZIndex,
	}, parent)
	local scroll = make("ScrollingFrame", {
		Name = "Scroll",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, -76), -- refit by relayout
		CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 0, -- the styled bar below replaces the native gold one; wheel, touch and drag still scroll
		ScrollBarImageTransparency = 1,
		ZIndex = root.ZIndex + 1,
	}, root)
	local bar = Parts.scrollBar(root, scroll, scroll.ZIndex + 2)
	local function refreshBar()
		bar.Track.Visible = parent:GetAttribute("Compact") ~= true
			and scroll.AbsoluteCanvasSize.Y > scroll.AbsoluteWindowSize.Y + 1
	end
	connect(conns, scroll:GetPropertyChangedSignal("AbsoluteCanvasSize"), refreshBar)
	connect(conns, scroll:GetPropertyChangedSignal("AbsoluteWindowSize"), refreshBar)
	local body =
		img(scroll, { Name = "Body", Size = UDim2.new(1, -40, 0, 490), Position = UDim2.fromOffset(20, 0) }, "Frame")
	local function slot(name, parentFrame)
		return img(parentFrame or body, {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.new(1, 0, 0, 30),
		}, "Frame")
	end
	local function centredRow(frame, gap)
		return make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, gap),
		}, frame)
	end

	local tags = slot("TopTags")
	tags.ZIndex = body.ZIndex + 6 -- tags and the ribbon sit over the art glow
	local header = slot("Header")
	header.ZIndex = body.ZIndex + 6
	local ribbon =
		img(header, { Name = "Ribbon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	ribbon.Visible = false -- the header is a code-drawn rarity pill (Show)
	local ribbonText = Parts.text(ribbon, {
		Name = "Label",
		TextSize = 20,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0.6, 0.6),
	}, 2)
	local flagL = img(body, { Name = "FlagLeft", AnchorPoint = Vector2.new(0.5, 0), Visible = false })
	Parts.image(flagL, "CosFlagLeft")
	local flagR = img(body, { Name = "FlagRight", AnchorPoint = Vector2.new(0.5, 0), Visible = false })
	Parts.image(flagR, "CosFlagRight")
	local preview = slot("Preview")
	local glow = img(preview, {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(150, 150),
	})
	local ring = img(preview, {
		Name = "Ring",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -38), -- under the art's base, 17+ px above the name
		Visible = false,
	})
	Parts.image(ring, "GlowRing")
	local icon = img(preview, {
		Name = "Icon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(112, 112),
		ZIndex = glow.ZIndex + 2,
	})
	local nameRibbon = img(
		body,
		{ Name = "NameRibbon", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = body.ZIndex + 1 }
	)
	Parts.image(nameRibbon, "ItemsNameRibbon")
	local name =
		Parts.text(body, { Name = "Name", TextSize = 38, AnchorPoint = Vector2.new(0.5, 0), ZIndex = body.ZIndex + 2 })
	local subline = slot("Subline")
	centredRow(subline, 10)
	local descBox =
		img(body, { Name = "Description", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(1, 0, 0, 30) }) -- QtyField inset box when boxed, bare text otherwise
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, descBox)
	local descStroke = Chrome.stroke(descBox, FIELD_RIM, 2)
	descStroke.Enabled = false
	local desc = Parts.text(descBox, {
		Name = "Text",
		TextSize = 18,
		TextWrapped = true,
		TextColor3 = WHITE,
		Size = UDim2.new(1, -28, 1, -6), -- the text's own line height is ~0.95 of its size: leave it room
		Position = UDim2.fromOffset(14, 3),
	}, 2)
	desc.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Medium)
	local divider = img(body, { Name = "Divider", AnchorPoint = Vector2.new(0.5, 0) })
	Parts.image(divider, "DividerGold")
	local extra = slot("Extra")
	local actions = img(root, {
		Name = "ActionRow",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, -32, 0, BTN_H),
		ZIndex = scroll.ZIndex + 1,
	}, "Frame")
	local actionsList = centredRow(actions, BTN_GAP)
	local placeholder = Parts.text(root, {
		Name = "Placeholder",
		Text = "Select an item",
		TextSize = 24,
		TextColor3 = SOFT,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -40, 0, 40),
	})

	local function bodyW(): number
		return parent.Size.X.Offset - 2 * side()
	end

	local function stretchTo(inst, spriteName: string, inkW: number, inkH: number)
		local bw, bh = Parts.inkBox(spriteName, inkW, inkH)
		inst.Size = UDim2.fromOffset(bw, bh)
		inst.ScaleType = Enum.ScaleType.Stretch
	end

	local function relayoutFull()
		if not lay.topY then -- nothing shown yet
			return
		end
		local w = bodyW()
		local function at(inst, y, h)
			inst.AnchorPoint = Vector2.new(0.5, 0)
			inst.Position = UDim2.new(0.5, 0, 0, math.floor(y))
			inst.Size = UDim2.new(1, 0, 0, h)
		end
		scroll.ScrollBarThickness = 0
		actions.Size = UDim2.new(1, -32, 0, BTN_H)
		actions.Position = UDim2.new(0.5, 0, 1, drop)
		body.Position = UDim2.fromOffset(side(), 0)
		divH = if divider.Visible then (if lay.line then 2 else math.floor(w * 0.9 * 54 / 709)) else 0
		tags.Visible, header.Visible = not hasHeader, hasHeader
		at(if hasHeader then header else tags, lay.topY, if hasHeader then 56 else 36)
		stretchTo(ribbon, "NameRibbon", 292, 56)
		ribbonText.Size = UDim2.fromScale(0.66, 0.6)
		Parts.fit(ribbonText, ribbon.Size.X.Offset * 0.58, 26, 12)
		-- Spare height after the name, the blocks and MIN_GAP in each of the (blocks + 1) gaps. Spare: 40% (max 40 px)
		-- grows the art and pushes the name down, the rest widens every gap evenly. Short: take it from the art
		-- (down to 60%), then from the gaps between blocks (down to 4).
		local blocks = (if subH > 0 then 1 else 0)
			+ (if descH > 0 then 1 else 0)
			+ (if divH > 0 then 1 else 0)
			+ (if extraH > 0 then 1 else 0)
		local used = subH + descH + divH + extraH
		local slack = parent.Size.Y.Offset - actionTop() - (lay.nameY + nameH + used + MIN_GAP * (blocks + 1))
		local grow, cut, gap = 0, 0, MIN_GAP
		if slack >= 0 then
			grow = math.clamp(math.floor(slack * 0.4), 0, 40)
			gap = MIN_GAP + (slack - grow) / (blocks + 1)
		else
			cut = math.min(-slack, math.floor(lay.artH * 0.4))
			slack += cut
			if slack < 0 and blocks > 0 then
				local d = math.min(-slack / blocks, MIN_GAP - 4)
				gap -= d
				slack += d * blocks
			end
		end
		local artH, nameY = lay.artH + grow - cut, lay.nameY + grow - cut
		scroll.Size = if slack < 0 then UDim2.new(1, 0, 1, -(actionTop() + MIN_GAP)) else UDim2.fromScale(1, 1)
		at(preview, lay.artY, artH)
		local g = math.min(artH * 1.5, w, 2 * (lay.artY + artH / 2 - 14)) -- top stays 14 px under the panel top (inside the rim)
		glow.Size = UDim2.fromOffset(g, g)
		icon.Size = UDim2.fromOffset(artH, artH)
		ring.Visible = lay.ring == true
		stretchTo(ring, "GlowRing", 280, 93)
		for i, flag in { flagL, flagR } do
			flag.Visible = lay.flags == true
			stretchTo(flag, if i == 1 then "CosFlagLeft" else "CosFlagRight", 77, 122)
			local fx = math.floor(parent.Size.X.Offset * 0.371 + 0.5) -- 156 at the reference width, follows the panel
			flag.Position = UDim2.new(0.5, if i == 1 then -fx else fx, 0, lay.flagY)
		end
		nameRibbon.Visible = lay.nameRibbon == true
		stretchTo(nameRibbon, "ItemsNameRibbon", 358, 84) -- ref ribbon: 44 px body, 55 px with the gold edges
		nameRibbon.Position = UDim2.new(0.5, 0, 0, nameY + nameH / 2)
		at(name, nameY + (lay.nameDY or 0), nameH)
		local ys = lay.ys -- fixed mockup rows (the Dice detail); other tabs flow
		if ys then
			at(preview, lay.artY, lay.artH)
			glow.Size = UDim2.fromOffset(math.min(lay.artH * 1.6, w), math.min(lay.artH * 1.6, w))
			icon.Size = UDim2.fromOffset(lay.artH, lay.artH)
			at(name, lay.nameY, nameH)
		end
		local y = nameY + nameH + gap
		local bottom = y
		if subH > 0 then
			at(subline, if ys then ys.Sub else y, subH)
			y += subH + gap
		end
		if descH > 0 then
			at(descBox, if ys then ys.Desc else y, descH)
			if descBox.BackgroundTransparency == 0 then -- boxed: reference box is 407 px wide, wider than the text column
				descBox.Size = UDim2.fromOffset(math.min(381, parent.Size.X.Offset - 34), descH) -- ref: 11-12 px clear of the panel rim on both sides; a narrow panel keeps the same clearance
			end
			y += descH + gap
		end
		if divH > 0 then
			at(divider, y, divH)
			divider.Size = UDim2.fromOffset(if lay.line then math.min(340, w) else math.floor(w * 0.9), divH)
			y += divH + gap
		end
		local extraEff = extraH
		if extraH > 0 then
			-- Dice (fixed mockup rows): the stats block shrinks (>= 0.72) to end inside the window, below the description, and
			-- sits at its mockup row or lifted to fit; other tabs flow at y at full size.
			local fit = extra:FindFirstChild("FitScale") or make("UIScale", { Name = "FitScale" }, extra)
			fit.Scale = 1
			local top = y
			if ys then
				local topMin = ys.Desc + descH + MIN_GAP
				local winH = parent.Size.Y.Offset - actionTop() - MIN_GAP
				fit.Scale = math.clamp((winH - topMin) / extraH, 0.85, 1) -- 0.85: the stat rows keep their gaps; the rest scrolls
				top = math.max(math.min(ys.Extra, winH - extraH * fit.Scale), topMin)
				extraEff = extraH * fit.Scale
			end
			at(extra, top, extraH)
			y += extraH
		end
		bottom = math.max(y, bottom)
		if ys then
			bottom = extra.Position.Y.Offset + extraEff
			scroll.Size = UDim2.new(1, 0, 1, -(actionTop() + MIN_GAP))
			-- thin gray track in the gutter beside the content (inset 8 px top and bottom), clear of the rows and the action row
			local winH = parent.Size.Y.Offset - actionTop() - MIN_GAP
			bar.Layout(math.max(40, winH - 16), 6, 7)
			bar.Track.Position = UDim2.new(1, -7, 0, 8)
			if bottom > winH then
				bottom += MIN_GAP -- the last row scrolls fully clear of the window's bottom edge
			end
		end
		body.Size = UDim2.new(1, -2 * side(), 0, bottom)
		scroll.CanvasSize = UDim2.fromOffset(0, bottom)
		refreshBar()
		subline.Visible, descBox.Visible, extra.Visible = subH > 0, descH > 0, extraH > 0
	end

	local function relayout()
		if not compact() then
			relayoutFull()
			return
		end
		local btnH, pad = btnMin(parent), 8
		local gap = 3
		local y0 = if hasHeader then 11 else 15 -- clear of the panel rim and its corner (tags: a few px of fill under the rim outline)
		local viewH = parent.Size.Y.Offset - (btnH + pad + 6 + costRise)
		local s = side()
		scroll.Size = UDim2.new(1, 0, 0, math.max(0, viewH))
		scroll.ScrollBarThickness = 0 -- the native bar drew outside the rim; touch / wheel / drag still scroll
		refreshBar()
		actions.Size = UDim2.new(1, -16, 0, btnH)
		actions.Position = UDim2.new(0.5, 0, 1, -pad)
		body.Position = UDim2.fromOffset(s, 0)
		local w = bodyW()
		divH = if divider.Visible then (if lay.line then 2 else 12) else 0
		local topH = if hasHeader then 34 else 24
		local heights = { topH, nameH, subH, descH, divH, extraH }
		local n, fixed = 1, 0 -- 1 = the art block
		for _, h in heights do
			if h > 0 then
				n += 1
				fixed += h
			end
		end
		local free = viewH - y0 - fixed - gap * (n - 1)
		local ART_MIN = 44 -- hero icon (0.92 x) must reach the grid icon size
		if free < ART_MIN then -- tight panel: take the height from the block gaps, then the ribbon, before shrinking the hero
			gap = 1
			free = viewH - y0 - fixed - gap * (n - 1)
			if free < ART_MIN and hasHeader then
				local cut = math.min(topH - 26, ART_MIN - free)
				topH -= cut
				free += cut
			end
		end
		local artH = math.clamp(free, ART_MIN, 170)
		local y = y0 -- clear of the panel rim
		local function put(inst, h)
			inst.AnchorPoint = Vector2.new(0.5, 0)
			inst.Position = UDim2.new(0.5, 0, 0, math.floor(y))
			inst.Size = UDim2.new(1, 0, 0, h)
			y += h + gap
		end
		tags.Visible, header.Visible = not hasHeader, hasHeader
		put(if hasHeader then header else tags, topH)
		local artY = y
		put(preview, artH)
		glow.Size = UDim2.fromOffset(
			math.min(artH * 1.5, 2 * (artY + artH / 2), w),
			math.min(artH * 1.5, 2 * (artY + artH / 2), w)
		)
		icon.Size = UDim2.fromOffset(artH * 0.92, artH * 0.92)
		ring.Visible, flagL.Visible, flagR.Visible, nameRibbon.Visible = false, false, false, false
		put(name, nameH)
		if subH > 0 then
			put(subline, subH)
		end
		if descH > 0 then
			put(descBox, descH)
			if descBox.BackgroundTransparency == 0 then
				descBox.Size = UDim2.new(1, -24, 0, descH)
			end
		end
		if divH > 0 then
			put(divider, divH)
			divider.Size = UDim2.fromOffset(math.floor(w * 0.9), divH)
		end
		if extraH > 0 then
			put(extra, extraH)
		end
		local total = math.max(0, y - gap)
		body.Size = UDim2.new(1, -2 * s, 0, total)
		scroll.CanvasSize = UDim2.fromOffset(0, total)
		ribbon.Size = UDim2.fromOffset(math.floor(topH * 547 / 125), topH)
		ribbon.ScaleType = Enum.ScaleType.Fit
		ribbonText.Size = UDim2.fromScale(0.66, 0.6)
		Parts.fit(ribbonText, ribbon.Size.X.Offset * 0.66, 14, 10)
		-- the Description frame/text is wholly inside body width
		subline.Visible, descBox.Visible, extra.Visible = subH > 0, descH > 0, extraH > 0
	end

	local function renderSubline(sub)
		clearChildren(subline, "UIListLayout")
		local c = compact()
		subH = 0
		if not sub then
			return
		end
		-- dark pill with a copper rim (no sprite): "Quantity: x1,248"; Gold paints the count yellow
		local function qtyPill(text, gold, h, w, order)
			local size = if c then 17 else 28
			local pw = if c then math.max(160, measure(text, size) + 40) else w
			local pill =
				img(subline, { Name = "QtyPill", Size = UDim2.fromOffset(pw, h), LayoutOrder = order }, "Frame")
			pill.BackgroundTransparency = 0
			pill.BackgroundColor3 = FIELD_FILL
			make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
			make("UIStroke", { Color = FIELD_RIM, Thickness = 2 }, pill)
			local lbl = Parts.text(pill, { Text = text, TextSize = size, Size = UDim2.fromScale(1, 1) }, 2)
			if gold then
				local a, b = string.match(text, "^(.-)(x[%d,]+)$")
				if a then
					lbl.RichText = true
					lbl.Text = a .. '<font color="' .. GOLD_TEXT .. '">' .. b .. "</font>"
				end
			end
		end
		local list = subline:FindFirstChildOfClass("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.Padding = UDim.new(0, 10)
		if sub.Kind == "Level" then
			local rowH = if c then 26 else 28
			subH = rowH
			local row = subline
			if sub.Copies then -- the level row over a copies pill: the Level subline stacks two rows
				row = img(subline, { Name = "LevelRow", Size = UDim2.new(1, 0, 0, rowH), LayoutOrder = 1 }, "Frame")
				centredRow(row, 10)
				list.FillDirection = Enum.FillDirection.Vertical
				list.Padding = UDim.new(0, if c then 3 else 4)
			end
			local txt = ("Lv. %d / %d"):format(sub.Value, sub.Max)
			local size = if c then 17 else 26
			local tw = measure(txt, size) + 6
			Parts.text(row, { Text = txt, TextSize = size, Size = UDim2.fromOffset(tw, rowH), LayoutOrder = 1 }, 2)
			local barW = math.clamp(bodyW() - tw - 12, 100, 195)
			local track, fill = Chrome.track(row, {
				Name = "LevelBar",
				Size = UDim2.fromOffset(barW, if c then 17 else 16),
				LayoutOrder = 2,
				ZIndex = row.ZIndex + 1,
			}, sub.FillColor)
			local frac = sub.Progress or sub.Value / math.max(1, sub.Max) -- spare copies / next cost (Dice tab)
			fill.Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1)
			fill.Visible = frac > 0
			track.Name = "LevelBar"
			if sub.Copies then -- spare copies toward the next level, written on the bar
				Parts.text(track, {
					Name = "Copies",
					Text = sub.Copies,
					TextSize = if c then 14 else 16,
					Size = UDim2.fromScale(1, 1),
					ZIndex = track.ZIndex + 3,
				}, 1)
			end
		elseif sub.Kind == "Qty" then
			subH = if c then 28 else (sub.H or 36)
			qtyPill(sub.Text, sub.Gold, subH, sub.W or 226, 0)
		elseif c then
			subH = 28
			Parts.Pill(subline, "Purple", sub.Text, { H = subH, MinW = 100, TextSize = 17, Icon = sub.Icon })
		else
			local pill =
				Parts.Pill(subline, "Wide", sub.Text, { InkW = 258, InkH = 38, TextSize = 23, Icon = sub.Icon })
			subH = pill.Size.Y.Offset
		end
	end

	-- Stat cells that carry a `Gain` (the green "+N" a level-up adds) register a toggle here; UPGRADE flips them while it is
	-- hovered or held. Rebuilt with every render.
	local previews = {}
	local function setPreview(on: boolean)
		for _, toggle in previews do
			toggle(on)
		end
	end

	local function renderStatsFull(list)
		-- header: 206x35 purple pill with diamonds + side lines; then ONE contiguous block of rows (ink pitch 33.5)
		local hp = Parts.text(extra, { Name = "StatsHeader", Text = "COMBAT STATS", Size = UDim2.fromOffset(190, 22) })
		hp.TextSize = Parts.fitSize("COMBAT STATS", 186, 20, 12)
		hp.TextTruncate = Enum.TextTruncate.None
		hp.AnchorPoint, hp.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, -1)
		local half = measure("COMBAT STATS", hp.TextSize) / 2 + 8
		for _, sx in { -1, 1 } do -- flat grey rules from the text to the panel edges (315 wide in all)
			local ln = img(extra, {
				Name = "StatsRule",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, sx * (half + 157.5) / 2, 0, 10),
				Size = UDim2.fromOffset(157.5 - half, 2),
			}, "Frame")
			ln.BackgroundTransparency, ln.BackgroundColor3 = 0, Chrome.PanelRim
		end
		-- Two columns of two-line cells: icon + title on top, the number below (and, while UPGRADE is hovered or held, the
		-- green "+N" a level-up adds). The panel scrolls when the cells outgrow it; an odd last cell spans both columns.
		local n = #list
		local rw, gap, ch = 356, 6, 54
		local cw = math.floor((rw - gap) / 2)
		local pitch = ch + 4
		for i = 1, n do
			local st = list[i]
			local w = if i == n and n % 2 == 1 then rw else cw
			local dx = if w == rw then 0 else (if (i - 1) % 2 == 0 then -1 else 1) * (cw + gap) / 2
			local r = img(extra, {
				Name = "Stat" .. i,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, dx, 0, 21 + math.floor((i - 1) / 2) * pitch),
				Size = UDim2.fromOffset(w, ch),
			})
			skinField(r, 10)
			local ic = img(r, {
				Size = UDim2.fromOffset(26, 26),
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(12, 15),
			})
			Parts.image(ic, st.Icon)
			Parts.text(r, {
				Name = "Title",
				Text = st.Label,
				TextSize = Parts.fitSize(st.Label, w - 54, 21, 12),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.None,
				Position = UDim2.fromOffset(44, 2),
				Size = UDim2.fromOffset(w - 54, 26),
			}, 2)
			local value = Parts.text(r, {
				Name = "Value",
				Text = st.Value,
				TextSize = 28,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = st.Color or STAT_GREEN,
				Position = UDim2.fromOffset(14, 26),
				Size = UDim2.fromOffset(w - 28, 26),
			}, 2)
			value.TextTruncate = Enum.TextTruncate.None
			Parts.fit(value, w - 28, 28, 12) -- long values ("+12.5% / 1.5s") shrink instead of cutting off
			if type(st.Gain) == "string" then
				local gain = Parts.text(r, {
					Name = "Gain",
					Text = st.Gain,
					TextSize = math.max(12, value.TextSize - 4),
					TextXAlignment = Enum.TextXAlignment.Left,
					TextColor3 = GAIN_GREEN,
					Visible = false,
					Position = UDim2.fromOffset(14 + math.ceil(measure(st.Value, value.TextSize)) + 8, 26),
					Size = UDim2.fromOffset(60, 26),
				}, 2)
				gain.TextTruncate = Enum.TextTruncate.None
				table.insert(previews, function(on: boolean)
					gain.Visible = on
				end)
			end
		end
		extraH = 21 + (math.ceil(n / 2) - 1) * pitch + ch
	end

	-- Pip-tier rows (PipAbilities.rows): chip (dice pips + "1-2") on the left in the COMBAT STATS card style, the tier text on
	-- the right. A tier with no text is a dimmed row with a lock and the chip only. Returns the block height.
	-- Pip positions on a die face (0-1 of the box), for the tier chips
	local DIE_FACES = {
		{ { 0.5, 0.5 } },
		{ { 0.22, 0.22 }, { 0.78, 0.78 } },
		{ { 0.22, 0.22 }, { 0.5, 0.5 }, { 0.78, 0.78 } },
		{ { 0.22, 0.22 }, { 0.78, 0.22 }, { 0.22, 0.78 }, { 0.78, 0.78 } },
		{ { 0.22, 0.22 }, { 0.78, 0.22 }, { 0.5, 0.5 }, { 0.22, 0.78 }, { 0.78, 0.78 } },
		{ { 0.22, 0.22 }, { 0.78, 0.22 }, { 0.22, 0.5 }, { 0.78, 0.5 }, { 0.22, 0.78 }, { 0.78, 0.78 } },
	}
	local function renderTiers(rows, w: number, c: boolean): number
		local holder = descBox:FindFirstChild("Tiers")
			or img(descBox, { Name = "Tiers", Size = UDim2.fromScale(1, 1) }, "Frame")
		holder:ClearAllChildren()
		local rw = if c then w else math.min(w, 356)
		local chipW, pad, gap = if c then 56 else 64, 8, 6
		local size = if c then 16 else 19
		local textW = rw - chipW - 2 * pad - 4
		local y = 0
		for i, row in rows do
			local lines = 1
			if not row.Locked then
				local wrapped = TextService:GetTextSize(row.Text, size, Enum.Font.Nunito, Vector2.new(textW, 1e5))
				lines = math.max(1, math.ceil(wrapped.Y / (size * 1.2)))
			end
			local h = math.max(44, lines * math.floor(size * 1.2) + 14) -- >= 44 design px, as the other touch rows
			local r = img(holder, {
				Name = "Tier" .. i,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, y),
				Size = UDim2.fromOffset(rw, h),
			})
			skinField(r, 10)
			local dim = if row.Locked then 0.55 else 0
			local chip = img(r, {
				Name = "Chip",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, pad, 0.5, 0),
				Size = UDim2.fromOffset(chipW, 38),
			}, "Frame")
			if row.Pips >= 7 then -- pip 7 is drawn as a gold star (GDD)
				local star = Parts.text(chip, {
					Name = "Star",
					Text = "\u{2605}",
					TextSize = 22,
					TextColor3 = GOLD,
					Position = UDim2.fromOffset(0, 0),
					Size = UDim2.new(1, 0, 0, 22),
				}, 2)
				star.TextTransparency = dim
			else
				-- Dots sit where the pips sit on a die face (1 centre, 3 diagonal, 5 four corners + centre), no frame
				local dots = img(chip, {
					Name = "Pips",
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 0),
					Size = UDim2.fromOffset(22, 22),
				}, "Frame")
				for d, at in DIE_FACES[math.clamp(row.Pips, 1, 6)] do
					local dot = img(dots, {
						Name = "Pip" .. d,
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(at[1], at[2]),
						Size = UDim2.fromOffset(6, 6),
					}, "Frame")
					dot.BackgroundTransparency, dot.BackgroundColor3 = dim, WHITE
					make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, dot)
				end
			end
			local lbl = Parts.text(chip, {
				Name = "Range",
				Text = row.Label,
				TextSize = 17,
				TextColor3 = if row.Locked then SOFT else STAT_GREEN,
				Position = UDim2.fromOffset(0, 22),
				Size = UDim2.new(1, 0, 0, 16),
			}, 2)
			lbl.TextTransparency = dim
			if row.Locked then
				local lock = img(r, {
					Name = "Lock",
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, chipW + 2 * pad, 0.5, 0),
					Size = UDim2.fromOffset(20, 23),
				})
				Parts.image(lock, Shared.Padlock)
				lock.ImageTransparency = 0.35
			else
				local t = Parts.text(r, {
					Name = "Text",
					Text = row.Text,
					TextSize = size,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					Position = UDim2.fromOffset(chipW + 2 * pad, 0),
					Size = UDim2.fromOffset(textW, h),
				}, 1)
				t.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Medium)
				t.TextTruncate = Enum.TextTruncate.None
			end
			y += h + gap
		end
		return y - gap
	end

	-- Materials: [-] [x1] [+] [MAX] (ink 61x53 / 141x45 / 60x53 / 99x53); Items: inline "Use Quantity:" row
	-- (43x42 buttons, borderless value, MAX 68x42). Both centred on the panel.
	local function renderStepperFull(model)
		local st = model.Stepper
		local on = st.Enabled ~= false
		local inline = model.StepInline == true
		local spec = if inline
			then {
				{ "Label", nil, 0, 124 },
				{ "Minus", "StepMinus", 128, 52, 47 },
				{ "Value", "Field", 176, 61, 42, nil, 32 },
				{ "Plus", "StepPlus", 232, 52, 47 },
				{ "Max", "Pill", 293, 68, 42, "MAX", 24 },
			}
			else {
				{ "Minus", "StepMinus", 0, 61, 53 },
				{ "Field", "Field", 70, 118, 45, "x" .. tostring(st.Qty), 36 },
				{ "Plus", "StepPlus", 200, 60, 53 },
				{ "Max", "Pill", 276, 99, 53, "MAX", 30 },
			}
		local span = if inline then 361 else 375 -- materials: 20 px clear of the rim on the left, 10 on the right
		local H = if inline then 46 else 58
		local r = img(extra, {
			Name = "Stepper",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(420, H),
		}, "Frame")
		local fitK = math.min(1, (parent.Size.X.Offset - 40) / (span + 2)) -- a narrow panel scales the row down, clear of the rim
		if fitK < 1 then
			make("UIScale", { Scale = fitK }, r)
		end
		local x0 = (420 - span) / 2 + (if inline then 0 else 5)
		for _, p in spec do
			local nm, sprite, x, iw, ih, str, tsz = p[1], p[2], p[3], p[4], p[5], p[6], p[7]
			if nm == "Label" then
				local l = Parts.text(r, {
					Name = "Label",
					Text = "Use Quantity:",
					TextXAlignment = Enum.TextXAlignment.Left,
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, x0 + x, 0.5, 0),
					Size = UDim2.fromOffset(iw + 6, H),
				}, 2)
				Parts.fit(l, iw + 6, 24, 14)
			else
				local code = sprite == "Field" or sprite == "Pill" -- code-drawn field / shared purple pill
				local bw, bh, k = iw, ih, nil
				if not code then
					bw, bh, k = Parts.inkBox(sprite, iw, ih)
				end
				local isField = nm == "Field" or nm == "Value"
				local b = img(r, {
					Name = nm,
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, x0 + x - (bw - iw) / 2, 0.5, 0),
					Size = UDim2.fromOffset(bw, bh),
				}, if isField then "ImageLabel" else "ImageButton")
				if sprite == "Field" then
					skinField(b, 10)
				elseif sprite == "Pill" then
					Parts.skinH(b, Shared.PillPurple, ih)
				else
					Parts.skin(b, sprite, k)
				end
				dimImage(b, on or isField)
				if not isField then
					Parts.interact(b)
					b.Activated:Connect(function()
						if onStep then
							onStep(if nm == "Minus" then -1 elseif nm == "Plus" then 1 else "max")
						end
					end)
				end
				if nm == "Value" then
					str = tostring(st.Qty)
				end
				if str then -- Minus / Plus have their glyph baked in
					local t = Parts.text(b, { Text = str, TextSize = tsz, Size = UDim2.fromScale(1, 1) })
					if not isField then
						dimLabel(t, on)
					end
				end
			end
		end
		extraH = H
	end

	local MAX_STAT = 18 -- phones: the largest size the 2x2 stat grid's text may take (it shrinks until the widest label fits)
	local function renderExtra(model)
		for _, ch in extra:GetChildren() do
			ch:Destroy()
		end
		local c = compact()
		extraH = 0
		table.clear(previews)
		local list = model.Stats
		if list and not c then
			renderStatsFull(list)
		elseif model.Stepper and not c then
			renderStepperFull(model)
		elseif list then
			local rowH, pitch = 38, 41 -- compact: label over value in each cell, so both can be big: 2x2 grid so all four rows fit without a scroll
			local top = 0 -- phones: no header, so every row fits above the buttons
			local cw = math.floor((bodyW() - 4) / 2)
			-- One text size for every label and value of the grid (owner): the largest size (<= 13) at which the widest value
			-- and every label still fit their half-width cell.
			local textX = 36 -- icon + gap
			local valSize, statSize = MAX_STAT, 15 -- values (largest that fits the half cell) and labels
			for _, st in list do
				valSize = math.min(valSize, Parts.fitSize(st.Value, cw - textX - 8, MAX_STAT, 10))
				statSize = math.min(statSize, Parts.fitSize(st.Label, cw - textX - 6, 15, 10))
			end
			for i = 1, #list do
				local st = list[i]
				local n = #list
				local rw = if i == n and n % 2 == 1 then bodyW() else cw -- an odd last row spans the grid: no hole
				local r = img(extra, {
					Name = "Stat" .. i,
					Position = UDim2.fromOffset(((i - 1) % 2) * (cw + 4), top + math.floor((i - 1) / 2) * pitch),
					Size = UDim2.fromOffset(rw, rowH),
				})
				skinField(r, 8)
				local ic = img(r, {
					Size = UDim2.fromOffset(24, 24),
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 5, 0.5, 0),
				})
				Parts.image(ic, st.Icon)
				Parts.text(r, {
					Text = st.Label,
					TextSize = statSize,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.None,
					Position = UDim2.fromOffset(textX, 1),
					Size = UDim2.fromOffset(rw - textX - 4, 18),
				}, 2)
				local value = Parts.text(r, {
					Text = st.Value,
					TextSize = valSize,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.None,
					TextColor3 = st.Color or STAT_GREEN,
					Position = UDim2.fromOffset(textX, 18),
					Size = UDim2.fromOffset(rw - textX - 6, 20),
				}, 2)
				if type(st.Gain) == "string" then -- UPGRADE held: the green "+N" a level-up adds replaces the value
					local gain = Parts.text(r, {
						Name = "Gain",
						Text = st.Gain,
						TextSize = valSize,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.None,
						TextColor3 = GAIN_GREEN,
						Visible = false,
						Position = UDim2.fromOffset(textX, 18),
						Size = UDim2.fromOffset(rw - textX - 6, 20),
					}, 3)
					table.insert(previews, function(on: boolean)
						gain.Visible = on
						value.Visible = not on
					end)
				end
			end
			extraH = top + (math.ceil(#list / 2) - 1) * pitch + rowH
		elseif model.Stepper then
			local st = model.Stepper
			local rowH = touchMin(parent) -- phones: every target >= 44 real px at the real scale
			local r = img(extra, { Name = "Stepper", Size = UDim2.new(1, 0, 0, rowH) }, "Frame")
			centredRow(r, 6)
			local on = st.Enabled ~= false
			local function stepBtn(nm, sprite, w, order, delta, str)
				local b = img(r, { Name = nm, Size = UDim2.fromOffset(w, rowH), LayoutOrder = order }, "ImageButton")
				if sprite == "Pill" then
					Parts.skinH(b, Shared.PillPurple, rowH)
				else
					Parts.skinH(b, sprite, rowH)
					b.ScaleType = Enum.ScaleType.Stretch -- whole art at its aspect, no slicing
				end
				dimImage(b, on)
				Parts.interact(b)
				if str then
					dimLabel(Parts.text(b, { Text = str, TextSize = 22, Size = UDim2.fromScale(1, 1) }), on)
				end
				b.Activated:Connect(function()
					if onStep then
						onStep(delta)
					end
				end)
			end
			stepBtn("Minus", "StepMinus", rowH, 1, -1)
			local field = img(r, {
				Name = "Field",
				Size = UDim2.fromOffset(math.clamp(bodyW() - (3 * rowH + 8 + 18), 48, 112), rowH),
				LayoutOrder = 2,
			})
			skinField(field, 10)
			dimImage(field, on)
			Parts.text(field, { Text = "x" .. tostring(st.Qty), TextSize = 20, Size = UDim2.fromScale(1, 1) })
			stepBtn("Plus", "StepPlus", rowH, 3, 1)
			stepBtn("Max", "Pill", rowH + 8, 4, "max", "MAX")
			extraH = rowH
		end
		extra.Visible = extraH > 0
	end

	-- Buttons: one size (Full 125x72 box = ink 120x67; Compact 127x48) shrunk equally when the panel is narrower than 3.
	local function layoutButtons()
		local c = compact()
		-- Full: the 3 ink widths + gaps must stay inside the detail rim (slot width - 20 - 1)
		local n = math.max(1, #actions:GetChildren() - 1) -- minus the UIListLayout
		local bw = lastModel and lastModel.BtnW -- mockup widths per button (Full tier)
		local function widthOf(i: number): number
			if c then
				return math.min(if n >= 3 then 127 else 170, math.floor((parent.Size.X.Offset - 16 - (n - 1) * 8) / n)) -- split the row among the buttons actually there
			end
			local avail = parent.Size.X.Offset - 32 - (n - 1) * BTN_GAP
			local sum = 0
			for k = 1, n do
				sum += if bw and bw[k] then bw[k] else avail / n
			end
			return math.floor((if bw and bw[i] then bw[i] else avail / n) * math.min(1, avail / sum))
		end
		local h = if c then btnMin(parent) else BTN_H
		actionsList.Padding = UDim.new(0, if c then 8 else BTN_GAP)
		-- one label size on every tab and every row: the widest label in the narrowest button; the label box is w - 16 (Parts.button)
		local inset = math.floor(h * 0.5) + 6
		local narrow = widthOf(1)
		for i = 2, n do
			narrow = math.min(narrow, widthOf(i))
		end
		local text = math.min(
			Parts.fitSize("UNEQUIP", narrow - 22, 34, 12),
			Parts.fitSize("LOCK", narrow - 22 - inset, 34, 12),
			Parts.fitSize("UPGRADE", narrow - 22, 34, 12)
		)
		for _, btn in actions:GetChildren() do
			if btn:IsA("ImageButton") then
				btn.Size = UDim2.fromOffset(widthOf(btn.LayoutOrder), h)
				btn:SetAttribute("SliceK", nil)
				btn:SetAttribute("TextFixed", text)
				Parts.setButton(btn, { Label = btn.Label.Text, Style = btn:GetAttribute("Style") })
			end
		end
	end
	local function refresh()
		relayout()
		layoutButtons()
	end
	connect(conns, parent:GetPropertyChangedSignal("AbsoluteSize"), function()
		if lastModel and compact() then
			api:Show(lastModel)
		end
	end)
	connect(conns, parent:GetPropertyChangedSignal("Size"), function()
		if lastModel then
			api:Show(lastModel)
		else
			refresh()
		end
	end)
	connect(conns, parent:GetAttributeChangedSignal("Compact"), function()
		if lastModel then
			api:Show(lastModel)
		end
	end)

	function api:SetButtons(list)
		clearChildren(actions, "UIListLayout")
		for i, b in list do
			local btn = Parts.button(actions, {
				Name = "Action" .. i,
				Style = b.Style,
				Label = b.Label,
				Enabled = b.Enabled,
				Icon = b.Icon,
				Order = i,
				TextSize = 34,
				Size = UDim2.fromOffset(BTN_W, BTN_H),
			})
			btn:SetAttribute("Style", b.Style)
			btn:SetAttribute("GuideTarget", b.Id) -- the Guidebook walkthrough points at USE / UPGRADE by this
			local cost = if i == 1 and b.Id == "Upgrade" and lastModel then lastModel.UpgradeCost else nil
			if cost and type(cost.Amount) == "number" then
				-- cost tag above UPGRADE: coin and the gold price (red when short), centred; the crit gain shows in the inventory
				local c = compact()
				local size, h = if c then 17 else 16, if c then 26 else 24
				local price = NumberFormat.Commas(cost.Amount)
				local amountColor = if cost.Afford then GOLD_TEXT else "#FF7A7A"
				local rich = ('<font color="%s">%s</font>'):format(amountColor, price)
				local coin = h - 6
				local tw = measure(price, size) + 6
				local tag = img(btn, {
					Name = "CostTag",
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 0, -3),
					Size = UDim2.new(1, -6, 0, h), -- as wide as the button's face (its box is ~6 px wider than the ink)
					ZIndex = btn.ZIndex + 3,
				}, "Frame")
				tag.BackgroundTransparency = 0
				tag.BackgroundColor3 = FIELD_FILL
				make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, tag)
				make("UIStroke", { Color = FIELD_RIM, Thickness = 2 }, tag)
				make("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}, tag)
				local coinIcon = img(tag, {
					Name = "Coin",
					Image = Shared.Coin.Image,
					LayoutOrder = 1,
					Size = UDim2.fromOffset(coin, coin),
				})
				local label = Parts.text(tag, {
					Name = "Cost",
					Text = rich,
					RichText = true,
					TextSize = size,
					LayoutOrder = 2,
					Size = UDim2.fromOffset(tw, h),
				}, 1)
				label.TextXAlignment = Enum.TextXAlignment.Left
				coinIcon.ZIndex = tag.ZIndex + 1
			end
			btn.Activated:Connect(function()
				if onAction then
					onAction(b.Id, b.Hint)
				end
			end)
			if cost and lastModel and (lastModel.Preview or #previews > 0) then
				-- the gain shows in green (the inventory's crit total, and any stat cell with a Gain) while hovered or held
				local gain = lastModel.Preview
				local hover = false
				local function show(on: boolean)
					onPreview(if on then gain else nil)
					setPreview(on)
				end
				btn.MouseEnter:Connect(function()
					hover = true
					show(true)
				end)
				btn.MouseLeave:Connect(function()
					hover = false
					show(false)
				end)
				btn.MouseButton1Down:Connect(function()
					show(true)
				end)
				btn.MouseButton1Up:Connect(function()
					show(hover)
				end)
			end
		end
		layoutButtons()
	end

	local function renderTags(model, c)
		clearChildren(tags, "UIListLayout")
		if c then
			local left =
				Parts.Pill(tags, model.Rarity, string.upper(model.Rarity), { Name = "Rarity", H = 24, TextSize = 14 })
			left.AnchorPoint, left.Position = Vector2.zero, UDim2.fromScale(0, 0)
			if model.StatusTag then
				-- InkH (not H): the label and tick are centred as one group, as on the full tier and the card tags
				local right =
					Parts.Pill(tags, "Equipped", model.StatusTag, { Name = "Status", InkH = 20, TextSize = 14 })
				right.AnchorPoint, right.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
			end
			return
		end
		local centre = model.CenterTag == true
		local left = Parts.Pill(tags, model.Rarity, string.upper(model.Rarity), {
			Name = "Rarity",
			InkH = if centre then 40 else 26,
			InkW = if centre then 176 else 116,
			MinW = 100,
			TextSize = if centre then 28 else 20,
		})
		left.AnchorPoint = Vector2.new(if centre then 0.5 else 0, 0)
		left.Position = if centre then UDim2.fromScale(0.5, 0) else UDim2.fromOffset(6, 0)
		if model.StatusTag then
			local right = Parts.Pill(tags, "Equipped", model.StatusTag, {
				Name = "Status",
				InkW = if centre then 100 else math.max(113, math.ceil(measure(model.StatusTag, 20)) + 14), -- wide enough that the label keeps its 20
				InkH = if centre then 31 else 26,
				TextSize = if centre then 19 else 20, -- the same 20 as the rarity tag beside it (the centred tier's 100 px pill needs 19)
			})
			right.AnchorPoint, right.Position = Vector2.new(1, 0), UDim2.new(1, -2, 0, 0)
		end
	end

	function api:Show(model)
		lastModel = model
		local on = model ~= nil
		drop = if model and model.ActionDrop then model.ActionDrop else BTN_DROP
		costRise = if model and model.UpgradeCost then (if compact() then 28 else 26) else 0
		scroll.Visible, actions.Visible, placeholder.Visible = on, on, not on
		if not on then
			return
		end
		local c = compact()
		hasHeader = model.Header ~= nil
		clearChildren(header, "ImageLabel")
		if model.Header then
			local hp = Parts.Pill(header, model.Rarity, model.Header, {
				Name = "HeaderPill",
				InkW = if c then math.min(217, math.ceil(measure(model.Header, 19)) + 40) else 217,
				InkH = if c then 28 else 32,
				TextSize = if c then 17 else 24,
			})
			hp.AnchorPoint, hp.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		end
		lay = {
			topY = model.TopY or 22,
			artY = model.ArtY or 36,
			artH = model.ArtH or 132,
			nameY = model.NameY or 154,
			ring = model.Ring,
			flags = model.Flags,
			flagY = 36,
			nameRibbon = model.NameRibbon,
			nameDY = model.NameDY,
			line = model.DividerLine,
			ys = model.Ys,
		}
		renderTags(model, c)
		Parts.skin(glow, GLOW[model.Rarity] or "GlowCommon")
		local has = model.Icon ~= nil and model.Icon ~= ""
		Parts.image(icon, if has then model.Icon else fallback)
		icon.ImageColor3 = model.Tint or (if has then WHITE else Parts.RarityColor[model.Rarity] or WHITE)
		-- name: Title Case on Dice/Items, caps on Materials/Cosmetics; shrinks to fit one line, wraps only when it still does not fit
		local shown = if model.Upper then string.upper(model.Name) else model.Name
		local w = bodyW()
		local nameMax, nameMin = if c then 28 else model.NameMax or 46, if c then 20 else 24
		local line = if c then 31 else 44
		name.Text = shown
		name.Size = UDim2.new(1, 0, 0, line)
		if measure(shown, nameMin) > w then
			name.TextWrapped = true
			name.TextSize = nameMin
			nameH = line + (if c then 18 else 24)
			name.Size = UDim2.new(1, 0, 0, nameH)
		else
			name.TextWrapped = false
			Parts.fit(name, w, nameMax, nameMin)
			nameH = line
		end
		renderSubline(model.Subline)
		-- description: boxed (QtyField) on materials, bare text elsewhere; as many lines as it needs
		local tiers = model.Tiers
		local text = if tiers then "" else model.Description or ""
		local dsize = if c then 17 else (model.DescSize or 21)
		local lineH = if c then 20 else math.floor(dsize * 1.15)
		desc.TextSize = dsize
		desc.Text = text
		descBox.Visible = text ~= "" or tiers ~= nil
		desc.Visible = tiers == nil
		local holder = descBox:FindFirstChild("Tiers")
		if holder then
			holder:ClearAllChildren()
		end
		descH = 0
		if tiers then -- pip tiers: transparent box, the rows carry their own cards
			descBox.BackgroundTransparency = 1
			descStroke.Enabled = false
			descH = renderTiers(tiers, w, c)
		end
		if text ~= "" then
			-- as many lines as the wrapped text needs (the panel scrolls, so a long description just extends down)
			local wrapped =
				TextService:GetTextSize(text, dsize, Enum.Font.Nunito, Vector2.new(math.max(1, (w - 28) * 0.96), 1e5))
			local lines = math.max(1, math.ceil(wrapped.Y / (dsize * 1.2)))
			descH = lines * lineH + (if model.DescBox then (if c then 10 else 20) else 6)
			descBox.BackgroundTransparency = if model.DescBox then 0 else 1
			descBox.BackgroundColor3 = FIELD_FILL
			descStroke.Enabled = model.DescBox == true
		end
		divider.Visible = model.Divider == true
		divider.BackgroundTransparency = if model.DividerLine then 0 else 1
		divider.BackgroundColor3 = Color3.fromRGB(212, 117, 117)
		if model.DividerLine then
			divider.Image = ""
		else
			Parts.image(divider, "DividerGold")
		end
		renderExtra(model)
		refresh()
		self:SetButtons(model.Buttons)
	end
	function api:OnAction(cb)
		onAction = cb
	end
	function api:OnPreview(cb)
		onPreview = cb
	end
	function api:OnStep(cb)
		onStep = cb
	end
	function api:SetFallback(ref: string?)
		fallback = ref
	end
	function api:Destroy()
		disconnectAll(conns)
		root:Destroy()
	end
	api:Show(nil)
	return api
end

return Parts
