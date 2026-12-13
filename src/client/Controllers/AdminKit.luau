-- Admin panel widgets in the game's menu skin (Bag/Chrome panels, FredokaOne, gradient pill buttons). Every admin section
-- builds from this kit, so the panel and its sections look like one menu. No state, no remotes.
-- Note: make(class, parent, props) here, the reverse of UiKit.make.

local Chrome = require(script.Parent.Bag.Chrome)
local UiKit = require(script.Parent.UiKit)

local FONT = Enum.Font.FredokaOne
local STROKE = Color3.fromRGB(9, 14, 24)
local WHITE = Color3.new(1, 1, 1)

local Kit = {}

-- SURFACE / ACCENT are what a toggle button swaps its BackgroundColor3 between; the gradient shades whichever it is.
Kit.C = {
	INK = WHITE,
	MUTED = Color3.fromRGB(176, 180, 202),
	GOLD = Chrome.Frame,
	SURFACE = Color3.fromRGB(70, 70, 82),
	ACCENT = Color3.fromRGB(70, 190, 60),
	DANGER = Color3.fromRGB(214, 52, 66),
	BAD = Color3.fromRGB(255, 130, 130),
}

function Kit.make(className, parent, props)
	local instance = Instance.new(className)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end
local make = Kit.make

local function outline(label)
	make("UIStroke", label, { Color = STROKE, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round })
end

function Kit.button(parent, text, size, color)
	local control = make("TextButton", parent, {
		Size = size,
		Text = text,
		TextColor3 = WHITE,
		TextSize = 17,
		TextWrapped = true,
		Font = FONT,
		BackgroundColor3 = color or Kit.C.SURFACE,
		BorderSizePixel = 0,
		AutoButtonColor = false,
	})
	make("UICorner", control, { CornerRadius = UDim.new(0, 10) })
	make("UIGradient", control, { Color = ColorSequence.new(WHITE, Color3.new(0.72, 0.72, 0.72)), Rotation = 90 })
	Chrome.stroke(control, Chrome.Dark, 2)
	outline(control)
	local scale = make("UIScale", control, {})
	UiKit.wire(control, function(state)
		scale.Scale = if state == "Pressed" then 0.96 else 1
	end)
	return control
end

function Kit.field(parent, hint, size, text)
	local box = make("TextBox", parent, {
		Size = size,
		Text = text or "",
		PlaceholderText = hint,
		TextColor3 = WHITE,
		PlaceholderColor3 = Kit.C.MUTED,
		BackgroundColor3 = Chrome.FieldFill,
		BorderSizePixel = 0,
		TextSize = 17,
		ClearTextOnFocus = false,
		Font = FONT,
	})
	make("UICorner", box, { CornerRadius = UDim.new(0, 10) })
	make("UIPadding", box, { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
	Chrome.stroke(box, Chrome.PanelRim, 2)
	return box
end

function Kit.stack(parent, direction)
	return make("UIListLayout", parent, {
		FillDirection = direction or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
end

function Kit.row(parent, height, order)
	local frame = make("Frame", parent, {
		Size = UDim2.new(1, 0, 0, height),
		LayoutOrder = order,
		BackgroundTransparency = 1,
	})
	Kit.stack(frame, Enum.FillDirection.Horizontal)
	return frame
end

function Kit.header(parent, text, order)
	local label = make("TextLabel", parent, {
		Size = UDim2.new(1, 0, 0, 26),
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = Kit.C.GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 21,
		Font = FONT,
	})
	outline(label)
	return label
end

-- A wrapped status line; Kit.say recolours it for errors.
function Kit.note(parent, text, order)
	return make("TextLabel", parent, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = Kit.C.MUTED,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextSize = 15,
		Font = FONT,
	})
end

function Kit.say(label, text, bad)
	label.Text = text
	label.TextColor3 = if bad then Kit.C.BAD else Kit.C.MUTED
end

-- A titled card (the menus' inner dark panel) that grows with its rows. Rows go in at LayoutOrder 1 and up.
function Kit.card(parent, order, title)
	local card = Chrome.panel(parent, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		Radius = 14,
		Rim = 2,
	})
	make("UIPadding", card, {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 10),
	})
	Kit.stack(card)
	Kit.header(card, title, 0)
	return card
end

return Kit
