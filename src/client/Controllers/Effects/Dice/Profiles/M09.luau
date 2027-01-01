--!strict
-- M09 Nonamin: a wrapped cleaver over a measuring ring; marks, clean seven-to-three cuts, falling concrete, the closing-time chop
-- (props: tools/dice_props/M09.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/M09_Sevensplit/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }
local DOWN = math.pi -- roll that turns the blade point down

-- One half of the cut block slides off along the cut.
local function part(dx: number, tilt: number, y: number): P.Motion
	return keys({
		{ 0.12, { y = 0, s = 0.8, a = 0.75 } },
		{ 0.35, { x = dx * 0.25 } },
		{ 1, { x = dx, y = y, roll = tilt }, "in" },
	}, 0.08, 0.6)
end

return PropBuild.die({
	id = "M09",
	name = "Nonamin",
	palette = { cool = "#26324A", hot = "#FFF4CF", mid = "#FFC02E" },
	moveBeats = {
		closing = { 7, 8 },
		collapse = { 4 },
		grid = { 6 },
		measure = { 1 },
		point = { 3 },
		ratio = { 2 },
		seventenths = { 5 },
	},
	fx = { chip = "Chip", star = "Star4", mote = "Sparkle4" },
	ability = {
		"measure",
		"ratio",
		"point",
		"collapse",
		"seventenths",
		"grid",
		"closing_clock",
		"closing_chop",
		"overtime",
	},
	beats = {
		idle = {
			{
				"sword",
				"SevSword",
				hover({ x = 1.1, y = 2.5, z = 2.3, lean = 0.12, roll = -0.3, s = 0.92 }, { bob = 0.16, rock = 0.04 }),
			},
			{ "ring", "SevRing", hover({ y = FLOOR, s = 0.92 }, { laps = 1 }) },
			seconds = 9,
		},
		-- The bar slides together under the die, tick by tick.
		summon = {
			{
				"long",
				"SevLong",
				keys({
					{ 0, { x = 6, y = FLOOR + 6, z = -2.6, s = 0.8 } },
					{ 0.35, { x = 0, y = FLOOR + 0.3 }, "in" },
					{ 1, {}, "line" },
				}, 0.08, 0.7),
			},
			{
				"short",
				"SevShort",
				keys({
					{ 0.12, { x = -6, y = FLOOR + 6, z = -2.6, s = 0.8 } },
					{ 0.45, { x = 0, y = FLOOR + 0.3 }, "in" },
					{ 1, {}, "line" },
				}, 0.08, 0.7),
			},
			{ "ring", "SevRing", P.spread(FLOOR, 0.3, 1.05, { at = 0.4, turn = 1.2 }) },
			{
				"sword",
				"SevSword",
				keys({
					{ 0.2, { x = 2.6, y = 13, z = 1.6, roll = DOWN + 0.12, s = 0.95 } },
					{ 0.5, { y = 2.5 }, "in" },
					{ 1, { roll = DOWN + 0.16 }, "line" },
				}, 0.06, 0.75),
			},
			seconds = 1.2,
			at = 0.45,
		},
		-- Two cleavers cross over the die, the bar breaks at seven.
		merge = (function()
			local function blade(side: number): P.Motion
				return keys({
					{ 0, { x = side * 4, y = 3.6, z = -0.4, roll = side * 1.5, s = 0.7 } },
					{ 0.42, { x = side * 1.1, y = 3, roll = side * -0.62, s = 0.85 }, "in" },
					{ 1, { x = side * 1.3, y = 3.3, roll = side * -0.5 }, "line" },
				}, 0.1, 0.7)
			end
			return {
				{ "blade_a", "SevSword", blade(1) },
				{ "blade_b", "SevSword", blade(-1) },
				{
					"long",
					"SevLong",
					keys({
						{ 0.1, { y = FLOOR + 0.8, z = -2.8, s = 0.85 } },
						{ 0.45, {} },
						{ 1, { x = 1.4, roll = 0.2 } },
					}, 0.1, 0.7),
				},
				{
					"short",
					"SevShort",
					keys({
						{ 0.1, { y = FLOOR + 0.8, z = -2.8, s = 0.85 } },
						{ 0.45, {} },
						{ 1, { x = -1.8, y = 0, roll = -0.6 } },
					}, 0.1, 0.7),
				},
				seconds = 0.95,
				at = 0.44,
				y = 3,
			}
		end)(),
		flight = {
			{ "sword", "SevSword", P.shot(0.6, 0, { pitch = -math.pi / 2 }), { ribbon = { 0.8, 0.2 } } },
			seconds = 0.4,
			kind = "aim",
		},
		hit = {
			{
				"slash",
				"SevSlash",
				keys(
					{ { 0, { y = 0.7, z = -1.8, lean = 0.5, s = 0.15 } }, { 0.4, { s = 0.36 } }, { 1, { s = 0.4 } } },
					0.08,
					0.4
				),
			},
			seconds = 0.4,
		},
		measure = {
			{
				"bar",
				"SevBar",
				keys({
					{ 0, { y = 4.2, z = -0.6, lean = 0.4, s = 0.1 } },
					{ 0.35, { s = 0.44 }, "back" },
					{ 1, { y = 4 }, "line" },
				}, 0.1, 0.7),
			},
			{ "mark", "SevMark", P.pop(2.4, 0.5, { at = 0.2, z = -1.4, lean = 0.4, turn = 0.6 }) },
			seconds = 0.65,
			y = 2.4,
			fx = "none",
		},
		ratio = {
			{ "part_a", "SevCutA", part(0.6, -0.08, 0), GROUND },
			{ "part_b", "SevCutB", part(-2.6, 0.5, -0.1), GROUND },
			{ "slash", "SevSlash", P.pop(2, 0.9, { z = -1.6, lean = 0.5 }), GROUND },
			seconds = 0.8,
			at = 0.2,
			y = 2,
		},
		point = {
			{ "mark", "SevMark", P.pop(1, 0.42, { z = -1.6, lean = 0.4, turn = 0.8 }) },
			seconds = 0.35,
		},
		collapse = {
			{ "rubble_a", "SevRubble", P.slam(0, 1.5, 14, { x = 3.4, z = 1.6 }), GROUND },
			{ "rubble_b", "SevRubble", P.slam(0, 1.35, 16, { at = 0.1, x = -3.6, z = -0.4, yaw = 2 }), GROUND },
			{ "rubble_c", "SevRubble", P.slam(0, 1.2, 18, { at = 0.2, x = 0.4, z = -4, yaw = 4 }), GROUND },
			seconds = 1.2,
			at = 0.35,
			y = 1.5,
		},
		seventenths = {
			{ "bar", "SevBar", P.spread(5.6, 0.2, 0.8, { z = -1, lean = 0.4 }), GROUND },
			{ "part_a", "SevCutA", part(0.6, -0.08, 0), GROUND },
			{ "part_b", "SevCutB", part(-3, 0.6, -0.1), GROUND },
			{ "slash", "SevSlash", P.pop(2.2, 1.15, { z = -1.6, lean = 0.5 }), GROUND },
			seconds = 0.9,
			at = 0.2,
			y = 2.2,
		},
		grid = {
			{ "grid", "SevGrid", P.spread(0.05, 0.15, 1.15, { turn = 0.4 }), GROUND },
			{ "mark", "SevMark", P.pop(5, 1.4, { at = 0.2, lean = 0.5, turn = 1 }), GROUND },
			seconds = 1.3,
			fx = "rise",
		},
		-- Tap: the clock passes closing time, then the great cleaver cuts the lane at its seventh mark.
		closing_clock = {
			{
				"clock",
				"SevClock",
				keys({
					{ 0, { y = FLOOR - 1, z = 2.8, lean = 0.2, s = 0.5 } },
					{ 0.35, { y = 4.2, s = 1.25 }, "back" },
					{ 0.8, { roll = 0.12 }, "line" },
					{ 1, { y = 5, s = 1.4 } },
				}, 0.1, 0.78),
			},
			{ "ring", "SevRing", P.spread(FLOOR, 0.3, 1.45, { turn = 2 }) },
			seconds = 1.1,
			fx = "pull",
			y = 3.5,
		},
		closing_chop = {
			{
				"sword",
				"SevSword",
				keys({
					{ 0, { x = 5, y = 17, z = -0.4, roll = DOWN - 1.7, s = 2.2 } },
					{ 0.3, { x = 1.5, y = 9.6, roll = DOWN - 0.25, s = 2.5 }, "in" },
					{ 0.4, { y = 9.9 } },
					{ 1, { y = 9.7 }, "line" },
				}, 0.05, 0.75),
				GROUND,
			},
			{ "split", "SevSplit", P.rise(-1, 0, 1.15, { at = 0.28 }), GROUND },
			{
				"bar",
				"SevBar",
				keys(
					{ { 0, { y = 0.6, z = -3.6, s = 1.2 } }, { 0.3, { s = 1.6 }, "back" }, { 1, {}, "line" } },
					0.08,
					0.72
				),
				GROUND,
			},
			{ "slash", "SevSlash", P.pop(4, 1.9, { at = 0.27, z = -2, lean = 0.4 }), GROUND },
			seconds = 1.3,
			at = 0.3,
			y = 1.5,
		},
		-- Merge: the office clock strikes midnight.
		overtime = {
			{
				"clock",
				"MrgClock",
				keys(
					{
						{ 0, { y = 1.5, lean = 0.6, s = 0.3 } },
						{ 0.3, { y = 4.8, s = 1.05 }, "back" },
						{ 0.45, { roll = 0.12 } },
						{ 0.6, { roll = -0.12 }, "inout" },
						{ 0.75, { roll = 0.06 }, "inout" },
						{ 1, { y = 5.2, roll = 0 }, "line" },
					},
					0.08,
					0.78
				),
			},
			{ "ring", "SevRing", P.spread(FLOOR, 0.3, 1.35, { turn = 1.5 }) },
			seconds = 1.1,
			y = 4,
		},
	},
})
