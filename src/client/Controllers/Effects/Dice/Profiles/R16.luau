--!strict
-- Vowcoin: an antique-gold oath, its price, and heavy marks on the strongest enemy.
local G = require(script.Parent.Parent.W1EpicRareFx)
local F = require(script.Parent.Parent.EpicMoveFx)
local coin = { "#F8DB8A", "#C9A24A", "#6B1E2A" }
local config = { ramp = coin, glint = "#F8DB8A", ring = "RingThick", mote = "Chip" }

local function oath(name: string, size: number)
	return F.beat(name, 650, {
		G.plate(name .. "_coin", "CoinRing", "low", 0, 600, size, coin, 90, { anchor = "ground" }),
		G.ring(name .. "_oath", "RingThin", "low", 100, 450, size * 0.8, coin),
		G.burst(name .. "_coins", "Chip", "full", 100, 0.45, 5, 5, 0.45, coin),
	})
end
local function impact(name: string, size: number)
	return F.beat(name, 500, {
		G.flash(name .. "_strike", "Star4", "low", 0, size, coin),
		G.ring(name .. "_shock", "RingThick", "low", 40, 380, size * 1.3, coin, { anchor = "ground" }),
		G.burst(
			name .. "_fragments",
			"ThinStreak",
			"full",
			60,
			0.4,
			6,
			7,
			0.65,
			coin,
			{ emit_dir = "Top", spread = 40, orient = "VelocityParallel", squash = -0.5, neon = true }
		),
	})
end
local R16 = {
	schema = 2,
	id = "R16",
	name = "Vowcoin",
	palette = { hot = coin[1], mid = coin[2], cool = coin[3] },
	moveBeats = { vow = { 1, 2 }, tithe = { 3 }, forfeit = { 4, 5 } },
	beats = {
		idle = {
			dur_ms = 2000,
			loop = true,
			layers = {
				G.stream(
					"idle_coin_glints",
					"SPARKS",
					"Sparkle4",
					"low",
					0,
					2000,
					1.2,
					0.3,
					0.35,
					coin,
					{ lifetime = 1, emit_dir = "Top", att_offset = { 0, 1.6, 0 } }
				),
				G.plate(
					"idle_coin_ring",
					"RingThin",
					"full",
					0,
					1800,
					3.5,
					coin,
					25,
					{ rate = 0.55, count = 0, att_offset = { 0, -1.8, 0 } }
				),
			},
		},
		fire = impact("fire", 1.8),
		flight = F.flight("CoinRing", "ThinStreak", "Chip", coin, 140, 0.34),
		hit = F.hits("Star4", "RingThin", "Chip", coin),
		ability = {
			oath("vow_cost", 4.2),
			impact("vow_strike", 3.2),
			oath("tithe", 5.2),
			oath("forfeit_cost", 6),
			impact("forfeit_strike", 5),
		},
		merge = G.merge("r16", "R", config),
		summon = G.summon("r16", "R", config),
	},
}
return R16
