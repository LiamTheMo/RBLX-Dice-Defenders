--!strict
-- S03 Revenant (Secret, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/S03_Revenant/BRIEF.md).
-- Look only: the server owns every number. Dark-violet die with glowing pale pips and four violet side gems (gem flash accents allowed),
-- two leaning rune monoliths on the front top rim and a thin halo ring with three shard blades floating at the rear (OrnamentData S03,
-- hover die-local (0, 3.4, 1.68), model axes note: Roblox = (-x, z, y) of the Blender point); the halo turn is the ornament spin, the glow
-- breath and the cast spin are the clip. Secret caps: <= 3 roles per beat, <= 6 layers, live <= 30 (Low 15), idle live <= 36 (O-031).
-- Shadows are light-made silhouettes (one small hand sprite in `rise`), never a figure; every effect sits on the die, the halo or the enemy.
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md): MageOrc_DarkHole (black shards over a ground shadow: rise, cower smoke),
-- CrimsonKnight_CurseAura / MageOrc_SasukeCurseAura (violet swirl smoke: idle, domain), CrimsonKnight_AstralCopy disc (shadow disc: muster),
-- MageOrc_Circle (rune ring: rise, cower, domain).
-- REAL moveset (src/shared/Movesets/Secret.luau, docs/DICE_MOVESETS_W1_NEW.md): drain (15th hit, drain all), rise (5th kill, shadow ally),
-- reckon (life lost, drain all), dominion (passive: no beat), cower (boss spawn, weak + seal), seize (evo 1, pull and slam the strongest),
-- chainbolt (evo 2, chain 3), capstone muster (Tap, surge window) and march (surge kills).
-- GRAND REWORK 2026-12-17: every move has its own sprite (SoulSpiral, ShadowSoldier, ReaperSkull, FearEye, ShackleCuff, E14_Bolt3, SoulWisp);
-- the Tap is four beats: [8] muster (sigil), [11] muster_army (host marches), [12] muster_seize (darkness closes; Feel accent), [9] muster_domain (hang).
-- Beat table (ability index = order below): [1] drain 700 ms (on the die, ring out and motes drawn into the halo), [2] rise 800 ms (at the
-- fallen enemy's spot: rune decal and a rising hand), [3] reckon 600 ms (on the die, dark ripple), [4] cower 800 ms (at the boss: seal and
-- closing ring), [5] seize 900 ms (at the strongest enemy: streaks back, slam), [6] chainbolt 500 ms (on the die, streak down the lane),
-- [7] chainbolt_hit 300 ms (at each chain victim), [8] muster 700 ms (on the die: board pulse), [9] muster_domain loop 2000 ms (HANG beat on the
-- die while the surge lasts: play it, cancel it with the status), [10] march 500 ms (at the front enemy).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local em = B.em
local Lms = require(script.Parent.Parent.LmsSecretBuild)

local S03 = {}

local VIOLET, BODY, DEEP, PALE = "#8B3AEC", "#451D70", "#291241", "#E1C4F9"
local HOT = { PALE, PALE, VIOLET }
local RAMP = { PALE, VIOLET, BODY }
local DARK = { VIOLET, BODY, DEEP }
local HALO = { 0, 2.2, 1.68 } -- die-top anchor (charm removed, O-030), die-local
local GEM_F = { 0, 1.8, -2.0 } -- front side gem, on the top chamfer
local GEM_L = { 2.0, 1.8, 0 } -- left side gem

-- Impact 0.4 s: wisps lift off the enemy, a violet twelve-point flash and a reaper-skull flicker. k grows with the enemy.
local function hit(sfx: string, k: number, chips: number)
	return H.hit("s03", sfx, k, chips, {
		flash = "Star12",
		chip = "SoulWisp",
		chipNeon = true,
		hot = HOT,
		ramp = DARK,
		third = function(s, kk)
			return em("hit_skull" .. s, "CORE", "ReaperSkull", "low", 0, 300, 2.8 * kk, HOT, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 0.8 * kk,
				speed = 1.2,
				emit_dir = "Top",
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.3 }, { 1, 1 } },
				neon = true,
			})
		end,
	})
end

-- Motes drawn into the halo from a short way off (copy of the L01 devour structure).
local function drawIn(id: string, count: number, at: number, dur: number): { [string]: any }
	return em(id, "SPARKS", "Sparkle4", "full", at, dur, 0.3, RAMP, "linearOut", "linearOut", {
		count = count,
		lifetime = 0.4,
		speed_range = { 8, 10 },
		shape = "Sphere",
		shape_style = "Surface",
		shape_in_out = "Inward",
		att_offset = HALO,
		neon = true,
	})
end

S03.schema = 2
S03.id = "S03"
S03.name = "Revenant"
S03.palette = { hot = PALE, mid = VIOLET, cool = DEEP }
S03.moveBeats = {
	drain = { 1 },
	rise = { 2 },
	reckon = { 3 },
	cower = { 4 },
	seize = { 5 },
	chainbolt = { 6, 7 },
	muster = { 8, 9, 11, 12 },
	march = { 10 },
}
S03.beats = {
	-- Two sentries flank the die outside its body. Low keeps the left guard and the mist column.
	idle = {
		dur_ms = 2000,
		loop = true,
		flare = {
			every = 8,
			beat = {
				Lms.burst("arise_men", "CORE", "ShadowSoldier", "full", 0, 600, 3, HOT, { count = 5, lifetime = 0.6, speed = 2, spread = 180, emit_dir = "Top", att_offset = { 0, -1, 0 } }),
				Lms.burst("arise_eyes", "RING", "SoldierEyes", "full", 0, 600, 7, HOT, { size_start = 6, ground = true, att_offset = { 0, -1.88, 0 } }),
				Lms.burst("arise_wave", "GLOW", "Wisp2", "full", 100, 500, 6, { BODY, DEEP, DEEP }, { size_start = 4, ground = true, att_offset = { 0, -1.86, 0 } }),
			},
		},
		layers = {
			Lms.steady("idle_court", "CORE", "ShadowSoldier", "low", 3.5, DARK, {
				att_offset = { -2.95, 0.62, 1.4 },
				vis = 0.24,
			}),
			Lms.stream("idle_column", "SMOKE-DUST", "Wisp2", "low", 5, { PALE, VIOLET, BODY }, {
				rate = 7,
				lifetime = 2,
				speed = 5.5,
				drag = 0.4,
				accel = { 0, 0, 1.5 },
				spread = 10,
				size_start = 2.8,
				emit_dir = "Top",
				att_offset = { 0, -1.9, 0 },
			}),
			Lms.stream("idle_souls", "SPARKS", "SoulWisp", "full", 0.9, { PALE, VIOLET, VIOLET }, {
				rate = 4,
				lifetime = 2,
				speed = 1.6,
				spread = 140,
				emit_dir = "Top",
				att_offset = { 0, 1, 0 },
			}),
			Lms.steady("idle_haze", "GLOW", "SoftGlow", "full", 9, { VIOLET, BODY, DEEP }, { ground = true, pool = true, vis = 0.7 }),
			Lms.steady("idle_mist", "RING", "Mist", "full", 8, { BODY, DEEP, DEEP }, { ground = true, pool = true, vis = 0.6, att_offset = { 0, -1.85, 0 } }),
			Lms.steady("idle_guard", "CORE", "ShadowSoldier", "full", 3.5, DARK, {
				att_offset = { 2.95, 0.62, 1.4 },
				vis = 0.24,
			}),
		},
	},
	-- Windup: the halo snaps flat and brightens 0.15 s (a flash on it), a gem flares, four motes drawn in.
	fire = {
		dur_ms = 250,
		layers = {
			em("fire_flare", "FLASH", "Star4", "low", 0, 150, 1.6, HOT, "easeOut", "decay", {
				count = 1,
				lifetime = 0.15,
				size_start = 0.7,
				att_offset = HALO,
				neon = true,
			}),
			em("fire_gem", "FLASH", "Sparkle4", "full", 0, 200, 0.8, { PALE, VIOLET, VIOLET }, "easeOut", "decay", {
				count = 1,
				lifetime = 0.2,
				size_start = 0.3,
				att_offset = GEM_F,
				neon = true,
			}),
			drawIn("fire_motes", 4, 0, 250),
		},
	},
	-- Heavy shadow bolt: pale-violet core, violet comet tail, dark smoke behind it; every layer rides the bolt, aimed Front.
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "CometHead", "low", 0, 400, 2.65, { PALE, VIOLET, BODY }, "snap", "linearOut", {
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
			B.flightRibbon("s03", { VIOLET, BODY }, 1.08),
			em("fl_tail", "TRAIL", "CometTail", "full", 0, 400, 2.65, DARK, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.8,
				squash = -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 3.6 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_smoke", "SMOKE-DUST", "Smoke2", "full", 0, 400, 1.0, { BODY, DEEP }, "easeOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.4,
				speed = 0.6,
				spread = 20,
				size_start = 0.5,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = true,
				neon = false,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 6),
		heavy = hit("_heavy", 1.25, 8),
		boss = hit("_boss", 1.7, 10),
	},
	ability = {
		{ -- [1] drain (pip 3?; RING + SPARKS + GLOW, 0.7 s): kit Pull / Gravity, a tight soul spiral under the die winds in, soul wisps are sucked into the halo
			name = "drain",
			dur_ms = 700,
			layers = {
				em("dr_spiral", "RING", "Spiral", "low", 0, 650, 3, RAMP, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.65,
					size_start = 11,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					rot_speed = { -260, -260 },
					att_offset = { 0, -1.88, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("dr_wisps", "SPARKS", "SoulWisp", "full", 100, 450, 0.8, RAMP, "linearOut", "linearOut", {
					count = 7,
					lifetime = 0.45,
					speed_range = { 8, 10 },
					shape = "Sphere",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = HALO,
					neon = true,
				}),
				em("dr_glow", "GLOW", "SoftGlow", "low", 250, 400, 3, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.4,
					size_start = 1.0,
					att_offset = HALO,
					neon = true,
				}),
			},
		},
		{ -- [2] rise (pip 3; DECAL + CORE + SMOKE-DUST, 0.8 s): kit Summoning Free VFX + Dark Hole, a rune circle at the fallen enemy, ONE shadow soldier sprite stands up out of black shards
			name = "rise",
			dur_ms = 800,
			layers = {
				B.decal("ri_circle", "MO_RuneSeal", "low", 800, 5, 5, VIOLET),
				em(
					"ri_soldier",
					"CORE",
					"ShadowSoldier",
					"low",
					80,
					720,
					2.1,
					{ PALE, VIOLET, BODY },
					"outCubic",
					"linearOut",
					{
						count = 1,
						lifetime = 0.72,
						size_start = 0.7,
						speed = 1.4,
						spread = 0,
						emit_dir = "Top",
						alpha_keys = { { 0, 0.3 }, { 0.6, 0.3 }, { 1, 1 } },
						neon = true,
					}
				),
				em(
					"ri_shards",
					"SMOKE-DUST",
					"CrystalShard",
					"full",
					0,
					700,
					0.6,
					{ BODY, DEEP, DEEP },
					"linearOut",
					"linearOut",
					{
						count = 8,
						lifetime = 0.6,
						speed_range = { 4, 8 },
						spread = 40,
						rot_speed = { -200, 200 },
						emit_dir = "Top",
						neon = false,
					}
				),
			},
		},
		{ -- [3] reckon (pip 3; CORE + RING + FLASH, 0.6 s): kit Death effect, a reaper skull flares over the halo, a dark ripple rolls out of the die
			name = "reckon",
			dur_ms = 600,
			layers = {
				em("rk_skull", "CORE", "ReaperSkull", "low", 0, 450, 2.6, HOT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.45,
					size_start = 1.0,
					speed = 1.5,
					emit_dir = "Top",
					att_offset = HALO,
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("rk_ripple", "RING", "Shockwave", "low", 0, 550, 11, DARK, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.55,
					size_start = 1.0,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = false,
				}),
				em("rk_gem", "FLASH", "Sparkle4", "full", 0, 250, 0.8, { PALE, VIOLET, VIOLET }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.25,
					size_start = 0.3,
					att_offset = GEM_L,
					neon = true,
				}),
			},
		},
		{ -- [4] cower (pip 5; DECAL + CORE + SMOKE-DUST, 0.8 s): kit DarkOrbSkill mood, a black seal under the boss, a pale-violet eye of dread opens above it, dark smoke presses down
			name = "cower",
			dur_ms = 800,
			layers = {
				B.decal("cw_seal", "MO_RuneSeal", "low", 800, 6, 6, BODY),
				em("cw_eye", "CORE", "FearEye", "low", 0, 800, 3.2, HOT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.8,
					size_start = 1.2,
					att_offset = { 0, 3.2, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em(
					"cw_smoke",
					"SMOKE-DUST",
					"CurlSmoke1",
					"full",
					0,
					700,
					2.0,
					{ BODY, DEEP, DEEP },
					"easeOut",
					"linearOut",
					{
						count = 6,
						lifetime = 0.7,
						speed = 1.4,
						spread = 70,
						size_start = 0.8,
						emit_dir = "Bottom",
						att_offset = { 0, 2.6, 0 },
						neon = false,
					}
				),
			},
		},
		{ -- [5] seize (pip 7; CORE + TRAIL + RING, 0.9 s): kit GigChain, a shackle cuff snaps shut on the strongest enemy, chain streaks drag it back, a crack web on the slam
			name = "seize",
			dur_ms = 900,
			layers = {
				Lms.burst("sz_hand", "CORE", "ShadowHand", "full", 0, 520, 5, DARK, {
					size_start = 1.4,
					speed = 3,
					emit_dir = "Top",
					att_offset = { 0, -0.9, 0 },
				}),
				em("sz_cuff", "CORE", "ShackleCuff", "low", 0, 500, 2.8, RAMP, "snap", "linearOut", {
					count = 1,
					lifetime = 0.5,
					size_start = 5,
					att_offset = { 0, 1.2, 0 },
					rot = { -20, 20 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("sz_chain", "TRAIL", "CK_Chain", "low", 0, 500, 2.8, RAMP, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.35,
					speed_range = { 18, 24 },
					spread = 10,
					squash = -0.5,
					emit_dir = "Back",
					orient = "VelocityParallel",
					neon = true,
				}),
				em("sz_crack", "RING", "KA_CrackNet", "full", 500, 400, 8, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.4,
					size_start = 1.5,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					anchor = "ground",
					neon = true,
				}),
			},
		},
		{ -- [6] chainbolt (pip 7; TRAIL + SPARKS + FLASH, 0.5 s): kit lightning pack, a jagged violet bolt down the lane with soul wisps spitting off it
			name = "chainbolt",
			dur_ms = 500,
			layers = {
				em("cb_bolt", "TRAIL", "E14_Bolt3", "low", 0, 400, 3.0, RAMP, "linearOut", "linearOut", {
					rate = 18,
					lifetime = 0.25,
					speed = 30,
					spread = 6,
					squash = -0.4,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = HALO,
					neon = true,
				}),
				em("cb_wisps", "SPARKS", "SoulWisp", "full", 0, 400, 0.6, HOT, "linearOut", "linearOut", {
					rate = 12,
					lifetime = 0.3,
					speed_range = { 6, 12 },
					spread = 30,
					emit_dir = "Front",
					att_offset = HALO,
					neon = true,
				}),
				em("cb_flash", "FLASH", "Star12", "low", 0, 140, 2.0, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.12,
					size_start = 0.8,
					att_offset = HALO,
					neon = true,
				}),
			},
		},
		{ -- [7] chainbolt_hit (pip 7; TRAIL + SPARKS + FLASH, 0.3 s): three forked bolts crackle over each chained enemy, wisps lift off
			name = "chainbolt_hit",
			dur_ms = 300,
			layers = {
				em("cbh_forks", "TRAIL", "L10_Bolt2", "low", 0, 250, 2.6, HOT, "outCubic", "linearOut", {
					count = 3,
					lifetime = 0.25,
					size_start = 1.2,
					rot = { 0, 360 },
					speed = 0,
					att_offset = { 0, 1, 0 },
					neon = true,
				}),
				em("cbh_wisps", "SPARKS", "SoulWisp", "full", 0, 300, 0.55, RAMP, "linearOut", "linearOut", {
					count = 3,
					lifetime = 0.3,
					speed = 4,
					spread = 40,
					emit_dir = "Top",
					neon = true,
				}),
				em("cbh_flash", "FLASH", "Star4", "low", 0, 200, 2.0, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.2,
					size_start = 1.0,
					neon = true,
				}),
			},
		},
		{ -- [8] muster (TAP 1/4, SIGIL; RING + GLOW + CORE + SPARKS + LIGHT, 0.9 s): kit Summoning + Black Hole, a huge rune seal and a counter-turning soul spiral bloom under the die, a reaper skull rises over the halo
			name = "muster",
			dur_ms = 900,
			layers = {
				em("mu_sigil", "RING", "MO_RuneSeal", "low", 0, 850, 10, { VIOLET, BODY, DEEP }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.85,
					size_start = 1,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					rot_speed = { 80, 80 },
					att_offset = { 0, -1.88, 0 },
					alpha_keys = { { 0, 1 }, { 0.2, 0.15 }, { 0.7, 0.15 }, { 1, 1 } },
					neon = true,
				}),
				em("mu_spiral", "RING", "SoulSpiral", "low", 0, 850, 8, { VIOLET, BODY, DEEP }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.85,
					size_start = 2,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					rot_speed = { -180, -180 },
					att_offset = { 0, -1.86, 0 },
					alpha_keys = { { 0, 1 }, { 0.25, 0.3 }, { 0.7, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("mu_pulse", "GLOW", "SoftGlow", "full", 0, 600, 9, RAMP, "easeOut", "decay", {
					count = 1,
					lifetime = 0.6,
					size_start = 2.0,
					att_offset = HALO,
					alpha_keys = { { 0, 0.7 }, { 0.3, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				em("mu_skull", "CORE", "ReaperSkull", "full", 200, 650, 3.6, HOT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.65,
					size_start = 1.4,
					speed = 2,
					emit_dir = "Top",
					att_offset = HALO,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("mu_souls", "SPARKS", "SoulWisp", "full", 100, 750, 0.9, RAMP, "linearOut", "linearOut", {
					count = 10,
					lifetime = 0.75,
					speed_range = { 4, 8 },
					spread = 50,
					emit_dir = "Top",
					att_offset = { 0, -1.5, 0 },
					neon = true,
				}),
				B.light("mu_light", "full", 0, 500, 14, 3, VIOLET),
			},
		},
		{ -- [9] muster_domain (loop 2 s, HANG beat): the host stands in formation, a slow spiral turns on the ground, soldiers flicker up and out
			name = "muster_domain",
			dur_ms = 2000,
			loop = true,
			layers = {
				B.decal("md_ring", "RingThin", "low", 2000, 12, 12, VIOLET),
				em("md_spiral", "RING", "ArcCircle", "low", 0, 2000, 9, DARK, "linearOut", "linearOut", {
					rate = 1,
					lifetime = 2,
					size_start = 9,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					rot_speed = { 30, 30 },
					att_offset = { 0, -1.86, 0 },
					alpha_keys = { { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.55 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
				em("md_soldiers", "CORE", "ShadowSoldier", "full", 0, 2000, 1.8, RAMP, "linearOut", "linearOut", {
					rate = 2,
					lifetime = 1.4,
					speed = 0.6,
					spread = 180,
					emit_dir = "Top",
					att_offset = { 0, 0.2, 0 },
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.6 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
			},
		},
		{ -- [10] march (surge kill; TRAIL + CORE + SPARKS, 0.5 s): a shadow lancer sprite lunges across the front enemy, a pale slash, harvested wisps rise
			name = "march",
			dur_ms = 500,
			layers = {
				em("ma_slash", "TRAIL", "L07_Slash3", "low", 0, 300, 3.4, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.3,
					size_start = 1.4,
					rot = { 0, 360 },
					neon = true,
				}),
				em("ma_lancer", "CORE", "ShadowSoldier", "low", 0, 350, 1.8, HOT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.35,
					size_start = 1.8,
					speed = 10,
					emit_dir = "Right",
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("ma_souls", "SPARKS", "SoulWisp", "full", 100, 400, 0.6, RAMP, "linearOut", "linearOut", {
					count = 4,
					lifetime = 0.4,
					speed = 3.5,
					spread = 30,
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
		{ -- [11] muster_army (TAP 2/4, MARCH; CORE + TRAIL + SMOKE-DUST + SPARKS, 0.9 s): kit Spawn + SasukeCurseAura, a ranked host of light-made soldier silhouettes marches down the lane under a violet mist
			name = "muster_army",
			dur_ms = 900,
			layers = {
				em(
					"ar_host",
					"CORE",
					"ShadowSoldier",
					"low",
					0,
					800,
					3.4,
					{ PALE, VIOLET, BODY },
					"linearOut",
					"linearOut",
					{
						count = 9,
						lifetime = 0.8,
						size_start = 1.4,
						speed_range = { 14, 20 },
						spread = 22,
						emit_dir = "Front",
						att_offset = HALO,
						alpha_keys = { { 0, 0.5 }, { 0.6, 0.4 }, { 1, 1 } },
						neon = true,
					}
				),
				em("ar_rush", "TRAIL", "StreakRev", "low", 0, 700, 3.2, DARK, "linearOut", "linearOut", {
					count = 8,
					lifetime = 0.5,
					speed_range = { 20, 28 },
					spread = 16,
					squash = -0.6,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = HALO,
					neon = true,
				}),
				em(
					"ar_mist",
					"SMOKE-DUST",
					"CurlSmoke2",
					"full",
					0,
					800,
					3.2,
					{ BODY, DEEP, DEEP },
					"easeOut",
					"linearOut",
					{
						count = 6,
						lifetime = 0.8,
						speed_range = { 6, 10 },
						spread = 25,
						size_start = 1.2,
						emit_dir = "Front",
						att_offset = { 0, -1, 0 },
						neon = false,
					}
				),
				em("ar_souls", "SPARKS", "SoulWisp", "full", 0, 800, 0.7, HOT, "linearOut", "linearOut", {
					rate = 8,
					lifetime = 0.6,
					speed_range = { 8, 14 },
					spread = 30,
					emit_dir = "Front",
					att_offset = HALO,
					neon = true,
				}),
			},
		},
		{ -- [12] muster_seize (TAP 3/4, SEIZING DARKNESS; RING + GLOW + SMOKE-DUST + SPARKS + FLASH, 0.8 s): kit Dark Hole + DarknessBall, a spiked void ring closes on the lane centre, darkness is sucked in, a violet-white flash on the close
			name = "muster_seize",
			dur_ms = 800,
			layers = {
				em(
					"se_void",
					"RING",
					"MO_SpikeRing",
					"low",
					0,
					650,
					5,
					{ VIOLET, BODY, DEEP },
					"easeOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.65,
						size_start = 12.5,
						orient = "VelocityPerpendicular",
						emit_dir = "Top",
						rot_speed = { 140, 140 },
						anchor = "ground",
						alpha_keys = { { 0, 0.4 }, { 0.6, 0.2 }, { 1, 1 } },
						neon = true,
					}
				),
				em("se_dark", "GLOW", "HardGlow", "low", 0, 700, 7.5, { DEEP, DEEP, BODY }, "easeIn", "linearOut", {
					count = 1,
					lifetime = 0.7,
					size_start = 1,
					anchor = "ground",
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.15 }, { 1, 1 } },
					neon = false,
				}),
				em(
					"se_smoke",
					"SMOKE-DUST",
					"CurlSmoke1",
					"full",
					0,
					600,
					3.5,
					{ BODY, DEEP, DEEP },
					"easeOut",
					"linearOut",
					{
						count = 8,
						lifetime = 0.6,
						speed_range = { 10, 14 },
						shape = "Sphere",
						shape_style = "Surface",
						shape_in_out = "Inward",
						size_start = 2.5,
						neon = false,
					}
				),
				em("se_souls", "SPARKS", "SoulWisp", "full", 100, 550, 0.8, RAMP, "linearOut", "linearOut", {
					count = 10,
					lifetime = 0.5,
					speed_range = { 12, 18 },
					shape = "Sphere",
					shape_style = "Surface",
					shape_in_out = "Inward",
					neon = true,
				}),
				em("se_flash", "FLASH", "Star12", "low", 600, 200, 7, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.2,
					size_start = 1.5,
					neon = true,
				}),
			},
		},
	},
	-- Secret grandeur: merge = a soul spiral winds shut over the die and a skull flickers; summon = a soldier silhouette stands up in a rune glow.
	merge = {
		dur_ms = 450,
		layers = {
			em("s03_merge_spiral", "RING", "SoulSpiral", "low", 0, 450, 3.5, HOT, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.45,
				size_start = 8,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				rot_speed = { -240, -240 },
				att_offset = { 0, 1.8, 0 },
				neon = true,
			}),
			em("s03_merge_skull", "CORE", "ReaperSkull", "low", 150, 300, 1.8, HOT, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 0.8,
				att_offset = { 0, 2.4, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			Lms.burst("s03_merge_wave", "GLOW", "HardGlow", "full", 100, 350, 14, { BODY, DEEP, DEEP }, { size_start = 3, ground = true, att_offset = { 0, -1.86, 0 } }),
			em("s03_merge_wisps", "SPARKS", "SoulWisp", "full", 100, 350, 0.5, RAMP, "linearOut", "linearOut", {
				count = 5,
				lifetime = 0.4,
				speed = 4,
				spread = 120,
				emit_dir = "Top",
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 500,
		layers = {
			em(
				"s03_sum_soldier",
				"CORE",
				"ShadowSoldier",
				"low",
				0,
				500,
				2.2,
				{ PALE, VIOLET, BODY },
				"outCubic",
				"linearOut",
				{
					count = 1,
					lifetime = 0.5,
					size_start = 0.8,
					speed = 1.5,
					emit_dir = "Top",
					att_offset = { 0, 0.4, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}
			),
			em("s03_sum_glow", "GLOW", "SoftGlow", "low", 0, 450, 4, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.45,
				size_start = 1,
				alpha_keys = { { 0, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("s03_sum_wisps", "SPARKS", "SoulWisp", "full", 0, 450, 0.5, RAMP, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.5,
				speed = 3,
				spread = 40,
				emit_dir = "Top",
				neon = true,
			}),
		},
	},
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(S03, {
	summon = { { "spear", "erupt", 1.1, S03.palette.mid, 90 }, { "spear", "erupt", 1.1, S03.palette.mid, 270 } },
	merge = { { "chain", "pull", 1.4, S03.palette.mid }, { "chain", "pull", 1.4, S03.palette.hot, 180 } },
	flight = { { "orb", "skim", 1.1, S03.palette.mid } },
	hit = { { "shard", "erupt", 0.9, S03.palette.hot } },
	drain = { { "orb", "pull", 1.3, S03.palette.mid }, { "orb", "pull", 1.3, S03.palette.hot, 180 } },
	rise = { { "spear", "erupt", 1.2, S03.palette.mid }, { "helix", "coil", 5, S03.palette.mid } },
	reckon = { { "sickle", "sweep", 5, S03.palette.mid } },
	cower = { { "ring", "lens", 5, S03.palette.mid } },
	seize = { { "chain", "orbit", 1.5, S03.palette.mid }, { "chain", "orbit", 1.5, S03.palette.hot, 180 } },
	chainbolt = { { "chain", "dash", 1.4, S03.palette.mid, 90 }, { "chain", "dash", 1.4, S03.palette.hot, 90, 0.16 } },
	chainbolt_hit = { { "ring", "lens", 4, S03.palette.mid } },
	muster = { { "vortex", "flare", 7, S03.palette.mid } },
	march = { { "spear", "erupt", 1.2, S03.palette.mid, 90 }, { "spear", "erupt", 1.2, S03.palette.hot, 270 } },
	muster_army = { { "spear", "erupt", 1.4, S03.palette.mid, 60 }, { "spear", "erupt", 1.4, S03.palette.hot, 300 } },
	muster_seize = { { "chain", "rise", 1.8, S03.palette.mid } },
})

return S03
