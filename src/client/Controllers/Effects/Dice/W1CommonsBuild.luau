--!strict
-- Layer builders shared by the World 1 Common profiles C01-C03 (pure data, no Instances). Colours, beats and the kit
-- effects each beat copies live in the profile; this module only fills the schema-2 boilerplate.
local W1CommonsBuild = {}

export type Layer = { [string]: any }

-- Emitter layer. o = extra fields (count, rate, lifetime, speed, spread, squash, rot, orient, alpha_keys, att_offset ...).
function W1CommonsBuild.em(
	id: string,
	role: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	colors: { string },
	sizeC: string,
	alphaC: string,
	o: Layer?
): Layer
	local l: Layer = {
		id = id,
		role = role,
		kind = "emitter",
		tier = tier,
		texture = "FxTex_" .. tex,
		start_ms = at,
		dur_ms = dur,
		curves = { size = sizeC, alpha = alphaC },
		colors = colors,
		size_studs = { size, size, size },
		count = 0,
	}
	for k, v in o or {} do
		l[k] = v
	end
	return l
end

-- Flat ground decal (aspect = depth / width) at the effect's ground point.
function W1CommonsBuild.decal(
	id: string,
	tex: string,
	tier: string,
	dur: number,
	w: number,
	d: number,
	color: string
): Layer
	return {
		id = id,
		role = "DECAL",
		kind = "decal",
		tier = tier,
		texture = "FxTex_" .. tex,
		start_ms = 0,
		dur_ms = dur,
		curves = { size = "outCubic", alpha = "snap" },
		colors = { color },
		size_studs = { w, 1, d },
		count = 0,
		anchor = "ground",
	}
end

-- One short light flash (range, brightness <= 10).
function W1CommonsBuild.light(
	id: string,
	tier: string,
	at: number,
	dur: number,
	range: number,
	bright: number,
	color: string
): Layer
	return {
		id = id,
		role = "LIGHT",
		kind = "light",
		tier = tier,
		start_ms = at,
		dur_ms = dur,
		curves = { size = "linearOut", alpha = "decay" },
		colors = { color },
		size_studs = { range, bright, 1 },
		count = 0,
		anchor = "die",
	}
end

-- Keep two emitters on the low tier. The optional motif replaces the generic
-- plate or glow so a merge stays legible even when several dice change at once.
function W1CommonsBuild.merge(
	p: string,
	ramp: { string },
	glint: string,
	mote: string,
	ring: string?
): { [string]: any }
	local em = W1CommonsBuild.em
	return {
		dur_ms = 350,
		layers = {
			em(
				p .. "_merge_ring",
				"RING",
				ring or "RingThin",
				"low",
				0,
				300,
				if ring then 5.2 else 4,
				ramp,
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.3,
					att_offset = { 0, if ring then -1.85 else 1.8, 0 },
					speed = if ring then 0.01 else nil,
					size_start = if ring then 2.8 else nil,
					rot_speed = if ring then { 120, 120 } else nil,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}
			),
			em(
				p .. "_merge_sparks",
				"SPARKS",
				mote,
				"low",
				0,
				350,
				0.4,
				{ glint, ramp[1], ramp[3] },
				"linearOut",
				"linearOut",
				{
					count = 4,
					lifetime = 0.4,
					speed = 6,
					drag = if ring then 4 else nil,
					att_offset = if ring then { 0, 1.9, 0 } else nil,
					spread = 180,
					neon = true,
				}
			),
		},
	}
end

function W1CommonsBuild.summon(p: string, ramp: { string }, mote: string, emblem: string?): { [string]: any }
	local em = W1CommonsBuild.em
	return {
		dur_ms = 300,
		layers = {
			em(p .. "_sum_glow", "GLOW", emblem or "SoftGlow", "low", 0, 300, 2.4, ramp, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				alpha_keys = if emblem then { { 0, 0.1 }, { 0.45, 0.2 }, { 1, 1 } } else { { 0, 0.5 }, { 1, 1 } },
				att_offset = if emblem then { 0, 2.15, 0 } else nil,
				emit_dir = if emblem then "Top" else nil,
				speed = if emblem then 1.5 else nil,
				orient = if emblem then "FacingCameraWorldUp" else nil,
				neon = true,
			}),
			em(p .. "_sum_sparks", "SPARKS", mote, "low", 0, 300, 0.4, ramp, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.4,
				speed = if emblem then 7 else 2.5,
				emit_dir = if emblem then "Top" else nil,
				drag = if emblem then 5 else nil,
				att_offset = if emblem then { 0, 1.9, 0 } else nil,
				spread = 60,
				neon = true,
			}),
		},
	}
end

-- The carrier traverses a short lane in just a few frames. A ribbon joins its sampled positions
-- even when the particle stream has only emitted once before impact.
function W1CommonsBuild.flightRibbon(prefix: string, colors: { string }, width: number): Layer
	return {
		id = prefix .. "_fl_ribbon",
		role = "TRAIL",
		kind = "trail",
		tier = "low",
		start_ms = 0,
		dur_ms = 400,
		lifetime = 0.13,
		curves = { size = "linearOut", alpha = "linearOut" },
		colors = colors,
		size_studs = { width, 1, 1 },
		count = 0,
	}
end

return W1CommonsBuild
