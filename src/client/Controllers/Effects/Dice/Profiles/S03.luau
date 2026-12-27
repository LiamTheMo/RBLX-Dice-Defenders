--!strict
-- S03 Monarch Jino: broken crown, hanging daggers, rune portal with black crystals, gauntlet, chains, shadow knights, crescent cage
-- (props: tools/dice_props/S03.py, mockups: Assets/Models/Dice/_overhaul_v3/W1/S03_Revenant/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function dagger(phase: number)
	return hover({ y = 0.9, s = 0.72 }, { orbit = 3.4, laps = 1, bob = 0.25, beats = 3, phase = phase })
end
local function cage(pose: (number) -> P.Motion, rest: any): any
	local l, r = P.pair("RevCageR", "RevCageL", pose)
	table.insert(rest, 1, r)
	table.insert(rest, 1, l)
	return rest
end
-- A soldier rises from the shadow, strikes and sinks.
local function soldier(x: number, z: number, at: number, s: number)
	return keys({
		{ at, { x = x, y = -5 * s, z = z, s = s } },
		{ at + (1 - at) * 0.4, { y = 0 }, "back" },
		{ at + (1 - at) * 0.6, { lean = -0.25, z = z - 0.8 }, "in" },
		{ 1, { lean = 0, y = -5 * s }, "in" },
	}, 0.08, 0.85)
end

return PropBuild.die({
	id = "S03",
	name = "Monarch Jino",
	palette = { cool = "#291241", hot = "#E1C4F9", mid = "#8B3AEC" },
	moveBeats = {
		chainbolt = { 6, 7 },
		cower = { 4 },
		drain = { 1 },
		march = { 10 },
		muster = { 8, 9, 11, 12 },
		reckon = { 3 },
		rise = { 2 },
		seize = { 5 },
	},
	fx = { chip = "W2ShardA", star = "Star4", mote = "OrbitDiamonds" },
	ability = {
		"drain",
		"rise",
		"reckon",
		"cower",
		"seize",
		"chainbolt",
		"chainbolt_hit",
		"muster",
		"muster_domain",
		"march",
		"muster_army",
		"muster_seize",
	},
	beats = {
		idle = {
			{ "crown", "RevCrown", hover({ y = 3, z = 1.7, s = 0.74 }, { laps = 1, bob = 0.14, beats = 2 }) },
			{ "portal", "RevPortal", hover({ y = FLOOR, s = 0.92 }, { laps = -1 }) },
			{ "dagger_a", "RevDagger", dagger(0) },
			{ "dagger_b", "RevDagger", dagger(1 / 3) },
			{ "dagger_c", "RevDagger", dagger(2 / 3) },
			seconds = 9,
		},
		summon = {
			{ "spikes", "RevSpikes", P.rise(FLOOR - 3, FLOOR, 1.05) },
			{ "portal", "RevPortal", P.spread(FLOOR, 0.2, 1.1, { turn = 1.5 }) },
			{
				"crown",
				"RevCrown",
				keys({
					{ 0.35, { y = 7, s = 1.2 } },
					{ 0.7, { y = 2.8, yaw = 2, s = 0.9 }, "in" },
					{ 1, { s = 0.78, yaw = 2.4 } },
				}),
			},
			seconds = 1.2,
		},
		merge = cage(function(side)
			return keys({
				{ 0, { x = side * 3, y = 0.4, s = 0.8 } },
				{ 0.45, { x = side * 0.2, s = 0.9 }, "in" },
				{ 0.6, {} },
				{ 1, { x = side * 3.4, roll = side * 0.4, s = 0.95 } },
			}, 0.1, 0.7)
		end, {
			{ "star", "RevStar", P.pop(0.8, 1.1, { at = 0.45, z = -2.2 }) },
			{ "portal", "RevPortal", P.spread(FLOOR, 0.4, 1.1, { turn = -2 }) },
			seconds = 0.9,
		}),
		flight = { { "dagger", "RevDagger", P.shot(0.8, 7, { pitch = 1.57 }) }, seconds = 0.4, kind = "aim" },
		hit = { { "star", "RevStar", P.pop(0.8, 0.45, { z = -0.8, roll = 0.4 }) }, seconds = 0.4 },
		drain = {
			{
				"vortex",
				"RevVortex",
				keys({ { 0, { y = 1.4, s = 1.5 } }, { 1, { yaw = 6, s = 0.7 }, "in" } }, 0.15, 0.8),
			},
			{ "crown", "RevCrown", P.pop(3, 1, { turn = 2 }) },
			seconds = 0.7,
			fx = "pull",
		},
		-- The dead enemy's shadow stands up.
		rise = {
			{ "portal", "RevPortal", P.spread(0.05, 0.1, 0.62, { turn = 2 }), GROUND },
			{
				"knight",
				"RevKnight",
				keys({
					{ 0.1, { y = -4, s = 0.72 } },
					{ 0.55, { y = 0 }, "back" },
					{ 1, { y = 0.1, s = 0.76 }, "line" },
				}),
				GROUND,
			},
			seconds = 0.8,
			fx = "rise",
		},
		reckon = {
			{ "star", "RevStar", P.pop(3.2, 0.9) },
			{
				"crown",
				"RevCrown",
				keys({
					{ 0, { y = 2.9, s = 0.8 } },
					{ 0.4, { y = 3.6, yaw = 2, s = 1.3 }, "back" },
					{ 1, { yaw = 4, s = 0.8 } },
				}),
			},
			seconds = 0.6,
		},
		cower = {
			{
				"spikes",
				"RevSpikes",
				keys({ { 0, { y = -3, s = 0.7 } }, { 0.35, { y = 0 }, "back" }, { 1, { yaw = 0.4, s = 0.6 }, "line" } }),
				GROUND,
			},
			{ "portal", "RevPortal", P.spread(0.05, 0.1, 0.65, { turn = -2 }), GROUND },
			seconds = 0.8,
			fx = "rise",
		},
		seize = {
			{
				"fist",
				"RevGauntlet",
				keys({
					{ 0, { y = -5, s = 0.95 } },
					{ 0.35, { y = 0.2, s = 1.05 }, "back" },
					{ 0.7, { y = 0, s = 0.98 }, "line" },
					{ 1, { y = -4 }, "in" },
				}, 0.08, 0.85),
				GROUND,
			},
			{ "portal", "RevPortal", P.spread(0.05, 0.1, 0.7, { turn = 2 }), GROUND },
			seconds = 0.9,
			at = 0.3,
		},
		chainbolt = {
			{
				"chain",
				"RevChain",
				keys({
					{ 0, { y = 0.8, z = -2, yaw = 1.57, s = 0.3 } },
					{ 0.6, { z = -8, s = 1.3, sx = 1.9 }, "in" },
					{ 1, { z = -10 } },
				}, 0.1, 0.7),
			},
			{
				"dagger",
				"RevDagger",
				keys({
					{ 0, { y = 0.8, z = -2, pitch = 1.57, s = 0.8 } },
					{ 0.7, { z = -15, s = 1.2 }, "in" },
					{ 1, { z = -16 } },
				}, 0.1, 0.8),
			},
			seconds = 0.5,
			kind = "lane",
		},
		chainbolt_hit = {
			{
				"chain",
				"RevChain",
				keys({ { 0, { y = 0.8, z = -0.6, roll = 0.5, s = 0.9 } }, { 1, { s = 0.55, roll = 0.2 }, "in" } }),
			},
			{
				"chain_b",
				"RevChain",
				keys({ { 0, { y = 0.8, z = -0.7, roll = -0.5, s = 0.9 } }, { 1, { s = 0.55, roll = -0.2 }, "in" } }),
			},
			seconds = 0.3,
		},
		-- Ultimate: crown and crystal ring rise, knights march down the lane, the cage shuts on the crowd, the domain stays.
		muster = {
			{
				"crown",
				"RevCrown",
				keys({
					{ 0, { y = 3, s = 0.8 } },
					{ 0.45, { y = 4.6, yaw = 1.5, s = 1.7 }, "back" },
					{ 1, { y = 4.9, yaw = 3 }, "line" },
				}),
			},
			{ "spikes", "RevSpikes", P.rise(FLOOR - 4, FLOOR, 1.35, { turn = 0.4 }) },
			{ "portal", "RevPortal", P.spread(FLOOR, 0.3, 1.5, { turn = 2 }) },
			seconds = 0.9,
			fx = "rise",
		},
		muster_domain = {
			{ "crown", "RevCrown", hover({ y = 4, s = 1.25 }, { laps = 1, bob = 0.2, beats = 2 }) },
			{ "portal", "RevPortal", hover({ y = FLOOR + 0.02, s = 1.3 }, { laps = -1 }) },
			{ "vortex", "RevVortex", hover({ y = 0.4, s = 1.05 }, { laps = 2 }) },
			seconds = 6,
			loop = true,
		},
		march = {
			{ "knight", "RevKnight", soldier(0, 0.4, 0, 0.7), GROUND },
			{ "portal", "RevPortal", P.spread(0.05, 0.1, 0.5), GROUND },
			seconds = 0.5,
		},
		muster_army = {
			{
				"knight_a",
				"RevKnight",
				keys({
					{ 0, { y = FLOOR - 4, z = -3, s = 1 } },
					{ 0.25, { y = FLOOR, z = -4 }, "back" },
					{ 1, { z = -15 }, "in" },
				}, 0.05, 0.85),
			},
			{
				"knight_b",
				"RevKnight",
				keys({
					{ 0.08, { x = 2.6, y = FLOOR - 4, z = -1.5, s = 0.85 } },
					{ 0.33, { y = FLOOR, z = -2.5 }, "back" },
					{ 1, { z = -13 }, "in" },
				}, 0.05, 0.85),
			},
			{
				"knight_c",
				"RevKnight",
				keys({
					{ 0.16, { x = -2.6, y = FLOOR - 4, z = -1.5, s = 0.85 } },
					{ 0.4, { y = FLOOR, z = -2.5 }, "back" },
					{ 1, { z = -13 }, "in" },
				}, 0.05, 0.85),
			},
			seconds = 0.9,
			kind = "lane",
		},
		muster_seize = cage(function(side)
			return keys({
				{ 0, { x = side * 6, y = 3, s = 1.2 } },
				{ 0.4, { x = side * 0.3, s = 1.35 }, "in" },
				{ 0.8, { x = 0 }, "line" },
				{ 1, { x = side * 2, s = 1.4 } },
			}, 0.1, 0.8)
		end, {
			{ "star", "RevStar", P.pop(3, 2.2, { at = 0.4 }) },
			{ "spikes", "RevSpikes", P.rise(-5, 0, 1.7, { at = 0.1 }), GROUND },
			seconds = 0.8,
			at = 0.4,
			y = 2.5,
		}),
	},
})
