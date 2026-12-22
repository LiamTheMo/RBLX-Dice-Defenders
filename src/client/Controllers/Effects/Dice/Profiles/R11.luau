--!strict
-- Bassline: blue-violet notes and downward pulse rings that compress targets.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local R = require(script.Parent.Parent.W1RaresBuild)
local em = B.em
local HOT, MID, COOL = "#FFFFFF", "#9AA5FF", "#3B2A6E"
local RAMP = { "#E4E8FF", MID, COOL }

local function note(id: string, size: number, n: number)
	local beat = M.pop(id, "Ripple", RAMP, size, "ThinStreak", RAMP, n)
	beat.layers[1].dur_ms = 320
	beat.layers[1].lifetime = 0.32
	beat.layers[1].att_offset = { 0, 1.3, 0 }
	table.insert(
		beat.layers,
		{
			id = id .. "_note",
			role = "BADGE",
			kind = "text",
			tier = "low",
			start_ms = 0,
			dur_ms = 350,
			curves = { size = "backOut", alpha = "linearOut" },
			colors = { HOT, MID },
			size_studs = { 1.3, 0.6, 1.3 },
			count = 0,
			text = "♪",
		}
	)
	return beat
end

local function weight(id: string, size: number)
	return {
		name = id,
		dur_ms = 600,
		layers = {
			em(
				id .. "_chevrons",
				"CORE",
				"KneelChevron",
				"low",
				0,
				480,
				size,
				RAMP,
				"easeIn",
				"linearOut",
				{ count = 1, lifetime = 0.48, neon = true, emit_dir = "Bottom", speed = 6, att_offset = { 0, 2.85, 0 } }
			),
			em(
				id .. "_ring",
				"RING",
				"RingThick",
				"low",
				100,
				500,
				size * 1.1,
				RAMP,
				"outCubic",
				"linearOut",
				{ count = 1, lifetime = 0.5, emit_dir = "Top", orient = "VelocityPerpendicular", neon = true }
			),
		},
	}
end

return {
	schema = 2,
	id = "R11",
	name = "Bassline",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { heavy = { 1, 2 }, well = { 3 }, weight = { 4 }, crescendo = { 5 }, finale = { 6, 7 } },
	beats = {
		idle = R.idleMotif("RecitalNote", RAMP, 2.1),
		fire = M.fire("Ripple", RAMP, 2),
		flight = M.flight("RecitalNote", "ThinStreak", RAMP, RAMP, 1.9, 2.3, 0.29),
		hit = { normal = note("normal", 1.9, 3), heavy = note("heavy", 2.5, 4), boss = note("boss", 3.1, 5) },
		ability = {
			weight("heavy_drop", 4.4),
			note("heavy_target", 2.8, 4),
			{
				name = "well",
				dur_ms = 4000,
				loop = true,
				layers = {
					em(
						"well_ring",
						"RING",
						"RingDash",
						"low",
						0,
						4000,
						6.0,
						RAMP,
						"snap",
						"linearOut",
						{
							count = 1,
							rate = 2,
							lifetime = 0.55,
							speed = 0.01,
							emit_dir = "Top",
							orient = "VelocityPerpendicular",
							neon = true,
						}
					),
					em(
						"well_pull",
						"CORE",
						"KneelChevron",
						"full",
						0,
						4000,
						3.8,
						RAMP,
						"easeIn",
						"linearOut",
						{ count = 1, rate = 2, lifetime = 0.5, emit_dir = "Bottom", speed = 1.4, neon = true, att_offset = {
							0,
							2,
							0,
						} }
					),
					em(
						"well_haze",
						"GLOW",
						"SoftGlow",
						"low",
						0,
						4000,
						4.8,
						RAMP,
						"snap",
						"linearOut",
						{ rate = 1, lifetime = 1, neon = true, alpha_keys = { { 0, 0.7 }, { 1, 1 } } }
					),
				},
			},
			weight("weight", 2.7),
			note("crescendo", 2.9, 4),
			M.signal("finale_cast", "Ripple", RAMP, 5.2, "RecitalNote", RAMP, 6),
			note("finale_target", 3.6, 4),
		},
		merge = B.merge("r11", RAMP, HOT, "RecitalNote"),
		summon = B.summon("r11", RAMP, "RecitalNote"),
	},
}
