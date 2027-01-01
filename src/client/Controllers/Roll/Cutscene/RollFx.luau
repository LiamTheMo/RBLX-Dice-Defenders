-- Roll cutscene VFX runner (recipes and budgets in RollFxData). Client-only and purely visual: the reward is the server's
-- RollResult, nothing here reads or decides it. The ribbons of light around the die are RollOrbit's, driven by the director.
--   RollFx.TierFor(reduced)    "High" | "Low" | "Reduced"
--   RollFx.Begin(ctx)          ctx = { platform: CFrame, die: () -> Vector3, scale: number, reduced: boolean, light: Color3? }
--   RollFx.Event(kind, stage)  kind: "stage" | "build" | "implode" | "radial" | "pulse" | "dark" | "beat" | "trailsOut" | "cut"
--                              | "still" | "shatter" | "crown" (the Secret void)
--   RollFx.Tint(stage)         post tint (RollTint ColorCorrection + RollBloom)
--   RollFx.Ramp(u, mult, dt)   per frame from the director
--   RollFx.Light(colour)       overrides the light of the stages
--   RollFx.End()               cancels every handle and removes the tint; idempotent, safe without Begin.
-- FxLib is required lazily so headless specs never load it.

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local FxCore = require(script.Parent.Parent.Parent.Effects.FxCore)
local FxData = require(script.Parent.RollFxData)

local Fx: any = setmetatable({}, {
	__index = function(self, key)
		local lib = require(script.Parent.Parent.Parent.Effects.FxLib)
		setmetatable(self :: any, { __index = lib })
		return lib[key]
	end,
})

local RollFx = {}

local WHITE = Color3.new(1, 1, 1)
local SAFETY = 15 -- seconds: hard end for the effects that last until something stops them

local ctx = nil
local tier = "High"
local handles = {} -- live Fx handles
local lasting = {} -- key -> stop(): the wisps and the aura
local limiters = {}
local column = nil
local tint, bloom = nil, nil
local rampU, rampMult, flashAge = 0, 1, math.huge -- climb progress 0..1, orbit clock multiplier, seconds since the climax flash
local rimAngle = 0

-- Layers ---------------------------------------------------------------------------------------------------------------

local function scaled(v, k)
	if type(v) == "table" then
		return { v[1] * k, v[2] * k }
	end
	return v * k
end

-- The light of a stage, unless the place has its own (ctx.light: the Secret void wears its die's colour).
local function lightOf(stage)
	return ctx.light or FxData.Stage(stage).fx
end

local function properties(l, stage)
	local k = ctx.scale
	local size = {}
	for i, key in l.size do
		size[i] = { key[1], key[2] * k * (if l.grow then 0.7 + 0.12 * stage else 1) }
	end
	return {
		Texture = l.tex,
		Color = if l.color then Color3.fromHex(l.color) else lightOf(stage):Lerp(WHITE, l.white or 0),
		Lifetime = l.life,
		Size = size,
		Transparency = l.alpha or { { 0, 0 }, { 1, 0 } },
		Speed = scaled(l.speed or 0.01, k),
		SpreadAngle = l.spread or 0,
		Orientation = l.orient or "FacingCamera",
		Rotation = l.rot or { 0, 360 },
		RotSpeed = l.spin or 0,
		Drag = l.drag or 0,
		Acceleration = Vector3.new(0, (l.pull or 0) * k, 0),
		ZOffset = (l.z or 0) * k,
		LightEmission = l.emission or 1,
	}
end

local function place(at)
	if at == "cup" then
		return ctx.platform
	elseif at == "die" then
		return CFrame.new(ctx.die())
	end
	local r = FxData.Rim.radius * ctx.scale
	local src = (ctx.platform * CFrame.new(math.cos(rimAngle) * r, 0, math.sin(rimAngle) * r)).Position
	return CFrame.lookAt(src, ctx.die()) * CFrame.Angles(-math.pi / 2, 0, 0)
end

-- Plays layers: bursts at once, rates until `window` seconds pass or the returned stop() is called; what is in the air by then
-- lives out its own lifetime.
local function play(kind, layers, stage, window, k)
	if Fx.Live() >= Fx.GLOBAL_CAP then
		return nil
	end
	local owned, tail = {}, 0
	for _, l in layers do
		local h = if FxData.Plays(l, tier) then Fx.Emitter(place(l.at), properties(l, stage)) else nil
		if h then
			table.insert(owned, { h = h, at = l.at })
			tail = math.max(tail, FxData.MaxLife(l))
			if l.burst then
				Fx.Emit(h, FxData.Count(l.burst, tier))
			else
				Fx.SetEmitter(h, "Rate", FxData.Count(math.ceil(l.rate * (k or 1)), tier))
				Fx.SetEmitter(h, "Enabled", true)
			end
		end
	end
	local function release()
		for _, o in owned do
			Fx.ReleaseEmitter(o.h)
		end
		table.clear(owned)
	end
	if limiters[kind] == nil then
		limiters[kind] = Fx.Limiter(FxData.LIMITER)
	end
	local t, stopAt = 0, window or SAFETY
	local handle
	handle = Fx.Run(function(dt)
		if t < stopAt and t + dt >= stopAt then
			for _, o in owned do
				Fx.SetEmitter(o.h, "Enabled", false)
			end
		end
		t += dt
		for _, o in owned do
			if o.at ~= "cup" then
				o.h.att.WorldCFrame = place(o.at)
			end
		end
		return t >= stopAt + tail
	end, function()
		release()
		if handle then
			handles[handle] = nil
		end
	end, limiters[kind])
	if handle == nil then
		release()
		return nil
	end
	handles[handle] = true
	return function()
		stopAt = math.min(stopAt, t + 1e-3)
	end
end

local function stop(key)
	local fn = lasting[key]
	lasting[key] = nil
	if fn then
		fn()
	end
end

local function recipe(name, stage)
	local r = FxData.Recipes[name]
	play(name, r.layers, stage, r.window or 0)
end

local function wisps(stage, build)
	stop("wisps")
	lasting.wisps = play("wisps", FxData.Recipes.wisps.layers, stage, nil, FxData.WispK(stage, build))
end

local function aura(stage)
	stop("aura")
	lasting.aura = play("aura", FxData.Auras[stage], stage)
end

-- The column of light from the lotus to over the die, for the whole climb.
local function openColumn()
	local host = Instance.new("Part")
	host.Name = "RollColumn"
	host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch = true, false, false, false
	host.Transparency, host.Size, host.CFrame = 1, Vector3.one, ctx.platform
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	b.Position = Vector3.new(0, ctx.platform:PointToObjectSpace(ctx.die()).Y + FxData.Column.height * ctx.scale, 0)
	a.Position = Vector3.new(0, -4 * ctx.scale, 0)
	a.Parent, b.Parent = host, host
	local beam = Instance.new("Beam")
	beam.Texture = FxCore.EMITTER_TEXTURES.FxTex_SoftGlow
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Segments = true, 1, 0, 1
	beam.Transparency = NumberSequence.new(FxData.Column.alpha)
	beam.Width0, beam.Width1 = 0, 0
	beam.Parent = host
	host.Parent = workspace
	column = { host = host, beam = beam, width = 0, open = true }
end

-- API --------------------------------------------------------------------------------------------------------------

function RollFx.TierFor(reduced)
	return if reduced then "Reduced" else Fx.Tier(false)
end

function RollFx.Begin(c)
	RollFx.End()
	ctx = c
	tier = RollFx.TierFor(c.reduced)
	if tier ~= "Reduced" then
		openColumn()
	end
end

function RollFx.Event(kind, stage)
	if ctx == nil then
		return
	end
	stage = stage or 1
	if kind == "cut" then
		RollFx.Cancel()
	elseif tier == "Reduced" then
		return -- reduced motion: the colour tween and the slow ribbons only
	elseif kind == "stage" then
		recipe("pulse", stage)
		wisps(stage, false)
		aura(stage)
		RollFx.Tint(stage)
	elseif kind == "build" then
		recipe("pulse", stage)
		wisps(stage, true)
	elseif kind == "dark" then
		stop("wisps")
		aura(stage)
		RollFx.Tint(stage)
	elseif kind == "trailsOut" then
		stop("wisps")
		stop("aura")
		if column then
			column.open = false
		end
		recipe("rush", stage)
	elseif kind == "still" then
		if column then
			column.open = false -- the pillar stands up with the crown
		end
		recipe("still", stage)
		RollFx.Tint(stage)
	elseif kind == "crown" then
		if column then
			column.open = true
		end
		recipe("crown", stage)
	elseif kind == "radial" or kind == "shatter" then
		if tier == "High" then
			flashAge = 0
		end
		recipe(kind, stage)
	else
		recipe(kind, stage) -- pulse, implode, beat
	end
end

local function ensureTint()
	if tint == nil or tint.Parent == nil then
		tint = Instance.new("ColorCorrectionEffect")
		tint.Name = "RollTint"
		tint.Parent = Lighting
	end
	if bloom == nil or bloom.Parent == nil then
		bloom = Instance.new("BloomEffect")
		bloom.Name = "RollBloom"
		bloom.Intensity = 0
		bloom.Threshold = FxData.Tint.threshold
		bloom.Size = FxData.Tint.size
		bloom.Parent = Lighting
	end
end

function RollFx.Tint(stage)
	if ctx == nil then
		return
	end
	ensureTint()
	local reduced = tier == "Reduced"
	local low = tier == "Low"
	local s = FxData.Stage(stage)
	TweenService:Create(tint, TweenInfo.new(FxData.Tint.seconds), {
		TintColor = WHITE:Lerp(lightOf(stage), FxData.TintMix(stage, reduced, low)),
		Saturation = FxData.Tint.saturationK * s.brightness,
	}):Play()
	if column then
		column.beam.Color = ColorSequence.new(lightOf(stage):Lerp(WHITE, 0.25))
	end
	bloom.Enabled = not (reduced or low)
	if not bloom.Enabled then
		bloom.Intensity = 0
	end
end

-- Per frame from the director: climb progress u (0 at the press, 1 at the push), the orbit clock multiplier and dt.
-- Builds the bloom and the column with the climb; the climax flash (one soft spike, High only) rides on top of the bloom.
function RollFx.Ramp(u: number, mult: number, dt: number)
	rampU, rampMult = u, mult
	rimAngle += dt * FxData.Rim.orbit * math.min(rampMult, FxData.Rim.maxMult)
	flashAge += dt
	if column then
		local C = FxData.Column
		local goal = if column.open then (C.width + C.grow * rampU) * ctx.scale else 0
		column.width += (goal - column.width) * math.min(1, dt * 7)
		column.beam.Width0, column.beam.Width1 = column.width, column.width
		column.beam.Enabled = column.width > 0.2 -- closed: not even a hairline
	end
	if bloom and bloom.Enabled then
		local T, F = FxData.Tint, FxData.Flash
		local k = math.max(0, 1 - flashAge / F.seconds)
		bloom.Intensity = T.rampFrom + (T.rampTo - T.rampFrom) * u ^ 1.5 + F.bloom * k * k
		tint.Brightness = F.bright * k * k
	end
end

-- Cancels every live effect (Secret blackout, abort) but keeps the context.
function RollFx.Cancel()
	table.clear(lasting)
	local list = {}
	for h in handles do
		table.insert(list, h)
	end
	for _, h in list do
		pcall(h.cancel)
	end
	table.clear(handles)
	if column then
		column.host:Destroy()
		column = nil
	end
end

-- The colour of every effect from now on (Secret void only).
function RollFx.Light(c)
	if ctx and ctx.light ~= c then
		ctx.light = c
		RollFx.Tint(6)
	end
end

function RollFx.End()
	RollFx.Cancel()
	rampU, rampMult, flashAge, rimAngle = 0, 1, math.huge, 0
	if tint then
		tint:Destroy()
		tint = nil
	end
	if bloom then
		bloom:Destroy()
		bloom = nil
	end
	ctx = nil
end

return RollFx
