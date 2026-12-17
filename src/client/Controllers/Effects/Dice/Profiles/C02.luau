--!strict
-- C02 Flurry (Common, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/C02_Flurry/BRIEF.md).
-- Look only: the server owns every number. Lilac spectral dagger (floating ornament C02_orn, OrnamentData C02); its motion
-- (pull-back, twitch) is the ornament player, the lunge and the ghost copies below are sprites. Common caps: <= 3 roles per
-- beat, live <= 30 (Low 15), idle <= 5. No separate bolt: the dagger sprite itself lunges along the lane.
-- Kit effects copied structurally (Boss/KitDump): CrimsonKnight_SlashExample (flipbook slash sheet + thin streak spray + star:
-- echo_slash / hit_x), CrimsonKnight_AstralCopy (translucent copy discs trailing the real one: fl_ghost, flurry_blur).
-- Beat table (ability index = order below): [1] echo 420 ms (pip 3, at the target), [2] rush 450 ms (pip 5 burst, on the die),
-- [3] rush_hold loop 1500 ms (chevrons while the haste lasts: play it, cancel it when the status ends), [4] flurry 400 ms
-- (7a stabs at the target, one play per stab burst), [5] flurry_blur 400 ms (7a ghost daggers on the die), [6] flurry_fin
-- 250 ms (7b finisher at the target). Pip-5 BADGE role of the brief is an emitter (CORE): a badge layer is a text plate only.
local B = require(script.Parent.Parent.W1CommonsBuild)
local em = B.em

local C02 = {}

local BLADE, EDGE, DEEP, HOT, VIO = "#A593CC", "#BEADE0", "#6A5396", "#F1EBFA", "#8E78C0"
local RAMP = { HOT, BLADE, DEEP }
local COOL = { BLADE, VIO, DEEP }
local DAG = { 2.3, 1.3, 2.2 } -- the three baked blade fins up the rear-left vertical edge (Roblox x = -Blender x), die-local
local EDGE_FRONT = { 2.3, 0.6, 2.2 } -- speed wisps leave the lower fin
local GROUND = { 0, -1.9, 0 }

-- Impact 0.12 s: crossed X slash (two ThinStreak) + lilac sparks. k grows with the enemy.
local function hit(sfx: string, k: number, sparks: number)
	local function bar(id: string, rot: number): { [string]: any }
		return em(id .. sfx, "FLASH", "ThinStreak", "low", 0, 130, 3.4 * k, RAMP, "easeOut", "decay", {
			count = 1,
			lifetime = 0.12,
			size_start = 1.4 * k,
			rot = { rot - 4, rot + 4 },
			squash = -0.6,
			neon = true,
		})
	end
	return {
		dur_ms = 200,
		layers = {
			bar("hit_x1", 45),
			bar("hit_x2", -45),
			em("hit_sparks" .. sfx, "SPARKS", "Sparkle4", "full", 0, 200, 0.55, RAMP, "linearOut", "linearOut", {
				count = sparks,
				lifetime = 0.2,
				speed = 7,
				spread = 180,
				rot = { 0, 90 },
				neon = true,
			}),
		},
	}
end

C02.schema = 2
C02.id = "C02"
C02.name = "Flurry"
C02.palette = { hot = HOT, mid = BLADE, cool = DEEP }
C02.moveBeats = { echo = { 1 }, rush = { 2, 3 }, flurry = { 4, 5, 6 } }
C02.beats = {
	-- Idle (<= 6 live): a lilac wind ring turns on the floor (kit SasukeCurseAura swirl), a pool glow, speed wisps stream back
	-- off the baked blade fins and a Star4 glint runs the top fin. live = 1 + 1 + 3 + 0.1.
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			em("idle_ring", "RING", "W1WindRing", "low", 0, 3000, 6.8, { EDGE, BLADE, DEEP }, "snap", "snap", {
				rate = 0.6,
				lifetime = 2,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				rot_speed = { 70, 70 },
				att_offset = GROUND,
				alpha_keys = { { 0, 1 }, { 0.3, 0.12 }, { 0.7, 0.12 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_pool", "GLOW", "SoftGlow", "low", 0, 3000, 6.2, { HOT, BLADE, DEEP }, "snap", "snap", {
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
			em("idle_wisp", "SPARKS", "Streak", "full", 0, 3000, 1.0, { EDGE, BLADE, DEEP }, "linearOut", "linearOut", {
				rate = 2.5,
				lifetime = 1.2,
				speed = 2.2,
				spread = 8,
				squash = -0.6,
				emit_dir = "Back",
				orient = "VelocityParallel",
				att_offset = EDGE_FRONT,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_glint", "SPARKS", "Star4", "full", 0, 3000, 0.8, { HOT, EDGE, BLADE }, "easeOut", "decay", {
				rate = 0.34,
				lifetime = 0.3,
				size_start = 0.3,
				att_offset = { 2.3, 1.9, 2.2 },
				neon = true,
				hold = true,
			}),
		},
	},
	-- Muzzle: the dagger pulls back (ornament kick); a glint and three wisps leave it.
	fire = {
		dur_ms = 200,
		layers = {
			em("fire_glint", "FLASH", "Star4", "low", 0, 110, 1.0, { HOT, EDGE, BLADE }, "easeOut", "decay", {
				count = 1,
				lifetime = 0.1,
				size_start = 0.4,
				att_offset = DAG,
				neon = true,
			}),
			em("fire_wisps", "SPARKS", "Streak", "full", 0, 150, 0.8, { EDGE, BLADE, DEEP }, "linearOut", "linearOut", {
				count = 3,
				lifetime = 0.15,
				speed = 6,
				spread = 30,
				squash = -0.6,
				emit_dir = "Back",
				orient = "VelocityParallel",
				att_offset = DAG,
				neon = true,
			}),
		},
	},
	-- 80 ms lunge: the dagger sprite rides the carrier, three translucent copies stay behind (Astral copy), one thin streak.
	flight = {
		dur_ms = 150,
		layers = {
			em("fl_blade", "CORE", "DaggerGhost", "low", 0, 150, 1.3, { HOT, BLADE, DEEP }, "snap", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.12,
				speed = 0.4,
				emit_dir = "Front",
				orient = "VelocityParallel",
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.1 }, { 0.8, 0.1 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_ghost", "SPARKS", "DaggerGhost", "full", 0, 150, 1.1, COOL, "snap", "linearOut", {
				rate = 30,
				lifetime = 0.14,
				speed = 0.3,
				emit_dir = "Front",
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.65 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_streak", "TRAIL", "ThinStreak", "low", 0, 150, 2.0, { EDGE, BLADE, DEEP }, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.15,
				speed = 0.4,
				size_start = 1.4,
				squash = -0.7,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 3.0 },
				locked_to_part = true,
				aim = true,
				neon = true,
			}),
		},
	},
	hit = {
		normal = hit("", 1, 5),
		heavy = hit("_heavy", 1.25, 7),
		boss = hit("_boss", 1.7, 9),
	},
	ability = {
		{ -- [1] pip 3 echo (FLASH + SPARKS + RING, 0.3 s): 120 ms after the first stab a mirrored ghost dagger repeats it with a larger slash and one echo ring
			name = "echo",
			dur_ms = 420,
			layers = {
				em("echo_slash", "FLASH", "CK_SlashSheet", "low", 120, 300, 3.4, { HOT, BLADE, DEEP }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.3,
					size_start = 2.4,
					rot = { 20, 30 },
					flipbook = { layout = "Grid4x4", mode = "OneShot", fps = 50 },
					neon = true,
				}),
				em("echo_ghost", "SPARKS", "DaggerGhost", "low", 80, 220, 1.4, COOL, "snap", "linearOut", {
					count = 1,
					lifetime = 0.22,
					rot = { 180, 180 },
					alpha_keys = { { 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 } },
					neon = true,
				}),
				em("echo_ring", "RING", "RingThin", "full", 120, 280, 2.8, { HOT, BLADE, DEEP }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.28,
					size_start = 0.8,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
		{ -- [2] pip 5 rush (TRAIL + CORE, 0.3 s burst): eight speed lines burst backward, a first chevron pops above the die
			name = "rush",
			dur_ms = 450,
			layers = {
				em("rush_lines", "TRAIL", "Streak", "low", 0, 300, 1.2, { EDGE, BLADE, DEEP }, "linearOut", "linearOut", {
					count = 8,
					lifetime = 0.3,
					speed_range = { 8, 14 },
					spread = 25,
					squash = -0.6,
					emit_dir = "Back",
					orient = "VelocityParallel",
					neon = true,
				}),
				em("rush_chev", "CORE", "SpeedChevron", "low", 0, 450, 0.9, { HOT, BLADE, DEEP }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.45,
					speed = 1.2,
					emit_dir = "Top",
					att_offset = { 0, 2.6, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.4 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{ -- [3] rush_hold: chevrons rise above the die for as long as the haste lasts (<= 3 live); the caller cancels it with the status
			name = "rush_hold",
			dur_ms = 1500,
			loop = true,
			layers = {
				em("hold_ring", "RING", "W1WindRing", "low", 0, 1500, 6.0, { HOT, BLADE, DEEP }, "snap", "snap", {
					rate = 0.8,
					lifetime = 1.4,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					rot_speed = { 200, 200 },
					att_offset = GROUND,
					alpha_keys = { { 0, 1 }, { 0.25, 0.3 }, { 0.75, 0.3 }, { 1, 1 } },
					neon = true,
					hold = true,
				}),
				em("hold_spark", "SPARKS", "Sparkle4", "full", 0, 1500, 0.5, { HOT, EDGE, BLADE }, "linearOut", "linearOut", {
					rate = 3,
					lifetime = 0.7,
					speed_range = { 2, 4 },
					spread = 40,
					emit_dir = "Top",
					att_offset = { 0, -1.5, 0 },
					neon = true,
					hold = true,
				}),
			},
		},
		{ -- [4] pip 7 stab burst at the target (TRAIL + SPARKS, 0.4 s, 5 stabs): thin streak blur lines + a StarBurst radial burst per stab
			name = "flurry",
			dur_ms = 400,
			layers = {
				em("flurry_lines", "TRAIL", "ThinStreak", "low", 0, 400, 2.2, { HOT, BLADE, DEEP }, "linearOut", "linearOut", {
					rate = 12,
					lifetime = 0.15,
					rot = { -60, 60 },
					squash = -0.6,
					neon = true,
				}),
				em("flurry_burst", "SPARKS", "StarBurst", "low", 0, 400, 2.4, { HOT, BLADE, DEEP }, "easeOut", "linearOut", {
					rate = 12.5,
					lifetime = 0.14,
					size_start = 0.8,
					rot = { 0, 360 },
					neon = true,
				}),
			},
		},
		{ -- [5] pip 7 blur on the die (TRAIL + SPARKS, 0.4 s): three ghost daggers at once, wisps off the blade
			name = "flurry_blur",
			dur_ms = 400,
			layers = {
				em("blur_ghost", "TRAIL", "DaggerGhost", "low", 0, 400, 1.2, COOL, "snap", "linearOut", {
					rate = 22,
					lifetime = 0.18,
					speed = 0.3,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { DAG[1], DAG[2], DAG[3] },
					alpha_keys = { { 0, 0.5 }, { 1, 1 } },
					neon = true,
				}),
				em("blur_wisps", "SPARKS", "Streak", "full", 0, 400, 0.8, { EDGE, BLADE, DEEP }, "linearOut", "linearOut", {
					rate = 20,
					lifetime = 0.2,
					speed = 5,
					spread = 25,
					squash = -0.6,
					emit_dir = "Back",
					orient = "VelocityParallel",
					att_offset = DAG,
					neon = true,
				}),
			},
		},
		{ -- [6] pip 7 finisher at the target (FLASH + RING, 0.2 s): the last stab is bigger, with a ring
			name = "flurry_fin",
			dur_ms = 250,
			layers = {
				em("fin_slash", "FLASH", "CK_Crescent", "low", 0, 200, 4.5, { HOT, BLADE, DEEP }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.2,
					size_start = 2.0,
					rot = { 25, 35 },
					neon = true,
				}),
				em("fin_ring", "RING", "CK_DashRing", "low", 0, 200, 4.5, { HOT, BLADE, DEEP }, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.2,
					size_start = 1.2,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
	},
	merge = B.merge("c02", RAMP, HOT, "SpeedChevron"),
	summon = B.summon("c02", RAMP, "Sparkle4"),
}

return C02
