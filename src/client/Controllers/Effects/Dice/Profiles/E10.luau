--!strict
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local TIP = { 0, 2.12, 0 }
local FOOT = { 0, -1.9, 0 }

local RAMP = { "#D8D2F0", "#8455D5", "#39216B" }
local DARK = { "#5B4BB0", "#30245D", "#14121C" }
-- Dark water beneath a saturated violet crest keeps the waves readable over bright boards.
local TIDE = { "#6234BF", "#AD4FFB", "#482092" }
local FOAM = { "#B46FFF", "#7734D8", "#391873" }
local function jaw(side: number)
	return G.stream(
		if side < 0 then "idle_left" else "idle_right",
		"CORE",
		"C04_FangFlash",
		"low",
		0,
		2000,
		1,
		0.54,
		1.55,
		FOAM,
		{ lifetime = 2, att_offset = { side * 1.92, 1.4, side * 1.28 }, emit_dir = "Top", spread = 10, rot = { side * 36, side * 36 }, hold = true }
	)
end
local sting = { ramp = RAMP, glint = RAMP[1], ring = "FangRing", mote = "Wisp2" }
return {
	schema = 2,
	id = "E10",
	name = "Shadowpack",
	palette = { hot = RAMP[1], mid = RAMP[2], cool = RAMP[3] },
	muzzleOffset = TIP,
	moveBeats = { bite = { 1 }, toad = { 2 }, pounce = { 3 }, nue = { 4 }, flood = { 5, 6 } },
	beats = {
		flight = F.flight("C04_FangFlash", "Wisp2", "Wisp1", RAMP, -80),
		hit = F.hits("C04_FangFlash", "FangRing", "Spike", RAMP),
		merge = G.merge("e10", "E", sting),
		summon = G.summon("e10", "E", sting),
		idle = {
			dur_ms = 2000,
			loop = true,
			layers = {
				jaw(-1),
				jaw(1),
				G.plate("idle_shadow", "W1WindRing", "full", 0, 2000, 5.8, TIDE, -92, {
					att_offset = FOOT, rate = 1, count = 0, hold = true, size_start = 5.3, speed = 0.01,
					light_emission = 0.38, alpha_keys = { { 0, 1 }, { 0.25, 0.25 }, { 0.75, 0.45 }, { 1, 1 } },
				}),
				G.stream(
					"idle_smoke",
					"SMOKE-DUST",
					"CurlSmoke1",
					"full",
					0,
					2000,
					3,
					1.8,
					1.9,
					DARK,
					{ att_offset = { 0, 1.15, 1.84 }, emit_dir = "Top", spread = 55, lifetime = 1.45, hold = true }
				),
			},
		},
		fire = {
			dur_ms = 300,
			layers = {
				G.flash("jaws", "C04_FangFlash", "low", 0, 2.45, RAMP, { att_offset = TIP }),
				G.plate("jaw_snap", "FangRing", "low", 0, 270, 1.4, RAMP, -200, { att_offset = TIP, size_start = 4 }),
				G.burst("jaw_wisps", "Wisp2", "full", 50, 0.25, 4, 8, 0.65, RAMP, { att_offset = TIP }),
			},
		},
		ability = {
			F.beat("bite", 395, {
				G.ring("bite_pulse", "FangRing", "low", 0, 390, 4.8, RAMP, { att_offset = FOOT }),
				G.flash("bite_eyes", "FearEye", "low", 45, 1.5, RAMP, { att_offset = TIP }),
			}),
			F.beat("toad", 800, {
				F.link("toad_tongue", RAMP, 0.31, 460),
				G.plate("toad_grip", "ArcCircle", "low", 0, 750, 2.3, RAMP, 150, { size_start = 5, anchor = "enemy" }),
				G.flash("toad_snap", "Star4", "low", 340, 2.4, RAMP),
			}),
			F.beat("pounce", 610, {
				G.glow("claws", "L07_Slash3", "low", 0, 510, 4.3, RAMP, { rot = { 35, 35 } }),
				G.flash("pounce_fang", "C04_FangFlash", "low", 130, 2.2, RAMP),
				G.burst("pounce_dust", "Wisp1", "full", 90, 0.49, 6, 11, 0.8, DARK),
			}),
			F.beat("nue", 740, {
				G.glow("nue_dive", "Bolt", "low", 0, 350, 5.3, RAMP, { att_offset = { 0, 3.6, 0 }, emit_dir = "Bottom", speed = 11 }),
				G.flash("nue_strike", "L07_SlashX2", "low", 180, 4.6, RAMP),
				G.ring("nue_wave", "CK_DashRing", "low", 210, 500, 5, RAMP, { anchor = "ground" }),
			}),
			F.beat("flood", 4000, {
				-- A continuous pool and a tapered moving rim stay visible on Low.
				G.decal("flood_floor", "W2ColdMist", "low", 4000, 12, 12, "#45217A"),
				G.plate("flood_rim", "W1WindRing", "low", 0, 1600, 12, TIDE, -145, {
					anchor = "ground", size_start = 8, speed = 0.01, light_emission = 0.42,
					alpha_keys = { { 0, 0.85 }, { 0.12, 0.08 }, { 0.75, 0.22 }, { 1, 1 } },
				}),
				-- Emit from the centre so the offset crests sweep around it instead of rising as a plume.
				G.stream("flood_curls", "SMOKE-DUST", "W2FrostSweep", "full", 0, 3800, 7, 0.25, 15, FOAM, {
					anchor = "ground", emit_dir = "Top", orient = "VelocityPerpendicular", spread = 4, lifetime = 0.82,
					size_start = 6, rot = { -180, 180 }, rot_speed = { -230, -150 }, light_emission = 0.34,
					alpha_keys = { { 0, 1 }, { 0.24, 0.35 }, { 0.7, 0.54 }, { 1, 1 } },
				}),
			}),
			F.beat("flood_howl", 820, {
				G.plate("pack_surge", "W2FrostSweep", "low", 60, 730, 10.5, TIDE, -310, {
					att_offset = FOOT, speed = 0.01, light_emission = 0.38,
				}),
				G.plate("pack", "FangRing", "low", 0, 810, 7, FOAM, 110, { att_offset = TIP, speed = 0.01, light_emission = 0.3 }),
				G.burst("pack_smoke", "Wisp1", "full", 120, 0.65, 10, 14, 2.2, TIDE, { att_offset = TIP, emit_dir = "Top", spread = 70 }),
			}),
		},
	},
}
