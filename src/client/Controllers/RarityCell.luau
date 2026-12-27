-- The rarity cell look shared by the lobby hotbar and the Bag's dice cards: a diagonal stripe gradient (two shades of the die's
-- rarity trading places, sliding top left to bottom right, looping with no seam) on the fill and on the rim, plus the faint
-- asanoha star pattern fading out toward the corners.
--   RarityCell.stripes(a, b, phase) -> ColorSequence      (pure; STRIPES periods across the cell, shifted by `phase` periods)
--   RarityCell.palette(color) -> { Fill = {a, b}, Rim = {a, b} }
--   RarityCell.apply(face, color, radius, phase?, thickness?) -> handle   face = a rounded Frame; the handle's :Destroy() stops it
local RunService = game:GetService("RunService")
local SharedSprites = require(script.Parent.SharedSprites)

local RarityCell = {}
RarityCell.PatternImage = SharedSprites.AsanohaFade
RarityCell.Period = 3.6 -- seconds per pass; the hotbar reads it too

local STRIPES, KEYS = 1, 17 -- one stripe across the cell, 17 colour keys (max 20)
local PATTERN = SharedSprites.AsanohaFade
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

function RarityCell.stripes(a: Color3, b: Color3, phase: number): ColorSequence
	local keys = {}
	for j = 0, KEYS - 1 do
		local x = j / (KEYS - 1)
		local w = 0.5 - 0.5 * math.cos((x * STRIPES - phase) * 2 * math.pi)
		table.insert(keys, ColorSequenceKeypoint.new(x, a:Lerp(b, w)))
	end
	return ColorSequence.new(keys)
end

function RarityCell.palette(col: Color3)
	return {
		Fill = { col:Lerp(BLACK, 0.62), col:Lerp(BLACK, 0.3) }, -- never white
		Rim = { col:Lerp(BLACK, 0.3), col:Lerp(WHITE, 0.45) }, -- the border moves visibly too
	}
end

-- A soft glow in the rarity colour behind a cell: one sliced image whose alpha already fades outward (no stacked layers).
-- `parent` holds the cell; `inset` is the cell's offset inside it; the glow sits below the cell's own ZIndex.
function RarityCell.glow(parent: GuiObject, col: Color3, inset: number, z: number): ImageLabel
	local g = Instance.new("ImageLabel")
	g.Name = "RarityGlow"
	g.BackgroundTransparency = 1
	g.Image = SharedSprites.CellGlow
	g.ImageColor3 = col
	g.ScaleType = Enum.ScaleType.Slice
	g.SliceCenter = Rect.new(32, 32, 40, 40)
	g.Position = UDim2.fromOffset(inset - 16, inset - 16)
	g.Size = UDim2.new(1, 32 - 2 * inset, 1, 32 - 2 * inset)
	g.ZIndex = z
	g.Parent = parent
	return g
end

local live = {} -- handle -> true; one Heartbeat steps them all
local gradients = {} -- standalone rarity gradients share the same clock
local conn
local STEP_SECONDS = 1 / 20 -- as the hotbar's stripes; two colour sequences per cell are too dear for every frame
local nextStep = 0

-- On screen as far as the tree can tell: every GuiObject up to an enabled ScreenGui is visible (a closed menu's cells are not).
function RarityCell.shown(face: Instance): boolean
	local at: Instance? = face
	while at do
		if at:IsA("GuiObject") then
			if not at.Visible then
				return false
			end
		elseif at:IsA("LayerCollector") then
			return at.Enabled
		end
		at = at.Parent
	end
	return false
end

local function step()
	local now = os.clock()
	if now < nextStep then
		return
	end
	nextStep = now + STEP_SECONDS
	local t = now / RarityCell.Period
	for h in live do
		if h.Face.Parent == nil then
			live[h] = nil
		elseif RarityCell.shown(h.Face) then
			h.Fill.Color = RarityCell.stripes(h.P.Fill[1], h.P.Fill[2], t + h.Phase)
			h.Rim.Color = RarityCell.stripes(h.P.Rim[1], h.P.Rim[2], t + h.Phase)
		end
	end
	for gradient, colors in gradients do
		if gradient.Parent == nil then
			gradients[gradient] = nil
		elseif RarityCell.shown(gradient.Parent) then
			gradient.Color = RarityCell.stripes(colors[1], colors[2], t)
		end
	end
	if next(live) == nil and next(gradients) == nil and conn then
		conn:Disconnect()
		conn = nil
	end
end

-- Animate an existing gradient with the same seamless diagonal stripes as cells.
-- The gradient unregisters itself when its parent is destroyed.
function RarityCell.animateGradient(gradient: UIGradient, a: Color3, b: Color3)
	gradient.Rotation = 45
	gradient.Color = RarityCell.stripes(a, b, os.clock() / RarityCell.Period)
	gradients[gradient] = { a, b }
	if not conn then
		conn = RunService.Heartbeat:Connect(step)
	end
end

function RarityCell.apply(face: Frame, col: Color3, radius: number, phase: number?, thickness: number?)
	for _, c in face:GetChildren() do -- the plain grey face's own gradient and rim give way to this look
		if c:IsA("UIGradient") or c:IsA("UIStroke") then
			c:Destroy()
		end
	end
	face.BackgroundColor3 = WHITE
	local fill = Instance.new("UIGradient")
	fill.Rotation = 45
	fill.Parent = face
	local stroke = Instance.new("UIStroke")
	stroke.Color = WHITE
	stroke.Thickness = thickness or 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke:SetAttribute("Rim", stroke.Thickness)
	stroke.Parent = face
	local rim = Instance.new("UIGradient")
	rim.Rotation = 45
	rim.Parent = stroke
	local pattern = Instance.new("ImageLabel")
	pattern.Name = "Pattern"
	pattern.BackgroundTransparency = 1
	pattern.Image = PATTERN
	pattern.ImageTransparency = 0.72
	pattern.ScaleType = Enum.ScaleType.Stretch
	pattern.Size = UDim2.fromScale(1, 1)
	pattern.ZIndex = face.ZIndex
	pattern.Parent = face
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = pattern
	local handle = { Face = face, Fill = fill, Rim = rim, P = RarityCell.palette(col), Phase = phase or 0 }
	fill.Color = RarityCell.stripes(handle.P.Fill[1], handle.P.Fill[2], handle.Phase)
	rim.Color = RarityCell.stripes(handle.P.Rim[1], handle.P.Rim[2], handle.Phase)
	live[handle] = true
	if not conn then
		conn = RunService.Heartbeat:Connect(step)
	end
	return handle
end

return RarityCell
