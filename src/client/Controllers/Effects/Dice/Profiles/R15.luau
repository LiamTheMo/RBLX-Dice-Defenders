--!strict
-- Clapswap: paired gold impacts, swap rings and a row-shift rhythm.
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local gold = { "#FFE69A", "#E0C14A", "#A44625" }
local config = { ramp = gold, glint = "#FFE69A", ring = "RingThin", mote = "Sparkle4" }

local function clap(name: string, size: number)
	return F.beat(name, 450, {
		G.flash(name .. "_clap", "CK_Crescent", "low", 0, size, gold, { att_offset = { -0.65, 0, 0 }, rot = { 0, 0 } }),
		G.flash(
			name .. "_clap_back",
			"CK_Crescent",
			"full",
			40,
			size,
			gold,
			{ att_offset = { 0.65, 0, 0 }, rot = { 180, 180 } }
		),
		G.ring(name .. "_pulse", "RingThin", "low", 40, 350, size * 1.5, gold),
		G.burst(name .. "_chips", "Chip", "full", 30, 0.4, 5, 6, 0.4, gold),
	})
end
local function swap(name: string, size: number)
	local crossing = name == "encore_pair" or name == "again_pair"
	local angle = if crossing then 35 else 0
	return F.beat(name, 600, {
		G.plate(name .. "_ring", "RingDash", "low", 0, 550, size, gold, 140, { anchor = "ground" }),
		G.flash(
			name .. "_echo",
			if crossing then "E11_Arc" else "CK_Crescent",
			"low",
			100,
			size * 0.7,
			gold,
			{ att_offset = { -0.7, 1.55, 0 }, rot = { angle, angle }, rot_speed = { 120, 120 } }
		),
		G.flash(
			name .. "_echo_back",
			if crossing then "E11_Arc" else "CK_Crescent",
			"low",
			140,
			size * 0.7,
			gold,
			{ att_offset = { 0.7, 1.55, 0 }, rot = { 180 - angle, 180 - angle }, rot_speed = { -120, -120 } }
		),
		G.burst(name .. "_flecks", "Sparkle4", "full", 80, 0.4, 4, 4, 0.4, gold),
	})
end
local R15 = {
	schema = 2,
	id = "R15",
	name = "Clapswap",
	palette = { hot = gold[1], mid = gold[2], cool = gold[3] },
	moveBeats = { clap = { 1 }, swap = { 2 }, again = { 3 }, slide = { 4 }, slam = { 5 }, encore = { 6 } },
	beats = {
		idle = {
			dur_ms = 2000,
			loop = true,
			layers = {
				G.stream(
					"idle_ticks",
					"SPARKS",
					"Sparkle4",
					"low",
					0,
					2000,
					1.5,
					0.35,
					0.35,
					gold,
					{ lifetime = 1, emit_dir = "Top", att_offset = { 0, 1.6, 0 } }
				),
				G.plate(
					"idle_rhythm",
					"RingDash",
					"low",
					0,
					1600,
					5,
					gold,
					50,
					{ rate = 0.6, count = 0, att_offset = { 0, -1.8, 0 } }
				),
			},
		},
		fire = clap("fire", 1.8),
		flight = F.flight("Star4", "ThinStreak", "Chip", gold, 30, 0.34),
		hit = F.hits("Star4", "RingThin", "Chip", gold),
		ability = {
			clap("clap_chain", 2.5),
			swap("swap_pair", 4.5),
			swap("again_pair", 5),
			swap("row_slide", 6),
			clap("slam_chain", 3.8),
			swap("encore_pair", 6),
		},
		merge = G.merge("r15", "R", config),
		summon = G.summon("r15", "R", config),
	},
}
return R15
