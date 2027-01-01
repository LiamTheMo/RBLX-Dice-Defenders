--!strict
-- Schema 2 of a die's VFX profile (pure data, structure only; budgets and key existence: DiceVfxLogic.validate).
-- Profile = { schema = 2, id, name, palette = {hot, mid, cool} (#RRGGBB), beats = Beats }
-- Beats (all optional, at least one): idle, fire, flight, summon, merge,
--   hit = { normal (required), heavy?, boss? }, ability = { Beat + name, ... } (one per separate ability),
--   status = { start?, loop?, stop? }
-- Beat = { dur_ms, clip?, loop?, layers = { Layer } } ; clip = ClipData key the layers' clip_track names live in.
-- Layer = { id, role, kind, tier, start_ms, dur_ms, curves = {size, alpha, rot?, color?}, colors, size_studs, count,
--   mesh?, texture?, rate?, lifetime?, speed?, spread?, flat?, hold?, clip_track?, neon?, anchor? (die|ground|enemy|projectile), text? (badge|text) } (CONVENTIONS 3a)
-- Vocabulary: roles FLASH CORE GLOW TRAIL SPARKS SMOKE-DUST RING DECAL BADGE LIGHT SCREEN; kinds emitter mesh trail beam
-- decal light badge text screen; tier = lowest quality it still plays on ("full" dropped on Low, "low"/"reduced" kept).

local Curves = require(script.Parent.Curves)

local ProfileSchema = {}

ProfileSchema.SCHEMA = 2
ProfileSchema.ROLES = table.freeze({
	FLASH = true,
	CORE = true,
	GLOW = true,
	TRAIL = true,
	SPARKS = true,
	["SMOKE-DUST"] = true,
	RING = true,
	DECAL = true,
	BADGE = true,
	LIGHT = true,
	SCREEN = true,
})
ProfileSchema.KINDS = table.freeze({
	emitter = true,
	mesh = true,
	trail = true,
	beam = true,
	decal = true,
	light = true,
	badge = true,
	text = true,
	screen = true,
})
ProfileSchema.TIERS = table.freeze({ full = true, low = true, reduced = true })
-- Which kinds a role may use (a role names the visual job, the kind how it is built).
local ROLE_KINDS: { [string]: { [string]: boolean } } = {
	FLASH = { emitter = true, mesh = true },
	CORE = { emitter = true, mesh = true },
	GLOW = { emitter = true, mesh = true },
	TRAIL = { trail = true, beam = true, emitter = true },
	SPARKS = { emitter = true },
	["SMOKE-DUST"] = { emitter = true },
	RING = { emitter = true, mesh = true, decal = true },
	DECAL = { decal = true },
	BADGE = { badge = true, text = true },
	LIGHT = { light = true },
	SCREEN = { screen = true },
}
ProfileSchema.BEAT_KEYS = table.freeze({
	idle = true,
	fire = true,
	flight = true,
	summon = true,
	merge = true,
	hit = true,
	ability = true,
	status = true,
})
local HIT_KEYS = { normal = true, heavy = true, boss = true }
local STATUS_KEYS = { start = true, loop = true, stop = true }
local LAYER_KEYS = {
	id = true,
	role = true,
	kind = true,
	tier = true,
	mesh = true,
	texture = true,
	start_ms = true,
	dur_ms = true,
	curves = true,
	colors = true,
	size_studs = true,
	count = true,
	rate = true,
	clip_track = true,
	neon = true,
	lifetime = true,
	speed = true,
	spread = true,
	flat = true,
	hold = true,
	anchor = true,
	text = true,
	squash = true,
	rot = true,
	rot_speed = true,
	roll = true,
	orient = true,
	locked_to_part = true,
	size_start = true,
	light_emission = true,
	shape = true,
	shape_style = true,
	shape_in_out = true,
	shape_partial = true,
	yaw = true,
	arc_start = true,
	speed_range = true,
	emit_dir = true,
	accel = true,
	drag = true,
	z_offset = true,
	velocity_inherit = true,
	size_keys = true,
	alpha_keys = true,
	squash_keys = true,
	color_keys = true,
	att_angles = true,
	att_offset = true,
	aim = true,
	upright = true,
	flipbook = true,
	halo = true,
	pool = true, -- steady ground-light layer: width scaled per ctx.context (IdleRegistry.poolScale)
}
local FLIPBOOK_LAYOUTS = { Grid2x2 = true, Grid4x4 = true, Grid8x8 = true }
local FLIPBOOK_MODES = { Loop = true, OneShot = true, PingPong = true }
local EMIT_DIRS = { Top = true, Bottom = true, Left = true, Right = true, Front = true, Back = true }
local SHAPES = { Box = true, Sphere = true, Cylinder = true, Disc = true }
local SHAPE_STYLES = { Volume = true, Surface = true }
local SHAPE_IN_OUT = { Inward = true, Outward = true, InAndOut = true }
local ORIENTS = {
	FacingCamera = true,
	FacingCameraWorldUp = true,
	VelocityParallel = true,
	VelocityPerpendicular = true,
}
local BEAT_FIELDS =
	{ dur_ms = true, impact_ms = true, clip = true, loop = true, layers = true, name = true, flare = true }

ProfileSchema.MAX_BEAT_MS = 35000 -- the longest hold / loop any beat may declare (EmitterLayers.HOLD_MAX_S)
ProfileSchema.MAX_BURST = 40
ProfileSchema.MAX_RATE = 100
ProfileSchema.MAX_LIFETIME = 2

local function isInt(x: any): boolean
	return type(x) == "number" and x % 1 == 0
end

local function isHex(x: any): boolean
	return type(x) == "string" and x:match("^#%x%x%x%x%x%x$") ~= nil
end

local function isKey(x: any): boolean
	return type(x) == "string" and x:match("^[%a][%w_]*$") ~= nil
end

-- Keypoint list {{t, v}, ..}: <= maxN keys, t from 0 to 1 strictly increasing, v a number in lo..hi (or a hex colour).
local function validKeys(keys: any, maxN: number, lo: number?, hi: number?): boolean
	if type(keys) ~= "table" or #keys < 2 or #keys > maxN then
		return false
	end
	local prev = -1
	for i, key in keys do
		local t, v = type(key) == "table" and key[1], type(key) == "table" and key[2]
		if type(t) ~= "number" or t <= prev or t > 1 or (i == 1 and t ~= 0) or (i == #keys and t ~= 1) then
			return false
		end
		prev = t
		if lo == nil then
			if not isHex(v) then
				return false
			end
		elseif type(v) ~= "number" or v < lo or v > (hi :: number) then
			return false
		end
	end
	return true
end

local function vec3Within(v: any, limit: number): boolean
	if type(v) ~= "table" or #v ~= 3 then
		return false
	end
	for _, c in v do
		if type(c) ~= "number" or math.abs(c) > limit then
			return false
		end
	end
	return true
end

local function validLayer(layer: any, beat: any, seen: { [string]: boolean }): string?
	if type(layer) ~= "table" then
		return "layer must be a table"
	end
	for field in layer do
		if not LAYER_KEYS[field] then
			return "unknown layer field " .. tostring(field)
		end
	end
	local id = layer.id
	if type(id) ~= "string" or not id:match("^[a-z][a-z0-9_]*$") then
		return "layer id must match ^[a-z][a-z0-9_]*$"
	end
	if seen[id] then
		return "duplicate layer id " .. id
	end
	seen[id] = true
	local function bad(msg: string): string
		return ("layer %s: %s"):format(id, msg)
	end
	if not ProfileSchema.ROLES[layer.role] then
		return bad("unknown role " .. tostring(layer.role))
	end
	if not ProfileSchema.KINDS[layer.kind] then
		return bad("unknown kind " .. tostring(layer.kind))
	end
	if not ROLE_KINDS[layer.role][layer.kind] then
		return bad(("role %s cannot be kind %s"):format(layer.role, layer.kind))
	end
	if not ProfileSchema.TIERS[layer.tier] then
		return bad("tier must be full, low or reduced")
	end
	if layer.pool ~= nil and not (layer.pool == true and layer.kind == "emitter" and layer.role ~= "SPARKS") then
		return bad("pool must be true on a RING / GLOW / CORE emitter layer")
	end
	if not isInt(layer.start_ms) or layer.start_ms < 0 then
		return bad("start_ms must be an integer >= 0")
	end
	if not isInt(layer.dur_ms) or layer.dur_ms <= 0 then
		return bad("dur_ms must be an integer > 0")
	end
	if layer.start_ms + layer.dur_ms > beat.dur_ms and layer.hold ~= true then
		return bad("start_ms + dur_ms runs past the beat (" .. beat.dur_ms .. " ms)")
	end
	local curves = layer.curves
	if type(curves) ~= "table" or not Curves.has(curves.size) or not Curves.has(curves.alpha) then
		return bad("curves needs known size and alpha names")
	end
	for _, opt in { "rot", "color" } do
		if curves[opt] ~= nil and not Curves.has(curves[opt]) then
			return bad("unknown curve " .. tostring(curves[opt]))
		end
	end
	if type(layer.colors) ~= "table" or #layer.colors < 1 or #layer.colors > 4 then
		return bad("colors needs 1..4 hex strings")
	end
	for _, c in layer.colors do
		if not isHex(c) then
			return bad("bad colour " .. tostring(c))
		end
	end
	local s = layer.size_studs
	if type(s) ~= "table" or #s ~= 3 then
		return bad("size_studs needs 3 numbers")
	end
	for _, v in s do
		if type(v) ~= "number" or v <= 0 or v > 40 then
			return bad("size_studs values must be within (0, 40]")
		end
	end
	if not isInt(layer.count) or layer.count < 0 or layer.count > ProfileSchema.MAX_BURST then
		return bad("count must be an integer within 0.." .. ProfileSchema.MAX_BURST)
	end
	local rate = layer.rate
	if rate ~= nil and not (type(rate) == "number" and rate >= 0 and rate <= ProfileSchema.MAX_RATE) then
		return bad("rate must be within 0.." .. ProfileSchema.MAX_RATE)
	end
	local life = layer.lifetime
	if life ~= nil and not (type(life) == "number" and life > 0 and life <= ProfileSchema.MAX_LIFETIME) then
		return bad("lifetime must be within (0, " .. ProfileSchema.MAX_LIFETIME .. "] seconds")
	end
	if layer.kind == "emitter" then
		if not isKey(layer.texture) then
			return bad("emitter needs a texture key")
		end
		if layer.count <= 0 and (rate or 0) <= 0 then
			return bad("emitter needs a count or a rate")
		end
	elseif layer.kind == "mesh" and not isKey(layer.mesh) then
		return bad("mesh layer needs a mesh key")
	end
	if layer.mesh ~= nil and not isKey(layer.mesh) then
		return bad("bad mesh key")
	end
	if layer.texture ~= nil and not isKey(layer.texture) then
		return bad("bad texture key")
	end
	if layer.clip_track ~= nil then
		if not (type(layer.clip_track) == "string" and layer.clip_track:match("^[a-z][a-z0-9_]*$")) then
			return bad("clip_track must match ^[a-z][a-z0-9_]*$")
		end
		if type(beat.clip) ~= "string" then
			return bad("clip_track needs the beat to name a clip")
		end
	end
	local squash = layer.squash
	if squash ~= nil and not (type(squash) == "number" and squash >= -2 and squash <= 2) then
		return bad("squash must be a number within -2..2")
	end
	for _, f in { { "rot", 360 }, { "rot_speed", 720 } } do
		local r = layer[f[1]]
		if
			r ~= nil
			and not (
				type(r) == "table"
				and #r == 2
				and type(r[1]) == "number"
				and type(r[2]) == "number"
				and r[1] <= r[2]
				and r[1] >= -f[2]
				and r[2] <= f[2]
			)
		then
			return bad(("%s must be {min, max} degrees within %d"):format(f[1], f[2]))
		end
	end
	if layer.orient ~= nil and not ORIENTS[layer.orient] then
		return bad("orient must be FacingCamera, FacingCameraWorldUp, VelocityParallel or VelocityPerpendicular")
	end
	for _, f in { { "shape", SHAPES }, { "shape_style", SHAPE_STYLES }, { "shape_in_out", SHAPE_IN_OUT } } do
		if layer[f[1]] ~= nil and not f[2][layer[f[1]]] then
			return bad(f[1] .. " is not a ParticleEmitter shape name")
		end
	end
	for _, f in { { "size_start", 0, 40 }, { "halo", 0, 40 }, { "light_emission", 0, 1 }, { "shape_partial", 0, 1 } } do
		local v = layer[f[1]]
		if v ~= nil and not (type(v) == "number" and v >= f[2] and v <= f[3]) then
			return bad(("%s must be a number within %d..%d"):format(f[1], f[2], f[3]))
		end
	end
	for _, f in { "yaw", "arc_start" } do
		local v = layer[f]
		if v ~= nil and not (type(v) == "number" and math.abs(v) <= 360) then
			return bad(f .. " must be degrees within -360..360")
		end
	end
	local sr = layer.speed_range
	if
		sr ~= nil
		and not (
			type(sr) == "table"
			and #sr == 2
			and type(sr[1]) == "number"
			and type(sr[2]) == "number"
			and sr[1] >= 0
			and sr[1] <= sr[2]
			and sr[2] <= 200
		)
	then
		return bad("speed_range must be {min, max} studs/s within 0..200")
	end
	if layer.emit_dir ~= nil and not EMIT_DIRS[layer.emit_dir] then
		return bad("emit_dir must be Top, Bottom, Left, Right, Front or Back")
	end
	if layer.accel ~= nil and not vec3Within(layer.accel, 60) then
		return bad("accel must be {x, y, z} within +-60")
	end
	if layer.att_angles ~= nil and not vec3Within(layer.att_angles, 180) then
		return bad("att_angles must be {rx, ry, rz} degrees within +-180")
	end
	if layer.att_offset ~= nil and not vec3Within(layer.att_offset, 6) then
		return bad("att_offset must be {x, y, z} studs within +-6")
	end
	for _, f in { { "drag", 0, 20 }, { "z_offset", -5, 5 }, { "velocity_inherit", 0, 1 } } do
		local v = layer[f[1]]
		if v ~= nil and not (type(v) == "number" and v >= f[2] and v <= f[3]) then
			return bad(("%s must be a number within %d..%d"):format(f[1], f[2], f[3]))
		end
	end
	for _, f in { { "size_keys", 12, 0, 40 }, { "alpha_keys", 12, 0, 1 }, { "squash_keys", 12, -2, 2 } } do
		if layer[f[1]] ~= nil and not validKeys(layer[f[1]], f[2], f[3], f[4]) then
			return bad(("%s must be <= %d {t, v} keys (t 0..1 rising, v within %d..%d)"):format(f[1], f[2], f[3], f[4]))
		end
	end
	if layer.color_keys ~= nil and not validKeys(layer.color_keys, 8) then
		return bad("color_keys must be 2..8 {t, hex} keys (t 0..1 rising)")
	end
	local fb = layer.flipbook
	if
		fb ~= nil
		and not (
			type(fb) == "table"
			and FLIPBOOK_LAYOUTS[fb.layout]
			and FLIPBOOK_MODES[fb.mode]
			and type(fb.fps) == "number"
			and fb.fps >= 1
			and fb.fps <= 60
		)
	then
		return bad("flipbook must be { layout = Grid2x2|Grid4x4|Grid8x8, mode = Loop|OneShot|PingPong, fps = 1..60 }")
	end
	for _, flag in { "neon", "flat", "hold", "locked_to_part", "aim", "upright" } do
		if layer[flag] ~= nil and type(layer[flag]) ~= "boolean" then
			return bad(flag .. " must be a boolean")
		end
	end
	return nil
end

local function validBeat(beat: any, where: string, seen: { [string]: boolean }): string?
	if type(beat) ~= "table" then
		return where .. ": beat must be a table"
	end
	for field in beat do
		if not BEAT_FIELDS[field] then
			return ("%s: unknown beat field %s"):format(where, tostring(field))
		end
	end
	if not isInt(beat.dur_ms) or beat.dur_ms <= 0 or beat.dur_ms > ProfileSchema.MAX_BEAT_MS then
		return where .. ": dur_ms must be an integer within (0, " .. ProfileSchema.MAX_BEAT_MS .. "]"
	end
	if beat.clip ~= nil and not isKey(beat.clip) then
		return where .. ": bad clip key"
	end
	if beat.loop ~= nil and type(beat.loop) ~= "boolean" then
		return where .. ": loop must be a boolean"
	end
	if type(beat.layers) ~= "table" or #beat.layers == 0 then
		return where .. ": layers must be a non-empty list"
	end
	for _, layer in beat.layers do
		local err = validLayer(layer, beat, seen)
		if err then
			return where .. ": " .. err
		end
	end
	if beat.flare ~= nil then -- periodic idle flare: { every = seconds, beat = beat name | inline layer list }
		local f = beat.flare
		if where ~= "idle" or type(f) ~= "table" or type(f.every) ~= "number" then
			return where .. ": flare is { every, beat } and only on idle"
		end
		if type(f.beat) == "string" then
			if not f.beat:match("^[a-z][a-z0-9_]*$") then
				return where .. ": flare.beat name is not a beat key"
			end
		elseif type(f.beat) == "table" and #f.beat > 0 then
			local dur = 1
			for _, l in f.beat do
				if type(l) == "table" and isInt(l.start_ms) and isInt(l.dur_ms) then
					dur = math.max(dur, l.start_ms + l.dur_ms)
				end
			end
			for _, layer in f.beat do
				local err = validLayer(layer, { dur_ms = dur }, seen)
				if err then
					return where .. ".flare: " .. err
				end
			end
		else
			return where .. ": flare.beat must be a beat name or a non-empty layer list"
		end
	end
	return nil
end

-- Error string or nil.
function ProfileSchema.validate(id: string, profile: any): string?
	if type(profile) ~= "table" or profile.schema ~= ProfileSchema.SCHEMA then
		return "schema must be 2"
	end
	if profile.id ~= id or type(id) ~= "string" or not id:match("^[CRELMS]%d%d$") then
		return "id must match the registry key and ^[CRELMS]%d%d$"
	end
	if type(profile.name) ~= "string" or profile.name == "" then
		return "name missing"
	end
	local p = profile.palette
	if type(p) ~= "table" or not (isHex(p.hot) and isHex(p.mid) and isHex(p.cool)) then
		return "palette needs hot, mid, cool as #RRGGBB"
	end
	local beats = profile.beats
	if type(beats) ~= "table" or next(beats) == nil then
		return "beats missing"
	end
	local seen: { [string]: boolean } = {}
	for name, beat in beats do
		if not ProfileSchema.BEAT_KEYS[name] then
			return "unknown beat " .. tostring(name)
		end
		local err: string?
		if name == "hit" or name == "status" then
			local allowed = if name == "hit" then HIT_KEYS else STATUS_KEYS
			if type(beat) ~= "table" or next(beat) == nil then
				return name .. " must be a table of variants"
			end
			if name == "hit" and beat.normal == nil then
				return "hit.normal is required"
			end
			for variant, b in beat do
				if not allowed[variant] then
					return ("unknown %s variant %s"):format(name, tostring(variant))
				end
				err = validBeat(b, name .. "." .. variant, seen)
				if err then
					return err
				end
			end
		elseif name == "ability" then
			if type(beat) ~= "table" or #beat == 0 then
				return "ability must be a non-empty list"
			end
			for i, b in beat do
				if type(b) ~= "table" or type(b.name) ~= "string" or not b.name:match("^[a-z][a-z0-9_]*$") then
					return ("ability[%d]: name must match ^[a-z][a-z0-9_]*$"):format(i)
				end
				err = validBeat(b, ("ability[%d]"):format(i), seen)
				if err then
					return err
				end
			end
		else
			err = validBeat(beat, name, seen)
			if err then
				return err
			end
		end
	end
	return nil
end

return ProfileSchema
