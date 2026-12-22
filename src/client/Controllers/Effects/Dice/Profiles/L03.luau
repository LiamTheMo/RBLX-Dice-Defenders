--!strict
-- L03 Lunaris (Legendary, World 2, pearl and sapphire): moon crescents, reach that grows (docs/DICE_IDENTITY_VFX.md, LEG_A build in
-- docs/DICE_IDENTITY_VFX_BUILD_LEG_A.md). Schema 2, authored on the die CENTRE (DiceOverhaul.MoveRouted routes its Mv markers through
-- DiceMoves). Look only: the server owns every number. Legendary caps: <= 3 roles per beat (4 on the eclipse ultimate), <= 6 layers,
-- idle live <= 20, Low keeps 2 non-flash layers. Front of the die is -Z.
-- Kit effects copied structurally (docs/VFX_KIT_ATLAS.md): Slash Example (crescent sweep), Slashes ribbon (long thin cut), Mana charge (gather).
-- Beat table: [1] split 450 (target), [2] fan 600 (die), [3] reach 550 (lane), [4] moonmark 1200 (target), [5] crimson 900 (lane centre),
-- [6] crimson_bleed 450 (each enemy), [7] eclipse_gather 600 (die), [8] eclipse_rain 700 (each),
-- [9] eclipse_exec 350 (each, Evo 1). pale (passive) has no beat.
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local em = B.em

local L03 = {}

local BLUE, PALE, DEEP, CRIM, INK = "#74B9FF", "#EFF8FF", "#1A417C", "#C8283C", "#1A1030"
local RAMP = { PALE, BLUE, DEEP }
local SOFT = { PALE, BLUE, BLUE }
local RED = { "#FF8A98", CRIM, "#5A0C18" }
local FRONT = { 0, 1.83, -2.08 } -- crescent anchor, in front of the die

local function hit(sfx: string, k: number, chips: number, tier: number)
	local b = H.hit("l03", sfx, k, chips, {
		flash = "CK_Crescent",
		chip = "ManaMote",
		chipNeon = true,
		hot = SOFT,
		ramp = RAMP,
	})
	if tier >= 2 then -- heavy: a pale moon-phase cluster pops off the cut
		table.insert(
			b.layers,
			em("l03_hit_phase" .. sfx, "CORE", "MoonPhase", "full", 0, 400, 3.4 * k, SOFT, "outCubic", "decay", {
				count = 1,
				lifetime = 0.4,
				size_start = 1.2 * k,
				neon = true,
			})
		)
	end
	return b
end

L03.muzzleOffset = FRONT
L03.schema = 2
L03.id = "L03"
L03.name = "Lunaris"
L03.palette = { hot = PALE, mid = BLUE, cool = DEEP }
L03.moveBeats = {
	split = { 1 },
	fan = { 2 },
	reach = { 3 },
	moonmark = { 4 },
	crimson = { 5, 6 },
	eclipse = { 7, 8, 9 },
}
L03.beats = {
	-- IDLE "waxing crescents": one steady crescent in front of the die, two sparse trains of crescents that slide outward and grow
	-- (the cut seems to extend), lavender motes trailing them, a breathing moon glow. 3 roles, live ~12 (cap 20).
	idle = {
		dur_ms = 2000,
		loop = true,
		layers = {
			em("idle_base", "CORE", "CK_Crescent", "low", 0, 2000, 3.4, SOFT, "linearOut", "linearOut", {
				rate = 1,
				lifetime = 2,
				rot = { -30, -30 },
				att_offset = FRONT,
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.45 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_slide", "SPARKS", "CK_Crescent", "low", 0, 2000, 4.4, SOFT, "outCubic", "linearOut", {
				rate = 1,
				lifetime = 2,
				size_start = 2.5,
				speed = 2.2,
				spread = 4,
				emit_dir = "Front",
				rot = { -30, -30 },
				att_offset = FRONT,
				alpha_keys = { { 0, 0.4 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_slide2", "SPARKS", "CK_Crescent", "full", 0, 2000, 3.7, RAMP, "outCubic", "linearOut", {
				rate = 0.7,
				lifetime = 2,
				size_start = 1.8,
				speed = 1.8,
				spread = 14,
				emit_dir = "Front",
				rot = { 14, 14 },
				rot_speed = { -36, -36 },
				att_offset = { 1.35, 2.4, -1.5 },
				alpha_keys = { { 0, 0.5 }, { 0.5, 0.55 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
			em("idle_motes", "SPARKS", "Star4", "full", 0, 2000, 0.5, SOFT, "linearOut", "linearOut", {
				rate = 3,
				lifetime = 2,
				speed = 1.1,
				spread = 25,
				emit_dir = "Front",
				att_offset = FRONT,
				neon = true,
				hold = true,
			}),
			em("idle_moon", "GLOW", "MoonPhase", "full", 0, 2000, 5.5, { BLUE, DEEP, DEEP }, "easeInOut", "pulse", {
				rate = 0.5,
				lifetime = 2,
				att_offset = { 0, 2.13, 0 },
				alpha_keys = { { 0, 0.55 }, { 0.5, 0.4 }, { 1, 1 } },
				neon = true,
				hold = true,
			}),
		},
	},
	-- Windup: the crescent flares in front of the die and four motes gather.
	fire = {
		dur_ms = 250,
		layers = {
			em("fire_flare", "FLASH", "CK_Crescent", "low", 0, 180, 3.4, SOFT, "easeOut", "decay", {
				count = 1,
				lifetime = 0.18,
				size_start = 1.4,
				rot = { -30, -30 },
				att_offset = FRONT,
				neon = true,
			}),
			em("fire_motes", "SPARKS", "ManaMote", "full", 0, 250, 0.4, SOFT, "linearOut", "linearOut", {
				count = 4,
				lifetime = 0.25,
				speed = 4,
				spread = 120,
				att_offset = FRONT,
				neon = true,
			}),
		},
	},
	-- A thin crescent flies point first, a ribbon behind it (aimed Front, tail offset behind: memory vfx-trail-orientation-rule).
	flight = {
		dur_ms = 400,
		layers = {
			em("fl_head", "CORE", "CK_Crescent", "low", 0, 400, 2.1, { PALE, BLUE, DEEP }, "snap", "linearOut", {
				count = 1,
				size_start = 2.1,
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
			B.flightRibbon("l03", { BLUE, DEEP }, 0.6),
			em("fl_tail", "TRAIL", "ThinStreak", "full", 0, 400, 2.1, RAMP, "linearOut", "linearOut", {
				count = 1,
				rate = 20,
				lifetime = 0.35,
				speed = 0.4,
				size_start = 1.6,
				squash = -0.6,
				emit_dir = "Front",
				orient = "VelocityParallel",
				att_offset = { 0, 0, 1.6 },
				locked_to_part = true,
				aim = true,
				alpha_keys = { { 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 } },
				neon = true,
			}),
			em("fl_motes", "SPARKS", "ManaMote", "full", 0, 400, 0.3, SOFT, "linearOut", "linearOut", {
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
		normal = hit("", 1, 8, 1),
		heavy = hit("_heavy", 1.25, 10, 2),
		boss = hit("_boss", 1.7, 12, 3),
	},
	ability = {
		{ -- [1] split (SPARKS + CORE, 0.45 s): the hit crescent splits in two thin crescents that fly on through the lane
			name = "split",
			dur_ms = 450,
			layers = {
				em("sp_halves", "SPARKS", "CK_Crescent", "low", 0, 400, 2.2, SOFT, "outCubic", "linearOut", {
					count = 2,
					lifetime = 0.4,
					speed_range = { 14, 18 },
					spread = 24,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.4,
					neon = true,
				}),
				em("sp_flash", "CORE", "Star8", "low", 0, 200, 4, SOFT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.2,
					size_start = 1.5,
					neon = true,
				}),
				em("sp_motes", "SPARKS", "ManaMote", "full", 0, 400, 0.4, RAMP, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.4,
					speed_range = { 4, 9 },
					spread = 60,
					emit_dir = "Front",
					neon = true,
				}),
			},
		},
		{ -- [2] fan (SPARKS + TRAIL + GLOW, 0.6 s): four crescents open like a hand off the die, each aimed at its own enemy
			name = "fan",
			dur_ms = 600,
			layers = {
				em("fan_blades", "SPARKS", "CK_Crescent", "low", 0, 500, 3.6, SOFT, "outCubic", "linearOut", {
					count = 4,
					lifetime = 0.5,
					speed_range = { 12, 16 },
					spread = 70,
					emit_dir = "Front",
					orient = "VelocityParallel",
					neon = true,
				}),
				em("fan_lines", "TRAIL", "ThinStreak", "full", 80, 450, 2, RAMP, "linearOut", "linearOut", {
					count = 8,
					lifetime = 0.35,
					speed_range = { 14, 20 },
					spread = 70,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.6,
					neon = true,
				}),
				em("fan_glow", "GLOW", "SoftGlow", "low", 0, 300, 4, SOFT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.3,
					size_start = 1,
					att_offset = FRONT,
					neon = true,
				}),
			},
		},
		{ -- [3] reach (SPARKS + TRAIL + FLASH, 0.55 s): ONE very long thin line-crescent pierces the whole lane (crit)
			name = "reach",
			dur_ms = 550,
			layers = {
				em("rc_line", "SPARKS", "CK_Crescent", "low", 0, 400, 18, SOFT, "snap", "linearOut", {
					count = 1,
					lifetime = 0.4,
					size_start = 14,
					speed = 20,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.8,
					neon = true,
				}),
				em("rc_streaks", "TRAIL", "ThinStreak", "full", 0, 350, 6, RAMP, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.3,
					speed_range = { 28, 40 },
					spread = 3,
					emit_dir = "Front",
					orient = "VelocityParallel",
					squash = -0.7,
					neon = true,
				}),
				em("rc_flash", "FLASH", "Star4", "low", 0, 200, 3.4, SOFT, "easeOut", "decay", {
					count = 1,
					lifetime = 0.2,
					size_start = 1,
					att_offset = FRONT,
					neon = true,
				}),
			},
		},
		{ -- [4] moonmark (CORE + RING + SPARKS, 1.2 s): a crescent brand burns onto the strongest enemy and a thin ring settles under it
			name = "moonmark",
			dur_ms = 1200,
			layers = {
				em("mm_brand", "CORE", "CK_Crescent", "low", 0, 1100, 3.4, RED, "outCubic", "decay", {
					count = 1,
					lifetime = 1.1,
					size_start = 5,
					att_offset = { 0, 2.4, 0 },
					alpha_keys = { { 0, 0.2 }, { 0.4, 0.2 }, { 1, 1 } },
					neon = true,
				}),
				em("mm_ring", "RING", "OrbitDiamonds", "full", 0, 900, 4, SOFT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.9,
					size_start = 1.2,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}),
				em("mm_motes", "SPARKS", "ManaMote", "low", 0, 800, 0.4, SOFT, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.8,
					speed_range = { 1, 3 },
					spread = 180,
					neon = true,
				}),
			},
		},
		{ -- [5] crimson (SPARKS + GLOW, 0.9 s, Evo 1): red crescents drift across the lane over a faint red wash
			name = "crimson",
			dur_ms = 900,
			layers = {
				em("cr_drift", "SPARKS", "CK_Crescent", "low", 0, 850, 3.4, RED, "linearOut", "linearOut", {
					count = 8,
					lifetime = 0.85,
					speed_range = { 3, 7 },
					spread = 180,
					rot_speed = { -40, 40 },
					neon = true,
				}),
				em("cr_wash", "GLOW", "SoftGlow", "low", 0, 800, 14, RED, "easeOut", "decay", {
					count = 1,
					lifetime = 0.8,
					size_start = 4,
					alpha_keys = { { 0, 0.7 }, { 1, 1 } },
					neon = true,
				}),
			},
		},
		{ -- [6] crimson_bleed (SPARKS, 0.45 s): red specks drip off every enemy
			name = "crimson_bleed",
			dur_ms = 450,
			layers = {
				em("cb_specks", "SPARKS", "Ember", "low", 0, 400, 0.35, RED, "linearOut", "linearOut", {
					count = 5,
					lifetime = 0.4,
					speed_range = { 2, 5 },
					spread = 60,
					accel = { 0, -14, 0 },
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
		{ -- [7] eclipse_gather (SPARKS + GLOW + CORE, 0.55 s, ultimate): the die's own crescents gather up over a swelling moon, a dark disc covers it (eclipse)
			name = "eclipse_gather",
			dur_ms = 550,
			layers = {
				em("eg_crescents", "SPARKS", "CK_Crescent", "low", 0, 550, 2.6, SOFT, "linearOut", "linearOut", {
					count = 9,
					lifetime = 0.55,
					speed_range = { 6, 10 },
					shape = "Sphere",
					shape_style = "Surface",
					shape_in_out = "Inward",
					neon = true,
				}),
				em("eg_moon", "GLOW", "SoftGlow", "low", 0, 550, 6, SOFT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.55,
					size_start = 1.5,
					att_offset = { 0, 2, 0 },
					alpha_keys = { { 0, 0.7 }, { 1, 1 } },
					neon = true,
				}),
				em("eg_disc", "GLOW", "HardGlow", "full", 300, 250, 6, { INK, INK, "#2B1B55" }, "outCubic", "decay", {
					count = 1,
					lifetime = 0.25,
					size_start = 3,
					att_offset = { 0, 2.2, 0 },
					alpha_keys = { { 0, 0.3 }, { 0.6, 0.3 }, { 1, 1 } },
					neon = false,
				}),
				em("eg_phase", "CORE", "MoonPhase", "full", 0, 550, 5, SOFT, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.55,
					size_start = 1.5,
					att_offset = { 0, 2.6, 0 },
					rot_speed = { 40, 40 },
					neon = true,
				}),
			},
		},
		{ -- [8] eclipse_rain (TRAIL + SPARKS + FLASH + RING, 0.7 s, ultimate): a crescent falls onto each enemy, staggered by the wiring, a pale ring-less flash lands
			name = "eclipse_rain",
			dur_ms = 700,
			layers = {
				em("er_fall", "TRAIL", "ThinStreak", "low", 0, 300, 2, RAMP, "linearOut", "linearOut", {
					rate = 30,
					lifetime = 0.25,
					speed_range = { 30, 40 },
					spread = 4,
					emit_dir = "Bottom",
					orient = "VelocityParallel",
					squash = -0.6,
					att_offset = { 0, 6, 0 },
					neon = true,
				}),
				em("er_blade", "SPARKS", "CK_Crescent", "low", 0, 300, 3.4, SOFT, "linearOut", "linearOut", {
					count = 1,
					lifetime = 0.25,
					speed = 24,
					emit_dir = "Bottom",
					att_offset = { 0, 6, 0 },
					neon = true,
				}),
				em("er_flash", "FLASH", "CK_Crescent", "low", 250, 250, 6, RED, "easeOut", "decay", {
					count = 1,
					lifetime = 0.25,
					size_start = 2,
					neon = true,
				}),
				em("er_ring", "RING", "MoonPhase", "full", 250, 450, 6, RAMP, "outCubic", "linearOut", {
					count = 1,
					lifetime = 0.45,
					size_start = 1.2,
					orient = "VelocityPerpendicular",
					emit_dir = "Top",
					neon = true,
				}),
			},
		},
		{ -- [9] eclipse_exec (FLASH + SPARKS, 0.35 s, Evo 1): the weak are marked red as the eclipse finishes them
			name = "eclipse_exec",
			dur_ms = 350,
			layers = {
				em("ex_flash", "FLASH", "CK_Crescent", "low", 0, 250, 4, RED, "easeOut", "decay", {
					count = 1,
					lifetime = 0.25,
					size_start = 1.6,
					att_offset = { 0, 2.4, 0 },
					neon = true,
				}),
				em("ex_chips", "SPARKS", "Ember", "full", 0, 300, 0.35, RED, "linearOut", "linearOut", {
					count = 6,
					lifetime = 0.3,
					speed_range = { 4, 9 },
					spread = 180,
					neon = true,
				}),
			},
		},
	},
	-- Merge: the crescents fuse into one larger crescent that fades. Summon: one crescent sweeps left to right.
	merge = {
		dur_ms = 450,
		layers = {
			em("l03_merge_fuse", "CORE", "CK_Crescent", "low", 0, 450, 6, SOFT, "outCubic", "decay", {
				count = 1,
				lifetime = 0.45,
				size_start = 2,
				rot = { -30, -30 },
				att_offset = { 0, 1.8, 0 },
				neon = true,
			}),
			em("l03_merge_motes", "SPARKS", "ManaMote", "full", 100, 350, 0.4, SOFT, "linearOut", "linearOut", {
				count = 6,
				lifetime = 0.4,
				speed = 6,
				spread = 180,
				neon = true,
			}),
		},
	},
	summon = {
		dur_ms = 500,
		layers = {
			em("l03_sum_sweep", "CORE", "CK_Crescent", "low", 0, 450, 4, SOFT, "outCubic", "decay", {
				count = 1,
				lifetime = 0.45,
				size_start = 2.4,
				speed = 9,
				emit_dir = "Right",
				att_offset = { -3, 1, 0 },
				neon = true,
			}),
			em("l03_sum_glow", "GLOW", "SoftGlow", "low", 0, 450, 4, SOFT, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.45,
				size_start = 1,
				alpha_keys = { { 0, 0.5 }, { 1, 1 } },
				neon = true,
			}),
		},
	},
}

local Motion = require(script.Parent.Parent.GrandMotion)
Motion.apply(L03, {
	summon = { { "sickle", "orbit", 4.5, L03.palette.hot }, { "star", "orbit", 1.5, L03.palette.mid, 180 } },
	merge = { { "sickle", "pull", 4, L03.palette.mid }, { "sickle", "pull", 4, L03.palette.hot, 180 } },
	flight = { { "sickle", "skim", 2.1, L03.palette.hot } },
	hit = { { "sickle", "sweep", 4.6, L03.palette.mid } },
	split = { { "sickle", "sweep", 5, L03.palette.mid }, { "sickle", "sweep", 5, L03.palette.hot, 180 } },
	fan = { { "sickle", "crown", 4, L03.palette.mid, -55 }, { "sickle", "crown", 5, L03.palette.hot, 0, 0.09 }, { "sickle", "crown", 4, L03.palette.mid, 55, 0.17 } },
	reach = { { "streak", "dash", 6, L03.palette.hot, 90 } },
	moonmark = { { "ring", "lens", 5, "#E63A50" } },
	crimson = { { "sickle", "sweep", 5, "#FA2350" } },
	eclipse_gather = { { "orb", "rise", 4, "#140C22" }, { "ring", "wheel", 7, L03.palette.hot } },
	eclipse_rain = { { "sickle", "fall", 5, L03.palette.hot, -60 }, { "sickle", "fall", 4, L03.palette.mid, 60, 0.18 } },
	eclipse_exec = { { "sickle", "sweep", 6, "#FF535D" } },
})

return L03
