--!strict
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local TIP = { 0, 2.12, 0 }
local FOOT = { 0, -1.9, 0 }

local RAMP = { "#FFF5A8", "#FF3D9A", "#5A146D" }
local GOLD = { "#FFF3BF", "#FFDC30", "#D07722" }
local BLACK = { "#41255F", "#190C31", "#080719" }
local function slash(n: number)
	local angle = n * 37
	return G.flash(
		"calm_cut" .. n,
		"L07_Slash3",
		if n == 1 or n == 5 then "low" else "full",
		(n - 1) * 95,
		4 + n * 0.44,
		if n % 2 == 1 then RAMP else GOLD,
		{ rot = { angle, angle } }
	)
end
local sting = { ramp = RAMP, glint = RAMP[1], ring = "CK_DashRing", mote = "Bolt" }
return {
	schema = 2,
	id = "E12",
	name = "Black Spark",
	palette = { hot = RAMP[1], mid = RAMP[2], cool = RAMP[3] },
	muzzleOffset = TIP,
	moveBeats = { deep = { 1 }, flash = { 2 }, rush = { 3 }, quake = { 4 }, calm = { 5, 6 } },
	beats = {
		flight = F.flight("E14_Bolt2", "StreakClean", "Star4", RAMP, 180),
		hit = F.hits("Star8", "RingDash", "Bolt", RAMP),
		merge = G.merge("e12", "E", sting),
		summon = G.summon("e12", "E", sting),
		idle = {
			dur_ms = 2000,
			loop = true,
			layers = {
				G.stream(
					"idle_black",
					"SMOKE-DUST",
					"Wisp2",
					"low",
					0,
					2000,
					2,
					1.6,
					1.4,
					BLACK,
					{ att_offset = { 1.65, 1.6, 0 }, emit_dir = "Top", lifetime = 1.6, hold = true }
				),
				G.stream(
					"idle_arc",
					"CORE",
					"E14_Bolt3",
					"low",
					0,
					2000,
					3,
					0.1,
					1.6,
					GOLD,
					{ att_offset = TIP, lifetime = 0.48, rot = { 0, 360 }, hold = true }
				),
				G.stream(
					"idle_fuchsia",
					"SPARKS",
					"Star4",
					"full",
					0,
					2000,
					3,
					1.6,
					0.52,
					RAMP,
					{ att_offset = { -1.65, 1.5, 0 }, lifetime = 1.4, spread = 42, emit_dir = "Top", hold = true }
				),
			},
		},
		fire = {
			dur_ms = 320,
			layers = {
				G.flash("fire_bolt", "Bolt", "low", 0, 2.7, GOLD, { att_offset = TIP }),
				G.flash("fire_star", "Star4", "low", 65, 2.2, RAMP, { att_offset = TIP }),
				G.burst(
					"fire_black",
					"ThinStreak",
					"full",
					5,
					0.3,
					6,
					11,
					1.4,
					BLACK,
					{ att_offset = TIP, neon = false, orient = "VelocityParallel" }
				),
			},
		},
		ability = {
			F.beat("deep", 690, {
				G.ring("deep_void", "RingThick", "low", 0, 590, 7.7, BLACK, { neon = false, anchor = "ground" }),
				G.ring("deep_rim", "RingThin", "low", 105, 570, 8.8, GOLD, { anchor = "ground" }),
				G.ring("deep_echo", "RingThin", "full", 205, 475, 6.1, GOLD, { anchor = "ground" }),
				G.burst("deep_bolts", "E14_Bolt3", "full", 55, 0.46, 8, 14, 1.4, RAMP),
			}),
			F.beat("flash", 430, {
				G.flash("flash_black", "StarBurst", "low", 0, 4.7, BLACK, { neon = false }),
				G.flash("flash_hot", "Star8", "low", 50, 3.8, RAMP),
				G.burst("flash_arcs", "Bolt", "low", 80, 0.35, 5, 12, 0.9, GOLD),
			}),
			F.beat("rush", 600, {
				G.ring("rush_arc", "CK_DashRing", "low", 0, 560, 4.9, GOLD, { att_offset = FOOT }),
				G.burst(
					"rush_rise",
					"ThinStreak",
					"low",
					50,
					0.51,
					7,
					12,
					1.6,
					RAMP,
					{ emit_dir = "Top", orient = "VelocityParallel", rot = { 0, 0 }, rot_speed = { 0, 0 }, spread = 24, att_offset = TIP }
				),
			}),
			F.beat("quake", 790, {
				G.decal("quake_fork", "KA_CrackNet", "low", 780, 16, 16, GOLD[2]),
				G.ring("quake_wave", "Shockwave", "low", 60, 650, 15.7, RAMP, { anchor = "ground" }),
				G.burst("quake_column", "ThinStreak", "full", 70, 0.48, 7, 21, 2.55, RAMP, {
					emit_dir = "Top", spread = 11, anchor = "ground", orient = "VelocityParallel",
					rot = { 0, 0 }, rot_speed = { 0, 0 }, squash = -0.72, drag = 3,
				}),
				G.burst("quake_bolts", "E14_Bolt2", "full", 0, 0.52, 10, 14, 1.6, GOLD),
			}),
			F.beat("calm", 680, { slash(1), slash(2), slash(3), slash(4), slash(5) }),
			F.beat("calm_haste", 1150, {
				G.plate("calm_seal", "ArcCircle", "low", 0, 1100, 5.4, GOLD, 160, { att_offset = FOOT }),
				G.stream(
					"calm_lift",
					"SPARKS",
					"Bolt",
					"low",
					0,
					940,
					9,
					3,
					1.2,
					RAMP,
					{ att_offset = TIP, emit_dir = "Top", spread = 35 }
				),
			}),
		},
	},
}
