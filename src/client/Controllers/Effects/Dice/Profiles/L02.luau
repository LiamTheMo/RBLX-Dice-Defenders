--!strict
-- L02 Warchant (Legendary, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/L02_Warchant/BRIEF.md).
-- Look only: the server owns every number. Bone-tan die with glowing gold pips, four orange side gems (accent flash allowed), curved
-- tusks and green war-paint bands at the front bottom corners, and a small shaman staff with a flame orb floating at the rear
-- (OrnamentData L02, hover die-local (-1.4, 3.5, 1.6), model axes note: Roblox = (-x, z, y) of the Blender point). The staff bob,
-- the dip and the orb pulse are the clip; the layers below are sprites. Legendary caps: <= 3 roles per beat, <= 6 layers, live <= 30
-- (Low 15), idle live <= 9.
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md), orange recolour, downscaled: MageOrc_Gravity (inward ember streaks + floor
-- rings: crush), MageOrc_Meteor + MageOrc_MeteorExp (flame stack + wave ring + ember sparkle + flame streak/puff burst: pyre,
-- collapse_blast, hit), MageOrc_DarkHole (black disc + dark ring, atlas 55-90 studs, ours 14 studs: collapse).
-- REAL moveset (src/shared/Movesets/Legendary.luau, docs/DICE_MOVESETS_W1_NEW.md 5.5): blast (every hit, the hit beat), crush (every
-- 6th hit: pull + blast), chant (wave start: board buff), pyre (cooldown: fire column on the front enemy, 5 s zone), warcry (passive:
-- no beat), capstone collapse (Tap). The brief's pip 3 / 5 / 7 beats are mapped onto them.
-- Beat table (ability index = order below): [1] crush 800 ms (at the target), [2] chant 1200 ms (on the die), [3] pyre 800 ms (at
-- the front enemy), [4] pyre_loop loop 2000 ms (at the front enemy while the zone lasts: play it, cancel it with the zone),
-- [5] collapse 800 ms (at the lane target: vortex), [6] collapse_blast 800 ms (at the lane target: ring + pillar),
-- [7] collapse_orb 500 ms (on the die: the staff orb flares).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1GrandBuild)
local em = B.em

local L02 = {}

local HOT, GOLD, ORANGE, EMBER, OLIVE = "#FFD470", "#F9B309", "#F95C00", "#7A2406", "#333411"
local FIRE = { HOT, ORANGE, EMBER }
local GOLDR = { "#FFE08A", GOLD, ORANGE }
local HOTS = { HOT, GOLD, GOLD }
local SMOKE = { "#6B5A3A", OLIVE, "#1E1D0A" }
local DISC = "#1E1A0A" -- dark gravity decal
local ORB = { -1.4, 2.2, 1.6 } -- die-top anchor (charm removed, O-030), die-local
local GEMF = { 0, 1.9, -2.0 } -- front side gem on the top chamfer

-- Impact: an 8 stud flat two-tone orange burst, eight embers, a ground ring (0.45 s). k grows with the enemy.
local function hit(sfx: string, k: number, chips: number, tier: number)
	local b = H.hit("l02", sfx, k, chips, {
		chip = "Ember",
		chipNeon = true,
		hot = HOTS,
		ramp = FIRE,
		third = function(s, kk)
			return em("hit_ring" .. s, "RING", "RingThick", "low", 0, 450, 5 * kk, FIRE, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.45,
				size_start = 1.2 * kk,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				neon = true,
			})
		end,
	})
	table.insert(
		b.layers,
		1,
		em(
			"hit_burst" .. sfx,
			"CORE",
			"S01_FlamePuff",
			"low",
			0,
			350,
			8 * k,
			{ HOT, ORANGE, EMBER },
			"outCubic",
			"decay",
			{
				count = 1,
				lifetime = 0.35,
				size_start = 3 * k,
				neon = true,
			}
		)
	)
	if tier >= 2 then -- heavy: a flame jet climbs off the blast
		table.insert(
			b.layers,
			G.rise(
				"hit_jet" .. sfx,
				"CORE",
				"S01_FlameTongue",
				"full",
				0,
				300,
				2.4 * k,
				FIRE,
				14,
				7,
				11,
				0.3,
				{ spread = 12 }
			)
		)
	end
	if tier >= 3 then -- boss: and a war-chant ring turns out under it
		table.insert(
			b.layers,
			G.flat("hit_chant" .. sfx, "WarChantRing", "full", 0, 450, 7, FIRE, 2, 60, { count = 1, lifetime = 0.45 })
		)
	end
	b.dur_ms = 450
	return b
end

L02.schema = 2
L02.id = "L02"
L02.name = "Warchant"
L02.palette = { hot = HOT, mid = ORANGE, cool = OLIVE }
L02.moveBeats = {
	crush = { 1 },
	chant = { 2 },
	pyre = { 3, 4 },
	collapse = { 5, 6, 7, 8 },
}
L02.beats = {
	-- IDLE "war banner and gravity coal" (LEG_A, docs/DICE_IDENTITY_VFX.md): a tattered flame pennant on the rear-right staff (one
	-- steady element), a hellfire coal at its top with embers pulled inward into it and flame tongues, a faint chant ring turning round
	-- the coal. 3 roles (CORE / SPARKS / GLOW), 5 emitters, live ~11 (cap 20); Low keeps the pennant and the coal.
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_pennant", "CORE", "Pennant", "low", 0, 2000, 5.2, GOLDR, "linearOut", "linearOut", {
				rate = 1,
				lifetime = 2,
				att_offset = { 0.33, 3.6, 1.6 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_coal", "CORE", "S01_FlamePuff", "low", 0, 2000, 1.8, HOTS, "linearOut", "linearOut", {
				rate = 1,
				lifetime = 2,
				att_offset = { -1.4, 6, 1.6 },
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.35 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_inflow", "SPARKS", "Ember", "full", 0, 2000, 0.5, FIRE, "linearOut", "linearOut", {
				rate = 5,
				lifetime = 1.2,
				speed_range = { 2, 3 },
				shape = "Sphere",
				shape_style = "Surface",
				shape_in_out = "Inward",
				att_offset = { -1.4, 6, 1.6 },
				neon = true,
				hold = true,
			}),
			em("idle_note", "GLOW", "WarChantRing", "full", 0, 2000, 3.2, FIRE, "linearOut", "linearOut", {
				rate = 1,
				lifetime = 2,
				rot_speed = { 20, 20 },
				att_offset = { -1.4, 6, 1.6 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_tongues", "CORE", "S01_FlameTongue", "full", 0, 2000, 1.2, HOTS, "linearOut", "linearOut", {
				rate = 4,
				lifetime = 0.5,
				speed = 2,
				spread = 20,
				emit_dir = "Top",
				att_offset = { -1.4, 6, 1.6 },
				neon = true,
				hold = true,
			}),
		},
	},
	-- Windup: the orb flares and the staff dips toward the lane (the dip is the clip), four embers off the orb.
	fire = {
		dur_ms = 250,
		layers = {
			em("fire_flare", "FLASH", "SoftGlow", "low", 0, 150, 2.6, HOTS, "easeOut", "decay", {
				count = 1,
				lifetime = 0.15,
				size_start = 1.0,
				att_offset = ORB,
				neon = true,
			}),
			em("fire_embers", "SPARKS", "Ember", "full", 0, 250, 0.3, FIRE, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.25,
				speed = 4,
				spread = 180,
				att_offset = ORB,
				neon = true,
			}),
		},
	},
	-- Orange fire bolt with a smoke trail (aimed Front, tail offset behind the head: memory vfx-trail-orientation-rule).
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "CometHead", "low", 0, 400, 1.3, { HOT, ORANGE, EMBER }, "snap", "linearOut", {
				count = 1,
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
			em("fl_tail", "TRAIL", "CometTail", "low", 0, 400, 2.6, FIRE, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.7,
				squash = -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 3.3 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_smoke", "SMOKE-DUST", "CurlSmoke1", "full", 0, 400, 1.2, SMOKE, "linearOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.35,
				speed = 1,
				spread = 20,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.8 },
				locked_to_part = true,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = false,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 8, 1),
		heavy = hit("_heavy", 1.25, 10, 2),
		boss = hit("_boss", 1.7, 12, 3),
	},
	ability = {
		{ -- [1] crush (SPARKS + DECAL + RING, 0.8 s): kit Gravity, olive needles fall inward onto a dark spoke disc, then one orange blast ring (pip 3)
			name = "crush",
			dur_ms = 800,
			layers = {
				G.pull("cr_pull", "SPARKS", "ThinStreak", "full", 0, 500, 1.5, { OLIVE, ORANGE, HOT }, 20, 12, 16, {
					orient = "VelocityParallel",
					squash = -0.5,
					lifetime = 0.5,
					att_offset = { 0, 1, 0 },
				}),
				B.decal("cr_disc", "GravitySpoke", "low", 700, 9, 9, DISC),
				G.flat("cr_burst", "Shockwave", "low", 500, 300, 10, FIRE, 3, 0, { count = 1, lifetime = 0.3 }),
			},
		},
		{ -- [2] chant (RING + SPARKS + FLASH, 1.2 s): kit RNG-Aura floor glyph, a war-chant ring turns and grows across the board, notes of gold rise (pip 3)
			name = "chant",
			dur_ms = 1200,
			layers = {
				G.flat("ch_ring", "WarChantRing", "low", 0, 1000, 20, GOLDR, 4, 40, {
					count = 1,
					lifetime = 1.0,
					att_offset = { 0, -1.9, 0 },
					alpha_keys = { { 0, 1 }, { 0.2, 0.2 }, { 0.7, 0.3 }, { 1, 1 } },
				}),
				G.flat("ch_pulse", "RingThin", "full", 400, 600, 18, GOLDR, 3, 0, {
					count = 1,
					lifetime = 0.6,
					att_offset = { 0, -1.9, 0 },
				}),
				G.rise("ch_notes", "SPARKS", "Star4", "low", 0, 900, 0.8, HOTS, 16, 2, 4, 0.8, {
					spread = 60,
					att_offset = { 0, -1.5, 0 },
				}),
				G.pop(
					"ch_gem",
					"FLASH",
					"Star8",
					"low",
					0,
					200,
					1.4,
					{ ORANGE, GOLD, GOLD },
					0.5,
					{ att_offset = GEMF }
				),
			},
		},
		{ -- [3] pyre (RING + CORE + SPARKS, 0.8 s): kit Flame pillar + Fire ground, a fire disc swells and a hellfire pillar towers on the enemy (pip 5)
			name = "pyre",
			dur_ms = 800,
			layers = {
				G.flat("py_disc", "S01_FlamePuff", "full", 0, 700, 8, FIRE, 2, 0, {
					count = 1,
					lifetime = 0.7,
					alpha_keys = { { 0, 1 }, { 0.2, 0 }, { 0.8, 0.1 }, { 1, 1 } },
				}),
				em("py_pillar", "CORE", "HellPillar", "low", 0, 750, 7, { HOT, ORANGE, EMBER }, "outCubic", "decay", {
					count = 2,
					lifetime = 0.7,
					size_start = 3,
					att_offset = { 0, 3, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.2 }, { 1, 1 } },
					neon = true,
				}),
				em("py_streak", "SPARKS", "ThinStreak", "low", 0, 800, 1.6, HOTS, "linearOut", "linearOut", {
					rate = 18,
					lifetime = 0.5,
					speed_range = { 4, 12 },
					drag = 5,
					accel = { 0, 28, 0 },
					spread = 30,
					orient = "VelocityParallel",
					emit_dir = "Top",
					squash = -0.5,
					neon = true,
				}),
			},
		},
		{ -- [4] pyre_loop (CORE + SPARKS + DECAL, 2 s per cycle): a slow pillar flickers over a scorched rune while the 5 s zone burns
			name = "pyre_loop",
			dur_ms = 2000,
			loop = true,
			layers = {
				em("pl_pillar", "CORE", "HellPillar", "low", 0, 2000, 4.5, FIRE, "easeOut", "decay", {
					rate = 1.5,
					lifetime = 0.8,
					size_start = 3,
					att_offset = { 0, 2, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.4 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
				em("pl_ember", "SPARKS", "Ember", "full", 0, 2000, 0.3, HOTS, "linearOut", "linearOut", {
					rate = 6,
					lifetime = 1,
					speed_range = { 3, 6 },
					spread = 40,
					emit_dir = "Top",
					neon = true,
					hold = true,
				}),
				B.decal("pl_scorch", "MO_RuneSeal", "low", 2000, 9, 9, ORANGE),
			},
		},
		{ -- [5] collapse 7a (RING + GLOW + DECAL + SPARKS, 0.8 s): ULTIMATE, kit Black hole, a gravity well: spiral, dark core, spoke disc, inward shards and embers
			name = "collapse",
			dur_ms = 800,
			layers = {
				em(
					"co_swirl",
					"RING",
					"Spiral",
					"full",
					0,
					600,
					3,
					{ OLIVE, ORANGE, "#1E1A0A" },
					"linearOut",
					"linearOut",
					{
						count = 3,
						lifetime = 0.25,
						size_start = 9,
						orient = "VelocityPerpendicular",
						emit_dir = "Top",
						rot_speed = { 360, 360 },
						att_offset = { 0, 0.3, 0 },
						neon = true,
					}
				),
				em(
					"co_core",
					"GLOW",
					"SoftGlow",
					"full",
					0,
					600,
					5,
					{ "#1E1A0A", "#0E0D05", "#0E0D05" },
					"easeOut",
					"linearOut",
					{
						count = 1,
						lifetime = 0.6,
						size_start = 2.4,
						att_offset = { 0, 1, 0 },
						alpha_keys = { { 0, 0 }, { 0.75, 0 }, { 1, 1 } },
						neon = false,
					}
				),
				B.decal("co_disc", "GravitySpoke", "low", 800, 14, 14, DISC),
				G.pull(
					"co_spokes",
					"SPARKS",
					"Spike",
					"low",
					0,
					600,
					1.6,
					{ OLIVE, "#1E1A0A", "#0E0D05" },
					14,
					9,
					12,
					{
						squash = 0.3,
						neon = false,
						att_offset = { 0, 1, 0 },
					}
				),
				G.pull(
					"co_embers",
					"SPARKS",
					"Ember",
					"full",
					0,
					600,
					0.4,
					FIRE,
					10,
					9,
					12,
					{ att_offset = { 0, 1, 0 } }
				),
			},
		},
		{ -- [6] collapse 7b (RING + FLASH + SPARKS, 0.8 s): ULTIMATE, kit Parry burst + RNG-Aura, two war-chant rings spin out over a shockwave and a white-hot flash
			name = "collapse_blast",
			dur_ms = 800,
			layers = {
				G.flat("cb_chant", "WarChantRing", "low", 0, 700, 22, GOLDR, 3, 90, {
					count = 1,
					lifetime = 0.7,
					alpha_keys = { { 0, 1 }, { 0.15, 0.2 }, { 0.7, 0.3 }, { 1, 1 } },
				}),
				G.flat("cb_chant2", "WarChantRing", "full", 200, 600, 16, FIRE, 2, -120, { count = 1, lifetime = 0.6 }),
				G.flat("cb_ring", "Shockwave", "low", 0, 600, 18, FIRE, 4, 0, { count = 1, lifetime = 0.6 }),
				G.pop("cb_flash", "FLASH", "S01_FlamePuff", "low", 0, 300, 9, { HOT, ORANGE, EMBER }, 3, {
					att_offset = { 0, 1, 0 },
				}),
				G.burst(
					"cb_chips",
					"Ember",
					"full",
					0,
					500,
					14,
					16,
					30,
					FIRE,
					{ drag = 5, att_offset = { 0, 0.5, 0 } }
				),
			},
		},
		{ -- [7] collapse 7c (FLASH + GLOW, 0.5 s): the staff orb flares white-hot (on the die)
			name = "collapse_orb",
			dur_ms = 500,
			layers = {
				G.pop(
					"cbo_flare",
					"FLASH",
					"Star12",
					"low",
					0,
					250,
					3.4,
					{ "#FFF1C2", HOT, ORANGE },
					1.2,
					{ att_offset = ORB }
				),
				em("cbo_glow", "GLOW", "SoftGlow", "low", 0, 450, 3.6, HOTS, "easeOut", "decay", {
					count = 1,
					lifetime = 0.45,
					size_start = 1.2,
					att_offset = ORB,
					alpha_keys = { { 0, 0.4 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{ -- [8] collapse 7d (RING + CORE + SPARKS + FLASH, 0.9 s): ULTIMATE finish, kit Flame pillar + Gigantic crush, three hellfire pillars erupt from a fire disc, lines climb
			name = "collapse_hellfire",
			dur_ms = 900,
			layers = {
				G.flat("hf_disc", "S01_FlamePuff", "low", 0, 800, 14, FIRE, 3, 0, {
					count = 1,
					lifetime = 0.8,
					alpha_keys = { { 0, 1 }, { 0.2, 0 }, { 0.8, 0.1 }, { 1, 1 } },
				}),
				em("hf_pillar", "CORE", "HellPillar", "low", 0, 800, 13, { HOT, ORANGE, EMBER }, "outCubic", "decay", {
					count = 3,
					lifetime = 0.75,
					size_start = 5,
					spread = 30,
					speed = 1,
					emit_dir = "Top",
					att_offset = { 0, 5, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.15 }, { 1, 1 } },
					neon = true,
				}),
				G.rise(
					"hf_tongues",
					"CORE",
					"S01_FlameTongue",
					"full",
					100,
					600,
					4,
					FIRE,
					16,
					14,
					20,
					0.5,
					{ spread = 10, drag = 3 }
				),
				em("hf_lines", "SPARKS", "ThinStreak", "full", 0, 700, 2.4, HOTS, "linearOut", "linearOut", {
					rate = 26,
					lifetime = 0.4,
					speed_range = { 10, 24 },
					accel = { 0, 60, 0 },
					drag = 3,
					spread = 18,
					orient = "VelocityParallel",
					emit_dir = "Top",
					squash = -0.6,
					neon = true,
				}),
				G.pop(
					"hf_flash",
					"FLASH",
					"Star12",
					"low",
					0,
					250,
					7,
					{ "#FFF1C2", HOT, ORANGE },
					2,
					{ att_offset = { 0, 2, 0 } }
				),
			},
		},
	},
	-- Legendary merge sting: a war-chant ring turns out from the die, the orb pulses, embers rise.
	merge = {
		dur_ms = 550,
		layers = {
			G.flat("mg_chant", "WarChantRing", "low", 0, 500, 9, GOLDR, 2, 90, { att_offset = { 0, -1.9, 0 } }),
			G.pop("mg_orb", "GLOW", "SoftGlow", "low", 0, 400, 3.2, HOTS, 1, { att_offset = ORB }),
			G.burst(
				"mg_embers",
				"Ember",
				"full",
				0,
				450,
				10,
				5,
				12,
				FIRE,
				{ accel = { 0, 8, 0 }, att_offset = { 0, 1.2, 0 } }
			),
		},
	},
	-- Legendary summon sting: a short hellfire pillar and a flame ring mark the arrival.
	summon = {
		dur_ms = 500,
		layers = {
			em("sm_pillar", "CORE", "HellPillar", "low", 0, 450, 5, { HOT, ORANGE, EMBER }, "outCubic", "decay", {
				count = 1,
				lifetime = 0.45,
				size_start = 2,
				att_offset = { 0, 1.8, 0 },
				alpha_keys = { { 0, 0.3 }, { 0.6, 0.2 }, { 1, 1 } },
				neon = true,
			}),
			G.flat("sm_ring", "RingThick", "low", 0, 400, 6, FIRE, 1.5, 0, { att_offset = { 0, -1.9, 0 } }),
			G.burst("sm_sparks", "Ember", "full", 0, 400, 8, 3, 8, FIRE, { accel = { 0, 6, 0 } }),
		},
	},
	-- Summon: the banner unfurls from the staff. Merge: a drum thump, embers pulled in then one pop.
	summon = {
		dur_ms = 500,
		layers = {
			em("l02_sum_banner", "CORE", "Pennant", "low", 0, 500, 5.2, GOLDR, "outCubic", "decay", {
				count = 1,
				lifetime = 0.5,
				size_start = 1.5,
				att_offset = { 0.33, 3.6, 1.6 },
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.35 }, { 1, 1 } },
				neon = true,
			}),
			em("l02_sum_embers", "SPARKS", "Ember", "full", 0, 450, 0.35, FIRE, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.45,
				speed = 3,
				spread = 40,
				emit_dir = "Top",
				att_offset = ORB,
				neon = true,
			}),
		},
	},
	merge = {
		dur_ms = 450,
		layers = {
			G.pull("l02_merge_pull", "SPARKS", "Ember", "low", 0, 300, 0.4, FIRE, 8, 8, 12, { lifetime = 0.3 }),
			G.pop("l02_merge_pop", "FLASH", "S01_FlamePuff", "low", 250, 200, 5, HOTS, 1.5, { lifetime = 0.2 }),
		},
	},
}

return L02
