--!strict
-- TEMPORARY profile for S03 Revenant: a copy of the old M02 profile until this die gets its own VFX pass.
-- S03 Eclipse (Mythic), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (eclipse every 15 s,
-- 5 s window, +50% / +25% bonus); nothing here gates a reward or damage. Source: spec S03-eclipse.md +
-- _work_vfx\dice\S03\study.json, emitter_build.md. Zero meshes: the navy sun disc is a non-neon HardGlow (dark under bright),
-- the gold rim / corona are flat RingThin / RingThick emitters, halos and the lane dim are SoftGlow, the sunburst is a short
-- VelocityParallel Streak fan, embers are Ember, smoke is a short Wisp2.
-- Palette (note hex, no white): #FFE56A pale, #F5C542 gold, #FF9F1C orange, #C2570A / #5A3A08 dark tails, #0B0B1E navy disc /
-- lane dim (never a hard black sun), #4A4A52 hit smoke. No red anywhere (W-097). Mythic: <= 6 layers / <= 6 emitters per beat.
-- Staging: the Eclipse cycle is ability[1] "telegraph" (400 ms), [2] "active" (5000 ms, pulses client-timed), [3] "fade"
-- (500 ms); status start / loop / stop is the Ecl-boosted shot marker; see emitter_build.md for what the wiring must send.
local S03 = {}

local PALE, GOLD, ORANGE, EMBER, BROWN, NAVY, GREY =
	"#FFE56A", "#F5C542", "#FF9F1C", "#C2570A", "#5A3A08", "#0B0B1E", "#4A4A52"
local RAMP = { PALE, GOLD, ORANGE } -- embers, rays, rims
local GLOWC = { GOLD, ORANGE, EMBER } -- glows: bright soft start, orange-ember tail
local HALO = { GOLD, ORANGE, BROWN } -- big halos: end dark gold so they fade without a hard edge
local DARK = { NAVY, NAVY, NAVY } -- sun disc / lane dim
local SMOKE = { ORANGE, EMBER, BROWN } -- warm neon puff: the old non-neon grey read as a black blob at the hit
local RIM = { PALE, GOLD, ORANGE } -- rings keep one bright SOFT stop
local FLASHC = { PALE, GOLD }
local BOOSTC = { GOLD, GOLD, ORANGE } -- boost streaks / rim: no PALE stop, additive overlap blew it out to white

S03.schema = 2
S03.id = "S03"
S03.name = "Revenant"
S03.palette = { hot = PALE, mid = GOLD, cool = NAVY }

-- Floating text label (schema-2 text layer): static text, or the server value from ctx.badgeText when text is nil.
local function tx(id: string, at: number, dur: number, text: string?, color: string, anchor: string, rise: number)
	return {
		id = id,
		role = "BADGE",
		kind = "text",
		tier = "full", -- Low keeps <= 2 non-flash layers: the label is dropped on Low
		start_ms = at,
		dur_ms = dur,
		curves = { size = "backOut", alpha = "snap" },
		colors = { color },
		size_studs = { 2.4, rise, 2.4 },
		count = 0,
		anchor = anchor,
		text = text,
	}
end

local function em(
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
	o: { [string]: any }
)
	local l: { [string]: any } = {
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
	for k, v in o do
		l[k] = v
	end
	return l
end

-- Non-emitter layer (light, screen, decal): size = size_studs, anchor optional.
local function plain(
	id: string,
	role: string,
	kind: string,
	tier: string,
	at: number,
	dur: number,
	size: { number },
	colors: { string },
	sizeC: string,
	alphaC: string,
	o: { [string]: any }?
)
	local l: { [string]: any } = {
		id = id,
		role = role,
		kind = kind,
		tier = tier,
		start_ms = at,
		dur_ms = dur,
		curves = { size = sizeC, alpha = alphaC },
		colors = colors,
		size_studs = size,
		count = 0,
	}
	for k, v in o or {} do
		l[k] = v
	end
	return l
end

local function SOFT(a: number, b: number, c: number)
	return { { 0, a }, { 0.5, b }, { 1, c } }
end

local FLAT = { orient = "VelocityPerpendicular", speed = 0.01, spread = 0 } -- ring that lies flat

local function light(id: string, tier: string, at: number, dur: number, range: number, peak: number, alphaC: string)
	return plain(
		id,
		"LIGHT",
		"light",
		tier,
		at,
		dur,
		{ range, peak, 1 },
		{ GOLD },
		"easeInOut",
		alphaC,
		{ anchor = "die" }
	)
end

-- Flash: SoftGlow (never a Star), tinted to the die colour, transparency never below ~0.3.
local function flash(id: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.5 * s,
		alpha_keys = SOFT(0.35, 0.5, 1),
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "FLASH", "SoftGlow", "low", at, dur, s, FLASHC, "easeOut", "decay", t)
end

local function glow(
	id: string,
	tier: string,
	at: number,
	dur: number,
	s: number,
	colors: { string },
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_keys = { { 0, 0.4 * s }, { 0.4, 0.9 * s }, { 1, s } },
		alpha_keys = SOFT(0.45, 0.6, 1),
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "GLOW", "SoftGlow", tier, at, dur, s, colors, "outCubic", "linearOut", t)
end

-- Flat ring lying on the ground plane (lifted so it does not sink into the floor plate).
local function ring(
	id: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	s0: number,
	s1: number,
	colors: { string },
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		orient = FLAT.orient,
		speed = FLAT.speed,
		spread = FLAT.spread,
		size_keys = { { 0, s0 }, { 1, s1 } },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
		att_offset = { 0, 0.6, 0 },
	}
	for k, v in o or {} do
		t[k] = v
	end
	if t.facing then -- camera-facing ring (a flat one reads edge-on from the board camera)
		t.orient, t.speed, t.spread, t.facing = nil, nil, nil, nil
	end
	return em(id, "RING", tex, tier, at, dur, s1, colors, "outCubic", "linearOut", t)
end

-- The navy sun disc: a round, non-neon HardGlow (squash 0 = a full circle, R17). Sits under additive gold layers.
local function disc(id: string, tier: string, at: number, dur: number, s0: number, s1: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		squash = 0,
		size_keys = { { 0, s0 }, { 0.4, s1 }, { 1, 0.9 * s1 } },
		alpha_keys = { { 0, 0.15 }, { 0.6, 0.25 }, { 1, 1 } },
		neon = false,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "CORE", "HardGlow", tier, at, dur, s1, DARK, "outCubic", "linearOut", t)
end

local function embers(id: string, tier: string, at: number, dur: number, s: number, n: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = n,
		lifetime = 0.3,
		speed_range = { 5, 11 },
		spread = 180,
		drag = 3,
		squash = 0,
		size_keys = { { 0, s }, { 1, 0.15 * s } },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "SPARKS", "Ember", tier, at, dur, s, RAMP, "linearOut", "linearOut", t)
end

-- Hit beat; k = 1 normal, 1.35 heavy, 1.7 boss. Six layers: flash, sunburst rays, glow, flecks, flat ring, short smoke.
-- Point light and nudge are dropped for the cap; the normal hit swaps the rays for the disc remnant.
local function hit(sfx: string, durMs: number, k: number, nFleck: number)
	local ringMs = math.floor(300 + 100 * (k - 1) + 0.5)
	local glowMs = math.floor(280 + 80 * (k - 1) + 0.5)
	local out = {
		dur_ms = durMs,
		layers = {
			flash("hit_flash" .. sfx, 0, 90, 4.2 * k),
			-- sunburst: 4-5 short unequal soft rays out of the core, short (the draft shows 14; fewer reads cleaner on a phone)
			em("hit_core" .. sfx, "CORE", "Streak", "low", 0, 200, 1.5 * k, RAMP, "linearOut", "linearOut", {
				count = if k >= 1.7 then 2 else 3,
				lifetime = 0.3,
				speed_range = { 2.5 * k, 7 * k },
				spread = 180,
				drag = 4,
				squash = -0.85,
				orient = "VelocityParallel",
				size_keys = { { 0, 0.8 * k }, { 0.5, 0.5 * k }, { 1, 0.2 } },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			}),
			glow("hit_glow" .. sfx, "low", 20, glowMs, 4.6 * k, GLOWC, { size_start = 1.2 * k }),
			embers("hit_flecks" .. sfx, "full", 20, 280, 0.7 * k, nFleck, {
				lifetime = 0.3,
				speed_range = { 5 * k * (if k >= 1.7 then 0.8 else 1), 12 * k * (if k >= 1.7 then 0.8 else 1) },
				accel = { 0, -8, 0 },
			}),
			ring("hit_ring" .. sfx, "RingThick", "full", 40, ringMs, 0.4, 6.0 * k, { GOLD, GOLD, ORANGE }, {
				lifetime = ringMs / 1000,
				facing = true,
				att_offset = { 0, 0, 0 },
				alpha_keys = { { 0, 0.15 }, { 0.6, 0.25 }, { 1, 1 } },
			}),
			em(
				"hit_smoke" .. sfx,
				"SMOKE-DUST",
				"Wisp2",
				"full",
				50,
				math.min(300, durMs - 50),
				1.8 * k,
				SMOKE,
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.45,
					speed_range = { 0.3, 1.2 },
					spread = 180,
					rot = { 0, 360 },
					size_keys = { { 0, 0.8 * k }, { 0.5, 1.6 * k }, { 1, 1.0 } },
					alpha_keys = { { 0, 0.45 }, { 0.6, 0.6 }, { 1, 1 } },
					neon = true,
				}
			),
		},
	}
	return out
end

local UP = { 0, 0.9, 0 }

S03.beats = {
	-- Idle (4000 loop): two counter-rotating flat gold orbit rings (6.0 / 5.2 studs, the sheet sizes), a soft core glow, sparse embers, a light.
	idle = {
		dur_ms = 4000,
		loop = true,
		layers = {
			light("idle_light", "full", 0, 4000, 5.0, 0.45, "pulse"),
			em("idle_ring_a", "RING", "RingThin", "low", 0, 4000, 6.0, { GOLD, ORANGE, ORANGE }, "linearOut", "snap", {
				count = 1,
				rate = 0.5, -- ~1 long-lived ring, replaced as it ends
				lifetime = 2,
				size_start = 6.0,
				flat = true,
				orient = FLAT.orient,
				speed = FLAT.speed,
				spread = FLAT.spread,
				rot = { 11, 37 },
				rot_speed = { 0, 0 },
				att_offset = { 0, 1, 0 },
				alpha_keys = SOFT(0.5, 0.5, 0.6),
			}),
			em("idle_ring_b", "RING", "RingThin", "low", 0, 4000, 5.2, { ORANGE, ORANGE, GOLD }, "linearOut", "snap", {
				count = 1,
				rate = 0.5,
				lifetime = 2,
				size_start = 5.2,
				flat = true,
				orient = FLAT.orient,
				speed = FLAT.speed,
				spread = FLAT.spread,
				rot = { 23, 59 },
				rot_speed = { 0, 0 },
				att_offset = { 0, 1.1, 0 },
				alpha_keys = SOFT(0.55, 0.55, 0.65),
			}),
			em("idle_core_glow", "GLOW", "SoftGlow", "full", 0, 4000, 2.4, GLOWC, "linearOut", "snap", {
				count = 1,
				rate = 0.5,
				lifetime = 2,
				size_start = 2.4,
				flat = true,
				att_offset = { 0, 1, 0 },
				alpha_keys = SOFT(0.8, 0.7, 0.8),
			}),
			em("idle_embers", "SPARKS", "Ember", "full", 0, 4000, 0.4, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 1.5,
				lifetime = 1.8,
				speed_range = { 0.3, 0.9 },
				spread = 180,
				squash = 0,
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 0.4 }, { 1, 0.12 } },
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
			}),
		},
	},
	-- Fire (180): six embers gather in (0-120), the sun flare peaks at 60, the navy disc forms (60-180), the bolt leaves.
	fire = {
		dur_ms = 180,
		layers = {
			em("fire_gather", "SPARKS", "Ember", "low", 0, 120, 0.7, RAMP, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.12,
				speed_range = { 4, 8 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1.6, 0 },
				squash = 0,
				alpha_keys = { { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } },
			}),
			flash("fire_flare", 60, 120, 2.4, { att_offset = { 0, 1, 0 } }),
			disc("fire_disc", "low", 60, 95, 0.6, 1.4, { att_offset = { 0, 1, 0 } }),
			glow("fire_glow", "full", 0, 150, 2.6, GLOWC, {
				att_offset = { 0, 1, 0 },
				size_start = 1.0,
				lifetime = 0.15,
				count = 1,
			}),
			light("fire_light", "full", 0, 180, 5.0, 1.0, "easeOut"),
		},
	},
	-- Flight (300): navy disc head + gold rim + halo on the orb (locked, steady), ember comet left in the world (Back only).
	flight = {
		dur_ms = 300,
		layers = {
			em("flight_disc", "CORE", "M02_Disc", "low", 0, 270, 1.4, DARK, "snap", "linearOut", {
				count = 1,
				rate = 50,
				lifetime = 0.08,
				size_start = 1.4,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0 }, { 0.7, 0 }, { 1, 1 } },
				neon = false,
			}),
			em("flight_rim", "SPARKS", "RingThick", "full", 0, 300, 1.9, { GOLD, GOLD, GOLD }, "snap", "linearOut", {
				count = 1,
				rate = 6,
				lifetime = 0.2,
				neon = false,
				size_start = 2.0,
				locked_to_part = true,
				alpha_keys = { { 0, 0 }, { 0.8, 0.05 }, { 1, 1 } },
			}),
			em(
				"flight_halo",
				"SPARKS",
				"SoftGlow",
				"full",
				0,
				300,
				3.6,
				{ ORANGE, ORANGE, ORANGE },
				"snap",
				"linearOut",
				{
					neon = true,
					count = 1,
					rate = 20,
					lifetime = 0.25,
					size_keys = { { 0, 5.2 }, { 1, 4.8 } },
					locked_to_part = true,
					alpha_keys = { { 0, 0.4 }, { 1, 0.6 } },
				}
			),
			em(
				"flight_comet",
				"SPARKS",
				"StreakRev",
				"low",
				0,
				300,
				2.6,
				{ GOLD, ORANGE, BROWN },
				"linearOut",
				"linearOut",
				{
					count = 1,
					rate = 36,
					lifetime = 0.4,
					speed_range = { 0.2, 0.5 },
					spread = 0,
					squash = 0,
					size_keys = { { 0, 6 }, { 1, 0.6 } }, -- live-tuned: fat at the head, tapers to nothing
					orient = "VelocityParallel",
					aim = true,
					att_offset = { 0, 0, 2.6 },
					emit_dir = "Front",
					alpha_keys = { { 0, 0.65 }, { 1, 1 } },
				}
			),
			em("flight_embers", "SPARKS", "Ember", "full", 0, 300, 0.8, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 16,
				lifetime = 0.5,
				speed_range = { 0.5, 2 },
				spread = 25,
				emit_dir = "Back",
				att_offset = { 0, 0, 1.0 }, -- live-tuned: no spawn dot in the disc centre
				squash = 0,
				size_keys = { { 0, 0.3 }, { 1, 0.15 } },
				alpha_keys = { { 0, 0.05 }, { 0.5, 0.25 }, { 1, 1 } },
			}),
		},
	},
	hit = {
		normal = hit("", 340, 1, 4),
		heavy = hit("_heavy", 400, 1.35, 5),
		boss = hit("_boss", 550, 1.7, 6),
	},
	ability = {
		-- [1] telegraph (400): the lane dims and one gold ring runs out from the die to the corona radius.
		{
			name = "telegraph",
			dur_ms = 400,
			layers = {
				em("tele_dim", "SMOKE-DUST", "SoftGlow", "low", 0, 400, 12, DARK, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.4,
					size_start = 6,
					flat = true,
					att_offset = { 0, 0.8, 0 },
					alpha_keys = { { 0, 0.9 }, { 0.5, 0.85 }, { 1, 1 } },
					neon = false,
				}),
				ring("tele_expand", "Shockwave", "low", 0, 400, 1.0, 18, RIM, { lifetime = 0.4 }),
				glow("tele_glow", "full", 0, 400, 4.0, GLOWC, { att_offset = UP, count = 1 }),
			},
		},
		-- [2] active (5000): held corona rim + halo over the lane, a ring pulse every second, drifting embers, the lane dim, an
		-- opening flare and the gold tint. act_light (cap) and act_nudge (folded into act_tint) are not separate layers.
		{
			name = "active",
			dur_ms = 5000,
			layers = {
				em("act_rim", "RING", "M02_CoronaRing2", "low", 0, 5000, 18, BOOSTC, "linearOut", "snap", {
					count = 1,
					rate = 1, -- ~2 overlap stays gold (was 6 additive rings clamped to cream)
					light_emission = 0.5,
					lifetime = 2,
					size_start = 17,
					flat = true,
					orient = FLAT.orient,
					speed = FLAT.speed,
					spread = FLAT.spread,
					rot = { 11, 37 },
					rot_speed = { 0, 0 },
					att_offset = { 0, 0.6, 0 },
					alpha_keys = SOFT(0.55, 0.6, 0.8),
				}),
				em("act_halo", "GLOW", "SoftGlow", "low", 0, 5000, 21.2, HALO, "linearOut", "snap", {
					count = 1,
					rate = 1,
					lifetime = 2,
					size_start = 20.2,
					flat = true,
					att_offset = { 0, 0.5, 0 },
					alpha_keys = SOFT(0.6, 0.7, 0.9),
				}),
				em(
					"act_pulse",
					"RING",
					"M02_CoronaRing2",
					"full",
					0,
					5000,
					19.2,
					{ GOLD, GOLD, ORANGE },
					"outCubic",
					"linearOut",
					{
						count = 1,
						rate = 0.5,
						lifetime = 2,
						size_start = 18,
						flat = true,
						orient = FLAT.orient,
						speed = FLAT.speed,
						spread = FLAT.spread,
						att_offset = { 0, 0.7, 0 },
						alpha_keys = { { 0, 0.05 }, { 0.5, 0.15 }, { 1, 1 } },
					}
				),
				em("act_drift", "SPARKS", "Ember", "full", 0, 5000, 0.6, RAMP, "linearOut", "linearOut", {
					count = 2,
					rate = 4,
					lifetime = 1.5,
					speed_range = { 1.5, 4 },
					spread = 180,
					accel = { 0, 2, 0 },
					squash = 0,
					att_offset = UP,
					size_keys = { { 0, 0.4 }, { 0.5, 0.7 }, { 1, 0.15 } },
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.35 }, { 1, 1 } },
				}),
				em("act_dim", "SMOKE-DUST", "SoftGlow", "full", 0, 5000, 17.1, DARK, "linearOut", "snap", {
					count = 1,
					rate = 1,
					lifetime = 2,
					size_start = 14.4,
					flat = true,
					att_offset = { 0, 0.7, 0 },
					alpha_keys = SOFT(0.88, 0.85, 0.9),
					neon = false,
				}),
				flash("act_open_flare", 0, 120, 4.0, { att_offset = UP }),
				plain("act_tint", "SCREEN", "screen", "full", 0, 500, { 0.25, 0.08, 0.25 }, { GOLD }, "pulse", "pulse"),
			},
		},
		-- [3] fade (500): corona, halo, dim and drift die away together.
		{
			name = "fade",
			dur_ms = 500,
			layers = {
				ring("fade_rim", "RingThick", "low", 0, 500, 5, 6, RIM, {
					lifetime = 0.5,
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } },
				}),
				glow("fade_halo", "low", 0, 500, 5.5, HALO, {
					lifetime = 0.5,
					flat = true,
					att_offset = { 0, 0.5, 0 },
					size_keys = { { 0, 5 }, { 1, 5.5 } },
					alpha_keys = SOFT(0.6, 0.8, 1),
				}),
				em("fade_dim", "SMOKE-DUST", "SoftGlow", "full", 0, 500, 12, DARK, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.5,
					size_start = 12,
					flat = true,
					att_offset = { 0, 0.7, 0 },
					alpha_keys = SOFT(0.88, 0.92, 1),
					neon = false,
				}),
				embers("fade_drift", "full", 0, 500, 0.6, 3, {
					lifetime = 0.5,
					speed_range = { 1, 3 },
					accel = { 0, 2, 0 },
					att_offset = UP,
				}),
			},
		},
		-- [4] boost_up (500, at ctx.cf on the enemy of a +50% shot, rec.Ecl without Eb) and [5] boost_up_boss (500, +25%, rec.Eb):
		-- the "+N%" label plate never renders (R15), so the number reads as rising gold streaks: three on a normal enemy,
		-- one small on a boss. Cosmetic; the bonus itself is the server's.
		{
			name = "boost_up",
			dur_ms = 700,
			layers = {
				tx("boost_label", 0, 700, "+50%", GOLD, "enemy", 0.9),
				em("boost_rise", "CORE", "Streak", "low", 0, 500, 3.2, BOOSTC, "linearOut", "linearOut", {
					light_emission = 0.6,
					count = 3,
					lifetime = 0.7,
					speed_range = { 4, 7 },
					spread = 14,
					emit_dir = "Top",
					squash = -0.8,
					orient = "VelocityParallel",
					att_offset = UP,
					alpha_keys = { { 0, 0.35 }, { 0.5, 0.5 }, { 1, 1 } },
				}),
				ring("boost_ring", "RingThin", "full", 0, 500, 0.8, 3.0, RIM, { lifetime = 0.5 }),
				glow("boost_glow", "full", 0, 400, 3.2, GLOWC, { att_offset = UP, lifetime = 0.4 }),
			},
		},
		{
			name = "boost_up_boss",
			dur_ms = 700,
			layers = {
				tx("boost_label_boss", 0, 700, "+25%", GOLD, "enemy", 0.9),
				em("boost_rise_boss", "CORE", "Streak", "low", 0, 500, 3.4, BOOSTC, "linearOut", "linearOut", {
					light_emission = 0.6,
					count = 2,
					lifetime = 0.7,
					speed_range = { 3.5, 5 },
					spread = 8,
					emit_dir = "Top",
					squash = -0.8,
					orient = "VelocityParallel",
					att_offset = UP,
					alpha_keys = { { 0, 0.35 }, { 0.5, 0.5 }, { 1, 1 } },
				}),
				ring("boost_ring_boss", "RingThin", "full", 0, 500, 1.0, 3.6, RIM, { lifetime = 0.5 }),
				glow("boost_glow_boss", "full", 0, 400, 3.8, GLOWC, { att_offset = UP, lifetime = 0.4 }),
			},
		},
	},
	-- Status: the enemy marker of an Ecl-boosted shot (plays at ctx.cf, so everything is lifted). The +N% badge never renders
	-- (R15), so the read is flash + glow + ground ring + motes; the number stays on the HP-bar popup.
	status = {
		start = {
			dur_ms = 600,
			layers = {
				tx("st_label", 60, 540, nil, GOLD, "enemy", 0.9),
				flash("st_flash", 0, 220, 1.8, { att_offset = UP }),
				glow(
					"st_glow",
					"low",
					0,
					500,
					2.4,
					GLOWC,
					{ att_offset = UP, count = 1, size_start = 1.0, lifetime = 0.5 }
				),
				plain("st_ring", "RING", "decal", "low", 0, 500, { 3.0, 1, 3.0 }, { GOLD }, "outCubic", "snap", {
					anchor = "ground",
					texture = "FxTex_RingThin",
				}),
				embers("st_motes", "full", 40, 560, 0.5, 2, {
					lifetime = 0.5,
					speed_range = { 1, 3 },
					accel = { 0, 1.5, 0 },
					att_offset = UP,
				}),
			},
		},
		loop = {
			dur_ms = 2000,
			loop = true,
			layers = {
				em("st_glow_loop", "GLOW", "SoftGlow", "low", 0, 2000, 1.8, GLOWC, "outCubic", "linearOut", {
					count = 1, -- one marker glow per 2 s loop
					lifetime = 2,
					size_start = 1.4,
					att_offset = UP,
					alpha_keys = SOFT(0.7, 0.75, 1),
				}),
				-- ring as a flat emitter: a decal plays once per beat and left the loop empty after about 1 s
				em(
					"st_ring_loop",
					"RING",
					"RingThin",
					"low",
					0,
					2000,
					3.0,
					{ GOLD, GOLD, ORANGE },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 2,
						size_start = 1.2,
						orient = FLAT.orient,
						speed = FLAT.speed,
						spread = FLAT.spread,
						att_offset = { 0, 0.3, 0 },
						alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
					}
				),
				embers("st_motes_loop", "full", 0, 2000, 0.5, 1, {
					rate = 2,
					lifetime = 1.0,
					speed_range = { 0.5, 1.5 },
					accel = { 0, 1.5, 0 },
					att_offset = UP,
				}),
			},
		},
		stop = {
			dur_ms = 300,
			layers = {
				plain(
					"st_ring_end",
					"RING",
					"decal",
					"low",
					0,
					300,
					{ 3.0, 1, 3.0 },
					{ GOLD },
					"easeOut",
					"linearOut",
					{
						anchor = "ground",
						texture = "FxTex_RingThin",
					}
				),
				glow(
					"st_end_glow",
					"full",
					0,
					250,
					1.8,
					GLOWC,
					{ att_offset = UP, count = 1, size_start = 1.0, lifetime = 0.25 }
				),
			},
		},
	},
	-- Merge (1400): flare 0-120, the navy disc forms (120-900) under the gold bloom, ground ring, embers, tint, echo ring 900+.
	-- Dust, sparks, motes, ground ring, light and the pillar mesh are dropped (6-layer cap).
	merge = {
		dur_ms = 1400,
		layers = {
			flash("merge_flare", 0, 120, 3.6, { att_offset = { 0, 1.4, 0 } }),
			disc("merge_disc", "low", 120, 600, 0.8, 2.6, { att_offset = { 0, 1.4, 0 } }),
			glow("merge_bloom", "low", 120, 700, 10.0, { GOLD, ORANGE, ORANGE }, {
				att_offset = { 0, 1.4, 0 },
				lifetime = 0.7,
				size_keys = { { 0, 3 }, { 0.6, 9 }, { 1, 10 } },
				alpha_keys = SOFT(0.25, 0.35, 1),
			}),
			ring("merge_ring", "M02_CoronaRing2", "full", 0, 500, 0.8, 4.6, RIM, { lifetime = 0.5 }),
			ring(
				"merge_ring2",
				"M02_CoronaRing2",
				"full",
				900,
				500,
				1.0,
				7.0,
				{ GOLD, ORANGE, BROWN },
				{ lifetime = 0.5 }
			),
			embers("merge_embers", "full", 0, 900, 0.6, 6, {
				lifetime = 1.0,
				speed_range = { 3, 9 },
				att_offset = { 0, 1.2, 0 },
			}),
			plain("merge_tint", "SCREEN", "screen", "full", 200, 600, { 0.25, 0.05, 0.25 }, { GOLD }, "pulse", "pulse"),
		},
	},
	-- Summon (550): the navy disc pops in (back-out), gold flat corona ring, 8 embers, glow, light.
	summon = {
		dur_ms = 550,
		layers = {
			disc("sum_disc_pop", "low", 0, 400, 0.5, 1.2, {
				alpha_keys = { { 0, 0.15 }, { 0.35, 0.3 }, { 1, 1 } },
				att_offset = { 0, 1.4, 0 },
			}),
			ring("sum_corona", "M02_CoronaRing2", "low", 0, 400, 0.5, 5.0, BOOSTC, {
				alpha_keys = { { 0, 0.3 }, { 0.35, 0.55 }, { 1, 1 } },
				lifetime = 0.4,
			}),
			embers("sum_sparks", "full", 0, 350, 0.6, 4, {
				lifetime = 0.5,
				speed_range = { 3, 8 },
				att_offset = { 0, 1.2, 0 },
			}),
			glow("sum_glow", "full", 0, 350, 3.2, GLOWC, { att_offset = { 0, 1.1, 0 } }),
			light("sum_light", "full", 0, 500, 6.0, 1.2, "easeOut"),
		},
	},
}

return S03
