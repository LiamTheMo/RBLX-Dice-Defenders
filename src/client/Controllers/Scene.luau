-- The picture menus' shared parts (Roll, Trait Reroll, Evolve): one painted picture fills the window, real dice float on its left two thirds, a glass
-- column stands on the right and big buttons run along the bottom. A view inherits it: setmetatable({}, Scene), then self:Build(slot, name, picture).
-- The top line (y = TOP) stands above the content box, right under the title banner.

local BagSprites = require(script.Parent.Bag.BagSprites)
local Chrome = require(script.Parent.Bag.Chrome)
local Draw = require(script.Parent.QuestLog.Draw)
local Parts = require(script.Parent.Bag.Parts)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local WHITE = Color3.new(1, 1, 1)
local ART_W = 62 -- the picture's part of a big button
local LABEL, PRICE = 28, 20 -- its two text sizes
local rgb = Color3.fromRGB

local Scene = {}
Scene.__index = Scene
Scene.W, Scene.H, Scene.TOP = 1068, 582, -30 -- the shell's content box; the whole view scales with it
Scene.STAGE = { W = 672, H = 480 } -- the part of the picture the dice stand on
Scene.COLUMN = { X = 684, W = 384 }
Scene.ROW = { Y = 518, H = 64 } -- the big buttons
Scene.LOOK = { -- a big button's top, bottom and rim
	Green = { rgb(132, 226, 40), rgb(48, 148, 12), rgb(226, 255, 170) },
	Purple = { rgb(168, 84, 250), rgb(88, 32, 180), rgb(218, 170, 255) },
	Off = { rgb(91, 90, 104), rgb(54, 52, 63), rgb(151, 150, 167) },
}

function Scene:Build(slot, name: string, picture: string)
	local Z = slot.ZIndex + 1
	local root = make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(Scene.W, Scene.H),
		ZIndex = Z,
	}, slot)
	local scale = make("UIScale", {}, root)
	local function fit()
		scale.Scale = math.max(0.01, math.min(slot.Size.X.Offset / Scene.W, slot.Size.Y.Offset / Scene.H))
	end
	fit()
	self._root, self._z, self._conns = root, Z, { slot:GetPropertyChangedSignal("Size"):Connect(fit) }

	local fill = slot.Parent.Fill -- the window's body: the picture covers it up to the rim
	local back = make("ImageLabel", {
		Name = "Back",
		BackgroundTransparency = 1,
		Image = picture,
		ScaleType = Enum.ScaleType.Crop,
		Size = UDim2.fromScale(1, 1),
		ZIndex = fill.ZIndex,
	}, fill)
	make("UICorner", { CornerRadius = UDim.new(0, Chrome.FILL_R) }, back)
	return root
end

-- Text whose middle is at y, in a box w wide from x.
function Scene:Text(at, name: string, size: number, x: number, y: number, w: number, props, stroke: number?)
	props.Name, props.TextSize = name, size
	props.Position, props.Size = UDim2.fromOffset(x, y - size * 0.65), UDim2.fromOffset(w, size * 1.3)
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center
	props.TextTruncate = Enum.TextTruncate.None
	props.ZIndex = self._z + 7
	return Parts.text(at, props, stroke or 2.5)
end

-- The one viewport every floating die stands in; Scene.Spot(at) is where a die at picture px `at` hangs.
function Scene:Viewport(): WorldModel
	local h = Scene.STAGE.H - Scene.TOP -- from the title banner down: tall ornaments stay whole
	local view = make("ViewportFrame", {
		Name = "Dice",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, Scene.TOP),
		Size = UDim2.fromOffset(Scene.STAGE.W, h),
		Ambient = rgb(176, 170, 200),
		LightColor = rgb(255, 246, 236),
		LightDirection = Vector3.new(-0.5, -1, -0.9),
		ZIndex = self._z + 4,
	}, self._root)
	local camera = make("Camera", { FieldOfView = 12 }, view)
	camera.CFrame = CFrame.new(0, 0, h / 200 / math.tan(math.rad(6)))
	view.CurrentCamera = camera
	return make("WorldModel", {}, view)
end

function Scene.Spot(at): CFrame
	return CFrame.new((at.X - Scene.STAGE.W / 2) / 100, ((Scene.STAGE.H + Scene.TOP) / 2 - at.Y) / 100, 0) -- 100 px = 1 stud
end

function Scene:Glow(at, spot)
	return make("ImageLabel", {
		Name = "Glow",
		BackgroundTransparency = 1,
		Image = BagSprites.MenuGlow.Image,
		ImageTransparency = 0.45,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(spot.X, spot.Y),
		Size = UDim2.fromOffset(spot.Edge * 2.4, spot.Edge * 2.4),
		ZIndex = self._z + 3,
	}, at)
end

-- A dark pill at the top of the picture (or at y), with its label.
function Scene:Corner(name: string, x: number, w: number, label: string?, y: number?)
	local btn = make("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = rgb(22, 14, 44),
		BackgroundTransparency = 0.1,
		Position = UDim2.fromOffset(x, y or Scene.TOP),
		Size = UDim2.fromOffset(w, 44),
		ZIndex = self._z + 6,
	}, self._root)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, btn)
	Chrome.stroke(btn, rgb(200, 184, 236), 2)
	Parts.interact(btn)
	if label then
		self:Text(btn, "Label", 25, 0, 22, w, { Text = label })
	end
	return btn
end

-- The glass column on the right, `h` tall (default: down to the button row's end).
function Scene:Column(name: string, h: number?)
	local column = make("Frame", {
		Name = name,
		BackgroundColor3 = rgb(14, 8, 32),
		BackgroundTransparency = 0.32,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(Scene.COLUMN.X, Scene.TOP),
		Size = UDim2.fromOffset(Scene.COLUMN.W, h or Scene.H - Scene.TOP),
		ZIndex = self._z,
	}, self._root)
	make("UICorner", { CornerRadius = UDim.new(0, 16) }, column)
	Chrome.stroke(column, rgb(128, 98, 190), 2)
	return column
end

-- A thin line between two rows of the column.
function Scene:Line(at, y: number)
	return make("Frame", {
		Name = "Line",
		BackgroundColor3 = rgb(150, 124, 206),
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, y - 1),
		Size = UDim2.new(1, -24, 0, 2),
		ZIndex = self._z + 1,
	}, at)
end

-- A big button: def = { Name, At = { x, w }, Look, Art? = Draw.icon's picture, ArtH? }. The picture on the left, the label over a dark capsule.
function Scene:Button(def)
	local Z, w, h = self._z, def.At[2], Scene.ROW.H
	local btn = make("TextButton", {
		Name = def.Name,
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(def.At[1], Scene.ROW.Y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = Z + 5,
	}, self._root)
	local body =
		Chrome.panel(btn, { Name = "Body", Size = UDim2.fromScale(1, 1), Radius = 16, Rim = 3, ZIndex = Z + 5 })
	Parts.interact(btn)
	local artW = 12
	local art
	if def.Art then
		artW = ART_W
		art = Draw.img(btn, { Name = "Art", ZIndex = Z + 6 })
		Draw.icon(art, def.Art, ART_W / 2 + 6, h / 2, ART_W - 4, math.min(def.ArtH or h, h - 12))
	end
	local room = w - artW - 16
	local label = self:Text(btn, "Label", LABEL, artW + 4, 21, room, { Text = "" }, 3)
	local chipW = math.min(room, 260)
	local chip = make("Frame", {
		Name = "Chip",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(artW + 4 + (room - chipW) / 2, 36),
		Size = UDim2.fromOffset(chipW, 23),
		ZIndex = Z + 6,
	}, btn)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, chip)
	local icon = make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = Z + 7,
	}, chip)
	local price = self:Text(chip, "Price", PRICE, 0, 11, chipW, { Text = "" })
	return {
		Def = def,
		Button = btn,
		Body = body,
		Art = art,
		Label = label,
		Chip = chip,
		Icon = icon,
		Price = price,
		Room = room,
		ChipW = chipW,
	}
end

function Scene:Paint(b, on: boolean, label: string, price: string, icon: string?)
	local look = if on then b.Def.Look else Scene.LOOK.Off
	b.Body.UIGradient.Color = ColorSequence.new(look[1], look[2])
	b.Body.UIStroke.Color = look[3]
	if b.Art then
		b.Art.ImageColor3 = if on then WHITE else rgb(190, 190, 203)
	end
	b.Chip.Visible = price ~= "" -- nothing to pay: the label stands alone in the middle
	b.Label.Text = label
	Parts.fit(b.Label, b.Room, LABEL, 15)
	b.Label.Position =
		UDim2.fromOffset(b.Label.Position.X.Offset, (if price == "" then Scene.ROW.H / 2 else 21) - LABEL * 0.65)
	local pad = if icon then 25 else 0
	b.Price.Text = price
	Parts.fit(b.Price, b.ChipW - pad - 16, PRICE, 11)
	b.Icon.Visible, b.Icon.Image = icon ~= nil, icon or ""
	b.Icon.Size = UDim2.fromOffset(20, 20)
	b.Icon.Position = UDim2.fromOffset((b.ChipW - Parts.measure(price, b.Price.TextSize) - pad) / 2, 1)
	b.Price.Position = UDim2.fromOffset(pad / 2, b.Price.Position.Y.Offset)
end

return Scene
