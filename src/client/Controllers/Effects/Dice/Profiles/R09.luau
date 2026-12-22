--!strict
-- Silkflip: pink silk strips and purple crossing ribbons. Links follow the actual victims.
local B = require(script.Parent.Parent.W1CommonsBuild)
local M = require(script.Parent.Parent.CommonsMotifBuild)
local R = require(script.Parent.Parent.W1RaresBuild)
local em = B.em
local HOT, MID, COOL = "#F3E9FF", "#FF8FD0", "#7B3FA0"
local RAMP = { HOT, MID, COOL }
local SILK = { "#FFBBE5", MID, "#BE529D" }

local function ribbons(id: string, size: number, count: number)
	local beat = M.pop(id, "CK_Crescent", SILK, size, "WingRibbon", RAMP, count)
	beat.layers[1].dur_ms = 320
	beat.layers[1].lifetime = 0.32
	beat.layers[1].att_offset = { 0, 1.3, 0 }
	table.insert(
		beat.layers,
		em(id .. "_curl", "RING", "E11_Arc", "low", 60, 260, size * 0.75, RAMP, "outCubic", "linearOut", {
			count = 1,
			lifetime = 0.26,
			neon = true,
			rot = { -35, -35 },
			rot_speed = { 220, 220 },
		})
	)
	return beat
end

local function link(id: string, width: number, duration: number)
	return {
		id = id,
		role = "TRAIL",
		kind = "beam",
		tier = "low",
		start_ms = 0,
		dur_ms = duration,
		curves = { size = "linearOut", alpha = "linearOut" },
		colors = SILK,
		size_studs = { width, 1, 1 },
		count = 0,
	}
end

local function bind()
	local beat = M.signal("bind", "RingThick", RAMP, 3.2, "WingRibbon", SILK, 4)
	beat.layers[1].tier = "full"
	for side = -1, 1, 2 do
		local angle = 24 * side
		table.insert(beat.layers, em(if side < 0 then "bind_left" else "bind_right", "RING", "WingRibbon", "low",
			if side < 0 then 0 else 65, 475, 3.6, SILK, "easeIn", "linearOut", {
				count = 1, lifetime = 0.475, size_start = 4.8, rot = { angle, angle },
				att_offset = { 0, 0.45 * side, 0 }, neon = true,
			}))
	end
	return beat
end

return {
	schema = 2,
	id = "R09",
	name = "Silkflip",
	palette = { hot = HOT, mid = MID, cool = COOL },
	moveBeats = { whip = { 1 }, flip = { 2 }, bind = { 3 }, knot = { 4, 5 }, ballet = { 6, 7 } },
	beats = {
		idle = R.idleMotif("WingRibbon", SILK, 2.3),
		fire = M.fire("E11_Arc", SILK, 2.0),
		flight = M.flight("WingRibbon", "ThinStreak", SILK, RAMP, 1.9, 2.9, 0.46),
		hit = { normal = ribbons("normal", 2, 3), heavy = ribbons("heavy", 2.8, 4), boss = ribbons("boss", 3.3, 5) },
		ability = {
			{
				name = "whip",
				dur_ms = 400,
				layers = {
					link("whip_thread", 0.24, 260),
					em(
						"whip_snap",
						"FLASH",
						"CK_Crescent",
						"low",
						60,
						230,
						2.8,
						SILK,
						"outCubic",
						"linearOut",
						{ count = 1, lifetime = 0.23, neon = true }
					),
				},
			},
			ribbons("flip", 3.5, 5),
			bind(),
			ribbons("knot_wrap", 3.4, 4),
			{
				name = "knot",
				dur_ms = 850,
				layers = {
					link("knot_thread", 0.24, 800),
					em(
						"knot_loop",
						"RING",
						"Spiral",
						"low",
						0,
						650,
						2.5,
						RAMP,
						"easeIn",
						"linearOut",
						{ count = 1, lifetime = 0.65, neon = true }
					),
				},
			},
			M.signal("ballet_cast", "Spiral", SILK, 5.1, "WingRibbon", RAMP, 6),
			ribbons("ballet_hit", 3.9, 5),
		},
		merge = B.merge("r09", RAMP, HOT, "WingRibbon"),
		summon = B.summon("r09", SILK, "Sparkle4"),
	},
}
