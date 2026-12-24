--!strict
-- C19 Mender: healing plus and clock ring, half clocks, plus shot, a clock that runs backwards and healing circles
-- (props: tools/dice_props/C19.py, mockup: Assets/Models/Dice/_overhaul_v3/W4/C19_Mender/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function half(side: number)
	return keys({
		{ 0, { x = side * 3.2, y = 0.4, roll = side * 0.4, s = 0.96 } },
		{ 0.45, { x = side * 0.05, roll = 0, s = 1.2 }, "in" },
		{ 0.6, { x = side * 0.45 } },
		{ 1, { x = side * 0.95, s = 1.26 } },
	})
end

return PropBuild.die({
	id = "C19",
	name = "Mender",
	palette = { cool = "#2E5A46", hot = "#F4FFF8", mid = "#6FD6A0" },
	moveBeats = { mend = { 3 }, patch = { 1 }, reversal = { 4 }, reverse = { 2 }, stitch = { 5 } },
	fx = { chip = "Sparkle4", star = "Star4" },
	ability = { "patch", "reverse", "mend", "reversal", "stitch" },
	beats = {
		idle = {
			{ "plus", "MndPlus", hover({ y = 3.8, s = 0.62 }, { turn = 0.6, bob = 0.2, beats = 2 }) },
			{ "clock", "MndClock", hover({ y = FLOOR + 0.2, lean = math.pi / 2, s = 1.55 }, { spin = -1 }) },
			seconds = 6,
		},
		summon = {
			{ "field", "MndField", P.spread(FLOOR, 0.2, 0.95, { turn = -1 }) },
			{
				"plus",
				"MndPlus",
				keys({
					{ 0, { y = 8, s = 1.3 } },
					{ 0.35, { y = 3.4 }, "in" },
					{ 1, { y = 3.9, s = 0.8, yaw = math.pi * 2 } },
				}, 0.06, 0.75),
			},
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("MndHalfL", "MndHalfR", half)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "plus", "MndShot", P.shot(0.62, 3) }, seconds = 0.4, kind = "aim" },
		hit = { { "clock", "MndClock", P.pop(0.4, 0.55, { lean = 0.75 }) }, seconds = 0.4 },
		patch = { { "plus", "MndPlus", P.rise(0, 4.2, 1.15, { turn = math.pi * 2 }) }, seconds = 0.65, fx = "rise" },
		reverse = {
			{
				"clock",
				"MndClock",
				keys({
					{ 0, { y = 3.6, lean = 0.75, s = 0.5, roll = 0 } },
					{ 0.4, { s = 1.1, roll = 2 }, "back" },
					{ 1, { roll = 7 }, "line" },
				}, 0.08, 0.7),
			},
			seconds = 0.55,
			fx = "pull",
		},
		mend = {
			{ "one", "MndPlus", P.rise(0, 4.4, 1, { turn = 3 }) },
			{ "two", "MndPlus", P.rise(-0.6, 2.8, 0.6, { x = 2.8, at = 0.15, turn = -3 }) },
			seconds = 0.65,
			fx = "rise",
		},
		-- Ultimate: the clock circle turns back under the die while hearts of light rise.
		reversal = {
			{
				"field",
				"MndField",
				keys({
					{ 0, { y = FLOOR, s = 0.3, yaw = 0 } },
					{ 0.4, { s = 1.1, yaw = -1.5 }, "back" },
					{ 1, { yaw = -4 }, "line" },
				}, 0.08, 0.75),
			},
			{
				"clock",
				"MndClock",
				keys({
					{ 0, { y = 3.6, lean = 0.75, s = 0.6, roll = 0 } },
					{ 0.4, { s = 1.35, roll = 2 }, "back" },
					{ 1, { roll = 8 }, "line" },
				}, 0.08, 0.75),
			},
			seconds = 0.65,
			fx = "rise",
		},
		stitch = {
			{ "field", "MndField", P.spread(FLOOR, 0.3, 0.7, { turn = -1 }) },
			{ "plus", "MndPlus", P.rise(-1, 3, 0.9, { turn = 3 }) },
			seconds = 0.55,
			fx = "rise",
		},
	},
})
