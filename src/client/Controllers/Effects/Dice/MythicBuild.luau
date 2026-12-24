--!strict
-- Layer builders of the Mythic identity profiles M01-M04 (docs/_archive/DICE_IDENTITY_VFX_BUILD_MYTHIC.md). Pure data on top of W1CommonsBuild.em /
-- W1GrandBuild: the idle pieces (one steady decal-type layer, one gentle stream, the ground light pool), the windup and the aimed flight
-- every Mythic shares in shape (each die passes its own sprites and colours).
local B = require(script.Parent.W1CommonsBuild)
local FxMeshes = require(script.Parent.Parent.FxMeshes)
local em = B.em

local X = {}

local function merge(base: { [string]: any }, o: { [string]: any }?): { [string]: any }
	for k, v in o or {} do
		base[k] = v
	end
	return base
end

-- One steady idle element (role RING / GLOW / CORE, no drift): becomes ONE particle under IdleRegistry. `a` = mid transparency (1 = invisible).
-- flat = lies on the floor; spin = deg/s in place.
function X.steady(id, role, tex, tier, size, colors, off, a, flat, spin, o)
	local l = {
		rate = 1,
		lifetime = 2,
		size_start = size,
		att_offset = off,
		alpha_keys = { { 0, 1 }, { 0.25, a }, { 0.75, a }, { 1, 1 } },
		neon = true,
		hold = true,
	}
	if flat then
		l.orient = "VelocityPerpendicular"
		l.emit_dir = "Top"
	end
	if spin and spin ~= 0 then
		l.rot_speed = { spin, spin }
	end
	return em(id, role, tex, tier, 0, 2000, size, colors, "linearOut", "linearOut", merge(l, o))
end

-- Ground light pool (O-032): steady GLOW layer authored at lobby size, scaled by IdleRegistry.poolScale.
function X.pool(id, size, colors, off, a)
	return X.steady(
		id,
		"GLOW",
		"SoftGlow",
		"full",
		size,
		colors,
		off or { 0, -1.9, 0 },
		a or 0.62,
		true,
		0,
		{ pool = true }
	)
end

-- A gentle stream (rate x lifetime = live particles).
function X.stream(id, role, tex, tier, size, colors, rate, life, speed, o)
	return em(
		id,
		role,
		tex,
		tier,
		0,
		2000,
		size,
		colors,
		"linearOut",
		"linearOut",
		merge({
			rate = rate,
			lifetime = life,
			speed = speed,
			spread = 25,
			emit_dir = "Top",
			neon = true,
			hold = true,
		}, o)
	)
end

-- One modelled prop of a clip (ClipData/<ID>, motion from PropMotion): `p` prefixes the layer id.
function X.prop(p: string, track: string, role: string, mesh: string, tier: string, dur: number, o: { [string]: any }?)
	local size = FxMeshes[mesh].Size
	return merge({
		id = p .. "_" .. track,
		role = role,
		kind = "mesh",
		tier = tier,
		start_ms = 0,
		dur_ms = dur,
		curves = { size = "snap", alpha = "snap" },
		colors = { "#FFFFFF" },
		size_studs = { size.X, size.Y, size.Z },
		count = 0,
		mesh = mesh,
		clip_track = track,
		neon = false,
	}, o)
end

-- Ribbon behind a prop of the same clip.
function X.ribbon(p: string, track: string, from: string, to: string, width: number, life: number, dur: number)
	return {
		id = p .. "_" .. track .. "_ribbon",
		role = "TRAIL",
		kind = "trail",
		tier = "full",
		start_ms = 0,
		dur_ms = dur,
		lifetime = life,
		curves = { size = "linearOut", alpha = "linearOut" },
		colors = { from, to },
		size_studs = { width, 1, 1 },
		count = 0,
		clip_track = track,
	}
end

-- Column of light standing on `floor` (camera-facing LightShaft, `size` studs tall).
function X.shaft(id: string, tier: string, at: number, life: number, size: number, colors: { string }, floor: number)
	return em(id, "GLOW", "LightShaft", tier, at, life, size, colors, "outCubic", "decay", {
		count = 1,
		lifetime = life / 1000,
		size_start = size * 0.75,
		att_offset = { 0, math.min(6, floor + size * 0.46), 0 }, -- layer offsets stop at 6 studs
		alpha_keys = { { 0, 0.55 }, { 0.2, 0.15 }, { 0.6, 0.4 }, { 1, 1 } },
		neon = true,
	})
end

-- Windup (0.15-0.25 s): a flare on the die and a few chips.
function X.fire(p: string, glow: { string }, chip: string, off: { number })
	return {
		dur_ms = 250,
		layers = {
			em(p .. "_fire_flare", "FLASH", "SoftGlow", "low", 0, 150, 2.4, glow, "easeOut", "decay", {
				count = 1,
				lifetime = 0.15,
				size_start = 1.0,
				att_offset = off,
				neon = true,
			}),
			em(p .. "_fire_chips", "SPARKS", chip, "full", 0, 250, 0.3, glow, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.25,
				speed = 4,
				spread = 180,
				att_offset = off,
				neon = true,
			}),
		},
	}
end

-- Aimed flight (0.35 s): a hot head, a widening stream tail (aimed Front, tail offset behind the head: memory vfx-trail-orientation-rule)
-- and chips falling off the back.
function X.flight(p: string, head: string, stream: string, chip: string, ramp: { string }, hot: { string })
	return {
		dur_ms = 400,
		layers = {
			em(p .. "_fl_head", "CORE", head, "low", 0, 350, 2.4, hot, "snap", "linearOut", {
				count = 1,
				size_start = 2.4,
				z_offset = 0.6,
				rate = 20,
				lifetime = 0.25,
				speed = 1.5,
				emit_dir = "Front",
				orient = "VelocityParallel",
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
				neon = true,
			}),
			B.flightRibbon(p, { ramp[2], ramp[3] }, 0.85),
			em(p .. "_fl_stream", "TRAIL", stream, "full", 0, 350, 2.4, ramp, "outCubic", "linearOut", {
				count = 1,
				rate = 24,
				lifetime = 0.3,
				speed = 0.4,
				size_start = 1.4,
				squash = -0.4,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 2.4 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em(p .. "_fl_chips", "SPARKS", chip, "full", 0, 350, 0.3, ramp, "linearOut", "linearOut", {
				count = 1,
				rate = 14,
				lifetime = 0.35,
				speed = 1,
				spread = 25,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = true,
				neon = true,
			}),
		},
	}
end

-- Stretch every non-idle beat of a finished profile so its layers fit (start_ms + dur_ms <= dur_ms): the authors state layer timing, the
-- beat length follows. Idle beats keep their authored 2000 ms loop.
function X.fit(profile: { [string]: any })
	local function one(beat: { [string]: any })
		for _, l in beat.layers do
			beat.dur_ms = math.max(beat.dur_ms, l.start_ms + l.dur_ms)
		end
	end
	local b = profile.beats
	for _, name in { "fire", "flight", "merge", "summon" } do
		one(b[name])
	end
	for _, v in b.hit do
		one(v)
	end
	for _, beat in b.ability do
		one(beat)
	end
end

return X
