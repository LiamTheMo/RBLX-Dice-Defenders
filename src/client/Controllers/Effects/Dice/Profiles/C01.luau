--!strict
-- C01 Manacite (Common, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/C01_Manacite/BRIEF.md).
-- Look only: the server owns every number. Violet mana crystal on the rear-right top corner (ORN, die-local studs from the
-- model axes note: Roblox = (-x, z, y) of the Blender corner (+x,+y,+z)). Common caps: <= 3 roles per beat, live <= 30 (Low 15), idle <= 2.
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md, Boss/KitDump): MageOrc_Gravity (inward needles: chg_needles),
-- MageOrc_TargetCircle (rune plate under the blast ring: blast_plate), KingAnt_Crack01 (floor crack: blast_crack).
-- Beat table (ability index = order below): [1] splash_charge 560 ms (3a), [2] splash 800 ms (3b), [3] fill 400 ms,
-- [4] fill_big 650 ms (move fillBig) (pip 5), [5] overflow_cast 300 ms (7a), [6] overflow 400 ms (7b). Integrator: C01.splash plays [1] then
-- [2] (at the target); C01.fill [3]; C01.fillBig [4] (ability name fill_big: names are lower case); Tap overflow plays [5] on the die and [6] along the lane.
local B = require(script.Parent.Parent.W1CommonsBuild)
local em = B.em

local C01 = {}

local ACC, BODY, MID, DEEP, GLOW, GLINT = "#C77EF8", "#AA54F4", "#7933B3", "#531F81", "#D9A6FB", "#ECD5F9"
local HOT = { GLINT, GLOW, ACC }
local RAMP = { ACC, BODY, DEEP }
local COOL = { BODY, MID, DEEP }
local GROUND = { 0, -1.9, 0 } -- floor under the die, die-local
local ORN = { -1.8, 2.3, 1.8 } -- outcrop (rear-right top corner, rebuilt +Y rear), die-local

-- Impact: violet 4-point star, 6 chips, one RingThin (3 studs). k grows with the enemy.
local function hit(sfx: string, k: number, chips: number)
	return {
		dur_ms = 400,
		layers = {
			em("hit_star" .. sfx, "FLASH", "Star4", "low", 0, 200, 2.4 * k, HOT, "easeOut", "decay", {
				count = 1,
				lifetime = 0.2,
				size_start = 1.2 * k,
				neon = true,
			}),
			em("hit_chips" .. sfx, "SPARKS", "Chip", "full", 0, 350, 0.35, RAMP, "snap", "linearOut", {
				count = chips,
				lifetime = 0.3,
				speed = 16, drag = 5,
				spread = 180,
				squash = 0.4,
				rot = { 0, 90 },
				rot_speed = { 90, 260 },
				neon = false,
			}),
			em("hit_ring" .. sfx, "RING", "RingThin", "low", 0, 350, 3 * k, RAMP, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.35,
				size_start = 0.8 * k,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				neon = true,
			}),
		},
	}
end

-- "+N%" from the server's per-hit multiplier (Config\Dice vsKind); nil when the hit had no bonus. Kept for DiceWiring.
function C01.bonusText(mult: number?): string?
	if mult == nil or mult <= 1 then
		return nil
	end
	return ("+%d%%"):format(math.floor((mult - 1) * 100 + 0.5))
end

C01.schema = 2
C01.id = "C01"
C01.name = "Manacite"
C01.palette = { hot = GLINT, mid = ACC, cool = DEEP }
-- Beat id of each moveset move -> ability list index (ProfileMap for the integrator; the profile never reads it).
C01.moveBeats = { splash = { 1, 2 }, fill = { 3 }, fillBig = { 4 }, overflow = { 5, 6 } }
C01.beats = {
	-- Idle (<= 6 live): a slow rune ring turns on the ground under the die (kit RNG-Aura ring), a violet pool glow breathes, and
	-- mana motes drift up out of the outcrop (kit ManaCharge motes). live = 1 + 1 + 3.3.
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_ring", "RING", "W1ManaRing", "low", 0, 2000, 6.8, { ACC, BODY, DEEP }, "snap", "snap", {
				rate = 0.6,
				lifetime = 2,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				rot_speed = { 20, 20 },
				att_offset = GROUND,
				alpha_keys = { { 0, 1 }, { 0.3, 0.12 }, { 0.7, 0.12 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_pool", "GLOW", "SoftGlow", "low", 0, 2000, 6.2, { GLOW, ACC, DEEP }, "snap", "snap", {
				rate = 0.6,
				lifetime = 2,
				orient = "VelocityPerpendicular",
				speed = 0.01,
				emit_dir = "Top",
				att_offset = GROUND,
				alpha_keys = { { 0, 1 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_mote", "SPARKS", "ManaMote", "full", 0, 2000, 0.5, { GLOW, ACC, DEEP }, "linearOut", "linearOut", {
				rate = 2.2,
				lifetime = 1.5,
				speed = 1.1,
				spread = 20,
				emit_dir = "Top",
				att_offset = ORN,
				neon = true,
				hold = true,
			}),
		},
	},
	-- Muzzle 0.12 s: the outcrop flares (Star4 + SoftGlow).
	fire = {
		dur_ms = 250,
		layers = {
			em("fire_flare", "FLASH", "Star4", "low", 0, 130, 1.5, HOT, "easeOut", "decay", {
				count = 1,
				lifetime = 0.12,
				size_start = 0.7,
				att_offset = ORN,
				neon = true,
			}),
			em("fire_bloom", "GLOW", "SoftGlow", "low", 0, 160, 2.2, RAMP, "easeOut", "linearOut", {
				count = 1,
				lifetime = 0.16,
				size_start = 1.0,
				att_offset = ORN,
				alpha_keys = { { 0, 0.5 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
	-- Faceted shard bolt, comet tail (CometTail ACC -> DEEP) and two trailing motes; every layer rides the bolt, aimed Front
	-- with the trail offset behind the head (memory vfx-trail-orientation-rule).
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "CrystalShard", "low", 0, 400, 1.0, { GLINT, ACC, DEEP }, "snap", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.25,
				speed = 1.5,
				emit_dir = "Front",
				orient = "VelocityParallel",
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.8, 0.2 }, { 1, 1 } },
				neon = false,
			}),
			em("fl_tail", "TRAIL", "CometTail", "low", 0, 400, 2.4, { ACC, MID, DEEP }, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.6,
				squash = -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 3.3 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.2 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_motes", "SPARKS", "ManaMote", "full", 0, 400, 0.3, { GLOW, ACC, DEEP }, "linearOut", "linearOut", {
				count = 1,
				rate = 10,
				lifetime = 0.35,
				speed = 1,
				spread = 20,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = true,
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 6),
		heavy = hit("_heavy", 1.25, 8),
		boss = hit("_boss", 1.7, 10),
	},
	ability = {
		{ -- [1] 3a charge (GLOW + FLASH, 0.15 s flare after the motes land): the motes and Gravity-style needles collapse onto the outcrop
			name = "splash_charge",
			dur_ms = 560,
			layers = {
				-- kit ManaChargeVFXBlue Ground1: a flat ring that shrinks onto the charge point (7.5 -> 0.9 studs, fades in and out)
				em("chg_ground", "RING", "RingThin", "full", 0, 420, 0.8, { GLOW, ACC, DEEP }, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.5,
					size_start = 5,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					att_offset = { 0, -1.9, 0 },
					alpha_keys = { { 0, 1 }, { 0.16, 0.1 }, { 0.83, 0.1 }, { 1, 1 } },
					neon = true,
				}),
				em("chg_motes", "GLOW", "ManaMote", "low", 0, 400, 0.35, HOT, "linearOut", "linearOut", {
					count = 5,
					lifetime = 0.35,
					speed_range = { 3, 4 },
					shape = "Sphere",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = ORN,
					neon = true,
				}),
				em("chg_needles", "GLOW", "Streak", "full", 0, 400, 0.8, { GLOW, ACC, DEEP }, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.3,
					speed_range = { 4, 5 },
					shape = "Sphere",
					shape_style = "Surface",
					shape_in_out = "Inward",
					orient = "VelocityParallel",
					squash = -0.6,
					att_offset = ORN,
					neon = true,
				}),
				em("chg_flare", "FLASH", "SoftGlow", "low", 380, 150, 2.6, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.15,
					size_start = 1.2,
					att_offset = ORN,
					neon = true,
				}),
			},
		},
		{ -- [2] 3b blast at the target (RING + DECAL + SPARKS): 8 stud ring over a rune plate, floor crack that glows 0.8 s, 10 chips
			name = "splash",
			dur_ms = 800,
			layers = {
				em("blast_ring", "RING", "Shockwave", "low", 0, 400, 8, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.4,
					size_start = 1.5,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}),
				em("blast_plate", "RING", "HexMark", "full", 0, 800, 6, COOL, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.8,
					size_start = 5,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					alpha_keys = { { 0, 0.5 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
				B.decal("blast_crack", "Crack", "low", 800, 5, 5, ACC),
				em("blast_chips", "SPARKS", "Chip", "full", 0, 350, 0.4, RAMP, "snap", "linearOut", {
					count = 10,
					lifetime = 0.35,
					speed = 18, drag = 5,
					spread = 180,
					squash = 0.4,
					rot = { 0, 90 },
					rot_speed = { 90, 260 },
					neon = false,
				}),
			},
		},
		{ -- [3] grunt kill pays 1 mana: one mote drops into the outcrop (not in the brief; kept tiny)
			name = "fill",
			dur_ms = 400,
			layers = {
				em("fill_mote", "GLOW", "ManaMote", "low", 0, 350, 0.35, HOT, "linearOut", "linearOut", {
					count = 2,
					lifetime = 0.35,
					speed = 6,
					spread = 6,
					emit_dir = "Bottom",
					att_offset = { ORN[1], ORN[2] + 2.2, ORN[3] },
					neon = true,
				}),
			},
		},
		{ -- [4] pip 5: Brute/Boss kill pays 3 mana (GLOW + TRAIL): three motes stream in on a ring around the die, then the outcrop pulses
			name = "fill_big",
			dur_ms = 650,
			layers = {
				em("fb_motes", "TRAIL", "ManaMote", "low", 0, 400, 0.4, HOT, "linearOut", "linearOut", {
					count = 3,
					lifetime = 0.4,
					speed_range = { 6, 8 },
					shape = "Disc",
					shape_style = "Surface",
					shape_in_out = "Inward",
					att_offset = { 0, 0.5, 0 },
					neon = true,
				}),
				em("fb_pulse", "GLOW", "SoftGlow", "low", 380, 270, 2.4, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.27,
					size_start = 1.0,
					att_offset = ORN,
					neon = true,
				}),
			},
		},
		{ -- [5] 7a cast (RING + FLASH + GLOW, 0.25 s): ring from the die base to 6 studs
			name = "overflow_cast",
			dur_ms = 300,
			layers = {
				em("oc_ring", "RING", "W1ManaRing", "low", 0, 260, 6, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.25,
					size_start = 2,
					att_offset = { 0, -1.9, 0 },
					orient = "VelocityPerpendicular",
					speed = 0.01,
					emit_dir = "Top",
					neon = true,
				}),
				em("oc_flash", "FLASH", "SoftGlow", "low", 0, 130, 3.2, HOT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.12,
					size_start = 1.5,
					neon = true,
				}),
				em("oc_glow", "GLOW", "SoftGlow", "full", 0, 260, 2.6, RAMP, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.25,
					size_start = 1.2,
					att_offset = ORN,
					alpha_keys = { { 0, 0.5 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{ -- [6] 7b sweep (TRAIL + SPARKS + LIGHT, 0.3 s): a violet light sheet runs down the lane, Star4 sparkles along it, one soft light flash <= 0.25 s
			name = "overflow",
			dur_ms = 400,
			layers = {
				em("sw_sheet", "TRAIL", "StreakClean", "low", 0, 300, 3, RAMP, "linearOut", "linearOut", {
					count = 1,
					rate = 14,
					lifetime = 0.3,
					speed = 40,
					spread = 2,
					squash = -0.8,
					emit_dir = "Front",
					orient = "VelocityParallel",
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("sw_sparks", "SPARKS", "Star4", "full", 0, 300, 0.5, HOT, "linearOut", "linearOut", {
					rate = 40,
					lifetime = 0.3,
					speed_range = { 30, 38 },
					spread = 8,
					emit_dir = "Front",
					rot = { 0, 90 },
					neon = true,
				}),
				B.light("sw_light", "low", 0, 250, 16, 4, ACC),
			},
		},
	},
	merge = B.merge("c01", RAMP, GLINT, "ManaMote"),
	summon = B.summon("c01", RAMP, "ManaMote"),
}

return C01
