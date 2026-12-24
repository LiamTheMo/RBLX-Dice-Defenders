--!strict
-- C02 Flurry: three darts circling the die, crossed darts, darts stuck in the target and a dart storm
-- (props: tools/dice_props/C02.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/C02_Flurry/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function cross(side: number)
	return keys(
		{
			{ 0, { x = side * 5, y = 2.6, z = -2.2, yaw = side * math.pi / 2, s = 1 } },
			{ 0.45, { x = side * -0.6, s = 1.15 }, "in" },
			{ 0.6, { x = side * -0.3 } },
			{ 1, { x = side * -1.4 } },
		},
		0.1,
		0.65
	)
end

return PropBuild.die({
	id = "C02",
	name = "Flurry",
	palette = { cool = "#6A5396", hot = "#F1EBFA", mid = "#A593CC" },
	moveBeats = { echo = { 1 }, flurry = { 4, 5, 6 }, rush = { 2, 3 } },
	fx = { chip = "Star4", star = "Star4" },
	ability = { "echo", "rush", "rush_hold", "flurry", "flurry_blur", "flurry_fin" },
	beats = {
		idle = { { "ring", "FluRing", hover({ y = 0.4, s = 1 }, { laps = -1, bob = 0.2, beats = 2 }) }, seconds = 4 },
		summon = {
			{
				"ring",
				"FluRing",
				keys(
					{
						{ 0, { y = 3, s = 0.2, yaw = 0 } },
						{ 0.4, { y = 0.4, s = 1.25, yaw = -5 }, "back" },
						{ 1, { s = 1, yaw = -9 } },
					},
					0.06,
					0.75
				),
			},
			{ "darts", "FluStuck", P.slam(FLOOR, 1, 6, { z = -3 }) },
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("FluDart", "FluDart", cross)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "dart", "FluDart", P.shot(0.75, 6), { ribbon = { 0.5, 0.16 } } }, seconds = 0.15, kind = "aim" },
		hit = { { "darts", "FluStuck", P.slam(-0.9, 0.55, 2.2) }, seconds = 0.36 },
		echo = { { "darts", "FluStuck", P.slam(-1, 0.85, 4) }, seconds = 0.42 },
		rush = {
			{
				"ring",
				"FluRing",
				keys(
					{
						{ 0, { y = 0.3, s = 0.6, yaw = 0 } },
						{ 0.5, { s = 1.2, yaw = -4 }, "back" },
						{ 1, { s = 1.3, yaw = -7 }, "line" },
					},
					0.1,
					0.7
				),
			},
			seconds = 0.45,
		},
		rush_hold = { { "ring", "FluRing", hover({ y = 0.3, s = 1.1 }, { laps = -2 }) }, loop = true, seconds = 1.5 },
		flurry = {
			{
				"volley",
				"FluVolley",
				keys(
					{
						{ 0, { y = 4.5, z = 4, lean = -0.7, s = 0.7 } },
						{ 0.6, { y = 0.3, z = -0.3, s = 0.85 }, "in" },
						{ 1, { y = -0.8, z = -1.4 } },
					},
					0.1,
					0.6
				),
			},
			seconds = 0.4,
			at = 0.4,
		},
		flurry_blur = {
			{
				"one",
				"FluVolley",
				keys({ { 0, { y = 1.5, z = 3, s = 0.9 } }, { 1, { z = -5, s = 1.2 }, "line" } }, 0.15, 0.6),
			},
			{ "ring", "FluRing", P.spread(0.3, 0.9, 1.4, { turn = -5 }) },
			seconds = 0.4,
		},
		flurry_fin = { { "darts", "FluStuck", P.slam(-1.1, 1.15, 5) }, seconds = 0.35 },
	},
})
