--!strict
-- C17 Hushword: violet sound arcs over the die, meeting sound waves, sound rings, wave cone and a ringed field
-- (props: tools/dice_props/C17.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/C17_Hushword/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function waves(side: number)
	return keys({
		{ 0, { x = side * 3.4, y = 0.6, s = 0.6 } },
		{ 0.45, { x = side * 1.5, s = 1.15 }, "in" },
		{ 0.6, { x = side * 1.8 } },
		{ 1, { x = side * 2.6, s = 1.3 } },
	})
end

return PropBuild.die({
	id = "C17",
	name = "Hushword",
	palette = { cool = "#2A2326", hot = "#EDE6DC", mid = "#F08A3C" },
	moveBeats = { bellow = { 6, 7 }, heel = { 5 }, reverb = { 4 }, ring = { 1 }, shout = { 2, 3 } },
	fx = { chip = "W2Facet", star = "Star4" },
	ability = { "ring", "shout_cast", "shout_target", "reverb", "heel", "bellow_cast", "bellow_target" },
	beats = {
		idle = { { "arcs", "HswArcs", hover({ y = 3, s = 0.85 }, { turn = 0.4, bob = 0.2, beats = 3 }) }, seconds = 4 },
		summon = {
			{
				"arcs",
				"HswArcs",
				keys(
					{ { 0, { y = 2.2, s = 0.3 } }, { 0.35, { y = 2.8, s = 1.5 }, "back" }, { 1, { s = 1.1 } } },
					0.06,
					0.75
				),
			},
			{ "field", "HswField", P.spread(FLOOR, 0.2, 0.95, { turn = 0.4 }) },
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("HswSideL", "HswSideR", waves)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "rings", "HswShot", P.shot(0.62, 0) }, seconds = 0.4, kind = "aim" },
		hit = {
			{
				"rings",
				"HswShot",
				keys({
					{ 0, { y = 1.6, z = 2.4, lean = -0.6, s = 0.5 } },
					{ 0.5, { y = 0.8, z = 1, s = 0.95 } },
					{ 1, { s = 1.2, z = 0.6 }, "line" },
				}, 0.08, 0.5),
			},
			seconds = 0.4,
		},
		ring = { { "field", "HswField", P.spread(-1.8, 0.2, 0.75, { turn = 0.6 }) }, seconds = 0.47 },
		shout_cast = {
			{
				"arcs",
				"HswArcs",
				keys(
					{ { 0, { y = 2.4, s = 0.4 } }, { 0.4, { y = 2.8, s = 1.6 }, "back" }, { 1, { y = 3.8, s = 1.8 } } },
					0.08,
					0.65
				),
			},
			seconds = 0.55,
		},
		shout_target = {
			{
				"cone",
				"HswCone",
				keys({
					{ 0, { y = 4, z = 3, lean = -0.8, s = 0.4 } },
					{ 0.45, { s = 0.95 }, "back" },
					{ 1, { s = 1.05, y = 3.4, z = 2.4 }, "line" },
				}, 0.08, 0.6),
			},
			seconds = 0.47,
		},
		reverb = {
			{
				"left",
				"HswSideL",
				keys({
					{ 0, { x = 3, y = 0.4, s = 0.4 } },
					{ 0.45, { x = 1.4, s = 0.75 }, "in" },
					{ 1, { x = 2.4, s = 0.85 } },
				}, 0.08, 0.6),
			},
			{
				"right",
				"HswSideR",
				keys({
					{ 0, { x = -3, y = 0.4, s = 0.4 } },
					{ 0.45, { x = -1.4, s = 0.75 }, "in" },
					{ 1, { x = -2.4, s = 0.85 } },
				}, 0.08, 0.6),
			},
			seconds = 0.47,
		},
		heel = { { "field", "HswField", P.pull(-1.8, 1, 0.45, { turn = -1.5 }) }, seconds = 0.55, fx = "fall" },
		-- Ultimate: the bellow rings out round the die and closes over everyone.
		bellow_cast = {
			{
				"field",
				"HswField",
				keys({
					{ 0, { y = FLOOR, s = 0.3 } },
					{ 0.5, { s = 1.35, sy = 1.4, yaw = 0.8 }, "back" },
					{ 1, { s = 1.6, yaw = 1.4 } },
				}, 0.08, 0.7),
			},
			{ "arcs", "HswArcs", P.pop(2.8, 1.6) },
			seconds = 0.55,
		},
		bellow_target = {
			{ "field", "HswField", P.spread(-1.8, 0.3, 0.9, { turn = 0.8 }) },
			{
				"cone",
				"HswCone",
				keys(
					{ { 0, { y = 5, lean = -math.pi / 2, s = 0.5 } }, { 0.45, { s = 1 }, "back" }, { 1, { y = 4.6 } } },
					0.08,
					0.6
				),
			},
			seconds = 0.47,
		},
	},
})
