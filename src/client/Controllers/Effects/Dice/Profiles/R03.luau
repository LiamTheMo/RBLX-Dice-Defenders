--!strict
-- R03 Mini Borru: a ring of crimson drones, spiked mandibles, stinger dart, biting jaws and a glowing hive floor
-- (props: tools/dice_props/R03.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/R03_Swarmer/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function mandible(side: number)
	return keys({
		{ 0, { x = side * 3.4, y = 0.2, roll = side * 0.5, s = 0.84 } },
		{ 0.45, { x = side * 0.2, roll = 0, s = 1.05 }, "in" },
		{ 0.6, { x = side * 0.60 } },
		{ 1, { x = side * 1.10, s = 1.10 } },
	})
end

local function jaws(s: number)
	return keys(
		{ { 0, { y = 3.2, s = s * 0.8 } }, { 0.45, { y = 1.2, s = s }, "in" }, { 0.6, { y = 1.5 } }, { 1, { y = 2 } } },
		0.08,
		0.65
	),
		keys({
			{ 0, { y = -2.6, s = s * 0.8 } },
			{ 0.45, { y = -0.9, s = s }, "in" },
			{ 0.6, { y = -1.1 } },
			{ 1, { y = -1.5 } },
		}, 0.08, 0.65)
end
local UP, LOW = jaws(0.62)
local BIG_UP, BIG_LOW = jaws(0.95)
-- A drone that dives in and drills through.
local function dive(x: number, at: number)
	return keys({
		{ at, { x = x, y = 4, z = 4, lean = -0.6, s = 0.5 } },
		{ at + 0.4, { x = 0, y = 0.4, z = -0.4, lean = -0.2, s = 0.75 }, "in" },
		{ 1, { x = -x * 0.4, y = 0, z = -2.5 } },
	}, 0.08, 0.65)
end
local function orbit(phase: number)
	return hover({ y = 0.4, s = 0.5 }, { orbit = 3.6, laps = 1, bob = 0.25, beats = 3, phase = phase })
end

return PropBuild.die({
	id = "R03",
	name = "Mini Borru",
	palette = { cool = "#6E212C", hot = "#F9C9CB", mid = "#E74D51" },
	muzzleOffset = { 0, 2, -1.98 },
	moveBeats = { brood = { 1, 2 }, colony = { 5, 6 }, frenzy = { 4 }, gnaw = { 3 }, hatch = { 7 } },
	fx = { chip = "Chip", star = "Star4" },
	ability = { "brood", "brood_bite", "gnaw", "frenzy", "colony", "colony_bite", "hatch" },
	beats = {
		idle = {
			{ "one", "SwmDrone", orbit(0) },
			{ "two", "SwmDrone", orbit(1 / 3) },
			{ "three", "SwmDrone", orbit(2 / 3) },
			seconds = 3.6,
		},
		summon = {
			{ "hive", "SwmHive", P.spread(FLOOR, 0.2, 1.5, { turn = 0.5 }) },
			{
				"drone",
				"SwmDrone",
				keys({
					{ 0, { y = 7, lean = -math.pi / 2, s = 0.9 } },
					{ 0.35, { y = 3.2, yaw = 3 }, "in" },
					{ 1, { y = 3.4, yaw = 7, lean = 0 } },
				}, 0.08, 0.75),
			},
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("SwmMandL", "SwmMandR", mandible)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "dart", "SwmDart", P.shot(0.7, 5) }, seconds = 0.4, kind = "aim" },
		hit = { { "upper", "SwmJawU", UP }, { "lower", "SwmJawL", LOW }, seconds = 0.4 },
		brood = { { "one", "SwmDrone", dive(3, 0) }, { "two", "SwmDrone", dive(-3, 0.12) }, seconds = 0.4 },
		brood_bite = { { "upper", "SwmJawU", UP }, { "lower", "SwmJawL", LOW }, seconds = 0.25 },
		gnaw = { { "upper", "SwmJawU", BIG_UP }, { "lower", "SwmJawL", BIG_LOW }, seconds = 0.4 },
		frenzy = {
			{ "one", "SwmDrone", orbit(0) },
			{ "two", "SwmDrone", orbit(0.5) },
			{ "hive", "SwmHive", hover({ y = FLOOR, s = 1.2 }, {}) },
			loop = true,
			seconds = 0.8,
		},
		colony = {
			{ "hive", "SwmHive", P.spread(FLOOR, 0.3, 1.7, { turn = 0.5 }) },
			{ "drone", "SwmDrone", P.rise(0, 5, 1.1, { turn = 6 }) },
			seconds = 0.6,
		},
		colony_bite = {
			{ "one", "SwmDrone", dive(3, 0) },
			{ "upper", "SwmJawU", BIG_UP },
			{ "lower", "SwmJawL", BIG_LOW },
			seconds = 0.4,
		},
		hatch = {
			{ "hive", "SwmHive", P.pop(FLOOR, 0.9, { turn = 0.4 }) },
			{ "drone", "SwmDrone", P.rise(-1.5, 3, 0.7, { turn = 3 }) },
			seconds = 0.55,
			fx = "rise",
		},
	},
})
