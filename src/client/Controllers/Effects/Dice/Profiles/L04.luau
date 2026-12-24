--!strict
-- L04 Dream Rail: night train on a ring track, tunnel gate, dream bubble, signal clock and the ghost express
-- (props: tools/dice_props/L04.py, mockup: Assets/Models/Dice/_overhaul_v3/W2/L04_Dream_Rail/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2
-- Wheel rolls in from one side.
local function roll(side: number)
	return keys({
		{ 0, { x = side * 5.5, y = 0, z = -0.6, roll = side * 6, s = 0.9 } },
		{ 0.45, { x = side * 2.5, roll = 0, s = 1 }, "in" },
		{ 0.6, { x = side * 3 } },
		{ 1, { x = side * 2.9, y = 0.3, roll = -side * 0.6 } },
	})
end
-- The train pulls out of the die and runs down the lane.
local function run(s: number, from: number, to: number)
	return keys(
		{
			{ 0, { y = FLOOR + 0.2, z = from, s = s * 0.8 } },
			{ 0.25, { z = from + (to - from) * 0.12, s = s }, "in" },
			{ 1, { z = to }, "line" },
		},
		0.08,
		0.8
	)
end

return PropBuild.die({
	id = "L04",
	name = "Dream Rail",
	palette = { cool = "#174F88", hot = "#DAFAFF", mid = "#46E5E7" },
	muzzleOffset = { 0, 1.9, -2.03 },
	moveBeats = { doze = { 7 }, fullbeam = { 9, 10 }, line = { 1, 2, 3, 4 }, sync = { 8 }, train = { 5, 6 } },
	fx = { chip = "Bubble", star = "Star4", mote = "Sparkle4" },
	ability = {
		"line_open",
		"line_cell",
		"line_held",
		"line_break",
		"train",
		"train_hit",
		"doze",
		"sync",
		"fullbeam",
		"fullbeam_hit",
	},
	beats = {
		idle = {
			{ "ring", "RailRing", hover({ y = FLOOR, s = 1.02 }, {}) },
			{ "loco", "RailLoco", hover({ y = FLOOR + 0.15, yaw = QUARTER, s = 0.62 }, { orbit = 3.45, laps = 1 }) },
			{
				"bubble",
				"RailBubble",
				hover({ x = -2, y = 3.1, z = 1.4, s = 0.34 }, { bob = 0.25, laps = 1, beats = 2 }),
			},
			seconds = 6,
		},
		-- The tunnel rises behind, the loco steams out of it.
		summon = {
			{ "tunnel", "RailTunnel", P.rise(-9, FLOOR, 0.88, { z = 2.6 }) },
			{ "ring", "RailRing", P.spread(FLOOR, 0.3, 1.02, { turn = 1 }) },
			{
				"loco",
				"RailLoco",
				keys({
					{ 0.3, { y = FLOOR + 0.15, z = 3, s = 0.5 } },
					{ 0.75, { z = -3.6, s = 0.85 } },
					{ 1, { z = -4 }, "line" },
				}),
			},
			seconds = 1.1,
		},
		merge = {
			{ "left", "RailWheel", roll(1) },
			{ "right", "RailWheel", roll(-1) },
			{ "ring", "RailRing", P.spread(FLOOR, 0.6, 1.2, { at = 0.4, turn = 1.5 }) },
			seconds = 0.9,
		},
		flight = { { "loco", "RailLoco", P.shot(0.62, 0, { y = -0.6 }) }, seconds = 0.4, kind = "aim" },
		hit = { { "wheel", "RailWheel", P.pop(0.8, 0.55, { z = -0.8 }) }, seconds = 0.4 },
		line_open = {
			{
				"track",
				"RailTrack",
				keys({
					{ 0, { y = FLOOR, yaw = QUARTER, sx = 1, sz = 0.05 } },
					{ 0.5, { sz = 1.15 } },
					{ 1, { sz = 1.2 }, "line" },
				}),
			},
			{ "clock", "RailClock", P.pop(1.4, 0.7, { z = 2.2 }) },
			seconds = 0.9,
		},
		line_cell = { { "ring", "RailRing", P.spread(FLOOR, 0.3, 0.75, { turn = 1 }) }, seconds = 0.7, fx = "rise" },
		line_held = {
			{ "ring", "RailRing", hover({ y = FLOOR + 0.05, s = 0.78 }, { turn = 0.15 }) },
			loop = true,
			seconds = 1.8,
		},
		line_break = {
			{
				"wheel",
				"RailWheel",
				keys(
					{ { 0, { y = 0.6, s = 0.6 } }, { 1, { x = 2.4, y = -1.2, roll = -2.5, s = 0.5 }, "in" } },
					0.1,
					0.5
				),
			},
			seconds = 0.6,
		},
		train = {
			{ "train", "RailTrain", run(1, 2, -20) },
			{
				"track",
				"RailTrack",
				keys({ { 0, { y = FLOOR, z = -6, sz = 0.2 } }, { 0.3, { z = -8, sz = 1.7 } }, { 1, {} } }, 0.08, 0.8),
			},
			kind = "lane",
			seconds = 1.1,
			fx = "none",
		},
		train_hit = { { "wheel", "RailWheel", P.pop(0.9, 0.75, { z = -0.8, turn = 0 }) }, seconds = 0.45 },
		doze = {
			{
				"bubble",
				"RailBubble",
				keys(
					{
						{ 0, { y = 0.4, s = 0.2 } },
						{ 0.25, { y = 1.1, s = 1 }, "back" },
						{ 0.8, { y = 1.4, yaw = 1.2, s = 1.04 }, "line" },
						{ 1, { s = 1.3 } },
					},
					0.08,
					0.85
				),
			},
			seconds = 1.5,
			fx = "rise",
		},
		sync = {
			{
				"clock",
				"RailClock",
				keys({
					{ 0, { y = 0.6, z = 2, roll = -2, s = 0.5 } },
					{ 0.45, { y = 0.9, roll = 0, s = 1 }, "back" },
					{ 1, { roll = 0.5 }, "line" },
				}),
			},
			{ "ring", "RailRing", P.spread(FLOOR, 0.4, 1.15, { turn = 2 }) },
			seconds = 0.8,
		},
		-- Ultimate: the gate opens over the die and the express tears down the lane.
		fullbeam = {
			{
				"tunnel",
				"RailTunnel",
				keys(
					{ { 0, { y = -7, z = 1.5, s = 1.1 } }, { 0.3, { y = FLOOR }, "back" }, { 1, { y = FLOOR - 0.2 } } },
					0.08,
					0.8
				),
			},
			{ "train", "RailTrain", run(2.1, 6, -28) },
			{
				"track",
				"RailTrack",
				keys(
					{ { 0, { y = FLOOR, z = -4, s = 1.6, sz = 0.1 } }, { 0.3, { z = -10, sz = 1.3 } }, { 1, {} } },
					0.08,
					0.8
				),
			},
			kind = "lane",
			seconds = 0.65,
			fx = "none",
		},
		fullbeam_hit = { { "wheel", "RailWheel", P.pop(1, 1.1, { z = -0.8 }) }, seconds = 0.4 },
	},
})
