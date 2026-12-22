--!strict
-- R01 Verdict (Rare, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/R01_Verdict/BRIEF.md).
-- Palette: amethyst body, gold rank chevrons, deep violet trim and warm glints. Gold accents originate from the front of the live cube.
-- Rare caps: <= 3 roles per beat,
-- <= 6 emitters, live <= 30 (Low 15), idle <= 6. Zero meshes, zero summoned figures: the stamp is the FxTex_HexMark sprite.
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md, Boss/KitDump): CrimsonKnight_ParryBurst (bloom + ring: the stamp impact),
-- CrimsonKnight_SlashExample (a sweep line with a core and a wider edge: judgement_sweep), MageOrc_Circle (rune ring: rankup plate,
-- exam sigil). Ability beats follow the REAL moveset ids of Shared/Movesets/Rare.luau R01: rankup (pip 3 third-hit blast), pass
-- (pip 3 kill grade), exam (pip 5 boss mark), judgement (capstone Tap). The brief's pip names differ; the beat maps are below.
-- Beat table (ability index = order below): [1] rankup_flare 250 ms (die), [2] rankup 500 ms (target blast), [3] pass 350 ms
-- (each victim), [4] exam 300 ms (die flare), [5] exam_hang 2000 ms LOOP (anchor enemy, the wiring loops it for the 8-10 s mark),
-- [6] judgement_sweep 350 ms (7a lane line), [7] judgement 450 ms (7b, anchor enemy, at each executed enemy).
local B = require(script.Parent.Parent.W1RaresBuild)
local G = require(script.Parent.Parent.W1EpicRareFx)
local em = B.em

local R01 = {}

local ACC, BODY, DEEP, GLINT, PALE = "#EFAF23", "#682CA1", "#421C63", "#FFF3C4", "#F6D26B"
local HOT = { GLINT, PALE, ACC }
local RAMP = { ACC, BODY, DEEP }
local ORN = { 0, 0.4, -2.1 } -- front of the live 4-stud model

-- Impact (ParryBurst): bloom, the gold-on-purple HexMark stamp on the ground (0.6 s), a thin ring and 1-3 chevron pips that rise over
-- the target (mark stacks). k grows with the enemy.
local function hit(sfx: string, k: number, chevrons: number)
	return {
		dur_ms = 600,
		layers = {
			em("hit_flash" .. sfx, "FLASH", "StarBurst", "low", 0, 200, 3.1 * k, HOT, "easeOut", "decay", {
				count = 1,
				lifetime = 0.2,
				size_start = 2.3 * k,
				att_offset = { 0, 0.65, 0 },
				neon = true,
			}),
			em("hit_stamp" .. sfx, "RING", "HexMark", "low", 0, 600, 3.1 * k, { PALE, ACC, BODY }, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.6,
				size_start = 3.4 * k,
				anchor = "ground",
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.45 }, { 1, 1 } },
				neon = true,
			}),
			em("hit_ring" .. sfx, "RING", "TickRing", "full", 45, 300, 3.8 * k, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.3,
				size_start = 1.6 * k,
				anchor = "ground",
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				neon = true,
			}),
			em("hit_chevrons" .. sfx, "SPARKS", "KneelChevron", "low", 60, 500, 1.5, HOT, "linearOut", "linearOut", {
				count = chevrons,
				lifetime = 0.45,
				speed_range = { 2, 3.5 },
				spread = 25,
				emit_dir = "Top",
				att_offset = { 0, 1.4, 0 },
				neon = true,
			}),
		},
	}
end

R01.schema = 2
R01.id = "R01"
R01.name = "Verdict"
R01.palette = { hot = GLINT, mid = ACC, cool = DEEP }
-- Beat id of each moveset move -> ability list index (ProfileMap for the integrator; the profile never reads it).
R01.moveBeats = { rankup = { 1, 2 }, pass = { 3 }, exam = { 4, 5 }, judgement = { 6, 7 } }
R01.beats = {
	-- Grand idle (O-031, Rare cap 8 live, 7 here): a slow gold hex plate turns under the die (kit MageOrc_Circle), thin gold verdict lines
	-- and rank chevrons climb, a small scale of judgement glints above the die, the top pips pulse.
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			G.plate("idle_plate", "TickRing", "low", 0, 2000, 6, { GLINT, PALE, ACC }, 18, {
				rate = 1,
				count = 0,
				size_start = 5.45,
				att_offset = { 0, -1.9, 0 },
				hold = true,
			}),
			em("idle_lines", "SPARKS", "L04_Column3", "low", 0, 3000, 0.75, { GLINT, ACC, BODY }, "linearOut", "linearOut", {
				rate = 2,
				lifetime = 1,
				speed = 2.2,
				spread = 12,
				squash = -0.6,
				emit_dir = "Top",
				orient = "VelocityParallel",
				att_offset = ORN,
				neon = true,
				hold = true,
			}),
			em("idle_chev", "SPARKS", "E12_Chevrons2", "full", 0, 3000, 0.5, HOT, "linearOut", "linearOut", {
				rate = 1,
				lifetime = 1.6,
				speed = 0.9,
				spread = 20,
				emit_dir = "Top",
				att_offset = ORN,
				neon = true,
				hold = true,
			}),
			em("idle_scale", "SPARKS", "E02_MirrorDiamond2", "full", 0, 3000, 0.9, { GLINT, PALE, ACC }, "easeOut", "snap", {
				rate = 0.5,
				lifetime = 2,
				size_start = 0.8,
				att_offset = { 0, 2.45, -1.8 },
				alpha_keys = { { 0, 1 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
		},
	},
	fire = {
		dur_ms = 250,
		layers = {
			G.flash("fire_scale", "RingThin", "low", 0, 1.1, HOT, { lifetime = 0.15, att_offset = ORN }),
			G.glow("fire_bloom", "SoftGlow", "low", 0, 130, 1.15, HOT, { att_offset = ORN }),
			G.burst("fire_chev", "E12_Chevrons2", "full", 0, 0.25, 2, 3, 0.4, HOT, { att_offset = ORN, emit_dir = "Front", spread = 25 }),
		},
	},
	-- Hex-stamp bolt (<= 0.5 stud) spinning, a thin gold verdict streak behind it and rank chevrons shed.
	flight = G.flight({
		head = "HardGlow",
		headSize = 1.1,
		headSpin = 90,
		tail = "StreakClean",
		tailSize = 5.4,
		tailOffset = 6,
		tailSq = -0.85,
		mote = "E12_Chevrons2",
		moteSize = 0.25,
		hot = { GLINT, PALE, ACC },
		ramp = { GLINT, PALE, ACC },
	}),
	hit = {
		normal = hit("", 1, 1),
		heavy = hit("_heavy", 1.25, 2),
		boss = hit("_boss", 1.7, 3),
	},
	ability = {
		{ -- [1] rankup_flare (FLASH + SPARKS + GLOW 0.25 s; kit Parry burst): the scale of judgement flares over the die, three chevrons jump off it
			name = "rankup_flare",
			dur_ms = 250,
			layers = {
				G.flash("ru_flash", "KneelChevron", "low", 0, 1.6, HOT, { att_offset = ORN }),
				G.burst("ru_chev", "E12_Chevrons2", "low", 65, 0.18, 3, 3, 0.45, HOT, { att_offset = ORN, emit_dir = "Top", spread = 50 }),
				G.glow("ru_glow", "SoftGlow", "full", 0, 200, 1.5, RAMP, { att_offset = ORN }),
			},
		},
		{ -- [2] rankup (CORE + RING + SPARKS 0.5 s; kit Parry burst ring + Slash Example specs): a hex stamp drops from above onto the target, a 10 stud gold-violet ring, six chevron shards
			name = "rankup",
			dur_ms = 500,
			layers = {
				em("rk_stamp", "CORE", "RankSigil", "low", 0, 300, 3.0, HOT, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.3,
					size_start = 5.0,
					speed = 12,
					emit_dir = "Bottom",
					orient = "VelocityPerpendicular",
					att_offset = { 0, 3.5, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.2 }, { 1, 1 } },
					neon = true,
				}),
				G.ring("rk_ring", "TickRing", "low", 200, 300, 20, { PALE, ACC, BODY }, { anchor = "ground" }),
				G.ring("rk_inner", "RankSigil", "full", 210, 290, 8, HOT, { anchor = "ground" }),
				G.burst("rk_shards", "E12_Chevrons2", "full", 200, 0.3, 6, 11, 0.65, HOT),
			},
		},
		{ -- [3] pass (CORE + SPARKS + FLASH 0.35 s; kit Slash Example hit): a small rank seal pops up over each victim that inherits the weakness, glints fly off it
			name = "pass",
			dur_ms = 350,
			layers = {
				em("pa_seal", "CORE", "KneelChevron", "low", 0, 350, 1.3, HOT, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.35,
					size_start = 0.6,
					speed = 3,
					emit_dir = "Top",
					att_offset = { 0, 1.8, 0 },
					neon = true,
				}),
				G.burst("pa_glint", "E12_Chevrons2", "full", 80, 0.25, 3, 4, 0.45, HOT, { emit_dir = "Top", spread = 25 }),
				G.flash("pa_flash", "Star4", "low", 0, 1.15, HOT, { att_offset = { 0, 1.3, 0 } }),
			},
		},
		{ -- [4] exam (FLASH + RING + SPARKS 0.3 s): the seal flares once and a thin ring leaves the die
			name = "exam",
			dur_ms = 300,
			layers = {
				G.flash("ex_flash", "VerdictScale", "low", 0, 1.9, HOT, { att_offset = ORN }),
				G.ring("ex_ring", "RankSigil", "low", 30, 260, 4.3, RAMP, { att_offset = { 0, 2.2, 0 } }),
				G.burst("ex_motes", "ThinStreak", "full", 60, 0.24, 4, 4, 0.5, HOT, { att_offset = ORN }),
			},
		},
		{ -- [5] exam_hang (CORE + GLOW + RING, loop 2 s; kit MageOrc_Circle): a 6 stud rank sigil over the boss under a soft spotlight and a slow hex plate on the floor (play with anchor = enemy until the mark ends)
			name = "exam_hang",
			dur_ms = 2000,
			loop = true,
			layers = {
				em("eh_sigil", "CORE", "KneelChevron", "low", 0, 2000, 3.4, HOT, "easeOut", "snap", {
					rate = 1,
					lifetime = 2,
					size_start = 3.4,
					att_offset = { 0, 3.2, 0 },
					alpha_keys = { { 0, 1 }, { 0.15, 0.08 }, { 0.7, 0.15 }, { 1, 1 } },
					orient = "FacingCameraWorldUp",
					anchor = "enemy",
					neon = true,
					hold = true,
				}),
				G.glow("eh_spot", "SoftGlow", "full", 0, 2000, 6, { PALE, ACC, BODY }, { count = 0, rate = 0.5, lifetime = 2, anchor = "enemy", alpha_keys = { { 0, 0.8 }, { 0.5, 0.6 }, { 1, 1 } }, hold = true }),
				G.plate("eh_plate", "TickRing", "low", 0, 2000, 4.4, { PALE, ACC, BODY }, -30, { count = 0, rate = 0.5, anchor = "enemy", att_offset = { 0, -1.9, 0 }, hold = true }),
			},
		},
		{ -- [6] judgement_sweep (Tap, TRAIL + RING + SPARKS 0.35 s; kit Slash Example line): a gold verdict line over a wider purple edge sweeps the lane while the scale of judgement stamps flat under the die
			name = "judgement_sweep",
			dur_ms = 400,
			layers = {
				em("js_core", "TRAIL", "StreakClean", "low", 0, 300, 2.0, { GLINT, ACC, ACC }, "linearOut", "linearOut", {
					rate = 30,
					lifetime = 0.3,
					speed = 40,
					spread = 2,
					squash = -0.9,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, -0.5, 0 },
					alpha_keys = { { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("js_edge", "TRAIL", "StreakClean", "full", 0, 300, 5.0, { ACC, BODY, DEEP }, "linearOut", "linearOut", {
					rate = 20,
					lifetime = 0.35,
					speed = 36,
					spread = 3,
					squash = -0.85,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, -0.5, 0 },
					alpha_keys = { { 0, 0.4 }, { 0.6, 0.6 }, { 1, 1 } },
					neon = true,
				}),
				G.plate("js_scale", "VerdictScale", "low", 0, 400, 5.5, { GLINT, ACC, BODY }, 0, { anchor = "ground" }),
				G.burst("js_stars", "E12_Chevrons2", "full", 40, 0.3, 6, 22, 0.5, HOT, { emit_dir = "Front", spread = 10 }),
			},
		},
		{ -- [7] judgement (CORE + SPARKS + FLASH 0.45 s, anchor enemy; kit Pull impact): each executed enemy pops in a gold shard burst, the scale tips over it, a hard star flash
			name = "judgement",
			dur_ms = 450,
			layers = {
				G.burst("jd_shards", "E12_Chevrons2", "low", 100, 0.32, 8, 12, 0.6, { GLINT, ACC, BODY }, { neon = false, emit_dir = "Bottom", spread = 55 }),
				em("jd_scale", "RING", "VerdictScale", "low", 0, 450, 2.0, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.45,
					size_start = 3.0,
					att_offset = { 0, 2.2, 0 },
					rot = { -12, 12 },
					neon = true,
				}),
				G.flash("jd_flash", "StarBurst", "low", 100, 3.7, HOT),
				G.plate("jd_circle", "TickRing", "full", 0, 440, 7.5, HOT, -35, { anchor = "ground" }),
			},
		},
	},
	merge = G.merge("r01", "R", { ramp = RAMP, glint = GLINT, ring = "RankSigil", mote = "E12_Chevrons2" }),
	summon = {
		dur_ms = 420,
		layers = {
			G.plate("r01_sm_glow", "RankSigil", "low", 0, 380, 5.2, HOT, 0, {
				speed = 0.01, att_offset = { 0, -1.85, 0 }, light_emission = 0.35,
			}),
			G.burst("r01_sm_motes", "E12_Chevrons2", "low", 20, 0.4, 3, 6, 0.6, RAMP, {
				att_offset = { 0, 1.95, 0 }, emit_dir = "Top", spread = 65, drag = 5,
			}),
		},
	},
}

return R01
