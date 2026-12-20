--!strict
-- Hushword: short pressure waves, violet voice accents and warm orange recoil.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#EDE6DC", "#F08A3C", "#2A2326"
local VOICE = { "#E3C5FF", "#9654CD", "#57317A" }
local RECOIL = { HOT, MID, COOL }

local function pressure(id: string, size: number, n: number)
	return M.pop(id, "PipWindArcs", VOICE, size, "ThinStreak", RECOIL, n)
end

local function reverb(id: string, size: number)
	return {
		name = id,
		dur_ms = 470,
		layers = {
			em(id .. "_first", "RING", "Shockwave", "low", 0, 280, size, VOICE, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.28,
				size_start = size * 0.4,
				neon = true,
			}),
			em(id .. "_second", "RING", "Ripple", "full", 120, 280, size * 1.15, RECOIL, "outCubic", "linearOut", {
				count = 1,
				lifetime = 0.28,
				size_start = size * 0.4,
				neon = true,
			}),
		},
	}
end

return {
	schema = 2,
	id = "C17",
	name = "Hushword",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { ring = { 1 }, shout = { 2, 3 }, reverb = { 4 }, heel = { 5 }, bellow = { 6, 7 } },
	beats = {
		idle = M.idle("PipWindArcs", VOICE, 0.95, { texture = "Ripple", radius = 4.8, height = -1.9, spin = 0 }, true),
		fire = M.fire("PipWindArcs", VOICE, 1.5),
		flight = M.flight("PipWindArcs", "ThinStreak", VOICE, RECOIL, 1.4, 2.1, 0.28),
		hit = { normal = M.pop("normal", "Ripple", VOICE, 2.2, "ThinStreak", RECOIL, 2), heavy = M.pop("heavy", "Ripple", VOICE, 2.7, "ThinStreak", RECOIL, 3), boss = M.pop("boss", "Ripple", VOICE, 3.2, "ThinStreak", RECOIL, 4) },
		ability = {
			reverb("ring", 1.8),
			M.signal("shout_cast", "PipWindArcs", VOICE, 3.2, "ThinStreak", RECOIL, 3),
			reverb("shout_target", 2.7),
			reverb("reverb", 3),
			M.pop("heel", "TickRing", VOICE, 2.1, "SpeedChevron", RECOIL, 2),
			M.signal("bellow_cast", "Shockwave", RECOIL, 4.5, "PipWindArcs", VOICE, 4),
			reverb("bellow_target", 3.2),
		},
		merge = B.merge("c17", VOICE, HOT, "ThinStreak"),
		summon = B.summon("c17", RECOIL, "ArcCircle"),
	},
}
