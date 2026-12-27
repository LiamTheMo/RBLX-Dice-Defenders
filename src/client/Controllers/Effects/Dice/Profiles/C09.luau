--!strict
-- C09 Kesugo: black feathers with a violet edge, two wings, a stabbing feather ring and a feather whirl
-- (props: tools/dice_props/C09.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/C09_Corvid/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function wing(side: number)
	return keys({
		{ 0, { x = side * 2.4, y = 0.6, roll = side * -0.4, s = 0.88 } },
		{ 0.45, { x = side * 0.3, roll = 0, s = 1.1 }, "in" },
		{ 0.6, { x = side * 0.70 } },
		{ 1, { x = side * 1.20, s = 1.16 } },
	})
end

local function feather(phase: number)
	return hover({ y = 1, lean = -1.1, s = 0.62 }, { orbit = 3.6, laps = 1, bob = 0.35, beats = 2, phase = phase })
end
local function dive(x: number, at: number)
	return keys({
		{ at, { x = x, y = 5, z = 3.5, lean = -0.9, s = 0.8 } },
		{ at + 0.4, { x = 0, y = 0.4, z = 0, s = 1 }, "in" },
		{ 1, { x = -x * 0.3, y = -0.4, z = -1 } },
	}, 0.08, 0.6)
end

-- A crow swoops through the enemy from one side to the other.
local function swoop(side: number, at: number): P.Motion
	return keys({
		{ at, { x = side * 6, y = 7, z = 3, yaw = side * 0.7, lean = 0.4, s = 0.4 } },
		{ at + 0.45, { x = side * 0.5, y = 0.9, z = -0.3, s = 0.52 }, "in" },
		{ 1, { x = -side * 3.6, y = 5, s = 0.42 } },
	}, 0.1, 0.7)
end

return PropBuild.die({
	id = "C09",
	name = "Kesugo",
	palette = { cool = "#1E1E2B", hot = "#E9DCFF", mid = "#8F7FD0" },
	moveBeats = { caw = { 3 }, flock = { 5, 6 }, mark = { 1 }, peck = { 2 }, warn = { 4 } },
	fx = { chip = "PipFeathers", star = "Star4" },
	ability = { "mark", "peck", "caw", "warn", "flock_cast", "flock_dive" },
	beats = {
		idle = {
			{ "one", "CorFeather", feather(0) },
			{ "two", "CorFeather", feather(1 / 3) },
			{ "three", "CorFeather", feather(2 / 3) },
			seconds = 5,
		},
		summon = {
			{
				"whirl",
				"CorWhirl",
				keys({
					{ 0, { y = FLOOR, s = 0.3 } },
					{ 0.4, { s = 1.05, yaw = 5 }, "back" },
					{ 1, { y = -0.8, s = 1.15, yaw = 9 } },
				}, 0.06, 0.65),
			},
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("CorWingL", "CorWingR", wing)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "feather", "CorFeather", P.shot(0.8, 3) }, seconds = 0.4, kind = "aim" },
		hit = { { "ring", "CorRing", P.pull(0, 0.75, 0.3, { turn = 0.5 }) }, seconds = 0.4 },
		mark = {
			{
				"ring",
				"CorRing",
				keys(
					{ { 0, { y = 2, s = 1.1 } }, { 0.35, { y = 0.3, s = 0.6, yaw = 1 }, "in" }, { 1, { yaw = 2.2 } } },
					0.08,
					0.75
				),
			},
			seconds = 0.6,
		},
		peck = { { "one", "CorFeather", dive(2.5, 0) }, { "two", "CorFeather", dive(-2.5, 0.12) }, seconds = 0.42 },
		caw = { { "ring", "CorRing", P.spread(0.4, 0.4, 1.2, { yaw = 0, turn = 0.8 }) }, seconds = 0.55 },
		warn = {
			{
				"left",
				"CorWingL",
				keys({
					{ 0, { x = 1.6, y = 1, s = 0.6, roll = -0.5 } },
					{ 0.4, { s = 1, roll = 0.2 }, "back" },
					{ 1, { roll = 0 } },
				}, 0.08, 0.7),
			},
			{
				"right",
				"CorWingR",
				keys({
					{ 0, { x = -1.6, y = 1, s = 0.6, roll = 0.5 } },
					{ 0.4, { s = 1, roll = -0.2 }, "back" },
					{ 1, { roll = 0 } },
				}, 0.08, 0.7),
			},
			seconds = 0.55,
			fx = "none",
			add = { PropBuild.label("call", 550, "!", "#FFF0A6", "die") },
		},
		-- Ultimate: feathers whirl round the die, then the flock dives.
		flock_cast = {
			{
				"whirl",
				"CorWhirl",
				keys(
					{
						{ 0, { y = FLOOR, s = 0.4 } },
						{ 0.5, { y = -0.6, s = 1.25, yaw = 5 }, "back" },
						{ 1, { y = 1.5, s = 1.1, yaw = 10 } },
					},
					0.08,
					0.7
				),
			},
			{
				"crow",
				"MrgCrow",
				keys(
					{
						{ 0, { y = 0.5, lean = 0.55, s = 0.3 } },
						{ 0.45, { y = 3.6, s = 0.9 }, "back" },
						{ 1, { y = 7, z = -2, s = 0.75 }, "in" },
					},
					0.08,
					0.75
				),
			},
			seconds = 0.7,
		},
		flock_dive = {
			{ "one", "MrgCrow", swoop(1, 0) },
			{ "two", "MrgCrow", swoop(-1, 0.12) },
			seconds = 0.6,
			at = 0.45,
		},
	},
})
