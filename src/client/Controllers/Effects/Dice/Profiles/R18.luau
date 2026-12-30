--!strict
-- R18 Scorpion Man: dark claws with rust-red tips out of warm sand, yellow venom, a giant tail, a whirl of sand
-- (sheet: Assets/Models/Dice/_overhaul_v3/uruk/R18_die.png; props: tools/dice_props/R18.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

return PropBuild.die({
	id = "R18",
	name = "Scorpion Man",
	palette = { cool = "#7A3A14", hot = "#FFFBC8", mid = "#FFD91A" },
	moveBeats = { sandstorm = { 2, 3 }, sting = { 1 } },
	fx = { chip = "Chip", star = "Star4" },
	ability = { "sting", "sandstorm", "burst" },
	beats = {
		idle = {
			{ "nest", "ScoNest", hover({ y = FLOOR, s = 0.74 }, { turn = 0.06, bob = 0.03, beats = 2 }) },
			seconds = 6,
		},
		summon = {
			{ "claws", "ScoBreak", P.rise(FLOOR - 4, FLOOR, 0.82) },
			seconds = 1.25,
			at = 0.3,
		},
		merge = {
			{ "sign", "ScoSign", P.pop(5.8, 0.74, { lean = 0.4, at = 0.2, z = 0.4 }) },
			{ "halo", "ScoHalo", P.spread(FLOOR, 0.3, 0.9, { turn = -2.4 }) },
			seconds = 1.2,
			at = 0.36,
			y = 5.4,
		},
		flight = { { "sting", "ScoShot", P.shot(0.6, 0), { ribbon = { 0.55, 0.22 } } }, seconds = 0.4, kind = "aim" },
		hit = { { "burst", "ScoBurst", P.pop(0.4, 0.55, { lean = 0.7 }) }, seconds = 0.4 },
		-- The great tail swings over the enemy, a drop of venom falls off the sting.
		sting = {
			{
				"tail",
				"ScoGiant",
				keys({
					{ 0, { x = 3, y = -4, z = 0.6, roll = -0.9, s = 0.55 } },
					{ 0.34, { x = 0.2, y = 3.4, roll = -0.25, s = 0.72 }, "back" },
					{ 0.5, { x = 0, y = 2.3, roll = 0.05 }, "in" },
					{ 0.8, { y = 2.9, roll = -0.08 }, "line" },
					{ 1, { x = 2, y = -3, roll = -0.7 }, "in" },
				}, 0.08, 0.82),
				GROUND,
			},
			{
				"drop",
				"ScoDrop",
				keys({
					{ 0.4, { y = 3.4, z = -0.4, s = 0.3 } },
					{ 0.5, { y = 3, s = 0.7 } },
					{ 0.6, { y = 1.4 }, "in" },
					{ 0.68, { y = 1.2, s = 0.9, sy = 0.3 } },
				}, 0.05, 0.85),
				GROUND,
			},
			{ "splash", "ScoSplash", P.spread(0.05, 0.2, 0.62, { at = 0.52 }), GROUND },
			seconds = 1.2,
			at = 0.54,
			y = 1.5,
		},
		-- Merge: sand takes the whole road.
		sandstorm = {
			{
				"storm",
				"ScoStorm",
				keys({
					{ 0, { y = -0.6, s = 0.4, sy = 0.4 } },
					{ 0.32, { y = 0.05, s = 1.02, sy = 1.3, yaw = -2.4 } },
					{ 0.85, { s = 1.12, yaw = -5.6 }, "line" },
					{ 1, { sy = 0.2, yaw = -6.3 }, "line" },
				}, 0.08, 0.76),
				GROUND,
			},
			seconds = 1.5,
			at = 0.36,
			y = 1.2,
		},
		-- On every enemy in the sand.
		burst = { { "burst", "ScoBurst", P.pop(0.6, 0.7, { lean = 0.7 }) }, seconds = 0.5, at = 0.05 },
	},
})
