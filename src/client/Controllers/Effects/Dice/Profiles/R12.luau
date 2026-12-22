--!strict
-- Brolly: forest green canopy facets, gold-tipped lance and a rain field.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local R = require(script.Parent.Parent.W1RaresBuild)
local em = B.em
local HOT, MID, COOL = "#FFDD57", "#2D6A4F", "#1B263B"
local GOLD = { "#FFF0B0", HOT, "#AB8625" }
local GREEN = { "#B9F0D0", "#55A883", MID }

local function spear(id: string, size: number, n: number)
	local beat = M.pop(id, "R03_Lance", GOLD, size, "PipFangDrops", GOLD, n)
	local drops = beat.layers[2]
	drops.emit_dir, drops.spread = "Top", 80
	drops.speed_range, drops.accel, drops.drag = { 6, 12 }, { 0, -37, 0 }, 2
	drops.neon = true
	beat.layers[1].dur_ms = 320
	beat.layers[1].lifetime = 0.32
	beat.layers[1].att_offset = { 0, 1.3, 0 }
	table.insert(
		beat.layers,
		em(
			id .. "_canopy",
			"RING",
			"HexMark",
			"low",
			0,
			290,
			size * 0.9,
			GREEN,
			"outCubic",
			"linearOut",
			{ count = 1, lifetime = 0.29, neon = true }
		)
	)
	return beat
end

return {
	schema = 2,
	id = "R12",
	name = "Brolly",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { throw = { 1 }, skewer = { 2 }, ["return"] = { 3 }, shelter = { 4 }, ghosts = { 5, 6, 7 } },
	beats = {
		idle = R.idleMotif("HexMark", GREEN, 2.4),
		fire = M.fire("R03_Lance", GOLD, 2.1),
		flight = M.flight("R03_Lance", "ThinStreak", GOLD, GREEN, 1.9, 2.9, 0.25),
		hit = { normal = spear("normal", 1.9, 3), heavy = spear("heavy", 2.55, 4), boss = spear("boss", 3.3, 5) },
		ability = {
			spear("throw", 2.45, 3),
			spear("skewer", 3.2, 4),
			M.pop("return", "SwirlArrow", GREEN, 2.9, "PipFangDrops", GOLD, 4),
			{
				name = "shelter",
				dur_ms = 800,
				layers = {
					em("shelter_dome", "CORE", "Bubble", "low", 35, 720, 6.3, GREEN, "outCubic", "linearOut", {
						count = 1, lifetime = 0.72, att_offset = { 0, 0.65, 0 }, neon = true,
						alpha_keys = { { 0, 1 }, { 0.16, 0.44 }, { 0.76, 0.5 }, { 1, 1 } },
					}),
					em("shelter_canopy", "CORE", "HexMark", "low", 0, 750, 4.8, GREEN, "outCubic", "linearOut", {
						count = 1,
						lifetime = 0.75,
						emit_dir = "Top",
						orient = "VelocityPerpendicular",
						neon = true,
						att_offset = { 0, 2, 0 },
					}),
					em(
						"shelter_drips",
						"SPARKS",
						"PipFangDrops",
						"full",
						180,
						510,
						0.8,
						GOLD,
						"snap",
						"linearOut",
						{
							count = 5,
							lifetime = 0.5,
							spread = 120,
							emit_dir = "Bottom",
							speed = 3,
							neon = true,
							att_offset = {
								0,
								2,
								0,
							},
						}
					),
				},
			},
			M.signal("ghosts_cast", "HexMark", GREEN, 5.1, "PipFangDrops", GOLD, 6),
			spear("ghosts_hit", 3.6, 5),
			{
				name = "ghosts_rain",
				dur_ms = 5000,
				loop = true,
				layers = {
					em("rain_canopy", "RING", "HexMark", "low", 0, 5000, 6, GREEN, "snap", "linearOut", {
						count = 1,
						rate = 2,
						lifetime = 0.65,
						emit_dir = "Top",
						orient = "VelocityPerpendicular",
						speed = 0.01,
						neon = true,
						att_offset = { 0, 3, 0 },
					}),
					em("rain_drops", "SPARKS", "PipFangDrops", "low", 0, 5000, 1.1, GOLD, "linearOut", "linearOut", {
						rate = 11,
						lifetime = 0.75,
						speed_range = { 6, 10 },
						emit_dir = "Bottom",
						spread = 12,
						shape = "Disc",
						shape_style = "Volume",
						neon = true,
						att_offset = { 0, 3, 0 },
					}),
					em(
						"rain_splash",
						"GLOW",
						"Ripple",
						"full",
						0,
						5000,
						4.5,
						GREEN,
						"outCubic",
						"linearOut",
						{
							rate = 2,
							lifetime = 0.5,
							emit_dir = "Top",
							orient = "VelocityPerpendicular",
							speed = 0.01,
							neon = true,
						}
					),
				},
			},
		},
		merge = B.merge("r12", GREEN, HOT, "PipFangDrops"),
		summon = B.summon("r12", GOLD, "HexMark"),
	},
}
