-- One blackout with a spotlight hole over a target, plus the bobbing red arrow (and optional icon) that points at it.
-- Shared by FirstRunHints, the Guide Walkthrough and the LobbyHud Guide tile. The pure helpers below are unit-tested (spotlight.spec).
-- Spotlight.new({ DimParent = gui, ArrowParent = gui?, Transparency = 0.3, DimZ = 1, Block = true, Name = "Dim" })
-- sp:Show(target, { Arrow = "down"|"up"|"left"|"right"?, Gap = 4, Pad = 6, Icon = sprite?, Block = bool?, OnDone = fn? }); sp:Hide(); sp:Destroy()
-- target = a GuiObject or { Position = Vector2, Size = Vector2 } in screen pixels. Call Show every frame; the hole follows the target.
-- Arrow dir names where the arrow sits: "down" = above the target pointing down. Icon = Sprites entry { Image = id } or an id string.

local MARGIN = 4000 -- the bars run far past the gui edges so notches and rounded corners are dark too
local ICON_GAP = 2

local Spotlight = {}
Spotlight.__index = Spotlight

-- Hole corners in whole pixels (the bars meet with no seam): the target rect grown by pad.
function Spotlight.holeRect(x: number, y: number, w: number, h: number, pad: number): (number, number, number, number)
	return math.floor(x - pad), math.floor(y - pad), math.ceil(x + w + pad), math.ceil(y + h + pad)
end

-- The four bars round the hole, as { x, y, w, h } in the dim gui's pixels (top, bottom, left, right).
function Spotlight.barRects(x0: number, y0: number, x1: number, y1: number, sw: number, sh: number, m: number?)
	local M = m or MARGIN
	return {
		{ -M, -M, sw + 2 * M, y0 + M },
		{ -M, y1, sw + 2 * M, math.max(0, sh - y1) + M },
		{ -M, y0, x0 + M, y1 - y0 },
		{ x1, y0, math.max(0, sw - x1) + M, y1 - y0 },
	}
end

-- The bob that moves the arrow toward the target (0..6 px, sine like the original hints).
function Spotlight.bob(now: number): number
	return math.sin(now * 6) * 6
end

-- The arrow art points right; rotate it. ax, ay = AnchorPoint; sx, sy = side of the target it sits on; dx, dy = away from it;
-- bs = bob sign (as the old hints had it).
local POSES = {
	down = { rot = 90, ax = 0.5, ay = 1, sx = 0.5, sy = 0, dx = 0, dy = -1, bs = 1 },
	up = { rot = -90, ax = 0.5, ay = 0, sx = 0.5, sy = 1, dx = 0, dy = 1, bs = -1 },
	left = { rot = 180, ax = 0, ay = 0.5, sx = 1, sy = 0.5, dx = 1, dy = 0, bs = 1 },
	right = { rot = 0, ax = 1, ay = 0.5, sx = 0, sy = 0.5, dx = -1, dy = 0, bs = -1 },
}

-- Arrow pose for a target rect: Rotation, AnchorPoint, Position. `bob` pushes it toward the target (pass 0 to hold it still).
function Spotlight.arrowPose(dir: string, x: number, y: number, w: number, h: number, gap: number, bob: number)
	local p = POSES[dir]
	assert(p, "Spotlight: bad arrow direction " .. tostring(dir))
	return {
		Rotation = p.rot,
		AnchorX = p.ax,
		AnchorY = p.ay,
		X = x + w * p.sx + p.dx * gap + p.bs * bob * p.dx * p.dx,
		Y = y + h * p.sy + p.dy * gap + p.bs * bob * p.dy * p.dy,
	}
end

-- Where the icon sits: the arrow's own anchor, one arrow-size further from the target.
function Spotlight.iconPos(dir: string, ax: number, ay: number, size: number): (number, number)
	local p = POSES[dir]
	return ax + p.dx * (size + ICON_GAP), ay + p.dy * (size + ICON_GAP)
end

local function rectOf(target: any): (number, number, number, number)
	if typeof(target) == "Instance" then
		local p, s = target.AbsolutePosition, target.AbsoluteSize
		return p.X, p.Y, s.X, s.Y
	end
	return target.Position.X, target.Position.Y, target.Size.X, target.Size.Y
end

function Spotlight.new(opts: any)
	local UiKit = require(script.Parent.UiKit) -- required here, not at the top, so the pure helpers load headlessly for the spec
	local SharedSprites = require(script.Parent.SharedSprites)
	local self = setmetatable({ _opts = opts, _bars = {}, _done = nil, _doneConn = nil, _doneFor = nil }, Spotlight)
	for i = 1, 4 do
		self._bars[i] = UiKit.make("Frame", {
			Name = (opts.Name or "Dim") .. i,
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = opts.Transparency or 0.3,
			BorderSizePixel = 0,
			Active = opts.Block ~= false, -- swallows stray taps; the hole is the only way through
			Visible = false,
			ZIndex = opts.DimZ or 1,
		}, opts.DimParent)
	end
	if opts.ArrowParent then
		self.Arrow = UiKit.make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = SharedSprites.MenuArrowRight.Image,
			ImageColor3 = Color3.fromRGB(255, 40, 40),
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(44, 44),
			Visible = false,
			ZIndex = 5,
		}, opts.ArrowParent)
		self.Icon = UiKit.make("ImageLabel", {
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Visible = false,
			ZIndex = 5,
		}, opts.ArrowParent)
	end
	return self
end

function Spotlight:Show(target: any, o: any?)
	o = o or {}
	local dim, ap = self._opts.DimParent, self._opts.ArrowParent
	local x, y, w, h = rectOf(target)
	local dp = dim.AbsolutePosition
	local x0, y0, x1, y1 = Spotlight.holeRect(x - dp.X, y - dp.Y, w, h, o.Pad or 6)
	local sz = dim.AbsoluteSize
	for i, r in Spotlight.barRects(x0, y0, x1, y1, sz.X, sz.Y) do
		local b = self._bars[i]
		b.Position, b.Size = UDim2.fromOffset(r[1], r[2]), UDim2.fromOffset(r[3], r[4])
		b.Visible = true
		if o.Block ~= nil then
			b.Active = o.Block
		end
	end
	if self.Arrow then
		local dir = o.Arrow
		self.Arrow.Visible = dir ~= nil
		local icon = o.Icon
		self.Icon.Visible = dir ~= nil and icon ~= nil
		if dir then
			local ao = ap.AbsolutePosition
			local pose = Spotlight.arrowPose(dir, x - ao.X, y - ao.Y, w, h, o.Gap or 4, Spotlight.bob(os.clock()))
			self.Arrow.Rotation = pose.Rotation
			self.Arrow.AnchorPoint = Vector2.new(pose.AnchorX, pose.AnchorY)
			self.Arrow.Position = UDim2.fromOffset(pose.X, pose.Y)
			if icon then
				local size = self.Arrow.AbsoluteSize.X
				local ix, iy = Spotlight.iconPos(dir, pose.X, pose.Y, size)
				self.Icon.Image = if type(icon) == "table" then icon.Image else icon
				self.Icon.AnchorPoint = self.Arrow.AnchorPoint
				self.Icon.Size = UDim2.fromOffset(size, size)
				self.Icon.Position = UDim2.fromOffset(ix, iy)
			end
		end
	end
	local done = o.OnDone
	if self._doneFor ~= target or self._done ~= done then -- rebind only when the target or callback changes
		if self._doneConn then
			self._doneConn:Disconnect()
			self._doneConn = nil
		end
		self._doneFor, self._done = target, done
		if done and typeof(target) == "Instance" and target:IsA("GuiButton") then
			self._doneConn = target.Activated:Connect(done)
		end
	end
end

function Spotlight:Hide()
	for _, b in self._bars do
		b.Visible = false
	end
	if self.Arrow then
		self.Arrow.Visible, self.Icon.Visible = false, false
	end
	if self._doneConn then
		self._doneConn:Disconnect()
		self._doneConn, self._doneFor, self._done = nil, nil, nil
	end
end

function Spotlight:Destroy()
	self:Hide()
	for _, b in self._bars do
		b:Destroy()
	end
	if self.Arrow then
		self.Arrow:Destroy()
		self.Icon:Destroy()
	end
end

return Spotlight
