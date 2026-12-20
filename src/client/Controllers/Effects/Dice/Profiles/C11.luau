--!strict
-- Hustle: yellow lightning and speed chevrons edged with hot pink.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local HOT, MID, COOL = "#FFD23F", "#FF4FA3", "#1B1F3B"
local GOLD = { "#FFF2AB", HOT, "#E59A26" }
local PINK = { "#FFB6D9", MID, COOL }

local function speed(id: string, size: number, n: number)
	return M.pop(id, "StarBurst", GOLD, size, "ThinStreak", PINK, n)
end

return {
	schema = 2,
	id = "C11",
	name = "Hustle",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { surge = { 1 }, dash = { 2 }, relay = { 3 }, scramble = { 4 }, lap = { 5, 6 } },
	beats = {
		idle = M.idle("SpeedChevron", GOLD, 1.0, { texture = "C11_DashRing", radius = 4.9, height = -1.9, spin = 84 }, true),
		fire = M.fire("Bolt", GOLD, 1.5),
		flight = M.flight("Bolt", "L01_SpeedBundle2", GOLD, PINK, 1.4, 2.1, 0.28),
		hit = { normal = speed("normal", 1.5, 2), heavy = speed("heavy", 2, 3), boss = speed("boss", 2.5, 4) },
		ability = {
			M.pop("surge", "Bolt", GOLD, 2.1, "ThinStreak", PINK, 1),
			speed("dash", 2.3, 3),
			M.signal("relay", "RingDash", GOLD, 3.2, "SpeedChevron", PINK, 3),
			M.signal("scramble", "C11_DashRing", PINK, 3.7, "SpeedChevron", GOLD, 4),
			M.signal("lap_cast", "PipChevrons", GOLD, 4.1, "SpeedChevron", PINK, 4),
			speed("lap_hit", 2.8, 4),
		},
		merge = B.merge("c11", GOLD, HOT, "SpeedChevron"),
		summon = B.summon("c11", PINK, "SpeedChevron"),
	},
}
