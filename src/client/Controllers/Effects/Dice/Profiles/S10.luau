--!strict
-- S10 Enkiru: made of red clay, with grass, flowers and yellow-green light: gazelles leap along the road, an ox tramples it, two horns ram up,
-- a mountain wakes and grips the ground (sheet: Assets/Models/Dice/_overhaul_v3/uruk/S10_die.png; props: tools/dice_props/S10.py, uruk.py;
-- Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }
local LEAP = { anchor = "ground", ribbon = { 0.3, 0.2 } }
local SIDE = math.pi / 2 -- runs to the viewer's right

-- Two fists meet knuckle to knuckle over the die.
local function fist(side: number)
	return keys({
		{ 0, { x = side * 8.5, y = 2.2, yaw = side * SIDE, s = 0.6 } },
		{ 0.4, { x = side * 1.7, y = 3.9, s = 0.72 }, "in" },
		{ 0.52, { x = side * 2.2 }, "out" },
		{ 0.7, { x = side * 1.8 }, "inout" },
		{ 1, { y = 4.1 }, "line" },
	}, 0.1, 0.8)
end

-- One leap along the row, from the viewer's left to the right.
local function leap(at: number, z: number, high: number, s: number)
	return keys({
		{ at, { x = 11, y = 0, z = z, yaw = SIDE, lean = 0, roll = 0.18, s = s * 0.8 } },
		{ at + 0.24, { x = 4, y = high, roll = 0, s = s }, "out" },
		{ at + 0.46, { x = -3, y = 0.2, roll = -0.2 }, "in" },
		{ at + 0.58, { x = -7, y = high * 0.7, roll = 0.1 }, "out" },
		{ at + 0.7, { x = -12, y = 0, roll = -0.15 }, "in" },
	}, 0.1, 0.85)
end

-- One of the mountain's hands: up, and down into the ground beside the road.
local function hand(side: number)
	return keys({
		{ 0.22, { x = side * 9, y = -6, z = 1.5, yaw = side * -0.25, lean = -0.7, s = 1.05 } },
		{ 0.42, { y = 6, lean = -0.55, s = 1.15 }, "back" },
		{ 0.54, { x = side * 7.2, y = 0, z = -0.5, lean = 0 }, "in" },
		{ 0.6, { y = 0.5 } },
		{ 0.88, { y = 0 }, "line" },
		{ 1, { y = -5 }, "in" },
	}, 0.05, 0.86)
end

return PropBuild.die({
	id = "S10",
	name = "Enkiru",
	palette = { cool = "#3E7A1E", hot = "#EAFF9E", mid = "#9BE024" },
	moveBeats = { herd = { 1, 6 }, horns = { 4, 6 }, mountain = { 3 }, steppe = { 5, 6 }, wildrun = { 2, 6 } },
	fx = { chip = "Leaf", star = "Star8", mote = "Leaf" },
	ability = { "herd", "wildrun", "mountain", "horns", "steppe", "burst" },
	beats = {
		-- Wet clay, tufts of grass and daisies lie round its foot.
		idle = {
			{ "turf", "EnkTurf", hover({ y = FLOOR, s = 0.94 }, { turn = 0.03, beats = 3 }) },
			seconds = 9,
		},
		-- Clay breaks open round it, a shaft of green light stands in the middle.
		summon = {
			{
				"crater",
				"EnkCrater",
				keys({
					{ 0.1, { y = FLOOR - 2.6, s = 0.4 } },
					{ 0.34, { y = FLOOR, s = 0.86 }, "back" },
					{ 0.8, { y = FLOOR - 0.1 }, "line" },
					{ 1, { y = FLOOR - 2.4 }, "in" },
				}, 0.05, 0.85),
			},
			{
				"lumps",
				"EnkLumps",
				keys({
					{ 0.16, { y = FLOOR - 1, s = 0.4 } },
					{ 0.5, { y = 1.4, yaw = 0.8, s = 1 } },
					{ 0.7, { y = 1.7, yaw = 1.2 }, "line" },
					{ 1, { y = FLOOR - 1.5, yaw = 1.8, s = 0.9 }, "in" },
				}, 0.06, 0.88),
			},
			{ "turf", "EnkTurf", P.rise(FLOOR - 1.4, FLOOR, 0.94, { at = 0.45, turn = 0.3 }) },
			seconds = 1.6,
			at = 0.24,
		},
		merge = (function()
			local l, r = P.pair("EnkFistL", "EnkFistR", fist)
			return {
				l,
				r,
				{
					"sign",
					"EnkSign",
					keys({
						{ 0.4, { y = 4, z = 0.6, lean = 0.5, s = 0.3 } },
						{ 0.58, { y = 7.7, s = 0.98 }, "back" },
						{ 1, { y = 8, s = 0.94 }, "line" },
					}, 0.1, 0.8),
				},
				seconds = 1.2,
				at = 0.4,
				y = 3.6,
			}
		end)(),
		flight = {
			{ "ball", "EnkBall", P.shot(0.62, 4), { ribbon = { 0.7, 0.26 } } },
			seconds = 0.45,
			kind = "aim",
		},
		hit = { { "burst", "EnkBurst", P.pop(0.4, 0.6, { lean = 0.7 }) }, seconds = 0.4 },
		-- Three gazelles leap over the row, one behind the other.
		herd = {
			{ "first", "EnkGazelle", leap(0, 0.6, 3.4, 0.74), LEAP },
			{ "second", "EnkGazelle", leap(0.13, -1.2, 4.2, 0.8), LEAP },
			{ "third", "EnkGazelle", leap(0.27, 1.6, 3.2, 0.72), LEAP },
			seconds = 1.35,
			at = 0.4,
			y = 1,
		},
		-- Merge: the ox tramples the whole row, two gazelles run ahead; the ground behind them is torn and flowers.
		wildrun = {
			{
				"ox",
				"EnkBull",
				keys({
					{ 0.06, { x = 15, y = 0, yaw = SIDE, roll = 0.08, s = 1.2 } },
					{ 0.26, { x = 7, y = 1.1, roll = 0.12, s = 1.45 } },
					{ 0.4, { x = 2, y = 0, roll = -0.12 }, "in" },
					{ 0.56, { x = -4, y = 1.2, roll = 0.1 } },
					{ 0.7, { x = -9, y = 0, roll = -0.1 }, "in" },
					{ 0.85, { x = -15, y = 0.8, roll = 0.05 } },
				}, 0.1, 0.86),
				GROUND,
			},
			{ "first", "EnkGazelle", leap(0, 2, 3.6, 0.72), GROUND },
			{ "second", "EnkGazelle", leap(0.1, -2.2, 3.8, 0.74), GROUND },
			{
				"trail",
				"EnkTrail",
				keys({
					{ 0.1, { x = 9, y = -0.5, s = 1, sx = 0.1 } },
					{ 0.62, { x = 0, y = 0, sx = 1 }, "line" },
					{ 0.85, {}, "line" },
					{ 1, { y = -1 }, "in" },
				}, 0.05, 0.9),
				GROUND,
			},
			seconds = 1.6,
			at = 0.36,
			y = 1,
		},
		-- Ultimate: the plain sits up behind the road, looks, and drives both hands into the ground.
		mountain = (function()
			local l, r = P.pair("EnkHandL", "EnkHandR", hand, GROUND)
			return {
				{
					"hill",
					"EnkMountain",
					keys({
						{ 0, { y = -10, z = 9, lean = 0, s = 1.2 } },
						{ 0.36, { y = -0.4, s = 1.3 }, "back" },
						{ 0.46, { y = 0.4, lean = 0.05 }, "inout" },
						{ 0.54, { y = -0.3, lean = -0.08 }, "in" },
						{ 0.86, { lean = -0.05 }, "line" },
						{ 1, { y = -9 }, "in" },
					}, 0.05, 0.88),
					GROUND,
				},
				l,
				r,
				{
					"trail",
					"EnkTrail",
					keys({
						{ 0.5, { y = -0.8, s = 0.95, sx = 0.4 } },
						{ 0.62, { y = 0, sx = 0.85 }, "back" },
						{ 0.86, {}, "line" },
						{ 1, { y = -1.2 }, "in" },
					}, 0.05, 0.9),
					GROUND,
				},
				seconds = 2.5,
				at = 0.54,
				y = 1.5,
			}
		end)(),
		-- Evolution 1: two horns as tall as a house ram up out of the road, green light between them.
		horns = {
			{
				"horns",
				"EnkHorns",
				keys({
					{ 0, { y = -9, s = 0.95 } },
					{ 0.3, { y = 0.3, s = 1.05 }, "back" },
					{ 0.78, { y = 0 }, "line" },
					{ 1, { y = -8 }, "in" },
				}, 0.05, 0.86),
				GROUND,
			},
			{ "rays", "EnkRays", P.rise(-1, 0.4, 1.1, { at = 0.16, lean = 0.2, turn = 0 }), GROUND },
			{ "lumps", "EnkLumps", P.rise(-1, 1.6, 1.4, { at = 0.14, turn = 1 }), GROUND },
			seconds = 1.2,
			at = 0.26,
			y = 1.5,
		},
		-- Evolution 2: a ring of tall grass closes round them.
		steppe = {
			{
				"grass",
				"EnkGrass",
				keys({
					{ 0, { y = -1, yaw = -0.5, s = 1.3, sy = 0.1 } },
					{ 0.36, { y = 0, yaw = 0, s = 1, sy = 1.15 }, "back" },
					{ 0.5, { sy = 1 }, "inout" },
					{ 0.8, { yaw = 0.12 }, "line" },
					{ 1, { y = -1, sy = 0.1 }, "in" },
				}, 0.05, 0.88),
				GROUND,
			},
			seconds = 1.5,
			at = 0.32,
			fx = "rise",
			y = 1,
		},
		-- On every enemy one of the big scenes hits.
		burst = {
			{ "burst", "EnkBurst", P.pop(0.6, 0.8, { lean = 0.7, turn = 0 }) },
			seconds = 0.5,
			at = 0.05,
		},
	},
})
