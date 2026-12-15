--!strict
-- Pure logic of the schema-2 dice VFX (no Instances; headless-testable). Pieces:
--   CAPS / rarityOf    per-rarity layer and live-particle caps (reference notes _GLOBAL.md rarity table)
--   estimate           live particles and per-kind counts of a beat on a quality tier (burst + rate * lifetime)
--   validate           ProfileSchema + key existence + budget on Full, Low and Reduced; refuses over-cap profiles
--   resolveBeat        Dice.Play phase name + ctx -> the profile's beat (hit variants by enemy kind, ability index, status stage)
--   toPhase            schema-2 beat -> a Loop.Phase the existing runner plays (emitter / mesh / beam / trail / decal /
--                      light / badge / screen layers; clip-driven mesh layers go to clipTracks instead)
--   clipTracks         clip-driven mesh layers of a beat -> FxAnimPlayer track specs (plain tables)
--   toTravel           flight beat -> Layers.buildTravel description (core / trail / shed emitters)
--   newBudget          scene check: live particles per die <= tier cap x 1.5 (W-026)
--   byDie              per-die SERVER-record parsers (bonus text, chain plans ...) ported here as dice migrate; empty for now

local FxCore = require(script.Parent.Parent.FxCore)
local FxMeshes = require(script.Parent.Parent.FxMeshes)
local Curves = require(script.Parent.Curves)
local ProfileSchema = require(script.Parent.ProfileSchema)
local Quality = require(script.Parent.Quality)
local LayerFxLogic = require(script.Parent.LayerFxLogic)

export type Beat = { dur_ms: number, clip: string?, loop: boolean?, layers: { { [string]: any } }, name: string? }
export type Estimate = {
	live: number,
	layers: number,
	emitters: number,
	meshes: number,
	trails: number,
	beams: number,
	lights: number,
	decals: number,
	badges: number,
	labels: number,
	screens: number,
}

local DiceVfxLogic = {}

-- Layers per beat and live particles per effect by rarity letter (Low = half the live cap, W-019). Mythic and Secret
-- stage sub-effects as separate ability[] beats, each with its own cap.
DiceVfxLogic.CAPS = table.freeze({
	C = table.freeze({ layers = 3, live = 30 }),
	R = table.freeze({ layers = 4, live = 60 }),
	E = table.freeze({ layers = 5, live = 100 }),
	L = table.freeze({ layers = 6, live = 150 }),
	M = table.freeze({ layers = 6, live = 150 }),
	S = table.freeze({ layers = 6, live = 150 }),
})
-- Per-beat ceilings of the pooled kinds (A4 section 3).
DiceVfxLogic.KIND_CAPS = table.freeze({
	emitters = FxCore.EMITTERS_PER_EFFECT,
	simple = 6,
	trails = 30,
	beams = 12,
	lights = 4,
	decals = 3,
	badges = 1,
	labels = 2,
	screens = 1,
})
DiceVfxLogic.DEFAULT_LIFETIME = 1 -- seconds, when an emitter layer states none (same default as FxCore.layerLive)
DiceVfxLogic.byDie = {} :: { [string]: any }

function DiceVfxLogic.rarityOf(id: string): string?
	local letter = id:match("^([CRELMS])%d%d$")
	return letter
end

-- Ordered { name, beat } list of every beat in a profile (deterministic: sorted names, ability / hit / status expanded).
function DiceVfxLogic.beatList(profile: any): { { name: string, beat: Beat } }
	local out = {}
	local beats = profile.beats
	local flat = { "idle", "fire", "flight", "summon", "merge" }
	for _, name in flat do
		if beats[name] then
			table.insert(out, { name = name, beat = beats[name] })
		end
	end
	for _, group in { { "hit", { "normal", "heavy", "boss" } }, { "status", { "start", "loop", "stop" } } } do
		local set = beats[group[1]]
		if set then
			for _, variant in group[2] :: { string } do
				if set[variant] then
					table.insert(out, { name = group[1] .. "." .. variant, beat = set[variant] })
				end
			end
		end
	end
	for i, beat in beats.ability or {} do
		table.insert(out, { name = ("ability[%d]"):format(i), beat = beat })
	end
	return out
end

-- Live particles and kind counts of a beat as it plays on tier q.
function DiceVfxLogic.estimate(beat: Beat, q: Quality.Tier, reduced: boolean?): Estimate
	local e: Estimate = {
		live = 0,
		layers = 0,
		emitters = 0,
		meshes = 0,
		trails = 0,
		beams = 0,
		lights = 0,
		decals = 0,
		badges = 0,
		labels = 0,
		screens = 0,
	}
	local counter = {
		mesh = "meshes",
		trail = "trails",
		beam = "beams",
		light = "lights",
		decal = "decals",
		badge = "badges",
		text = "labels",
		screen = "screens",
	}
	local roles: { [string]: boolean } = {}
	for _, layer in Quality.select(beat.layers, q, reduced) do
		if layer.kind ~= "emitter" or not roles[layer.role] then -- emitters of one role are one layer (W-078/W-079)
			e.layers += 1
		end
		if layer.kind == "emitter" then
			roles[layer.role] = true
			e.emitters += 1
			local life = layer.lifetime or DiceVfxLogic.DEFAULT_LIFETIME
			e.live += Quality.scaleCount(q, layer.count or 0) + Quality.scaleCount(q, layer.rate or 0) * life
		else
			local key = (counter :: any)[layer.kind] :: string
			(e :: any)[key] += 1
		end
	end
	e.live = math.ceil(e.live)
	return e
end

local function checkBeat(id: string, name: string, beat: Beat): string?
	local caps = DiceVfxLogic.CAPS[assert(DiceVfxLogic.rarityOf(id))]
	local kc = DiceVfxLogic.KIND_CAPS
	local nonFlashLow = 0
	for _, layer in beat.layers do
		if layer.role ~= "FLASH" and layer.tier ~= "full" then
			nonFlashLow += 1
		end
		local fxErr = if LayerFxLogic.KINDS[layer.kind] then LayerFxLogic.validate(layer, id:sub(1, 1)) else nil
		if fxErr == nil and layer.kind == "decal" and FxCore.EMITTER_TEXTURES[layer.texture] == nil then
			fxErr = "decal needs a known texture"
		end
		if fxErr then
			return ("%s: layer %s: %s"):format(name, layer.id, fxErr)
		end
		if layer.kind == "emitter" and FxCore.EMITTER_TEXTURES[layer.texture] == nil then
			return ("%s: layer %s: unknown texture %s"):format(name, layer.id, tostring(layer.texture))
		end
		if layer.kind == "mesh" and FxMeshes[layer.mesh] == nil then
			return ("%s: layer %s: unknown mesh %s"):format(name, layer.id, tostring(layer.mesh))
		end
	end
	if nonFlashLow > Quality.LOW_KEEP then
		return ("%s: %d non-flash layers marked low/reduced, Low keeps %d"):format(name, nonFlashLow, Quality.LOW_KEEP)
	end
	for _, q in Quality.TIERS do
		local e = DiceVfxLogic.estimate(beat, q :: Quality.Tier)
		local cap = if q == "Low" then math.floor(caps.live / 2) else caps.live
		cap = math.min(cap, FxCore.LIVE_PER_EFFECT)
		if e.live > cap then
			return ("%s: estimated live particles %d over the %s cap %d (%s)"):format(
				name,
				e.live,
				id:sub(1, 1),
				cap,
				q
			)
		end
		if e.layers > caps.layers then
			return ("%s: %d layers over the %s cap %d (%s)"):format(name, e.layers, id:sub(1, 1), caps.layers, q)
		end
		if e.emitters > kc.emitters or e.layers - e.emitters > kc.simple then
			return ("%s: more than %d emitter or %d other layers (%s)"):format(name, kc.emitters, kc.simple, q)
		end
		for field, cap2 in
			{
				trails = kc.trails,
				beams = kc.beams,
				lights = kc.lights,
				decals = kc.decals,
				badges = kc.badges,
				labels = kc.labels,
				screens = kc.screens,
			}
		do
			if (e :: any)[field] > cap2 then
				return ("%s: %d %s over the cap %d (%s)"):format(name, (e :: any)[field], field, cap2, q)
			end
		end
	end
	return nil
end

-- Full gate for a schema-2 profile: error string or nil (nil = safe to play on every tier).
function DiceVfxLogic.validate(id: string, profile: any): string?
	local err = ProfileSchema.validate(id, profile)
	if err then
		return err
	end
	for _, entry in DiceVfxLogic.beatList(profile) do
		err = checkBeat(id, entry.name, entry.beat)
		if err then
			return err
		end
	end
	return nil
end

-- Mesh keys of a beat that are not ready yet (isReady(key) = template loaded).
function DiceVfxLogic.missingMeshes(beat: Beat, isReady: (string) -> boolean): { string }
	local out, seen = {}, {}
	for _, l in beat.layers do
		if l.kind == "mesh" and not seen[l.mesh] and not isReady(l.mesh) then
			seen[l.mesh] = true
			table.insert(out, l.mesh)
		end
	end
	return out
end

-- Wait (wait() once per step) until nothing is missing or budget seconds have passed. True when all became ready; a
-- false caller plays its non-mesh layers anyway (a nil Fx.Part just drops that layer).
function DiceVfxLogic.awaitMeshes(
	beat: Beat,
	isReady: (string) -> boolean,
	clock: () -> number,
	wait: () -> (),
	budget: number
): boolean
	local deadline = clock() + budget
	while #DiceVfxLogic.missingMeshes(beat, isReady) > 0 do
		if clock() >= deadline then
			return false
		end
		wait()
	end
	return true
end

-- Dice.Play phase name (old names and the schema-2 names) + ctx -> beat name, beat. ctx: boss / heavy (hit scale),
-- abilityIndex (default 1), statusStage ("start" default | "loop" | "stop"). nil when the die has no such beat.
function DiceVfxLogic.resolveBeat(profile: any, phase: string, ctx: any?): (string?, Beat?)
	local beats = profile.beats
	local c = ctx or {}
	if phase == "launch" or phase == "fire" then
		return "fire", beats.fire
	elseif phase == "travel" or phase == "flight" then
		return "flight", beats.flight
	elseif phase == "impact" or phase == "hit" then
		local hit = beats.hit
		if hit == nil then
			return nil, nil
		end
		local variant = if c.boss then "boss" elseif c.heavy then "heavy" else "normal"
		return "hit." .. variant, hit[variant] or hit.normal
	elseif phase == "proc" or phase == "ability" then
		local i = c.abilityIndex or 1
		return ("ability[%d]"):format(i), if beats.ability then beats.ability[i] else nil
	elseif phase == "status" then
		local stage = c.statusStage or "start"
		return "status." .. stage, if beats.status then beats.status[stage] else nil
	elseif phase == "idle" or phase == "summon" or phase == "merge" then
		return phase, beats[phase]
	end
	return nil, nil
end

local function color3(hex: string): Color3
	local c = Curves.hexToRGB(hex)
	return Color3.new(c.r, c.g, c.b)
end

local function keysFromCurve(
	name: string,
	a: number,
	b: number,
	n: number,
	durMs: number?,
	lo: number?,
	hi: number?
): { { number } }
	local out = {}
	for _, k in Curves.numberKeys(name, a, b, n, lo, hi) do
		table.insert(out, { if durMs then k.t * durMs else k.t, k.v })
	end
	return out
end

local KEYS = 8

-- schema-2 layer -> old Layers layer (nil for kinds without a builder yet).
local function oldLayer(l: { [string]: any }, meshes: { [string]: any }): { [string]: any }?
	local dur = l.dur_ms
	local s = l.size_studs
	local old: { [string]: any }
	if l.kind == "emitter" then
		local life = l.lifetime or DiceVfxLogic.DEFAULT_LIFETIME
		old = {
			kind = "emitter",
			priorityRank = (if l.tier == "full" then 10 else 0) + (Quality.ROLE_ORDER[l.role] or 10),
			texture = l.texture,
			burst = if l.count > 0 then l.count else nil,
			rate = l.rate,
			window = if (l.rate or 0) > 0 then { 0, dur / 1000 } else nil,
			lifetime = life,
			speed = l.speed_range or l.speed,
			spread = l.spread,
			squash = l.squash,
			rotation = l.rot,
			rotSpeed = l.rot_speed,
			orientation = l.orient,
			lockedToPart = l.locked_to_part,
			shape = l.shape,
			shapeStyle = l.shape_style,
			shapeInOut = l.shape_in_out,
			shapePartial = l.shape_partial,
			yaw = l.yaw,
			arcStart = l.arc_start,
			emissionDirection = l.emit_dir,
			accel = if l.accel then Vector3.new(l.accel[1], l.accel[2], l.accel[3]) else nil,
			drag = l.drag,
			velocityInheritance = l.velocity_inherit,
			attAngles = l.att_angles,
			attOffset = l.att_offset,
			aim = l.aim,
			upright = l.upright,
			flipbook = l.flipbook,
			lightEmission = l.light_emission or if l.neon == false then 0 else 1,
			size = keysFromCurve(l.curves.size, l.size_start or 0, s[1], KEYS),
			transparency = keysFromCurve(l.curves.alpha, 1, 0, KEYS, nil, 0, 1),
			color = {},
			spark = l.role == "SPARKS" or nil,
			flash = l.role == "FLASH" or nil,
			zOffset = l.z_offset or if l.role == "FLASH" then 1 else nil, -- a flash inside the core mesh was depth-hidden by it
			hold = l.hold,
		}
		for i, k in Curves.colorKeys(l.colors, l.curves.color, KEYS) do
			old.color[i] = { k.t, Color3.new(k.c.r, k.c.g, k.c.b) }
		end
		-- explicit keypoint tables replace the curve-derived ones (validated by ProfileSchema)
		old.size = l.size_keys or old.size
		old.transparency = l.alpha_keys or old.transparency
		old.squash = l.squash_keys or old.squash
		if l.color_keys then
			old.color = {}
			for i, k in l.color_keys do
				old.color[i] = { k[1], color3(k[2]) }
			end
		end
	elseif l.kind == "mesh" then
		local info = meshes[l.mesh]
		local base = if info then math.max(info.Size.X, info.Size.Y, info.Size.Z) else 1
		old = {
			kind = "mesh",
			mesh = l.mesh,
			dur = dur,
			color = color3(l.colors[1]),
			size = keysFromCurve(l.curves.size, 0, math.max(s[1], s[2], s[3]) / base, KEYS, dur),
			transparency = keysFromCurve(l.curves.alpha, 1, 0, KEYS, dur, 0, 1),
			flat = l.flat,
			hold = l.hold,
			roll = l.roll,
		}
	elseif l.kind == "beam" or l.kind == "trail" then
		old = {
			kind = l.kind,
			dur = dur,
			color = color3(l.colors[1]),
			width = keysFromCurve(l.curves.size, 0, s[1], KEYS, dur),
			lifetime = if l.kind == "trail" then l.lifetime or 0.3 else nil,
			hold = if l.kind == "beam" then l.hold else nil,
		}
	elseif l.kind == "decal" then
		old = {
			kind = "decal",
			dur = dur,
			texture = l.texture,
			color = color3(l.colors[1]),
			anchor = l.anchor or "ground",
			aspect = s[3] / s[1],
			size = keysFromCurve(l.curves.size, 0, s[1], KEYS, dur),
			transparency = keysFromCurve(l.curves.alpha, 1, 0, KEYS, dur, 0, 1),
		}
	elseif l.kind == "light" then
		old = {
			kind = "light",
			dur = dur,
			color = color3(l.colors[1]),
			anchor = l.anchor or "die",
			range = s[1],
			brightness = keysFromCurve(l.curves.alpha, 0, s[2], KEYS, dur, 0, s[2]),
		}
	elseif l.kind == "badge" then
		old = {
			kind = "badge",
			dur = dur,
			text = l.text,
			color = color3(l.colors[1]),
			anchor = l.anchor or "enemy",
			size = keysFromCurve(l.curves.size, 0, 1, KEYS, dur),
			transparency = keysFromCurve(l.curves.alpha, 1, 0, KEYS, dur, 0, 1),
		}
	elseif l.kind == "text" then
		old = {
			kind = "label",
			dur = dur,
			text = l.text,
			color = color3(l.colors[1]),
			anchor = l.anchor or "enemy",
			rise = s[2],
			size = keysFromCurve(l.curves.size, 0, 1, KEYS, dur),
			transparency = keysFromCurve(l.curves.alpha, 1, 0, KEYS, dur, 0, 1),
		}
	elseif l.kind == "screen" then
		old = {
			kind = "screen",
			dur = dur,
			color = color3(l.colors[1]),
			tint = keysFromCurve(l.curves.alpha, 0, s[1], KEYS, dur, 0, LayerFxLogic.MAX_TINT),
			nudge = keysFromCurve(l.curves.size, 0, s[2], KEYS, dur, 0, LayerFxLogic.MAX_NUDGE_DEG),
		}
	else
		return nil
	end
	return old
end

-- A mesh layer whose motion is baked in the beat's clip (FxAnimPlayer draws it, not Loop).
local function isClipLayer(beat: Beat, l: { [string]: any }): boolean
	return beat.clip ~= nil and l.clip_track ~= nil and (l.kind == "mesh" or l.kind == "trail")
end

-- Clip-driven mesh layers of a beat on tier q -> { [track] = { mesh, size = {x, y, z}, color, neon, anchor, halo?, trail? } }.
-- A track shared by two layers keeps the first (a clip track moves one part). A `halo` field (studs) asks for a soft glow on
-- the part (lite on Low / reduced); a trail layer naming the same clip_track rides the part (never on reduced motion).
function DiceVfxLogic.clipTracks(beat: Beat, q: Quality.Tier, reduced: boolean?): { [string]: { [string]: any } }
	local out: { [string]: { [string]: any } } = {}
	local selected = Quality.select(beat.layers, q, reduced)
	for _, l in selected do
		if isClipLayer(beat, l) and l.kind == "mesh" and out[l.clip_track] == nil then
			out[l.clip_track] = {
				mesh = l.mesh,
				size = l.size_studs,
				color = color3(l.colors[1]),
				neon = l.neon ~= false,
				anchor = l.anchor or "die",
				halo = if l.halo
					then { size = l.halo, color = color3(l.colors[1]), lite = q == "Low" or reduced == true }
					else nil,
			}
		end
	end
	for _, l in selected do
		local track = if isClipLayer(beat, l) and l.kind == "trail" then out[l.clip_track] else nil
		if track and track.trail == nil and not reduced then
			track.trail = {
				color0 = color3(l.colors[1]),
				color1 = color3(l.colors[2] or l.colors[1]),
				width = l.size_studs[1],
				lifetime = l.lifetime or 0.3,
			}
		end
	end
	return out
end

-- Flight beat -> Layers.buildTravel description. Core = the first CORE mesh layer, trail = the first trail / beam layer
-- (width = its x size), shed = emitter layers (rate layers get the whole flight as their window in buildTravel). The
-- speed only matters without a server Flight stamp (ctx.flight wins). nil when nothing of it plays on tier q.
DiceVfxLogic.DEFAULT_FLIGHT_SPEED = 150
function DiceVfxLogic.toTravel(beat: Beat, q: Quality.Tier, reduced: boolean?, meshes: { [string]: any }?): any?
	local lookup = meshes or FxMeshes
	local t: { [string]: any } = { speed = DiceVfxLogic.DEFAULT_FLIGHT_SPEED }
	local emitters = {}
	for _, l in Quality.select(beat.layers, q, reduced) do
		local s = l.size_studs
		if l.kind == "mesh" and t.core == nil and not l.clip_track then
			local info = lookup[l.mesh]
			local base = if info then math.max(info.Size.X, info.Size.Y, info.Size.Z) else 1
			t.core = {
				mesh = l.mesh,
				color = color3(l.colors[1]),
				size = math.max(s[1], s[2], s[3]) / base,
				neon = l.neon ~= false,
			}
		elseif (l.kind == "trail" or l.kind == "beam") and t.trail == nil and not l.clip_track then
			t.trail = { color = color3(l.colors[1]), width = s[1], lifetime = l.lifetime or 0.3 }
		elseif l.kind == "emitter" then
			local old = oldLayer(l, lookup)
			if old then
				table.insert(emitters, old)
			end
		end
	end
	if #emitters > 0 then
		t.emitters = emitters
		t.coreWithEmitters = true
	end
	if t.core == nil and t.emitters == nil then
		return nil
	end
	return t
end

-- Beat -> (Loop.Phase, skipped layer count) for tier q. meshes = FxMeshes by default (specs may pass a fake).
function DiceVfxLogic.toPhase(
	beat: Beat,
	q: Quality.Tier,
	reduced: boolean?,
	meshes: { [string]: any }?
): ({ layers: { [string]: any }, timeline: { { t: number, layer: string } } }, number)
	local lookup = meshes or FxMeshes
	local layers: { [string]: any } = {}
	local timeline: { { t: number, layer: string } } = {}
	local skipped = 0
	for _, l in Quality.select(beat.layers, q, reduced) do
		local old = if isClipLayer(beat, l) then nil else oldLayer(l, lookup)
		if old then
			layers[l.id] = old
			table.insert(timeline, { t = l.start_ms, layer = l.id })
		elseif not isClipLayer(beat, l) then
			skipped += 1
		end
	end
	table.sort(timeline, function(a, b)
		return a.t < b.t -- table.sort is not stable: ties order by id so the plan is deterministic
			or (a.t == b.t and a.layer < b.layer)
	end)
	return { layers = layers, timeline = timeline }, skipped
end

-- A phase without its emitter layers (the scene cap refused their particles).
function DiceVfxLogic.dropEmitters(phase: { layers: { [string]: any }, timeline: { { t: number, layer: string } } })
	local timeline = {}
	for _, e in phase.timeline do
		if phase.layers[e.layer].kind ~= "emitter" then
			table.insert(timeline, e)
		end
	end
	return { layers = phase.layers, timeline = timeline }
end

-- A phase keeping only the first `keep` light layers (the scene light cap refused the rest, W-121).
function DiceVfxLogic.dropLights(
	phase: { layers: { [string]: any }, timeline: { { t: number, layer: string } } },
	keep: number
)
	local timeline, seen, kept = {}, {}, 0
	for _, e in phase.timeline do
		if phase.layers[e.layer].kind ~= "light" then
			table.insert(timeline, e)
		else
			if not seen[e.layer] and kept < keep then
				seen[e.layer] = true
				kept += 1
			end
			if seen[e.layer] then
				table.insert(timeline, e)
			end
		end
	end
	return { layers = phase.layers, timeline = timeline }
end

-- Scene check (W-026): live particles of one die's concurrent effects <= tier cap x SCENE_FACTOR. claim returns false
-- (play the beat without its emitters) when it would go over; a claim frees itself at its end time. `now` = os.clock().
DiceVfxLogic.SCENE_FACTOR = 1.5
DiceVfxLogic.MAX_SCENE_LIGHTS = 8 -- lights live across ALL dice effects (W-121)
function DiceVfxLogic.newBudget(): {
	forget: (key: string) -> (),
	reset: () -> (),
	claim: (key: string, letter: string, q: Quality.Tier, live: number, now: number, untilT: number) -> boolean,
	claimLights: (want: number, now: number, untilT: number) -> number,
}
	local held: { [string]: { { live: number, untilT: number } } } = {}
	local lightEnds: { { n: number, untilT: number } } = {}
	return {
		forget = function(key)
			held[key] = nil
		end,
		reset = function()
			table.clear(held)
			table.clear(lightEnds)
		end,
		-- Lights granted (0..want) of a beat that wants `want`; the rest are skipped. Each grant frees itself at untilT.
		claimLights = function(want, now, untilT)
			local kept, total = {}, 0
			for _, c in lightEnds do
				if c.untilT > now then
					table.insert(kept, c)
					total += c.n
				end
			end
			lightEnds = kept
			local granted = math.max(0, math.min(want, DiceVfxLogic.MAX_SCENE_LIGHTS - total))
			if granted > 0 then
				table.insert(kept, { n = granted, untilT = untilT })
			end
			return granted
		end,
		claim = function(key, letter, q, live, now, untilT)
			local caps = DiceVfxLogic.CAPS[letter]
			local cap = math.floor(caps.live * (if q == "Low" then 0.5 else 1) * DiceVfxLogic.SCENE_FACTOR)
			local list = held[key] or {}
			local kept, total = {}, 0
			for _, c in list do
				if c.untilT > now then
					table.insert(kept, c)
					total += c.live
				end
			end
			held[key] = kept
			if total + live > cap then
				return false
			end
			table.insert(kept, { live = live, untilT = untilT })
			return true
		end,
	}
end

-- World point of a BasePart-like ({Position}) or a bare Vector3: wiring passes both to world.lookAt.
function DiceVfxLogic.pointOf(x: any): Vector3
	return if typeof(x) == "Vector3" then x else x.Position
end

return DiceVfxLogic
