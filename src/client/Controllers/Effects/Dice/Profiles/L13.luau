--!strict
-- L13 Reefmaw: toothy fish circle the die over a ring of water; bites, a shoal, a riptide, a lagoon and the maw that closes on the lane
-- (props: tools/dice_props/L13.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/L13_Reefmaw/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- The two halves of the maw rise open from `y0`, then snap shut at `snap` (0..1). side = 1 on the viewer's left.
local function jaws(side: number, y0: number, y1: number, s: number, snap: number): P.Motion
	return keys({
		{ 0, { x = side * 0.8 * s, y = y0, roll = side * 0.2, s = s * 0.8 } },
		{ snap * 0.7, { y = y1, roll = side * 0.62, s = s }, "back" },
		{ snap, { x = 0, roll = side * -0.24 }, "in" },
		{ snap + 0.1, { roll = side * -0.17 } },
		{ 1, { y = y0 }, "in" },
	}, 0.08, 0.85)
end

-- A fish swims its circle nose first.
local function swim(phase: number): P.Motion
	local ring = hover({ y = 0.6, yaw = -math.pi / 2, s = 0.5 }, { laps = 1, orbit = 3.9, phase = phase, tilt = 0.7 })
	return function(t)
		local pose = ring(t)
		pose.roll = 0.12 * math.sin(math.pi * 16 * t)
		return pose
	end
end

return PropBuild.die({
	id = "L13",
	name = "Reefmaw",
	palette = { cool = "#0B4F4C", hot = "#E0FFFA", mid = "#2BD6C6" },
	moveBeats = {
		frenzy = { 3 },
		gnaw = { 1 },
		lagoon = { 5 },
		riptide = { 4 },
		shoal = { 2 },
		swallow = { 6, 7 },
	},
	fx = { chip = "Chip", star = "Star4", mote = "Sparkle4" },
	ability = { "gnaw", "shoal", "frenzy", "riptide", "lagoon", "swallow_call", "swallow_bite" },
	beats = {
		idle = {
			{ "water", "ReefWater", hover({ y = FLOOR, s = 0.94 }, { laps = 1 }) },
			{ "fish_a", "ReefFish", swim(0) },
			{ "fish_b", "ReefFish", swim(0.5) },
			seconds = 6,
		},
		summon = {
			{
				"shell",
				"ReefShell",
				keys({
					{ 0, { y = FLOOR - 1.5, z = 0.8, s = 0.5, sy = 0.3 } },
					{ 0.45, { y = FLOOR, s = 1.05, sy = 1 }, "back" },
					{ 1, { y = FLOOR - 0.2 }, "line" },
				}, 0.08, 0.75),
			},
			{ "splash", "ReefSplash", P.rise(FLOOR - 0.5, FLOOR, 1.15, { at = 0.25 }) },
			seconds = 1.2,
			at = 0.35,
		},
		merge = {
			{
				"fish_a",
				"ReefFish",
				keys({
					{ 0, { x = 5, y = 3.4, yaw = math.pi / 2, s = 0.7 } },
					{ 0.45, { x = 1.2, s = 0.95 }, "in" },
					{ 0.6, { x = 0.6, s = 0.4 } },
				}, 0.1, 0.8),
			},
			{
				"fish_b",
				"ReefFish",
				keys({
					{ 0, { x = -5, y = 3.4, yaw = -math.pi / 2, s = 0.7 } },
					{ 0.45, { x = -1.2, s = 0.95 }, "in" },
					{ 0.6, { x = -0.6, s = 0.4 } },
				}, 0.1, 0.8),
			},
			{ "splash", "ReefSplash", P.rise(1.2, 2, 0.9, { at = 0.42 }) },
			seconds = 0.95,
			at = 0.45,
			y = 3.4,
		},
		flight = {
			{ "fish", "ReefShot", P.shot(0.55, 0), { ribbon = { 0.8, 0.2 } } },
			seconds = 0.42,
			kind = "aim",
		},
		hit = {
			{ "splash", "ReefSplash", P.rise(-0.8, 0, 0.36) },
			seconds = 0.4,
		},
		gnaw = {
			{ "maw_l", "ReefMawL", jaws(1, -1.4, 0, 0.62, 0.55), GROUND },
			{ "maw_r", "ReefMawR", jaws(-1, -1.4, 0, 0.62, 0.55), GROUND },
			seconds = 0.45,
			at = 0.55,
			fx = "none",
		},
		shoal = {
			{
				"fish",
				"ReefShot",
				keys({
					{ 0, { x = 4.6, y = 3.4, z = 1.6, yaw = 1.2, pitch = -0.35, s = 0.55 } },
					{ 0.5, { x = 0.6, y = 1, z = -0.2, s = 0.75 }, "in" },
					{ 1, { x = -1.6, y = 0.4, z = -1, s = 0.5 }, "line" },
				}, 0.1, 0.65),
			},
			seconds = 0.5,
			at = 0.48,
		},
		frenzy = {
			{
				"shoal",
				"ReefShoal",
				keys({
					{ 0, { y = 0.4, s = 0.5 } },
					{ 0.35, { y = 0.8, yaw = -1.8, s = 1.05 }, "back" },
					{ 1, { y = 1, yaw = -5 }, "line" },
				}, 0.1, 0.75),
			},
			{ "splash", "ReefSplash", P.rise(FLOOR - 0.5, FLOOR, 1) },
			seconds = 0.9,
			fx = "rise",
		},
		riptide = {
			{
				"wave",
				"ReefWave",
				keys({
					{ 0, { y = -3, z = 9, s = 1.1, sy = 0.5 } },
					{ 0.35, { y = 0, z = 4, s = 1.4, sy = 1.1 } },
					{ 0.8, { z = -4 }, "line" },
					{ 1, { y = -1.5, z = -7, sy = 0.4 }, "line" },
				}, 0.08, 0.82),
				GROUND,
			},
			{ "splash", "ReefSplash", P.rise(-0.5, 0, 1.5, { at = 0.45 }), GROUND },
			seconds = 1.1,
			at = 0.5,
			fx = "pull",
		},
		lagoon = {
			{ "lagoon", "ReefLagoon", hover({ y = 0.05, s = 1.1 }, { turn = 0.15 }), GROUND },
			{
				"fish",
				"ReefFish",
				hover({ y = 0.2, yaw = -math.pi / 2, s = 0.8 }, { laps = 2, orbit = 4.4, tilt = 0.4 }),
				GROUND,
			},
			seconds = 5,
			loop = true,
		},
		-- Tap: the shoal is called together, then the great maw comes up under the lane and shuts.
		swallow_call = {
			{
				"shoal",
				"ReefShoal",
				keys({
					{ 0, { y = 0.5, s = 0.6 } },
					{ 0.5, { y = 2, yaw = -3, s = 1.4 }, "back" },
					{ 1, { y = 6, yaw = -6, s = 0.3 }, "in" },
				}, 0.1, 0.85),
			},
			{ "water", "ReefWater", P.spread(FLOOR, 0.4, 1.5, { turn = 1 }) },
			seconds = 0.9,
			fx = "pull",
			y = 3,
		},
		swallow_bite = {
			{ "maw_l", "ReefMawL", jaws(1, -9, 0.2, 1.75, 0.5), GROUND },
			{ "maw_r", "ReefMawR", jaws(-1, -9, 0.2, 1.75, 0.5), GROUND },
			{ "splash", "ReefSplash", P.rise(-1, 0, 2.6, { at = 0.12 }), GROUND },
			{ "water", "ReefWater", P.spread(0.05, 0.6, 2.4, { at = 0.1, turn = 0.6 }), GROUND },
			seconds = 1.6,
			at = 0.5,
			y = 5,
		},
	},
})
