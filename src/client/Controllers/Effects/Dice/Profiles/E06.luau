--!strict
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local TIP = { 0, 2.12, 0 }
local FOOT = { 0, -1.9, 0 }

-- Scargale's server already fires three separate shots. Keep each carrier a single wind blade.
local MINT = { "#E8FFF6", "#4FD0A8", "#1F4D45" }
local AIR = { "#F2FFF9", "#B6FFE4", "#4FD0A8" }
local sting = { ramp = MINT, glint = AIR[1], ring = "W1WindRing", mote = "CK_Crescent" }

local function cut(id: string, at: number, size: number, angle: number)
	return G.flash(id, "CK_Crescent", "low", at, size, AIR, {
		rot = { angle, angle },
		rot_speed = { -145, -145 },
		lifetime = 0.21,
	})
end

return {
	schema = 2,
	id = "E06",
	name = "Scargale",
	palette = { hot = AIR[1], mid = MINT[2], cool = MINT[3] },
	muzzleOffset = TIP,
	moveBeats = { scent = { 1 }, gash = { 2 }, ripple = { 3 }, ruin = { 4, 5 } },
	beats = {
		idle = {
			dur_ms = 2000,
			loop = true,
			layers = {
				G.plate("idle_draft", "W1WindRing", "low", 0, 2000, 5.2, MINT, 95, { rate = 1, count = 0, hold = true, att_offset = FOOT }),
				G.stream(
					"idle_wisps",
					"SPARKS",
					"CK_Crescent",
					"low",
					0,
					2000,
					2,
					1.75,
					0.8,
					AIR,
					{
						emit_dir = "Top",
						att_offset = { -1.96, -0.8, 0 },
						spread = 24,
						lifetime = 1.35,
						hold = true,
						rot_speed = { 150, 220 },
					}
				),
				G.stream(
					"idle_drift",
					"SPARKS",
					"Wisp2",
					"full",
					0,
					2000,
					2,
					1.8,
					1,
					MINT,
					{ emit_dir = "Top", att_offset = { 1.96, -0.9, 0 }, lifetime = 1.4, hold = true }
				),
			},
		},
		fire = {
			dur_ms = 260,
			layers = {
				G.flash("release", "BladeFan", "low", 10, 2.45, MINT, { att_offset = TIP }),
				G.burst(
					"release_wind",
					"ThinStreak",
					"full",
					30,
					0.22,
					3,
					9,
					1,
					AIR,
					{ att_offset = TIP, emit_dir = "Top", spread = 30, orient = "VelocityParallel" }
				),
			},
		},
		flight = F.flight("CK_Crescent", "StreakClean", "Wisp2", AIR, 60),
		hit = F.hits("L07_Slash3", "W1WindRing", "ThinStreak", MINT),
		ability = {
			F.beat("scent", 1300, {
				G.glow("scent_mark", "L07_Slash3", "low", 0, 1300, 2.4, AIR, { anchor = "enemy", att_offset = { 0, 2.7, 0 } }),
				G.plate("scent_drag", "W1WindRing", "low", 0, 1100, 4.5, MINT, -65, { anchor = "ground" }),
				G.stream("scent_wisp", "SPARKS", "Wisp2", "full", 0, 850, 5, 2.5, 0.9, MINT, { emit_dir = "Top", spread = 45 }),
			}),
			F.beat("gash", 540, {
				cut("gash_up", 0, 5.7, 45),
				cut("gash_down", 65, 5.7, -45),
				G.glow("gash_cross", "L07_SlashX2", "low", 80, 400, 5.1, MINT),
				G.burst("gash_wind", "ThinStreak", "full", 85, 0.42, 9, 15, 1.4, AIR, { orient = "VelocityParallel" }),
			}),
			F.beat("ripple", 520, {
				cut("first", 0, 3.6, 65),
				G.flash("repeat_cut", "CK_Crescent", "low", 145, 3, AIR, {
					att_offset = { 1.05, 0.25, 0 }, rot = { 65, 65 }, rot_speed = { -145, -145 },
				}),
				G.ring("repeat_wave", "RingThin", "full", 150, 370, 5, MINT),
			}),
			F.beat("ruin", 710, {
				cut("ruin_cut", 40, 6, 85),
				G.flash("ruin_crosswind", "CK_Crescent", "full", 175, 5.2, MINT, {
					att_offset = { -1.25, 0.65, 0 }, rot = { 108, 108 }, rot_speed = { -185, -185 },
				}),
				G.plate("ruin_vortex", "W1WindRing", "low", 15, 680, 6, AIR, 370, { anchor = "ground" }),
				G.burst("ruin_leaves", "CK_Crescent", "full", 135, 0.57, 7, 16, 1.3, MINT, { emit_dir = "Top", spread = 75 }),
			}),
			F.beat("ruin_recoil", 1300, {
				G.plate("recoil", "RingDash", "low", 0, 1200, 3.4, MINT, -48, { size_start = 7, att_offset = FOOT }),
				G.stream(
					"recoil_fall",
					"SPARKS",
					"Wisp2",
					"low",
					0,
					900,
					8,
					3,
					0.7,
					MINT,
					{ emit_dir = "Bottom", att_offset = { 0, 2.6, 1.95 }, spread = 40 }
				),
			}),
		},
		merge = G.merge("e06", "E", sting),
		summon = G.summon("e06", "E", sting),
	},
}
