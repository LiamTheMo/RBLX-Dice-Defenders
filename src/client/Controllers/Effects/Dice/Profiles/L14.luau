--!strict
-- L14 Forest Keeper: roots with amber light in their cracks, a carved mask with antlers, firs that close the road in
-- (sheet: Assets/Models/Dice/_overhaul_v3/uruk/L14_die.png; props: tools/dice_props/L14.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

return PropBuild.die({
	id = "L14",
	name = "Humbaba",
	palette = { cool = "#C23A02", hot = "#FFF1B8", mid = "#FFB300" },
	moveBeats = { forest = { 3 }, roots = { 4 }, seven = { 2, 5 }, terror = { 1, 5 } },
	fx = { chip = "Chip", star = "Star8", mote = "Ember" },
	ability = { "terror", "seven", "forest", "roots", "burst" },
	beats = {
		idle = {
			{ "ring", "HumRing", hover({ y = FLOOR, s = 0.98 }, { bob = 0.03, turn = 0.08, beats = 2 }) },
			seconds = 6,
		},
		summon = {
			{ "roots", "HumBreak", P.rise(FLOOR - 4, FLOOR, 1.1, { turn = 0.35 }) },
			seconds = 1.4,
			at = 0.3,
		},
		merge = {
			{ "mask", "HumMask", P.pop(6.6, 0.84, { lean = 0.5, at = 0.3, z = 0.6 }) },
			{ "band", "HumBand", P.spread(FLOOR, 0.3, 1, { at = 0.2, turn = 2.4 }) },
			seconds = 1.25,
			at = 0.4,
			y = 5,
		},
		flight = { { "lash", "HumLash", P.shot(0.8, 4), { ribbon = { 0.5, 0.2 } } }, seconds = 0.42, kind = "aim" },
		hit = { { "burst", "HumBurst", P.pop(0.4, 0.6, { lean = 0.7 }) }, seconds = 0.4 },
		-- The mask rises behind the row and looks at them.
		terror = {
			{
				"mask",
				"HumMask",
				keys({
					{ 0, { y = 1, z = 6, lean = 0.1, s = 0.9 } },
					{ 0.34, { y = 8.4, lean = 0.55, s = 2.1 }, "back" },
					{ 0.42, { y = 7.6, lean = 0.68, s = 2.25 }, "in" },
					{ 0.8, {}, "line" },
					{ 1, { y = 9, s = 2 }, "in" },
				}, 0.1, 0.8),
				GROUND,
			},
			seconds = 1.35,
			at = 0.4,
			y = 2,
		},
		-- Merge: seven masks come up round the road, turn once and stare.
		seven = {
			{
				"seven",
				"HumSeven",
				keys({
					{ 0, { y = -6, yaw = -0.9, s = 0.9 } },
					{ 0.3, { y = 0.6, yaw = -0.2 }, "back" },
					{ 0.44, { y = 0, yaw = 0 }, "in" },
					{ 0.82, { s = 0.94 }, "line" },
					{ 1, { y = -6 }, "in" },
				}, 0.06, 0.86),
				GROUND,
			},
			seconds = 1.6,
			at = 0.42,
			y = 2,
		},
		-- Ultimate: the grove rises round the road while the mask leans over it.
		forest = {
			{
				"grove",
				"HumGrove",
				keys({
					{ 0, { y = -11, s = 1 } },
					{ 0.35, { y = 0, s = 1.08 }, "back" },
					{ 0.82, { yaw = 0.08 }, "line" },
					{ 1, { y = -10 }, "in" },
				}, 0.06, 0.88),
				GROUND,
			},
			{
				"mask",
				"HumMask",
				keys({
					{ 0.2, { y = 4, z = 9, lean = 0.2, s = 1.1 } },
					{ 0.46, { y = 10.5, lean = 0.5, s = 2.1 }, "back" },
					{ 0.54, { y = 9.6, lean = 0.66 }, "in" },
					{ 0.84, {}, "line" },
					{ 1, { y = 12 }, "in" },
				}, 0.1, 0.85),
				GROUND,
			},
			seconds = 2.1,
			at = 0.52,
			fx = "rise",
			y = 2,
		},
		-- Evolution 1: roots close over every enemy.
		roots = {
			{
				"roots",
				"HumGrab",
				keys({
					{ 0, { y = -4, yaw = -0.8, s = 0.7 } },
					{ 0.35, { y = 0, yaw = 0, s = 0.86 }, "back" },
					{ 0.5, { yaw = 0.25, s = 0.74 }, "in" },
					{ 0.78, {}, "line" },
					{ 1, { y = -4 }, "in" },
				}, 0.08, 0.82),
				GROUND,
			},
			seconds = 1.05,
			at = 0.42,
			fx = "rise",
		},
		-- On every enemy one of the big scenes hits.
		burst = {
			{ "burst", "HumBurst", P.pop(0.6, 0.8, { lean = 0.7, turn = 0 }) },
			seconds = 0.5,
			at = 0.05,
		},
	},
})
