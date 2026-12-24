--!strict
-- R09 Silkflip: two loops of pink silk, folding fans, silk whip, great bow and a tall spiral of silk
-- (props: tools/dice_props/R09.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/R09_Silkflip/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function fans(side: number)
	return keys({
		{ 0, { x = side * 3.4, y = 1.4, roll = side * 0.7, s = 0.72 } },
		{ 0.45, { x = side * 1.2, roll = 0, s = 0.9 }, "in" },
		{ 0.6, { x = side * 1.60 } },
		{ 1, { x = side * 2.10, s = 0.95 } },
	})
end

return PropBuild.die({
	id = "R09",
	name = "Silkflip",
	palette = { cool = "#7B3FA0", hot = "#F3E9FF", mid = "#FF8FD0" },
	moveBeats = { ballet = { 6, 7 }, bind = { 3 }, flip = { 2 }, knot = { 4, 5 }, whip = { 1 } },
	fx = { chip = "SilkBand", star = "Star4" },
	ability = { "whip", "flip", "bind", "knot_wrap", "knot", "ballet_cast", "ballet_hit" },
	beats = {
		idle = { { "loops", "SlkLoops", hover({ y = -0.4, s = 1 }, { laps = 1, bob = 0.25 }) }, seconds = 4 },
		summon = {
			{
				"spiral",
				"SlkSpiral",
				keys(
					{
						{ 0, { y = FLOOR, s = 0.9, sy = 0.1 } },
						{ 0.4, { yaw = 2, sy = 0.8 }, "back" },
						{ 1, { yaw = 4.5, sy = 0.9 }, "line" },
					},
					0.06,
					0.7
				),
			},
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("SlkFanL", "SlkFanR", fans)
			return { l, r, { "bow", "SlkBow", P.pop(3.8, 0.75, { at = 0.42 }) }, seconds = 0.9 }
		end)(),
		flight = { { "whip", "SlkWhip", P.shot(0.75, 4) }, seconds = 0.4, kind = "aim" },
		hit = { { "loops", "SlkLoops", P.pull(-0.2, 0.8, 0.35, { turn = 3 }) }, seconds = 0.4 },
		whip = {
			{
				"whip",
				"SlkWhip",
				keys(
					{
						{ 0, { y = 2.4, z = 2, yaw = 1.2, s = 1 } },
						{ 0.45, { y = 0.6, z = 0, yaw = -0.2, s = 1.3 }, "in" },
						{ 1, { yaw = -1.3, z = -1 } },
					},
					0.08,
					0.62
				),
			},
			{ "loops", "SlkLoops", P.spread(-0.4, 0.2, 0.55, { at = 0.35, turn = 2 }) },
			seconds = 0.4,
		},
		flip = {
			{
				"fan",
				"SlkFanR",
				keys(
					{
						{ 0, { y = 0.6, roll = 1.6, s = 0.7 } },
						{ 0.5, { y = 2.2, roll = -0.4, s = 1.1 } },
						{ 1, { y = 3, roll = -2.4, s = 0.9 } },
					},
					0.1,
					0.65
				),
			},
			seconds = 0.35,
		},
		bind = {
			{
				"loops",
				"SlkLoops",
				keys(
					{
						{ 0, { y = 0.4, s = 1.1 } },
						{ 0.4, { y = -0.3, yaw = 3, s = 0.52 }, "in" },
						{ 1, { yaw = 4, s = 0.5 }, "line" },
					},
					0.08,
					0.8
				),
			},
			{ "bow", "SlkBow", P.pop(0.4, 0.5, { at = 0.4, z = 1.8 }) },
			seconds = 0.55,
		},
		knot_wrap = { { "loops", "SlkLoops", P.pull(-0.4, 1.2, 0.5, { turn = 3 }) }, seconds = 0.35, fx = "pull" },
		knot = {
			{
				"bow",
				"SlkBow",
				keys(
					{
						{ 0, { y = 1, z = 1.8, s = 0.2 } },
						{ 0.3, { s = 0.85 }, "back" },
						{ 0.75, { s = 0.8 } },
						{ 1, { s = 1, y = 1.8 } },
					},
					0.06,
					0.8
				),
			},
			{ "loops", "SlkLoops", P.spread(-0.3, 0.4, 0.6, { turn = 2 }) },
			seconds = 0.85,
		},
		-- Ultimate: silk climbs round the die, then fans cut every enemy in the ring.
		ballet_cast = {
			{
				"spiral",
				"SlkSpiral",
				keys(
					{
						{ 0, { y = FLOOR, s = 1, sy = 0.1 } },
						{ 0.45, { yaw = 3, s = 1.15, sy = 1.05 }, "back" },
						{ 1, { yaw = 6, s = 1.25 }, "line" },
					},
					0.08,
					0.72
				),
			},
			seconds = 0.55,
			fx = "rise",
		},
		ballet_hit = {
			{ "left", "SlkFanL", P.swing(0.6, 0.7, 1) },
			{ "right", "SlkFanR", P.swing(0.6, 0.7, -1, { at = 0.2 }) },
			seconds = 0.35,
		},
	},
})
