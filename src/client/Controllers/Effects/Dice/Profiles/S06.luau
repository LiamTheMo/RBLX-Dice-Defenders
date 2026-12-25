--!strict
-- S06 Caldera: a crater rim with two smoking cones, lava bombs, magma beetles, columns of lava, a crater round the lane, a burning meteor
-- (props: tools/dice_props/S06.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/S06_Caldera/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

return PropBuild.die({
	id = "S06",
	name = "Caldera",
	palette = { cool = "#7A1C0A", hot = "#FFE9A0", mid = "#FF7A1F" },
	moveBeats = {
		beetles = { 4 },
		crater = { 6 },
		eruption = { 5 },
		lava = { 1 },
		scorch = { 2 },
		skyfall = { 7, 8 },
		vents = { 3 },
	},
	fx = { chip = "Chip", star = "Star8", mote = "Ember" },
	ability = { "lava", "scorch", "vents", "beetles", "eruption", "crater", "skyfall_rise", "skyfall_drop" },
	beats = {
		idle = {
			{ "rim", "CalRim", hover({ y = FLOOR + 0.1, s = 0.94 }, { bob = 0.05 }) },
			{ "cone_a", "CalPuffer", hover({ x = 3.7, y = FLOOR, z = 2.7, s = 0.8 }, { bob = 0.1, turn = 0.25 }) },
			{
				"cone_b",
				"CalPuffer",
				hover({ x = -3.7, y = FLOOR, z = 2.9, yaw = 1, s = 0.66 }, { bob = 0.1, turn = -0.25, phase = 0.5 }),
			},
			seconds = 6,
		},
		-- The volcano breaks through the board and the die comes out of its crater.
		summon = {
			{
				"volcano",
				"CalVolcano",
				keys({
					{ 0, { y = FLOOR - 4, s = 0.7 } },
					{ 0.35, { y = FLOOR - 0.6, s = 1 }, "back" },
					{ 0.7, { y = FLOOR - 0.8 }, "line" },
					{ 1, { y = FLOOR - 4.5, s = 0.95 }, "in" },
				}, 0.08, 0.85),
			},
			{ "shards", "CalShards", P.spread(FLOOR + 0.4, 0.2, 1, { at = 0.3 }) },
			{ "column", "CalColumn", P.rise(FLOOR, FLOOR + 1.4, 1.1, { at = 0.28 }) },
			seconds = 1.5,
			at = 0.32,
		},
		merge = (function()
			local function ball(side: number): P.Motion
				return keys({
					{ 0, { x = side * 5, y = 3.4, s = 0.6 } },
					{ 0.45, { x = side * 0.7, roll = side * 2, s = 0.95 }, "in" },
					{ 0.6, { x = 0, s = 0.4 } },
				}, 0.1, 0.8)
			end
			return {
				{ "ball_a", "CalBall", ball(1) },
				{ "ball_b", "CalBall", ball(-1) },
				{ "shards", "CalShards", P.spread(3.2, 0.15, 0.95, { at = 0.42, turn = 0.5 }) },
				{ "column", "CalColumn", P.rise(FLOOR, FLOOR + 0.6, 0.9, { at = 0.42 }) },
				seconds = 1,
				at = 0.45,
			}
		end)(),
		flight = {
			{ "bomb", "CalBomb", P.shot(0.62, 5), { ribbon = { 0.9, 0.2 } } },
			seconds = 0.45,
			kind = "aim",
		},
		hit = {
			{
				"shards",
				"CalShards",
				keys(
					{ { 0, { y = 0.5, lean = 0.5, s = 0.06 } }, { 0.5, { s = 0.26 } }, { 1, { s = 0.3 }, "line" } },
					0.08,
					0.4
				),
			},
			seconds = 0.4,
		},
		lava = {
			{ "pool", "CalPool", P.rise(-0.8, 0, 0.62, { turn = 0.6 }), GROUND },
			seconds = 0.6,
			fx = "rise",
		},
		scorch = {
			{ "column", "CalColumn", P.rise(-0.8, 0, 0.66), GROUND },
			seconds = 0.4,
		},
		vents = {
			{ "vent_a", "CalPuffer", hover({ x = 3, y = 0, z = 1, s = 1.15 }, { bob = 0.16, beats = 4 }), GROUND },
			{
				"vent_b",
				"CalPuffer",
				hover({ x = -2.8, y = 0, z = 2, yaw = 1, s = 1 }, { bob = 0.16, beats = 4, phase = 0.33 }),
				GROUND,
			},
			{ "pool", "CalPool", hover({ y = 0.02, z = -1.4, s = 1.3 }, { laps = 1 }), GROUND },
			seconds = 4,
			loop = true,
		},
		beetles = {
			{
				"beetle",
				"CalBeetle",
				keys({
					{ 0, { x = 4.4, y = 4.6, z = 1.6, yaw = 1.15, pitch = -0.4, s = 0.6 } },
					{ 0.3, { x = 2.6, y = 3.6, z = 0.4, roll = 0.3, s = 0.85 }, "line" },
					{ 0.55, { x = 0.4, y = 0.9, z = -0.3, roll = 0 }, "in" },
					{ 1, { x = 0.1, y = 0.4, s = 0.5 }, "line" },
				}, 0.1, 0.65),
			},
			seconds = 0.55,
			at = 0.52,
		},
		eruption = {
			{
				"column",
				"CalColumn",
				keys({
					{ 0, { y = -2, s = 0.8, sy = 0.1 } },
					{ 0.3, { y = 0, s = 1, sy = 1.35 }, "back" },
					{ 0.7, { sy = 1.1, yaw = 0.5 }, "line" },
					{ 1, { y = -1, sy = 0.2 }, "in" },
				}, 0.06, 0.8),
				GROUND,
			},
			{ "shards", "CalShards", P.spread(0.2, 0.1, 0.5, { at = 0.2 }), GROUND },
			seconds = 0.9,
			at = 0.25,
			y = 1.5,
		},
		crater = {
			{
				"crater",
				"CalCrater",
				keys({
					{ 0, { y = -4.5, s = 1 } },
					{ 0.3, { y = 0.1, s = 1.15 }, "back" },
					{ 0.8, {} },
					{ 1, { y = -4 }, "in" },
				}, 0.06, 0.85),
				GROUND,
			},
			{ "volcano", "CalColumn", P.rise(-2, 0, 1.5, { at = 0.25, turn = 0.8 }), GROUND },
			seconds = 1.7,
			at = 0.28,
			fx = "rise",
		},
		-- Tap: the volcano rises behind the die, then its meteor falls on the lane.
		skyfall_rise = {
			{
				"volcano",
				"CalVolcano",
				keys({
					{ 0, { y = FLOOR - 5, z = 3.4, s = 1.1 } },
					{ 0.4, { y = FLOOR + 0.4, s = 1.45 }, "back" },
					{ 0.85, { yaw = 0.15 }, "line" },
					{ 1, { y = FLOOR - 4 }, "in" },
				}, 0.08, 0.85),
			},
			{
				"ball",
				"CalBall",
				keys({
					{ 0.4, { y = 5, z = 3.4, s = 0.6 } },
					{ 0.75, { y = 22, yaw = 3, s = 1.5 }, "in" },
					{ 0.8, { y = 24 }, "line" },
				}, 0.08, 0.9),
			},
			{ "shards", "CalShards", P.spread(FLOOR + 0.3, 0.3, 1.3, { at = 0.3 }) },
			seconds = 1.3,
			at = 0.4,
		},
		skyfall_drop = {
			{
				"meteor",
				"CalMeteor",
				keys({
					{ 0, { x = 6, y = 34, z = 3, roll = -0.22, lean = 0.12, s = 1.5 } },
					{ 0.4, { x = 0, y = 3, z = 0, yaw = 1.2, s = 1.75 }, "in" },
					{ 0.62, { y = 2.4, sy = 0.4 } },
					{ 1, { y = 0, sy = 0.1 }, "in" },
				}, 0.04, 0.72),
				GROUND,
			},
			{ "crater", "CalCrater", P.rise(-4, 0, 1.2, { at = 0.38 }), GROUND },
			{ "shards", "CalShards", P.spread(1, 0.3, 2.1, { at = 0.39, turn = 0.4 }), GROUND },
			seconds = 1.9,
			at = 0.4,
			y = 2.5,
		},
	},
})
