--!strict
-- Layer builders for the unified dice effects (stage P). One layer = plain data with a `kind`:
--   emitter  ParticleEmitter layer, fields exactly as EmitterLayers (seconds); pooled by FxLib's emitter pool
--   mesh     neon FxMeshes part (camera-facing star/flash/ring); size {{ms, studs}} authored for a 4-stud die
--   beam     pooled Beam between ctx.from and ctx.to parts; width {{ms, studs}}
--   trail    pooled Trail on ctx.part; width / lifetime constants
--   text     one floating label; format(ctx) builds the string from server values, nil = nothing
--   status   camera-facing mark anchored above ctx.enemy (offset in studs); lives ctx.statusMs, not a fixed dur
--   highlight  Highlight hit-flash on ctx.enemy: fill/outline colour + transparency keys {{ms, v}}; pooled and shared
--              per enemy, at most MAX_HIGHLIGHTS at once (A6: engine cap 255, first one costs most)
-- A mesh layer with flat = true lies on the ground (ctx.groundCf, else ctx.cf) instead of facing the camera.
-- hold = true (emitter or mesh layer): the layer stays up until the runtime is cancelled (a `pre` marker), at most
-- HOLD_S; an emitter hold layer needs a rate window (extended), a mesh hold layer keeps its last size/transparency key.
-- A profile's `travel` (not a layer) is a projectile description, see Layers.validateTravel / buildTravel.
-- Common fields: low = "halve" | "skip" (Low tier / reduced motion), spark (dropped when reduced), flash
-- (transparency >= 0.4 when reduced). Built-in particle textures only (FxCore.EMITTER_TEXTURES); Beam/Trail
-- are untextured ribbons. Everything borrowed here returns to its pool through the runtime's release().
-- The headless runner cannot run mesh/beam/trail/text: those need a Studio playtest.

local FxCore = require(script.Parent.Parent.FxCore)
local FxMeshes = require(script.Parent.Parent.FxMeshes)
local EmitterLayers = require(script.Parent.Parent.EmitterLayers)

local HOLD_S = EmitterLayers.HOLD_S

export type Layer = { [string]: any }
export type Runtime = { step: (ms: number) -> boolean, release: () -> () }

local Layers = {}

Layers.EDGE = 4 -- sizes are authored for the 4-stud die (CONVENTIONS C-1); k = dieSize / EDGE
Layers.KINDS = table.freeze({
	emitter = true,
	mesh = true,
	beam = true,
	trail = true,
	text = true,
	status = true,
	highlight = true,
})
Layers.MAX_SIMPLE = 6 -- mesh + beam + trail + text + status + highlight entries per phase
Layers.MAX_HIGHLIGHTS = 16 -- simultaneous pooled Highlights (engine cap is 255; keep far below, they cost GPU)
local STATUS_MIN_MS, STATUS_MAX_MS = 150, 10000 -- ctx.statusMs bounds (a slow can outlast an ordinary layer)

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

-- A hold emitter layer's window runs to HOLD_S (cancel ends it earlier); any other layer is returned as is.
function Layers.expand(layer: Layer): Layer
	if layer.kind == "emitter" and layer.hold and layer.window then
		local copy = table.clone(layer)
		copy.window = { layer.window[1], HOLD_S }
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
		local copy = table.clone(Layers.expand(layer))
		copy.at = nil
		return FxCore.layerEnd(copy) * 1000
	end
	if layer.hold then
		return HOLD_S * 1000
	end
	return layer.dur or 0
end

-- Authoring check: error string or nil.
function Layers.validate(layer: Layer): string?
	local kind = layer.kind
	if not Layers.KINDS[kind] then
		return "unknown kind " .. tostring(kind)
	end
	if kind == "emitter" then
		return FxCore.validateLayer(layer) or EmitterLayers.validateExtras(layer)
	end
	if layer.hold ~= nil and (type(layer.hold) ~= "boolean" or kind ~= "mesh") then
		return "hold is for emitter and mesh layers"
	end
	if kind == "text" then
		if type(layer.format) ~= "function" then
			return "text layer needs format(ctx)"
		end
	elseif kind == "status" then
		if FxMeshes[layer.mesh] == nil then
			return "unknown mesh " .. tostring(layer.mesh)
		end
		if type(layer.size) ~= "number" or layer.size <= 0 or type(layer.offset) ~= "number" then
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
	return {
		step = function(ms: number): boolean
			part.Size = base * FxCore.sample(size, ms)
			part.Transparency = FxCore.sample(tr, ms)
			return ms >= (if layer.hold then HOLD_S * 1000 else layer.dur)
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
	return {
		step = function(ms: number): boolean
			if enemy.Parent == nil then
				return true
			end
			if mine.owner == token then -- a newer flash on this enemy drives the shared Highlight
				mine.hl.FillTransparency = FxCore.sample(fill, ms)
				mine.hl.OutlineTransparency = FxCore.sample(outline, ms)
			end
			return ms >= layer.dur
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

-- Status mark above an enemy: follows ctx.enemy until ctx.statusMs is over or the enemy is gone.
local function buildStatus(layer: Layer, ctx: any, k: number, reduced: boolean): Runtime?
	local h = getHost()
	local life = statusLife(layer, ctx)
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
	local enemy = ctx.enemy
	return {
		step = function(ms: number): boolean
			if enemy ~= nil and enemy.Parent == nil then
				return true
			end
			local at = (if enemy then enemy.Position else ctx.cf.Position) + Vector3.new(0, layer.offset, 0)
			part.CFrame = h.FaceCamera(cframeAt(h, at), if reduced then 0 else layer.roll)
			part.Size = base * FxCore.sample(size, ms)
			part.Transparency = FxCore.sample(tr, ms)
			return ms >= life
		end,
		release = function()
			h.Release(part)
		end,
	}
end

local function buildBeam(layer: Layer, ctx: any, k: number, reduced: boolean): Runtime?
	if ctx.from == nil or ctx.to == nil then
		return nil
	end
	local h = getHost()
	local width = keysMs(layer.width, k)
	local handle = h.Beam(ctx.from, ctx.to, {
		Color = layer.color,
		Width0 = FxCore.sample(width, 0),
		LightEmission = layer.lightEmission,
		Transparency = if reduced then math.max(layer.transparency or 0, 0.4) else layer.transparency,
	})
	if handle == nil then
		return nil
	end
	return {
		step = function(ms: number): boolean
			local w = FxCore.sample(width, ms)
			handle.beam.Width0 = w
			handle.beam.Width1 = w
			return ms >= layer.dur
		end,
		release = function()
			h.ReleaseBeam(handle)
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
		end, 8)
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

-- Fly one shot from ctx.from to ctx.to (Vector3) over ctx.flight seconds (the server's Flight stamp; else
-- distance / speed). Parts and trail are pooled and returned by release(). nil = nothing borrowed.
function Layers.buildTravel(t: any, ctx: any, k: number, reduced: boolean, tier: any): Runtime?
	local from: Vector3, to: Vector3 = ctx.from, ctx.to
	if from == nil or to == nil then
		return nil
	end
	local h = getHost()
	local seconds = if type(ctx.flight) == "number" and ctx.flight > 0
		then ctx.flight
		else (to - from).Magnitude / t.speed
	local flightMs = math.max(1, seconds * 1000)
	local function make(def: any): any
		local part = h.Part(def.mesh or "Fx_Orb", {
			Parent = ctx.parent,
			Color = def.color,
			Material = Enum.Material.Neon,
			Transparency = def.transparency or 0,
		})
		if part then
			part.Size = Vector3.new(1, 1, 1) * (def.size * k)
		end
		return part
	end
	-- emitter mode: carrier + emitter layers (window = the flight); falls back to the neon core when nothing played
	local carrier: any, emitterFx: any = nil, nil
	if t.emitters then
		carrier = borrowCarrier(h, ctx.parent)
		if carrier then
			carrier.CFrame = cframeAt(h, from)
			local list = {}
			for _, def in t.emitters do
				local copy = table.clone(def)
				if (copy.rate or 0) > 0 then
					copy.window = copy.window or { 0, seconds }
				end
				table.insert(list, copy)
			end
			emitterFx = EmitterLayers.Play(list, carrier.CFrame, reduced, k, carrier)
			if emitterFx == nil then
				releaseCarrier(h, carrier)
				carrier = nil
			end
		end
	end
	local core = if t.core and emitterFx == nil then make(t.core) else nil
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
				carrier.CFrame = cf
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
				h.Release(core)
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
