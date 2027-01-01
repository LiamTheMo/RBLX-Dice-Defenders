--!strict
-- M05 Hasoko (Mythic, World 3), schema 2: playing-card trickster. Modelled joker cards circle the die under a floating jester crown
-- (props: tools/gen_joker_growth_props.py, motion: ClipData/M05, mockups: Assets/Models/Dice/_overhaul_v3/W3/M05_Joker/vfx_concept*.png).
-- `merge` is also the board transform beat (the Joker flipping into another die).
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

-- One camera-facing pop.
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
M05.name = "Hasoko"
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
		clip = "M05_idle",
		flare = {
			every = 9,
			beat = {
				em("idle_flare_joker", "CORE", "Star4", "low", 0, 600, 4.6, GOLDS, "outCubic", "decay", {
					count = 1,
					lifetime = 0.6,
					size_start = 0.8,
					att_offset = { 0, 4, 0 },
					rot_speed = { 90, 90 },
					neon = true,
				}),
			},
		},
		layers = {
			M.prop("idle", "cards", "CORE", "JokerCards", "low", 2000),
			M.prop("idle", "crown", "CORE", "JokerCrown", "low", 2000),
			M.prop(
				"idle",
				"glint",
				"CORE",
				"Fx_Diamond",
				"full",
				2000,
				{ colors = { GOLD }, neon = true, size_studs = { 0.42, 0.75, 0.3 } }
			),
			M.ribbon("idle", "glint", PINK, PLUM, 0.75, 0.9, 2000),
			M.stream("idle_spades", "SPARKS", "M04_SuitSpade", "full", 0.7, PINKS, 4, 1.5, 1.6, {
				spread = 90,
				att_offset = { 0, 0.6, 0 },
			}),
			M.stream("idle_glints", "SPARKS", "Sparkle4", "full", 0.8, GOLDS, 5, 1.2, 2.4, {
				spread = 180,
				att_offset = { 0, 0.8, 0 },
			}),
			M.stream("idle_diamonds", "SPARKS", "M04_SuitDiamond", "full", 0.7, GOLDS, 3, 1.5, 1.4, {
				spread = 60,
				att_offset = { 0, 1.6, 0 },
			}),
			M.stream("idle_confetti", "SPARKS", "Confetti", "full", 0.7, PINKS, 3, 1.5, 1.2, {
				spread = 120,
				rot_speed = { -120, 120 },
				att_offset = { 0, 3, 0 },
			}),
			M.pool("idle_pool", 9, { PINK, PLUM, INK }),
		},
	},
	fire = M.fire("m05", PINKS, "M04_SuitSpade", M05.muzzleOffset),
	flight = (function()
		local beat = M.flight("m05", "SoftGlow", "StreakRev", "M04_SuitDiamond", PINKS, GOLDS) :: { [string]: any }
		beat.clip = "M05_flight"
		beat.layers[1].tier = "full" -- Low keeps the card itself
		table.insert(beat.layers, M.prop("fl", "card", "CORE", "JokerCard", "low", 350))
		table.insert(beat.layers, M.ribbon("fl", "card", GOLD, PINK, 0.5, 0.22, 350))
		return beat
	end)(),
	hit = {
		normal = hit("", 1, 8),
		heavy = hit("_heavy", 1.25, 10),
		boss = hit("_boss", 1.7, 12),
	},
	ability = {
		{ -- [1] trick (CORE + GLOW + RING + SPARKS, 0.7 s): a joker card slams the target, the card-table seal lights up under it
			name = "trick",
			dur_ms = 700,
			clip = "M05_trick",
			layers = {
				M.prop("tr", "slam", "CORE", "JokerCard", "low", 700),
				M.shaft("tr_shaft", "full", 0, 420, 11, PINKS, -1.6),
				G.flat(
					"tr_seal",
					"JokerSeal",
					"low",
					200,
					480,
					10,
					PINKS,
					2,
					40,
					{ anchor = "ground", att_offset = { 0, 0.2, 0 } }
				),
				G.burst(
					"tr_suits",
					"M04_SuitDiamond",
					"full",
					200,
					400,
					8,
					8,
					18,
					GOLDS,
					{ att_offset = { 0, 1.2, 0 }, size_studs = { 0.7, 0.7, 0.7 } }
				),
			},
		},
		{ -- [2] cards (CORE + TRAIL + SPARKS + FLASH, 0.4 s): two thrown cards, one per random victim, on a pink ribbon from the die
			name = "cards",
			dur_ms = 400,
			clip = "M05_cards",
			layers = {
				M.prop("cd", "cut", "CORE", "JokerCard", "low", 400),
				M.ribbon("cd", "cut", GOLD, PINK, 0.55, 0.2, 400),
				{
					id = "cd_throw",
					role = "TRAIL",
					kind = "beam",
					tier = "low",
					start_ms = 0,
					dur_ms = 180,
					curves = { size = "linearOut", alpha = "snap" },
					colors = { PINK },
					size_studs = { 0.6, 0.6, 0.6 },
					count = 0,
				},
				G.burst("cd_suits", "M04_SuitSpade", "full", 40, 300, 4, 5, 12, PINKS, { att_offset = { 0, 1, 0 } }),
				pop("cd_glint", "FLASH", "StarBurst", 40, 200, 3, GOLDS, { att_offset = { 0, 1, 0 } }),
			},
		},
		{ -- [3] encore (CORE + TRAIL + FLASH + SPARKS, 0.6 s): two cards cross in an X over a gold star, the hit is played again
			name = "encore",
			dur_ms = 600,
			clip = "M05_encore",
			layers = {
				M.prop("en", "left", "CORE", "JokerCard", "low", 600),
				M.ribbon("en", "left", PALE, PINK, 1.1, 0.3, 600),
				M.prop("en", "right", "CORE", "JokerCard", "low", 600),
				M.ribbon("en", "right", GOLD, PINK, 1.1, 0.3, 600),
				pop(
					"en_star",
					"FLASH",
					"Star8",
					160,
					300,
					6.5,
					GOLDS,
					{ rot = { 45, 45 }, att_offset = { 0, 1.6, 0 } }
				),
				G.burst("en_glints", "Sparkle4", "full", 180, 400, 8, 8, 18, GOLDS, { att_offset = { 0, 1.6, 0 } }),
			},
		},
		{ -- [4] finale a (CORE + GLOW + RING + SPARKS, 0.95 s): ULTIMATE, a hand of seven fans open over the die
			name = "finale_deal",
			dur_ms = 950,
			clip = "M05_finale_deal",
			layers = {
				M.prop("fd", "fan", "CORE", "JokerFan", "low", 950),
				M.prop("fd", "draw", "CORE", "JokerCards", "full", 950),
				M.shaft("fd_shaft", "full", 0, 850, 15, PINKS, -1.9),
				G.flat("fd_spiral", "Spiral", "low", 0, 900, 11, GOLDS, 3, 300, { att_offset = { 0, -1.6, 0 } }),
				G.burst("fd_glints", "Sparkle4", "full", 250, 600, 12, 8, 18, GOLDS, { att_offset = { 0, 4, 0 } }),
			},
		},
		{ -- [5] finale b (CORE + SPARKS + TRAIL, 1 s): ULTIMATE, the whole deck storms down the lane
			name = "finale_storm",
			dur_ms = 1000,
			clip = "M05_finale_storm",
			layers = {
				M.prop("fs", "stream_a", "CORE", "JokerStorm", "low", 1000),
				M.prop("fs", "stream_b", "CORE", "JokerStorm", "full", 1000),
				G.burst("fs_suits", "M04_SuitSpade", "low", 60, 800, 10, 22, 44, PINKS, {
					emit_dir = "Front",
					spread = 26,
					drag = 1.5,
					size_studs = { 0.9, 0.9, 0.9 },
					att_offset = { 0, 1, -1 },
				}),
				G.burst("fs_gold", "M04_SuitDiamond", "full", 120, 750, 10, 20, 40, GOLDS, {
					emit_dir = "Front",
					spread = 34,
					drag = 1.5,
					size_studs = { 0.7, 0.7, 0.7 },
					att_offset = { 0, 1, -1 },
				}),
				em("fs_streak", "TRAIL", "StreakRev", "full", 0, 700, 10, PINKS, "outCubic", "linearOut", {
					count = 1,
					rate = 22,
					lifetime = 0.35,
					speed = 60,
					size_start = 5,
					squash = -0.4,
					emit_dir = "Front",
					orient = "VelocityParallel",
					att_offset = { 0, 0.6, -1 },
					neon = true,
				}),
			},
		},
		{ -- [6] finale c (CORE + GLOW + RING + FLASH + SPARKS, 1.2 s): ULTIMATE, the giant joker card is revealed and crowned
			name = "finale_reveal",
			dur_ms = 1200,
			clip = "M05_finale_reveal",
			layers = {
				M.prop("fr", "joker", "CORE", "JokerCard", "low", 1200),
				M.prop("fr", "crown", "CORE", "JokerCrown", "full", 1200),
				M.prop("fr", "cards", "CORE", "JokerCards", "full", 1200),
				M.shaft("fr_shaft", "full", 0, 900, 17, PINKS, 0),
				G.flat("fr_seal", "JokerSeal", "low", 0, 1000, 26, PINKS, 5, 30, { att_offset = { 0, 0.25, 0 } }),
				G.burst("fr_confetti", "Confetti", "full", 150, 1000, 22, 14, 30, GOLDS, {
					drag = 3,
					size_studs = { 0.9, 0.9, 0.9 },
					att_offset = { 0, 5, 0 },
				}),
			},
		},
	},
	-- Transform / merge: a pink and a gold card half close round the die and flick it open as something new.
	merge = {
		dur_ms = 800,
		clip = "M05_merge",
		layers = {
			M.prop("mg", "pink", "CORE", "JokerHalfPink", "low", 800),
			M.prop("mg", "gold", "CORE", "JokerHalfGold", "low", 800),
			M.prop("mg", "cards", "CORE", "JokerCards", "full", 800),
			pop("mg_snap", "FLASH", "Star4", 330, 300, 9, GOLDS, { att_offset = { 0, 0.6, 0 } }),
			G.burst("mg_suits", "M04_SuitSpade", "full", 340, 420, 10, 8, 18, PINKS, { att_offset = { 0, 0.8, 0 } }),
		},
	},
	summon = {
		dur_ms = 1000,
		clip = "M05_summon",
		layers = {
			M.prop("sm", "portal", "CORE", "JokerCard", "low", 1000),
			M.prop("sm", "cards", "CORE", "JokerCards", "low", 1000),
			M.prop("sm", "crown", "CORE", "JokerCrown", "full", 1000),
			M.shaft("sm_shaft", "full", 60, 800, 14, PINKS, -1.9),
			G.burst("sm_suits", "M04_SuitSpade", "full", 120, 600, 10, 6, 14, PINKS, { att_offset = { 0, -0.6, 0 } }),
		},
	},
}

M.fit(M05)

return M05
