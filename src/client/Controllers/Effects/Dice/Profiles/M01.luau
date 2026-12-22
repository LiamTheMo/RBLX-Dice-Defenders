--!strict
-- M01 Dreadwing (Mythic, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/M01_Dreadwing/BRIEF.md).
-- The flame fin charges from its base to its tip. Rising heat and falling smoke frame the Dread mark.
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md), orange recolour: MageOrc_Meteor + MageOrc_MeteorExp (flame puff + flame
-- streak burst: hit, breath, marks), KingAnt_Wind02 (swirl streak + smoke puff, flame stream: flight, contagion), CrimsonKnight_
-- CurseAura (arc + curl smoke + wisp aura recoloured dread orange: terror_loop, wyrm).
-- REAL moveset (src/shared/Movesets/Mythic.luau, docs/DICE_MOVESETS_W1_NEW.md 5.6): breath (every hit: front + 2 behind, Dread
-- mark), contagion (a Dread enemy dies: the mark jumps to the 2 nearest), terror (Dread enemies are slowed), dominion (passive: no
-- beat), wyrm / sovereign (Evo 1 / 2: Dread rises on the lane), capstone roar (every 8th hit: Dread on all, damage to all).
-- Beat table (ability index = order below): [1] breath 400 ms (at each enemy hit behind the target), [2] contagion 600 ms (at the
-- fallen Dread enemy), [3] contagion_mark 500 ms (at each enemy the mark jumps to), [4] terror 600 ms (at each slowed enemy),
-- [5] terror_loop loop 2000 ms (at each slowed enemy while the slow lasts: play it, cancel it with the status), [6] wyrm 600 ms
-- (at each Dread enemy, Evo 1 and 2), [7] roar 600 ms (on the die: ring), [8] roar_crown 600 ms (on the die), [9] roar_mark 500 ms
-- (at each enemy), [10] roar_mark_boss 500 ms (at a boss: smaller glyph).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1GrandBuild)
local M = require(script.Parent.Parent.MythicBuild)
local em = B.em

local M01 = {}

local ORANGE, DEEP, CHAR, CREAM, GOLD, EMBER = "#F8730C", "#DD4501", "#3D3A47", "#F9F0CE", "#FAD684", "#8A2A06"
local FIRE = { GOLD, ORANGE, EMBER }
local FLAME = { ORANGE, GOLD, CREAM } -- breath: orange -> yellow -> cream
local DREAD = { ORANGE, DEEP, EMBER }
local HOTS = { CREAM, GOLD, ORANGE }
local RED = "#FF3D02"
local SMOKE = { "#6B4A38", CHAR, "#26242D" }
local SHARD = { -2.15, 1.66, 1.93 } -- tip of the model's vertical flame fin
M01.muzzleOffset = SHARD
local SPINE = { -2.2, 0.3, 2.0 } -- flame-fin spine, rear-right vertical edge
local GEMF = { 0, 1.9, -2.0 } -- front side gem on the top chamfer

-- Impact: an orange flat flame puff, eight embers and a flat dark-orange dread sigil on the floor. k grows with the enemy.
local function hit(sfx: string, k: number, chips: number, tier: number)
	local b = H.hit("m01", sfx, k, chips, {
		chip = "Ember",
		chipNeon = true,
		hot = HOTS,
		ramp = FIRE,
		third = function(s, kk)
			return B.decal("hit_sigil" .. s, "DreadMark", "low", 450, 2.6 * kk, 2.6 * kk, DEEP)
		end,
	})
	table.insert(
		b.layers,
		1,
		em(
			"hit_puff" .. sfx,
			"CORE",
			"S01_FlamePuff",
			"low",
			0,
			350,
			4.5 * k,
			{ GOLD, ORANGE, EMBER },
			"outCubic",
			"decay",
			{
				count = 1,
				lifetime = 0.35,
				size_start = 1.6 * k,
				neon = true,
			}
		)
	)
	if tier >= 2 then -- heavy: a fat flame jet climbs off the impact
		table.insert(
			b.layers,
			G.rise(
				"hit_jet" .. sfx,
				"CORE",
				"S01_FlameTongue",
				"full",
				0,
				300,
				2.2 * k,
				FIRE,
				16,
				7,
				11,
				0.3,
				{ spread = 12 }
			)
		)
	end
	if tier >= 3 then -- boss: and a small flame crown flares over it
		table.insert(
			b.layers,
			G.pop(
				"hit_crown" .. sfx,
				"CORE",
				"FlameCrown",
				"full",
				0,
				400,
				4.5,
				{ GOLD, ORANGE, EMBER },
				1.5,
				{ att_offset = { 0, 1.5, 0 } }
			)
		)
	end
	b.dur_ms = 450
	return b
end

-- Dread mark popping over an enemy (the mark itself is one small sprite; a boss gets a smaller one).
local function mark(name: string, dur: number, k: number)
	return {
		name = name,
		dur_ms = dur,
		layers = {
			em(
				name .. "_glyph",
				"CORE",
				"DreadMark",
				"low",
				0,
				500,
				1.0 * k,
				{ GOLD, ORANGE, DEEP },
				"easeOut",
				"decay",
				{
					count = 1,
					lifetime = 0.5,
					size_start = 0.6 * k,
					att_offset = { 0, 2.6, 0 },
					neon = true,
				}
			),
			em(
				name .. "_puff",
				"FLASH",
				"S01_FlamePuff",
				"low",
				0,
				250,
				3 * k,
				{ GOLD, ORANGE, EMBER },
				"easeOut",
				"decay",
				{
					count = 1,
					lifetime = 0.25,
					size_start = 1.0 * k,
					att_offset = { 0, 1.2, 0 },
					neon = true,
				}
			),
			em(name .. "_embers", "SPARKS", "Ember", "full", 0, 400, 0.3, FIRE, "linearOut", "linearOut", {
				count = math.floor(6 * k + 0.5),
				lifetime = 0.4,
				speed = 4,
				spread = 180,
				att_offset = { 0, 1.2, 0 },
				neon = true,
			}),
		},
	}
end

M01.schema = 2
M01.id = "M01"
M01.name = "Dreadwing"
M01.palette = { hot = GOLD, mid = ORANGE, cool = DEEP }
M01.moveBeats = {
	breath = { 1 },
	contagion = { 2, 3 },
	terror = { 4, 5 },
	wyrm = { 6 },
	sovereign = { 6 },
	roar = { 7, 8, 9, 10, 11 },
}
M01.beats = {
	-- IDENTITY (docs/DICE_IDENTITY_VFX.md M01, heat crown and fear fall): a crown of flame tongues on the die top (steady FlameCrown), the
	-- DreadMark hanging 2.5 studs above it, a heat haze that RISES (Mist, thin additive), dark smoke curtains that SINK from the crown and
	-- pool at the base (fear presses down), embers, and a 9 stud ground light pool (Mythic). Roles CORE / SMOKE-DUST / SPARKS / GLOW (4).
	-- Live: crown 1 + mark 1 + haze 6 + curtains 8 + embers 6 + pool 1 = 23 (Mythic cap 28). Low keeps crown + haze. Flare every 14 s:
	-- one breath puff (BreathCone) forward, 0.8 s. Idle ring + counter-turning seal of the O-031 pass are gone (no ring idle).
	idle = {
		dur_ms = 2000,
		loop = true,
		flare = {
			every = 14,
			beat = {
				em("idle_flare_breath", "CORE", "BreathCone", "low", 0, 800, 7, FLAME, "outCubic", "decay", {
					count = 1,
					lifetime = 0.8,
					size_start = 2,
					speed = 4.2,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = GEMF,
					locked_to_part = true,
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		layers = {
			M.steady("idle_crown", "CORE", "FlameCrown", "low", 6.35, FIRE, { 0, 2.65, 0 }, 0.3, false, 0),
			M.steady(
				"idle_mark",
				"CORE",
				"DreadMark",
				"full",
				2.2,
				{ GOLD, ORANGE, DEEP },
				{ 0, 4.9, 0 },
				0.35,
				false,
				0
			),
			M.stream("idle_haze", "SMOKE-DUST", "Mist", "low", 2.6, FLAME, 3, 2, 3.5, {
				spread = 8,
				att_offset = { 0, 2.4, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.8 }, { 1, 1 } },
			}),
			M.stream("idle_curtain", "SMOKE-DUST", "Smoke2", "full", 3.0, SMOKE, 4, 2, 2.2, {
				spread = 22,
				emit_dir = "Bottom",
				att_offset = { -2.1, 2.45, 1.9 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = false,
			}),
			M.stream("idle_embers", "SPARKS", "Ember", "full", 0.8, FIRE, 3, 2, 1.4, {
				spread = 40,
				att_offset = SPINE,
			}),
			M.pool("idle_pool", 9, DREAD),
		},
	},
	-- The lower fin flashes before the crown ignites.
	fire = {
		dur_ms = 250,
		layers = {
			em("fire_flare", "FLASH", "FlameCrown", "low", 60, 150, 2.8, HOTS, "easeOut", "decay", {
				count = 1,
				lifetime = 0.15,
				size_start = 1.0,
				att_offset = SHARD,
				neon = true,
			}),
			em("fire_spine", "FLASH", "SoftGlow", "low", 0, 150, 2.0, { GOLD, ORANGE, DEEP }, "easeOut", "decay", {
				count = 1,
				lifetime = 0.15,
				size_start = 0.8,
				att_offset = SPINE,
				neon = true,
			}),
			em("fire_embers", "SPARKS", "Ember", "full", 0, 250, 0.3, FIRE, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.25,
				speed = 4,
				spread = 180,
				att_offset = SHARD,
				neon = true,
			}),
		},
	},
	-- Cone breath (0.35 s): a flame stream orange -> yellow -> cream, widening (aimed Front, tail offset behind the head: memory
	-- vfx-trail-orientation-rule), a hot head and embers. The three enemies it reaches get the hit beat.
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "S01_FlamePuff", "low", 0, 350, 2.4, { CREAM, GOLD, ORANGE }, "snap", "linearOut", {
				count = 1,
				size_start = 2.4,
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
			B.flightRibbon("m01", { ORANGE, GOLD }, 0.85),
			em("fl_stream", "TRAIL", "FlameStream", "full", 0, 350, 2.4, FLAME, "outCubic", "linearOut", {
				count = 1,
				rate = 24,
				lifetime = 0.3,
				speed = 0.4,
				size_start = 1.4,
				squash = -0.4,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 2.6 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_embers", "SPARKS", "Ember", "full", 0, 350, 0.3, FIRE, "linearOut", "linearOut", {
				count = 1,
				rate = 14,
				lifetime = 0.35,
				speed = 1,
				spread = 25,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = false,
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 8, 1),
		heavy = hit("_heavy", 1.25, 10, 2),
		boss = hit("_boss", 1.7, 12, 3),
	},
	ability = {
		{ -- [1] breath (CORE + SPARKS + FLASH, 0.4 s): kit Fire fist, a narrow flame lick climbs off the enemy with streaks (pip 1: smallest, gold)
			name = "breath",
			dur_ms = 400,
			layers = {
				G.rise("br_lick", "CORE", "S01_FlameTongue", "low", 0, 300, 1.5, FLAME, 30, 5, 9, 0.35, {
					spread = 14,
					drag = 3,
					att_offset = { 0, 0.8, 0 },
				}),
				G.rise("br_streak", "SPARKS", "ThinStreak", "full", 0, 300, 1.4, HOTS, 30, 6, 12, 0.35, {
					spread = 25,
					drag = 5,
					accel = { 0, 20, 0 },
					orient = "VelocityParallel",
					squash = -0.5,
					att_offset = { 0, 0.6, 0 },
				}),
				G.pop("br_puff", "FLASH", "S01_FlamePuff", "low", 0, 220, 3.2, { GOLD, ORANGE, EMBER }, 1.0, {
					att_offset = { 0, 1.2, 0 },
				}),
				em("br_cone", "CORE", "BreathCone", "full", 0, 350, 4, FLAME, "outCubic", "decay", {
					count = 1,
					lifetime = 0.35,
					size_start = 1.2,
					speed = 0.4,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, 0.8, 1.6 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				G.pop("br_mark", "CORE", "DreadMark", "low", 65, 335, 1.6, { GOLD, ORANGE, DEEP }, 0.5, {
					att_offset = { 0, 2.6, 0 },
				}),
			},
		},
		{ -- [2] contagion (SMOKE-DUST + SPARKS + TRAIL, 0.6 s): kit Darkness ball + Fireball jutsu, a black smoke disc, a dark-ember pop, two comets leap away (charcoal accent)
			name = "contagion",
			dur_ms = 600,
			layers = {
				G.flat("ct_disc", "Smoke2", "low", 0, 450, 6.5, SMOKE, 1.0, 0, {
					count = 2,
					role = "SMOKE-DUST",
					neon = false,
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.45 }, { 1, 1 } },
				}),
				G.burst("ct_burst", "Ember", "full", 0, 500, 14, 10, 24, { GOLD, EMBER, CHAR }, {
					drag = 2,
					att_offset = { 0, 1.2, 0 },
				}),
				em("ct_comet", "TRAIL", "FlameStream", "low", 0, 450, 3, FLAME, "linearOut", "linearOut", {
					count = 2,
					lifetime = 0.3,
					speed_range = { 28, 36 },
					spread = 180,
					size_start = 1.2,
					squash = -0.4,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, 1.2, 0 },
					neon = true,
				}),
			},
		},
		{ -- [3] contagion_mark (CORE + RING + SPARKS, 0.5 s): the infection lands, a spinning spiral under a new mark
			name = "contagion_mark",
			dur_ms = 500,
			layers = {
				G.flat("cm_spiral", "Spiral", "full", 0, 450, 4.2, DREAD, 1.0, 360, { count = 2, lifetime = 0.35 }),
				G.pop("cm_mark", "CORE", "DreadMark", "low", 0, 500, 1.0, { GOLD, ORANGE, DEEP }, 0.6, {
					att_offset = { 0, 2.6, 0 },
				}),
				G.burst("cm_motes", "Ember", "low", 0, 400, 6, 3, 8, FIRE, { drag = 3, accel = { 0, 8, 0 } }),
			},
		},
		{ -- [4] terror (DECAL + RING + SPARKS, 0.6 s): kit Chain aura, a spiked clamp closes on the enemy, chains flare, embers are pulled in (pip 5)
			name = "terror",
			dur_ms = 600,
			layers = {
				B.decal("tr_chain", "CK_Chain", "low", 600, 3.4, 3.4, DEEP),
				G.flat("tr_clamp", "DreadSpikeRing", "low", 0, 550, 2.6, { DEEP, ORANGE, EMBER }, 7, 0, {
					count = 1,
					lifetime = 0.55,
					alpha_keys = { { 0, 0.6 }, { 0.6, 0.3 }, { 1, 1 } },
				}),
				G.pull(
					"tr_pull",
					"SPARKS",
					"Ember",
					"full",
					0,
					500,
					0.35,
					FIRE,
					8,
					6,
					10,
					{ att_offset = { 0, 0.8, 0 } }
				),
			},
		},
		{ -- [5] terror_loop (SPARKS + CORE + DECAL, 2 s per cycle): while slowed, a dim chain at the feet, embers and one dread mark overhead
			name = "terror_loop",
			dur_ms = 2000,
			loop = true,
			layers = {
				B.decal("tl_chain", "CK_Chain", "low", 2000, 3.0, 3.0, DEEP),
				em("tl_embers", "SPARKS", "Ember", "full", 0, 2000, 0.3, FIRE, "linearOut", "linearOut", {
					rate = 4,
					lifetime = 1,
					speed_range = { 1, 3 },
					spread = 40,
					emit_dir = "Top",
					neon = true,
					hold = true,
				}),
				em("tl_mark", "CORE", "DreadMark", "low", 0, 2000, 0.9, { GOLD, ORANGE, DEEP }, "easeOut", "snap", {
					rate = 0.5,
					lifetime = 2,
					size_start = 0.8,
					att_offset = { 0, 2.8, 0 },
					alpha_keys = { { 0, 0.7 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
			},
		},
		{ -- [6] wyrm (RING + CORE + SPARKS, 0.6 s): kit Fire vortex, a red flame whirl and column rise from the marked enemy, a big mark, drag sparks (pip 7: largest enemy beat)
			name = "wyrm",
			dur_ms = 600,
			layers = {
				G.flat(
					"wy_whirl",
					"Spiral",
					"full",
					0,
					450,
					6.5,
					{ RED, ORANGE, EMBER },
					1.5,
					540,
					{ count = 3, lifetime = 0.4 }
				),
				G.rise(
					"wy_col",
					"CORE",
					"S01_FlameTongue",
					"low",
					0,
					450,
					2.6,
					{ GOLD, RED, EMBER },
					28,
					8,
					12,
					0.45,
					{
						spread = 10,
						drag = 2,
						shape = "Cylinder",
						shape_style = "Surface",
					}
				),
				G.pop("wy_mark", "CORE", "DreadMark", "low", 0, 600, 1.4, { GOLD, ORANGE, DEEP }, 0.8, {
					att_offset = { 0, 3.0, 0 },
				}),
				G.burst("wy_sparks", "Ember", "full", 0, 500, 10, 18, 30, { GOLD, RED, EMBER }, { drag = 5 }),
			},
		},
		{ -- [7] roar 7a (RING + SMOKE-DUST + SPARKS + FLASH, 0.8 s): ULTIMATE, kit Fire ground + Pull, three staggered shockwaves roll out over a dust ring
			name = "roar",
			dur_ms = 800,
			layers = {
				G.flat("ro_wave1", "RingThick", "low", 0, 700, 14, FIRE, 3, 0, {
					count = 1,
					lifetime = 0.7,
					att_offset = { 0, -1.9, 0 },
				}),
				G.flat("ro_wave2", "Shockwave", "full", 150, 650, 17, DREAD, 2, 0, {
					count = 1,
					lifetime = 0.65,
					alpha_keys = { { 0, 0.48 }, { 1, 1 } },
					att_offset = { 0, -1.9, 0 },
				}),
				G.flat("ro_wave3", "RingThin", "full", 300, 500, 20, DREAD, 2, 0, {
					count = 1,
					lifetime = 0.5,
					att_offset = { 0, -1.9, 0 },
				}),
				G.rise("ro_dust", "SMOKE-DUST", "CurlSmoke1", "full", 125, 500, 3, SMOKE, 24, 8, 14, 0.5, {
					spread = 90,
					emit_dir = "Front",
					neon = false,
					att_offset = { 0, -1.7, 0 },
				}),
				G.burst("ro_embers", "Ember", "low", 0, 500, 12, 8, 16, FIRE, { accel = { 0, 8, 0 } }),
				G.pop("ro_flash", "FLASH", "Star12", "low", 0, 250, 4.2, FIRE, 1.2, {
					alpha_keys = { { 0, 0.38 }, { 1, 1 } },
					att_offset = SHARD,
				}),
			},
		},
		{ -- [8] roar 7b (CORE + RING + GLOW + SPARKS, 0.8 s): ULTIMATE, the flame crown rises over the die on the kit Fire wheel
			name = "roar_crown",
			dur_ms = 800,
			layers = {
				em(
					"rc_crown",
					"CORE",
					"FlameCrown",
					"low",
					0,
					750,
					6.5,
					{ GOLD, ORANGE, EMBER },
					"outCubic",
					"decay",
					{
						count = 1,
						lifetime = 0.75,
						size_start = 1.6,
						speed = 2.5,
						emit_dir = "Top",
						att_offset = { 0, 2.4, 0 },
						alpha_keys = { { 0, 0.4 }, { 0.6, 0.2 }, { 1, 1 } },
						neon = true,
					}
				),
				G.flat("rc_wheel", "RingDash", "full", 0, 550, 3.8, FIRE, 2.6, 720, {
					count = 1,
					lifetime = 0.55,
					att_offset = { 0, 2.4, 0 },
					alpha_keys = { { 0, 0.1 }, { 0.7, 0.1 }, { 1, 1 } },
				}),
				G.flat("rc_wheel2", "CK_DashRing", "full", 0, 550, 5, FIRE, 0.5, -360, {
					count = 1,
					lifetime = 0.55,
					att_offset = { 0, 2.5, 0 },
					alpha_keys = { { 0, 1 }, { 0.4, 0.1 }, { 1, 1 } },
				}),
				em("rc_glow", "GLOW", "SoftGlow", "low", 0, 600, 3.5, DREAD, "easeOut", "decay", {
					count = 1,
					lifetime = 0.6,
					size_start = 1.8,
					att_offset = { 0, 2.8, 0 },
					alpha_keys = { { 0, 0.74 }, { 1, 1 } },
					neon = true,
				}),
				G.rise(
					"rc_tongues",
					"CORE",
					"S01_FlameTongue",
					"full",
					100,
					500,
					1.8,
					{ GOLD, ORANGE, EMBER },
					18,
					2,
					4,
					0.5,
					{
						spread = 35,
						shape = "Cylinder",
						shape_style = "Surface",
						att_offset = { 0, 2.6, 0 },
					}
				),
				G.burst(
					"rc_sparks",
					"Ember",
					"full",
					0,
					500,
					8,
					6,
					14,
					FIRE,
					{ att_offset = { 0, 2.6, 0 }, accel = { 0, 10, 0 } }
				),
			},
		},
		{ -- [9] roar_mark (CORE + RING + SPARKS, 0.5 s): on every enemy, kit Fire exp, a mark over a flat blast ring and radial dragging embers
			name = "roar_mark",
			dur_ms = 500,
			layers = {
				G.pop(
					"rm_mark",
					"CORE",
					"DreadMark",
					"low",
					0,
					500,
					1.1,
					{ GOLD, ORANGE, DEEP },
					0.6,
					{ att_offset = { 0, 2.6, 0 } }
				),
				G.flat("rm_ring", "Shockwave", "low", 0, 400, 5.5, FIRE, 1.2, 0, {}),
				G.burst(
					"rm_embers",
					"Ember",
					"full",
					0,
					450,
					10,
					14,
					24,
					FIRE,
					{ drag = 2, att_offset = { 0, 1.2, 0 } }
				),
			},
		},
		mark("roar_mark_boss", 500, 0.7), -- [10] a smaller glyph on a boss
		{ -- [11] roar_howl (TRAIL + CORE + RING, 0.7 s): ULTIMATE tail, kit Pull lines + Fire ground, speed lines burst off the die over a fire disc and a fat flame jet
			name = "roar_howl",
			dur_ms = 700,
			layers = {
				em("rh_lines", "TRAIL", "ThinStreak", "full", 0, 400, 1.8, HOTS, "linearOut", "linearOut", {
					count = 14,
					lifetime = 0.3,
					speed_range = { 30, 45 },
					drag = 8,
					spread = 180,
					orient = "VelocityParallel",
					squash = -0.6,
					att_offset = { 0, 0.6, 0 },
					neon = true,
				}),
				G.rise("rh_jet", "CORE", "S01_FlamePuff", "low", 0, 450, 3.2, DREAD, 18, 10, 16, 0.4, {
					spread = 14,
					alpha_keys = { { 0, 0.52 }, { 1, 1 } },
					att_offset = { 0, 1.5, 0 },
				}),
				em("rh_cone", "CORE", "BreathCone", "full", 0, 600, 16, FLAME, "outCubic", "decay", {
					count = 1,
					lifetime = 0.6,
					size_start = 3,
					speed = 0.5,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, 0.6, 5 },
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				G.flat("rh_disc", "S01_FlamePuff", "low", 0, 600, 8, DREAD, 2, 0, {
					count = 1,
					lifetime = 0.6,
					att_offset = { 0, -1.9, 0 },
					alpha_keys = { { 0, 1 }, { 0.2, 0.53 }, { 0.8, 0.75 }, { 1, 1 } },
				}),
			},
		},
	},
	-- Mythic merge sting: a small flame crown lifts off the die over a thick ring and an ember burst.
	merge = {
		dur_ms = 550,
		layers = {
			em("mg_crown", "CORE", "FlameCrown", "low", 0, 500, 3.6, { GOLD, ORANGE, EMBER }, "outCubic", "decay", {
				count = 1,
				lifetime = 0.5,
				size_start = 1.0,
				speed = 2,
				emit_dir = "Top",
				att_offset = { 0, 2.2, 0 },
				neon = true,
			}),
			em("mg_puff", "CORE", "BreathCone", "full", 0, 400, 5, FLAME, "outCubic", "decay", {
				count = 1,
				lifetime = 0.4,
				size_start = 1.5,
				speed = 0.4,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0.6, 2.2 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			G.flat("mg_ring", "RingThick", "low", 0, 450, 7, FIRE, 1.5, 0, { att_offset = { 0, -1.9, 0 } }),
			G.burst(
				"mg_embers",
				"Ember",
				"full",
				0,
				450,
				12,
				6,
				14,
				FIRE,
				{ accel = { 0, 8, 0 }, att_offset = { 0, 1.2, 0 } }
			),
		},
	},
	-- Mythic summon sting: the flame crown ignites tongue by tongue (three staggered tongue jets), a flame puff, embers pulled in.
	summon = {
		dur_ms = 500,
		layers = {
			em("sm_crown", "CORE", "FlameCrown", "low", 0, 450, 4.6, { GOLD, ORANGE, EMBER }, "outCubic", "decay", {
				count = 1,
				lifetime = 0.45,
				size_start = 1.4,
				att_offset = { 0, 2.4, 0 },
				neon = true,
			}),
			G.rise("sm_tongues", "CORE", "S01_FlameTongue", "low", 80, 350, 1.8, FLAME, 22, 3, 6, 0.35, {
				spread = 40,
				att_offset = { 0, 2.2, 0 },
			}),
			G.pop("sm_puff", "FLASH", "S01_FlamePuff", "low", 250, 250, 5, { GOLD, ORANGE, EMBER }, 1.5, {
				att_offset = { 0, 1, 0 },
			}),
			G.pull("sm_pull", "SPARKS", "Ember", "full", 0, 400, 0.35, FIRE, 10, 8, 12, { att_offset = { 0, 0.4, 0 } }),
		},
	},
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(M01, {
	summon = { { "streak", "crown", 6, M01.palette.hot }, { "streak", "crown", 6, M01.palette.mid, 180 } },
	merge = { { "helix", "coil", 6, M01.palette.mid }, { "ring", "lens", 7, M01.palette.hot } },
	flight = { { "orb", "skim", 0.9, M01.palette.hot }, { "orb", "skim", 0.78, "#FF531A", 180 } },
	hit = { { "helix", "coil", 4, M01.palette.mid } },
	breath = { { "streak", "sweep", 6, M01.palette.hot }, { "streak", "sweep", 7, M01.palette.mid, 180, 0.1 } },
	contagion = { { "orb", "dash", 1.7, M01.palette.mid, 55 } },
	terror = { { "sickle", "sweep", 6, "#140C22" } },
	wyrm = { { "helix", "coil", 6, M01.palette.mid }, { "star", "rise", 3, M01.palette.hot } },
	roar = { { "helix", "coil", 8, M01.palette.mid }, { "ring", "flare", 9, "#CE4512" } },
	roar_crown = { { "streak", "crown", 8, "#EB610E" }, { "streak", "crown", 8, M01.palette.mid, 180 } },
	roar_mark = { { "shard", "erupt", 1.2, M01.palette.mid } },
	roar_mark_boss = { { "shard", "erupt", 1.5, M01.palette.mid }, { "shard", "erupt", 1.5, M01.palette.hot, 180 } },
	roar_howl = { { "funnel", "coil", 7, M01.palette.mid }, { "ring", "rise", 7, M01.palette.hot } },
})

return M01
