--!strict
-- C05 Longshot (Common), schema 2, EMITTER-FIRST (W-155). Look only: the server owns every number (the shot, the lock-on
-- target and all damage are the server's; nothing here gates a reward). Source: _work_vfx\dice\C05\study.json +
-- emitter_build.md. Zero meshes: the sniper orb is a pale-lime HardGlow over a lime SoftGlow halo with a Streak comet tail,
-- brackets and the lock reticle are the FxTex_C05_Reticle ring-and-ticks emitter, impact is a soft flash + core bloom + a
-- fan of stretched Star4 sparks. Palette: lime #66FF33 over pale lime / dark green; no white stops.
-- Common: <= 3 roles (layers) and <= 6 emitters per beat, live <= 30, Low keeps <= 2 non-flash layers, flight emitters locked.
local C05 = {}

local PALE, LIME, MID, BASE = "#CFFFB0", "#66FF33", "#3FD41F", "#17A93A"
local BRIGHT = "#EAFFD6" -- near-white lime tint: the sheet's white core without a white stop
local RAMP = { BRIGHT, PALE, LIME } -- core / flash
local BODY = { LIME, MID, BASE } -- halos, sparks (ends dark green so it reads on bright ground)
local DUST = { "#9FD8A0", "#5FA86A", "#3A6E48" } -- green-grey ring, no white/grey donut

C05.schema = 2
C05.id = "C05"
C05.name = "Longshot"
C05.palette = { hot = PALE, mid = LIME, cool = BASE }

local function SOFT(a: number, b: number, c: number)
	return { { 0, a }, { 0.5, b }, { 1, c } }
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

local function dc(
	id: string,
	role: string,
	tex: string,
	tier: string,
	at: number,
	dur: number,
	size: number,
	colors: { string }
)
	return {
		id = id,
		role = role,
		kind = "decal",
		tier = tier,
		texture = "FxTex_" .. tex,
		start_ms = at,
		dur_ms = dur,
		curves = { size = "outCubic", alpha = "linearOut" },
		colors = colors,
		size_studs = { size, 1, size },
		count = 0,
		anchor = "ground",
	}
end

-- Crosshair ring + four ticks that closes in (size_keys from -> to); one particle, camera-facing.
local function reticle(
	id: string,
	tier: string,
	at: number,
	dur: number,
	from: number,
	to: number,
	o: { [string]: any }?
)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_keys = { { 0, from }, { 0.7, to }, { 1, to } },
		rot = { 7, 31 },
		rot_speed = { -40, -15 },
		alpha_keys = SOFT(0.35, 0.3, 1),
		neon = true,
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "CORE", "C05_Reticle", tier, at, dur, from, { LIME, LIME, MID }, "snap", "linearOut", t)
end

-- One hit beat; k grows flash / core / sparks with the enemy (normal 1, heavy 1.5, boss 2.0).
local function hit(sfx: string, durMs: number, k: number, sparks: number, speed: { number })
	return {
		dur_ms = durMs,
		layers = {
			em("hit_flash" .. sfx, "FLASH", "SoftGlow", "low", 0, 40, 1.2 * k, RAMP, "easeOut", "decay", {
				count = 1,
				lifetime = 0.05,
				size_start = 0.8 * k,
				alpha_keys = SOFT(0.3, 0.45, 1),
				neon = true,
			}),
			em("hit_core" .. sfx, "CORE", "SoftGlow", "low", 0, 200, 1.6 * k, BODY, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.2, -- sheet: lime bloom 0.6 to 1.6, 0-200 ms
				size_start = 0.6 * k,
				alpha_keys = { { 0, 0.4 }, { 0.6, 0.65 }, { 1, 1 } },
				neon = true,
			}),
			em(
				"hit_sparks" .. sfx,
				"SPARKS",
				"Star4",
				"low",
				0,
				200,
				0.6 * math.sqrt(k),
				BODY,
				"linearOut",
				"linearOut",
				{
					count = sparks,
					lifetime = 0.2, -- sheet: 6 star sparks over 200 ms, same for every enemy type
					speed_range = speed,
					spread = 180,
					alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
					rot = { 5, 41 }, -- star shapes (no squash / VelocityParallel needles)
					size_keys = { { 0, 0.6 * math.sqrt(k) }, { 0.5, 0.45 * math.sqrt(k) }, { 1, 0.1 } },
					neon = true,
				}
			),
		},
	}
end

C05.beats = {
	-- Idle: brackets breathe around the die over a faint lime halo (4 Neon blocks became one reticle emitter).
	idle = {
		dur_ms = 1389,
		loop = true,
		layers = {
			reticle("idle_brackets", "low", 0, 1389, 2.4, 2.4, {
				rate = 1.4,
				lifetime = 1.6,
				size_start = 2.0,
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 1 } },
			}),
			em("idle_glow", "GLOW", "SoftGlow", "full", 0, 1389, 1.6, BODY, "easeOut", "snap", {
				rate = 2,
				lifetime = 1.6,
				size_start = 1.2,
				alpha_keys = { { 0, 0.8 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	-- Fire (400): brackets close in on the muzzle, a centre dot swells.
	fire = {
		dur_ms = 400,
		layers = {
			reticle("fire_brackets_in", "low", 0, 300, 3.4, 1.4),
			em("fire_centre_dot", "GLOW", "SoftGlow", "full", 0, 400, 1.6, RAMP, "outCubic", "linearOut", {
				count = 2,
				lifetime = 0.4,
				size_start = 0.5,
				alpha_keys = SOFT(0.5, 0.45, 1),
				neon = true,
			}),
		},
	},
	-- Flight: pale-lime head over a lime halo, a long tapered comet tail; all ride the part.
	flight = {
		dur_ms = 170,
		layers = {
			-- Layers.travelScale pins the largest non-SPARKS size to ~1.2-1.44 studs and scales EVERY layer by it: anchors (role CORE) stay <= 1.44; big body/halo/trail ride role SPARKS. Texture coverage: HardGlow solid 27%, SoftGlow faint 41%, Streak 75% x 11%. Live estimate = count + rate*min(life,window) per layer.

			em("flight_core", "CORE", "HardGlow", "low", 0, 170, 1.3, { BRIGHT, PALE, LIME }, "snap", "linearOut", {
				count = 1,
				rate = 30,
				lifetime = 0.12,
				locked_to_part = true,
				squash = 0,
				alpha_keys = { { 0, 0.1 }, { 0.7, 0.2 }, { 1, 0.3 } },
				neon = true,
			}),
			em("flight_glow", "SPARKS", "SoftGlow", "full", 0, 170, 3.0, { LIME, LIME, MID }, "snap", "linearOut", {
				count = 1,
				rate = 30,
				lifetime = 0.15,
				locked_to_part = true,
				size_keys = { { 0, 3.0 }, { 1, 3.0 } },
				alpha_keys = { { 0, 0.25 }, { 0.5, 0.3 }, { 1, 0.35 } },
				neon = true,
			}),
			-- 6 stud tail tapering to ~0, width ~0.6 at the head, behind only
			em("flight_trail", "SPARKS", "StreakClean", "low", 0, 170, 6.0, { LIME, MID, BASE }, "snap", "linearOut", {
				count = 1,
				rate = 50,
				lifetime = 0.18,
				locked_to_part = true,
				att_offset = { 0, 0, 6 },
				emit_dir = "Front",
				speed_range = { 0.2, 0.5 },
				spread = 4,
				size_keys = { { 0, 6.0 }, { 0.9, 5.0 }, { 1, 0.5 } },
				squash = -0.3,
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.9, 0.35 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 400, 1, 6, { 9, 12 }),
		heavy = hit("_heavy", 400, 1.7, 6, { 7, 10 }),
		boss = hit("_boss", 450, 3.4, 6, { 8, 12 }),
	},
	-- Ability 1: the lock-on reticle snaps onto the Strongest target, a lime flash at the lock (look only).
	ability = {
		{
			name = "lock",
			dur_ms = 770,
			layers = {
				reticle("proc_reticle", "low", 0, 770, 6.0, 2.0),
				em("proc_lock_flash", "FLASH", "SoftGlow", "low", 570, 100, 2.4, RAMP, "easeOut", "decay", {
					count = 1,
					lifetime = 0.1,
					size_start = 1.2,
					alpha_keys = SOFT(0.3, 0.45, 1),
					neon = true,
				}),
			},
		},
	},
	-- Status: a faint lime haze on the floor where the shot landed, lifted glow so a short window still draws (R12).
	status = {
		start = {
			dur_ms = 400,
			layers = {
				dc("status_ground_mark", "DECAL", "SoftGlow", "low", 0, 400, 4, BODY),
				dc("status_glow", "DECAL", "SoftGlow", "full", 0, 400, 3, BODY),
			},
		},
	},
	merge = {
		dur_ms = 350,
		layers = {
			em("merge_ring", "RING", "RingThin", "low", 0, 300, 3.2, DUST, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 1.0,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = SOFT(0.15, 0.3, 1),
				neon = true,
			}),
			em("merge_sparks", "SPARKS", "Star4", "low", 0, 350, 0.9, BODY, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.3,
				speed_range = { 5, 8 },
				spread = 180,
				squash = -0.5,
				orient = "VelocityParallel",
				rot = { 5, 41 },
				neon = true,
			}),
			em("merge_glow", "GLOW", "SoftGlow", "full", 0, 300, 3.0, BODY, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 1.2,
				att_offset = { 0, 1.4, 0 },
				alpha_keys = SOFT(0.5, 0.6, 1),
				neon = true,
			}),
		},
	},
	-- Summon (300): the reticle stamps down, a small lime glint pops at the end.
	summon = {
		dur_ms = 300,
		layers = {
			reticle("summon_reticle_stamp", "low", 0, 150, 5.0, 2.4),
			em("summon_glint", "FLASH", "SoftGlow", "low", 150, 150, 1.8, RAMP, "easeOut", "decay", {
				count = 2,
				lifetime = 0.15,
				size_start = 0.8,
				alpha_keys = SOFT(0.3, 0.45, 1),
				neon = true,
			}),
		},
	},
}

return C05
