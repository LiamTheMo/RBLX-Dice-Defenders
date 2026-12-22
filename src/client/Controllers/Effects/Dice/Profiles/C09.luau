--!strict
-- Corvid: lavender scouting reticle, dark feather projectile and alert flares.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local em = B.em
local HOT, MID, COOL = "#E9DCFF", "#8F7FD0", "#1E1E2B"
local RAMP, INK = { HOT, MID, COOL }, { MID, COOL, COOL }

local function dive(id: string, size: number, n: number)
	local beat = M.pop(id, "PipFeathers", RAMP, size, "Leaf", INK, n)
	if id == "flock_dive" or id == "peck" then
		table.insert(beat.layers, em(id .. "_swoop", "TRAIL", "E11_Arc", "low", 0, 250, size * 1.25, RAMP, "easeIn", "linearOut", {
			count = 1, lifetime = 0.25, att_offset = { 0, 2.6, 0 },
			emit_dir = "Bottom", speed = 10, rot = { -42, -42 }, rot_speed = { 250, 250 }, neon = true,
		}))
	end
	return beat
end

local function warn()
	local beat = M.signal("warn", "TickRing", { "#FFF0A6", "#E6B944", MID }, 4.8, "SpeedChevron", RAMP, 4)
	table.insert(beat.layers, {
		id = "warn_call", role = "BADGE", kind = "text", tier = "low", start_ms = 0, dur_ms = 550,
		curves = { size = "backOut", alpha = "linearOut" }, colors = { "#FFF0A6", "#E6B944" },
		size_studs = { 1.2, 1.6, 1.2 }, count = 0, text = "!", anchor = "die",
	})
	return beat
end

return {
	schema = 2,
	id = "C09",
	name = "Corvid",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { mark = { 1 }, peck = { 2 }, caw = { 3 }, warn = { 4 }, flock = { 5, 6 } },
	beats = {
		idle = M.idle("Leaf", RAMP, 1.15, { texture = "W1WindRing", radius = 4.85, height = -1.9, spin = 35 }, true),
		fire = M.fire("PipFeathers", RAMP, 1.5),
		flight = M.flight("Leaf", "ThinStreak", { HOT, MID, MID }, RAMP, 1.45, 2.5, 0.22),
		hit = { normal = dive("normal", 1.5, 2), heavy = dive("heavy", 2, 3), boss = dive("boss", 2.5, 4) },
		ability = {
			{
				name = "mark",
				dur_ms = 600,
				layers = {
					em("mark_reticle", "RING", "C05_Reticle", "low", 0, 600, 2.6, RAMP, "easeIn", "linearOut", {
						count = 1,
						lifetime = 0.6,
						size_start = 3.4,
						neon = true,
					}),
					em("mark_feather", "SPARKS", "Leaf", "full", 80, 350, 0.75, INK, "snap", "linearOut", {
						count = 3,
						lifetime = 0.35,
						speed = 2,
						spread = 90,
						emit_dir = "Top",
						neon = false,
					}),
				},
			},
			dive("peck", 2.1, 3),
			M.signal("caw", "Ripple", RAMP, 3.6, "PipFeathers", RAMP, 3),
			warn(),
			M.signal("flock_cast", "PipWindArcs", RAMP, 4.3, "PipFeathers", RAMP, 4),
			dive("flock_dive", 2.7, 5),
		},
		merge = B.merge("c09", RAMP, HOT, "Leaf", "C05_Reticle"),
		summon = B.summon("c09", RAMP, "Leaf", "PipFeathers"),
	},
}
