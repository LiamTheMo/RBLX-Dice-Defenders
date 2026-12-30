--!strict
-- S12 Tiamat (Exclusive, the Odyssey Pass): the first sea and the mother of dragons: teal sea glass, violet, gold horns, white foam. A wave rolls
-- along the road, an egg hatches water dragons, sea serpents strike down, the road turns into a whirl, and she rises herself (sheet:
-- Assets/Models/Dice/_overhaul_v3/uruk/S12_die.png; props: tools/dice_props/S12.py).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- The two waves that part when she arrives: side 1 stands on the viewer's left and curls inwards.
local function part(side: number)
	return keys({
		{ 0.08, { x = side * 2, y = FLOOR - 4, z = 0.6, s = 0.35 } },
		{ 0.34, { x = side * 4.6, y = FLOOR, s = 0.72 }, "back" },
		{ 0.7, { x = side * 5.6 }, "line" },
		{ 1, { x = side * 7.5, y = FLOOR - 4.5, s = 0.6 }, "in" },
	}, 0.05, 0.86)
end

-- The seas that rise beside her in the ultimate.
local function swell(side: number)
	return keys({
		{ 0.04, { x = side * 13, y = -9, z = 2.5, s = 1 } },
		{ 0.34, { x = side * 9.5, y = 0, s = 1.25 }, "back" },
		{ 0.5, { x = side * 8.5 }, "inout" },
		{ 0.58, { x = side * 5.4, roll = side * -0.16 }, "in" },
		{ 0.84, { x = side * 5, roll = side * -0.1 }, "line" },
		{ 1, { y = -9 }, "in" },
	}, 0.05, 0.88)
end

return PropBuild.die({
	id = "S12",
	name = "Tiamat",
	palette = { cool = "#0B6E74", hot = "#D9FFFA", mid = "#2FE0D2" },
	moveBeats = { brood = { 7, 2 }, deluge = { 3 }, maelstrom = { 5, 6 }, serpents = { 4 }, tide = { 1, 6 } },
	fx = { chip = "Bubble", star = "Star8", mote = "Sparkle4" },
	ability = { "tide", "drake", "deluge", "serpents", "maelstrom", "splash", "brood" },
	beats = {
		-- Her golden horns; a ribbon of star-water winds round the die, foam lies at its foot.
		idle = {
			{ "horns", "TiaHorns", hover({ y = 0 }, { nod = 0.012 }) },
			{ "stream", "TiaStream", hover({ y = 0, s = 0.96 }, { laps = 1, bob = 0.1, beats = 2 }) },
			{ "foot", "TiaFoot", hover({ y = FLOOR, s = 0.88 }, { turn = 0.05, beats = 2 }) },
			seconds = 9,
		},
		-- A whirlpool opens in the floor, two waves part, water shoots up and carries the die.
		summon = (function()
			local l, r = P.pair("TiaWaveL", "TiaWaveR", part)
			return {
				{ "pool", "TiaPool", P.spread(FLOOR, 0.15, 0.9, { turn = -2.4 }) },
				l,
				r,
				{
					"jet",
					"TiaJet",
					keys({
						{ 0.14, { y = FLOOR - 1, s = 0.7, sy = 0.2 } },
						{ 0.36, { y = FLOOR, s = 1.05, sy = 1.3 }, "back" },
						{ 0.6, { sy = 0.9 }, "line" },
						{ 0.85, { y = FLOOR - 1, sy = 0.1 }, "in" },
					}, 0.06, 0.85),
				},
				seconds = 1.6,
				at = 0.3,
			}
		end)(),
		-- A sea dragon closes its ring round the die, her star lights up in it.
		merge = {
			{
				"ring",
				"TiaRing",
				keys({
					{ 0, { y = 2.4, z = 0.8, lean = 0.5, roll = 3.4, s = 0.35 } },
					{ 0.5, { roll = 0.12, s = 0.86 } },
					{ 0.62, { roll = 0 }, "inout" },
					{ 1, { y = 2.9, s = 0.92 }, "line" },
				}, 0.08, 0.8),
			},
			{
				"star",
				"TiaStar",
				keys({
					{ 0.44, { y = 3.4, z = -0.6, lean = 0.5, s = 0.15, roll = -1.2 } },
					{ 0.6, { s = 1.15, roll = 0 }, "back" },
					{ 1, { y = 3.9, s = 0.9 }, "line" },
				}, 0.1, 0.75),
			},
			seconds = 1.15,
			at = 0.5,
			y = 3,
		},
		flight = {
			{ "fang", "TiaFang", P.shot(0.7, 5), { ribbon = { 0.6, 0.26 } } },
			seconds = 0.45,
			kind = "aim",
		},
		hit = { { "splash", "TiaSplash", P.pop(0.4, 0.62, { lean = 0.7 }) }, seconds = 0.4 },
		-- One tall wave rolls along the whole row, from the viewer's left to the right.
		tide = {
			{
				"wave",
				"TiaWaveL",
				keys({
					{ 0, { x = 14, y = -5, s = 0.9 } },
					{ 0.22, { x = 8, y = 0, s = 1.12 }, "back" },
					{ 0.4, { x = 2.5, roll = 0.04 }, "line" },
					{ 0.72, { x = -7, s = 1.05, roll = -0.06 }, "line" },
					{ 1, { x = -14, y = -5.5, s = 0.85, roll = -0.2 }, "in" },
				}, 0.06, 0.88),
				GROUND,
			},
			seconds = 1.35,
			at = 0.38,
			y = 1.2,
		},
		-- One water dragon, from the die to an enemy.
		drake = {
			{
				"drake",
				"TiaDrake",
				keys({
					{ 0, { s = 0.35, roll = 0.7 } },
					{ 0.25, { s = 0.95, roll = -0.35 }, "back" },
					{ 0.6, { roll = 0.4 }, "inout" },
					{ 1, { roll = 0, s = 0.85 }, "line" },
				}, 0.05, 0.999),
				{ ribbon = { 0.5, 0.22 } },
			},
			seconds = 0.5,
			at = 0.96,
			kind = "aim",
		},
		-- Ultimate: the sea stands up on both sides, she rises behind the road, throws back her head and lets it fall.
		deluge = (function()
			local l, r = P.pair("TiaWaveL", "TiaWaveR", swell, GROUND)
			return {
				{
					"mother",
					"TiaMother",
					keys({
						{ 0.08, { y = -19, z = 5.5, yaw = 0.7, lean = 0, s = 1.05 } },
						{ 0.38, { y = 1.5, yaw = -0.25, s = 1.12 }, "back" },
						{ 0.5, { lean = -0.2, y = 2.6, yaw = 0 }, "inout" },
						{ 0.6, { lean = 0.3, y = 1.2 }, "in" },
						{ 0.86, { lean = 0.2 }, "line" },
						{ 1, { y = -19 }, "in" },
					}, 0.05, 0.9),
					GROUND,
				},
				l,
				r,
				{
					"foam",
					"TiaPool",
					keys({
						{ 0.5, { y = 0.15, s = 0.4 } },
						{ 0.72, { s = 1.9, yaw = -1.4 } },
						{ 1, { s = 2, yaw = -2, y = -0.3 }, "line" },
					}, 0.06, 0.65),
					GROUND,
				},
				seconds = 2.6,
				at = 0.6,
				y = 1.5,
			}
		end)(),
		-- Evolution 1: a sea serpent strikes down on every marked enemy.
		serpents = {
			{
				"serpent",
				"TiaSerpent",
				keys({
					{ 0, { x = -5, y = 9, z = 0.8, lean = 0.15, roll = 0.5, s = 0.5 } },
					{ 0.42, { x = 0, y = 0.4, z = 0, roll = 0, s = 0.85 }, "in" },
					{ 0.5, { y = 0.7, sy = 0.93 } },
					{ 0.75, { sy = 1 }, "line" },
					{ 1, { y = -4, s = 0.75 }, "in" },
				}, 0.08, 0.8),
			},
			{ "splash", "TiaSplash", P.pop(0.6, 0.85, { at = 0.38, lean = 0.7 }) },
			seconds = 0.75,
			at = 0.42,
		},
		-- Evolution 2: the road turns into one whirl that drags everyone to its middle.
		maelstrom = {
			{
				"whirl",
				"TiaWhirl",
				keys({
					{ 0, { y = -0.6, s = 0.2, yaw = 1.5 } },
					{ 0.3, { y = 0.05, s = 1.05, yaw = -1.2 } },
					{ 0.78, { s = 0.95, yaw = -5.2 }, "line" },
					{ 1, { y = -0.8, s = 0.35, yaw = -7.6 }, "in" },
				}, 0.06, 0.85),
				GROUND,
			},
			{ "jet", "TiaJet", P.rise(-1, 0.2, 1.15, { at = 0.5, turn = 1 }), GROUND },
			seconds = 1.7,
			at = 0.4,
			fx = "pull",
			y = 1,
		},
		-- On every enemy one of the big scenes hits.
		splash = {
			{ "splash", "TiaSplash", P.pop(0.6, 0.85, { lean = 0.7 }) },
			seconds = 0.5,
			at = 0.05,
		},
		-- Merge ability: a violet egg closes round the die, shakes, and its top flies off.
		brood = {
			{
				"low",
				"TiaEggLow",
				keys({
					{ 0, { y = FLOOR - 2, s = 0.5 } },
					{ 0.18, { y = FLOOR, s = 1.16, roll = 0.08 }, "back" },
					{ 0.24, { roll = -0.08 } },
					{ 0.3, { roll = 0.05 } },
					{ 0.36, { roll = 0, sy = 0.92 } },
					{ 0.46, { sy = 1 }, "back" },
					{ 1, { y = FLOOR - 1.2 }, "in" },
				}, 0.05, 0.8),
			},
			{
				"top",
				"TiaEggTop",
				keys({
					{ 0, { y = 6, s = 0.5 } },
					{ 0.18, { y = FLOOR + 3.9, s = 1.16, roll = 0.08 }, "in" },
					{ 0.24, { roll = -0.08 } },
					{ 0.3, { roll = 0.05, y = FLOOR + 3.9 } },
					{ 0.6, { x = -2.6, y = 6.8, z = 1.2, roll = -0.9, lean = -0.35 } },
					{ 1, { x = -4.2, y = 4.5, roll = -1.7 }, "in" },
				}, 0.05, 0.75),
			},
			seconds = 1.1,
			at = 0.33,
			y = 2.4,
		},
	},
})
