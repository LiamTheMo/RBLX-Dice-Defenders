-- Code-drawn window chrome shared by every menu (plan D1): window, panels, strips, dividers, fields, bar tracks and fills.
-- Colours are sampled from the mockups (Assets/UI/new/_overhaul/shared-measure.md). Design px under the shell's UIScale.
-- UIStroke thickness follows the UIScale above it (the shell's title stroke relies on it), so a design rim of 1 px would be
-- 0.5 real px on a phone: strokes carry the Rim attribute and Chrome.restroke(root, realPerDesign) keeps them >= 1 real px.

local TweenService = game:GetService("TweenService")
local UiKit = require(script.Parent.Parent.UiKit)
local BagSprites = require(script.Parent.BagSprites)

local make = UiKit.make

local Chrome = {}

Chrome.Fill = { Top = Color3.fromRGB(27, 27, 32), Bottom = Color3.fromRGB(20, 20, 24) } -- window body gradient
Chrome.FILL_INSET, Chrome.FILL_R = 6, 22 -- the window body inside its rim: inset from the window edge, corner radius
Chrome.Dark = Color3.fromRGB(8, 8, 11) -- inner and outer line of the window rim
Chrome.Light = Color3.fromRGB(104, 104, 114) -- the window's light rim
Chrome.Frame = Color3.fromRGB(255, 200, 40) -- the window frame colour (rim and glow): golden yellow
-- The gradient's last ~30% ramps from the frame colour to an orange-shifted red, peaking right at its end: as it rotates that end
-- sweeps the rim's edges one at a time, so there is one soft arc going round (a peak mid-gradient would show up twice).
local DIM = Chrome.Frame:Lerp(Color3.fromRGB(255, 110, 15), 0.85)
Chrome.Snake = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Chrome.Frame),
	ColorSequenceKeypoint.new(0.7, Chrome.Frame),
	ColorSequenceKeypoint.new(1, DIM),
})
-- The Shop's frame: the same rim and glow in a seamless rainbow (as the Shop tile on the lobby HUD) that goes round.
Chrome.Rainbow = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 230, 40)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 190, 40)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 60, 150)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(70, 120, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 230, 40)),
})
Chrome.PanelFill = { Top = Color3.fromRGB(23, 23, 27), Bottom = Color3.fromRGB(19, 19, 23) }
Chrome.PanelRim = Color3.fromRGB(78, 77, 85)
Chrome.FieldFill = Color3.fromRGB(15, 15, 18)
Chrome.TrackFill = Color3.fromRGB(17, 17, 21)

local function corner(inst, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, inst)
end

local function gradient(inst, top: Color3, bottom: Color3)
	make("UIGradient", { Color = ColorSequence.new(top, bottom), Rotation = 90 }, inst)
end

-- Rim stroke: remembers its design thickness for restroke.
function Chrome.stroke(inst, color: Color3, thickness: number)
	local s = make("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, inst)
	s:SetAttribute("Rim", thickness)
	return s
end

-- Keeps every Rim stroke under root at >= 1 real px (k = real px per design px).
function Chrome.restroke(root: Instance, k: number)
	for _, d in root:GetDescendants() do
		local t = d:IsA("UIStroke") and d:GetAttribute("Rim")
		if t then
			d.Thickness = math.max(t, 1 / math.max(k, 0.01))
		end
	end
end

-- The window body inside `window` (the container, 1112x666 at the Full tier): outer dark line, 3 px light rim, inner dark line, gradient fill.
-- Measured on the mockups: dark 1 / light 3 / dark 2 px, outer corner radius 28.
function Chrome.window(window: GuiObject, z: number, snakeColors: ColorSequence?)
	local function layer(name: string, inset: number, radius: number, color: Color3)
		local f = make("Frame", {
			Name = name,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(inset, inset),
			Size = UDim2.new(1, -2 * inset, 1, -2 * inset),
			ZIndex = z,
		}, window)
		corner(f, radius)
		return f
	end
	-- One soft-edged glow image (alpha already fades outward) sliced round the frame; the snake gradient tints it and goes round.
	local glow = make("ImageLabel", {
		Name = "Glow",
		BackgroundTransparency = 1,
		Image = BagSprites.MenuGlow.Image,
		ImageColor3 = Color3.new(1, 1, 1),
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(68, 68, 76, 76),
		Position = UDim2.fromOffset(-40, -40),
		Size = UDim2.new(1, 80, 1, 80),
		ZIndex = z,
	}, window)
	local seq = snakeColors or Chrome.Snake
	local gg = make("UIGradient", { Color = seq }, glow)
	TweenService:Create(gg, TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 })
		:Play()
	layer("Outline", 0, 28, Chrome.Dark)
	local rim = layer("Rim", 1, 27, Color3.new(1, 1, 1)) -- the frame colour with an orange snake that goes round it, all menus
	local snake = make("UIGradient", { Color = seq }, rim)
	TweenService
		:Create(snake, TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 })
		:Play()
	layer("Inner", 4, 24, Chrome.Dark)
	local fill = layer("Fill", Chrome.FILL_INSET, Chrome.FILL_R, Color3.new(1, 1, 1)) -- a UIGradient multiplies BackgroundColor3: base white
	gradient(fill, Chrome.Fill.Top, Chrome.Fill.Bottom)
	return fill, snake -- the rim's rotating gradient: the Shell title ribbon reads its colours
end

-- Inner dark panel with a thin light rim (Roll Featured / Rarity / Pity, Bag detail ...).
function Chrome.panel(parent: Instance, props: { [string]: any }?)
	props = props or {}
	local radius, rim = props.Radius or 14, props.Rim or 3
	local flat = props.NoGradient
	props.Radius, props.Rim, props.NoGradient = nil, nil, nil
	local base = props.BackgroundColor3 or Chrome.PanelFill.Top
	props.BackgroundColor3 = if flat then base else Color3.new(1, 1, 1) -- gradient multiplies the base: white
	props.BorderSizePixel = 0
	local f = make("Frame", props, parent)
	corner(f, radius)
	if not flat then
		gradient(f, base, base:Lerp(Color3.new(0, 0, 0), 0.08))
	end
	Chrome.stroke(f, Chrome.PanelRim, rim)
	return f
end

-- Header / row strip: a panel with a 2 px rim and a darker body.
function Chrome.strip(parent: Instance, props: { [string]: any }?)
	props = props or {}
	props.Radius, props.Rim = props.Radius or 10, props.Rim or 2
	props.BackgroundColor3 = props.BackgroundColor3 or Chrome.FieldFill
	return Chrome.panel(parent, props)
end

-- Search / sort field body.
function Chrome.field(parent: Instance, props: { [string]: any }?)
	props = props or {}
	props.Radius, props.Rim = props.Radius or 14, props.Rim or 2
	props.BackgroundColor3 = Chrome.FieldFill
	props.NoGradient = true
	return Chrome.panel(parent, props)
end

-- Thin light divider line (horizontal when w > h).
function Chrome.divider(parent: Instance, props: { [string]: any }?)
	props = props or {}
	props.BackgroundColor3 = props.BackgroundColor3 or Chrome.PanelRim
	props.BorderSizePixel = 0
	local f = make("Frame", props, parent)
	corner(f, 2)
	return f
end

-- Progress-bar track; returns the track and its fill (Fill.Size = UDim2.fromScale(fraction, 1)).
function Chrome.track(parent: Instance, props: { [string]: any }?, fillColor: Color3?)
	props = props or {}
	props.BackgroundColor3 = Chrome.TrackFill
	props.BorderSizePixel = 0
	props.ClipsDescendants = true
	local track = make("Frame", props, parent)
	corner(track, 999)
	local c = fillColor or Color3.fromRGB(254, 224, 20)
	Chrome.stroke(track, c:Lerp(Color3.new(0, 0, 0), 0.45), 2) -- the outline is a darker shade of the fill, not grey
	local fill = make("Frame", {
		Name = "Fill",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		ZIndex = (props.ZIndex or 1) + 1,
	}, track)
	corner(fill, 999)
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c:Lerp(Color3.new(1, 1, 1), 0.35)),
			ColorSequenceKeypoint.new(0.5, c),
			ColorSequenceKeypoint.new(1, c:Lerp(Color3.new(0, 0, 0), 0.2)),
		}),
		Rotation = 90,
	}, fill)
	return track, fill
end

-- The Dice menu's scrollbar look for any ScrollingFrame: a dark rounded track with a light thumb, drawn beside the frame (a sibling, so
-- it never scrolls with the content) and hidden while nothing overflows. The native bar is switched off; wheel, touch and drag still
-- scroll. The track follows the frame's Position / Size / AnchorPoint, so the frame must sit directly in a plain GuiObject.
function Chrome.scrollBar(scroll: ScrollingFrame, width: number?)
	local w = width or 6 -- the Dice menu's bar: 6 px wide, a 40 px minimum thumb, inset 7 px from the right and 8 px top and bottom
	scroll.ScrollBarThickness = 0
	scroll.ScrollBarImageTransparency = 1
	local track = make("Frame", {
		Name = "ScrollTrack",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Chrome.TrackFill,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = scroll.ZIndex + 3,
	}, scroll.Parent)
	corner(track, 999)
	local thumb = make("Frame", {
		Name = "Thumb",
		BackgroundColor3 = Chrome.Light,
		BorderSizePixel = 0,
		ZIndex = track.ZIndex + 1,
	}, track)
	corner(thumb, 999)
	local function place()
		local p, s, a = scroll.Position, scroll.Size, scroll.AnchorPoint
		track.Position = UDim2.new(
			p.X.Scale + s.X.Scale * (1 - a.X),
			p.X.Offset + s.X.Offset * (1 - a.X) - 7,
			p.Y.Scale - a.Y * s.Y.Scale,
			p.Y.Offset - a.Y * s.Y.Offset + 8
		)
		track.Size = UDim2.new(0, w, s.Y.Scale, s.Y.Offset - 16)
	end
	local function update()
		local win, canvas = scroll.AbsoluteWindowSize.Y, math.max(1, scroll.AbsoluteCanvasSize.Y)
		local maxY = canvas - win
		track.Visible = scroll.Visible and maxY > 1
		local trackH = math.max(1, track.AbsoluteSize.Y)
		-- proportions, not pixels: the menu is UIScale-d, so pixel offsets measured from AbsoluteSize would land short of the end
		local frac = math.clamp(win / canvas, math.min(1, 40 / trackH), 1) -- 40 px minimum thumb
		thumb.Size = UDim2.new(0, w, frac, 0)
		thumb.Position =
			UDim2.fromScale(0, (1 - frac) * (if maxY > 0 then math.clamp(scroll.CanvasPosition.Y / maxY, 0, 1) else 0))
	end
	place()
	update()
	for _, prop in { "Position", "Size", "AnchorPoint" } do
		scroll:GetPropertyChangedSignal(prop):Connect(place)
	end
	track:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	for _, prop in { "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize", "Visible" } do
		scroll:GetPropertyChangedSignal(prop):Connect(update)
	end
	return track
end

return Chrome
