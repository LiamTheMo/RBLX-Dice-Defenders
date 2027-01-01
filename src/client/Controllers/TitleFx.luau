-- Animated title text for any TextLabel: menus, profile cards and the overhead tags. The looks and the motion are TitleFxLogic's.
-- TitleFx.apply(label, id, quiet?): idempotent, safe to call every refresh. "" / unknown id takes the look off again.
--   quiet = only the flowing colours (no glow, no sprites): locked titles in the menu.
-- Everything is placed on the text itself (TextBounds), so the box may be any width, and in fractions of the label, so it
-- scales with a UIScale and with a billboard's distance. Reduced motion: the colours stand still and nothing flies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FxTextures = require(script.Parent.Effects.FxTextures)
local Logic = require(script.Parent.TitleFxLogic)
local RarityCell = require(script.Parent.RarityCell)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local TitleDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TitleDefs"))

local TitleFx = {}

local STEP_SECONDS = 1 / 30
local live = {} -- label -> { Id, Quiet, Look, Grad, Glow?, Bits = { ImageLabel } }
local conn, nextStep = nil, 0

local function sprite(label: TextLabel, tex: string, z: number): ImageLabel
	local s = Instance.new("ImageLabel")
	s.Name = "TitleBit"
	s.BackgroundTransparency = 1
	s.Image = FxTextures[tex].Texture or ""
	s.AnchorPoint = Vector2.new(0.5, 0.5)
	s.ZIndex = z
	s.Visible = false
	s.Parent = label
	return s
end

local function drop(label: TextLabel)
	local e = live[label]
	if not e then
		return
	end
	live[label] = nil
	e.Grad:Destroy()
	if e.Glow then
		e.Glow:Destroy()
	end
	for _, s in e.Bits do
		s:Destroy()
	end
end

local function draw(label: TextLabel, e, t: number, still: boolean)
	local box, text = label.AbsoluteSize, label.TextBounds
	if box.X < 1 or box.Y < 1 or text.X < 1 then
		return
	end
	local w, h = math.min(1, text.X / box.X), text.Y / box.Y -- the text's share of its box
	local ax = label.TextXAlignment
	local left = if ax == Enum.TextXAlignment.Left
		then 0
		elseif ax == Enum.TextXAlignment.Right then 1 - w
		else (1 - w) / 2
	local keys = Logic.keys(e.Look, left, w, t)
	for i, k in keys do
		keys[i] = ColorSequenceKeypoint.new(k[1], k[2])
	end
	e.Grad.Color = ColorSequence.new(keys)
	local alpha = if still then 0 else 1 - label.TextTransparency
	if e.Glow then
		e.Glow.Visible = alpha > 0
		e.Glow.Position = UDim2.fromScale(left + w / 2, 0.5)
		e.Glow.Size = UDim2.fromScale(w * 2.1, h * 5)
		e.Glow.ImageTransparency = 1 - alpha * (0.5 + 0.14 * math.sin(t * 2.4))
	end
	local b = e.Look.Bits
	for i, s in e.Bits do
		if alpha <= 0 then
			s.Visible = false
			continue
		end
		local x, y, size, turn, a, front = Logic.bit(b, i, t)
		s.Visible = a > 0.02
		s.Position = UDim2.fromScale(left + x * w, 0.5 + y * h)
		s.Size = UDim2.fromScale(size * h, size * h)
		s.Rotation = turn
		s.ImageTransparency = 1 - a * alpha
		s.ZIndex = label.ZIndex + (if front then 1 else -1)
	end
end

local function step()
	local now = os.clock()
	if now < nextStep then
		return
	end
	nextStep = now + STEP_SECONDS
	local still = SettingsLogic.get("reducedMotion") == true
	for label, e in live do
		if label.Parent == nil then
			live[label] = nil
		elseif RarityCell.shown(label) then
			draw(label, e, if still then 0 else now, still)
		end
	end
	if next(live) == nil and conn then
		conn:Disconnect()
		conn = nil
	end
end

function TitleFx.apply(label: TextLabel, id: any, quiet: boolean?)
	local def = TitleDefs.ById[TitleDefs.clean(id)]
	local e = live[label]
	if not def then
		drop(label)
		return
	end
	quiet = quiet == true
	if e and e.Id == def.id and e.Quiet == quiet then
		return
	end
	drop(label)
	local look = Logic.Looks[def.id]
	label.TextColor3 = Color3.new(1, 1, 1) -- the gradient multiplies the text colour
	local grad = Instance.new("UIGradient")
	grad.Name = "TitleFx"
	grad.Rotation = 12
	grad.Parent = label
	e = { Id = def.id, Quiet = quiet, Look = look, Grad = grad, Bits = {} }
	if not quiet then
		if look.Glow then
			e.Glow = sprite(label, "FxTex_SoftGlow", label.ZIndex - 1)
			e.Glow.ImageColor3 = look.Glow
		end
		local b = look.Bits
		for i = 1, if b then b.N else 0 do
			local s = sprite(label, b.Tex, label.ZIndex + 1)
			s.SizeConstraint = Enum.SizeConstraint.RelativeYY
			local colors = b.Colors or look.Colors
			s.ImageColor3 = colors[(i - 1) % #colors + 1]
			e.Bits[i] = s
		end
	end
	live[label] = e
	draw(label, e, os.clock(), SettingsLogic.get("reducedMotion") == true)
	if not conn then
		conn = RunService.Heartbeat:Connect(step)
	end
end

return TitleFx
