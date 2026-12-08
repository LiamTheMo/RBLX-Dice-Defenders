--!strict
-- Data-driven layered ParticleEmitter runtime (policy: see FxLib header / ND\vfx_policy.md). A layer spec is
-- plain data; Play() borrows one pooled emitter per layer (FxLib emitter pool: created once, reused), then the
-- shared Fx loop fires bursts, opens/closes Enabled windows and tweens Rate/LightEmission/Speed. Everything
-- returns to the pool when the effect ends or is cancelled. Pure rules live in FxCore (tested headless).
--
-- Layer fields (all optional except texture):
--   texture      key of FxCore.EMITTER_TEXTURES (built-in engine textures only)
--   color        Color3 | {{t, Color3}, ...}        size | transparency | squash   number | {{t, v}, ...}
--   lifetime     number | {min, max} seconds (<= 2)   speed / rotSpeed / rotation   number | {min, max}
--   spread       degrees (number) | Vector2            accel Vector3   drag number   zOffset number
--   orientation  "FacingCamera" | "VelocityParallel" ... (Enum.ParticleOrientation name)
--   lightEmission 0-1 (default 1 = additive)
--   burst        particles per Emit at time `at` (default 0 s); <= 40
--   rate/window  particles per second while t is inside window {t0, t1}; rate <= 100
--   tween        { Rate | LightEmission | Speed = {{t, v}, ...} } sampled every frame (effect time)
--   spark=true   dropped under reduced motion      flash=true   transparency kept >= 0.4 under reduced motion
--   low          "halve" (default) | "skip": what the Low tier (phone / reduced motion) does
--   shape / shapeStyle / shapeInOut / shapePartial / emissionDirection / lockedToPart / velocityInheritance:
--                ParticleEmitter shape levers (A6 section 12); see EXTRAS. Applied after Fx.Emitter and reset on release.
--   hold=true    (Dice layers) the window runs to HOLD_S (or the layer's holdS / ctx.holdS, <= HOLD_MAX_S), i.e. until the
--                caller cancels (persistent marker)
--   yaw / arcStart  degrees about the cf up axis (summed): aims the emission fan; arcStart places one arc of a ring built
--                from several partial-disc layers (3 layers at 0 / 120 / 240 = one ring)
--   shapeRadius  studs: Disc/Cylinder/Sphere radius on an attachment emitter (the shape follows the parent part's size, so
--                the attachment is moved onto a pooled invisible part of 2 x radius); ignored when `anchor` carries it
-- Size keys are multiplied by the caller's k: the unified Dice layers pass dieSize / 4 (authored for a 4-stud die,
-- Layers.EDGE), the legacy RarityEffects path passes dieSize / 5 (FxCore.scale).
-- Budgets: <= 6 layers and ~150 estimated live particles per effect, ~1000 across the game, 96 pooled
-- emitters, 48 simultaneous effects. Over any cap the layer (or effect) is skipped, never gameplay.

local FxCore = require(script.Parent.FxCore)

export type Layer = FxCore.Layer

local EmitterLayers = {}

EmitterLayers.HOLD_S = 10 -- a `hold` layer's safety stop when nobody cancels (seconds)
EmitterLayers.HOLD_MAX_S = 35 -- longest hold window a layer / profile may ask for (S02 / M02 countdowns)

-- Extra ParticleEmitter levers FxLib's whitelist lacks: layer field -> property, enum type (or "number"/"boolean"),
-- allowed names / range, and the pooled-emitter default restored on release.
local EXTRAS: { [string]: { prop: string, enum: string?, values: { [string]: boolean }?, default: any } } = {
	shape = {
		prop = "Shape",
		enum = "ParticleEmitterShape",
		values = { Box = true, Sphere = true, Cylinder = true, Disc = true },
		default = "Box",
	},
	shapeStyle = {
		prop = "ShapeStyle",
		enum = "ParticleEmitterShapeStyle",
		values = { Volume = true, Surface = true },
		default = "Volume",
	},
	shapeInOut = {
		prop = "ShapeInOut",
		enum = "ParticleEmitterShapeInOut",
		values = { Inward = true, Outward = true, InAndOut = true },
		default = "Outward",
	},
	emissionDirection = {
		prop = "EmissionDirection",
		enum = "NormalId",
		values = { Top = true, Bottom = true, Left = true, Right = true, Front = true, Back = true },
		default = "Top",
	},
	shapePartial = { prop = "ShapePartial", default = 1 },
	velocityInheritance = { prop = "VelocityInheritance", default = 0 },
	lockedToPart = { prop = "LockedToPart", default = false },
}

local FLIPBOOK_LAYOUTS = { Grid2x2 = true, Grid4x4 = true, Grid8x8 = true }
local FLIPBOOK_MODES = { Loop = true, OneShot = true, PingPong = true }

-- Error string or nil for the extra levers of one layer (FxCore.validateLayer covers the rest).
function EmitterLayers.validateExtras(layer: Layer): string?
	for field, spec in EXTRAS do
		local v = (layer :: any)[field]
		if v ~= nil then
			if spec.values then
				if type(v) ~= "string" or not spec.values[v] then
					return field .. " must be one of the " .. tostring(spec.enum) .. " names"
				end
			elseif type(spec.default) == "boolean" then
				if type(v) ~= "boolean" then
					return field .. " must be a boolean"
				end
			elseif type(v) ~= "number" or v < 0 or v > 1 then
				return field .. " must be within 0..1"
			end
		end
	end
	if layer.hold ~= nil and type(layer.hold) ~= "boolean" then
		return "hold must be a boolean"
	end
	local fb = (layer :: any).flipbook
	if fb ~= nil then
		if
			not (
				type(fb) == "table"
				and FLIPBOOK_LAYOUTS[fb.layout]
				and FLIPBOOK_MODES[fb.mode]
				and type(fb.fps) == "number"
				and fb.fps >= 1
				and fb.fps <= 60
			)
		then
			return "flipbook needs layout Grid2x2|Grid4x4|Grid8x8, mode Loop|OneShot|PingPong and fps within 1..60"
		end
	end
	for _, field in { "yaw", "arcStart" } do
		local v = (layer :: any)[field]
		if v ~= nil and not (type(v) == "number" and math.abs(v) <= 360) then
			return field .. " must be degrees within -360..360"
		end
	end
	local l: any = layer
	for _, f in { { "attAngles", 180 }, { "attOffset", 6 } } do
		local v = l[f[1]]
		if v ~= nil then
			local ok = type(v) == "table" and #v == 3
			for _, c in (if ok then v else {}) do
				ok = ok and type(c) == "number" and math.abs(c) <= f[2]
			end
			if not ok then
				return f[1] .. " must be 3 numbers within +-" .. f[2]
			end
		end
	end
	if l.drag ~= nil and not (type(l.drag) == "number" and l.drag >= 0 and l.drag <= 20) then
		return "drag must be within 0..20"
	end
	if l.zOffset ~= nil and not (type(l.zOffset) == "number" and math.abs(l.zOffset) <= 5) then
		return "zOffset must be within -5..5"
	end
	local r = (layer :: any).shapeRadius
	if r ~= nil and not (type(r) == "number" and r > 0 and r <= 60) then
		return "shapeRadius must be within (0, 60] studs"
	end
	return nil
end

-- Pooled invisible part a shapeRadius layer's attachment sits on (host.ShapePart() / ReleaseShapePart override).
local shapePool: any = nil

local function borrowShapePart(fx: any): any
	if fx.ShapePart then
		return fx.ShapePart()
	end
	if shapePool == nil then
		shapePool = FxCore.newPool(function()
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Transparency = 1
			return p
		end, function(p)
			p.Parent = nil
		end, FxCore.EMITTERS_PER_EFFECT * 2)
	end
	local p = shapePool.borrow()
	if p then
		p.Parent = workspace.Terrain
	end
	return p
end

local function releaseShapePart(fx: any, p: any)
	if fx.ReleaseShapePart then
		fx.ReleaseShapePart(p)
	else
		shapePool.release(p)
	end
end

local function yawCf(fx: any, deg: number): CFrame
	return (fx.CFrameYaw or function(d: number)
		return CFrame.Angles(0, math.rad(d), 0)
	end)(deg)
end

-- Per-layer attachment offset (studs x k) and tilt (degrees about x, y, z): lanes that fire along different directions.
local function attLocal(fx: any, layer: any, k: number): CFrame?
	local a, o = layer.attAngles, layer.attOffset
	if a == nil and o == nil then
		return nil
	end
	return (fx.CFrameLocal or function(off: any, ang: any): CFrame
		local p = off or { 0, 0, 0 }
		local r = ang or { 0, 0, 0 }
		return CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
	end)(if o then { o[1] * k, o[2] * k, o[3] * k } else nil, a)
end

local function extraValue(spec: any, v: any): any
	return if spec.enum then (Enum :: any)[spec.enum][v] else v
end

-- Apply the extra levers to the pooled emitter (the real handle keeps it in .emitter; specs use the handle itself).
-- Returns the property names touched so release can restore the defaults.
local function applyExtras(h: any, layer: Layer): { string }
	local touched = {}
	local target = h.emitter or h
	for field, spec in EXTRAS do
		local v = (layer :: any)[field]
		if v ~= nil then
			target[spec.prop] = extraValue(spec, v)
			table.insert(touched, field)
		end
	end
	local fb = (layer :: any).flipbook
	if fb ~= nil then
		target.FlipbookLayout = (Enum :: any).ParticleFlipbookLayout[fb.layout]
		target.FlipbookMode = (Enum :: any).ParticleFlipbookMode[fb.mode]
		target.FlipbookFramerate = NumberRange.new(fb.fps)
		table.insert(touched, "flipbook")
	end
	return touched
end

local function resetExtras(h: any, touched: { string })
	local target = h.emitter or h
	for _, field in touched do
		local spec = EXTRAS[field]
		if spec == nil then -- flipbook back to the pooled default
			target.FlipbookLayout = (Enum :: any).ParticleFlipbookLayout.None
			target.FlipbookMode = (Enum :: any).ParticleFlipbookMode.Loop
			target.FlipbookFramerate = NumberRange.new(1)
			continue
		end
		target[spec.prop] = extraValue(spec, spec.default)
	end
end

-- host = FxLib in the game; specs substitute a fake. Needs Emitter, SetEmitter, Emit, ReleaseEmitter, Tier, Run, Limiter.
local host: any = nil
local budget = FxCore.newBudget(FxCore.EMITTER_LIVE_BUDGET)
local limiter = nil

function EmitterLayers.setHost(h: any)
	host = h
	limiter = h.Limiter(FxCore.EMITTER_PLAYS)
	budget.reset()
end

local function getHost(): any
	if host == nil then
		EmitterLayers.setHost(require(script.Parent.FxLib))
	end
	return host
end

function EmitterLayers.Budget()
	return budget
end

local function scaleKeys(x: any, k: number): any
	if type(x) == "number" then
		return x * k
	end
	local out = {}
	for i, key in x do
		out[i] = { key[1], key[2] * k }
	end
	return out
end

local function scaleRange(x: any, k: number): any -- speed: number | {min, max}
	if type(x) == "number" then
		return x * k
	end
	return { x[1] * k, x[2] * k }
end

local function layerProps(layer: Layer, rate: number, reduced: boolean, k: number): { [string]: any }
	local p: { [string]: any } = { Texture = layer.texture, Rate = rate }
	p.Color = layer.color
	p.Size = if layer.size ~= nil then scaleKeys(layer.size, k) else nil
	p.Transparency = FxCore.flashTransparency(reduced, layer, layer.transparency)
	p.Squash = layer.squash
	p.Lifetime = layer.lifetime
	p.Speed = if layer.speed ~= nil then scaleRange(layer.speed, k) else nil
	p.RotSpeed = layer.rotSpeed
	p.Rotation = layer.rotation
	p.SpreadAngle = layer.spread
	p.Acceleration = layer.accel
	p.Drag = layer.drag
	p.ZOffset = layer.zOffset
	p.Orientation = layer.orientation
	p.LightEmission = layer.lightEmission
	return p
end

-- Play a spec at world `cf` (emission goes along cf's up axis). `anchor` (a BasePart) re-parents every emitter's
-- attachment onto it at its origin, so lockedToPart layers ride a moving carrier. Returns the Fx handle (cancel()
-- releases everything at once) or nil when nothing could be played.
function EmitterLayers.Play(layers: { Layer }, cf: CFrame, reducedMotion: boolean, k: number?, anchor: any?): any
	if layers == nil or #layers == 0 then
		return nil
	end
	local fx = getHost()
	local tier = fx.Tier(reducedMotion)
	local scale = k or 1
	local states = {}
	local claimed = 0
	local duration = 0
	for i, layer in layers do
		if i > FxCore.EMITTERS_PER_EFFECT then
			break
		end
		local burst = FxCore.scaleCount(tier, reducedMotion, layer, layer.burst or 0)
		local rate = FxCore.scaleCount(tier, reducedMotion, layer, layer.rate or 0)
		if burst + rate > 0 then
			local est = FxCore.layerLive(layer, burst, rate)
			if claimed + est <= FxCore.LIVE_PER_EFFECT and budget.claim(est) then
				local h = fx.Emitter(cf, layerProps(layer, rate, reducedMotion, scale))
				if h == nil then
					budget.release(est)
				else
					claimed += est
					local touched = applyExtras(h, layer)
					local yaw = ((layer :: any).yaw or 0) + ((layer :: any).arcStart or 0)
					local lc = attLocal(fx, layer, scale)
					local rot: CFrame? = if lc ~= nil
						then (if yaw ~= 0 then lc * yawCf(fx, yaw) else lc)
						else (if yaw ~= 0 then yawCf(fx, yaw) else nil)
					local radius = (layer :: any).shapeRadius
					local shapePart: any = nil
					if anchor ~= nil and h.att ~= nil then
						h.att.Parent = anchor
						h.att.CFrame = rot or (fx.CFrameAt or CFrame.new)(Vector3.zero)
					elseif radius ~= nil and h.att ~= nil then
						shapePart = borrowShapePart(fx)
						if shapePart then
							local d = radius * 2 * scale
							shapePart.Size = (fx.SizeAt or Vector3.new)(d, 0.2, d)
							shapePart.CFrame = if rot ~= nil then cf * rot else cf
							h.att.Parent = shapePart
							h.att.CFrame = (fx.CFrameAt or CFrame.new)(Vector3.zero)
						end
					elseif rot ~= nil and h.att ~= nil then
						h.att.WorldCFrame = cf * rot
					end
					duration = math.max(duration, FxCore.layerEnd(layer))
					local tweens = {}
					for name, keys in layer.tween or {} do
						local sk = {}
						for j, key in keys do
							sk[j] = { t = key[1], v = key[2] }
						end
						tweens[name] = sk
					end
					table.insert(states, {
						h = h,
						layer = layer,
						burst = burst,
						rate = rate,
						fired = false,
						on = false,
						tweens = tweens,
						touched = touched,
						shapePart = shapePart,
					})
				end
			end
		end
	end
	if #states == 0 then
		return nil
	end

	local t = 0
	local function release()
		for _, s in states do
			resetExtras(s.h, s.touched)
			fx.ReleaseEmitter(s.h)
			if s.shapePart then
				releaseShapePart(fx, s.shapePart)
			end
		end
		table.clear(states)
		budget.release(claimed)
	end
	local handle = fx.Run(function(dt: number): boolean
		t += dt
		for _, s in states do
			local layer = s.layer
			if not s.fired and t >= (layer.at or 0) then
				s.fired = true
				if s.burst > 0 then
					fx.Emit(s.h, s.burst)
				end
			end
			local w = layer.window
			if w and s.rate > 0 then
				local inside = t >= w[1] and t < w[2]
				if inside ~= s.on then
					s.on = inside
					fx.SetEmitter(s.h, "Enabled", inside)
				end
			end
			for name, keys in s.tweens do
				local v = FxCore.sample(keys, t)
				if name == "Rate" then
					v = FxCore.scaleCount(tier, reducedMotion, layer, v)
				elseif name == "Speed" then
					v *= scale
				end
				fx.SetEmitter(s.h, name, v)
			end
		end
		return t >= duration
	end, release, limiter)
	if handle == nil then
		release() -- over the global/effect cap: hand everything straight back
		return nil
	end
	return handle
end

-- RarityEffects hook: fire the profile's `emitters` spec at the hit point (self-releasing; fire and forget).
function EmitterLayers.Impact(spec: { Layer }?, hit: Vector3, reducedMotion: boolean, k: number?)
	if spec then
		EmitterLayers.Play(spec, CFrame.new(hit), reducedMotion, k)
	end
end

return EmitterLayers
