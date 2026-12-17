--!strict
-- M03 Hellrush (Mythic, World 3), schema 2, identity build (docs/DICE_IDENTITY_VFX.md M03, docs/DICE_IDENTITY_VFX_BUILD_MYTHIC.md).
-- Look only: the server owns every number. Red die; speed made violent: afterimages, claws, a burn of red spirit. No figure.
-- IDLE "afterimage sprint": the die is mid-sprint: two translucent die-shaped afterimages (the built-in square, tinted red) lag behind it,
-- speed lines (SpeedChevron) stream backward, red spirit flame (S01_FlameTongue) licks up the top, ClawMark slashes flicker at random, and
-- a red streak-smear ground light pool lies longer behind the die. Roles CORE / SPARKS / GLOW (3). Live: ghosts 2 + lines 12 + flame 4 +
-- claws 2 + pool 1 = 21 (Mythic cap 28). Low keeps the first ghost + the lines. Flare every 14 s: a forward streak fan (StreakRev, 0.6 s).
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md), red recolour: SasukeCurseAura (spiral streaks: idle lines, leash), Jump Trail
-- Pack (the idea of ghost copies, no meshes), Slash Example (claw rake, cross).
-- REAL moveset (src/shared/Movesets/Mythic.luau M03): rush (every hit: +1 speed stack), peak (every 12th hit: crit flare), lane (every
-- 12th hit: lane dash), feed (kill: a stack), leash (every 12 s: teammate boon), fury (passive: no beat), rake / cross (Evo 1 / 2),
-- capstone overdrive (Tap).
-- Beat table (ability index = order below): [1] rush 350 ms (on the die), [2] peak 450 ms (on the die), [3] lane 600 ms (down the lane),
-- [4] feed 500 ms (on the die), [5] leash 600 ms (on the die), [6] rake 450 ms (at each enemy), [7] cross 450 ms (at the target),
-- [8] overdrive 700 ms (ULTIMATE a, on the die: compress), [9] overdrive_blur 1000 ms (ULTIMATE b, at each enemy: thin claw slashes),
-- [10] overdrive_scatter 700 ms (ULTIMATE c, on the die: scatter + flame burst).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1GrandBuild)
local M = require(script.Parent.Parent.MythicBuild)
local em = B.em

local M03 = {}

local RED, HOT, CREAM, DEEP, DARK = "#FF3B30", "#FF8A7A", "#FFE4DC", "#A3120C", "#3A0A0A"
local FIRE = { HOT, RED, DEEP }
local HOTS = { CREAM, HOT, RED }
local GHOST = { RED, DEEP, DEEP }
local SMOKE = { DEEP, DARK, DARK }

local function hit(sfx: string, k: number, chips: number)
	return H.hit("m03", sfx, k, chips, {
		flash = "Star12",
		chip = "SpeedChevron",
		chipNeon = true,
		hot = HOTS,
		ramp = FIRE,
		third = function(s, kk)
			return em("m03_hit_claw" .. s, "CORE", "ClawMark", "low", 0, 300, 3.0 * kk, HOTS, "outCubic", "decay", {
				count = 1,
				lifetime = 0.3,
				size_start = 1.4 * kk,
				rot = { -15, 15 },
				neon = true,
			})
		end,
	})
end

-- A die-shaped ghost (the built-in square) tinted red, popped on the die and fading.
local function ghost(id: string, at: number, back: number, o: { [string]: any }?)
	local l: { [string]: any } = {
		texture = "square",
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
	return em(id, "CORE", "SoftGlow", "full", at, 400, 4, GHOST, "outCubic", "decay", l)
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
				"SoftGlow",
				"low",
				3.8,
				GHOST,
				{ 0, 0, 2.3 },
				0.72,
				false,
				0,
				{ texture = "square" }
			),
			M.steady(
				"idle_ghost2",
				"CORE",
				"SoftGlow",
				"full",
				3.8,
				GHOST,
				{ 0, 0, 4.6 },
				0.86,
				false,
				0,
				{ texture = "square" }
			),
			M.stream("idle_lines", "SPARKS", "SpeedChevron", "low", 2.2, HOTS, 10, 1.2, 7, {
				spread = 8,
				emit_dir = "Back",
				orient = "VelocityParallel",
				squash = -0.5,
				att_offset = { 0, 0.4, 1.2 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
			}),
			M.stream("idle_flame", "CORE", "S01_FlameTongue", "full", 1.7, FIRE, 4, 1, 2, {
				spread = 25,
				att_offset = { 0, 1.8, 0 },
			}),
			M.stream("idle_claws", "SPARKS", "ClawMark", "full", 3.2, HOTS, 3, 0.6, 0.3, {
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
	fire = M.fire("m03", HOTS, "SpeedChevron", { 0, 1.2, 0 }),
	flight = M.flight("m03", "CometHead", "FlameStream", "SpeedChevron", { RED, HOT, CREAM }, { CREAM, HOT, RED }),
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
				G.burst("ru_streak", "SpeedChevron", "full", 0, 300, 5, 8, 16, HOTS, {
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
					"Star12",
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
				em("ln_streak", "TRAIL", "StreakRev", "low", 0, 450, 5, { RED, HOT, CREAM }, "outCubic", "linearOut", {
					count = 1,
					rate = 30,
					lifetime = 0.3,
					speed = 0.4,
					size_start = 3,
					squash = -0.5,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, 0.5, 5 },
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
				G.pop("fd_flash", "FLASH", "SoftGlow", "low", 250, 250, 3.4, HOTS, 1, { att_offset = { 0, 1, 0 } }),
			},
		},
		{ -- [5] leash (SPARKS + RING + CORE, 0.6 s): a red thread to the side, speed lines flow into the teammate
			name = "leash",
			dur_ms = 600,
			layers = {
				em("ls_left", "SPARKS", "ThinStreak", "full", 0, 550, 2.6, HOTS, "linearOut", "linearOut", {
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
				em("ls_right", "SPARKS", "ThinStreak", "full", 80, 550, 2.6, HOTS, "linearOut", "linearOut", {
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
				G.pop("rk_flash", "FLASH", "SoftGlow", "low", 0, 200, 2.6, HOTS, 1, { att_offset = { 0, 1.2, 0 } }),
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
				G.pop("cx_flash", "FLASH", "Star4", "full", 90, 250, 3, HOTS, 1, { att_offset = { 0, 1.3, 0 } }),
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
				G.flat("od_ring", "SpeedChevron", "low", 100, 500, 12, FIRE, 3, 300, { att_offset = { 0, -1.9, 0 } }),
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
				G.pop("ob_flash", "FLASH", "SoftGlow", "low", 0, 300, 3.4, HOTS, 1, { att_offset = { 0, 1.2, 0 } }),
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
				G.flat("os_ring", "Shockwave", "low", 0, 500, 16, HOTS, 2.5, 0, { att_offset = { 0, -1.9, 0 } }),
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

return M03
