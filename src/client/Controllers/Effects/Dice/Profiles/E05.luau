--!strict
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local TIP = { 0, 2.12, 0 }
local FOOT = { 0, -1.9, 0 }

-- Bronze links hang off the opposite corners of the slate body.
local IVORY = { "#FFF2D9", "#D9B188", "#77523D" }
local SLATE = { "#D9D2C4", "#7C7F86", "#3A2D2B" }
local sting = { ramp = IVORY, glint = IVORY[1], ring = "GlyphRing", mote = "ChainLink" }

local function link(id: string, side: number)
	return G.stream(id, "CORE", "ChainLink", "low", 0, 2000, 1, 0.3, 1.2, IVORY, {
		lifetime = 2,
		hold = true,
		emit_dir = "Bottom",
		att_offset = { side * 1.92, 2, 1.65 },
		rot = { side * 25, side * 25 },
		spread = 0,
	})
end

-- Keep the chain break above the enemy and the fracture visible on the floor.
local function impact(suffix: string, scale: number, n: number)
	return F.beat("impact" .. suffix, 480, {
		G.flash("impact" .. suffix, "Star8", "low", 0, 3.2 * scale, IVORY, {
			att_offset = { 0, 1.25, 0 },
			size_start = 1.9 * scale,
		}),
		G.plate("impact_wave" .. suffix, "KA_CrackNet", "low", 30, 450, 5 * scale, IVORY, 0, {
			anchor = "ground",
			size_start = 3.2 * scale,
		}),
		G.burst("impact_chips" .. suffix, "ChainLink", "full", 35, 0.4, n, 11 * scale, 0.85 * scale, IVORY),
	})
end

local function stones(id: string, count: number)
	return G.burst(id, "S02_Rock", "full", 75, 0.68, count, 11, 1.4, SLATE, {
		neon = false,
		drag = 0,
		accel = { 0, -28, 0 },
		spread = 65,
		emit_dir = "Top",
	})
end

return {
	schema = 2,
	id = "E05",
	name = "Penance",
	palette = { hot = IVORY[1], mid = IVORY[2], cool = SLATE[3] },
	muzzleOffset = TIP,
	moveBeats = { toll = { 1 }, drag = { 2 }, quake = { 3 }, vigil = { 4 }, absolution = { 5, 6 } },
	beats = {
		idle = {
			dur_ms = 2000,
			loop = true,
			layers = {
				link("idle_left", -1),
				link("idle_right", 1),
				G.plate(
					"idle_seal",
					"OrbitDiamonds",
					"full",
					0,
					2000,
					4.7,
					IVORY,
					-17,
					{ count = 0, rate = 1, hold = true, att_offset = FOOT }
				),
				G.stream(
					"idle_grit",
					"SPARKS",
					"Chip",
					"full",
					0,
					2000,
					3,
					1.4,
					0.33,
					SLATE,
					{ lifetime = 1.25, hold = true, emit_dir = "Top", spread = 75, att_offset = TIP, neon = false }
				),
			},
		},
		fire = {
			dur_ms = 310,
			layers = {
				G.flash("flail_glint", "Star8", "low", 0, 2, IVORY, { att_offset = TIP }),
				G.glow("links", "CK_Chain", "low", 20, 280, 2.8, IVORY, { att_offset = TIP, rot_speed = { 370, 370 } }),
				G.burst("flecks", "Chip", "full", 40, 0.25, 6, 8, 0.4, SLATE, { att_offset = TIP }),
			},
		},
		flight = F.flight("R02_CrackSphere", "C10_ChainRun2", "Chip", IVORY, 300),
		hit = { normal = impact("", 1, 4), heavy = impact("_heavy", 1.25, 7), boss = impact("_boss", 1.5, 10) },
		ability = {
			F.beat("toll", 950, {
				G.glow("curse", "DiamondSigil", "low", 0, 950, 2.1, IVORY, { att_offset = { 0, 2.7, 0 }, anchor = "enemy" }),
				G.plate("stamp", "GlyphRing", "low", 60, 800, 4.2, IVORY, 55, { anchor = "ground" }),
				G.burst("curse_links", "ChainLink", "full", 100, 0.46, 3, 7, 0.75, IVORY),
			}),
			F.beat("drag", 560, {
				F.link("tether", IVORY, 0.22, 470),
				G.flash("axe", "CK_Crescent", "low", 40, 4.9, IVORY, { rot_speed = { 450, 450 } }),
				G.burst("drag_links", "ChainLink", "full", 70, 0.47, 6, 8, 0.94, IVORY),
			}),
			F.zone("quake", "W2CrackVein", "MO_CrackWeb", IVORY, 3000, 10, stones("quake_rocks", 8)),
			F.beat("vigil", 1400, {
				G.plate("vigil_chain", "CK_Chain", "low", 0, 1300, 5.6, IVORY, -70, { size_start = 9, anchor = "enemy" }),
				G.glow("vigil_seal", "DiamondSigil", "low", 180, 1200, 3.1, IVORY, { anchor = "enemy", att_offset = { 0, 3.5, 0 } }),
				G.flash("vigil_glint", "Star4", "full", 360, 3.6, IVORY),
			}),
			F.beat("absolution", 930, {
				G.glow(
					"falling_stone",
					"S02_Rock",
					"low",
					0,
					345,
					6.5,
					SLATE,
					{
						size_start = 5,
						att_offset = { 0, 6, 0 },
						emit_dir = "Bottom",
						speed = 22,
						neon = false,
						alpha_keys = { { 0, 0 }, { 0.8, 0 }, { 1, 1 } },
					}
				),
				G.glow("stone_veins", "KA_CrackNet", "full", 0, 275, 6.5, IVORY, {
					size_start = 5, att_offset = { 0, 6, 0.1 }, emit_dir = "Bottom", speed = 22,
					alpha_keys = { { 0, 1 }, { 0.22, 0.4 }, { 0.84, 0.09 }, { 1, 1 } },
				}),
				G.flash("crush", "Star8", "low", 250, 7.1, IVORY),
				G.ring("shock", "Shockwave", "low", 270, 650, 14, IVORY, { anchor = "ground" }),
			}),
			F.zone("absolution_strip", "KA_CrackNet", "MO_SpikeRing", IVORY, 4000, -12, stones("debris", 12)),
		},
		merge = G.merge("e05", "E", sting),
		summon = G.summon("e05", "E", sting),
	},
}
