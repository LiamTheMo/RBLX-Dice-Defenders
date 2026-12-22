--!strict
-- S02 Ruinshrine (Secret, World 4), schema 2, identity VFX (docs/DICE_IDENTITY_VFX.md section 3b, build: docs/DICE_IDENTITY_VFX_BUILD_SECRET.md).
-- Look only: the server owns every number. Blood red #B01E1E, a domain of unseen cuts: a half-broken shrine gate stands behind the die, thin white
-- cut lines strobe in the air, pale fingers hang from the lintel, a red crack web glows on the floor, black ash rises. Not a ring, not a chevron.
-- Kit looks copied structurally (docs/VFX_KIT_ATLAS.md): DarknessBallPart (black needles: ash), Cero (red energy mood), Big-Crack-01 (floor web),
-- Dark Hole (angular shards: the shrine rise).
-- REAL moveset (src/shared/Movesets/Secret.luau S02): volley (every hit), cleave (4th hit), sweep (3rd hit), scar (kill), arrow (15 s), finger (wave
-- clear), feast (each hit), wide / ten (evo 1), king / twin / rule (evo 2), capstone shrine (Tap).
-- Beat table: [1] volley [2] cleave [3] sweep [4] scar [5] arrow (lane) [6] arrow_blast (target) [7] twin (lane) [8] finger [9] feast [10] wide
-- [11] ten [12] king [13] rule (boss), TAP shrine in four beats: [14] shrine_rise [15] shrine_domain [16] shrine_cross (Feel accent) [17] shrine_ash.
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local M = require(script.Parent.Parent.LmsSecretBuild)
local em, steady, stream, burst, flash = B.em, M.steady, M.stream, M.burst, M.flash

local S02 = {}

local RED, BRIGHT, PALE, BLOOD, ASH, FIRE = "#B01E1E", "#E83A3A", "#FFEDEA", "#6E0F10", "#1A0A0A", "#FF7A2A"
local HOT = { PALE, PALE, BRIGHT }
local RAMP = { PALE, BRIGHT, RED }
local DARK = { BRIGHT, RED, BLOOD }
local FLAME = { "#FFD08A", FIRE, RED }
local GATE = { 0, 3.2, 2.5 } -- the shrine gate behind the die (rear is +z), die-local
local LINTEL = { 0, 4.6, 2.4 } -- where the fingers hang

S02.schema = 2
S02.id = "S02"
S02.name = "Ruinshrine"
S02.palette = { hot = PALE, mid = BRIGHT, cool = BLOOD }
S02.moveBeats = {
	volley = { 1 },
	cleave = { 2 },
	sweep = { 3 },
	scar = { 4 },
	arrow = { 5, 6 },
	twin = { 7, 6 },
	finger = { 8 },
	feast = { 9 },
	wide = { 10 },
	ten = { 11 },
	king = { 12 },
	rule = { 13 },
	shrine = { 14, 15, 16, 17 },
}

local function hit(sfx: string, k: number, chips: number)
	return H.hit("s02", sfx, k, chips, {
		flash = "CK_Burst8",
		chip = "Ember",
		chipNeon = true,
		hot = HOT,
		ramp = DARK,
		third = function(s, kk)
			return burst("s02_hit_cut" .. s, "CORE", "CounterX", "low", 0, 250, 4 * kk, HOT, {
				size_start = 1.2 * kk,
				rot = { -12, 12 },
			})
		end,
	})
end

local function line(
	id: string,
	at: number,
	dur: number,
	size: number,
	ang: number,
	colors: { string },
	o: { [string]: any }?
)
	local opt: { [string]: any } = { size_start = size * 0.6, rot = { ang, ang } }
	for k, v in o or {} do
		opt[k] = v
	end
	return burst(id, "CORE", "CK_Line", "low", at, dur, size, colors, opt)
end

S02.beats = {
	-- Idle (6 emitters, 4 motion systems): gate (sway) + strobing cuts + hanging fingers + a crack web and a red domain pool on the floor + black
	-- ash rising. Live: gate 1 + cuts 4 + fingers 1 + cracks 1 + ash 12 + pool 1 = 20 (Secret idle cap 36). Low keeps gate + cuts.
	idle = {
		dur_ms = 2000,
		loop = true,
		flare = {
			every = 8, -- "cut burst": six slashes radiate from the gate in one beat with a red flash
			beat = {
				burst("fl_cuts", "SPARKS", "CutLines", "full", 0, 500, 3, HOT, {
					count = 6,
					lifetime = 0.5,
					speed_range = { 10, 16 },
					spread = 180,
					rot = { 0, 180 },
					att_offset = GATE,
				}),
				flash("fl_flash", "CK_Burst12", 0, 200, 4.8, RAMP, { att_offset = GATE }),
				flash("fl_glow", "FingerTalisman", 0, 400, 2.75, FLAME, { att_offset = GATE }),
			},
		},
		layers = {
			steady(
				"idle_gate",
				"CORE",
				"ShrineGate",
				"low",
				6.4,
				RAMP,
				{ att_offset = GATE, vis = 0.35 }
			),
			stream("idle_cuts", "SPARKS", "CutLines", "low", 4.5, HOT, {
				rate = 10,
				lifetime = 0.4,
				spread = 180,
				speed = 0.2,
				rot = { 0, 180 },
				shape = "Sphere",
				att_offset = { 0, 1, 0 },
				alpha_keys = { { 0, 0.1 }, { 0.5, 0.2 }, { 1, 1 } },
			}),
			steady(
				"idle_fingers",
				"CORE",
				"FingerTalisman",
				"full",
				2.7,
				FLAME,
				{ att_offset = LINTEL, vis = 0.45 }
			),
			steady("idle_cracks", "RING", "KA_CrackNet", "full", 8, DARK, { ground = true, pool = true, vis = 0.45 }),
			stream("idle_ash", "SMOKE-DUST", "Smoke2", "full", 2.2, { ASH, ASH, BLOOD }, {
				rate = 6,
				lifetime = 2,
				speed = 2.2,
				spread = 40,
				emit_dir = "Top",
				att_offset = { 0, -1.5, 0 },
				size_start = 1.2,
				neon = false,
				alpha_keys = { { 0, 0.6 }, { 0.5, 0.6 }, { 1, 1 } },
			}),
			steady(
				"idle_pool",
				"GLOW",
				"SoftGlow",
				"full",
				9,
				{ RED, BLOOD, BLOOD },
				{ ground = true, pool = true, vis = 0.7 }
			),
		},
	},
	-- Windup 0.15 s: the gate flickers white, two cuts snap.
	fire = {
		dur_ms = 250,
		layers = {
			flash("fire_gate", "Star4", 0, 150, 1.8, HOT, { att_offset = GATE }),
			burst(
				"fire_cuts",
				"SPARKS",
				"CutLines",
				"full",
				0,
				250,
				1.8,
				HOT,
				{ count = 2, lifetime = 0.2, spread = 60, rot = { 0, 180 }, att_offset = { 0, 1.5, -1 } }
			),
		},
	},
	-- A thin white-red cut flying down the lane.
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "CK_Line", "low", 0, 400, 2.65, { PALE, BRIGHT, RED }, "snap", "linearOut", {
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
			B.flightRibbon("s02", { BRIGHT, RED }, 1.08),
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
			em("fl_specks", "SPARKS", "Ember", "full", 0, 400, 0.4, DARK, "linearOut", "linearOut", {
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
		M.beat("volley", 400, { -- [1] three thin white cuts through the target, red bleed specks
			burst(
				"vl_cuts",
				"SPARKS",
				"CutLines",
				"low",
				0,
				300,
				3.4,
				HOT,
				{ count = 3, lifetime = 0.3, rot = { 0, 180 }, spread = 0 }
			),
			burst(
				"vl_bleed",
				"SMOKE-DUST",
				"Ember",
				"full",
				50,
				350,
				0.4,
				DARK,
				{ count = 6, lifetime = 0.35, speed = 5, spread = 90, drag = 4 }
			),
			flash("vl_flash", "Star4", 0, 150, 1.4, HOT, {}),
		}),
		M.beat("cleave", 500, { -- [2] one big diagonal cut, a red afterglow, a chunk falls away
			line("cl_cut", 0, 400, 10, 35, { PALE, PALE, BRIGHT }),
			burst("cl_glow", "GLOW", "SoftGlow", "full", 100, 400, 4, DARK, { size_start = 1.5 }),
			burst(
				"cl_chunks",
				"SPARKS",
				"Chip",
				"full",
				100,
				400,
				0.5,
				DARK,
				{ count = 6, lifetime = 0.4, speed = 5, spread = 60, emit_dir = "Bottom", accel = { 0, -10, 0 } }
			),
		}),
		M.beat("sweep", 500, { -- [3] a horizontal cut sweeps across the lane
			burst("sw_cut", "TRAIL", "StreakClean", "low", 0, 350, 12, { PALE, PALE, BRIGHT }, {
				speed = 22,
				emit_dir = "Right",
				orient = "VelocityParallel",
				squash = -0.8,
				size_start = 6,
			}),
			burst(
				"sw_lines",
				"SPARKS",
				"CutLines",
				"full",
				50,
				350,
				2.6,
				HOT,
				{ count = 5, lifetime = 0.3, speed = 4, spread = 30, rot = { 80, 100 } }
			),
			flash("sw_flash", "Star4", 0, 150, 2, HOT, {}),
		}),
		M.beat("scar", 500, { -- [4] the corpse tears into small cuts: an 8-stud cut burst over a crack mark
			burst(
				"sc_cuts",
				"SPARKS",
				"CutLines",
				"low",
				0,
				450,
				2.2,
				HOT,
				{ count = 14, lifetime = 0.45, speed_range = { 12, 18 }, drag = 5, spread = 180, rot = { 0, 180 } }
			),
			burst(
				"sc_crack",
				"RING",
				"KA_CrackNet",
				"full",
				0,
				500,
				8,
				DARK,
				{ size_start = 3, ground = true, alpha_keys = { { 0, 0.3 }, { 0.6, 0.3 }, { 1, 1 } } }
			),
			flash("sc_flash", "CK_Burst12", 0, 200, 5, RAMP, {}),
		}),
		M.beat("arrow", 700, { -- [5] a long thin flame arrow with an orange-red tail
			burst(
				"ar_head",
				"TRAIL",
				"ArrowStreak",
				"low",
				0,
				600,
				5,
				FLAME,
				{
					speed = 36,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.4,
					size_start = 3,
					att_offset = { 0, 1.5, -1 },
				}
			),
			burst("ar_wake", "TRAIL", "S01_FlameStreak", "full", 60, 600, 6, FLAME, {
				speed = 34,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 1.5, -1 },
			}),
			burst(
				"ar_embers",
				"SPARKS",
				"Ember",
				"full",
				0,
				600,
				0.5,
				FLAME,
				{ count = 12, lifetime = 0.5, speed = 6, spread = 20, emit_dir = "Back", att_offset = { 0, 1.5, -1 } }
			),
			burst(
				"ar_glow",
				"GLOW",
				"SoftGlow",
				"full",
				0,
				400,
				3.5,
				FLAME,
				{ size_start = 1, att_offset = { 0, 1.5, -1 } }
			),
		}),
		M.beat("arrow_blast", 600, { -- [6] the arrow lands: a burning blast
			flash("ab_flash", "CK_Burst12", 0, 220, 9, FLAME, {}),
			burst("ab_ring", "RING", "Shockwave", "low", 0, 500, 10, FLAME, { size_start = 2, ground = true }),
			burst(
				"ab_embers",
				"SPARKS",
				"Ember",
				"full",
				0,
				500,
				0.6,
				FLAME,
				{ count = 16, lifetime = 0.5, speed_range = { 8, 16 }, drag = 4, spread = 180 }
			),
			burst(
				"ab_smoke",
				"SMOKE-DUST",
				"CurlSmoke1",
				"full",
				100,
				500,
				3,
				{ ASH, ASH, BLOOD },
				{ count = 4, lifetime = 0.6, speed = 3, spread = 60, emit_dir = "Top", neon = false }
			),
		}),
		M.beat("twin", 700, { -- [7] evo 2: a second arrow, two parallel flame lines
			burst(
				"tw_a",
				"TRAIL",
				"ArrowStreak",
				"low",
				0,
				600,
				4.5,
				FLAME,
				{
					speed = 36,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.4,
					size_start = 3,
					att_offset = { -0.8, 1.5, -1 },
				}
			),
			burst(
				"tw_b",
				"TRAIL",
				"ArrowStreak",
				"low",
				120,
				580,
				4.5,
				FLAME,
				{
					speed = 36,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.4,
					size_start = 3,
					att_offset = { 0.8, 1.9, -1 },
				}
			),
			burst(
				"tw_embers",
				"SPARKS",
				"Ember",
				"full",
				0,
				600,
				0.5,
				FLAME,
				{ count = 12, lifetime = 0.5, speed = 6, spread = 25, emit_dir = "Back", att_offset = { 0, 1.7, -1 } }
			),
		}),
		M.beat("finger", 600, { -- [8] a pale finger drops onto the lintel with a dull clack and a red pulse
			burst(
				"fg_drop",
				"CORE",
				"FingerTalisman",
				"low",
				0,
				450,
				2.4,
				{ PALE, PALE, BRIGHT },
				{
					speed = 7,
					emit_dir = "Bottom",
					att_offset = { 0, 6, 2.4 },
					alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
				}
			),
			burst("fg_pulse", "GLOW", "SoftGlow", "low", 250, 350, 6, RAMP, { size_start = 1.5, att_offset = LINTEL }),
			burst(
				"fg_dust",
				"SMOKE-DUST",
				"Dust",
				"full",
				300,
				300,
				1.4,
				{ ASH, ASH, BLOOD },
				{ count = 4, lifetime = 0.3, speed = 2, spread = 120, att_offset = LINTEL, neon = false }
			),
		}),
		M.beat("feast", 300, { -- [9] the gate glows brighter with the finger count
			burst("fe_glow", "GLOW", "SoftGlow", "low", 0, 280, 7, RAMP, { size_start = 3, att_offset = GATE }),
			burst(
				"fe_embers",
				"SPARKS",
				"Ember",
				"full",
				0,
				300,
				0.4,
				FLAME,
				{ count = 4, lifetime = 0.3, speed = 4, spread = 40, emit_dir = "Top", att_offset = GATE }
			),
		}),
		M.beat("wide", 400, { -- [10] wider volley lines fan out behind the target
			burst(
				"wd_lines",
				"TRAIL",
				"ThinStreak",
				"low",
				0,
				350,
				3.2,
				HOT,
				{
					count = 4,
					lifetime = 0.35,
					speed = 25,
					spread = 25,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.7,
				}
			),
			burst(
				"wd_cuts",
				"SPARKS",
				"CutLines",
				"full",
				0,
				350,
				3,
				HOT,
				{ count = 7, lifetime = 0.3, speed = 3, spread = 100, rot = { 0, 180 } }
			),
		}),
		M.beat("ten", 500, { -- [11] ten fingers lit: a white flash on the rail and a ringless shiver
			burst(
				"tn_fingers",
				"CORE",
				"FingerTalisman",
				"low",
				0,
				450,
				3.6,
				HOT,
				{ att_offset = LINTEL, size_start = 2.4, alpha_keys = { { 0, 0.1 }, { 0.5, 0.2 }, { 1, 1 } } }
			),
			burst(
				"tn_shiver",
				"SPARKS",
				"StreakRev",
				"full",
				0,
				400,
				2,
				DARK,
				{
					count = 8,
					lifetime = 0.35,
					speed_range = { 10, 16 },
					spread = 180,
					orient = "VelocityParallel",
					squash = -0.6,
				}
			),
			burst("tn_glow", "GLOW", "SoftGlow", "full", 0, 400, 5, RAMP, { size_start = 1.5, att_offset = LINTEL }),
		}),
		M.beat("king", 500, { -- [12] a crown of cut lines: two crossing cuts and a ring of slashes
			line("kg_a", 0, 400, 5, 45, HOT),
			line("kg_b", 0, 400, 5, -45, HOT),
			burst(
				"kg_crown",
				"SPARKS",
				"CutLines",
				"full",
				50,
				400,
				2.2,
				HOT,
				{
					count = 8,
					lifetime = 0.4,
					speed = 2.5,
					shape = "Disc",
					emit_dir = "Top",
					rot = { 0, 180 },
					att_offset = { 0, 1.2, 0 },
				}
			),
			flash("kg_flash", "Star4", 0, 200, 2.4, HOT, {}),
		}),
		M.beat("rule", 900, { -- [13] a huge cut across the boss, a percent chunk falls away
			line("ru_cut", 0, 700, 16, 20, { PALE, PALE, BRIGHT }),
			line("ru_after", 150, 700, 14, 20, DARK, { alpha_keys = { { 0, 0.5 }, { 0.5, 0.5 }, { 1, 1 } } }),
			burst(
				"ru_crack",
				"RING",
				"KA_CrackNet",
				"full",
				0,
				800,
				12,
				DARK,
				{ size_start = 4, ground = true, alpha_keys = { { 0, 0.3 }, { 0.6, 0.3 }, { 1, 1 } } }
			),
			burst(
				"ru_chunks",
				"SPARKS",
				"Chip",
				"full",
				200,
				650,
				0.9,
				DARK,
				{ count = 10, lifetime = 0.6, speed = 4, spread = 40, emit_dir = "Bottom", accel = { 0, -12, 0 } }
			),
		}),
		M.beat(
			"shrine_rise",
			800,
			{ -- [14] TAP 1/4: the gate rises to 14 studs, the cell goes dark red, black shards fall
				burst(
					"sr_gate",
					"CORE",
					"ShrineGate",
					"low",
					0,
					800,
					14,
					{ PALE, BRIGHT, RED },
					{
						size_start = 8,
						att_offset = { 0, 4.5, 2.5 },
						alpha_keys = { { 0, 0.8 }, { 0.4, 0.1 }, { 1, 0.3 } },
					}
				),
				burst(
					"sr_floor",
					"RING",
					"KA_CrackNet",
					"low",
					100,
					700,
					20,
					DARK,
					{ size_start = 6, ground = true, alpha_keys = { { 0, 0.5 }, { 0.5, 0.3 }, { 1, 0.6 } } }
				),
				burst(
					"sr_ash",
					"SMOKE-DUST",
					"Smoke2",
					"full",
					0,
					800,
					3,
					{ ASH, ASH, BLOOD },
					{ count = 8, lifetime = 0.8, speed = 3, spread = 60, emit_dir = "Top", neon = false }
				),
				burst(
					"sr_pool",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					700,
					20,
					{ RED, BLOOD, BLOOD },
					{ size_start = 6, ground = true }
				),
				M.screen("sr_wash", 0, 300, 0.2, BLOOD),
				M.light("sr_light", 0, 800, 18, 4, RED),
			}
		),
		M.beat("shrine_domain", 1100, { -- [15] TAP 2/4: forty-plus cuts flicker across the lane under a red wash
			burst(
				"sd_cuts_a",
				"SPARKS",
				"CutLines",
				"low",
				0,
				1100,
				3.4,
				HOT,
				{
					rate = 60,
					count = 0,
					lifetime = 0.3,
					speed_range = { 12, 24 },
					spread = 40,
					emit_dir = "Front",
					rot = { 0, 180 },
					hold = false,
				}
			),
			burst(
				"sd_cuts_b",
				"SPARKS",
				"CutLines",
				"full",
				0,
				1100,
				3.4,
				HOT,
				{
					rate = 50,
					count = 0,
					lifetime = 0.3,
					speed_range = { 12, 24 },
					spread = 40,
					emit_dir = "Back",
					rot = { 0, 180 },
				}
			),
			burst(
				"sd_floor",
				"RING",
				"KA_CrackNet",
				"full",
				0,
				1100,
				22,
				DARK,
				{ size_start = 20, ground = true, alpha_keys = { { 0, 0.5 }, { 0.5, 0.35 }, { 1, 0.7 } } }
			),
			burst(
				"sd_wash",
				"GLOW",
				"SoftGlow",
				"full",
				0,
				1100,
				24,
				{ RED, BLOOD, BLOOD },
				{ size_start = 12, ground = true, alpha_keys = { { 0, 0.6 }, { 0.5, 0.45 }, { 1, 1 } } }
			),
		}),
		M.beat("shrine_cross", 400, { -- [16] TAP 3/4: the final cross cut
			line("sx_a", 0, 350, 18, 45, { PALE, PALE, BRIGHT }, { size_start = 4 }),
			line("sx_b", 0, 350, 18, -45, { PALE, PALE, BRIGHT }, { size_start = 4 }),
			flash("sx_flash", "Star12", 0, 250, 14, HOT, {}),
			burst("sx_ring", "RING", "Shockwave", "full", 0, 400, 22, RAMP, { size_start = 4, ground = true }),
			burst(
				"sx_cuts",
				"SPARKS",
				"CutLines",
				"full",
				0,
				350,
				3,
				HOT,
				{ count = 12, lifetime = 0.35, speed_range = { 14, 22 }, spread = 180, rot = { 0, 180 } }
			),
		}),
		M.beat("shrine_ash", 1000, { -- [17] TAP 4/4: ash falls, the fingers cool, the floor light fades
			burst(
				"sa_ash",
				"SMOKE-DUST",
				"Smoke2",
				"full",
				0,
				1000,
				3,
				{ ASH, ASH, BLOOD },
				{
					count = 18,
					lifetime = 1,
					speed = 3,
					spread = 70,
					shape = "Disc",
					emit_dir = "Bottom",
					att_offset = { 0, 5.5, 0 },
					neon = false,
				}
			),
			burst(
				"sa_fingers",
				"CORE",
				"FingerTalisman",
				"low",
				0,
				900,
				3.4,
				RAMP,
				{ att_offset = LINTEL, alpha_keys = { { 0, 0.1 }, { 0.5, 0.4 }, { 1, 1 } } }
			),
			burst(
				"sa_glow",
				"GLOW",
				"SoftGlow",
				"low",
				0,
				900,
				16,
				DARK,
				{ size_start = 16, ground = true, alpha_keys = { { 0, 0.4 }, { 1, 1 } } }
			),
		}),
	},
	-- Summon: the gate stamps down in a puff of ash. Merge: every finger flashes, a cut burst leaves the gate.
	summon = {
		dur_ms = 500,
		layers = {
			burst(
				"s02_sum_gate",
				"CORE",
				"ShrineGate",
				"low",
				0,
				450,
				8,
				{ PALE, BRIGHT, RED },
				{
					speed = 8,
					emit_dir = "Bottom",
					att_offset = { 0, 6, 2.5 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.15 }, { 1, 0.4 } },
				}
			),
			burst(
				"s02_sum_ash",
				"SMOKE-DUST",
				"Dust",
				"full",
				250,
				250,
				2.2,
				{ ASH, ASH, BLOOD },
				{ count = 8, lifetime = 0.4, speed = 5, spread = 120, att_offset = { 0, -1.5, 2.5 }, neon = false }
			),
			flash("s02_sum_flash", "CK_Burst8", 250, 200, 4, RAMP, { att_offset = { 0, -1.5, 2.5 } }),
		},
	},
	merge = {
		dur_ms = 450,
		layers = {
			burst(
				"s02_mg_fingers",
				"CORE",
				"FingerTalisman",
				"low",
				0,
				350,
				3.6,
				HOT,
				{ att_offset = LINTEL, size_start = 2.4, alpha_keys = { { 0, 0.1 }, { 0.5, 0.2 }, { 1, 1 } } }
			),
			burst(
				"s02_mg_cuts",
				"SPARKS",
				"CutLines",
				"low",
				100,
				350,
				2.6,
				HOT,
				{
					count = 8,
					lifetime = 0.35,
					speed_range = { 10, 15 },
					spread = 180,
					rot = { 0, 180 },
					att_offset = GATE,
				}
			),
			flash("s02_mg_flash", "CK_Burst8", 100, 200, 4, RAMP, { att_offset = GATE }),
		},
	},
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(S02, {
	summon = { { "frame", "flare", 6, S02.palette.mid }, { "gem", "rise", 1.4, "#FFC755" } },
	merge = { { "sickle", "pull", 4, S02.palette.hot }, { "sickle", "pull", 4, S02.palette.mid, 180 } },
	flight = { { "sickle", "skim", 1.7, S02.palette.hot }, { "sickle", "skim", 1.7, S02.palette.mid, 180 } },
	hit = { { "sickle", "sweep", 4, S02.palette.mid }, { "sickle", "sweep", 4, S02.palette.hot, 180 } },
	volley = { { "sickle", "sweep", 4, S02.palette.mid } },
	cleave = { { "sickle", "sweep", 6, S02.palette.hot } },
	sweep = { { "sickle", "sweep", 6, S02.palette.mid } },
	scar = { { "sickle", "fall", 5, S02.palette.mid } },
	arrow = { { "dart", "dash", 5, "#FFA126", 90 }, { "streak", "dash", 6, S02.palette.mid, 90, 0.14 } },
	arrow_blast = { { "helix", "coil", 6, "#FFA126" } },
	twin = { { "sickle", "sweep", 5, S02.palette.mid }, { "sickle", "sweep", 5, S02.palette.hot, 180 } },
	finger = { { "gem", "rise", 1.6, "#FFC755" } },
	ten = { { "ring", "wheel", 6, "#FFC755" } },
	king = { { "star", "wheel", 6, "#FFC755" } },
	rule = { { "frame", "rise", 6, "#FFC755" } },
	shrine_domain = { { "frame", "flare", 9, "#FFC755" }, { "frame", "rise", 7, S02.palette.mid } },
	shrine_cross = { { "sickle", "sweep", 8, S02.palette.hot }, { "sickle", "sweep", 8, S02.palette.mid, 180, 0.06 } },
	shrine_ash = { { "shard", "scatter", 1.2, S02.palette.mid }, { "shard", "scatter", 1.2, "#140C22", 180 } },
})

return S02
