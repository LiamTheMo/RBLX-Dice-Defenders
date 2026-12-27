--!strict
-- E10 Magumo: ink pool with a guard of fangs, shadow claws, closing jaws, tongue coil, claw cuts, violet lightning wings and a flood of fangs
-- (props: tools/dice_props/E10.py, mockup: Assets/Models/Dice/_overhaul_v3/W4/E10_Shadowpack/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

return PropBuild.die({
	id = "E10",
	name = "Magumo",
	palette = { cool = "#39216B", hot = "#D8D2F0", mid = "#8455D5" },
	muzzleOffset = { 0, 2.12, 0 },
	moveBeats = { bite = { 1 }, flood = { 5, 6 }, nue = { 4 }, pounce = { 3 }, toad = { 2 } },
	fx = { chip = "W2ShardA", star = "Star4" },
	ability = { "bite", "toad", "pounce", "nue", "flood", "flood_howl" },
	beats = {
		idle = {
			{ "guard", "ShdGuard", hover({ y = FLOOR, s = 1 }, { turn = 0.35 }) },
			{ "paw", "ShdPaw", hover({ y = FLOOR + 0.2, z = 4.6, yaw = math.pi, s = 0.5 }, { bob = 0.06 }) },
			seconds = 7,
		},
		summon = { { "claws", "ShdClaws", P.rise(-5, FLOOR, 1.05, { turn = 0.5 }) }, seconds = 1, fx = "rise" },
		-- Upper and lower jaw close round the die.
		merge = {
			{
				"upper",
				"ShdRowU",
				keys({
					{ 0, { y = 6, s = 1.2 } },
					{ 0.42, { y = 1.9, s = 1.1 }, "in" },
					{ 0.55, { y = 2.3 } },
					{ 1, { y = 3.4 } },
				}),
			},
			{
				"lower",
				"ShdRowL",
				keys({
					{ 0, { y = -4.5, s = 1.2 } },
					{ 0.42, { y = -1.6, s = 1.1 }, "in" },
					{ 0.55, { y = -1.8 } },
					{ 1, { y = -2.4 } },
				}),
			},
			seconds = 0.9,
		},
		flight = { { "jaws", "ShdJaws", P.shot(0.6, 0) }, seconds = 0.4, kind = "aim" },
		hit = { { "cuts", "ShdCuts", P.swing(0.4, 0.55, 1) }, seconds = 0.4 },
		bite = {
			{
				"jaws",
				"ShdJaws",
				keys({
					{ 0, { y = 1, z = 1, s = 0.8 } },
					{ 0.5, { y = 1.2, z = -2.5, s = 1.25 }, "in" },
					{ 1, { z = -3, s = 1.3 } },
				}, 0.12, 0.6),
			},
			seconds = 0.395,
		},
		toad = {
			{
				"tongue",
				"ShdTongue",
				keys({
					{ 0, { y = -2, s = 1.6, sy = 0.2 } },
					{ 0.3, { yaw = -3, s = 1, sy = 1.05 }, "back" },
					{ 0.85, { yaw = -5, sy = 1 }, "line" },
					{ 1, { s = 1.2 } },
				}, 0.08, 0.85),
				{ anchor = "enemy" },
			},
			seconds = 0.8,
			at = 0.25,
		},
		pounce = {
			{
				"wolf",
				"MrgWolf",
				keys(
					{
						{ 0, { y = -4, lean = 0.4, s = 0.5 } },
						{ 0.3, { y = 0, s = 0.74 }, "back" },
						{ 0.5, { z = -0.8, lean = 0.1 }, "in" },
						{ 0.65, { z = 0, lean = 0.35 } },
						{ 1, { y = -3.6 }, "in" },
					},
					0.06,
					0.8
				),
				GROUND,
			},
			{ "cuts", "ShdCuts", P.swing(0.5, 0.9, 1, { at = 0.4 }) },
			seconds = 0.8,
			at = 0.48,
		},
		nue = {
			{
				"wings",
				"ShdWings",
				keys({
					{ 0, { y = 3.4, s = 0.4 } },
					{ 0.25, { y = 2.4, s = 1.15 }, "back" },
					{ 0.4, { s = 1 } },
					{ 1, { y = 3.2, s = 1.1 }, "line" },
				}, 0.06, 0.6),
			},
			{ "claws", "ShdClaws", P.rise(-4, FLOOR, 0.6, { at = 0.15 }) },
			seconds = 0.74,
		},
		-- Ultimate: the ink floods the lane, teeth stand in it.
		flood = {
			{
				"flood",
				"ShdFlood",
				keys({
					{ 0, { y = 0, s = 0.2, sy = 0.1 } },
					{ 0.08, { yaw = 0.2, s = 1.2, sy = 1.1 }, "back" },
					{ 0.5, { yaw = 0.45, sy = 0.9 }, "line" },
					{ 0.9, { yaw = 0.7, sy = 1.1 }, "line" },
					{ 1, { s = 0.6, sy = 0.1 } },
				}, 0.02, 0.94),
				GROUND,
			},
			seconds = 4,
			at = 0.05,
			fx = "rise",
		},
		flood_howl = {
			{
				"upper",
				"ShdRowU",
				keys({ { 0, { y = 9, s = 1.5 } }, { 0.35, { y = 3.6, s = 1.7 }, "in" }, { 1, { y = 5 } } }, 0.08, 0.7),
			},
			{
				"lower",
				"ShdRowL",
				keys(
					{ { 0, { y = -6, s = 1.5 } }, { 0.35, { y = -1.9, s = 1.7 }, "in" }, { 1, { y = -2.6 } } },
					0.08,
					0.7
				),
			},
			seconds = 0.82,
		},
	},
})
