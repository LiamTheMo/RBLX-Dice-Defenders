--!strict
-- Shapeling: teal amorphous clumps, violet geometric rolls and a brighter payout.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#A8FAE9", "#20CEB1", "#5E1F3B"
local TEAL = { HOT, MID, "#097D76" }
local VIOLET = { "#DBB9FF", "#9564E8", COOL }

local function flight()
	local beat = M.flight("Bubble", "ThinStreak", TEAL, VIOLET, 1.4, 1.9, 0.28)
	table.insert(
		beat.layers,
		em("flight_blob_core", "CORE", "HardGlow", "full", 0, 400, 0.95, TEAL, "snap", "linearOut", {
			count = 1,
			lifetime = 0.4,
			locked_to_part = true,
			neon = true,
			alpha_keys = { { 0, 0.1 }, { 0.7, 0.18 }, { 1, 0.35 } },
		})
	)
	return beat
end

local function shapePop(id: string, size: number, n: number)
	local beat = M.pop(id, "KA_GooSplat", TEAL, size, "E02_MirrorDiamond2", VIOLET, n)
	-- DiceWiring supplies the server's roll bucket as ctx.badgeText on each hit.
	table.insert(beat.layers, {
		id = id .. "_roll",
		role = "BADGE",
		kind = "text",
		tier = "low",
		start_ms = 0,
		dur_ms = 350,
		curves = { size = "backOut", alpha = "linearOut" },
		colors = { "#F0DEC4", "#9564E8" },
		size_studs = { 1.4, 0.7, 1.4 },
		count = 0,
		anchor = "enemy",
	})
	return beat
end

local function merge()
	local beat = B.merge("c15", TEAL, HOT, "E02_MirrorDiamond2", "Spiral")
	local violet = table.clone(beat.layers[1])
	violet.id, violet.colors, violet.tier = "c15_merge_violet", VIOLET, "full"
	violet.start_ms, violet.rot_speed = 45, { -225, -225 }
	violet.att_offset = { 0.65, -1.85, 0 }
	beat.layers[1].att_offset = { -0.65, -1.85, 0 }
	beat.layers[2].colors = VIOLET
	table.insert(beat.layers, violet)
	return beat
end

return {
	schema = 2,
	id = "C15",
	name = "Shapeling",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { reroll = { 1 }, hot = { 2 }, gift = { 3 }, sevens = { 4 }, imprint = { 5 } },
	beats = {
		idle = M.idle("E02_MirrorDiamond2", VIOLET, 1.0, { texture = "OrbitDiamonds", radius = 4.1, height = 1.0, spin = 35, colors = TEAL }, true),
		fire = M.fire("KA_GooSplat", TEAL, 1.45),
		flight = flight(),
		hit = {
			normal = shapePop("normal", 1.5, 2),
			heavy = shapePop("heavy", 2.1, 3),
			boss = shapePop("boss", 2.6, 4),
		},
		ability = {
			{
				name = "reroll",
				dur_ms = 420,
				layers = {
					em("reroll_blob", "CORE", "Bubble", "low", 0, 190, 1.7, TEAL, "outCubic", "linearOut", {
						count = 1,
						lifetime = 0.19,
						neon = true,
					}),
					em(
						"reroll_shape",
						"FLASH",
						"E02_MirrorDiamond2",
						"low",
						150,
						230,
						2.3,
						VIOLET,
						"outCubic",
						"linearOut",
						{
							count = 1,
							lifetime = 0.23,
							neon = true,
						}
					),
				},
			},
			M.signal("hot", "Spiral", VIOLET, 3.3, "Star4", TEAL, 4),
			M.signal("gift", "OrbitDiamonds", TEAL, 3.5, "E02_MirrorDiamond2", VIOLET, 4),
			{
				name = "sevens",
				dur_ms = 650,
				layers = {
					em(
						"sevens_rolls",
						"SPARKS",
						"E02_MirrorDiamond2",
						"low",
						0,
						550,
						0.95,
						VIOLET,
						"snap",
						"linearOut",
						{
							count = 1,
							rate = 12,
							lifetime = 0.2,
							speed_range = { 2, 6 },
							spread = 170,
							rot_speed = { -180, 180 },
							neon = true,
						}
					),
					em("sevens_burst", "FLASH", "KA_GooSplat", "full", 230, 350, 3.1, TEAL, "outCubic", "linearOut", {
						count = 1,
						lifetime = 0.35,
						neon = true,
					}),
				},
			},
			M.signal("imprint", "OrbitDiamonds", VIOLET, 4.3, "Bubble", TEAL, 4),
		},
		merge = merge(),
		summon = B.summon("c15", VIOLET, "Star4", "E02_MirrorDiamond2"),
	},
}
