--!strict
-- Hushword: short pressure waves, violet voice accents and warm orange recoil.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#EDE6DC", "#F08A3C", "#2A2326"
local VOICE = { "#E3C5FF", "#9654CD", "#57317A" }
local RECOIL = { HOT, MID, COOL }

local function heel()
	local beat = M.pop("heel", "TickRing", VOICE, 2.1, "SpeedChevron", RECOIL, 2)
	beat.dur_ms = 550
	local lower = beat.layers[1]
	lower.emit_dir, lower.orient, lower.speed = "Top", "VelocityPerpendicular", 0.01
	lower.att_offset = { 0, -0.45, 0 }
	lower.dur_ms, lower.lifetime, lower.size_start = 470, 0.47, 3.8
	lower.rot_speed = { 135, 135 }
	local upper = table.clone(lower)
	upper.id, upper.start_ms = "heel_cage", 65
	upper.att_offset, upper.rot_speed = { 0, 0.75, 0 }, { -135, -135 }
	table.insert(beat.layers, upper)
	return beat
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
			heel(),
			M.signal("bellow_cast", "WarChantRing", RECOIL, 5.1, "PipWindArcs", VOICE, 4),
			reverb("bellow_target", 3.2),
		},
		merge = B.merge("c17", VOICE, HOT, "ThinStreak", "TickRing"),
		summon = B.summon("c17", RECOIL, "ArcCircle", "PipWindArcs"),
	},
}
