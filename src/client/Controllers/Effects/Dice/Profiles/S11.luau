--!strict
-- S11 Ereshka: queen below: dark stone, silver and pale blue fire: doors with owls, gates that lock, a bell over the road, ash that rolls round
-- (sheet: Assets/Models/Dice/_overhaul_v3/uruk/S11_die.png; props: tools/dice_props/S11.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- The two leaves of her door rise shut and swing open.
local function leaf(side: number)
	return keys({
		{ 0, { x = 0, y = FLOOR - 7, z = 0.6, yaw = 0, s = 0.84 } },
		{ 0.24, { y = FLOOR }, "back" },
		{ 0.32, {}, "line" },
		{ 0.52, { x = side * 1.6, yaw = side * 0.75 }, "back" },
		{ 1, { x = side * 2, yaw = side * 0.95 }, "line" },
	}, 0.05, 0.74)
end

-- Two keys turn into each other over the die.
local function turned(side: number)
	return keys({
		{ 0, { x = side * 7, y = 4.2, lean = 0.3, roll = side * -1.2, s = 0.6 } },
		{ 0.36, { x = side * 2, y = 4, roll = side * -1.5, s = 0.88 }, "in" },
		{ 0.46, { x = side * 2.4 } },
		{ 0.62, { x = side * 2.05, roll = side * -1.45 }, "inout" },
		{ 1, { y = 4.2 }, "line" },
	}, 0.1, 0.8)
end

-- An owl stoops on the row and climbs away.
local function stoop(side: number, at: number, z: number, s: number)
	return keys({
		{ at, { x = side * 11, y = 12, z = z + 4, yaw = side * 0.7, lean = -0.35, roll = side * 0.5, s = s * 0.6 } },
		{ at + 0.4, { x = side * 3, y = 4.4, z = z, yaw = side * 0.25, lean = 0.1, roll = 0, s = s }, "in" },
		{ at + 0.52, { x = side * 1.6, y = 4.8 } },
		{ at + 0.78, { x = side * -7, y = 13, z = z + 2, yaw = side * 0.8, lean = 0.4, roll = side * 0.4 }, "in" },
	}, 0.12, 0.8)
end

return PropBuild.die({
	id = "S11",
	name = "Ereshka",
	palette = { cool = "#1B6E8C", hot = "#E0FCFF", mid = "#40E4F5" },
	moveBeats = { dust = { 5, 6 }, lock = { 1, 6 }, owls = { 4, 6 }, sevenlocks = { 3 }, toll = { 2, 6 } },
	fx = { chip = "Chip", star = "Star8", mote = "Sparkle4" },
	ability = { "lock", "toll", "sevenlocks", "owls", "dust", "burst" },
	beats = {
		idle = {
			{ "flames", "EreFlames", hover({ y = FLOOR + 1.6, s = 0.94 }, { turn = 0.22, bob = 0.3, beats = 2 }) },
			{ "plumes", "ErePlumes", hover({ y = FLOOR, s = 0.96 }, { turn = -0.06, beats = 1 }) },
			seconds = 9,
		},
		summon = (function()
			local l, r = P.pair("EreDoorL", "EreDoorR", leaf)
			return { l, r, { "glow", "EreGlow", P.spread(FLOOR, 0.2, 0.95, { at = 0.3 }) }, seconds = 1.8, at = 0.36 }
		end)(),
		-- Her mark over the two keys: a winged key under a moon that holds a flame.
		merge = (function()
			local l, r = P.pair("EreKey", "EreKey", turned)
			return {
				l,
				r,
				{
					"sign",
					"EreSign",
					keys({
						{ 0.38, { y = 4.6, z = 0.7, lean = 0.5, s = 0.3 } },
						{ 0.56, { y = 7, s = 0.94 }, "back" },
						{ 1, { y = 7.3, s = 0.9 }, "line" },
					}, 0.1, 0.8),
				},
				{ "wave", "EreWave", P.spread(FLOOR, 0.2, 0.74, { at = 0.36, turn = 0.8 }) },
				seconds = 1.25,
				at = 0.38,
				y = 4,
			}
		end)(),
		flight = {
			{ "feather", "EreFeather", P.shot(0.72, 3), { ribbon = { 0.55, 0.26 } } },
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "burst", "EreBurst", P.pop(0.4, 0.6, { lean = 0.7 }) }, seconds = 0.4 },
		-- One gate stands up in the road, a lock as big as a man falls shut on it.
		lock = {
			{
				"gate",
				"EreGate",
				keys({
					{ 0, { y = -9, z = -3, s = 1.05 } },
					{ 0.24, { y = 0 }, "back" },
					{ 0.48, { y = -0.25 }, "in" },
					{ 0.54, { y = 0 } },
					{ 0.84, {}, "line" },
					{ 1, { y = -9 }, "in" },
				}, 0.04, 0.9),
				GROUND,
			},
			{
				"lock",
				"EreLock",
				keys({
					{ 0.2, { y = 13, z = -4, s = 1.1 } },
					{ 0.46, { y = 3 }, "in" },
					{ 0.54, { y = 3.5, s = 1.2 } },
					{ 0.64, { y = 3.3, s = 1.1 }, "inout" },
					{ 0.84, {}, "line" },
					{ 1, { y = -6 }, "in" },
				}, 0.05, 0.9),
				GROUND,
			},
			{ "glow", "EreGlow", P.spread(0.05, 0.3, 1.1, { at = 0.45, z = -2 }), GROUND },
			seconds = 1.6,
			at = 0.46,
			y = 3,
		},
		-- Merge: the bell of the house below swings over the road; its sound runs out over the floor.
		toll = {
			{
				"bell",
				"EreBell",
				keys({
					{ 0, { x = 0, y = 19, z = 1, roll = 0.5, s = 0.95 } },
					{ 0.2, { y = 9.6, roll = 0.55 }, "back" },
					{ 0.36, { roll = -0.5 }, "inout" },
					{ 0.56, { roll = 0.42 }, "inout" },
					{ 0.76, { roll = -0.26 }, "inout" },
					{ 1, { y = 12, roll = 0.1 }, "inout" },
				}, 0.08, 0.8),
				GROUND,
			},
			{
				"stand",
				"EreStand",
				keys({
					{ 0, { y = -11, z = 1, s = 1 } },
					{ 0.2, { y = 0.3 }, "back" },
					{ 0.76, {}, "line" },
					{ 1, { y = -8 }, "in" },
				}, 0.05, 0.8),
				GROUND,
			},
			{ "near", "EreWave", P.spread(0.08, 0.3, 1.2, { at = 0.3, turn = 0.5 }), GROUND },
			{ "far", "EreWave", P.spread(0.08, 0.3, 1.5, { at = 0.5, turn = -0.5 }), GROUND },
			seconds = 1.7,
			at = 0.3,
			y = 2,
		},
		-- Ultimate: seven gates stand up round the road, turn once like a lock and drop shut.
		sevenlocks = {
			{
				"gates",
				"EreSeven",
				keys({
					{ 0, { y = -9, yaw = -0.9, s = 1.1 } },
					{ 0.3, { y = 2, s = 1.25 }, "back" },
					{ 0.54, { yaw = 0 }, "inout" },
					{ 0.62, { y = 0, s = 1.08 }, "in" },
					{ 0.66, { y = 0.4 } },
					{ 0.7, { y = 0 }, "in" },
					{ 0.88, {}, "line" },
					{ 1, { y = -8 }, "in" },
				}, 0.05, 0.9),
				GROUND,
			},
			{ "glow", "EreGlow", P.spread(0.05, 0.5, 2.1, { at = 0.61, turn = 0.2 }), GROUND },
			seconds = 2.4,
			at = 0.62,
			y = 1.5,
		},
		-- Evolution 1: two owls stoop, one after the other.
		owls = {
			{ "first", "EreOwl", stoop(1, 0, -1, 0.95), GROUND },
			{ "second", "EreOwl", stoop(-1, 0.2, 1, 0.8), GROUND },
			{
				"sweep",
				"EreSweep",
				keys({
					{ 0.26, { y = 0.6, z = -2, lean = 0.5, s = 0.8 } },
					{ 0.5, { s = 1.15 } },
					{ 0.75, { s = 1.3 }, "line" },
				}, 0.15, 0.5),
				GROUND,
			},
			seconds = 1.1,
			at = 0.4,
			y = 2,
		},
		-- Evolution 2: ash rolls round them and closes in.
		dust = {
			{
				"dust",
				"EreDust",
				keys({
					{ 0, { y = -0.6, yaw = 0, s = 1.3, sy = 0.5 } },
					{ 0.35, { y = 0, yaw = 1.7, s = 1.1, sy = 1.15 } },
					{ 0.7, { yaw = 3.6, s = 0.82, sy = 1.3 }, "line" },
					{ 1, { yaw = 5, s = 0.5, sy = 0.8 }, "line" },
				}, 0.15, 0.7),
				GROUND,
			},
			seconds = 1.5,
			at = 0.45,
			fx = "pull",
			y = 2,
		},
		-- On every enemy one of the big scenes hits.
		burst = {
			{ "burst", "EreBurst", P.pop(0.6, 0.8, { lean = 0.7, turn = 0 }) },
			seconds = 0.5,
			at = 0.05,
		},
	},
})
