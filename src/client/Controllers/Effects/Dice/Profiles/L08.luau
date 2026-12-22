--!strict
-- L08 Arbiter (Legendary, World 4), schema 2, LEG_B identity pass (brief: docs/DICE_IDENTITY_VFX.md L08, build: docs/DICE_IDENTITY_VFX_BUILD_LEG_B.md).
-- Look only: the server owns every number. Signature idle "the ratchet wheel": an eight-handled wheel (the one steady element) stands
-- behind the die like a halo and turns slowly, three rim gems (grunt green, brute amber, boss red) glow, ivory click sparks, a soft
-- glow. Legendary: <= 3 roles per beat (4 on the verdict ultimate), <= 6 layers, idle live <= 20. Kit shapes copied structurally:
-- RNG-Aura-02 (winged star halo), Summoning Free VFX (disc). Moveset: src/shared/Movesets/Legendary.luau L08.
-- Beat table (ability index): [1] learnG [2] learnB [3] learnK (die, pip 1 per kind) [4] turn (tgt, every 6th hit) [5] chip (tgt)
-- [6] prime (die, boss spawn) [7] reckon (die, life lost) [8] halo (die, Evo 1) [9] verdict_rise (tgt, Tap beat 1) [10] verdict_slam (tgt).
local K = require(script.Parent.Parent.LegBBuild)
local G, em, B = K.G, K.em, K.B

local L08 = {}

local LIME, ACID, DEEP = "#CCFF90", "#A8FF3C", "#366737"
local GREEN, AMBER, RED = "#39FF6A", "#FFB060", "#FF6A5A"
local RAMP = { "#FFFFF4", "#FFE69D", LIME }
local WARM = { "#FFF4D6", "#FFD166", DEEP }
local GEMS = { GREEN, AMBER, RED }
local RIM = { -2.6, 1.8, 0 }

L08.schema = 2
L08.muzzleOffset = { 0, 1.6, -2.08 }
L08.id = "L08"
L08.name = "Arbiter"
L08.palette = { hot = "#FFFFF4", mid = ACID, cool = DEEP }
L08.moveBeats = {
	learnG = { 1 },
	learnB = { 2 },
	learnK = { 3 },
	turn = { 4 },
	chip = { 5 },
	prime = { 6 },
	reckon = { 7 },
	halo = { 8 },
	verdict = { 9, 10 },
}

local function hit(sfx: string, k: number, chips: number, level: number)
	return K.hit("l08", {
		flash = "CK_Burst8",
		chip = "CrystalShard",
		ring = "RingThick",
		hot = RAMP,
		ramp = WARM,
		heavy = function(s, _kk)
			return G.burst(
				"l08_hit_cuts" .. s,
				"ThinStreak",
				"full",
				0,
				350,
				6,
				8,
				16,
				RAMP,
				{ orient = "VelocityParallel", squash = -0.5 }
			)
		end,
		boss = function(s, kk)
			return G.pop("l08_hit_wheel" .. s, "FLASH", "SpokeWheel", "full", 0, 400, 6 * kk, WARM, 2)
		end,
	}, sfx, k, chips, level)
end

L08.beats = {
	-- Eight-spoke wheel behind the die (steady CORE, turning), rim gems, click sparks, glow. Live ~11 (cap 20).
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			K.steady("idle_wheel", "CORE", "SpokeWheel", "low", 6.25, WARM, 20, { 0, 2.0, 1.6 }, 0.32),
			K.stream("idle_gems", "SPARKS", "HardGlow", "low", 0.9, GEMS, 1.5, 2, 1.45, 180, { 0, 2.0, 1.6 }),
			K.stream("idle_clicks", "SPARKS", "Star4", "full", 0.6, RAMP, 1.5, 0.8, 4, 180, { 0, 1.0, 0 }),
			K.steady("idle_glow", "GLOW", "SoftGlow", "full", 5, WARM, 0, { 0, 0.6, 0 }, 0.65),
		},
	},
	fire = K.fire("l08", RAMP, WARM, "SpokeWheel", "Sparkle4", L08.muzzleOffset),
	flight = K.flight("l08", "L03_Blade2", "ThinStreak", WARM, { "#CCFF90", "#8DDE4F", "#345635" }),
	hit = { normal = hit("", 1, 8, 1), heavy = hit("_heavy", 1.25, 10, 2), boss = hit("_boss", 1.7, 12, 3) },
	ability = {
		{ -- [1] learnG (CORE + GLOW + SPARKS, 0.5 s): the grunt gem lights, the wheel clicks forward
			name = "learng",
			dur_ms = 500,
			layers = {
				em(
					"lg_click",
					"CORE",
					"SpokeWheel",
					"low",
					0,
					350,
					6,
					RAMP,
					"easeOut",
					"decay",
					{
						count = 1,
						lifetime = 0.35,
						size_start = 5.5,
						rot_speed = { 130, 130 },
						att_offset = { 0, 1.0, 0 },
						neon = true,
					}
				),
				G.pop(
					"lg_gem",
					"GLOW",
					"HardGlow",
					"full",
					0,
					400,
					2.4,
					{ "#E8FFF0", GREEN, GREEN },
					0.8,
					{ att_offset = RIM }
				),
				G.burst("lg_sparks", "Star4", "full", 0, 300, 4, 3, 7, RAMP, { size_start = 0.5, att_offset = RIM }),
			},
		},
		{ -- [2] learnB (CORE + GLOW + SPARKS, 0.5 s): the brute gem lights, the wheel clicks, crystal chips
			name = "learnb",
			dur_ms = 500,
			layers = {
				em(
					"lb_click",
					"CORE",
					"SpokeWheel",
					"low",
					0,
					350,
					6.4,
					WARM,
					"easeOut",
					"decay",
					{
						count = 1,
						lifetime = 0.35,
						size_start = 5.5,
						rot_speed = { 130, 130 },
						att_offset = { 0, 1.0, 0 },
						neon = true,
					}
				),
				G.pop(
					"lb_gem",
					"GLOW",
					"HardGlow",
					"full",
					0,
					400,
					3,
					{ "#FFF0D8", AMBER, AMBER },
					1,
					{ att_offset = { 2.6, 1.8, 0 } }
				),
				G.burst(
					"lb_chips",
					"CrystalShard",
					"full",
					0,
					300,
					5,
					3,
					8,
					{ "#FFF0D8", AMBER, ACID },
					{ size_start = 0.5, att_offset = { 2.6, 1.8, 0 } }
				),
			},
		},
		{ -- [3] learnK (CORE + FLASH + SPARKS, 0.6 s): the boss gem flares red, the wheel clicks, embers rise
			name = "learnk",
			dur_ms = 600,
			layers = {
				em(
					"lk_click",
					"CORE",
					"SpokeWheel",
					"low",
					0,
					400,
					6.8,
					RAMP,
					"easeOut",
					"decay",
					{
						count = 1,
						lifetime = 0.4,
						size_start = 5.5,
						rot_speed = { 130, 130 },
						att_offset = { 0, 1.0, 0 },
						neon = true,
					}
				),
				G.pop(
					"lk_gem",
					"FLASH",
					"Star12",
					"full",
					0,
					350,
					4,
					{ "#FFE0D8", RED, RED },
					1,
					{ att_offset = { 0, 4.2, 0 } }
				),
				G.rise(
					"lk_embers",
					"SPARKS",
					"Ember",
					"full",
					0,
					450,
					0.5,
					{ "#FFE0D8", RED, "#8A2A20" },
					14,
					3,
					6,
					0.5,
					{ spread = 30, att_offset = { 0, 4.0, 0 } }
				),
			},
		},
		{ -- [4] turn (CORE + FLASH + SPARKS, 0.7 s): the wheel snaps a full turn over the target, a heavy bright slash
			name = "turn",
			dur_ms = 700,
			layers = {
				em(
					"tn_wheel",
					"CORE",
					"SpokeWheel",
					"low",
					0,
					500,
					8,
					RAMP,
					"easeOut",
					"decay",
					{ count = 1, lifetime = 0.5, size_start = 4, rot_speed = { 720, 720 }, neon = true }
				),
				em(
					"tn_slash",
					"CORE",
					"CK_SlashSheet",
					"low",
					150,
					400,
					10,
					RAMP,
					"outCubic",
					"decay",
					{ count = 1, lifetime = 0.4, size_start = 3, rot = { 30, 30 }, neon = true }
				),
				G.pop("tn_flash", "FLASH", "Star8", "full", 150, 250, 4.5, WARM, 1.2),
			},
		},
		{ -- [5] chip (SPARKS + FLASH, 0.4 s): a thin extra slash on the enemy behind
			name = "chip",
			dur_ms = 400,
			layers = {
				em(
					"cp_cut",
					"SPARKS",
					"ThinStreak",
					"low",
					0,
					300,
					2.6,
					RAMP,
					"linearOut",
					"linearOut",
					{
						count = 3,
						lifetime = 0.3,
						speed_range = { 8, 16 },
						spread = 25,
						orient = "VelocityParallel",
						squash = -0.5,
						neon = true,
					}
				),
				G.pop("cp_flash", "FLASH", "Sparkle4", "full", 0, 200, 2.4, WARM, 0.8),
			},
		},
		{ -- [6] prime (CORE + GLOW + FLASH, 0.9 s): wheel and boss gem flash, instantly full, a gold flare
			name = "prime",
			dur_ms = 900,
			layers = {
				em(
					"pr_wheel",
					"CORE",
					"SpokeWheel",
					"low",
					0,
					700,
					10,
					{ "#FFF4C8", ACID, ACID },
					"outCubic",
					"decay",
					{ count = 1, lifetime = 0.7, size_start = 5, att_offset = { 0, 1.0, 0 }, neon = true }
				),
				G.pop(
					"pr_glow",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					700,
					9,
					{ "#FFF4C8", ACID, DEEP },
					3,
					{ att_offset = { 0, 1.0, 0 } }
				),
				G.pop(
					"pr_flare",
					"FLASH",
					"Flare",
					"low",
					0,
					350,
					7,
					{ "#FFF4C8", ACID, ACID },
					2,
					{ att_offset = { 0, 4.2, 0 } }
				),
			},
		},
		{ -- [7] reckon (CORE + RING + SPARKS, 1.0 s): the wheel spins free, an ivory rim runs out across the dice
			name = "reckon",
			dur_ms = 1000,
			layers = {
				em(
					"rk_wheel",
					"CORE",
					"SpokeWheel",
					"low",
					0,
					900,
					7.5,
					WARM,
					"easeOut",
					"decay",
					{
						count = 1,
						lifetime = 0.9,
						size_start = 6,
						rot_speed = { 540, 540 },
						att_offset = { 0, 1.0, 0 },
						neon = true,
					}
				),
				G.flat(
					"rk_rim",
					"RingThick",
					"low",
					100,
					800,
					22,
					RAMP,
					4,
					0,
					{ count = 1, lifetime = 0.8, att_offset = { 0, -1.9, 0 } }
				),
				G.burst("rk_sparkle", "Sparkle4", "full", 0, 700, 12, 5, 14, RAMP, { size_start = 0.6 }),
			},
		},
		{ -- [8] halo (RING + SPARKS + FLASH, 0.9 s): the wheel breaks off and rolls out as a halo of arcs
			name = "halo",
			dur_ms = 900,
			layers = {
				G.flat(
					"ha_wheel",
					"SpokeWheel",
					"low",
					0,
					800,
					16,
					WARM,
					5,
					120,
					{ count = 1, lifetime = 0.8, att_offset = { 0, -1.5, 0 } }
				),
				G.burst(
					"ha_arcs",
					"E11_Arc",
					"low",
					0,
					700,
					10,
					10,
					18,
					RAMP,
					{ size_start = 1.6, att_offset = { 0, 0.6, 0 } }
				),
				G.pop("ha_flash", "FLASH", "Star12", "full", 0, 300, 5, RAMP, 1.5, { att_offset = { 0, 1.0, 0 } }),
			},
		},
		{ -- [9] verdict 1 (CORE + GLOW + SPARKS, 0.5 s): ULTIMATE, the wheel doubles and rises above the strongest enemy
			name = "verdict_rise",
			dur_ms = 500,
			layers = {
				em(
					"vr_wheel",
					"CORE",
					"SpokeWheel",
					"low",
					0,
					480,
					8,
					WARM,
					"easeOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.48,
						size_start = 6,
						speed = 8,
						emit_dir = "Top",
						att_offset = { 0, 6, 0 },
						neon = true,
					}
				),
				G.pop("vr_glow", "GLOW", "SoftGlow", "full", 0, 450, 5.8, { AMBER, DEEP }, 2, { alpha_keys = { { 0, 0.66 }, { 1, 1 } }, att_offset = { 0, 6, 0 } }),
				G.rise("vr_motes", "SPARKS", "ManaMote", "full", 0, 450, 0.6, RAMP, 20, 6, 12, 0.45, { spread = 20 }),
				B.light("vr_verdict_light", "full", 120, 380, 13, 1.2, ACID),
			},
		},
		{ -- [10] verdict 2 (CORE + DECAL + RING + FLASH, 0.7 s): ULTIMATE finish, the wheel slams down, a scale glyph stamps the floor
			name = "verdict_slam",
			dur_ms = 700,
			layers = {
				em(
					"vs_wheel",
					"CORE",
					"SpokeWheel",
					"low",
					0,
					350,
					7,
					WARM,
					"linearOut",
					"decay",
					{
						count = 1,
						lifetime = 0.35,
						size_start = 8,
						speed = 30,
						emit_dir = "Bottom",
						att_offset = { 0, 6, 0 },
						neon = true,
					}
				),
				B.decal("vs_stamp", "VerdictScale", "low", 700, 12, 12, ACID),
				G.flat("vs_ring", "Shockwave", "full", 300, 400, 11, { "#EBC166", AMBER, DEEP }, 3, 0, { count = 1, lifetime = 0.4, alpha_keys = { { 0, 0.42 }, { 0.48, 0.55 }, { 1, 1 } } }),
				G.pop("vs_flash", "FLASH", "Star12", "full", 300, 300, 5.4, WARM, 1.5, { alpha_keys = { { 0, 0.35 }, { 1, 1 } }, att_offset = { 0, 1, 0 } }),
			},
		},
	},
	-- Merge: the wheel spins one full turn.
	merge = K.sting(600, {
		em(
			"mg_wheel",
			"CORE",
			"SpokeWheel",
			"low",
			0,
			550,
			7,
			WARM,
			"outCubic",
			"decay",
			{
				count = 1,
				lifetime = 0.55,
				size_start = 5.5,
				rot_speed = { 650, 650 },
				att_offset = { 0, 1.0, 0 },
				neon = true,
			}
		),
		G.pop("mg_flash", "FLASH", "Star4", "low", 400, 200, 3, RAMP, 1),
		G.burst("mg_motes", "ManaMote", "full", 0, 450, 8, 3, 8, RAMP, { size_start = 0.5, att_offset = { 0, 1, 0 } }),
	}),
	-- Summon: the wheel clicks into place with a spark.
	summon = K.sting(500, {
		em(
			"sm_wheel",
			"CORE",
			"SpokeWheel",
			"low",
			0,
			450,
			6,
			RAMP,
			"easeOut",
			"decay",
			{
				count = 1,
				lifetime = 0.45,
				size_start = 3,
				rot_speed = { 200, 200 },
				att_offset = { 0, 1.0, 0 },
				neon = true,
			}
		),
		G.pop("sm_spark", "FLASH", "Star8", "low", 300, 200, 3, RAMP, 1, { att_offset = { 0, 4, 0 } }),
		G.flat("sm_ring", "RingThin", "full", 0, 400, 7, WARM, 1.5, 0, { att_offset = { 0, -1.9, 0 } }),
	}),
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(L08, {
	summon = { { "star", "wheel", 6, "#FFD166" } },
	merge = { { "gem", "pull", 1.8, L08.palette.hot }, { "gem", "pull", 1.8, "#FFC14D", 180 } },
	flight = { { "gem", "skim", 1.3, "#FFD166" } },
	hit = { { "star", "flare", 4.2, "#FFDC78" } },
	learng = { { "gem", "rise", 1.2, "#39FF6A" } },
	learnb = { { "gem", "rise", 1.2, "#FFB060" } },
	learnk = { { "gem", "rise", 1.2, "#FF6A5A" } },
	turn = { { "star", "wheel", 5, "#FFD166" } },
	chip = { { "gem", "scatter", 1.1, L08.palette.hot } },
	prime = { { "ring", "wheel", 6, "#FFD166" } },
	reckon = { { "star", "wheel", 6, L08.palette.hot } },
	halo = { { "ring", "wheel", 7, "#FFD166" } },
	verdict_rise = { { "star", "wheel", 7, "#FFD166" }, { "ring", "wheel", 7.5, "#DA9D38" } },
	verdict_slam = { { "spear", "fall", 1.8, "#FFD166" }, { "star", "flare", 7, "#E6AE46", 0, 0.35 } },
})

return L08
