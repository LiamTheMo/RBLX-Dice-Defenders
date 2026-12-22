--!strict
-- S01 Abductor (Secret, World 3), schema 2, identity VFX (docs/DICE_IDENTITY_VFX.md section 3b, build: docs/DICE_IDENTITY_VFX_BUILD_SECRET.md).
-- Look only: the server owns every number. Mint #7CFFB2, the abduction fleet: a small saucer hovers over the die and beams it with a soft
-- tractor cone, lifted motes rise inside the cone, drones swoop across the top, a radar sweep pools on the floor. Not a ring and not a chevron.
-- Kit looks copied structurally (docs/VFX_KIT_ATLAS.md): Cero (beam mood), Portal-01 swirl (dish glow), Tornado-01 ribbons inverted (lifted motes).
-- REAL moveset (src/shared/Movesets/Secret.luau S01): tug (hit), lift (12th hit), beam (zone 4 s), warden (boss spawn), tithe (kill), escort
-- (drone to a mate), hull (passive: no beat), armada (evo 1), descent (evo 2), capstone abduct (Tap).
-- Beat table: [1] tug 350 ms (target) [2] lift 800 ms (target) [3] beam_drop 800 ms (ground) [4] beam_zone loop 2000 ms (ground, hang 4 s)
-- [5] warden 900 ms (boss) [6] tithe 700 ms (corpse) [7] escort 600 ms (die) [8] armada 500 ms (each victim) [9] descent 600 ms (lane)
-- TAP abduct in four beats: [10] abduct_shadow 900 ms (lane centre) [11] abduct_beams 1000 ms (each enemy) [12] abduct_pluck 600 ms
-- (centre, Feel accent) [13] abduct_depart 600 ms (centre).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local M = require(script.Parent.Parent.LmsSecretBuild)
local em, steady, stream, burst, flash = B.em, M.steady, M.stream, M.burst, M.flash

local S01 = {}

local MINT, PALE, TEAL, DEEP, NIGHT = "#7CFFB2", "#E8FFF2", "#2CC98A", "#0B5A3C", "#03160F"
local GOLD = { "#FFF6C1", "#FFD25A", "#D9A93A" }
local HULL = { "#DAA449", "#A98038", "#507A64" }
local HOT = { PALE, PALE, MINT }
local RAMP = { PALE, MINT, TEAL }
local DARK = { MINT, TEAL, DEEP }
local SHADE = { DEEP, NIGHT, NIGHT }
local SAUCER = { 0, 4.2, 0 } -- hovering saucer, die-local
local LENS = { 0, 3.6, 0 } -- the emitter lens under it

S01.schema = 2
S01.id = "S01"
S01.name = "Abductor"
S01.palette = { hot = PALE, mid = MINT, cool = DEEP }
S01.moveBeats = {
	tug = { 1 },
	lift = { 2 },
	beam = { 3, 4 },
	warden = { 5 },
	tithe = { 6 },
	escort = { 7 },
	armada = { 8 },
	descent = { 9 },
	abduct = { 10, 11, 12, 13 },
}

local function hit(sfx: string, k: number, chips: number)
	return H.hit("s01", sfx, k, chips, {
		flash = "Star8",
		chip = "ManaMote",
		chipNeon = true,
		hot = HOT,
		ramp = GOLD,
		third = function(s, kk)
			return burst("s01_hit_cone" .. s, "CORE", "TractorCone", "low", 0, 300, 3 * kk, HOT, {
				size_start = 1.2 * kk,
				speed = 1.5,
				emit_dir = "Top",
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.4 }, { 1, 1 } },
			})
		end,
	})
end

S01.beats = {
	-- Idle (6 emitters, 5 motion systems): saucer + cone (steady), lifted motes (rise), drones (swoop), scan sweep (turns) and a mint ground
	-- light pool. Live: saucer 1 + cone 1 + motes 18 + drones 6 + sweep 1 + pool 1 = 28 (Secret idle cap 36). Low keeps saucer + cone.
	idle = {
		dur_ms = 2000,
		loop = true,
		flare = {
			every = 8, -- "scan pulse": the beam widens to a local scan for 0.9 s
			beat = {
				burst("fl_cone", "CORE", "TractorCone", "full", 0, 900, 7.8, HOT, {
					size_start = 5,
					att_offset = { 0, 1.0, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.4, 0.35 }, { 1, 1 } },
				}),
				burst("fl_scan", "RING", "ScanSweep", "full", 0, 900, 8, RAMP, {
					size_start = 6,
					ground = true,
					att_offset = { 0, M.FLOOR, 0 },
					rot_speed = { 120, 120 },
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.4 }, { 1, 1 } },
				}),
				flash("fl_glow", "Star4", 0, 700, 2.75, GOLD, { att_offset = SAUCER }),
			},
		},
		layers = {
			steady("idle_saucer", "CORE", "UfoSaucer", "low", 5.1, HULL, { att_offset = SAUCER, vis = 0.12, neon = false }),
			steady("idle_cone", "CORE", "TractorCone", "low", 6.4, DARK, {
				att_offset = { 0, 0.9, 0 },
				vis = 0.66,
			}),
			stream("idle_motes", "SPARKS", "ManaMote", "full", 0.6, RAMP, {
				rate = 10,
				lifetime = 1.8,
				speed = 2.4,
				spread = 8,
				emit_dir = "Top",
				att_offset = { 0, -1.6, 0 },
				rot_speed = { -90, 90 },
			}),
			stream("idle_drones", "SPARKS", "DroneDot", "full", 0.86, HULL, {
				rate = 3,
				lifetime = 2,
				speed = 4,
				accel = { -4, 0.4, 0 }, -- out and back along an arc: a drone swooping over the top
				spread = 12,
				emit_dir = "Right",
				att_offset = { -3.5, 3.2, 0 },
				alpha_keys = { { 0, 1 }, { 0.2, 0.35 }, { 0.8, 0.35 }, { 1, 1 } },
			}),
			steady("idle_scan", "RING", "ScanSweep", "full", 8, RAMP, {
				ground = true,
				pool = true,
				rot_speed = { 55, 55 },
				vis = 0.65,
			}),
			steady("idle_pool", "GLOW", "SoftGlow", "full", 9, { MINT, DEEP, DEEP }, {
				pool = true,
				ground = true,
				vis = 0.7,
			}),
		},
	},
	-- Windup 0.15 s: the saucer lens flashes and a spark falls out.
	fire = {
		dur_ms = 250,
		layers = {
			flash("fire_lens", "Star4", 0, 150, 1.6, HOT, { att_offset = LENS }),
			burst("fire_motes", "SPARKS", "ManaMote", "full", 0, 250, 0.4, RAMP, {
				count = 3,
				lifetime = 0.25,
				speed = 3,
				spread = 40,
				emit_dir = "Bottom",
				att_offset = LENS,
			}),
		},
	},
	-- A thin mint beam bolt: bright head, soft tail, motes.
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "CometHead", "low", 0, 400, 2.65, GOLD, "snap", "linearOut", {
				count = 1,
				size_start = 2.65,
				z_offset = 0.5,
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
			B.flightRibbon("s01", { GOLD[2], GOLD[3] }, 1.08),
			em("fl_tail", "TRAIL", "ThinStreak", "full", 0, 400, 2.65, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.2,
				squash = -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 3 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_motes", "SPARKS", "ManaMote", "full", 0, 400, 0.4, DARK, "linearOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.35,
				speed = 1,
				spread = 20,
				emit_dir = "Back",
				locked_to_part = true,
				neon = true,
			}),
		},
	},
	hit = { normal = hit("", 1, 6), heavy = hit("_heavy", 1.25, 8), boss = hit("_boss", 1.7, 10) },
	ability = {
		M.beat("tug", 350, { -- [1] a thin beam grabs the target and drags it back; a lift spark
			burst("tg_cone", "CORE", "TractorCone", "low", 0, 300, 3.5, HOT, {
				size_start = 1.5,
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.3 }, { 1, 1 } },
			}),
			burst("tg_pull", "TRAIL", "StreakRev", "full", 0, 300, 2.4, RAMP, {
				count = 3,
				speed_range = { 10, 14 },
				spread = 6,
				squash = -0.6,
				orient = "VelocityParallel",
				emit_dir = "Back",
			}),
			flash("tg_spark", "Sparkle4", 0, 200, 1.4, HOT, {}),
		}),
		M.beat("lift", 800, { -- [2] the target rises in a mini cone, spins, drops
			burst("lf_cone", "CORE", "TractorCone", "low", 0, 700, 5, { PALE, MINT, MINT }, {
				size_start = 2,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.35 }, { 1, 1 } },
			}),
			burst("lf_hoop", "CORE", "RingThin", "full", 80, 640, 2.6, GOLD, {
				size_start = 5,
				speed = 5,
				emit_dir = "Top",
				orient = "VelocityPerpendicular",
			}),
			burst("lf_spin", "SPARKS", "ManaMote", "full", 0, 700, 0.5, RAMP, {
				count = 10,
				lifetime = 0.7,
				speed_range = { 3, 6 },
				spread = 30,
				emit_dir = "Top",
				rot_speed = { 200, 400 },
			}),
			burst(
				"lf_glow",
				"GLOW",
				"SoftGlow",
				"low",
				0,
				700,
				3.2,
				HOT,
				{ size_start = 1.2, att_offset = { 0, -1, 0 } }
			),
			flash("lf_drop", "Star4", 520, 200, 2, HOT, {}),
		}),
		M.beat("beam_drop", 800, { -- [3] the saucer drops a beam zone: a wide cone slams down, a sweep spreads
			burst("bd_cone", "CORE", "TractorCone", "low", 0, 700, 10, { PALE, MINT, MINT }, {
				size_start = 4,
				att_offset = { 0, 4, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.3 }, { 1, 1 } },
			}),
			burst("bd_sweep", "RING", "ScanSweep", "full", 100, 700, 12, RAMP, {
				size_start = 3,
				ground = true,
				rot_speed = { 140, 140 },
				alpha_keys = { { 0, 0.4 }, { 0.6, 0.4 }, { 1, 1 } },
			}),
			burst("bd_glow", "GLOW", "SoftGlow", "full", 0, 600, 8, DARK, { size_start = 2, ground = true }),
		}),
		M.beat("beam_zone", 2000, { -- [4] hang 4 s: the scan band turns, motes lift
			stream("bz_sweep", "RING", "ScanSweep", "low", 10, RAMP, {
				rate = 1,
				lifetime = 2,
				size_start = 10,
				ground = true,
				rot_speed = { 90, 90 },
				alpha_keys = { { 0, 1 }, { 0.3, 0.5 }, { 0.7, 0.5 }, { 1, 1 } },
			}),
			stream("bz_motes", "SPARKS", "ManaMote", "full", 0.5, RAMP, {
				rate = 8,
				lifetime = 1.2,
				speed = 3,
				spread = 50,
				emit_dir = "Top",
			}),
		}, true),
		M.beat("warden", 900, { -- [5] the cone widens over the boss: a cage of bars closes
			burst("wd_cone", "CORE", "TractorCone", "low", 0, 800, 9, HOT, {
				size_start = 4,
				att_offset = { 0, 1.5, 0 },
				alpha_keys = { { 0, 0.4 }, { 0.6, 0.35 }, { 1, 1 } },
			}),
			burst("wd_dome", "RING", "KA_HexDome", "low", 100, 800, 7, RAMP, {
				size_start = 4,
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.4 }, { 1, 1 } },
			}),
			burst("wd_bars", "SPARKS", "ThinStreak", "full", 0, 700, 3, HOT, {
				count = 8,
				lifetime = 0.7,
				speed = 1.5,
				squash = -0.8,
				shape = "Disc",
				emit_dir = "Top",
				orient = "VelocityParallel",
			}),
		}),
		M.beat("tithe", 700, { -- [6] a coin-star leaps from the corpse up to the saucer
			burst("th_coin", "CORE", "PipCoinStar", "low", 0, 600, 1.6, HOT, {
				speed = 14,
				emit_dir = "Top",
				rot_speed = { 200, 200 },
				alpha_keys = { { 0, 0.2 }, { 0.7, 0.2 }, { 1, 1 } },
			}),
			burst("th_trail", "TRAIL", "ThinStreak", "full", 0, 500, 2.4, DARK, {
				count = 3,
				speed = 13,
				spread = 4,
				emit_dir = "Top",
				orient = "VelocityParallel",
				squash = -0.7,
			}),
			flash("th_chime", "Sparkle4", 350, 250, 1.8, HOT, { att_offset = { 0, 5, 0 } }),
		}),
		M.beat("escort", 600, { -- [7] a drone peels off the saucer and darts to a neighbour
			burst("es_drone", "CORE", "DroneDot", "low", 0, 550, 1.6, HOT, {
				speed = 9,
				emit_dir = "Right",
				att_offset = SAUCER,
				alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
			}),
			burst("es_trail", "TRAIL", "StreakRev", "full", 0, 500, 2.2, RAMP, {
				count = 3,
				speed = 8,
				spread = 4,
				emit_dir = "Right",
				att_offset = SAUCER,
				orient = "VelocityParallel",
				squash = -0.7,
			}),
			burst("es_glow", "GLOW", "SoftGlow", "full", 0, 400, 2.4, HOT, { size_start = 0.8, att_offset = SAUCER }),
		}),
		M.beat("armada", 500, { -- [8] three small saucers dive onto each victim and zap
			burst("ar_fleet", "CORE", "DroneDot", "low", 0, 450, 1.3, HOT, {
				count = 3,
				speed = 10,
				spread = 25,
				emit_dir = "Bottom",
				att_offset = { 0, 4, 0 },
				alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
			}),
			burst("ar_zap", "SPARKS", "ManaMote", "full", 250, 250, 0.4, RAMP, { count = 6, speed = 8, spread = 180 }),
			flash("ar_flash", "Star8", 250, 200, 2.2, HOT, {}),
		}),
		M.beat("descent", 600, { -- [9] the saucer's shadow crosses the lane and beams rain down
			burst("de_shadow", "CORE", "SaucerShadow", "low", 0, 600, 14, SHADE, {
				size_start = 6,
				ground = true,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.5 }, { 1, 1 } },
			}),
			burst("de_rain", "SPARKS", "ManaMote", "full", 0, 500, 0.4, RAMP, {
				count = 14,
				lifetime = 0.5,
				speed = 8,
				spread = 8,
				shape = "Disc",
				emit_dir = "Bottom",
				att_offset = { 0, 4, 0 },
			}),
			burst("de_glow", "GLOW", "SoftGlow", "full", 100, 450, 7, RAMP, { size_start = 2, ground = true }),
		}),
		M.beat(
			"abduct_shadow",
			900,
			{ -- [10] TAP 1/4: a huge dark saucer shadow falls over the lane, the floor light swells, the screen dims
				burst("as_shadow", "CORE", "SaucerShadow", "low", 0, 900, 30, SHADE, {
					size_start = 8,
					ground = true,
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.4 }, { 1, 0.6 } },
				}),
				burst(
					"as_pool",
					"GLOW",
					"SoftGlow",
					"low",
					100,
					800,
					10,
					DARK,
					{ size_start = 3, ground = true, alpha_keys = { { 0, 0.75 }, { 1, 1 } }, att_offset = { 0, M.FLOOR, 0 } }
				),
				burst("as_saucer", "RING", "UfoSaucer", "full", 0, 900, 8, HULL, {
					neon = false,
					size_start = 3,
					att_offset = { 0, 5.5, 0 },
					alpha_keys = { { 0, 0.8 }, { 0.4, 0.1 }, { 1, 0.5 } },
				}),
				burst("as_motes", "SPARKS", "ManaMote", "full", 300, 600, 0.5, RAMP, {
					count = 14,
					lifetime = 0.6,
					speed = 3,
					spread = 180,
					emit_dir = "Top",
				}),
				M.screen("as_vignette", 0, 300, 0.2, NIGHT),
				M.light("as_light", 0, 800, 10, 1.2, TEAL),
			}
		),
		M.beat(
			"abduct_beams",
			1000,
			{ -- [11] TAP 2/4: a beam drops on every enemy and lifts it: cone, spinning motes, glow
				burst("ab_ship", "CORE", "UfoSaucer", "full", 0, 950, 4.6, HULL, {
					neon = false,
					size_start = 2.2,
					att_offset = { 0, 4.8, 0 },
				}),
				burst("ab_cone", "CORE", "TractorCone", "low", 0, 950, 6.3, DARK, {
					size_start = 2,
					att_offset = { 0, 1.5, 0 },
					alpha_keys = { { 0, 0.64 }, { 0.6, 0.55 }, { 1, 1 } },
				}),
				burst("ab_motes", "SPARKS", "ManaMote", "full", 0, 950, 0.5, RAMP, {
					count = 12,
					lifetime = 0.9,
					speed_range = { 2, 5 },
					spread = 20,
					emit_dir = "Top",
					rot_speed = { 200, 400 },
				}),
				burst("ab_glow", "GLOW", "SoftGlow", "full", 0, 900, 2.7, DARK, { size_start = 1.2, alpha_keys = { { 0, 0.7 }, { 1, 1 } } }),
			}
		),
		M.beat("abduct_pluck", 600, { -- [12] TAP 3/4: the pluck flash, enemies are snatched upward
			flash("ap_flash", "Star12", 0, 250, 6, RAMP, { alpha_keys = { { 0, 0.35 }, { 1, 1 } } }),
			burst("ap_scan", "RING", "ScanSweep", "low", 0, 500, 13, DARK, {
				size_start = 6,
				ground = true,
				rot_speed = { 200, 200 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.3 }, { 1, 1 } },
			}),
			burst("ap_up", "SPARKS", "ManaMote", "full", 0, 550, 0.6, HOT, {
				count = 30,
				lifetime = 0.55,
				speed_range = { 14, 22 },
				spread = 60,
				emit_dir = "Top",
			}),
			burst("ap_glow", "GLOW", "SoftGlow", "full", 0, 500, 5.5, DARK, { size_start = 2, ground = true, alpha_keys = { { 0, 0.65 }, { 1, 1 } } }),
		}),
		M.beat("abduct_depart", 600, { -- [13] TAP 4/4: the saucer leaves, mint motes fall like snow
			burst("ad_saucer", "CORE", "UfoSaucer", "low", 0, 600, 6, HULL, {
				neon = false,
				speed = 18,
				emit_dir = "Top",
				att_offset = { 0, 4, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.2 }, { 1, 1 } },
			}),
			burst("ad_fall", "SPARKS", "ManaMote", "full", 0, 600, 0.5, RAMP, {
				count = 24,
				lifetime = 0.6,
				speed_range = { 2, 5 },
				spread = 60,
				shape = "Disc",
				emit_dir = "Bottom",
				att_offset = { 0, 5, 0 },
			}),
			burst("ad_glow", "GLOW", "SoftGlow", "full", 0, 500, 5, DARK, { size_start = 2, ground = true }),
		}),
	},
	-- Summon: the saucer descends in a flash. Merge: the drones dock with the saucer.
	summon = {
		dur_ms = 500,
		layers = {
			burst("s01_sum_saucer", "CORE", "UfoSaucer", "low", 0, 500, 5, HULL, {
				neon = false,
				speed = -6,
				emit_dir = "Top",
				att_offset = { 0, 6, 0 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.1 }, { 1, 1 } },
			}),
			burst("s01_sum_cone", "CORE", "TractorCone", "low", 150, 350, 6, HOT, {
				att_offset = { 0, 0.9, 0 },
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.4 }, { 1, 1 } },
			}),
			flash("s01_sum_flash", "Star8", 0, 200, 4, HOT, { att_offset = SAUCER }),
		},
	},
	merge = {
		dur_ms = 450,
		layers = {
			burst("s01_mg_drones", "CORE", "DroneDot", "low", 0, 400, 1.4, HOT, {
				count = 2,
				speed = -5,
				spread = 10,
				emit_dir = "Right",
				att_offset = { 4, 3.2, 0 },
				alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
			}),
			burst("s01_mg_scan", "RING", "ScanSweep", "low", 100, 350, 8, RAMP, {
				size_start = 2,
				ground = true,
				rot_speed = { 200, 200 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.4 }, { 1, 1 } },
			}),
			flash("s01_mg_flash", "Sparkle4", 250, 200, 3, HOT, { att_offset = SAUCER }),
		},
	},
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(S01, {
	summon = { { "ring", "hover", 4, "#B88232" }, { "ring", "rise", 5, S01.palette.mid } },
	merge = { { "ring", "lens", 6, S01.palette.hot }, { "disc", "rise", 3, S01.palette.mid } },
	flight = { { "gem", "skim", 1.1, "#FFD259" } },
	hit = { { "ring", "rise", 3, S01.palette.mid } },
	tug = { { "ring", "rise", 3, S01.palette.hot } },
	lift = { { "ring", "rise", 4, S01.palette.mid }, { "ring", "rise", 4, S01.palette.hot, 0, 0.13 } },
	beam_drop = { { "ring", "hover", 4, "#B88232" }, { "ring", "rise", 4, S01.palette.mid } },
	warden = { { "disc", "orbit", 3, S01.palette.mid } },
	tithe = { { "gem", "rise", 1.4, "#FFD259" } },
	escort = { { "disc", "orbit", 2.3, S01.palette.hot }, { "disc", "orbit", 2.3, S01.palette.mid, 180 } },
	armada = { { "disc", "orbit", 2.3, S01.palette.mid }, { "disc", "orbit", 2.3, S01.palette.hot, 120 }, { "disc", "orbit", 2.3, S01.palette.mid, 240 } },
	descent = { { "ring", "hover", 5, "#B88232" } },
	abduct_beams = { { "ring", "hover", 4.5, "#AE7831" }, { "helix", "coil", 3.5, TEAL }, { "ring", "rise", 5, S01.palette.hot, 0, 0.1 } },
	abduct_pluck = { { "ring", "rise", 5, S01.palette.mid }, { "ring", "rise", 4, S01.palette.hot, 0, 0.15 } },
	abduct_depart = { { "ring", "rise", 4, TEAL, 0, 0, 2.5 } },
})

return S01
