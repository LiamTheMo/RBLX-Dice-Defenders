--!strict
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local TIP = { 0, 2.12, 0 }
local FOOT = { 0, -1.9, 0 }

local RAMP = { "#FDFCDC", "#2EC4B6", "#146B75" }
local IMPACT = { "#FFF2BF", "#FF6B35", "#933B16" }
local sting = { ramp = RAMP, glint = RAMP[1], ring = "Ripple", mote = "Bubble" }
return {
	schema = 2,
	id = "E09",
	name = "Snapfist",
	palette = { hot = RAMP[1], mid = RAMP[2], cool = RAMP[3] },
	muzzleOffset = TIP,
	moveBeats = { bubble = { 1 }, burst = { 2, 3 }, rush = { 4 }, dent = { 5 }, quake = { 6, 7 } },
	beats = {
		flight = F.flight("Bubble", "StreakClean", "Bubble", RAMP, 0),
		hit = F.hits("M03_ImpactBurst2", "Ripple", "Bubble", IMPACT),
		merge = G.merge("e09", "E", sting),
		summon = G.summon("e09", "E", sting),
		idle = {
			dur_ms = 2000,
			loop = true,
			layers = {
				G.plate(
					"idle_pressure",
					"RingDash",
					"low",
					0,
					2000,
					4.45,
					IMPACT,
					30,
					{ att_offset = FOOT, rate = 1, count = 0, hold = true }
				),
				G.stream(
					"idle_bubbles",
					"SPARKS",
					"Bubble",
					"low",
					0,
					2000,
					3,
					1.8,
					0.86,
					RAMP,
					{ lifetime = 1.6, att_offset = { 1.9, 0, 1.64 }, hold = true, emit_dir = "Top", spread = 25 }
				),
				G.stream(
					"idle_foam",
					"SPARKS",
					"Bubble",
					"full",
					0,
					2000,
					2,
					2,
					0.57,
					RAMP,
					{ lifetime = 1.4, att_offset = { -1.9, 0, -1.45 }, hold = true, emit_dir = "Top", spread = 30 }
				),
			},
		},
		fire = {
			dur_ms = 335,
			layers = {
				G.glow("compressed", "Bubble", "low", 0, 225, 1.2, RAMP, { size_start = 3.5, att_offset = TIP }),
				G.flash("snap", "CK_Burst8", "low", 110, 2.45, IMPACT, { att_offset = TIP }),
				G.burst("snap_foam", "Bubble", "full", 55, 0.26, 5, 8, 0.45, RAMP, { att_offset = TIP }),
			},
		},
		ability = {
			F.beat("bubble", 520, {
				G.ring("bubble_wave", "Ripple", "low", 0, 490, 10, RAMP, { anchor = "ground" }),
				G.glow("bubble_shell", "Bubble", "low", 0, 350, 4.6, RAMP),
				G.burst("droplets", "Bubble", "full", 70, 0.42, 6, 10, 0.66, RAMP),
			}),
			F.beat("burst", 710, {
				G.ring("burst_wave", "Shockwave", "low", 0, 680, 16, RAMP, { anchor = "ground" }),
				G.flash("burst_pop", "StarBurst", "low", 0, 4.75, IMPACT),
				G.burst("burst_spray", "Bubble", "full", 75, 0.6, 10, 18, 1.2, RAMP, { spread = 75, emit_dir = "Top" }),
			}),
			F.beat("burst_stun", 800, {
				G.plate("daze", "OrbitDiamonds", "low", 0, 800, 2.55, IMPACT, 230, { anchor = "enemy", att_offset = { 0, 2.8, 0 } }),
			}),
			F.beat("rush", 570, {
				G.ring("rush_wave", "RingThick", "low", 0, 430, 6.3, IMPACT, { att_offset = FOOT }),
				G.burst(
					"rush_sparks",
					"ThinStreak",
					"low",
					55,
					0.5,
					9,
					16,
					1.7,
					IMPACT,
					{ orient = "VelocityParallel", emit_dir = "Top", att_offset = TIP, spread = 25 }
				),
			}),
			F.beat("dent", 610, {
				G.flash("dent_contact", "M03_ImpactBurst2", "low", 0, 3.4, IMPACT, { att_offset = { -0.8, 0, 0 } }),
				G.glow("dent_shell", "R02_CrackSphere", "low", 0, 600, 3.1, IMPACT, { anchor = "enemy" }),
				G.burst("fracture", "Chip", "full", 100, 0.35, 4, 8, 0.44, IMPACT),
			}),
			F.beat("quake", 750, {
				G.burst(
					"quake_fall",
					"ThinStreak",
					"low",
					0,
					0.28,
					7,
					30,
					3,
					IMPACT,
					{ att_offset = { 0, 6, 0 }, orient = "VelocityParallel", emit_dir = "Bottom", spread = 8, drag = 0 }
				),
				G.flash("quake_jab", "M03_ImpactBurst2", "low", 180, 7, IMPACT),
				G.ring("quake_blow", "Shockwave", "low", 210, 520, 12, IMPACT, { anchor = "ground" }),
				G.burst("quake_dust", "CurlSmoke1", "full", 235, 0.51, 6, 15, 2.4, IMPACT, {
					anchor = "ground", emit_dir = "Top", spread = 77, drag = 3, neon = false,
					alpha_keys = { { 0, 1 }, { 0.22, 0.51 }, { 0.74, 0.76 }, { 1, 1 } },
				}),
			}),
			F.zone(
				"quake_crater",
				"KA_CrackNet",
				"CK_CrackWeb",
				IMPACT,
				4000,
				8,
				G.burst(
					"crater_stones",
					"S02_Rock",
					"full",
					60,
					0.65,
					11,
					14,
					0.8,
					IMPACT,
					{ emit_dir = "Top", spread = 70, neon = false, accel = { 0, -25, 0 } }
				)
			),
		},
	},
}
