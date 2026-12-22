--!strict
-- M03 Hellrush (Mythic, World 3), schema 2, identity build (docs/DICE_IDENTITY_VFX.md M03, docs/DICE_IDENTITY_VFX_BUILD_MYTHIC.md).
-- Twin crimson claw prints frame the red gem. Flame and chevrons trail backward.
-- Rake follows the pierced enemies. Overdrive follows the server-selected recipients.
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1GrandBuild)
local M = require(script.Parent.Parent.MythicBuild)
local em = B.em

local M03 = {}

local RED, HOT, CREAM, DEEP, DARK = "#FF2A3A", "#FF528E", "#FFE5F1", "#9A1020", "#210717"
local FIRE = { HOT, RED, DEEP }
local HOTS = { CREAM, HOT, RED }
local GHOST = { RED, DEEP, DEEP }
local SMOKE = { DEEP, DARK, DARK }

local function hit(sfx: string, k: number, chips: number)
	return H.hit("m03", sfx, k, chips, {
		flash = "M03_ImpactBurst2",
		chip = "SpeedChevron",
		chipNeon = true,
		hot = HOTS,
		ramp = FIRE,
		third = function(s, kk)
			return em("m03_hit_claw" .. s, "CORE", "ClawMark", "low", 0, 300, 4.8 * kk, HOTS, "outCubic", "decay", {
				count = 1,
				lifetime = 0.3,
				size_start = 1.4 * kk,
				rot = { -15, 15 },
				neon = true,
			})
		end,
	})
end

-- A claw afterimage (a triple scratch) tinted red, popped on the die and fading.
local function ghost(id: string, at: number, back: number, o: { [string]: any }?)
	local l: { [string]: any } = {
		rot = { -12, -12 },
		count = 1,
		lifetime = 0.35,
		size_start = 3.6,
		att_offset = { 0, 0, back },
		alpha_keys = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } },
		neon = true,
	}
	for k, v in o or {} do
		l[k] = v
	end
	return em(id, "CORE", "C02_Scratches2", "full", at, 400, 4, GHOST, "outCubic", "decay", l)
end

-- A claw rake pop (three strokes), delayed by `at` ms.
local function claw(id: string, at: number, size: number, rot: number, tier: string?, o: { [string]: any }?)
	local l: { [string]: any } = {
		count = 1,
		lifetime = 0.25,
		size_start = size * 0.5,
		rot = { rot, rot },
		neon = true,
	}
	for k, v in o or {} do
		l[k] = v
	end
	return em(id, "CORE", "ClawMark", tier or "full", at, 300, size, HOTS, "outCubic", "decay", l)
end

M03.schema = 2
M03.muzzleOffset = { 0, 1.6, -2.08 } -- front gem on the upper bevel
M03.id = "M03"
M03.name = "Hellrush"
M03.palette = { hot = CREAM, mid = RED, cool = DEEP }
M03.moveBeats = {
	rush = { 1 },
	peak = { 2 },
	lane = { 3 },
	feed = { 4 },
	leash = { 5 },
	rake = { 6 },
	cross = { 7 },
	overdrive = { 8, 9, 10 },
}
M03.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		flare = {
			every = 14,
			beat = {
				em("idle_flare_fan", "SPARKS", "StreakRev", "low", 0, 600, 3.4, HOTS, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.5,
					speed_range = { 30, 44 },
					drag = 3,
					spread = 30,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.5,
					att_offset = { 0, 0.4, 3 },
					neon = true,
				}),
			},
		},
		layers = {
			M.steady(
				"idle_ghost1",
				"CORE",
				"ClawMark",
				"low",
				5.4,
				GHOST,
				{ -2.6, 0.45, 1.3 },
				0.22,
				false,
				0,
				{ rot = { -25, -25 } }
			),
			M.steady(
				"idle_ghost2",
				"CORE",
				"ClawMark",
				"full",
				5.4,
				GHOST,
				{ 2.6, 0.45, 1.3 },
				0.22,
				false,
				0,
				{ rot = { 115, 115 } }
			),
			M.stream("idle_lines", "SPARKS", "ThinStreak", "low", 2.35, FIRE, 10, 1.2, 6, {
				spread = 28,
				emit_dir = "Back",
				orient = "VelocityParallel",
				squash = -0.5,
				att_offset = { 0, 0.4, 1.2 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
			}),
			M.stream("idle_flame", "CORE", "S01_PaintTall", "full", 1.7, FIRE, 4, 1, 2, {
				spread = 25,
				att_offset = { 0, 1.8, 0 },
			}),
			M.stream("idle_claws", "SPARKS", "C02_Scratches2", "full", 3.2, HOTS, 3, 0.6, 0.3, {
				spread = 180,
				rot = { -25, 25 },
				att_offset = { 0, 0.6, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
			}),
			M.steady(
				"idle_pool",
				"GLOW",
				"StreakRev",
				"full",
				9,
				{ RED, DEEP, DARK },
				{ 0, -1.9, 2.4 },
				0.6,
				true,
				0,
				{ pool = true }
			),
		},
	},
	fire = M.fire("m03", FIRE, "ClawMark", M03.muzzleOffset),
	flight = M.flight("m03", "ClawMark", "L01_SpeedBundle2", "BloodBead", { HOT, RED, DEEP }, { CREAM, HOT, RED }),
	hit = {
		normal = hit("", 1, 8),
		heavy = hit("_heavy", 1.25, 10),
		boss = hit("_boss", 1.7, 12),
	},
	ability = {
		{ -- [1] rush (CORE + SPARKS, 0.35 s): one more afterimage appears (a stack) and a short speed streak (pip 1: smallest)
			name = "rush",
			dur_ms = 350,
			layers = {
				ghost("ru_ghost", 0, 2.0),
				G.burst("ru_streak", "SpeedChevron", "low", 0, 300, 5, 8, 16, HOTS, {
					orient = "VelocityParallel",
					squash = -0.5,
					emit_dir = "Back",
					spread = 20,
					att_offset = { 0, 0.6, 1 },
				}),
			},
		},
		{ -- [2] peak (FLASH + CORE + SPARKS, 0.45 s): a red crit flare, the next shot's streak is thicker
			name = "peak",
			dur_ms = 450,
			layers = {
				G.pop("pk_flash", "FLASH", "SoftGlow", "low", 0, 250, 6, HOTS, 1.5, { att_offset = { 0, 1, 0 } }),
				G.pop(
					"pk_star",
					"CORE",
					"M03_ImpactBurst2",
					"low",
					0,
					350,
					4.4,
					{ CREAM, HOT, RED },
					1.2,
					{ att_offset = { 0, 1.2, 0 }, rot_speed = { 40, 90 } }
				),
				G.burst("pk_thick", "ThinStreak", "full", 0, 400, 6, 14, 26, HOTS, {
					orient = "VelocityParallel",
					squash = -0.6,
					size_start = 2.4,
					emit_dir = "Front",
					spread = 14,
					att_offset = { 0, 0.8, 1 },
				}),
			},
		},
		{ -- [3] lane (CORE + TRAIL + SPARKS, 0.6 s): the afterimages shoot across the lane in a straight red streak, hitting all
			name = "lane",
			dur_ms = 600,
			layers = {
				ghost("ln_g1", 0, 1.0, { speed = 40, emit_dir = "Front", lifetime = 0.4 }),
				ghost("ln_g2", 80, 1.0, { speed = 40, emit_dir = "Front", lifetime = 0.4 }),
				ghost("ln_g3", 160, 1.0, { speed = 40, emit_dir = "Front", lifetime = 0.4 }),
				em("ln_streak", "TRAIL", "L01_SpeedBundle2", "low", 0, 450, 5, { RED, HOT, CREAM }, "outCubic", "linearOut", {
					count = 1,
					rate = 30,
					lifetime = 0.3,
					speed = 45,
					size_start = 3,
					squash = -0.5,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, 0.5, -1 },
					neon = true,
				}),
				G.burst(
					"ln_chips",
					"Ember",
					"full",
					0,
					450,
					8,
					6,
					12,
					FIRE,
					{ emit_dir = "Back", spread = 40, att_offset = { 0, 0.6, 0.8 } }
				),
			},
		},
		{ -- [4] feed (SPARKS + CORE + FLASH, 0.5 s): spirit flame leaps off the corpse into the die, a stack
			name = "feed",
			dur_ms = 500,
			layers = {
				G.pull(
					"fd_pull",
					"SPARKS",
					"S01_FlameTongue",
					"full",
					0,
					450,
					1.2,
					FIRE,
					6,
					8,
					14,
					{ att_offset = { 0, 0.6, 0 } }
				),
				G.rise(
					"fd_tongue",
					"CORE",
					"S01_FlameTongue",
					"low",
					250,
					250,
					1.8,
					HOTS,
					24,
					3,
					6,
					0.3,
					{ spread = 25, att_offset = { 0, 1.6, 0 } }
				),
				G.pop("fd_flash", "FLASH", "BloodBead", "low", 250, 250, 3.4, HOTS, 1, { att_offset = { 0, 1, 0 } }),
			},
		},
		{ -- [5] leash (SPARKS + RING + CORE, 0.6 s): a red thread to the side, speed lines flow into the teammate
			name = "leash",
			dur_ms = 600,
			layers = {
				em("ls_left", "SPARKS", "S01_PaintWhip", "full", 0, 550, 2.6, HOTS, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.45,
					speed_range = { 14, 24 },
					spread = 8,
					emit_dir = "Left",
					orient = "VelocityParallel",
					squash = -0.6,
					att_offset = { 0, 0.6, 0 },
					neon = true,
				}),
				em("ls_right", "SPARKS", "S01_PaintWhip", "full", 80, 550, 2.6, HOTS, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.45,
					speed_range = { 14, 24 },
					spread = 8,
					emit_dir = "Right",
					orient = "VelocityParallel",
					squash = -0.6,
					att_offset = { 0, 0.6, 0 },
					neon = true,
				}),
				G.flat("ls_ring", "Spiral", "low", 0, 500, 6, FIRE, 1.4, 360, { att_offset = { 0, -1.9, 0 } }),
				ghost("ls_ghost", 0, 1.6, { lifetime = 0.5 }),
			},
		},
		{ -- [6] rake (CORE + SPARKS + FLASH, 0.45 s): three claw rakes on the target (Evo 1)
			name = "rake",
			dur_ms = 450,
			layers = {
				claw("rk_a", 0, 4.2, -12, "low", { att_offset = { 0, 1.2, 0 } }),
				claw("rk_b", 110, 4.2, 12, "low", { att_offset = { 0, 1.2, 0 } }),
				G.burst("rk_sparks", "Ember", "full", 0, 400, 8, 8, 16, FIRE, { drag = 4, att_offset = { 0, 1.2, 0 } }),
				G.pop("rk_flash", "FLASH", "C02_Scratches2", "low", 0, 200, 2.6, HOTS, 1, { att_offset = { 0, 1.2, 0 } }),
			},
		},
		{ -- [7] cross (CORE + FLASH + SPARKS, 0.45 s): a cross cut (two long thin slashes) on the target (Evo 2)
			name = "cross",
			dur_ms = 450,
			layers = {
				em("cx_a", "CORE", "ThinStreak", "low", 0, 350, 5.6, HOTS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.35,
					size_start = 2,
					rot = { 40, 40 },
					att_offset = { 0, 1.3, 0 },
					neon = true,
				}),
				em("cx_b", "CORE", "ThinStreak", "low", 90, 350, 5.6, HOTS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.35,
					size_start = 2,
					rot = { -40, -40 },
					att_offset = { 0, 1.3, 0 },
					neon = true,
				}),
				G.pop("cx_flash", "FLASH", "L07_SlashX2", "full", 90, 250, 3, HOTS, 1, { att_offset = { 0, 1.3, 0 } }),
				G.burst("cx_chips", "Ember", "full", 90, 350, 6, 8, 14, FIRE, { att_offset = { 0, 1.3, 0 } }),
			},
		},
		{ -- [8] overdrive a (SPARKS + CORE + GLOW + RING, 0.7 s): ULTIMATE, the die compresses (afterimages pulled in), a red glow builds
			name = "overdrive",
			dur_ms = 700,
			layers = {
				G.pull("od_pull", "SPARKS", "SpeedChevron", "full", 0, 600, 2, HOTS, 14, 10, 18, {
					orient = "VelocityParallel",
					att_offset = { 0, 0.6, 0 },
				}),
				ghost("od_g1", 0, 3.5, { lifetime = 0.5, speed = 8, emit_dir = "Front" }),
				em("od_glow", "GLOW", "SoftGlow", "low", 100, 550, 8, HOTS, "easeOut", "decay", {
					count = 1,
					lifetime = 0.55,
					size_start = 2,
					att_offset = { 0, 0.6, 0 },
					alpha_keys = { { 0, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				G.flat("od_ring", "FangRing", "low", 100, 500, 12, FIRE, 3, 300, { att_offset = { 0, -1.9, 0 } }),
			},
		},
		{ -- [9] overdrive b (CORE + SPARKS + FLASH, 1.0 s): ULTIMATE, the blur: many thin claw slashes, 0.1 s apart, on each enemy it hits
			name = "overdrive_blur",
			dur_ms = 1000,
			layers = {
				claw("ob_1", 0, 4.4, -25, "low", { att_offset = { 0, 1.2, 0 } }),
				claw("ob_2", 120, 4.4, 20, "full", { att_offset = { 0, 1.2, 0 } }),
				claw("ob_3", 240, 4.4, -8, "full", { att_offset = { 0, 1.2, 0 } }),
				claw("ob_4", 360, 4.4, 32, "full", { att_offset = { 0, 1.2, 0 } }),
				G.burst(
					"ob_sparks",
					"SpeedChevron",
					"full",
					0,
					900,
					16,
					10,
					22,
					HOTS,
					{ drag = 4, att_offset = { 0, 1.2, 0 } }
				),
				G.pop("ob_flash", "FLASH", "C04_FangFlash", "low", 0, 300, 3.4, HOTS, 1, { att_offset = { 0, 1.2, 0 } }),
			},
		},
		{ -- [10] overdrive c (CORE + SPARKS + RING + SMOKE-DUST, 0.7 s): ULTIMATE, the die reappears, afterimages scatter, a flame burst
			name = "overdrive_scatter",
			dur_ms = 700,
			layers = {
				ghost("os_g1", 0, 0.5, { count = 3, speed_range = { 8, 16 }, spread = 180, lifetime = 0.5 }),
				G.burst(
					"os_flame",
					"S01_FlameTongue",
					"full",
					0,
					600,
					12,
					6,
					14,
					FIRE,
					{ size_start = 1.6, att_offset = { 0, 1, 0 } }
				),
				G.flat("os_ring", "DreadSpikeRing", "low", 0, 500, 16, HOTS, 2.5, 0, { att_offset = { 0, -1.9, 0 } }),
				B.light("os_hellrush_light", "full", 0, 450, 17, 2, RED),
				G.rise(
					"os_smoke",
					"SMOKE-DUST",
					"CurlSmoke1",
					"low",
					0,
					500,
					3,
					SMOKE,
					16,
					4,
					8,
					0.5,
					{ spread = 90, neon = false, att_offset = { 0, -1.5, 0 } }
				),
			},
		},
	},
	-- Merge sting: two dice blur together into one: ghost squares slide in from both sides, a streak flash.
	merge = {
		dur_ms = 500,
		layers = {
			ghost(
				"mg_l",
				0,
				0,
				{ emit_dir = "Left", speed = 12, count = 2, lifetime = 0.35, att_offset = { 3, 0, 0 } }
			),
			G.pop("mg_flash", "FLASH", "SoftGlow", "low", 200, 250, 5, HOTS, 1.5, { att_offset = { 0, 1, 0 } }),
			G.burst(
				"mg_lines",
				"SpeedChevron",
				"full",
				0,
				450,
				10,
				8,
				16,
				HOTS,
				{ orient = "VelocityParallel", squash = -0.5, att_offset = { 0, 0.6, 0 } }
			),
		},
	},
	-- Summon sting: the die streaks in from the side with afterimages and speed lines.
	summon = {
		dur_ms = 500,
		layers = {
			ghost(
				"sm_g1",
				0,
				0,
				{ emit_dir = "Left", speed = 22, att_offset = { -4, 0, 0 }, count = 2, lifetime = 0.35 }
			),
			G.burst(
				"sm_lines",
				"SpeedChevron",
				"full",
				0,
				450,
				10,
				10,
				20,
				HOTS,
				{
					orient = "VelocityParallel",
					squash = -0.5,
					emit_dir = "Right",
					spread = 15,
					att_offset = { 0, 0.6, 0 },
				}
			),
			G.pop("sm_flash", "FLASH", "SoftGlow", "low", 150, 250, 4, HOTS, 1, { att_offset = { 0, 1, 0 } }),
		},
	},
}

M.fit(M03)

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(M03, {
	summon = { { "streak", "sweep", 6, M03.palette.mid }, { "streak", "sweep", 6, "#140C22", 180 } },
	merge = { { "die", "pull", 2.2, M03.palette.mid }, { "die", "pull", 2.2, "#140C22", 180 } },
	flight = { { "die", "skim", 1.15, M03.palette.mid } },
	hit = { { "sickle", "sweep", 4, M03.palette.hot } },
	rush = { { "die", "dash", 2.2, M03.palette.mid, 90 }, { "die", "dash", 1.8, "#140C22", 90, 0.16 } },
	peak = { { "sickle", "sweep", 5, M03.palette.hot } },
	lane = { { "die", "dash", 2.4, M03.palette.mid, 90 }, { "die", "dash", 2, "#140C22", 90, 0.12 }, { "die", "dash", 1.6, M03.palette.mid, 90, 0.24 } },
	feed = { { "orb", "pull", 1.7, M03.palette.mid } },
	leash = { { "streak", "sweep", 5, M03.palette.mid } },
	rake = { { "sickle", "sweep", 6, M03.palette.mid }, { "sickle", "sweep", 6, M03.palette.hot, 20, 0.11 } },
	cross = { { "sickle", "sweep", 6, M03.palette.hot }, { "sickle", "sweep", 6, M03.palette.mid, 180, 0.07 } },
	overdrive = { { "funnel", "coil", 6, M03.palette.mid }, { "sickle", "crown", 7, "#140C22" } },
	overdrive_blur = { { "die", "orbit", 2.3, M03.palette.mid }, { "die", "orbit", 2.3, "#140C22", 180 }, { "sickle", "sweep", 7, M03.palette.hot } },
	overdrive_scatter = { { "rock", "scatter", 1.3, M03.palette.cool } },
})

return M03
