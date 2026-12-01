-- Roll cutscene VFX runner (KNOWLEDGE_A3 recipes, numbers in RollFxData). Client-only and purely visual: the reward is
-- the server's RollResult, nothing here reads or decides it.
--   RollFx.Begin(ctx)          ctx = { platform: CFrame, die: () -> Vector3, camRight: () -> Vector3,
--                                      rings: { { cf: () -> CFrame?, nLocal: Vector3, R: number, width: number } },
--                                      reduced: boolean }
--   RollFx.Event(kind, stage)  kind: "stage" | "build" | "radial" | "pulse" | "trailsOut" | "cut"
--   RollFx.Hoop(stage)         the colour-sweep scan hoop (one pooled Fx_Ring)
--   RollFx.Tint(stage)         post tint (RollTint ColorCorrection + RollBloom), 0.3 s tween
--   RollFx.End()               cancels every handle and removes the tint; idempotent, safe without Begin.
-- Same play / mesh / cleanup / fade skeleton as BossFx; FxLib is required lazily so headless specs never load it.

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local FxData = require(script.Parent.RollFxData)

local Fx: any = setmetatable({}, {
	__index = function(self, key)
		local lib = require(script.Parent.Parent.Parent.Effects.FxLib)
		setmetatable(self :: any, { __index = lib })
		return lib[key]
	end,
})

local RollFx = {}

local NEON = Enum.Material.Neon
local WHITE = Color3.new(1, 1, 1)
local SAFETY = 15 -- seconds: hard end for the persistent sparkles / trails if nobody stops them

local ctx = nil
local tier = "High"
local handles = {} -- live Fx handles
local persistent = { sparkles = nil, trails = nil } -- { stop = fn } for the stage-long effects
local limiters = {}
local folder = nil
local tint, bloom = nil, nil
local rampU, rampMult, flashAge = 0, 1, math.huge -- climb progress 0..1, ring clock multiplier, seconds since the climax flash

local function root()
	if folder == nil or folder.Parent == nil then
		folder = Instance.new("Folder")
		folder.Name = "RollFx"
		folder.Parent = workspace
	end
	return folder
end

local function limiterFor(kind)
	if limiters[kind] == nil then
		limiters[kind] = Fx.Limiter(FxData.LIMITER)
	end
	return limiters[kind]
end

local function release(owned)
	for i = #owned, 1, -1 do
		local o = owned[i]
		if o.kind == "part" then
			Fx.Release(o.inst)
		elseif o.kind == "trail" then
			Fx.ReleaseTrail(o.inst)
		elseif o.kind == "emitter" then
			Fx.ReleaseEmitter(o.inst)
		end
		owned[i] = nil
	end
end

-- Runs step(t, u) for `duration` s on the shared FxLib loop; step may return true to finish early.
local function play(kind, duration, build)
	if Fx.Live() >= Fx.GLOBAL_CAP then
		return nil
	end
	local owned = {}
	local ok, step = pcall(build, owned)
	if not ok or step == nil then
		release(owned)
		return nil
	end
	local t = 0
	local handle
	handle = Fx.Run(function(dt)
		t += dt
		local ok2, finished = pcall(step, t, math.min(t / duration, 1))
		return not ok2 or finished == true or t >= duration
	end, function()
		release(owned)
		handles[handle] = nil
	end, limiterFor(kind))
	if handle == nil then
		release(owned)
		return nil
	end
	handles[handle] = true
	return handle
end

local function mesh(owned, key, color, size, cf)
	local part =
		Fx.Part(key, { Parent = root(), Color = color, Material = NEON, Size = size, CFrame = cf, Transparency = 1 })
	if part then
		table.insert(owned, { kind = "part", inst = part })
	end
	return part
end

local function emitter(owned, cf, props)
	local h = Fx.Emitter(cf, props)
	if h then
		table.insert(owned, { kind = "emitter", inst = h })
	end
	return h
end

local function fade(part, alpha, base)
	if part then
		part.Transparency = 1 - (1 - base) * math.clamp(alpha, 0, 1)
	end
end

local function flat(d)
	return Vector3.new(d, 0.2, d)
end

local function quadOut(u)
	return 1 - (1 - u) * (1 - u)
end

-- Recipes ------------------------------------------------------------------------------------------------------------

local function pulse(stage)
	local s = FxData.Stage(stage)
	local P = FxData.Pulse
	local cf = ctx.platform
	local to = P.to * (0.7 + P.toPerStage * stage)
	local echo = tier == "High" and stage >= P.echoFrom
	play("pulse", P.seconds + (if echo then P.echo else 0), function(owned)
		local ring = mesh(owned, "Fx_Ring", s.fx, flat(P.from), cf)
		local ring2 = if echo then mesh(owned, "Fx_Ring", s.fx:Lerp(WHITE, 0.4), flat(P.from), cf) else nil
		local glow = emitter(owned, cf, {
			Texture = "glow",
			Color = s.fx,
			Lifetime = P.seconds,
			Size = { { 0, 6 }, { 1, 10 + 4 * stage } },
			Transparency = { { 0, 0.5 }, { 1, 1 } },
			Speed = 0,
			LightEmission = 0.7 + 0.3 * s.brightness,
		})
		if glow then
			Fx.Emit(glow, FxData.Count(P.glowBurst, tier))
		end
		local vortex = if tier == "High"
			then emitter(owned, cf, {
				Texture = "vortex",
				Color = s.fx,
				Lifetime = 1,
				Size = 10,
				RotSpeed = { 90, 90 },
				Speed = 0,
				Rate = P.vortexRate,
				Transparency = { { 0, 0.6 }, { 1, 1 } },
			})
			else nil
		if vortex then
			Fx.SetEmitter(vortex, "Enabled", true)
		end
		return function(t)
			local u = math.clamp(t / P.seconds, 0, 1)
			if ring then
				ring.Size = flat(P.from + (to - P.from) * quadOut(u))
				fade(ring, 1 - u, P.base)
			end
			if ring2 then
				local u2 = math.clamp((t - P.echo) / P.seconds, 0, 1)
				ring2.Size = flat(P.from + (to * 1.25 - P.from) * quadOut(u2))
				if t < P.echo then
					ring2.Transparency = 1
				else
					fade(ring2, 1 - u2, P.base + 0.15)
				end
			end
			if vortex and t >= P.vortexWindow then
				Fx.SetEmitter(vortex, "Enabled", false)
			end
		end
	end)
end

local function stopPersistent(key)
	local p = persistent[key]
	persistent[key] = nil
	if p then
		p.stop()
	end
end

local function sparkles(stage, build)
	stopPersistent("sparkles")
	local rate = FxData.Count(FxData.SparkleRate(stage, build), tier)
	if rate <= 0 then
		return
	end
	local s = FxData.Stage(stage)
	local S = FxData.Sparkles
	local stopped = false
	local handle = play("sparkles", SAFETY, function(owned)
		local e = emitter(owned, ctx.platform, {
			Texture = "star",
			Color = s.fx,
			Rate = rate,
			Lifetime = S.life,
			Speed = S.speed,
			SpreadAngle = 8,
			Size = { { 0, 0.6 }, { 0.5, 1.3 }, { 1, 0 } },
			Transparency = { { 0, 1 }, { 0.15, 1 - s.brightness }, { 1, 1 } },
			LightEmission = 0.7 + 0.3 * s.brightness,
		})
		if e == nil then
			return nil
		end
		Fx.SetEmitter(e, "Enabled", true)
		local angle, prev = 0, 0
		return function(t)
			angle += (t - prev) * S.orbit * math.min(rampMult, S.orbitMaxMult) -- one sense only
			prev = t
			local src = (ctx.platform * CFrame.new(math.cos(angle) * S.rim, 0, math.sin(angle) * S.rim)).Position
			e.att.WorldCFrame = CFrame.lookAt(src, ctx.die()) * CFrame.Angles(-math.pi / 2, 0, 0)
			return stopped
		end
	end)
	if handle then
		persistent.sparkles = {
			stop = function()
				stopped = true
			end,
		}
	end
end

local function trails(stage)
	stopPersistent("trails")
	local c = FxData.Carriers(tier)
	if c <= 0 then
		return
	end
	local s = FxData.Stage(stage)
	local stopAt, now = nil, 0
	local handle = play("trails", SAFETY, function(owned)
		local carriers = {}
		for ri, ring in ctx.rings do
			for k = 1, c do
				local cf = ring.cf()
				local part = cf and mesh(owned, "Fx_Orb", s.fx, Vector3.one * FxData.Trails.carrierSize, cf)
				if part then
					local h = Fx.Trail(part, {
						Color = s.fx,
						Lifetime = s.trailLife,
						Width = ring.width,
						LightEmission = 0.9,
						Transparency = 1 - s.brightness,
					})
					if h then
						table.insert(owned, { kind = "trail", inst = h })
					end
					table.insert(carriers, { part = part, ring = ring, a = (k - 1) / c * 2 * math.pi + ri, trail = h })
				end
			end
		end
		return function(t)
			now = t
			local T = FxData.Trails
			local life = math.min(s.trailLife * (1 + (rampMult - 1) * T.stretchK), T.maxLife) -- ribbons stretch with the spin
			for _, k in carriers do
				local h = k.trail
				if h then
					h.trail.Lifetime = life
					local w = k.ring.width * (1 + T.widen * rampU)
					h.a0.Position = Vector3.new(0, w / 2, 0)
					h.a1.Position = Vector3.new(0, -w / 2, 0)
				end
				local cf = k.ring.cf()
				if cf then
					local n = k.ring.nLocal.Unit
					local u = n:Cross(Vector3.yAxis)
					if u.Magnitude < 1e-3 then
						u = n:Cross(Vector3.xAxis)
					end
					u = u.Unit
					local v = n:Cross(u)
					local p = u * (k.ring.R * math.cos(k.a)) + v * (k.ring.R * math.sin(k.a))
					k.part.CFrame = cf * CFrame.new(p)
				end
				if stopAt and k.trail then
					k.trail.trail.Enabled = false
				end
			end
			return stopAt ~= nil and t >= stopAt + s.trailLife -- trails fade out by their own Lifetime first
		end
	end)
	if handle then
		persistent.trails = {
			stop = function()
				stopAt = stopAt or now
			end,
		}
	end
end

local function radial(stage)
	local s = FxData.Stage(stage)
	local R = FxData.Radial
	local size = R.to * (0.8 + 0.1 * stage)
	local center = ctx.die()
	if tier == "Reduced" then
		play("radial", R.reducedFade, function(owned)
			local ring = mesh(owned, "Fx_Ring", s.fx, flat(size * 0.8), Fx.FaceCamera(CFrame.new(center)))
			return function(_, u)
				fade(ring, 1 - u, 1 - R.reducedOpacity)
			end
		end)
		return
	end
	local high = tier == "High"
	if high then
		flashAge = 0
	end
	play("radial", R.seconds + (if high then R.echo else 0), function(owned)
		local cf = Fx.FaceCamera(CFrame.new(center))
		local ring = mesh(owned, "Fx_Ring", s.fx, flat(R.from), cf)
		local ring2 = if high then mesh(owned, "Fx_Ring", s.fx:Lerp(WHITE, 0.5), flat(R.from), cf) else nil
		local star = if high then mesh(owned, "Fx_Star8", s.fx:Lerp(WHITE, 0.6), flat(6), cf) else nil
		local flare = emitter(owned, CFrame.new(center), {
			Texture = "flare",
			Color = s.fx,
			Lifetime = R.flareLife,
			Size = { { 0, 8 }, { 1, 22 } },
			Transparency = { { 0, 0.4 }, { 1, 1 } },
			Speed = 0,
		})
		if flare then
			Fx.Emit(flare, 1)
		end
		local stars = emitter(owned, CFrame.new(center), {
			Texture = "star",
			Color = s.fx,
			Lifetime = R.starSeconds,
			Speed = { 12, 24 },
			SpreadAngle = 180,
			Size = { { 0, 1 }, { 1, 0 } },
		})
		if stars then
			Fx.Emit(stars, FxData.Count(FxData.StarBurst(stage), tier))
		end
		return function(t)
			local face = Fx.FaceCamera(CFrame.new(ctx.die()))
			local u = math.clamp(t / R.seconds, 0, 1)
			if ring then
				ring.CFrame = face
				ring.Size = flat(R.from + (size - R.from) * quadOut(u))
				fade(ring, 1 - u, R.base)
			end
			if ring2 then
				local u2 = math.clamp((t - R.echo) / R.seconds, 0, 1)
				ring2.CFrame = face
				ring2.Size = flat(R.from + (size * 1.35 - R.from) * quadOut(u2))
				if t < R.echo then
					ring2.Transparency = 1
				else
					fade(ring2, 1 - u2, R.base + 0.1)
				end
			end
			if star then
				star.CFrame = Fx.FaceCamera(CFrame.new(ctx.die()), t * 2.5)
				star.Size = flat(6 + 26 * quadOut(u))
				fade(star, (1 - u) ^ 1.5, 0.15)
			end
		end
	end)
end

-- API --------------------------------------------------------------------------------------------------------------

function RollFx.Begin(c)
	RollFx.End()
	ctx = c
	tier = if c.reduced then "Reduced" else Fx.Tier(false)
end

function RollFx.Tier()
	return tier
end

function RollFx.Event(kind, stage)
	if ctx == nil then
		return
	end
	stage = stage or 1
	if kind == "cut" then
		RollFx.Cancel()
	elseif kind == "trailsOut" then
		stopPersistent("trails")
		stopPersistent("sparkles")
	elseif kind == "radial" then
		radial(stage)
	elseif tier == "Reduced" then
		return -- no pulses, sparkles or trails in reduced motion
	elseif kind == "stage" then
		pulse(stage)
		sparkles(stage, false)
		trails(stage)
		RollFx.Tint(stage)
	elseif kind == "build" then
		pulse(stage)
		sparkles(stage, true)
	elseif kind == "pulse" then
		pulse(stage)
	end
end

function RollFx.Hoop(stage)
	if ctx == nil or tier == "Reduced" then
		return
	end
	local s = FxData.Stage(stage)
	local color = s.surface:Lerp(WHITE, 0.35)
	play("hoop", FxData.Hoop.seconds, function(owned)
		local ring = mesh(owned, "Fx_Ring", color, flat(1), CFrame.new(ctx.die()))
		return function(_, u)
			if ring then
				local travel = -7 + 14 * (-(math.cos(math.pi * u) - 1) / 2)
				local right = ctx.camRight()
				local pos = ctx.die() + right * travel
				ring.CFrame = CFrame.lookAt(pos, pos + right) * CFrame.Angles(-math.pi / 2, 0, 0)
				ring.Size = flat(2 * math.sqrt(math.max(7.2 * 7.2 - travel * travel, 0.25)))
				ring.Transparency = if u < 1 then FxData.Hoop.transparency else 1
			end
		end
	end)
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
	local info = TweenInfo.new(FxData.Tint.seconds)
	TweenService:Create(tint, info, {
		TintColor = WHITE:Lerp(s.fx, FxData.TintMix(stage, reduced, low)),
		Saturation = FxData.Tint.saturationK * s.brightness,
	}):Play()
	bloom.Enabled = not (reduced or low)
	if not bloom.Enabled then
		bloom.Intensity = 0
	end
end

-- Per frame from the director: climb progress u (0 at the press, 1 at the push), the ring clock multiplier and dt.
-- Builds the bloom continuously with the climb; the climax flash (one soft spike, High only) rides on top of it.
function RollFx.Ramp(u: number, mult: number, dt: number)
	rampU, rampMult = u, mult
	flashAge += dt
	if bloom and bloom.Enabled then
		local T, R = FxData.Tint, FxData.Radial
		local k = math.max(0, 1 - flashAge / R.flashSeconds)
		bloom.Intensity = T.rampFrom + (T.rampTo - T.rampFrom) * u ^ 1.5 + R.flashBloom * k * k
		tint.Brightness = R.flashBright * k * k
	end
end

-- Cancels every live effect (Secret blackout, abort) but keeps the context.
function RollFx.Cancel()
	persistent.sparkles, persistent.trails = nil, nil
	local list = {}
	for h in handles do
		table.insert(list, h)
	end
	for _, h in list do
		pcall(h.cancel)
	end
	table.clear(handles)
end

function RollFx.End()
	RollFx.Cancel()
	if tint then
		tint:Destroy()
		tint = nil
		rampU, rampMult, flashAge = 0, 1, math.huge
	end
	if bloom then
		bloom:Destroy()
		bloom = nil
	end
	ctx = nil
end

return RollFx
