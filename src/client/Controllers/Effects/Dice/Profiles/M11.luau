--!strict
-- M11 Sun Judge: hot gold, dark red cedar, white light: a toothed round saw, a balance, the doors of dawn, a sun overhead, a gong at noon
-- (sheet: Assets/Models/Dice/_overhaul_v3/uruk/M11_die.png; props: tools/dice_props/M11.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- The doors of dawn rise shut behind the row and swing open.
local function door(side: number)
	return keys({
		{ 0, { x = side * 4.1, y = -9, z = 4.4, yaw = 0, s = 1.05 } },
		{ 0.24, { y = 0 }, "back" },
		{ 0.34, {}, "line" },
		{ 0.56, { x = side * 7.4, z = 3, yaw = side * 0.85 }, "back" },
		{ 0.84, { yaw = side * 0.95 }, "line" },
		{ 1, { y = -9 }, "in" },
	}, 0.05, 0.88)
end

return PropBuild.die({
	id = "M11",
	name = "Shamash",
	palette = { cool = "#D9730A", hot = "#FFFBC8", mid = "#FFB300" },
	moveBeats = {
		dawn = { 3, 7 },
		noon = { 4 },
		ray = { 1 },
		scales = { 5, 7 },
		verdict = { 2 },
		zenith = { 6 },
	},
	fx = { chip = "Sparkle4", star = "Star8", mote = "Ember" },
	ability = { "ray", "verdict", "dawn", "noon", "scales", "zenith", "burst" },
	beats = {
		idle = {
			{ "dial", "UtuDial", hover({ y = FLOOR, s = 0.92 }, { turn = 0.2, beats = 1 }) },
			{
				"fan",
				"UtuFan",
				hover({ y = 0, z = 1.6, lean = 0.35, s = 0.86 }, { rock = 0.05, bob = 0.18, beats = 2 }),
			},
			seconds = 9,
		},
		summon = {
			{ "break", "UtuBreak", P.rise(FLOOR - 3.4, FLOOR, 0.98, { turn = 0.15 }) },
			seconds = 1.35,
			at = 0.3,
		},
		-- Two gold plates close over the die, his coin stands on them.
		merge = {
			{
				"discs",
				"UtuDiscs",
				keys({
					{ 0, { y = 8, yaw = -2, s = 0.6, sy = 2 } },
					{ 0.36, { y = 2.3, yaw = 0, s = 0.78, sy = 0.9 }, "in" },
					{ 0.44, { y = 2.5, sy = 1.1 } },
					{ 1, { yaw = 0.7, sy = 1 }, "line" },
				}, 0.08, 0.78),
			},
			{ "coin", "UtuEmblem", P.pop(6.2, 0.86, { lean = 0.45, at = 0.34, z = 0.4 }) },
			seconds = 1.25,
			at = 0.38,
			y = 3,
		},
		flight = { { "beam", "UtuBeam", P.shot(0.66, 3), { ribbon = { 0.6, 0.22 } } }, seconds = 0.4, kind = "aim" },
		hit = { { "burst", "UtuBurst", P.pop(0.4, 0.6, { lean = 0.7 }) }, seconds = 0.4 },
		-- Every hit: a small saw bites once.
		ray = {
			{
				"saw",
				"UtuSaw",
				keys({
					{ 0, { x = 1.6, y = 1.2, lean = 0.5, roll = 2, s = 0.2 } },
					{ 0.4, { x = 0, y = 0.9, roll = -1, s = 0.42 } },
					{ 1, { x = -1.6, roll = -4, s = 0.3 }, "line" },
				}, 0.1, 0.6),
			},
			seconds = 0.45,
		},
		-- The balance is read over one enemy, then the saw comes down.
		verdict = {
			{ "scales", "UtuScales", P.pop(8.6, 1.1, { lean = 0.35, z = 1 }), GROUND },
			{
				"saw",
				"UtuSaw",
				keys({
					{ 0.22, { y = 8, z = -0.4, lean = 0.3, roll = 0, s = 0.2 } },
					{ 0.42, { y = 7, roll = -5, s = 0.8 } },
					{ 0.56, { y = 2, roll = -9, s = 0.9 }, "in" },
					{ 0.85, { y = 1.7, roll = -16 }, "line" },
				}, 0.06, 0.75),
				GROUND,
			},
			{ "mark", "UtuMark", P.spread(0.05, 0.3, 1, { turn = 0.8 }), GROUND },
			seconds = 1.25,
			at = 0.56,
			y = 1.5,
		},
		-- Merge: two cedar doors open behind the row and the light of morning runs out over them.
		dawn = (function()
			local l, r = P.pair("UtuDoorL", "UtuDoorR", door, GROUND)
			return {
				l,
				r,
				{
					"light",
					"UtuFlood",
					keys({
						{ 0.32, { y = 0.1, z = 4, s = 1.05, sx = 0.1, sz = 0.2 } },
						{ 0.56, { sx = 1.15, sz = 1 } },
						{ 0.9, { sx = 1.3 }, "line" },
					}, 0.06, 0.7),
					GROUND,
				},
				seconds = 1.8,
				at = 0.46,
				y = 2,
			}
		end)(),
		-- Ultimate: noon. The gong is struck and heat rolls over the road.
		noon = {
			{
				"gong",
				"UtuGong",
				keys({
					{ 0, { y = -12, z = 4.6, s = 1.05 } },
					{ 0.24, { y = 0 }, "back" },
					{ 0.44, {}, "line" },
					{ 0.48, { z = 5.1, lean = -0.07 } },
					{ 0.56, { z = 4.5, lean = 0.05 }, "inout" },
					{ 0.64, { z = 4.6, lean = 0 }, "inout" },
					{ 0.86, {}, "line" },
					{ 1, { y = -12 }, "in" },
				}, 0.04, 0.9),
				GROUND,
			},
			{
				"mallet",
				"UtuMallet",
				keys({
					{ 0.16, { x = 7, y = 9, z = -4, yaw = 0.9, lean = 0.4, s = 1 } },
					{ 0.34, { x = 5, y = 8, z = -3.4, yaw = 0.8 }, "back" },
					{ 0.44, { x = 0.9, y = 5.2, z = 3.2, yaw = 0.45, lean = 0 }, "in" },
					{ 0.6, { x = 3.4, y = 6.4, z = 0 } },
					{ 0.8, { x = 7, y = 9, z = -3 }, "line" },
				}, 0.06, 0.72),
				GROUND,
			},
			{ "heat", "UtuHeat", P.spread(0.06, 0.2, 1.35, { at = 0.44, turn = 0.6 }), GROUND },
			seconds = 2.2,
			at = 0.44,
			y = 3,
		},
		-- Evolution 1: the great saw runs down the row, a line of light behind it.
		scales = {
			{
				"saw",
				"UtuSaw",
				keys({
					{ 0, { x = 12, y = 2.4, z = -1.2, lean = 0.2, roll = 0, s = 1.05 } },
					{ 0.7, { x = -8.5, roll = -13 }, "line" },
					{ 1, { x = -17, roll = -18 }, "line" },
				}, 0.08, 0.8),
				GROUND,
			},
			{
				"cut",
				"UtuCut",
				keys({
					{ 0.1, { x = 8, y = 1.6, z = -1.6, s = 1, sx = 0.1 } },
					{ 0.62, { x = 0, sx = 1.05 }, "line" },
					{ 1, { sy = 0.2, sz = 0.2 }, "line" },
				}, 0.05, 0.62),
				GROUND,
			},
			seconds = 1.05,
			at = 0.36,
			y = 1.5,
		},
		-- Evolution 2: the sun stands still over the board.
		zenith = {
			{
				"sun",
				"UtuSun",
				keys({
					{ 0, { y = 0.5, z = 1, lean = 0.6, roll = -0.8, s = 0.3 } },
					{ 0.35, { y = 7.4, roll = 0, s = 1 }, "back" },
					{ 0.85, { roll = 0.4, s = 1.06 }, "line" },
					{ 1, { y = 9, s = 0.5 }, "in" },
				}, 0.06, 0.84),
			},
			{ "mark", "UtuMark", P.spread(FLOOR, 0.3, 1.5, { at = 0.24, turn = 1 }) },
			seconds = 1.5,
			at = 0.36,
			fx = "rise",
		},
		-- On every enemy one of the big scenes hits.
		burst = {
			{ "burst", "UtuBurst", P.pop(0.6, 0.8, { lean = 0.7, turn = 0 }) },
			seconds = 0.5,
			at = 0.05,
		},
	},
})
