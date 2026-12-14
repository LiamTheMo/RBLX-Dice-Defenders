--!strict
-- Shared MP-meter flight helper (no Hud.luau edit): cosmetic sparkles or coins fly from a world point to the MP meter, a
-- tag floats up from the meter, and a small badge can sit on the Power Up strip. The server already credited the MP at
-- the event time; nothing here reads or writes game state, so a dropped flight costs nothing.
--   MpFlight.Send(world, opts)  opts: count (<= 8), dur (0.5), colors {Color3}, sizes {px} (per flyer), icon "sparkle" | "coin", lift (px), onArrive()
--   MpFlight.Tag(text, color)    "+5%" style label floating up from the meter (0.6 s)
--   MpFlight.Badge(text, color)  -> { Show(bool), Pulse(), Destroy() } badge on the Power Up strip ("-15%")
-- The meter / strip are found by name in PlayerGui.Hud (StatusBar, PowerUps) each call: the Hud may rebuild them.

local Players = game:GetService("Players")

local Fx = require(script.Parent.Parent.FxLib)
local FxCore = require(script.Parent.Parent.FxCore)
local BadgeAnchor = require(script.Parent.BadgeAnchor)

local MpFlight = {}

local MAX_FLYERS = 8 -- pooled sparkle labels alive at once (a Vault sends 6 per tick)
local STAGGER = 0.05
local MP_X, MP_Y = 548 / 660, 36 / 74 -- the MP text position inside the status bar art (Hud.luau BAR coordinates)
local FONT = Enum.Font.GothamBold

local gui: ScreenGui? = nil

local function root(): Frame?
	if gui ~= nil and gui.Parent ~= nil then
		return gui:FindFirstChild("Root") :: Frame?
	end
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg == nil then
		return nil
	end
	local g = Instance.new("ScreenGui")
	g.Name = "MpFlight"
	g.ResetOnSpawn = false
	g.DisplayOrder = 8 -- above the Hud (7)
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.None
	local r = Instance.new("Frame")
	r.Name = "Root"
	r.BackgroundTransparency = 1
	r.Size = UDim2.fromScale(1, 1)
	r.Parent = g
	g.Parent = pg
	gui = g
	return r
end

-- Root-space point (pixels) of the MP number, nil when the Hud is not up.
local function meterPoint(): Vector2?
	local r = root()
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local hud = pg and pg:FindFirstChild("Hud")
	local bar = hud and hud:FindFirstChild("StatusBar", true) :: GuiObject?
	if r == nil or bar == nil or bar.AbsoluteSize.X <= 0 then
		return nil
	end
	-- Hud AbsolutePosition is inset-relative, Root (IgnoreGuiInset) is not: convert into Root space.
	local q = BadgeAnchor.toRoot(
		bar.AbsolutePosition.X + bar.AbsoluteSize.X * MP_X,
		bar.AbsolutePosition.Y + bar.AbsoluteSize.Y * MP_Y,
		{ r.AbsolutePosition.X, r.AbsolutePosition.Y }
	)
	return Vector2.new(q[1], q[2])
end

local function label(parent: Instance, size: number): ImageLabel
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Size = UDim2.fromOffset(size, size)
	l.Image = FxCore.EMITTER_TEXTURES.star
	l.Visible = false
	l.Parent = parent
	return l
end

local flyers = FxCore.newPool(function(): ImageLabel?
	local r = root()
	return if r then label(r, 22) else nil
end, function(l: ImageLabel)
	l.Visible = false
	l.ImageTransparency = 0
	l.Rotation = 0
end, MAX_FLYERS)

local function easeInOut(u: number): number
	return FxCore.Easing.quadInOut(u)
end

function MpFlight.Send(world: Vector3, opts: { [string]: any }?)
	local o = opts or {}
	local camera = workspace.CurrentCamera
	local target = meterPoint()
	if camera == nil or target == nil then
		if o.onArrive then
			o.onArrive()
		end
		return
	end
	local from, onScreen = camera:WorldToViewportPoint(world)
	local start = Vector2.new(from.X, from.Y)
	if not onScreen or from.Z <= 0 then
		start = target + Vector2.new(0, 120) -- die off camera: fly in from below the meter
	end
	local dur: number = o.dur or 0.5
	local colors: { Color3 } = o.colors or { Color3.new(1, 1, 1) }
	local count = math.clamp(o.count or 6, 1, MAX_FLYERS)
	local lift: number = o.lift or 60 -- px the arc rises mid-flight
	local coin = o.icon == "coin"
	local arrived = false
	for i = 1, count do
		local l = flyers.borrow()
		if l == nil then
			break
		end
		l.Image = if coin then FxCore.EMITTER_TEXTURES.dot else FxCore.EMITTER_TEXTURES.star
		l.ImageColor3 = colors[(i - 1) % #colors + 1]
		local px = if o.sizes and o.sizes[i] then o.sizes[i] else if coin then 14 else 22 -- opts.sizes: per-flyer px (R07 bonus coin)
		l.Size = UDim2.fromOffset(px, px)
		local delay = (i - 1) * STAGGER
		local side = if i % 2 == 0 then 1 else -1
		local t = 0
		local last = i == count
		local handle = Fx.Run(function(dt: number): boolean
			t += dt
			local u = (t - delay) / dur
			if u < 0 then
				return false
			end
			u = math.min(u, 1)
			local e = easeInOut(u)
			local mid = (start + target) * 0.5 + Vector2.new(side * lift * 0.5, -lift)
			local v = 1 - e
			local p = start * (v * v) + mid * (2 * v * e) + target * (e * e)
			l.Position = UDim2.fromOffset(p.X, p.Y)
			l.Visible = true
			l.Rotation = u * 180 * side
			l.ImageTransparency = if u > 0.8 then (u - 0.8) / 0.2 else 0
			return u >= 1
		end, function()
			flyers.release(l)
			if last and not arrived then
				arrived = true
				if o.onArrive then
					o.onArrive()
				end
			end
		end)
		if handle == nil then
			flyers.release(l)
			if last and not arrived then
				arrived = true
				if o.onArrive then
					o.onArrive()
				end
			end
		end
	end
end

local function newText(parent: Instance, text: string, color: Color3, size: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = UDim2.fromOffset(120, size + 6)
	t.Font = FONT
	t.TextSize = size
	t.Text = text
	t.TextColor3 = color
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(20, 14, 6)
	stroke.Parent = t
	t.Parent = parent
	return t
end

-- "+5%" floating up from the meter; fire and forget (0.6 s).
function MpFlight.Tag(text: string, color: Color3)
	local r, p = root(), meterPoint()
	if r == nil or p == nil then
		return
	end
	local t = newText(r, text, color, 26)
	local age = 0
	local function done()
		t:Destroy()
	end
	local h = Fx.Run(function(dt: number): boolean
		age += dt
		local u = math.min(age / 0.6, 1)
		t.Position = UDim2.fromOffset(p.X, p.Y + 26 - 34 * FxCore.Easing.quadOut(u))
		t.TextTransparency = u * u
		return u >= 1
	end, done)
	if h == nil then
		done()
	end
end

-- Badge on the Power Up strip. Pulse = scale 1 -> 1.12 -> 1 over 0.3 s. Position follows the strip every frame it is shown.
function MpFlight.Badge(text: string, color: Color3, still: (() -> boolean)?)
	local r = root()
	if r == nil then
		return nil
	end
	local tag = newText(r, text, color, 24)
	tag.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = tag
	local pulseAt: number? = nil
	local wasVisible = false
	local shown = false
	local conn: RBXScriptConnection? = nil
	local strip: GuiObject? = nil
	local pos: { number }? = nil
	local geoAt, geoDirty = 0, true
	local function place()
		-- geometry (strip lookup, tiles, anchor) is refreshed every 0.1 s; the pulse below runs every frame
		local now = os.clock()
		if geoDirty or now - geoAt >= 0.1 then
			geoDirty, geoAt = false, now
			if strip == nil or strip.Parent == nil then
				local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
				local hud = pg and pg:FindFirstChild("Hud")
				strip = hud and hud:FindFirstChild("PowerUps", true) :: GuiObject?
			end
			pos = nil
			if shown and strip and strip.Visible and (strip.Parent :: GuiObject).Visible then
				local tiles = {}
				for _, c in strip:GetChildren() do
					if c:IsA("GuiObject") and c.Visible then
						table.insert(
							tiles,
							{ c.AbsolutePosition.X, c.AbsolutePosition.Y, c.AbsoluteSize.X, c.AbsoluteSize.Y }
						)
					end
				end
				local view = r.AbsoluteSize
				pos = BadgeAnchor.place(
					tiles,
					{ strip.AbsolutePosition.X, strip.AbsolutePosition.Y, strip.AbsoluteSize.X, strip.AbsoluteSize.Y },
					{ view.X, view.Y }
				)
			end
		end
		if pos == nil then
			tag.Visible = false
			wasVisible = false
			return
		end
		if not wasVisible and not (still and still()) then
			pulseAt = os.clock() -- the strip just opened: pulse the discount tag once
		end
		wasVisible = true
		tag.Visible = true
		local q = BadgeAnchor.toRoot(pos[1], pos[2], { r.AbsolutePosition.X, r.AbsolutePosition.Y })
		tag.Position = UDim2.fromOffset(q[1], q[2])
		if pulseAt then
			local u = (os.clock() - pulseAt) / 0.3
			if u >= 1 then
				pulseAt = nil
				scale.Scale = 1
			else
				scale.Scale = 1 + 0.12 * (1 - math.abs(u * 2 - 1))
			end
		end
	end
	conn = game:GetService("RunService").RenderStepped:Connect(place)
	local badge = {}
	function badge.Show(v: boolean)
		shown = v
		geoDirty = true
		if not v then
			tag.Visible = false
		end
	end
	function badge.Pulse()
		pulseAt = os.clock()
	end
	function badge.Destroy()
		if conn then
			conn:Disconnect()
			conn = nil
		end
		tag:Destroy()
	end
	return badge
end

return MpFlight
