--!strict
-- E13 Cedar Cutter: logs with year rings, cut cedar twigs, an axe of glowing bronze; a whole cedar falls, a great log rolls down the row
-- (sheet: Assets/Models/Dice/_overhaul_v3/uruk/E13_die.png; props: tools/dice_props/E13.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

return PropBuild.die({
	id = "E13",
	name = "Cedar Cutter",
	palette = { cool = "#8A4A16", hot = "#FFF1B8", mid = "#FFB01E" },
	moveBeats = { clearing = { 2, 3 }, timber = { 1, 3 } },
	fx = { chip = "Chip", star = "Star4" },
	ability = { "timber", "clearing", "burst" },
	beats = {
		idle = {
			{ "yard", "CedYard", hover({ y = FLOOR, s = 0.86 }, { turn = 0.12, beats = 1 }) },
			seconds = 8,
		},
		summon = {
			{ "stump", "CedBreak", P.rise(FLOOR - 4, FLOOR, 0.98, { turn = 0.15 }) },
			seconds = 1.25,
			at = 0.3,
		},
		-- The axe bites into a log over the die.
		merge = {
			{ "sign", "CedSign", P.pop(5.6, 0.8, { lean = 0.4, at = 0.24, z = 0.4 }) },
			seconds = 1.15,
			at = 0.36,
			y = 5.4,
		},
		flight = {
			{ "axe", "CedAxe", P.shot(0.58, -13, { yaw = math.pi / 2 }), { ribbon = { 0.7, 0.22 } } },
			seconds = 0.45,
			kind = "aim",
		},
		hit = { { "burst", "CedBurst", P.pop(0.4, 0.55, { lean = 0.7 }) }, seconds = 0.4 },
		-- A whole cedar tips over and comes down on the row.
		timber = {
			{
				"tree",
				"CedTree",
				keys({
					{ 0, { x = -8.4, y = -3, z = 0.4, roll = 0, s = 0.9 } },
					{ 0.16, { y = 0.4, roll = -0.05 }, "back" },
					{ 0.44, { y = 1, roll = -1.42 }, "in" },
					{ 0.52, { roll = -1.33 } },
					{ 0.62, { roll = -1.42 }, "in" },
					{ 0.85, {}, "line" },
					{ 1, { y = -1.5 }, "in" },
				}, 0.06, 0.82),
				GROUND,
			},
			{ "trail", "CedTrail", P.spread(0.05, 0.4, 1, { at = 0.42 }), GROUND },
			seconds = 1.25,
			at = 0.44,
			y = 1,
		},
		-- Merge: the great log rolls over the whole road.
		clearing = {
			{
				"log",
				"CedLog",
				keys({
					{ 0, { x = 14, y = 7, roll = -2, s = 1.1 } },
					{ 0.2, { x = 8.5, y = 2.2, roll = 0 }, "in" },
					{ 0.8, { x = -9, roll = 8.2 }, "line" },
					{ 1, { x = -15, roll = 11 }, "line" },
				}, 0.05, 0.82),
				GROUND,
			},
			{
				"trail",
				"CedTrail",
				keys({
					{ 0.18, { x = 7, y = 0.05, s = 1.05, sx = 0.2 } },
					{ 0.8, { x = 0, sx = 1.15 }, "line" },
					{ 1, { sx = 1.2 }, "line" },
				}, 0.05, 0.6),
				GROUND,
			},
			seconds = 1.3,
			at = 0.44,
			y = 1,
		},
		-- On every enemy the wood hits.
		burst = { { "burst", "CedBurst", P.pop(0.6, 0.75, { lean = 0.7 }) }, seconds = 0.5, at = 0.05 },
	},
})
