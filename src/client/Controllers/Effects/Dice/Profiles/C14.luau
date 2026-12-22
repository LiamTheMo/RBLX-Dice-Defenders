--!strict
-- Lucky Cat: pale jade shell, amber blessing coins and heavy shove impacts.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#C8D8D8", "#EDB949", "#163940"
local GOLD = { "#FFF0AE", MID, "#B0782E" }
local JADE = { HOT, "#55A7A2", COOL }

local function shove(id: string, size: number, n: number)
	return M.pop(id, "Shockwave", JADE, size, "Sparkle4", GOLD, n)
end

local function payout(id: string, size: number, n: number)
	local beat = M.signal(id, "CoinRing", GOLD, size, "C09_CoinEmblem", GOLD, n)
	local coins = beat.layers[2]
	coins.att_offset = { 0, 1.9, 0 }
	coins.speed_range = { 6, 10 }
	coins.accel = { 0, -32, 0 }
	coins.spread = 55
	coins.rot_speed = { -240, 240 }
	if id == "jackpot" then
		table.insert(beat.layers, em("jackpot_star", "FLASH", "PipCoinStar", "low", 60, 450, 2.25, GOLD, "outCubic", "linearOut", {
			count = 1, lifetime = 0.45, size_start = 0.8, att_offset = { 0, 2.4, 0 }, neon = true,
		}))
	end
	return beat
end

return {
	schema = 2,
	id = "C14",
	name = "Lucky Cat",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { lucky = { 1 }, punt = { 2 }, bounty = { 3 }, giant = { 4 }, jackpot = { 5 } },
	beats = {
		idle = M.idle("Sparkle4", GOLD, 1.1, nil, true),
		fire = M.fire("R02_Starburst", GOLD, 1.55),
		flight = M.flight("C09_CoinEmblem", "StreakClean", GOLD, JADE, 1.4, 2.2, 0.28),
		hit = { normal = M.pop("normal", "R02_Starburst", GOLD, 1.8, "C09_CoinEmblem", GOLD, 2), heavy = M.pop("heavy", "R02_Starburst", GOLD, 2.3, "C09_CoinEmblem", GOLD, 3), boss = M.pop("boss", "R02_Starburst", GOLD, 2.8, "C09_CoinEmblem", GOLD, 4) },
		ability = {
			payout("lucky", 2.8, 3),
			shove("punt", 3.1, 5),
			payout("bounty", 3.1, 4),
			{
				name = "giant",
				dur_ms = 550,
				layers = {
					em("giant_gold", "RING", "CoinRing", "low", 0, 450, 4.2, GOLD, "outCubic", "linearOut", {
						count = 1,
						lifetime = 0.45,
						speed = 0.01,
						emit_dir = "Top",
						orient = "VelocityPerpendicular",
						neon = true,
					}),
					em("giant_tickets", "FLASH", "ScrollRibbon", "low", 60, 460, 1.8, GOLD, "outCubic", "linearOut", {
						count = 2, lifetime = 0.46, speed = 3, emit_dir = "Top", spread = 65, att_offset = { 0, 2.2, 0 },
						rot = { -24, 24 }, neon = true,
					}),
					em("giant_stars", "SPARKS", "Star4", "full", 100, 350, 0.8, GOLD, "snap", "linearOut", {
						count = 5,
						lifetime = 0.35,
						speed_range = { 3, 5 },
						spread = 120,
						emit_dir = "Top",
						neon = true,
					}),
				},
			},
			payout("jackpot", 4, 5),
		},
		merge = B.merge("c14", JADE, MID, "C09_CoinEmblem", "CoinRing"),
		summon = B.summon("c14", GOLD, "C09_CoinEmblem", "PipCoinStar"),
	},
}
