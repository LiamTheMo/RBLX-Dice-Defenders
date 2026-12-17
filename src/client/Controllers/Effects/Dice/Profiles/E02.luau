--!strict
-- E02 Effigy (Epic, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/E02_Effigy/BRIEF.md).
-- Look only: the server owns every number. Grey stone die, gold belt and glowing fissure on the right top rim (die-local
-- (-1.7, 2.0, 0), model axes note: Roblox = (-x, z, y) of the Blender point), praying stone hands floating at the rear (OrnamentData E02,
-- hover die-local (-1.5, 3.0, 1.5)); the hand rock and the sink are the clip. Epic caps: <= 3 roles per beat, <= 5 layers, live <= 30
-- (Low 15), idle live <= 5.
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md): KingAnt_Crack01 + KA_CrackNet (fissure decal: kneel_crack, prostrate_crack),
-- MageOrc_TargetCircle (rune plate ring: kneel_ring, prostrate_ring), MageOrc_Gravity (inward pull: tribute_flow).
-- REAL moveset (src/shared/Movesets/Epic.luau, docs/DICE_MOVESETS_W1_NEW.md 5.2): kneel (Cd smash + freeze), threshold (Lane gate),
-- tribute (kill a frozen enemy), prostrate (Cd, two front enemies), reckoning (capstone, every 5th kill roots all).
-- Beat table (ability index = order below): [1] kneel 600 ms (at the target), [2] threshold 400 ms (at the crosser),
-- [3] tribute 800 ms (at the frozen victim: gold sparkles rise), [4] tribute_flow 600 ms (on the die: they flow into the hands),
-- [5] prostrate 700 ms (at each smashed enemy), [6] reckoning 700 ms (on the die, rune sweep down the lane floor),
-- [7] reckoning_mark 400 ms (at each rooted enemy: silence glyph).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1EpicRareFx)
local em = B.em

local E02 = {}

local STONE, SHADE, DEEP, GOLD, PALE, GLINT = "#837F97", "#564E63", "#332B3B", "#B89349", "#F2E3A1", "#FBF1C8"
local HOT = { GLINT, PALE, GOLD }
local RAMP = { PALE, GOLD, SHADE }
local DUST = { STONE, SHADE, DEEP }
local HANDS = { -1.5, 2.2, 1.5 } -- die-top anchor (charm removed, O-030), die-local
local FISS = { -1.7, 2.0, 0 } -- glowing fissure on the right top rim

-- Impact: gold star flash, stone chips and a short gold crack on the floor. k grows with the enemy.
local function hit(sfx: string, k: number, chips: number)
	return H.hit("e02", sfx, k, chips, {
		flash = "Star8",
		chip = "Chip",
		hot = HOT,
		ramp = DUST,
		third = function(s, kk)
			return B.decal("hit_crack" .. s, "Crack", "low", 400, 2.2 * kk, 2.2 * kk, PALE)
		end,
	})
end

E02.schema = 2
E02.id = "E02"
E02.name = "Effigy"
E02.palette = { hot = GLINT, mid = GOLD, cool = DEEP }
E02.moveBeats = { kneel = { 1 }, threshold = { 2 }, tribute = { 3, 4 }, prostrate = { 5 }, reckoning = { 6, 7 } }
E02.beats = {
	-- Grand idle (O-031, Epic cap 12 live, 12 here): a stone glyph halo turns over the die (kit TargetCircle plate), a praying-hands pulse
	-- rises off the top, dust falls from the glowing fissure, gold sparkles climb and the fissure light breathes.
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			G.plate("idle_halo", "GlyphRing", "low", 0, 2000, 6, { PALE, GOLD, SHADE }, 30, {
				rate = 1,
				count = 0,
				att_offset = { 0, 1.5, 0 },
				alpha_keys = { { 0, 1 }, { 0.25, 0.3 }, { 0.75, 0.3 }, { 1, 1 } },
				hold = true,
			}),
			em("idle_hands", "SPARKS", "PrayHands", "full", 0, 2000, 1.3, { PALE, GOLD, GOLD }, "easeOut", "linearOut", {
				rate = 1,
				lifetime = 2,
				speed = 0.6,
				spread = 10,
				emit_dir = "Top",
				att_offset = { 0, 2.0, 0 },
				alpha_keys = { { 0, 0.7 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_dust", "SMOKE-DUST", "Dust", "low", 0, 2000, 0.5, DUST, "linearOut", "linearOut", {
				rate = 2,
				lifetime = 2,
				speed = 0.2,
				spread = 40,
				emit_dir = "Bottom",
				accel = { 0, -0.4, 0 },
				att_offset = FISS,
				neon = false,
				hold = true,
			}),
			em("idle_sparks", "SPARKS", "Sparkle4", "full", 0, 2000, 0.4, HOT, "linearOut", "linearOut", {
				rate = 1,
				lifetime = 2,
				speed = 0.9,
				spread = 60,
				emit_dir = "Top",
				att_offset = { 0, 1.2, 0 },
				neon = true,
				hold = true,
			}),
			em("idle_fissure", "SPARKS", "SoftGlow", "full", 0, 2000, 1.8, { PALE, GOLD, GOLD }, "easeOut", "snap", {
				rate = 0.5,
				lifetime = 2,
				size_start = 1.0,
				att_offset = FISS,
				alpha_keys = { { 0, 1 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_seal", "RING", "KneelChevron", "full", 0, 2000, 3.0, { GOLD, SHADE, DEEP }, "linearOut", "linearOut", {
				rate = 0.5,
				lifetime = 2,
				size_start = 2.6,
				att_offset = { 0, -1.9, 0 },
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				alpha_keys = { { 0, 1 }, { 0.3, 0.6 }, { 0.8, 0.6 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
		},
	},
	-- Windup: the hands part (the clip), a gold flare and a dust puff between them.
	fire = {
		dur_ms = 250,
		layers = {
			em("fire_flare", "FLASH", "SoftGlow", "low", 0, 140, 1.8, HOT, "easeOut", "decay", {
				count = 1,
				lifetime = 0.12,
				size_start = 0.8,
				att_offset = HANDS,
				neon = true,
			}),
			G.flash("fire_hands", "PrayHands", "full", 0, 1.6, HOT, { lifetime = 0.14, att_offset = HANDS }),
			em("fire_dust", "SMOKE-DUST", "Dust", "low", 0, 250, 0.8, DUST, "outExpo", "linearOut", {
				count = 3,
				lifetime = 0.25,
				speed = 1.5,
				spread = 60,
				att_offset = HANDS,
				neon = false,
			}),
		},
	},
	-- Slow heavy stone bolt: pale gold core, rock chips and a dust wake; every layer rides the bolt, aimed Front.
	flight = {
		dur_ms = 500,
		layers = {
			em("fl_core", "CORE", "HardGlow", "low", 0, 500, 1.0, { GLINT, PALE, GOLD }, "snap", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.25,
				speed = 0.8,
				emit_dir = "Front",
				orient = "VelocityParallel",
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_rocks", "SPARKS", "Chip", "full", 0, 500, 0.5, DUST, "snap", "linearOut", {
				count = 1,
				rate = 14,
				lifetime = 0.35,
				speed = 2,
				spread = 25,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = true,
				rot = { 0, 360 },
				neon = false,
			}),
			em("fl_dust", "SMOKE-DUST", "Dust", "low", 0, 500, 1.4, DUST, "outExpo", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.4,
				speed = 0.3,
				locked_to_part = true,
				att_offset = { 0, 0, 0.8 },
				alpha_keys = { { 0, 0.5 }, { 0.6, 0.7 }, { 1, 1 } },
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
		{ -- [1] kneel (DECAL + RING + CORE, 0.6 s; kit Crack-01 + TargetCircle): a gold cracked net under the enemy, a stone glyph plate stamps in, a chevron drives down with a spray of chips
			name = "kneel",
			dur_ms = 600,
			layers = {
				B.decal("kneel_crack", "KA_CrackNet", "low", 600, 4.5, 4.5, GOLD),
				G.plate("kneel_plate", "GlyphRing", "low", 0, 600, 5, { PALE, GOLD, SHADE }, 40),
				em("kneel_chev", "CORE", "KneelChevron", "full", 0, 600, 1.4, HOT, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.6,
					size_start = 0.8,
					speed = 2,
					emit_dir = "Bottom",
					att_offset = { 0, 3.2, 0 },
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				G.burst("kneel_chips", "Chip", "full", 100, 0.35, 6, 12, 0.4, DUST, { role = "CORE", neon = false, spread = 80, emit_dir = "Top" }),
			},
		},
		{ -- [2] threshold (DECAL + FLASH + SPARKS, 0.4 s; kit Block pops): a thin gold gate line flashes across the lane, a glyph pops on it and gold streaks jump up
			name = "threshold",
			dur_ms = 400,
			layers = {
				B.decal("thr_line", "CK_Line", "low", 400, 14, 1.4, GOLD),
				G.flash("thr_flash", "SoftGlow", "low", 0, 2.6, HOT),
				G.flash("thr_glyph", "GlyphRing", "full", 60, 3.4, { PALE, GOLD, GOLD }, { lifetime = 0.3 }),
				em("thr_jump", "SPARKS", "ThinStreak", "full", 0, 400, 1.6, HOT, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.35,
					speed = 10,
					spread = 12,
					emit_dir = "Top",
					orient = "VelocityParallel",
					squash = -0.6,
					neon = true,
				}),
			},
		},
		{ -- [3] tribute 3a (SPARKS + CORE + GLOW, 0.8 s; kit HealAoe plus stream): the frozen victim's light rises as gold sparkles and one small praying-hands silhouette
			name = "tribute",
			dur_ms = 800,
			layers = {
				em("tri_rise", "SPARKS", "Sparkle4", "low", 0, 800, 0.5, HOT, "linearOut", "linearOut", {
					count = 10,
					lifetime = 0.8,
					speed_range = { 3, 5 },
					spread = 30,
					emit_dir = "Top",
					neon = true,
				}),
				em("tri_hands", "CORE", "PrayHands", "low", 100, 700, 1.4, { GLINT, PALE, GOLD }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.7,
					size_start = 0.8,
					speed = 2.5,
					emit_dir = "Top",
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				G.glow("tri_glow", "SoftGlow", "full", 0, 600, 3, { PALE, GOLD, GOLD }, { att_offset = { 0, 1.2, 0 } }),
			},
		},
		{ -- [4] tribute 3b (SPARKS + GLOW + FLASH, 0.6 s; kit Gravity inward pull): the sparkles are drawn into the die top, which flares a praying-hands stamp
			name = "tribute_flow",
			dur_ms = 640,
			layers = {
				em("trf_motes", "SPARKS", "Sparkle4", "low", 0, 450, 0.45, HOT, "linearOut", "linearOut", {
					count = 8,
					lifetime = 0.4,
					speed_range = { 3, 4 },
					shape = "Sphere",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = HANDS,
					neon = true,
				}),
				G.glow("trf_pulse", "SoftGlow", "low", 400, 200, 2.0, HOT, { att_offset = HANDS }),
				G.flash("trf_stamp", "PrayHands", "full", 400, 2.2, HOT, { lifetime = 0.22, att_offset = HANDS }),
			},
		},
		{ -- [5] prostrate (RING + DECAL + SPARKS, 0.7 s; kit Shield-Break pop + Crack-01): a spiked ring slams out, a web of cracks, heavy stone debris thrown up (played at each smashed enemy)
			name = "prostrate",
			dur_ms = 700,
			layers = {
				G.ring("pro_spike", "MO_SpikeRing", "low", 0, 450, 6, { PALE, GOLD, SHADE }, { alpha_keys = { { 0, 0.5 }, { 0.5, 0.5 }, { 1, 1 } } }),
				G.ring("pro_wave", "Shockwave", "full", 80, 400, 8, { GLINT, GOLD, SHADE }),
				B.decal("pro_crack", "W2CrackVein", "low", 700, 3.8, 3.8, GOLD),
				G.burst("pro_debris", "Chip", "full", 0, 0.5, 12, 16, 0.6, DUST, { neon = false, spread = 60, emit_dir = "Top", accel = { 0, -20, 0 } }),
			},
		},
		{ -- [6] reckoning 7a (Tap spectacle, TRAIL + RING + FLASH, 0.7 s; kit TargetCircle + Gravity): a glyph plate the width of the lane turns under the die, a gold rune sweep rolls down the lane floor, gold sparks stream with it, the hands flare
			name = "reckoning",
			dur_ms = 700,
			layers = {
				em("rk_sweep", "TRAIL", "StreakClean", "low", 0, 600, 2.4, RAMP, "linearOut", "linearOut", {
					rate = 24,
					lifetime = 0.4,
					speed = 30,
					spread = 3,
					squash = -0.8,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, -1.9, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("rk_sparks", "TRAIL", "Sparkle4", "full", 100, 500, 0.5, HOT, "linearOut", "linearOut", {
					rate = 18,
					lifetime = 0.4,
					speed = 18,
					spread = 12,
					emit_dir = "Front",
					att_offset = { 0, -1.2, 0 },
					neon = true,
				}),
				G.plate("rk_plate", "GlyphRing", "low", 0, 700, 7.5, { GLINT, GOLD, GOLD }, 70, { anchor = "ground" }),
				G.ring("rk_ring", "RingThick", "full", 0, 500, 9, RAMP, { anchor = "ground" }),
				G.flash("rk_flare", "PrayHands", "low", 0, 3.4, HOT, { att_offset = HANDS }),
			},
		},
		{ -- [7] reckoning 7b (CORE + RING + SPARKS, 0.4 s; kit Block / Blocked): a gold padlock stamps over each rooted enemy inside a small glyph ring, chips drift off
			name = "reckoning_mark",
			dur_ms = 400,
			layers = {
				em("rkm_lock", "CORE", "CK_Lock", "low", 0, 400, 1.3, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.4,
					size_start = 0.7,
					att_offset = { 0, 2.6, 0 },
					neon = true,
				}),
				G.ring("rkm_ring", "GlyphRing", "low", 0, 400, 3.4, RAMP, { alpha_keys = { { 0, 0.5 }, { 0.5, 0.5 }, { 1, 1 } } }),
				G.burst("rkm_chips", "Chip", "full", 0, 0.35, 4, 5, 0.3, DUST, { neon = false, spread = 100, emit_dir = "Top" }),
			},
		},
	},
	merge = G.merge("e02", "E", { ramp = RAMP, glint = GLINT, ring = "RingThick", plate = "GlyphRing", mote = "PrayHands" }),
	summon = G.summon("e02", "E", { ramp = RAMP, ring = "GlyphRing", mote = "Chip" }),
}

return E02
