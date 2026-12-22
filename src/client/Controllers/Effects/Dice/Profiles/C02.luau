--!strict
-- C02 Flurry (Common, World 1), schema 2, dice overhaul v3 (brief: Assets/Models/Dice/_overhaul_v3/W1/C02_Flurry/BRIEF.md).
-- Look only: the server owns every number. Lilac spectral dart and speed chevrons launch from the cube; the lunge and ghost copies are sprites. Common caps: <= 3 roles per
-- beat, live <= 30 (Low 15), idle <= 5. The dart sprite itself lunges along the lane.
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
local DAG = { 0, 0.4, -2.05 } -- front face of the simplified live cube
local EDGE_FRONT = { 1.95, 0.3, 0 } -- side of the cube
local GROUND = { 0, -1.9, 0 }

-- Impact: diagonal slash, ground ring and lilac diamond sparks. k grows with the enemy.
local function hit(sfx: string, k: number, sparks: number)
	local function bar(id: string, rot: number): { [string]: any }
		return em(id .. sfx, "FLASH", "ThinStreak", "low", 0, 130, 3.8 * k, RAMP, "easeOut", "decay", {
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
			bar("hit_x1", 38),
			em("hit_ring" .. sfx, "RING", "RingThin", "low", 0, 200, 3.7 * k, RAMP, "outCubic", "linearOut", { count = 1, lifetime = 0.2, size_start = 1.2, anchor = "ground", orient = "VelocityPerpendicular", emit_dir = "Top", neon = true }),
			em("hit_sparks" .. sfx, "SPARKS", "E02_MirrorDiamond2", "full", 0, 200, 0.55, RAMP, "linearOut", "linearOut", {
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
	-- Idle: a compact wind ring, a faint ground glow and short wisps off the blade fins.
	idle = {
		dur_ms = 3000,
		loop = true,
		layers = {
			em("idle_ring", "RING", "W1WindRing", "low", 0, 3000, 5.15, { HOT, EDGE, BLADE }, "snap", "snap", {
				rate = 0.6,
				lifetime = 2,
				speed = 0.01,
				orient = "VelocityPerpendicular",
				emit_dir = "Top",
				rot_speed = { 70, 70 },
				att_offset = GROUND,
				alpha_keys = { { 0, 1 }, { 0.3, 0.5 }, { 0.7, 0.5 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_pool", "GLOW", "SoftGlow", "low", 0, 3000, 3.4, { HOT, BLADE, DEEP }, "snap", "snap", {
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
			em("idle_wisp", "SPARKS", "SpeedChevron", "full", 0, 3000, 1.0, { EDGE, BLADE, DEEP }, "linearOut", "linearOut", {
				rate = 0.9,
				lifetime = 1.0,
				speed = 0.7,
				spread = 8,
				squash = -0.6,
				emit_dir = "Back",
				orient = "VelocityParallel",
				att_offset = EDGE_FRONT,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.7 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_glint", "SPARKS", "E02_MirrorDiamond2", "full", 0, 3000, 0.8, { HOT, EDGE, BLADE }, "easeOut", "decay", {
				rate = 0.34,
				lifetime = 0.3,
				size_start = 0.3,
				att_offset = { 1.9, 1.45, 0 },
				neon = true,
				hold = true,
			}),
		},
	},
	-- Muzzle: a glint and three wind wisps emerge from the front face.
	fire = {
		dur_ms = 200,
		layers = {
			em("fire_glint", "FLASH", "Star4", "low", 0, 110, 1.6, { HOT, EDGE, BLADE }, "easeOut", "decay", {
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
	-- 80 ms lunge: the dagger sprite rides the carrier, three translucent copies stay behind (Astral copy), one narrow actual carrier ribbon.
	flight = {
		dur_ms = 150,
		layers = {
			em("fl_blade", "CORE", "C02_Dart", "low", 0, 150, 2.2, { HOT, EDGE, BLADE }, "snap", "linearOut", {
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
			em("fl_ghost", "SPARKS", "C02_Dart", "full", 0, 150, 1.9, COOL, "snap", "linearOut", {
				rate = 30,
				lifetime = 0.14,
				speed = 0.3,
				emit_dir = "Front",
				orient = "VelocityParallel",
				aim = true,
				alpha_keys = { { 0, 0.28 }, { 0.5, 0.6 }, { 1, 1 } },
				neon = true,
			}),
			{
				id = "fl_ribbon",
				role = "TRAIL",
				kind = "trail",
				tier = "low",
				start_ms = 0,
				dur_ms = 150,
				curves = { size = "linearOut", alpha = "linearOut" },
				colors = { EDGE, DEEP },
				size_studs = { 0.24, 1, 1 },
				count = 0,
				lifetime = 0.08,
			},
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
				em("echo_slash", "FLASH", "CK_SlashSheet", "low", 120, 300, 4.1, { HOT, BLADE, DEEP }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.3,
					size_start = 2.4,
					rot = { 20, 30 },
					flipbook = { layout = "Grid4x4", mode = "OneShot", fps = 50 },
					neon = true,
				}),
				em("echo_ghost", "SPARKS", "C02_Dart", "low", 80, 220, 2.1, COOL, "snap", "linearOut", {
					count = 1,
					lifetime = 0.22,
					rot = { 155, 165 },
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
				em("rush_chev", "CORE", "SpeedChevron", "low", 0, 450, 1.45, { HOT, BLADE, DEEP }, "easeOut", "linearOut", {
					count = 1,
					lifetime = 0.45,
					speed = 1.2,
					emit_dir = "Top",
					att_offset = { 1.3, 2.3, 1.0 },
					rot = { 90, 90 },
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
				em("hold_chevrons", "SPARKS", "SpeedChevron", "low", 0, 1500, 1.1, { HOT, EDGE, BLADE }, "linearOut", "linearOut", {
					rate = 3,
					lifetime = 0.7,
					speed_range = { 2, 4 },
					spread = 8,
					emit_dir = "Top",
					att_offset = { 1.3, 2.3, 1.0 },
					rot = { 90, 90 },
					neon = true,
					hold = true,
				}),
			},
		},
		{ -- [4] pip 7 stab burst on each damaged enemy: dagger silhouettes and brief contact sparks.
			name = "flurry",
			dur_ms = 400,
			layers = {
				em("flurry_lines", "TRAIL", "C02_Dart", "low", 0, 400, 2.5, { HOT, BLADE, DEEP }, "linearOut", "linearOut", {
					rate = 12,
					lifetime = 0.15,
					rot = { -60, 60 },
					alpha_keys = { { 0, 0.12 }, { 0.5, 0.35 }, { 1, 1 } },
					neon = true,
				}),
				em("flurry_burst", "SPARKS", "CK_Burst8", "low", 0, 400, 2.4, { HOT, BLADE, DEEP }, "easeOut", "linearOut", {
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
				em("blur_ghost", "TRAIL", "C02_Dart", "low", 0, 400, 1.8, COOL, "snap", "linearOut", {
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
				em("fin_slash", "FLASH", "CK_Burst12", "low", 0, 200, 5.0, { HOT, BLADE, DEEP }, "easeOut", "decay", {
					count = 1,
					lifetime = 0.2,
					size_start = 2.0,
					rot = { 25, 35 },
					neon = true,
				}),
				em("fin_ring", "RING", "CK_DashRing", "low", 0, 200, 5.0, { HOT, BLADE, DEEP }, "outCubic", "linearOut", {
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
	merge = B.merge("c02", RAMP, HOT, "SpeedChevron", "W1WindRing"),
	summon = B.summon("c02", RAMP, "Sparkle4", "DaggerGhost"),
}

return C02
