--!strict
-- C21 Clay Scribe: sun-baked tablets with pressed wedges, a cut reed pen, a file of bricks that tumbles down the row
-- (sheet: Assets/Models/Dice/_overhaul_v3/uruk/C21_die.png; props: tools/dice_props/C21.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

return PropBuild.die({
	id = "C21",
	name = "Clay Scribe",
	palette = { cool = "#8A3A14", hot = "#FFF1B8", mid = "#FFB300" },
	moveBeats = { bricks = { 2, 3 }, mark = { 1 } },
	fx = { chip = "Chip", star = "Star4" },
	ability = { "mark", "bricks", "burst" },
	beats = {
		idle = {
			{ "desk", "ScrDesk", hover({ y = FLOOR, s = 0.78 }, { turn = 0.1, bob = 0.03 }) },
			seconds = 6,
		},
		summon = {
			{ "slab", "ScrBreak", P.rise(FLOOR - 3, FLOOR, 0.84, { turn = 0.12 }) },
			seconds = 1.2,
			at = 0.3,
		},
		merge = {
			{ "sign", "ScrSign", P.pop(5.6, 0.68, { lean = 0.4, at = 0.2, z = 0.4 }) },
			{ "halo", "ScrHalo", P.spread(FLOOR, 0.3, 0.86, { turn = 0.8 }) },
			seconds = 1.15,
			at = 0.36,
			y = 5.2,
		},
		flight = { { "wedge", "ScrWedge", P.shot(0.5, 4), { ribbon = { 0.6, 0.22 } } }, seconds = 0.4, kind = "aim" },
		hit = { { "burst", "ScrBurst", P.pop(0.4, 0.5, { lean = 0.7 }) }, seconds = 0.4 },
		-- A tablet is slapped down on the enemy and leaves its mark.
		mark = {
			{
				"tablet",
				"ScrTablet",
				keys({
					{ 0, { y = 8, lean = 0.5, yaw = -0.5, s = 0.5 } },
					{ 0.36, { y = 4, lean = 0.1, yaw = 0.15, s = 0.8 }, "in" },
					{ 0.44, { sy = 0.7 } },
					{ 0.56, { sy = 1, lean = 0.3, roll = 0.1 }, "back" },
					{ 1, { y = 4.2 }, "line" },
				}, 0.08, 0.74),
				GROUND,
			},
			{ "burst", "ScrBurst", P.pop(3.4, 1.1, { lean = 0.9, at = 0.34 }), GROUND },
			seconds = 0.8,
			at = 0.36,
			y = 2,
		},
		-- Merge: bricks tumble over the whole row.
		bricks = {
			{
				"bricks",
				"ScrBricks",
				keys({
					{ 0, { x = 5, y = 9, roll = 0.35, s = 0.9 } },
					{ 0.34, { x = 0.6, y = 0.1, roll = 0.02, s = 0.96 }, "in" },
					{ 0.44, { y = 0.7, roll = -0.05 } },
					{ 0.56, { x = -0.6, y = 0, roll = 0 }, "in" },
					{ 1, { x = -1.2 }, "line" },
				}, 0.06, 0.74),
				GROUND,
			},
			seconds = 1.15,
			at = 0.36,
			y = 1,
		},
		-- On every enemy the bricks hit.
		burst = { { "burst", "ScrBurst", P.pop(0.6, 0.7, { lean = 0.7 }) }, seconds = 0.5, at = 0.05 },
	},
})
