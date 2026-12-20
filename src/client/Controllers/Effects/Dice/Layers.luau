--!strict
-- Layer builders for the unified dice effects (stage P). One layer = plain data with a `kind`:
--   emitter  ParticleEmitter layer, fields exactly as EmitterLayers (seconds); pooled by FxLib's emitter pool
--   mesh     neon FxMeshes part (camera-facing star/flash/ring); size {{ms, studs}} authored for a 4-stud die
--   beam     pooled Beam between ctx.from and ctx.to parts; width {{ms, studs}}; curve = CurveSize0/1 (studs, a bent arc);
--            jag = studs of per-frame CurveSize jitter on `segments` (default 8) = a lightning bolt, forks = 0..2 extra
--            jittered beams on the same ends (each fork borrows one more pooled Beam)
--   trail    pooled Trail on ctx.part; width / lifetime constants
--   text     one floating label; format(ctx) builds the string from server values, nil = nothing
--   status   mark anchored above ctx.enemy (offset in studs, offsetX sideways along the camera right); lives
--            ctx.statusMs, not a fixed dur. Mesh mode: mesh + size (camera-facing). Emitter mode: `emitters` = emitter
--            layers (rate layers without a window get {0, life}) riding a pooled carrier re-anchored on the enemy every frame
--   highlight  Highlight hit-flash on ctx.enemy: fill/outline colour + transparency keys {{ms, v}}; pooled and shared
--              per enemy, at most MAX_HIGHLIGHTS at once (A6: engine cap 255, first one costs most)
-- A mesh layer with flat = true lies on the ground (ctx.groundCf, else ctx.cf) instead of facing the camera.
-- hold = true (emitter, mesh, beam or highlight layer): the layer stays up until the runtime is cancelled (a `pre`
-- marker), at most the safety stop: layer.holdS, else ctx.holdS (Dice.Play passes profile.holdS), else HOLD_S (10 s);
-- never over HOLD_MAX_S (35 s). An emitter hold layer needs a rate window (extended), a mesh hold layer keeps its last
-- size/transparency key, beam/highlight keep their last width/transparency key. `dur` stays required (key times).
-- Per-phase caps (Loop.validate and Loop.run agree): <= MAX_EMITTERS emitter entries, <= MAX_SIMPLE other entries.
-- A status layer's emitters, and a travel's emitters, are their own effect: the same MAX_EMITTERS cap applies to each.
-- A profile's `travel` (not a layer) is a projectile description, see Layers.validateTravel / buildTravel.
-- Common fields: low = "halve" | "skip" (Low tier / reduced motion), spark (dropped when reduced), flash
-- (transparency >= 0.4 when reduced). Built-in particle textures only (FxCore.EMITTER_TEXTURES); Beam/Trail
-- are untextured ribbons. Everything borrowed here returns to its pool through the runtime's release().
-- The headless runner cannot run mesh/beam/trail/text: those need a Studio playtest.

local FxCore = require(script.Parent.Parent.FxCore)
local FxMeshes = require(script.Parent.Parent.FxMeshes)
local EmitterLayers = require(script.Parent.Parent.EmitterLayers)
local IdleRegistry = require(script.Parent.IdleRegistry)

local HOLD_S = EmitterLayers.HOLD_S
local HOLD_MAX_S = EmitterLayers.HOLD_MAX_S

export type Layer = { [string]: any }
export type Runtime = { step: (ms: number) -> boolean, release: () -> () }

local Layers = {}

Layers.HOLD_MAX_S = HOLD_MAX_S
Layers.MAX_EMITTERS = FxCore.EMITTERS_PER_EFFECT -- emitter entries per phase
Layers.EDGE = 4 -- sizes are authored for the 4-stud die (CONVENTIONS C-1); k = dieSize / EDGE
Layers.STEADY_GLOW_MULT = 2 -- steady idle glow: biggest size in die edges (pool layers have their own cap)
Layers.STEADY_DECAL_MULT = 3 -- steady idle ring / core / seal
Layers.STEADY_GLOW_OPACITY = 0.45 -- steady idle glow: highest opacity (many additive glows overlap on a board)
Layers.KINDS = table.freeze({
	emitter = true,
	mesh = true,
	beam = true,
	trail = true,
	text = true,
	status = true,
	highlight = true,
	decal = true, -- decal / light / badge / screen: LayerFx (schema-2 profiles, DiceVfxLogic.toPhase)
	light = true,
	badge = true,
	label = true, -- schema-2 "text" kind (the old "text" kind is the host damage-number label)
	screen = true,
})
Layers.MAX_SIMPLE = 6 -- mesh + beam + trail + text + status + highlight entries per phase
Layers.MAX_HIGHLIGHTS = 16 -- simultaneous pooled Highlights (engine cap is 255; keep far below, they cost GPU)
local STATUS_MIN_MS, STATUS_MAX_MS = 150, HOLD_MAX_S * 1000 -- ctx.statusMs bounds (a slow can outlast an ordinary layer)

-- host = FxLib in the game (Part, Release, Beam, ReleaseBeam, Trail, ReleaseTrail, FaceCamera, Tier, Run,
-- optional Text); specs substitute a fake.
local host: any = nil

function Layers.setHost(h: any)
	host = h
	EmitterLayers.setHost(h)
end

local function getHost(): any
	if host == nil then
		Layers.setHost(require(script.Parent.Parent.FxLib)) -- lazy: FxLib needs Instances
	end
	return host
end

function Layers.Host(): any
	return getHost()
end

local function validKeys(x: any): boolean
	if type(x) == "number" then
		return x > 0
	end
	if type(x) ~= "table" or #x == 0 then
		return false
	end
	for _, key in x do
		if type(key) ~= "table" or type(key[1]) ~= "number" or type(key[2]) ~= "number" then
			return false
		end
	end
	return true
end

local function statusLife(layer: Layer, ctx: any): number
	local ms = if ctx and type(ctx.statusMs) == "number" then ctx.statusMs else layer.dur or 1000
	return math.clamp(ms, STATUS_MIN_MS, STATUS_MAX_MS)
end

-- Safety stop of a hold layer in seconds: layer.holdS, else ctx.holdS, else HOLD_S; clamped to HOLD_MAX_S.
local function holdSeconds(layer: Layer, ctx: any?): number
	if ctx and ctx.persist then
		return math.huge -- persistent idle: lives until the caller cancels (IdleRegistry), no safety stop and no restart
	end
	local s = layer.holdS or (ctx and ctx.holdS) or HOLD_S
	return math.clamp(if type(s) == "number" then s else HOLD_S, 0.1, HOLD_MAX_S)
end

-- Value of {{t, v}} keys (numbers or Color3) at normalised t; a plain value is returned as is.
local function atKey(keys: any, t: number, pick: string?): any
	if type(keys) ~= "table" or #keys == 0 then
		return keys
	end
	local best = keys[1][2]
	if pick == "max" then
		for _, key in keys do
			best = math.max(best, key[2])
		end
		return best
	end
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if t <= b[1] then
			local span = b[1] - a[1]
			local f = if span > 0 then math.clamp((t - a[1]) / span, 0, 1) else 1
			return if typeof(a[2]) == "Color3" then a[2]:Lerp(b[2], f) else a[2] + (b[2] - a[2]) * f
		end
		best = b[2]
	end
	return best
end

-- The persistent form of a decal-type idle layer (ground ring, rune plate, seal, pool, halo, pip glow): ONE particle with a long
-- Lifetime and constant size / colour / opacity (fade in at the start, fade out at the end so the periodic re-emit in EmitterLayers
-- is invisible), spinning in place by rotSpeed. Never a stream of copies.
function Layers.steadyOf(layer: Layer): Layer
	local c = table.clone(layer)
	local f = IdleRegistry.STEADY_FADE
	local alpha = atKey(layer.transparency, 0.5)
	alpha = if type(alpha) == "number" then alpha else 0
	local size = atKey(layer.size, 0.5, "max")
	if type(size) == "number" and not layer.pool then
		-- additive footprint cap (screen flashes): a steady decal never outgrows 2x (glow) / 3x (ring, core) the die, many overlap
		size = math.min(
			size,
			Layers.EDGE * (if layer.role == "GLOW" then Layers.STEADY_GLOW_MULT else Layers.STEADY_DECAL_MULT)
		)
		if layer.role == "GLOW" then
			alpha = math.max(alpha, 1 - Layers.STEADY_GLOW_OPACITY) -- transparency
		end
	end
	c.size = { { 0, if type(size) == "number" then size else 1 }, { 1, if type(size) == "number" then size else 1 } }
	c.transparency = { { 0, 1 }, { f, alpha }, { 1 - f, alpha }, { 1, 1 } }
	c.squash = atKey(layer.squash, 0.5)
	local col = atKey(layer.color, 0.5)
	c.color = if typeof(col) == "Color3" then { { 0, col }, { 1, col } } else layer.color
	c.lifetime = IdleRegistry.STEADY_LIFE_S
	c.burst, c.rate, c.window, c.tween, c.drag = 1, nil, nil, nil, nil
	c.speed = if layer.orientation == "VelocityPerpendicular" or layer.orientation == "VelocityParallel"
		then 0.01
		else 0
	c.steady = { life = IdleRegistry.STEADY_LIFE_S, period = IdleRegistry.STEADY_PERIOD_S }
	c.lockedToPart = true -- rides its anchor (the die) whenever there is one
	return c
end

-- A hold emitter layer's window runs to its safety stop (cancel ends it earlier); any other layer is returned as is.
-- ctx.persist (the idle beat of a board / lobby die): rate layers run until cancelled, decal-type layers become one steady particle.
function Layers.expand(layer: Layer, ctx: any?): Layer
	if ctx and ctx.persist and layer.kind == "emitter" and (layer.rate or 0) > 0 then
		if IdleRegistry.isSteady(layer) then
			local steady = Layers.steadyOf(layer)
			if layer.pool and ctx.rarity then -- ground light pool: authored at lobby size, scaled down on the board (O-032)
				local dieSize = ctx.dieSize or Layers.EDGE
				local top = atKey(steady.size, 0.5, "max")
				local f =
					IdleRegistry.poolScale((top :: number) * dieSize / Layers.EDGE, ctx.rarity, ctx.context, dieSize)
				if f < 1 then
					for _, key in steady.size :: any do
						key[2] *= f
					end
				end
			end
			return steady
		end
		local copy = table.clone(layer)
		copy.window = { if layer.window then layer.window[1] else 0, math.huge }
		copy.lockedToPart = true
		return copy
	end
	if layer.kind == "emitter" and layer.hold and layer.window then
		local copy = table.clone(layer)
		copy.window = { layer.window[1], holdSeconds(layer, ctx) }
		return copy
	end
	return layer
end

-- Milliseconds from the layer's fire time until everything it spawned is gone (ctx sizes a status layer).
function Layers.duration(layer: Layer, ctx: any?): number
	if layer.kind == "status" then
		return statusLife(layer, ctx)
	end
	if layer.kind == "emitter" then
		local copy = table.clone(Layers.expand(layer, ctx))
		copy.at = nil
		return FxCore.layerEnd(copy) * 1000
	end
	if layer.hold then
		return holdSeconds(layer, ctx) * 1000
	end
	return layer.dur or 0
end

-- Like duration but WITHOUT the hold stretch: the authored span a profile spec may bound (a hold layer counts its
-- own window end / dur, not the 10-35 s safety stop), so specs need no loosened limits for hold layers.
function Layers.authoredDuration(layer: Layer, ctx: any?): number
	if layer.kind == "emitter" then
		local copy = table.clone(layer)
		copy.at = nil
		return FxCore.layerEnd(copy) * 1000
	end
	if layer.kind == "status" then
		return statusLife(layer, ctx)
	end
	return layer.dur or 0
end

local function validBeamExtras(layer: Layer): string?
	local c, j, f, n = layer.curve, layer.jag, layer.forks, layer.segments
	if c ~= nil and not (type(c) == "number" and math.abs(c) <= 20) then
		return "curve must be studs within -20..20"
	end
	if j ~= nil and not (type(j) == "number" and j > 0 and j <= 5) then
		return "jag must be within (0, 5] studs"
	end
	if f ~= nil and not (type(f) == "number" and f >= 0 and f <= 2 and f % 1 == 0) then
		return "forks must be 0, 1 or 2"
	end
	if n ~= nil and not (type(n) == "number" and n >= 1 and n <= 20 and n % 1 == 0) then
		return "segments must be an integer within 1..20"
	end
	return nil
end

local function validStatusEmitters(list: any): string?
	if type(list) ~= "table" or #list == 0 or #list > Layers.MAX_EMITTERS then
		return "emitters needs 1.." .. Layers.MAX_EMITTERS .. " emitter layers"
	end
	for i, layer in list do
		local probe = table.clone(layer)
		probe.window = probe.window or { 0, 1 }
		local err = if layer.kind == "emitter" then Layers.validate(probe) else "kind must be emitter"
		if err then
			return ("emitters[%d]: %s"):format(i, err)
		end
		if (layer.rate or 0) <= 0 and (layer.burst or 0) <= 0 then
			return ("emitters[%d]: needs a rate or a burst"):format(i)
		end
	end
	return nil
end

local HOLDABLE = { emitter = true, mesh = true, beam = true, highlight = true }

-- Authoring check: error string or nil.
function Layers.validate(layer: Layer): string?
	local kind = layer.kind
	if not Layers.KINDS[kind] then
		return "unknown kind " .. tostring(kind)
	end
	if layer.holdS ~= nil then
		local v = layer.holdS
		if not (type(v) == "number" and v > 0 and v <= HOLD_MAX_S and layer.hold == true) then
			return "holdS needs hold = true and a value within (0, " .. HOLD_MAX_S .. "] seconds"
		end
	end
	if kind == "emitter" then
		return FxCore.validateLayer(layer) or EmitterLayers.validateExtras(layer)
	end
	if layer.hold ~= nil and (type(layer.hold) ~= "boolean" or not HOLDABLE[kind]) then
		return "hold is for emitter, mesh, beam and highlight layers"
	end
	if kind == "text" then
		if type(layer.format) ~= "function" then
			return "text layer needs format(ctx)"
		end
	elseif kind == "status" then
		if type(layer.offset) ~= "number" or (layer.offsetX ~= nil and type(layer.offsetX) ~= "number") then
			return "status needs a numeric offset (studs); offsetX must be a number"
		end
		if layer.emitters ~= nil then
			return validStatusEmitters(layer.emitters)
		end
		if FxMeshes[layer.mesh] == nil then
			return "unknown mesh " .. tostring(layer.mesh)
		end
		if type(layer.size) ~= "number" or layer.size <= 0 then
			return "status needs size and offset (studs)"
		end
		return nil
	elseif not (type(layer.dur) == "number" and layer.dur > 0 and layer.dur <= FxCore.MAX_LIFETIME * 1000) then
		return "dur must be in (0, " .. FxCore.MAX_LIFETIME * 1000 .. "] ms"
	end
	if kind == "mesh" then
		if FxMeshes[layer.mesh] == nil then
			return "unknown mesh " .. tostring(layer.mesh)
		end
		if not validKeys(layer.size) then
			return "mesh needs size keys"
		end
		if layer.flat ~= nil and type(layer.flat) ~= "boolean" then
			return "flat must be a boolean"
		end
	elseif kind == "beam" or kind == "trail" then
		if not validKeys(layer.width) then
			return kind .. " needs width"
		end
		if kind == "beam" then
			return validBeamExtras(layer)
		end
	elseif kind == "decal" or kind == "light" or kind == "badge" or kind == "label" or kind == "screen" then
		local keys = { decal = "size", light = "brightness", badge = "size", label = "size", screen = "tint" }
		if layer.color == nil or not validKeys(layer[keys[kind]]) then
			return kind .. " needs color and " .. keys[kind] .. " keys"
		end
	elseif kind == "highlight" then
		if layer.color == nil then
			return "highlight needs a fill color"
		end
		for _, name in { "fill", "outline" } do
			if layer[name] ~= nil and not validKeys(layer[name]) then
				return "highlight " .. name .. " needs transparency keys {{ms, v}}"
			end
		end
	end
	return nil
end

-- Layer is allowed on this tier / motion setting (same policy as emitters: FxCore.scaleCount).
function Layers.allowed(tier: any, reduced: boolean, layer: Layer): boolean
	return FxCore.scaleCount(tier, reduced, layer, 1) > 0
end

local borrowCarrier: (any, any) -> any
local borrowBall: (any, any) -> any
local releaseCarrier: (any, any) -> ()

local function keysMs(x: any, k: number): { FxCore.Key }
	if type(x) == "number" then
		return { { t = 0, v = x * k } }
	end
	local out = {}
	for i, key in x do
		out[i] = { t = key[1], v = key[2] * k }
	end
	return out
end

local function cframeAt(h: any, pos: Vector3): CFrame
	return (h.CFrameAt or CFrame.new)(pos) -- specs supply h.CFrameAt: the headless runner has no CFrame
end

local function defaultOffset(cf: CFrame, x: number): CFrame
	return cf * CFrame.new(x, 0, 0) -- specs supply h.CFrameOffset: the headless runner has no CFrame
end

local function anyDef(defs: { any }?, flag: string): boolean
	for _, def in defs or {} do
		if def[flag] then
			return true
		end
	end
	return false
end

local function buildMesh(layer: Layer, ctx: any, k: number, reduced: boolean): Runtime?
	local h = getHost()
	local base: Vector3 = FxMeshes[layer.mesh].Size
	local size = keysMs(layer.size, k)
	local tr =
		keysMs(FxCore.flashTransparency(reduced, layer, layer.transparency or { { 0, 0.1 }, { layer.dur, 1 } }), 1)
	local part = h.Part(layer.mesh, {
		Parent = ctx.parent,
		Color = layer.color,
		Material = Enum.Material.Neon,
		Transparency = 1,
		CFrame = if layer.flat then ctx.groundCf or ctx.cf else h.FaceCamera(ctx.cf, if reduced then 0 else layer.roll),
	})
	if part == nil then
		return nil
	end
	local holdEnd = if layer.hold then holdSeconds(layer, ctx) * 1000 else layer.dur
	local follow, lastAt = ctx.follow, nil
	return {
		step = function(ms: number): boolean
			part.Size = base * FxCore.sample(size, ms)
			part.Transparency = FxCore.sample(tr, ms)
			local cf = if follow then follow() else nil -- a die that moves (dragged, lobby follower) carries its mesh layers
			if cf and cf ~= lastAt then
				lastAt = cf
				part.CFrame = if layer.flat then cf else h.FaceCamera(cf, if reduced then 0 else layer.roll)
			end
			return ms >= holdEnd
		end,
		release = function()
			h.Release(part)
		end,
	}
end

-- Highlight hit-flash ------------------------------------------------------------------------------------------
-- One pooled Highlight per enemy: a second flash on the same enemy reuses it (newest owns the tween), so property
-- changes replace create/destroy (A6). host.Highlight / host.ReleaseHighlight override the default Instance pool.
local highlightPool: any = nil
local activeHighlights: { [any]: { hl: any, refs: number, owner: any } } = {}
local activeCount = 0

local function borrowHighlight(h: any): any
	if h.Highlight then
		return h.Highlight()
	end
	if highlightPool == nil then
		highlightPool = FxCore.newPool(function()
			local hl = Instance.new("Highlight")
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Enabled = false
			return hl
		end, function(hl)
			hl.Enabled = false
			hl.Adornee = nil
			hl.Parent = nil
		end, Layers.MAX_HIGHLIGHTS)
	end
	return highlightPool.borrow()
end

local function returnHighlight(h: any, hl: any)
	if h.ReleaseHighlight then
		h.ReleaseHighlight(hl)
	else
		highlightPool.release(hl)
	end
end

function Layers.activeHighlights(): number
	return activeCount
end

local function buildHighlight(layer: Layer, ctx: any, reduced: boolean): Runtime?
	local h = getHost()
	local enemy = ctx.enemy
	if enemy == nil or (activeCount >= Layers.MAX_HIGHLIGHTS and activeHighlights[enemy] == nil) then
		return nil
	end
	local rec = activeHighlights[enemy]
	if rec == nil then
		local hl = borrowHighlight(h)
		if hl == nil then
			return nil
		end
		hl.Adornee = enemy
		hl.Parent = ctx.parent
		hl.Enabled = true
		rec = { hl = hl, refs = 0, owner = false }
		activeHighlights[enemy] = rec
		activeCount += 1
	end
	local mine = rec
	mine.refs += 1
	local token = {}
	mine.owner = token
	local fill = keysMs(FxCore.flashTransparency(reduced, layer, layer.fill or { { 0, 0.35 }, { layer.dur, 1 } }), 1)
	local outline = keysMs(layer.outline or { { 0, 0.2 }, { layer.dur, 1 } }, 1)
	mine.hl.FillColor = layer.color
	mine.hl.OutlineColor = layer.outlineColor or layer.color
	local holdEnd = if layer.hold then holdSeconds(layer, ctx) * 1000 else layer.dur
	return {
		step = function(ms: number): boolean
			if enemy.Parent == nil then
				return true
			end
			if mine.owner == token then -- a newer flash on this enemy drives the shared Highlight
				mine.hl.FillTransparency = FxCore.sample(fill, ms)
				mine.hl.OutlineTransparency = FxCore.sample(outline, ms)
			end
			return ms >= holdEnd
		end,
		release = function()
			mine.refs -= 1
			if mine.refs <= 0 and activeHighlights[enemy] == mine then
				activeHighlights[enemy] = nil
				activeCount -= 1
				returnHighlight(h, mine.hl)
			end
		end,
	}
end

-- Status mark above an enemy: follows ctx.enemy until ctx.statusMs is over or the enemy is gone. Mesh mode shows a
-- camera-facing neon mesh; emitter mode (layer.emitters) rides a pooled carrier re-anchored on the enemy each frame.
-- offsetX shifts it sideways along the camera's right (stacked marks).
local function buildStatus(layer: Layer, ctx: any, k: number, reduced: boolean): Runtime?
	local h = getHost()
	local life = statusLife(layer, ctx)
	local enemy = ctx.enemy
	local upright = anyDef(layer.emitters, "upright") -- flat rings keep a world-up carrier
	local function anchorAt(): any
		local at = (if enemy then enemy.Position else ctx.cf.Position) + Vector3.new(0, layer.offset, 0)
		local cf = if upright then cframeAt(h, at) else h.FaceCamera(cframeAt(h, at), if reduced then 0 else layer.roll)
		local x = layer.offsetX or 0
		return if x ~= 0 then (h.CFrameOffset or defaultOffset)(cf, x) else cf
	end
	if layer.emitters then
		local carrier = borrowCarrier(h, ctx.parent)
		if carrier == nil then
			return nil
		end
		carrier.CFrame = anchorAt()
		local list = {}
		for _, def in layer.emitters do
			local copy = table.clone(def)
			if (copy.rate or 0) > 0 then
				copy.window = copy.window or { 0, life / 1000 }
			end
			table.insert(list, copy)
		end
		local fx = EmitterLayers.Play(list, carrier.CFrame, reduced, k, carrier)
		if fx == nil then
			releaseCarrier(h, carrier)
			return nil
		end
		return {
			step = function(ms: number): boolean
				if enemy ~= nil and enemy.Parent == nil then
					return true
				end
				carrier.CFrame = anchorAt()
				return ms >= life
			end,
			release = function()
				fx.cancel()
				releaseCarrier(h, carrier)
			end,
		}
	end
	local base: Vector3 = FxMeshes[layer.mesh].Size
	local size = keysMs({ { 0, layer.size * 0.25 }, { 120, layer.size }, { life, layer.size } }, k)
	local tr = keysMs(FxCore.flashTransparency(reduced, layer, { { 0, 0.1 }, { life - 150, 0.1 }, { life, 1 } }), 1)
	local part = h.Part(layer.mesh, {
		Parent = ctx.parent,
		Color = layer.color,
		Material = Enum.Material.Neon,
		Transparency = 1,
	})
	if part == nil then
		return nil
	end
	return {
		step = function(ms: number): boolean
			if enemy ~= nil and enemy.Parent == nil then
				return true
			end
			part.CFrame = anchorAt()
			part.Size = base * FxCore.sample(size, ms)
			part.Transparency = FxCore.sample(tr, ms)
			return ms >= life
		end,
		release = function()
			h.Release(part)
		end,
	}
end

-- Beam: straight ribbon, or bent (curve), or a jittering lightning bolt (jag) with up to 2 forks (extra beams on the
-- same ends). Every borrowed beam goes back through release(); hold keeps it to the layer's safety stop.
local JAG_HZ = 20 -- jitter re-rolls per second
local BEAM_EMISSION, BEAM_MIN_TRANSPARENCY = 0.3, 0.2 -- caps so beams keep their profile colour

local function buildBeam(layer: Layer, ctx: any, k: number, reduced: boolean): Runtime?
	if ctx.from == nil or ctx.to == nil then
		return nil
	end
	local h = getHost()
	-- A Vector3 end (preview / capture rigs) rides a pooled carrier part: Fx.Beam parents its attachments to Instances.
	local carriers = {}
	local function anchor(p: any): any
		local ty = typeof(p) -- "vector" = the headless runner's native vector
		if ty ~= "Vector3" and ty ~= "vector" then
			return p
		end
		local c = borrowCarrier(h, ctx.parent)
		if c then
			c.CFrame = cframeAt(h, p)
			table.insert(carriers, c)
		end
		return c
	end
	local from, to = anchor(ctx.from), anchor(ctx.to)
	local function freeCarriers()
		for _, c in carriers do
			releaseCarrier(h, c)
		end
	end
	if from == nil or to == nil then
		freeCarriers()
		return nil
	end
	local width = keysMs(layer.width, k)
	local jag = if layer.jag and not reduced then layer.jag * k else 0 -- reduced motion: no flicker
	local curve = (layer.curve or 0) * k
	local handles = {}
	for _ = 0, (if jag > 0 then layer.forks or 0 else 0) do
		local handle = h.Beam(from, to, {
			Color = layer.color,
			Width0 = FxCore.sample(width, 0),
			-- Additive overlap of stacked beams whites out: cap emission (Fx.Beam's 0.8 default) and keep a little see-through.
			LightEmission = math.min(layer.lightEmission or BEAM_EMISSION, BEAM_EMISSION),
			Transparency = math.max(layer.transparency or 0, if reduced then 0.4 else BEAM_MIN_TRANSPARENCY),
			Segments = if jag > 0 then layer.segments or 8 else layer.segments,
			CurveSize0 = curve,
			CurveSize1 = curve,
		})
		if handle == nil then
			break -- pool cap: keep what we have (the main beam is index 0)
		end
		table.insert(handles, handle)
	end
	if #handles == 0 then
		freeCarriers()
		return nil
	end
	local holdEnd = if layer.hold then holdSeconds(layer, ctx) * 1000 else layer.dur
	local nextJag = 0
	return {
		step = function(ms: number): boolean
			local w = FxCore.sample(width, ms)
			for _, handle in handles do
				handle.beam.Width0 = w
				handle.beam.Width1 = w
			end
			if jag > 0 and ms >= nextJag then
				nextJag = ms + 1000 / JAG_HZ
				for _, handle in handles do
					handle.beam.CurveSize0 = curve + (math.random() * 2 - 1) * jag
					handle.beam.CurveSize1 = curve + (math.random() * 2 - 1) * jag
				end
			end
			return ms >= holdEnd
		end,
		release = function()
			for _, handle in handles do
				h.ReleaseBeam(handle)
			end
			freeCarriers()
		end,
	}
end

local function buildTrail(layer: Layer, ctx: any, k: number, reduced: boolean): Runtime?
	if ctx.part == nil then
		return nil
	end
	local h = getHost()
	local handle = h.Trail(ctx.part, {
		Color = layer.color,
		Width = FxCore.sample(keysMs(layer.width, k), 0),
		Lifetime = layer.lifetime,
		LightEmission = layer.lightEmission,
		Transparency = if reduced then math.max(layer.transparency or 0, 0.4) else layer.transparency,
	})
	if handle == nil then
		return nil
	end
	return {
		step = function(ms: number): boolean
			return ms >= layer.dur
		end,
		release = function()
			h.ReleaseTrail(handle)
		end,
	}
end

-- Text holds nothing pooled: the host label owns its own lifetime.
local function buildText(layer: Layer, ctx: any): Runtime?
	local h = getHost()
	local s = layer.format(ctx) -- server values only: ctx carries them, the layer never invents numbers
	if s ~= nil and h.Text ~= nil then
		h.Text(s, layer.color, ctx.cf, layer.dur or 300)
	end
	return nil
end

-- Build one non-emitter layer. nil = nothing to run (cap hit, missing endpoints, no text). Emitter layers go
-- through EmitterLayers.Play from Loop.
function Layers.build(layer: Layer, ctx: any, k: number, reduced: boolean): Runtime?
	local kind = layer.kind
	if kind == "mesh" then
		return buildMesh(layer, ctx, k, reduced)
	elseif kind == "beam" then
		return buildBeam(layer, ctx, k, reduced)
	elseif kind == "trail" then
		return buildTrail(layer, ctx, k, reduced)
	elseif kind == "text" then
		return buildText(layer, ctx)
	elseif kind == "status" then
		return buildStatus(layer, ctx, k, reduced)
	elseif kind == "highlight" then
		return buildHighlight(layer, ctx, reduced)
	elseif kind == "decal" or kind == "light" or kind == "badge" or kind == "label" or kind == "screen" then
		return (require(script.Parent.LayerFx) :: any)[kind](layer, ctx, k, reduced)
	end
	return nil
end

-- Projectile description: { speed (studs/s, used only when ctx.flight is absent), emitters = {emitter layer}?,
-- core = Part?, glow = Part?, trail = Trail?, spin = rad/s?, fadeIn = start transparency, ramped out over the first
-- quarter of the flight? }
-- emitters: emitter layers (rate layers without a window: the flight is their window; lockedToPart = true for a glow)
-- riding a pooled invisible anchored carrier part, so no neon mesh is needed (R-044). core = the neon FxMeshes
-- fallback: used when `emitters` is absent or none of it could play. At least one of the two is required.
-- Part = { color, size (studs for a 4-stud die), mesh = "Fx_Orb"?, transparency? }; Trail = { color, width,
-- lifetime, lightEmission?, transparency? }. glow and trail take the usual low = "skip" / spark policy.
function Layers.validateTravel(t: any): string?
	if type(t) ~= "table" or type(t.speed) ~= "number" or t.speed <= 0 then
		return "travel needs speed (studs/s)"
	end
	if t.emitters ~= nil then
		if type(t.emitters) ~= "table" or #t.emitters == 0 or #t.emitters > FxCore.EMITTERS_PER_EFFECT then
			return "emitters needs 1.." .. FxCore.EMITTERS_PER_EFFECT .. " emitter layers"
		end
		for i, layer in t.emitters do
			local probe = table.clone(layer)
			probe.window = probe.window or { 0, 1 }
			local err = Layers.validate(probe)
			if err or layer.kind ~= "emitter" then
				return ("emitters[%d]: %s"):format(i, err or "kind must be emitter")
			end
			if (layer.rate or 0) <= 0 and (layer.burst or 0) <= 0 then
				return ("emitters[%d]: needs a rate or a burst"):format(i)
			end
		end
	end
	for _, name in { "core", "glow" } do
		local p = t[name]
		if p ~= nil or (name == "core" and t.emitters == nil) then
			if type(p) ~= "table" or p.color == nil or type(p.size) ~= "number" or p.size <= 0 then
				return name .. " needs color and size"
			end
			if FxMeshes[p.mesh or "Fx_Orb"] == nil then
				return name .. ": unknown mesh " .. tostring(p.mesh)
			end
		end
	end
	local tr = t.trail
	if tr ~= nil then
		local ok = tr.color ~= nil and type(tr.width) == "number" and tr.width > 0
		ok = ok and type(tr.lifetime) == "number" and tr.lifetime > 0 and tr.lifetime <= FxCore.MAX_LIFETIME
		if not ok then
			return "trail needs color, width and lifetime in (0, " .. FxCore.MAX_LIFETIME .. "]"
		end
	end
	if t.spin ~= nil and type(t.spin) ~= "number" then
		return "spin must be a number"
	end
	if t.fadeIn ~= nil and not (type(t.fadeIn) == "number" and t.fadeIn >= 0 and t.fadeIn <= 1) then
		return "fadeIn must be within 0..1"
	end
	return nil
end

local ballPool: any = nil

function borrowBall(h: any, parent: any): any
	if h.Ball then
		return h.Ball(parent)
	end
	if ballPool == nil then
		ballPool = FxCore.newPool(function()
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			p.Material = Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			return p
		end, function(p)
			p.Parent = nil
		end, 8)
	end
	local p = ballPool.borrow()
	if p then
		p.Parent = parent
	end
	return p
end

-- Invisible anchored part the travel emitters ride (pooled). host.Carrier(parent) / host.ReleaseCarrier override.
local carrierPool: any = nil

function borrowCarrier(h: any, parent: any): any
	if h.Carrier then
		return h.Carrier(parent)
	end
	if carrierPool == nil then
		carrierPool = FxCore.newPool(function()
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Transparency = 1
			p.Size = Vector3.new(0.2, 0.2, 0.2)
			return p
		end, function(p)
			p.Parent = nil
		end, 30) -- simultaneous shots from two 15-cell boards share this carrier pool
	end
	local p = carrierPool.borrow()
	if p then
		p.Parent = parent
	end
	return p
end

function releaseCarrier(h: any, p: any)
	if h.ReleaseCarrier then
		h.ReleaseCarrier(p)
	else
		carrierPool.release(p)
	end
end

-- One projectile size rule for every die: the travel's head (largest size key of its non-spark emitters, else its
-- core / glow) is pulled into TRAVEL_BAND x TRAVEL_HEAD studs (at k = 1), so authored per-die variation stays mild.
Layers.TRAVEL_HEAD = 1.2
Layers.TRAVEL_BAND = { 0.8, 1.2 }

function Layers.travelHead(t: any): number
	local head = 0
	for _, e in t.emitters or {} do
		local s = e.size
		if not e.spark and s ~= nil then
			if type(s) == "number" then
				head = math.max(head, s)
			else
				for _, key in s do
					head = math.max(head, key[2])
				end
			end
		end
	end
	if head == 0 then
		head = math.max(t.core and t.core.size or 0, t.glow and t.glow.size or 0)
	end
	return head
end

function Layers.travelScale(t: any): number
	local ratio = Layers.travelHead(t) / Layers.TRAVEL_HEAD
	if ratio <= 0 then
		return 1
	end
	return math.clamp(ratio, Layers.TRAVEL_BAND[1], Layers.TRAVEL_BAND[2]) / ratio
end

-- Fly one shot from ctx.from to ctx.to (Vector3) over ctx.flight seconds (the server's Flight stamp; else
-- distance / speed). Parts and trail are pooled and returned by release(). nil = nothing borrowed.
function Layers.buildTravel(t: any, ctx: any, k: number, reduced: boolean, tier: any): Runtime?
	local k0 = k
	k *= Layers.travelScale(t)
	local from: Vector3, to: Vector3 = ctx.from, ctx.to
	if from == nil or to == nil then
		return nil
	end
	local h = getHost()
	local seconds = if type(ctx.flight) == "number" and ctx.flight > 0
		then ctx.flight
		else (to - from).Magnitude / t.speed
	local flightMs = math.max(1, seconds * 1000)
	local aim = anyDef(t.emitters, "aim") and (to - from).Magnitude > 0.01
	local aimCf = if aim then (h.CFrameLookAt or CFrame.lookAt)(from, to) else nil
	local ballCore: any = nil -- a matte Orb core is a smooth Ball part: the Orb mesh is a faceted icosphere
	local function make(def: any): any
		if def.neon == false and def.mesh == "FxShared_Orb" then
			ballCore = borrowBall(h, ctx.parent)
			if ballCore then
				ballCore.Color = def.color
				ballCore.Transparency = def.transparency or 0
				ballCore.Size = Vector3.new(1, 1, 1) * (def.size * k0)
				return ballCore
			end
		end
		local part = h.Part(def.mesh or "Fx_Orb", {
			Parent = ctx.parent,
			Color = def.color,
			Material = if def.neon == false then Enum.Material.SmoothPlastic else Enum.Material.Neon,
			Transparency = def.transparency or 0,
		})
		if part then
			part.Size = Vector3.new(1, 1, 1) * (def.size * (if def.neon == false then k0 else k)) -- a matte schema-2 core keeps its authored size
		end
		return part
	end
	-- emitter mode: carrier + emitter layers (window = the flight); falls back to the neon core when nothing played
	local carrier: any, emitterFx: any = nil, nil
	if t.emitters then
		carrier = borrowCarrier(h, ctx.parent)
		if carrier then
			carrier.CFrame = aimCf or cframeAt(h, from)
			local list = {}
			for _, def in t.emitters do
				local copy = table.clone(def)
				if (copy.rate or 0) > 0 then
					copy.window = copy.window or { 0, seconds }
				end
				table.insert(list, copy)
			end
			emitterFx = EmitterLayers.Play(list, carrier.CFrame, reduced, k, carrier, ctx.emitterClass)
			if emitterFx == nil then
				releaseCarrier(h, carrier)
				carrier = nil
			end
		end
	end
	local core = if t.core and (emitterFx == nil or t.coreWithEmitters) then make(t.core) else nil -- schema-2 flights draw their CORE next to the emitters
	if core == nil and emitterFx == nil then
		return nil
	end
	local glow = if t.glow and emitterFx == nil and Layers.allowed(tier, reduced, t.glow) then make(t.glow) else nil
	local tr = t.trail
	local trail = if tr and Layers.allowed(tier, reduced, tr)
		then h.Trail(core or carrier, {
			Color = tr.color,
			Width = tr.width * k,
			Lifetime = tr.lifetime,
			LightEmission = tr.lightEmission,
			Transparency = tr.transparency,
		})
		else nil
	return {
		step = function(ms: number): boolean
			local p = math.min(ms / flightMs, 1)
			local cf = cframeAt(h, from + (to - from) * p)
			if t.spin then
				cf = h.FaceCamera(cf, t.spin * ms / 1000)
			end
			local fade = if t.fadeIn then t.fadeIn * (1 - math.min(p / 0.25, 1)) else 0
			if carrier then
				carrier.CFrame = if aimCf then aimCf.Rotation + cf.Position else cf
			end
			if core then
				core.CFrame = cf
				core.Transparency = fade
			end
			if glow then
				local base = t.glow.transparency or 0
				glow.CFrame = cf
				glow.Transparency = base + (1 - base) * fade
			end
			return ms >= flightMs
		end,
		release = function()
			if trail then
				h.ReleaseTrail(trail)
			end
			if glow then
				h.Release(glow)
			end
			if core then
				if core == ballCore and ballPool then
					ballPool.release(core)
				else
					h.Release(core)
				end
			end
			if emitterFx then
				emitterFx.cancel()
			end
			if carrier then
				releaseCarrier(h, carrier)
			end
		end,
	}
end

Layers.Play = EmitterLayers.Play -- emitter layers: one pooled effect (budget, caps, Low tier, reduced motion)

return Layers
