--!strict
-- M05 Joker (Mythic, World 3), schema 2: playing-card trickster. A hot pink card fan stands behind the die, spades and cards
-- drift off it with gold glints. `merge` is also the board transform beat (the Joker flipping into another die).
local B = require(script.Parent.Parent.W1CommonsBuild)
local H = require(script.Parent.Parent.W1EpicsBuild)
local G = require(script.Parent.Parent.W1GrandBuild)
local M = require(script.Parent.Parent.MythicBuild)
local em = B.em

local M05 = {}

local PINK, PALE, PLUM, INK, GOLD = "#E0359A", "#FFE3F3", "#7A1050", "#14060F", "#FFC83C"
local PINKS = { PALE, PINK, PLUM }
local GOLDS = { "#FFF4CF", GOLD, "#A8701A" }
local INKS = { INK, INK, INK }

-- One camera-facing pop of a card-family sprite.
local function pop(
	id: string,
	role: string,
	tex: string,
	at: number,
	life: number,
	size: number,
	ramp: { string },
	o: { [string]: any }?
)
	return G.pop(id, role, tex, "full", at, life, size, ramp, size * 0.35, o)
end

local function hit(sfx: string, k: number, chips: number)
	return H.hit("m05", sfx, k, chips, {
		flash = "StarBurst",
		chip = "M04_Card",
		chipNeon = true,
		hot = GOLDS,
		ramp = PINKS,
		third = function(s, kk)
			return em(
				"m05_hit_suit" .. s,
				"CORE",
				"M04_SuitSpade",
				"low",
				0,
				300,
				3.8 * kk,
				PINKS,
				"outCubic",
				"decay",
				{
					count = 1,
					lifetime = 0.3,
					size_start = 1.2 * kk,
					rot = { -20, 20 },
					neon = true,
				}
			)
		end,
	})
end

M05.schema = 2
M05.muzzleOffset = { 0, 1.6, -2.08 }
M05.id = "M05"
M05.name = "Joker"
M05.palette = { hot = PALE, mid = PINK, cool = PLUM }
M05.moveBeats = {
	trick = { 1 },
	cards = { 2 },
	encore = { 3 },
	finale = { 4, 5, 6 },
}
M05.beats = {
	idle = {
		dur_ms = 2000,
		loop = true,
		flare = {
			every = 9,
			beat = {
				em("idle_flare_joker", "CORE", "UmbraCard", "low", 0, 600, 4.6, PINKS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.6,
					size_start = 1.6,
					att_offset = { 0, 2.4, 0 },
					rot_speed = { 140, 140 },
					neon = true,
				}),
			},
		},
		layers = {
			M.steady("idle_fan", "CORE", "M04_CardFan2", "low", 5.6, PINKS, { 0, 1.7, 1.3 }, 0.2, false, 0),
			M.stream("idle_cards", "SPARKS", "M04_Card", "full", 1.3, PINKS, 4, 1.5, 2, {
				spread = 60,
				rot_speed = { -120, 120 },
				att_offset = { 0, 0.8, 0 },
			}),
			M.stream("idle_spades", "SPARKS", "M04_SuitSpade", "full", 0.9, INKS, 4, 1.5, 1.6, {
				spread = 90,
				neon = false,
				att_offset = { 0, 0.6, 0 },
			}),
			M.stream("idle_glints", "SPARKS", "Sparkle4", "low", 0.8, GOLDS, 5, 1.2, 2.4, {
				spread = 180,
				att_offset = { 0, 0.8, 0 },
			}),
			M.stream("idle_diamonds", "CORE", "M04_SuitDiamond", "full", 0.9, GOLDS, 2, 1.5, 1.4, {
				spread = 40,
				att_offset = { 0, 2.2, 0 },
			}),
			M.pool("idle_pool", 9, { PINK, PLUM, INK }),
		},
	},
	fire = M.fire("m05", PINKS, "M04_SuitSpade", M05.muzzleOffset),
	flight = M.flight("m05", "M04_Card", "StreakRev", "M04_SuitDiamond", PINKS, GOLDS),
	hit = {
		normal = hit("", 1, 8),
		heavy = hit("_heavy", 1.25, 10),
		boss = hit("_boss", 1.7, 12),
	},
	ability = {
		{ -- [1] trick (CORE + SPARKS, 0.45 s): a black-backed card slaps the target and scatters gold diamonds
			name = "trick",
			dur_ms = 450,
			layers = {
				pop(
					"tr_card",
					"CORE",
					"UmbraCard",
					0,
					420,
					4.2,
					PINKS,
					{ rot = { -18, 18 }, att_offset = { 0, 1.2, 0 } }
				),
				G.burst(
					"tr_suits",
					"M04_SuitDiamond",
					"full",
					120,
					330,
					8,
					8,
					18,
					GOLDS,
					{ att_offset = { 0, 1.2, 0 } }
				),
			},
		},
		{ -- [2] cards (SPARKS, 0.35 s): two thrown cards on the random victims (small, it plays on every hit)
			name = "cards",
			dur_ms = 350,
			layers = {
				G.burst("cd_cards", "M04_Card", "low", 0, 300, 3, 5, 12, PINKS, { att_offset = { 0, 1, 0 } }),
				pop("cd_glint", "CORE", "Star4", 0, 220, 2.2, GOLDS, { att_offset = { 0, 1, 0 } }),
			},
		},
		{ -- [3] encore (CORE + FLASH, 0.5 s): a gold star and a spinning spade for the repeated hit
			name = "encore",
			dur_ms = 500,
			layers = {
				pop(
					"en_spade",
					"CORE",
					"M04_SuitSpade",
					0,
					450,
					4,
					PINKS,
					{ rot_speed = { 300, 300 }, att_offset = { 0, 1.4, 0 } }
				),
				pop("en_star", "FLASH", "Star12", 0, 250, 5, GOLDS, { att_offset = { 0, 1.4, 0 } }),
			},
		},
		{ -- [4] finale a (CORE + SPARKS, 0.8 s): ULTIMATE, the die deals a huge fan over itself
			name = "finale_deal",
			dur_ms = 800,
			layers = {
				pop("fd_fan", "CORE", "M04_CardFan2", 0, 750, 9, PINKS, { att_offset = { 0, 3, 0 } }),
				G.burst("fd_cards", "M04_Card", "full", 150, 600, 12, 8, 18, PINKS, { att_offset = { 0, 3, 0 } }),
				G.flat("fd_spiral", "Spiral", "low", 0, 700, 8, GOLDS, 2, 300, { att_offset = { 0, -1, 0 } }),
			},
		},
		{ -- [5] finale b (SPARKS + TRAIL, 0.9 s): ULTIMATE, the deck storms down the lane
			name = "finale_storm",
			dur_ms = 900,
			layers = {
				G.burst("fs_cards", "M04_Card", "low", 0, 800, 12, 20, 40, PINKS, {
					emit_dir = "Front",
					spread = 30,
					att_offset = { 0, 1, -1 },
				}),
				G.burst("fs_suits", "M04_SuitSpade", "full", 80, 700, 10, 18, 34, INKS, {
					emit_dir = "Front",
					spread = 40,
					neon = false,
					att_offset = { 0, 1, -1 },
				}),
				em("fs_streak", "TRAIL", "StreakRev", "full", 0, 700, 8, PINKS, "outCubic", "linearOut", {
					count = 1,
					rate = 20,
					lifetime = 0.35,
					speed = 50,
					size_start = 4,
					squash = -0.4,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, 0.8, -1 },
					neon = true,
				}),
			},
		},
		{ -- [6] finale c (CORE + SPARKS + FLASH + RING, 0.8 s): ULTIMATE, the reveal: a giant joker card and gold confetti
			name = "finale_reveal",
			dur_ms = 800,
			layers = {
				pop("fr_card", "CORE", "UmbraCard", 0, 750, 11, PINKS, { att_offset = { 0, 4, 0 } }),
				G.burst(
					"fr_confetti",
					"Confetti",
					"full",
					0,
					750,
					24,
					14,
					30,
					GOLDS,
					{ drag = 3, att_offset = { 0, 3, 0 } }
				),
				pop("fr_flash", "FLASH", "StarBurst", 0, 260, 9, GOLDS, { att_offset = { 0, 3, 0 } }),
				G.flat("fr_shock", "Shockwave", "low", 0, 550, 16, PINKS, 2, 0, { att_offset = { 0, 0.2, 0 } }),
			},
		},
	},
	-- Transform / merge: the die flips like a card, black card over pink, gold snap.
	merge = {
		dur_ms = 600,
		layers = {
			pop(
				"mg_card",
				"CORE",
				"UmbraCard",
				0,
				500,
				5.6,
				PINKS,
				{ rot_speed = { 420, 420 }, att_offset = { 0, 1.4, 0 } }
			),
			G.burst("mg_cards", "M04_Card", "full", 80, 450, 10, 8, 18, PINKS, { att_offset = { 0, 0.8, 0 } }),
			pop("mg_snap", "FLASH", "Star12", 220, 250, 6, GOLDS, { att_offset = { 0, 1.2, 0 } }),
		},
	},
	summon = {
		dur_ms = 600,
		layers = {
			pop("sm_fan", "CORE", "M04_CardFan2", 0, 550, 6, PINKS, { att_offset = { 0, 2, 0 } }),
			G.burst("sm_suits", "M04_SuitSpade", "full", 0, 500, 10, 6, 14, PINKS, { att_offset = { 0, 0.6, 0 } }),
			G.flat("sm_spiral", "Spiral", "low", 0, 500, 7, GOLDS, 1.5, 360, { att_offset = { 0, -1, 0 } }),
		},
	},
}

M.fit(M05)

return M05
