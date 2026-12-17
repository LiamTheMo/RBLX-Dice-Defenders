--!strict
-- C03 Mauler (Common, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/C03_Mauler/BRIEF.md).
-- Look only: the server owns every number. Frost palette, blunt and heavy: mist and rings carry the weight, not die motion.
-- The frost-hammer charm (ornament C03_orn, OrnamentData C03) hovers rear-right; its windup / slam is the ornament kick.
-- Common caps: <= 3 roles per beat, live <= 30 (Low 15), idle <= 6.
-- Kit effects copied structurally (Boss/KitDump): KingAnt_Crack01 (ground crack decal: hit_crack, quake_web, slam_crack),
-- KingAnt_ShieldBreak01 (fan of shard sprites + a Shockwave ring: hit_shards / hit_ring).
-- Beat table (ability index = order below): [1] quake 1200 ms (3a ring + web, on the die), [2] quake_snow 1500 ms (3b, at
-- each slowed enemy), [3] crack 4000 ms (pip 5 sigil on the target), [4] slam_windup 500 ms (7a), [5] slam 600 ms (7b cone
-- and crack line toward the front enemy), [6] slam_stun 1500 ms (7c, at each stunned enemy). The brief's pip-5 BADGE and
-- 7b TRAIL roles are an emitter sigil (CORE) and a decal (DECAL): a badge layer is a text plate and a trail needs a flight.
local B = require(script.Parent.Parent.W1CommonsBuild)
local em = B.em

local C03 = {}

local FROST, ICE, DEEP, WHITE, GLINT = "#C0D2E9", "#84B2DF", "#455673", "#E1EBF6", "#F5FAFF"
local RAMP = { WHITE, FROST, ICE }
local COOL = { FROST, ICE, DEEP }
local HAM = { 1.8, 2.3, 0.7 } -- on the baked frost-fur lump ridge (left-top edge, Roblox +x), die-local
local GROUND = { 0, -1.9, 0 }
local LUMP = { 1.8, 2.3, 0 } -- lump ridge on the left-top edge

-- Impact: Shockwave ground ring (4 studs), six ice shards (ShieldBreak fan), short crack decal. k grows with the enemy.
local function hit(sfx: string, k: number, shards: number)
	return {
		dur_ms = 450,
		layers = {
			em("hit_ring" .. sfx, "RING", "Shockwave", "low", 0, 350, 4 * k, COOL, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.35,
				size_start = 1.0,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				neon = true,
			}),
			em("hit_shards" .. sfx, "SPARKS", "CrystalShard", "full", 0, 350, 0.6, RAMP, "snap", "linearOut", {
				count = shards,
				lifetime = 0.35,
				speed = 14, drag = 5,
				spread = 180,
				rot = { 0, 360 },
				rot_speed = { -200, 200 },
				neon = false,
			}),
			B.decal("hit_crack" .. sfx, "Crack", "low", 400, 2.2 * k, 2.2 * k, ICE),
		},
	}
end

C03.schema = 2
C03.id = "C03"
C03.name = "Mauler"
C03.palette = { hot = GLINT, mid = ICE, cool = DEEP }
C03.moveBeats = { quake = { 1, 2 }, crack = { 3 }, slam = { 4, 5, 6 } }
C03.beats = {
	-- Idle (<= 6 live): a frost ring and icy pool breathe on the floor (kit KingAnt crack-ring look), a cold breath puff rolls off
	-- the lump ridge and a frost sparkle winks on a lump. live = 1 + 1 + 2.1 + 0.2.
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_ring", "RING", "Shockwave", "low", 0, 2000, 5.4, { FROST, ICE, DEEP }, "snap", "snap", {
				rate = 0.6,
				lifetime = 2,
				orient = "VelocityPerpendicular",
				speed = 0.01,
				emit_dir = "Top",
				att_offset = GROUND,
				alpha_keys = { { 0, 1 }, { 0.3, 0.3 }, { 0.7, 0.3 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_pool", "GLOW", "SoftGlow", "low", 0, 2000, 4.4, { WHITE, ICE, DEEP }, "snap", "snap", {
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
			em("idle_breath", "SMOKE-DUST", "W1FrostBreath", "full", 0, 2000, 1.8, { WHITE, FROST, ICE }, "easeOut", "linearOut", {
				rate = 1.4,
				lifetime = 1.5,
				speed = 0.9,
				spread = 25,
				size_start = 0.7,
				emit_dir = "Top",
				accel = { 0, 0.3, 0 },
				att_offset = LUMP,
				alpha_keys = { { 0, 0.8 }, { 0.4, 0.65 }, { 1, 1 } },
				neon = false,
				hold = true,
			}),
			em("idle_sparkle", "GLOW", "Star4", "full", 0, 2000, 0.6, { GLINT, WHITE, FROST }, "easeOut", "decay", {
				rate = 0.5,
				lifetime = 0.4,
				size_start = 0.2,
				att_offset = LUMP,
				neon = true,
				hold = true,
			}),
		},
	},
	-- Windup puff from the hammer (the rise is the ornament kick), then a soft flash as it slams the die top.
	fire = {
		dur_ms = 400,
		layers = {
			em("fire_puff", "SMOKE-DUST", "Mist", "low", 0, 300, 1.0, { WHITE, FROST, ICE }, "outExpo", "linearOut", {
				count = 3,
				lifetime = 0.4,
				speed = 1.5,
				spread = 60,
				att_offset = HAM,
				neon = false,
			}),
			em("fire_slam", "FLASH", "SoftGlow", "low", 250, 130, 2.2, { GLINT, FROST, ICE }, "easeOut", "decay", {
				count = 1,
				lifetime = 0.15,
				size_start = 1.0,
				att_offset = { 0, 2.1, 0 },
				neon = true,
			}),
		},
	},
	-- Low heavy shard wedge (HardGlow wedge, 5 shards, mist sheet) crawling the lane; every layer rides the carrier, aimed Front.
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_wedge", "CORE", "HardGlow", "low", 0, 400, 1.5, { FROST, ICE, DEEP }, "snap", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.25,
				speed = 0.4,
				squash = -0.5,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 1.9 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.3 }, { 0.8, 0.3 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_shards", "SPARKS", "CrystalShard", "full", 0, 400, 0.5, RAMP, "snap", "linearOut", {
				count = 1,
				rate = 14,
				lifetime = 0.3,
				speed = 2,
				spread = 20,
				emit_dir = "Back",
				att_offset = { 0, 0, 0.6 },
				locked_to_part = true,
				rot = { 0, 360 },
				neon = false,
			}),
			em("fl_mist", "SMOKE-DUST", "CurlSmoke1", "low", 0, 400, 1.6, { WHITE, FROST, ICE }, "outExpo", "linearOut", {
				count = 1,
				rate = 12,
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
		heavy = hit("_heavy", 1.3, 8),
		boss = hit("_boss", 1.8, 10),
	},
	ability = {
		{ -- [1] pip 3 quake 3a (RING + DECAL, 0.5 s ring, 1.2 s web): a 10 stud radius ring and a cracked web on the floor
			name = "quake",
			dur_ms = 1200,
			layers = {
				em("quake_ring", "RING", "Shockwave", "low", 0, 500, 20, COOL, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.5,
					size_start = 3,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				B.decal("quake_web", "KA_CrackNet", "low", 1200, 9, 9, ICE),
			},
		},
		{ -- [2] pip 3 quake 3b (SPARKS, 1.5 s): snowflakes drift down over the slowed enemies (play at each, or once at their centre)
			name = "quake_snow",
			dur_ms = 1500,
			layers = {
				em("snow_flakes", "SPARKS", "C06_Snowflake2", "low", 0, 1500, 0.5, { WHITE, FROST, ICE }, "linearOut", "linearOut", {
					count = 8,
					lifetime = 1.5,
					speed = 0.8,
					spread = 180,
					accel = { 0, -0.6, 0 },
					rot = { 0, 360 },
					rot_speed = { -60, 60 },
					att_offset = { 0, 2, 0 },
					neon = true,
				}),
			},
		},
		{ -- [3] pip 5 crack (CORE + GLOW, 4 s): a frost sigil (HexMark) holds above the Brute / Boss; the hammer charm lerp is the ornament cast glow
			name = "crack",
			dur_ms = 4000,
			layers = {
				em("crack_sigil", "CORE", "HexMark", "low", 0, 4000, 1.4, { ICE, ICE, DEEP }, "easeOut", "linearOut", {
					rate = 0.5,
					lifetime = 2,
					size_start = 1.2,
					att_offset = { 0, 3.2, 0 },
					alpha_keys = { { 0, 1 }, { 0.12, 0.3 }, { 0.88, 0.3 }, { 1, 1 } },
					neon = true,
				}),
				em("crack_glow", "GLOW", "SoftGlow", "low", 0, 4000, 2.2, { ICE, ICE, DEEP }, "easeOut", "linearOut", {
					rate = 0.5,
					lifetime = 2,
					size_start = 1.8,
					att_offset = { 0, 3.2, 0 },
					alpha_keys = { { 0, 1 }, { 0.5, 0.75 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{ -- [4] pip 7 slam 7a (GLOW + FLASH + SMOKE-DUST, 0.5 s): double windup, the hammer glows twice with dust at the base
			name = "slam_windup",
			dur_ms = 500,
			layers = {
				em("wu_glow1", "GLOW", "SoftGlow", "low", 0, 250, 1.8, { WHITE, FROST, ICE }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.25,
					size_start = 0.8,
					att_offset = HAM,
					alpha_keys = { { 0, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("wu_glow2", "GLOW", "SoftGlow", "full", 250, 250, 2.2, { WHITE, FROST, ICE }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.25,
					size_start = 1.0,
					att_offset = HAM,
					alpha_keys = { { 0, 0.4 }, { 1, 1 } },
					neon = true,
				}),
				em("wu_flash", "FLASH", "SoftGlow", "low", 380, 120, 3.0, { GLINT, FROST, ICE }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.12,
					size_start = 1.2,
					att_offset = { 0, 2.1, 0 },
					neon = true,
				}),
				em("wu_dust", "SMOKE-DUST", "Dust", "full", 0, 450, 1.2, { WHITE, FROST, DEEP }, "outExpo", "linearOut", {
					count = 6,
					lifetime = 0.45,
					speed = 1.5,
					spread = 80,
					att_offset = { 0, -1.9, 0 },
					neon = false,
				}),
			},
		},
		{ -- [5] pip 7 slam 7b (SMOKE-DUST + DECAL, 0.6 s): a 40 degree frost cone off the die, a floor crack line runs to the front enemy
			name = "slam",
			dur_ms = 600,
			layers = {
				em("slam_cone", "SMOKE-DUST", "CurlSmoke1", "low", 0, 450, 2.4, { WHITE, FROST, ICE }, "outCubic", "linearOut", {
					rate = 40,
					lifetime = 0.5,
					speed = 10,
					spread = 20,
					size_start = 1.2,
					emit_dir = "Front",
					alpha_keys = { { 0, 0.6 }, { 0.5, 0.7 }, { 1, 1 } },
					neon = false,
				}),
				B.decal("slam_crack", "CK_CrackLine", "low", 600, 2.2, 12, ICE),
			},
		},
		{ -- [6] pip 7 slam 7c (SPARKS, 1.5 s): a ring of snowflakes turns over each stunned enemy
			name = "slam_stun",
			dur_ms = 1500,
			layers = {
				em("stun_flakes", "SPARKS", "Star4", "low", 0, 1500, 0.5, { WHITE, FROST, ICE }, "linearOut", "linearOut", {
					rate = 4,
					lifetime = 1.2,
					speed = 0.4,
					shape = "Disc",
					shape_style = "Surface",
					accel = { 0, -0.3, 0 },
					rot = { 0, 360 },
					rot_speed = { 180, 360 },
					att_offset = { 0, 2.4, 0 },
					neon = true,
				}),
			},
		},
	},
	merge = B.merge("c03", RAMP, GLINT, "Star4"),
	summon = B.summon("c03", RAMP, "Star4"),
}

return C03
