--!strict
-- C15 Kindo: clay ball, cube and pyramid that change places, clay shot, clay hammer and a violet splat
-- (props: tools/dice_props/C15.py, mockup: Assets/Models/Dice/_overhaul_v3/W3/C15_Shapeling/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function blob(phase: number)
	return hover({ y = 0.8, s = 0.72 }, { orbit = 3.6, laps = 1, bob = 0.35, beats = 2, phase = phase })
end
local function squash(side: number)
	return keys({
		{ 0, { x = side * 4, y = 2.8, s = 1 } },
		{ 0.45, { x = side * 0.6, sx = 0.7, sy = 1.3 }, "in" },
		{ 0.6, { sx = 1.2, sy = 0.9, x = side * 0.8 } },
		{ 1, { x = side * 1.2, sx = 1, sy = 1, y = 3.4 } },
	})
end
-- One shape shrinks away while the next one pops out of it.
local function shift(at: number, y: number, s: number)
	return keys({
		{ at, { y = y, s = 0.1, yaw = 0 } },
		{ at + 0.14, { s = s, yaw = 1.5 }, "back" },
		{ at + 0.3, { s = s * 0.95, yaw = 2.5 } },
		{ at + 0.4, { s = 0.1, yaw = 3.5 }, "in" },
	}, 0.05, 0.9)
end

return PropBuild.die({
	id = "C15",
	name = "Kindo",
	palette = { cool = "#5E1F3B", hot = "#A8FAE9", mid = "#20CEB1" },
	moveBeats = { gift = { 3 }, hot = { 2 }, imprint = { 5 }, reroll = { 1 }, sevens = { 4 } },
	fx = { chip = "KA_GooSplat", star = "Star4" },
	ability = { "reroll", "hot", "gift", "sevens", "imprint" },
	beats = {
		idle = {
			{ "ball", "ShaBall", blob(0) },
			{ "cube", "ShaCube", blob(1 / 3) },
			{ "pyramid", "ShaPyramid", blob(2 / 3) },
			seconds = 5,
		},
		summon = {
			{ "ball", "ShaBall", shift(0, 3.6, 1.2) },
			{ "cube", "ShaCube", shift(0.28, 3.6, 1.2) },
			{ "splat", "ShaSplat", P.spread(FLOOR, 0.2, 1.05) },
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("ShaBall", "ShaBall", squash)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "blob", "ShaShot", P.shot(0.7, 3) }, seconds = 0.4, kind = "aim" },
		hit = {
			{ "splat", "ShaSplat", P.spread(-0.8, 0.1, 0.42) },
			seconds = 0.4,
			add = { PropBuild.label("roll", 350, nil, "#F0DEC4", "enemy") },
		},
		reroll = {
			{ "cube", "ShaCube", shift(0, 0.8, 1.1) },
			{ "pyramid", "ShaPyramid", shift(0.45, 0.8, 1.1) },
			seconds = 0.42,
			add = { PropBuild.label("roll", 350, nil, "#F0DEC4", "enemy") },
		},
		hot = { { "pyramid", "ShaPyramid", P.rise(1.5, 4, 1.25, { turn = 6 }) }, seconds = 0.55, fx = "rise" },
		gift = {
			{ "cube", "ShaCube", P.rise(1.5, 4, 1.2, { turn = 4 }) },
			{ "ball", "ShaBall", P.pop(5.8, 0.7, { at = 0.35 }) },
			seconds = 0.55,
			fx = "rise",
		},
		-- Ultimate: the clay becomes a hammer and flattens everyone.
		sevens = {
			{
				"hammer",
				"ShaHammer",
				keys({
					{ 0, { x = -1, y = 6.5, roll = 1.1, s = 1 } },
					{ 0.35, { x = 0, y = 0.8, roll = -1.4, s = 1.15 }, "in" },
					{ 0.5, { y = 1.6, roll = -1.2 } },
					{ 1, { y = 2.2, roll = -1 } },
				}, 0.06, 0.6),
			},
			{ "splat", "ShaSplat", P.spread(-1.7, 0.2, 0.95, { at = 0.32 }) },
			seconds = 0.65,
			at = 0.34,
			add = { PropBuild.label("roll", 350, nil, "#F0DEC4", "enemy") },
		},
		imprint = {
			{
				"mirror",
				"MrgMirror",
				keys(
					{
						{ 0, { y = FLOOR, z = 3.2, s = 0.4, sy = 0.2 } },
						{ 0.3, { s = 1.15, sy = 1 }, "back" },
						{ 1, {}, "line" },
					},
					0.08,
					0.8
				),
			},
			{
				"copy",
				"MrgEcho",
				keys(
					{
						{ 0.2, { y = 2.4, z = 2.8, s = 0.2, a = 0.9 } },
						{ 0.65, { y = 0.2, z = 0, s = 1.22 }, "inout" },
						{ 1, { s = 1.32, a = 0.8 }, "line" },
					},
					0.1,
					0.7
				),
			},
			seconds = 1,
			at = 0.6,
		},
	},
})
