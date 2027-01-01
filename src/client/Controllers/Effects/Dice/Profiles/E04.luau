--!strict
-- E04 Rangoko: burning ring, flame flower, chasing flame arcs, fireball, lava pool, fire spiral, horned fire wave, flaming spears and nova
-- (props: tools/dice_props/E04.py, mockup: Assets/Models/Dice/_overhaul_v3/W2/E04_Ardent/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function spear(x: number, z: number, at: number)
	return keys({
		{ at, { x = x * 1.8, y = 9, z = z - 1.5, roll = x * 0.12, s = 1 } },
		{ at + 0.35, { x = x, y = 0, z = z, roll = 0 }, "in" },
		{ 1, { y = -0.4 } },
	}, 0.08, 0.7)
end
local function launch(x: number, at: number)
	return keys({
		{ at, { x = x * 0.5, y = 1, z = 0, roll = math.pi, s = 0.7 } },
		{ 1, { x = x * 1.6, y = 12, s = 1.1 }, "in" },
	}, 0.15, 0.7)
end

return PropBuild.die({
	id = "E04",
	name = "Rangoko",
	palette = { cool = "#D73B00", hot = "#FFD33A", mid = "#FF8A00" },
	muzzleOffset = { 0, 2.12, 0 },
	moveBeats = { beast = { 6, 7 }, nova = { 10, 11 }, pool = { 4 }, sky = { 8, 9 }, spiral = { 5 } },
	fx = { chip = "Ember", star = "StarBurst" },
	ability = {
		"detonate",
		"telegraph",
		"fill",
		"pool",
		"spiral",
		"beast",
		"beast_rush",
		"sky",
		"sky_rain",
		"nova",
		"nova_burst",
	},
	extra = { detonationRadius = 10 },
	beats = {
		idle = {
			{ "ring", "ArdRing", hover({ y = FLOOR, s = 1.05 }, { laps = 1 }) },
			{
				"one",
				"ArdBall",
				hover({ y = 1.6, yaw = math.pi / 2, s = 0.42 }, { orbit = 3.3, laps = 2, bob = 0.35, beats = 3 }),
			},
			seconds = 6,
		},
		summon = {
			{ "flower", "ArdFlower", P.spread(FLOOR, 0.15, 0.95, { turn = 0.8 }) },
			{
				"spiral",
				"ArdSpiral",
				keys({
					{ 0.1, { y = FLOOR, s = 0.9, sy = 0.2 } },
					{ 0.6, { yaw = 3, s = 1.5, sy = 1 } },
					{ 1, { y = 0, yaw = 5 }, "line" },
				}),
			},
			seconds = 1,
		},
		merge = {
			{
				"arcs",
				"ArdArcs",
				keys({
					{ 0, { y = 0.8, z = -1.6, lean = 0.4, s = 1.4 } },
					{ 0.45, { roll = 4, s = 0.75 }, "in" },
					{ 0.6, { roll = 5, s = 1 }, "back" },
					{ 1, { roll = 6.5, s = 1.1 }, "line" },
				}),
			},
			{ "flower", "ArdFlower", P.spread(FLOOR, 0.3, 0.9, { at = 0.42, turn = 0.6 }) },
			seconds = 0.9,
		},
		flight = { { "ball", "ArdBall", P.shot(0.75, 3) }, seconds = 0.4, kind = "aim" },
		hit = { { "flower", "ArdFlower", P.spread(-0.5, 0.1, 0.34, { turn = 0.6 }) }, seconds = 0.4 },
		detonate = { { "nova", "ArdNova", P.spread(0.1, 0.15, 1, { turn = 0.5 }), GROUND }, seconds = 0.7, at = 0.1 },
		telegraph = { { "ring", "ArdRing", P.pull(0.1, 1.6, 0.9, { turn = 2 }), GROUND }, seconds = 0.6, fx = "pull" },
		fill = {
			{
				"ring",
				"ArdRing",
				keys({
					{ 0, { y = 0.05, s = 0.5 } },
					{ 0.9, { yaw = 9, s = 1.05 }, "line" },
					{ 1, { yaw = 10, s = 1.15 } },
				}, 0.05, 0.95),
				GROUND,
			},
			seconds = 5.4,
			fx = "none",
		},
		pool = {
			{
				"pool",
				"ArdPool",
				keys({
					{ 0, { y = 0.02, s = 0.2, sy = 0.4 } },
					{ 0.08, { s = 1.02, sy = 1.1 }, "back" },
					{ 0.5, { yaw = 0.25, sy = 0.92 }, "line" },
					{ 0.9, { yaw = 0.45, sy = 1.08 }, "line" },
					{ 1, { s = 0.7, sy = 0.2 } },
				}, 0.02, 0.94),
				GROUND,
			},
			seconds = 4,
			at = 0.05,
			fx = "rise",
		},
		spiral = {
			{
				"spiral",
				"ArdSpiral",
				keys({
					{ 0, { y = -1.8, s = 1.2, sy = 0.3 } },
					{ 0.5, { yaw = 3, s = 1.1, sy = 1 } },
					{ 1, { yaw = 5, s = 0.9 }, "line" },
				}, 0.1, 0.65),
			},
			seconds = 0.48,
			fx = "rise",
		},
		beast = {
			{
				"pool",
				"ArdPool",
				keys({
					{ 0, { y = 0.02, s = 0.25, sy = 0.4 } },
					{ 0.08, { s = 1.1, sy = 1.2 }, "back" },
					{ 0.9, { yaw = -0.4, sy = 1 }, "line" },
					{ 1, { s = 0.8, sy = 0.2 } },
				}, 0.02, 0.94),
				GROUND,
			},
			seconds = 4,
			at = 0.05,
			fx = "rise",
		},
		beast_rush = {
			{
				"crest",
				"ArdCrest",
				keys({
					{ 0, { y = FLOOR, z = 2, s = 0.8 } },
					{ 0.2, { z = 0, s = 1.35 } },
					{ 1, { z = -20, s = 1.5 }, "line" },
				}, 0.08, 0.82),
			},
			kind = "lane",
			seconds = 0.68,
			fx = "none",
		},
		sky = {
			{ "a", "ArdSpear", launch(1.6, 0) },
			{ "b", "ArdSpear", launch(-1.6, 0.12) },
			{ "c", "ArdSpear", launch(0, 0.24) },
			{ "ring", "ArdRing", P.spread(FLOOR, 0.5, 1.3, { turn = 2 }) },
			seconds = 0.72,
			fx = "rise",
		},
		sky_rain = {
			{ "a", "ArdSpear", spear(0, 0, 0), GROUND },
			{ "b", "ArdSpear", spear(1.7, 0.8, 0.12), GROUND },
			{ "c", "ArdSpear", spear(-1.7, 0.5, 0.22), GROUND },
			{ "flower", "ArdFlower", P.spread(0.05, 0.1, 0.5, { at = 0.32 }), GROUND },
			seconds = 0.75,
			at = 0.38,
		},
		nova = {
			{
				"tiger",
				"MrgTiger",
				keys(
					{
						{ 0, { y = 1, z = 2, lean = 0.75, s = 0.3 } },
						{ 0.35, { y = 4.2, z = -0.4, s = 1.1 }, "back" },
						{ 0.6, { lean = 0.5 }, "line" },
						{ 1, { y = 4.6, z = -2.6, s = 1.4 }, "in" },
					},
					0.08,
					0.72
				),
			},
			{ "nova", "ArdNova", P.spread(FLOOR, 0.2, 1.5, { at = 0.25, turn = 0.7 }) },
			seconds = 0.9,
			at = 0.3,
		},
		nova_burst = {
			{ "flower", "ArdFlower", P.spread(0.05, 0.15, 0.7, { turn = 0.8 }), GROUND },
			seconds = 0.45,
			at = 0.15,
		},
		status = {
			start = { { "ring", "ArdRing", P.spread(-1.7, 0.2, 0.5, { turn = 1.5 }) }, seconds = 0.3 },
			loop = {
				{ "ring", "ArdRing", hover({ y = -1.5, s = 0.5 }, { laps = 1 }), { anchor = "enemy" } },
				loop = true,
				seconds = 1.5,
			},
			stop = { { "ring", "ArdRing", P.pull(-1.4, 0.5, 0.15, { turn = 1 }) }, seconds = 0.45, fx = "none" },
		},
	},
})
