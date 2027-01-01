--!strict
-- C22 Reed Boatman: brown river with pale foam and cyan light, reeds and cattails, a boat of bundled reed on its own wave
-- (sheet: Assets/Models/Dice/_overhaul_v3/uruk/C22_die.png; props: tools/dice_props/C22.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

return PropBuild.die({
	id = "C22",
	name = "Reed Boatman",
	palette = { cool = "#15879A", hot = "#E0FCFF", mid = "#40E4F5" },
	moveBeats = { tide = { 2, 3 }, wake = { 1, 3 } },
	fx = { chip = "Chip", star = "Star4" },
	ability = { "wake", "tide", "burst" },
	beats = {
		idle = {
			{ "pond", "BotPond", hover({ y = FLOOR, s = 0.86 }, { turn = 0.04, beats = 2 }) },
			seconds = 6,
		},
		summon = {
			{ "splash", "BotSplash", P.rise(FLOOR - 3, FLOOR, 0.86, { turn = 0.2 }) },
			seconds = 1.2,
			at = 0.3,
		},
		merge = {
			{ "sign", "BotSign", P.pop(5.7, 0.66, { lean = 0.4, at = 0.2, z = 0.4 }) },
			{ "halo", "BotHalo", P.spread(FLOOR, 0.3, 0.92, { turn = 1.2 }) },
			seconds = 1.15,
			at = 0.36,
			y = 5.2,
		},
		flight = { { "spear", "BotSpear", P.shot(0.56, 0), { ribbon = { 0.4, 0.22 } } }, seconds = 0.4, kind = "aim" },
		hit = { { "burst", "BotBurst", P.pop(0.4, 0.5, { lean = 0.7 }) }, seconds = 0.4 },
		-- The boat runs through the row on its bow wave.
		wake = {
			{
				"boat",
				"BotWake",
				keys({
					{ 0, { x = 12, y = -1.4, yaw = math.pi / 2, s = 0.72 } },
					{ 0.2, { x = 7, y = 0, pitch = 0.06 } },
					{ 0.75, { x = -7, pitch = -0.04 }, "line" },
					{ 1, { x = -13, y = -1 }, "line" },
				}, 0.08, 0.78),
				GROUND,
			},
			seconds = 1.05,
			at = 0.42,
			y = 1.5,
		},
		-- Merge: the river rises over the road.
		tide = {
			{
				"river",
				"BotTide",
				keys({
					{ 0, { x = 14, y = -1.8, s = 0.95, sy = 0.4 } },
					{ 0.4, { x = 1.5, y = 0, sy = 1.25 } },
					{ 0.8, { x = -1.5, sy = 1.05 }, "line" },
					{ 1, { x = -3, y = -1.8, sy = 0.5 }, "in" },
				}, 0.08, 0.84),
				GROUND,
			},
			seconds = 1.4,
			at = 0.36,
			y = 1.2,
		},
		-- On every enemy the water hits.
		burst = { { "burst", "BotBurst", P.pop(0.8, 0.7, { lean = 0.7 }) }, seconds = 0.5, at = 0.05 },
	},
})
