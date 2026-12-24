--!strict
-- C05 Deadeye: mint crosshair, closing half sights, sight arrow and a target lock
-- (props: tools/dice_props/C05.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/C05_Deadeye/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function half(side: number)
	return keys({
		{ 0, { x = side * 3.2, y = 0.6, roll = side * 0.4, s = 1.00 } },
		{ 0.45, { x = side * 0.05, roll = 0, s = 1.25 }, "in" },
		{ 0.6, { x = side * 0.45 } },
		{ 1, { x = side * 0.95, s = 1.31 } },
	})
end

local TILT = 0.9 -- floor sights lean back so the top-down camera sees their full ring

return PropBuild.die({
	id = "C05",
	name = "Deadeye",
	palette = { cool = "#2B6150", hot = "#D5F5E5", mid = "#B7ECCE" },
	muzzleOffset = { 0, 2.28, 1.8 },
	moveBeats = { last = { 2, 3, 4 }, mark = { 1 }, pierce = { 5, 6 } },
	fx = { chip = "W2Facet", star = "Star4" },
	ability = { "mark", "last", "last_fall", "last_land", "pierce", "pierce_victim" },
	beats = {
		idle = {
			{ "sight", "DeaSight", hover({ y = 3.6, lean = 0.75, s = 0.8 }, { bob = 0.2, spin = 1, beats = 2 }) },
			seconds = 6,
		},
		summon = {
			{
				"sight",
				"DeaSight",
				keys(
					{
						{ 0, { y = 3.6, lean = TILT, s = 2.6, roll = 2 } },
						{ 0.4, { s = 0.9, roll = 0 }, "back" },
						{ 1, { s = 0.72 } },
					},
					0.06,
					0.75
				),
			},
			{
				"arrow",
				"DeaArrow",
				keys(
					{ { 0.1, { y = 9, lean = -math.pi / 2, s = 1.2 } }, { 0.4, { y = 3.8 }, "in" }, { 1, { y = 4.2 } } },
					0.08,
					0.6
				),
			},
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("DeaHalfL", "DeaHalfR", half)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "arrow", "DeaArrow", P.shot(0.7, 0), { ribbon = { 0.5, 0.16 } } }, seconds = 0.15, kind = "aim" },
		hit = { { "sight", "DeaSight", P.pull(0.3, 1, 0.45, { lean = 0.75, turn = 0 }) }, seconds = 0.4 },
		mark = {
			{
				"sight",
				"DeaSight",
				keys(
					{
						{ 0, { y = 0.4, lean = 0.75, s = 2, roll = 3 } },
						{ 0.08, { s = 0.85, roll = 0 }, "back" },
						{ 1, { roll = 5 }, "line" },
					},
					0.02,
					0.92
				),
				{ anchor = "enemy" },
			},
			seconds = 4,
			at = 0.06,
		},
		last = {
			{
				"sight",
				"DeaSight",
				keys(
					{
						{ 0, { y = FLOOR + 0.1, lean = math.pi / 2, s = 2.4, roll = 2 } },
						{ 0.6, { s = 1.1, roll = 0 }, "back" },
						{ 1, { s = 1.05 } },
					},
					0.08,
					0.75
				),
			},
			seconds = 0.5,
			fx = "pull",
		},
		last_fall = {
			{
				"arrow",
				"DeaArrow",
				keys(
					{ { 0, { y = 11, lean = -math.pi / 2, s = 1.5 } }, { 0.8, { y = 2.4 }, "in" }, { 1, { y = 2.4 } } },
					0.08,
					0.85
				),
			},
			seconds = 0.3,
			fx = "none",
		},
		last_land = {
			{ "sight", "DeaSight", P.spread(FLOOR + 0.1, 0.5, 1.7, { lean = math.pi / 2 }) },
			{
				"arrow",
				"DeaArrow",
				keys(
					{ { 0, { y = 2.2, lean = -math.pi / 2, s = 1.5 } }, { 0.3, { y = 1.2 }, "in" }, { 1, { y = 1.4 } } },
					0.05,
					0.5
				),
			},
			seconds = 0.45,
			at = 0.05,
		},
		-- Ultimate: one giant arrow goes straight through the row.
		pierce = {
			{
				"arrow",
				"DeaArrow",
				keys({ { 0, { y = 0.6, z = -2, s = 2 } }, { 1, { z = -24, s = 2.4 }, "line" } }, 0.1, 0.75),
				{ ribbon = { 1.2, 0.25 } },
			},
			seconds = 0.35,
			kind = "lane",
		},
		pierce_victim = { { "sight", "DeaSight", P.pull(0.3, 1.5, 0.6, { lean = 0.75 }) }, seconds = 0.35 },
	},
})
