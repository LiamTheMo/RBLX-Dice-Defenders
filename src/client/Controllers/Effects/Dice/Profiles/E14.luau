--!strict
-- E14 Storm Bird: blue feathers with white tips, white lightning; a gust with a bolt in it, great wings that beat over a strike
-- (sheet: Assets/Models/Dice/_overhaul_v3/uruk/E14_die.png; props: tools/dice_props/E14.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- Great wings open over the row, lift and beat down once.
local function beat(side: number)
	return keys({
		{ 0, { x = side * 0.5, y = 7, z = 2.4, roll = side * 0.35, s = 0.3 } },
		{ 0.26, { y = 8.4, roll = side * 0.1, s = 0.92 }, "back" },
		{ 0.42, { y = 6.8, roll = -side * 0.75 }, "in" },
		{ 0.62, { y = 7.4, roll = -side * 0.45 }, "inout" },
		{ 1, { y = 8.6, roll = -side * 0.2, s = 0.96 }, "line" },
	}, 0.08, 0.72)
end

return PropBuild.die({
	id = "E14",
	name = "Storm Bird",
	palette = { cool = "#0E3A94", hot = "#E0FCFF", mid = "#38A8FF" },
	moveBeats = { squall = { 1, 3 }, stolen = { 2, 3 } },
	fx = { chip = "Chip", star = "Star8" },
	ability = { "squall", "stolen", "strike" },
	beats = {
		idle = {
			{ "ring", "BirRing", hover({ y = FLOOR, s = 0.88 }, { laps = 1, bob = 0.14, beats = 2 }) },
			seconds = 9,
		},
		summon = {
			{ "cloud", "BirCloud", P.pop(7, 0.72, { z = 1 }) },
			{
				"bolt",
				"BirBolt",
				keys({
					{ 0.2, { y = 1.2, z = 0.6, s = 0.5, sx = 0.2 } },
					{ 0.28, { sx = 1.4 } },
					{ 0.4, { sx = 0.7 } },
					{ 0.48, { sx = 1.2 } },
					{ 0.75, { sx = 0.6 }, "line" },
				}, 0.04, 0.6),
			},
			{ "splash", "BirSplash", P.spread(FLOOR, 0.2, 0.95, { at = 0.24 }) },
			seconds = 1.2,
			at = 0.28,
		},
		merge = {
			{ "sign", "BirSign", P.pop(5.8, 0.72, { lean = 0.4, at = 0.2, z = 0.4 }) },
			{ "halo", "BirHalo", P.spread(FLOOR, 0.3, 0.95, { turn = 0.8 }) },
			seconds = 1.2,
			at = 0.36,
			y = 5.4,
		},
		flight = {
			{ "feather", "BirFeather", P.shot(0.66, 0), { ribbon = { 0.55, 0.24 } } },
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "burst", "BirBurst", P.pop(0.4, 0.6, { lean = 0.7 }) }, seconds = 0.4 },
		-- Wind and a bolt race down the row.
		squall = {
			{
				"gust",
				"BirGust",
				keys({
					{ 0, { x = 9, y = 0.9, s = 1.05, sx = 0.4 } },
					{ 0.4, { x = 0.5, sx = 1.15 } },
					{ 1, { x = -8, sx = 0.9 }, "line" },
				}, 0.08, 0.55),
				GROUND,
			},
			seconds = 0.8,
			at = 0.3,
			y = 1.5,
		},
		-- Merge: the great wings beat and the storm comes down.
		stolen = (function()
			local l, r = P.pair("BirWingL", "BirWingR", beat, GROUND)
			return { l, r, seconds = 1.4, at = 0.42, y = 5 }
		end)(),
		-- On every enemy: its own bolt.
		strike = {
			{
				"bolt",
				"BirBolt",
				keys({
					{ 0, { y = 0, s = 0.62, sx = 0.2 } },
					{ 0.14, { sx = 1.4 } },
					{ 0.32, { sx = 0.7 } },
					{ 0.46, { sx = 1.2 } },
					{ 1, { sx = 0.3 }, "line" },
				}, 0.04, 0.5),
				GROUND,
			},
			{ "splash", "BirSplash", P.spread(0.05, 0.15, 0.55), GROUND },
			seconds = 0.6,
			at = 0.12,
		},
	},
})
