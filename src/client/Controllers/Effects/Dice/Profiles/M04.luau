--!strict
-- M04 Astral (Mythic), schema 2, EMITTER-FIRST (W-155/W-195): look only, the server owns every number (5x singularity, 10%
-- crit, damage); nothing here gates a reward or damage. Source: spec M04-astral.md + _work_vfx\dice\M04\study.json,
-- emitter_build.md. Zero meshes: the 4-point star is the Star4 texture, every glow is SoftGlow, rings are flat RingThin /
-- RingThick emitters, the crit rays and the lane sweep are Streaks (VelocityParallel), the summon pillar is an upward Streak.
-- Identity (2026-12 revamp pilot, ref M01_reference_sheet.png): a glowing RED and a glowing BLUE energy orb orbit the die with
-- thin light trails. The idle beat is the baked clip M04_idle (ClipData\M04: two looping orbit tracks driven by FxAnimPlayer);
-- the trails and orb halos ride the orb parts (full tier only; reduced motion = static orbs, no trails). Every other beat keeps
-- its trigger and layer shape, recoloured red / blue. Palette: #FF8A92 hot red, #FF3B4A red, #2F7DFF blue, #0A1F7A navy
-- (dark smoke / glow tails only, never a body colour). Mythic: <= 6 layers and <= 6 emitters per beat, Low keeps <= 2 non-flash layers.
-- Staging: the crit is ability[1] "crit" (on the struck enemy), the lane sweep ability[2] "sweep" (needs a cf looking down the
-- lane), singularity start / loop / end are ability[3..5]; see emitter_build.md for what the wiring must send.
local M04 = {}

local HOT, RED, BLU, NAVY = "#FF8A92", "#FF3B4A", "#2F7DFF", "#0A1F7A"
local ICE = "#8CC4FF"
local LIGHTC = "#9B4DFF" -- the point light blends the two orbs
local RAMP = { HOT, RED, BLU } -- stars, motes, streaks
local GLOWC = { HOT, BLU, BLU } -- glows: bright soft start, violet tail
local DEEP = { RED, BLU, NAVY } -- crit / boss glow: ends indigo
local SMOKE = { BLU, NAVY, NAVY } -- dark under the additive layers (bright-ground read)
local RIM = { HOT, BLU, BLU } -- rings keep one bright SOFT stop
local FLASHC = { HOT, RED }

M04.schema = 2
M04.id = "M04"
M04.name = "Twin Void"
M04.palette = { hot = HOT, mid = BLU, cool = NAVY }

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

-- Non-emitter layer (light, screen): size = size_studs, anchor optional.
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
		{ LIGHTC },
		"easeInOut",
		alphaC,
		{ anchor = "die" }
	)
end

-- Orbiting orb: a neon Fx_Orb on a clip track (motion baked in ClipData\M04); `halo` = glow size around it (FxAnimPlayer).
local function orb(id: string, color: string)
	return plain(id, "CORE", "mesh", "low", 0, 2000, { 1.7, 1.7, 1.7 }, { color }, "snap", "snap", {
		mesh = "Fx_Orb",
		clip_track = id,
		halo = 4.2,
	})
end

-- Thin light trail that follows an orb part (kind trail + clip_track: FxAnimPlayer attaches it; Full tier, never on reduced).
local function orbTrail(id: string, track: string, colors: { string })
	return plain(id, "TRAIL", "trail", "full", 0, 2000, { 0.4, 0.4, 0.4 }, colors, "snap", "snap", {
		lifetime = 1.3,
		clip_track = track,
	})
end

-- Flash: SoftGlow (never a Star), tinted to the die colour, transparency never below ~0.3.
local function flash(id: string, at: number, dur: number, s: number)
	return em(id, "FLASH", "SoftGlow", "low", at, dur, s, FLASHC, "easeOut", "decay", {
		count = 1,
		lifetime = dur / 1000,
		size_start = 0.5 * s,
		alpha_keys = SOFT(0.35, 0.5, 1),
	})
end

-- The star: Star4 with an unequal spin so it never reads as an equal-armed plus. Rises, holds, fades.
local function star(id: string, role: string, tier: string, at: number, dur: number, s: number, o: { [string]: any }?)
	local t: { [string]: any } = {
		count = 1,
		lifetime = dur / 1000,
		size_keys = { { 0, 0.5 * s }, { 0.4, s }, { 1, 0.75 * s } },
		rot = { 8, 38 },
		rot_speed = { -40, -15 },
		alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, role, "Star4", tier, at, dur, s, RAMP, "outCubic", "linearOut", t)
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

-- Flat ring lying on the ground plane (flat Disc-style emitter, lifted so it does not sink into the floor plate).
local function ring(
	id: string,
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
		alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
		att_offset = { 0, 0.6, 0 },
	}
	for k, v in o or {} do
		t[k] = v
	end
	return em(id, "RING", "RingThin", tier, at, dur, s1, colors, "outCubic", "linearOut", t)
end

-- Hit beat; k = 1 normal, 1.35 heavy, 1.7 boss. Normal keeps the drawn six (flash, star, ghost, glow, motes, smoke, no ring);
-- heavy / boss swap the motes for a flat violet ring (the note drops the motes there) and drop the light + nudge (cap).
local function hit(sfx: string, durMs: number, k: number, withRing: boolean)
	local ghostMs = math.floor(300 + 50 * (k - 1) + 0.5)
	local gs = if k > 1.5 then 4.4 elseif k > 1 then 3.2 else 2.6
	local gl = if k > 1.5 then 6.8 elseif k > 1 then 6.2 else 4.5
	local layers = {
		flash("hit_flash" .. sfx, 0, 90, 2.6 * k),
		star("hit_star" .. sfx, "CORE", "low", 0, 100, (if k > 1.5 then 2.8 elseif k > 1 then 1.9 else 1.6)),
		star("hit_ghost" .. sfx, "CORE", "full", 0, ghostMs, gs, {
			size_keys = { { 0, 0.5 * gs }, { 0.35, gs }, { 1, 1.05 * gs } },
			rot = { 14, 44 },
			rot_speed = { 15, 40 },
			alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
		}),
		glow("hit_glow" .. sfx, "low", 40, ghostMs, gl, if k > 1.5 then DEEP else GLOWC),
	}
	if withRing then
		table.insert(
			layers,
			ring("hit_ring" .. sfx, "full", 0, math.floor(250 + 100 * (k - 1) + 0.5), 1.0, 2.5 * k, RIM, {
				count = 1,
			})
		)
	else
		table.insert(
			layers,
			em("hit_motes" .. sfx, "SPARKS", "HardGlow", "full", 0, 300, 0.55, RAMP, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.45,
				speed_range = { 8, 16 },
				spread = 180,
				drag = 5,
				squash = 0,
				size_keys = { { 0, 0.12 }, { 1, 0.1 } },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.5 }, { 1, 1 } },
			})
		)
	end
	table.insert(
		layers,
		em("hit_smoke" .. sfx, "SMOKE-DUST", "Smoke2", "full", 50, 300, 1.2 * k, SMOKE, "outCubic", "linearOut", {
			count = 1,
			lifetime = 0.45,
			speed_range = { 0.3, 1.2 },
			spread = 180,
			rot = { 0, 360 },
			size_keys = { { 0, 0.6 * k }, { 0.5, 1.2 * k }, { 1, 1.0 } },
			alpha_keys = { { 0, 0.8 }, { 0.6, 0.85 }, { 1, 1 } },
			neon = false,
		})
	)
	return { dur_ms = durMs, layers = layers }
end

-- Singularity aura: a violet halo over the die + a pink crown star, one phase per beat (ids carry the phase).
local function sing(phase: string)
	local at = { 0, 0.9, 0 }
	if phase == "start" then
		return {
			name = "sing_start",
			dur_ms = 400,
			layers = {
				glow(
					"sing_aura",
					"low",
					0,
					400,
					3.0,
					{ BLU, BLU, NAVY },
					{ att_offset = at, alpha_keys = SOFT(0.65, 0.55, 1) }
				),
				star("sing_crown", "CORE", "low", 0, 400, 1.4, { att_offset = { 0, 1.2, 0 } }),
				tx("sing_5x_start", 0, 400, "10x", HOT, "die", 0.8),
				ring("sing_rim", "full", 0, 400, 1.6, 4.4, RIM, { att_offset = at }),
			},
		}
	elseif phase == "loop" then
		return {
			name = "sing_loop",
			dur_ms = 2000,
			loop = true,
			layers = {
				em(
					"sing_aura_loop",
					"GLOW",
					"SoftGlow",
					"low",
					0,
					2000,
					3.6,
					{ BLU, BLU, NAVY },
					"easeInOut",
					"pulse",
					{
						count = 1, -- one aura for the whole 2 s loop
						lifetime = 2,
						size_start = 2.6,
						att_offset = at,
						alpha_keys = SOFT(0.7, 0.55, 0.7),
					}
				),
				em("sing_crown_loop", "CORE", "Star4", "low", 0, 2000, 1.4, RAMP, "easeInOut", "pulse", {
					count = 1,
					lifetime = 2,
					size_start = 1.0,
					rot = { 8, 38 },
					rot_speed = { 0, 0 },
					att_offset = { 0, 1.2, 0 },
					alpha_keys = SOFT(0.4, 0.25, 0.4),
				}),
			},
		}
	end
	return {
		name = "sing_end",
		dur_ms = 300,
		layers = {
			glow("sing_aura_end", "low", 0, 300, 3.6, { BLU, BLU, NAVY }, {
				att_offset = at,
				size_keys = { { 0, 3.6 }, { 1, 1.0 } },
				alpha_keys = SOFT(0.55, 0.7, 1),
			}),
			star("sing_crown_end", "CORE", "low", 0, 300, 1.4, {
				att_offset = { 0, 1.2, 0 },
				size_keys = { { 0, 1.4 }, { 1, 0.4 } },
			}),
		},
	}
end

M04.beats = {
	-- Idle (2000 loop): red + blue orb orbit the die (clip M04_idle, 3 s turn), trails + halos on Full, a faint blue ground glow,
	-- a violet light. Low keeps the two orbs only; reduced motion freezes them (FxAnimPlayer paused, no trails).
	idle = {
		dur_ms = 2000,
		loop = true,
		clip = "M04_idle",
		layers = {
			orb("orb_red", RED),
			orb("orb_blue", BLU),
			orbTrail("trail_red", "orb_red", { HOT, RED }),
			orbTrail("trail_blue", "orb_blue", { ICE, BLU }),
			em("idle_glow", "GLOW", "SoftGlow", "full", 0, 2000, 9, { BLU, BLU, NAVY }, "linearOut", "snap", {
				count = 1,
				lifetime = 2,
				size_start = 9,
				flat = true,
				orient = FLAT.orient,
				speed = FLAT.speed,
				spread = FLAT.spread,
				att_offset = { 0, -3.7, 0 }, -- the floor under the die (cf = die top)
				alpha_keys = SOFT(0.7, 0.55, 0.7),
			}),
			light("idle_light", "full", 0, 2000, 5.0, 0.45, "pulse"),
		},
	},
	-- Fire (180): small stars gather into the die top (0-150), the flare peaks at 60, the bolt leaves.
	fire = {
		dur_ms = 180,
		layers = {
			em("fire_gather", "SPARKS", "Star4", "low", 0, 150, 0.8, RAMP, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.15,
				speed_range = { 4, 8 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1, 0 },
				rot = { 8, 52 },
				rot_speed = { -120, 120 },
				alpha_keys = { { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } },
			}),
			glow(
				"fire_glow",
				"low",
				0,
				150,
				2.8,
				GLOWC,
				{ att_offset = { 0, 1, 0 }, size_start = 1.0, lifetime = 0.15, count = 1 }
			),
			flash("fire_flare", 60, 120, 2.4),
			star("fire_star", "CORE", "full", 60, 120, 2.2, { att_offset = { 0, 1, 0 } }),
			light("fire_light", "full", 0, 180, 6.0, 1.2, "easeOut"),
		},
	},
	-- Flight (300): steady star head + halo on the orb (locked), streak left in the world (unlocked, Back only), shed motes.
	flight = {
		dur_ms = 300,
		layers = {
			em("flight_star", "CORE", "Star4", "low", 0, 300, 5.5, { HOT, HOT, RED }, "snap", "linearOut", {
				count = 1,
				rate = 24,
				lifetime = 0.15,
				size_start = 7,
				locked_to_part = true,
				rot = { 0, 0 },
				rot_speed = { 0, 0 },
				alpha_keys = { { 0, 0 }, { 0.7, 0.05 }, { 1, 1 } },
			}),
			em("flight_glow", "SPARKS", "SoftGlow", "full", 0, 300, 3.4, GLOWC, "snap", "linearOut", {
				count = 1,
				rate = 12,
				lifetime = 0.25,
				size_start = 3.6,
				locked_to_part = true,
				alpha_keys = SOFT(0.15, 0.3, 1),
			}),
			em("flight_streak", "SPARKS", "StreakRev", "low", 0, 300, 3.4, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 60,
				lifetime = 0.4, -- live ~24
				speed_range = { 0, 0.3 }, -- overlap into one band
				spread = 0,
				squash = 0.5,
				size_keys = { { 0, 8 }, { 1, 0.8 } }, -- live-tuned: no forward needle, continuous band
				orient = "VelocityParallel",
				aim = true,
				att_offset = { 0, 0, 4.0 },
				emit_dir = "Front",
				alpha_keys = { { 0, 0.4 }, { 1, 1 } },
			}),
			em("flight_streak_head", "SPARKS", "SoftGlow", "full", 0, 300, 1.2, GLOWC, "linearOut", "linearOut", {
				count = 1,
				rate = 60,
				lifetime = 0.15,
				speed_range = { 0, 0.3 },
				spread = 0,
				att_offset = { 0, 0, 0.8 },
				emit_dir = "Front",
				alpha_keys = { { 0, 0.3 }, { 1, 1 } },
			}),
			em("flight_motes", "SPARKS", "HardGlow", "full", 0, 300, 0.8, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 4,
				lifetime = 0.5,
				speed_range = { 0.5, 2 },
				spread = 25,
				emit_dir = "Back",
				squash = 0,
				size_keys = { { 0, 0.8 }, { 1, 0.15 } },
				alpha_keys = { { 0, 0.05 }, { 0.5, 0.25 }, { 1, 1 } },
			}),
			light("flight_light", "full", 0, 300, 6.0, 0.5, "easeInOut"),
		},
	},
	hit = {
		normal = hit("", 350, 1, false),
		heavy = hit("_heavy", 400, 1.35, true),
		boss = hit("_boss", 560, 1.7, true),
	},
	ability = {
		-- [1] crit (server Critical): the normal hit plays too; star to 6 studs, violet glow, 10 unequal rays, flash, light + tint.
		{
			name = "crit",
			dur_ms = 450,
			layers = {
				star(
					"crit_star",
					"CORE",
					"low",
					0,
					300,
					6.0,
					{ size_keys = { { 0, 2.8 }, { 0.35, 6.0 }, { 1, 5.0 } } }
				),
				glow("crit_glow", "full", 0, 400, 11.0, DEEP, { size_keys = { { 0, 3.5 }, { 0.4, 10 }, { 1, 11 } } }),
				em("crit_rays", "SPARKS", "Streak", "low", 20, 280, 1.4, RAMP, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.45,
					speed_range = { 10, 26 },
					spread = 180,
					drag = 5,
					squash = -0.85,
					orient = "VelocityParallel",
					size_keys = { { 0, 1.4 }, { 0.5, 1.0 }, { 1, 0.2 } },
					alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
				}),
				flash("crit_flash", 0, 160, 4.5),
				-- sheet "123,456" damage label (60-900 ms): text comes from ctx.badgeText, none is sent yet (wiring list); replaces crit_light for the 6-layer cap
				tx("crit_label", 60, 390, nil, HOT, "enemy", 1.2),
				plain("crit_tint", "SCREEN", "screen", "full", 0, 300, { 0.25, 0.1, 0.25 }, { BLU }, "pulse", "pulse"),
			},
		},
		-- [2] sweep (lane): a star + halo + 8 streaks leave the struck enemy at 25 studs/s down the lane (emit_dir Front of a
		-- cf that looks away from the die); the streaks fan from 8 to 24 studs/s so they trail the head.
		{
			name = "sweep",
			dur_ms = 1600,
			layers = {
				em("sweep_star", "CORE", "M01_CometStar2", "low", 750, 800, 2.4, RAMP, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.9,
					speed = 25,
					spread = 0,
					emit_dir = "Front",
					size_keys = { { 0, 3.4 }, { 1, 2.8 } },
					squash = 0,
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } },
				}),
				em(
					"sweep_trail",
					"TRAIL",
					"M01_CometStar2",
					"low",
					750,
					800,
					2.7,
					{ RED, BLU, BLU },
					"linearOut",
					"linearOut",
					{
						count = 3,
						lifetime = 1.0,
						speed_range = { 8, 24 },
						spread = 2,
						emit_dir = "Front",
						squash = 0,
						orient = "VelocityParallel",
						alpha_keys = { { 0, 0.35 }, { 0.5, 0.5 }, { 1, 1 } },
					}
				),
				em("sweep_glow", "GLOW", "SoftGlow", "full", 750, 800, 3.0, GLOWC, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.9,
					speed = 25,
					spread = 0,
					emit_dir = "Front",
					alpha_keys = SOFT(0.45, 0.65, 1),
				}),
			},
		},
		sing("start"),
		sing("loop"),
		sing("end"),
		-- [6] sing_pulse (300, once per shot while the singularity is active, on the firing die): the "5x" badge plate never
		-- renders (R15), so a crown star pops above the die with a violet ring. Cosmetic; the 5x damage is the server's.
		{
			name = "sing_pulse",
			dur_ms = 500,
			layers = {
				tx("sing_5x", 0, 500, "10x", HOT, "die", 0.8), -- the lone Astral's x10 (Config.Dice singularity.damage)
				star("sing_pulse_star", "CORE", "low", 0, 300, 1.8, { att_offset = { 0, 1.4, 0 } }),
				ring("sing_pulse_ring", "full", 0, 300, 2.0, 4.8, RIM, { att_offset = { 0, 0.9, 0 } }),
				flash("sing_pulse_flash", 0, 120, 2.4),
			},
		},
	},
	-- Merge (1400): four corner stars gather in (0-500), flash at 500, ground ring then the echo ring, fading motes, tint.
	merge = {
		dur_ms = 1400,
		layers = {
			em("md_stars_in", "SPARKS", "Star4", "low", 0, 500, 1.0, RAMP, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.5,
				speed_range = { 4, 5 },
				shape = "Disc",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { 0, 1.4, 0 },
				rot = { 8, 52 },
				rot_speed = { -90, 90 },
				size_keys = { { 0, 1.0 }, { 1, 0.5 } },
				alpha_keys = { { 0, 0.4 }, { 0.6, 0.5 }, { 1, 1 } },
			}),
			flash("md_flash", 500, 120, 5.0),
			ring("mb_ground_ring", "full", 0, 500, 0.8, 5.5, RIM, { lifetime = 0.5 }),
			ring("md_echo_ring", "low", 620, 780, 1.0, 4.0, { RED, BLU, NAVY }, { lifetime = 0.78 }),
			em("md_fade_motes", "SPARKS", "HardGlow", "full", 500, 900, 0.5, RAMP, "linearOut", "linearOut", {
				rate = 4,
				lifetime = 1.5,
				speed_range = { 0.5, 1.5 },
				spread = 40,
				emit_dir = "Top",
				squash = 0,
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 0.5 }, { 1, 0.12 } },
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } },
			}),
			plain("mc_tint", "SCREEN", "screen", "full", 200, 600, { 0.25, 0.05, 0.25 }, { BLU }, "pulse", "pulse"),
		},
	},
	-- Summon (500): the star pops in (0-350), a light column rises, motes, sparkle, flat base ring, glow.
	summon = {
		dur_ms = 500,
		layers = {
			star("star_pop", "CORE", "low", 0, 350, 3.0, {
				att_offset = { 0, 1.4, 0 },
				size_keys = { { 0, 0.8 }, { 0.4, 3.0 }, { 1, 2.4 } },
			}),
			em("motes", "SPARKS", "HardGlow", "full", 0, 400, 0.5, RAMP, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.6,
				speed_range = { 3, 8 },
				spread = 180,
				squash = 0,
				att_offset = { 0, 1, 0 },
				size_keys = { { 0, 0.5 }, { 1, 0.1 } },
				alpha_keys = { { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } },
			}),
			em("pillar", "CORE", "Streak", "full", 0, 400, 4.0, RAMP, "outCubic", "linearOut", {
				count = 2,
				lifetime = 0.6,
				speed_range = { 3, 7 },
				spread = 10,
				squash = -0.5,
				orient = "VelocityParallel",
				emit_dir = "Top",
				att_offset = { 0, 0.8, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
			}),
			em("sparkle", "SPARKS", "Sparkle4", "full", 200, 300, 0.6, RAMP, "linearOut", "linearOut", {
				count = 5,
				lifetime = 0.5,
				speed_range = { 3, 8 },
				spread = 180,
				att_offset = { 0, 1.2, 0 },
				rot = { 8, 52 },
				rot_speed = { -90, 90 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } },
			}),
			ring("summon_base_ring", "low", 0, 400, 0.8, 4.0, RIM, { lifetime = 0.4 }),
			glow("sum_glow", "full", 0, 350, 3.2, GLOWC, { att_offset = { 0, 1.1, 0 } }),
		},
	},
}

return M04
