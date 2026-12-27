--!strict
-- S01 Sarpon: gold saucer over the die, circling drones, tractor cone, crop circle; the ultimate parks the mothership over the lane
-- (props: tools/dice_props/S01.py, mockups: Assets/Models/Dice/_overhaul_v3/W3/S01_Abductor/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function orbit(phase: number)
	return hover({ y = 0.9, s = 0.62 }, { orbit = 3.5, laps = 1, tilt = 0.7, phase = phase, rock = 0.2, beats = 2 })
end
-- Drones leave the die in three directions.
local function scout(x: number, z: number, at: number)
	return keys({
		{ at, { y = 1.2, s = 0.3 } },
		{ at + 0.3, { x = x * 0.4, y = 3, z = z * 0.4, s = 0.85 }, "back" },
		{ 1, { x = x, y = 3.8, z = z, roll = -x * 0.08, s = 0.7 }, "in" },
	})
end
-- Saucer glides in from the side, hangs and leaves upwards.
local function visit(y: number, s: number, x: number)
	return keys({
		{ 0, { x = x, y = y + 1.5, s = s * 0.7, roll = -x * 0.08 } },
		{ 0.3, { x = 0, y = y, roll = 0, s = s }, "back" },
		{ 0.75, { y = y + 0.15, yaw = 1.2 }, "line" },
		{ 1, { y = y + 3, yaw = 2, s = s * 0.8 }, "in" },
	}, 0.08, 0.85)
end

return PropBuild.die({
	id = "S01",
	name = "Sarpon",
	palette = { cool = "#0B5A3C", hot = "#E8FFF2", mid = "#7CFFB2" },
	moveBeats = {
		abduct = { 10, 11, 12, 13 },
		armada = { 8 },
		beam = { 3, 4 },
		descent = { 9 },
		escort = { 7 },
		lift = { 2 },
		tithe = { 6 },
		tug = { 1 },
		warden = { 5 },
	},
	fx = { chip = "Chip", star = "Star8", mote = "Sparkle4" },
	ability = {
		"tug",
		"lift",
		"beam_drop",
		"beam_zone",
		"warden",
		"tithe",
		"escort",
		"armada",
		"descent",
		"abduct_shadow",
		"abduct_beams",
		"abduct_pluck",
		"abduct_depart",
	},
	beats = {
		idle = {
			{
				"saucer",
				"AbdSaucer",
				hover({ y = 3.7, z = 1.7, lean = -0.12, s = 0.7 }, { bob = 0.22, laps = 1, beats = 2 }),
			},
			{ "crop", "AbdCrop", hover({ y = FLOOR, s = 0.98 }, { laps = -1 }) },
			{ "drone_a", "AbdDrone", orbit(0) },
			{ "drone_b", "AbdDrone", orbit(1 / 3) },
			{ "drone_c", "AbdDrone", orbit(2 / 3) },
			seconds = 8,
		},
		summon = {
			{ "saucer", "AbdSaucer", visit(4.2, 0.95, 5) },
			{ "cone", "AbdCone", P.rise(FLOOR, FLOOR, 1, { at = 0.2, turn = 0.6 }) },
			{ "rings", "AbdRings", keys({ { 0.25, { y = 3, s = 0.5 } }, { 1, { y = -0.6, yaw = 4, s = 1 } } }) },
			{ "crop", "AbdCrop", P.spread(FLOOR, 0.2, 1.25, { turn = 1.5 }) },
			seconds = 1.2,
		},
		merge = {
			{ "saucer", "AbdSaucer", visit(4.4, 1, -5) },
			{ "cone", "AbdCone", P.rise(FLOOR, FLOOR, 1, { at = 0.25, turn = -0.8 }) },
			{
				"shards",
				"AbdShards",
				keys({ { 0.25, { y = -2.4, s = 0.9 } }, { 1, { y = 0.6, yaw = 4, s = 0.7 }, "in" } }),
			},
			{ "crop", "AbdCrop", P.pull(FLOOR, 1.5, 0.7, { turn = -4 }) },
			seconds = 0.9,
		},
		flight = {
			{ "drone", "AbdDrone", P.shot(0.75, 0, { pitch = -0.5 }) },
			seconds = 0.4,
			kind = "aim",
		},
		hit = {
			{
				"claws",
				"AbdClaws",
				keys({
					{ 0, { y = 0.8, z = -0.8, s = 0.35, sx = 1.5 } },
					{ 0.5, { s = 0.6, sx = 0.8 } },
					{ 1, { s = 0.65 } },
				}),
			},
			seconds = 0.4,
		},
		-- One pair of prongs yanks the enemy back.
		tug = {
			{
				"claws",
				"AbdClaws",
				keys({
					{ 0, { y = 0.8, z = -0.6, s = 0.9, sx = 1.6 } },
					{ 0.45, { sx = 0.8 }, "in" },
					{ 1, { x = 1.2 } },
				}),
			},
			seconds = 0.35,
			fx = "pull",
		},
		lift = {
			{ "saucer", "AbdSaucer", visit(5.2, 0.6, 4) },
			{
				"claws",
				"AbdClaws",
				keys({
					{ 0.15, { y = 0.6, s = 1, sx = 1.6 } },
					{ 0.4, { sx = 0.9 }, "in" },
					{ 1, { y = 2.6, yaw = 0.5 }, "inout" },
				}),
			},
			{ "cone", "AbdCone", P.rise(0, 0, 0.85, { at = 0.1 }), GROUND },
			seconds = 0.8,
			fx = "rise",
		},
		beam_drop = {
			{
				"cone",
				"AbdCone",
				keys({
					{ 0, { y = 5, s = 1.1, sy = 0.2 } },
					{ 0.4, { y = 0, sy = 1.15 }, "in" },
					{ 1, { sx = 1.15, sz = 1.15, yaw = 0.5 } },
				}),
				GROUND,
			},
			{ "crop", "AbdCrop", P.spread(0.05, 0.3, 1.3, { at = 0.3, turn = 1 }), GROUND },
			{
				"saucer",
				"AbdSaucer",
				keys({
					{ 0, { y = 13, s = 0.6 } },
					{ 0.35, { y = 9, s = 1.5 }, "back" },
					{ 1, { y = 10, yaw = 3 }, "line" },
				}),
				GROUND,
			},
			seconds = 1.1,
			fx = "fall",
		},
		beam_zone = {
			{ "crop", "AbdCrop", hover({ y = 0.05, s = 1.3 }, { laps = 1 }), GROUND },
			{ "cone", "AbdCone", hover({ y = 0, s = 1.05, sx = 1.15, sz = 1.15 }, { laps = -1 }), GROUND },
			{ "shards", "AbdShards", hover({ y = 0.4, s = 0.8 }, { laps = 2, bob = 0.5, beats = 2 }), GROUND },
			seconds = 6,
			loop = true,
		},
		warden = {
			{
				"rings",
				"AbdRings",
				keys({
					{ 0, { y = 3.6, s = 0.6 } },
					{ 0.45, { y = 0.6, yaw = 3, s = 0.95 } },
					{ 1, { yaw = 5, s = 0.8 }, "line" },
				}),
			},
			{ "claws", "AbdClaws", P.pop(0.8, 0.95, { at = 0.2 }) },
			{ "crop", "AbdCrop", P.spread(0.05, 0.2, 0.9, { turn = -2 }), GROUND },
			seconds = 0.9,
		},
		tithe = {
			{
				"shards",
				"AbdShards",
				keys({ { 0, { y = -1.6, s = 0.7 } }, { 1, { y = 2.6, yaw = 5, s = 0.55 }, "in" } }),
			},
			{ "drone", "AbdDrone", visit(4.6, 1.1, 3) },
			seconds = 0.7,
			fx = "rise",
		},
		escort = {
			{ "drone_a", "AbdDrone", scout(5, 1, 0) },
			{ "drone_b", "AbdDrone", scout(-5, 1, 0.08) },
			{ "drone_c", "AbdDrone", scout(0, -5, 0.16) },
			seconds = 0.6,
		},
		armada = {
			{
				"drone",
				"AbdDrone",
				keys({
					{ 0, { x = 3, y = 5, z = 1.5, roll = 0.8, s = 1.1 } },
					{ 0.5, { x = 0, y = 1.2, z = -0.4 }, "in" },
					{ 1, { x = -3, y = 4.5, roll = -0.8 } },
				}),
			},
			seconds = 0.5,
			at = 0.45,
		},
		descent = {
			{
				"saucer",
				"AbdSaucer",
				keys({
					{ 0, { y = 3.5, z = 0, s = 0.7 } },
					{ 0.35, { y = 4.4, z = -2, lean = -0.25, s = 1.1 }, "back" },
					{ 1, { z = -15, yaw = 3 }, "in" },
				}),
			},
			{ "cone", "AbdCone", keys({ { 0.25, { y = FLOOR, z = -2, s = 0.95 } }, { 1, { z = -15 }, "in" } }) },
			seconds = 0.6,
			kind = "lane",
		},
		-- Ultimate: the mothership slides over the lane, beams pin everyone, the claws pluck them out, it is gone.
		abduct_shadow = {
			{
				"mother",
				"AbdSaucer",
				keys({
					{ 0, { x = 14, y = 11, z = 2, s = 2.2, roll = -0.3 } },
					{ 0.6, { x = 0, y = 8.5, roll = 0, s = 2.6 } },
					{ 1, { y = 8.2, yaw = 0.6 }, "line" },
				}, 0.1, 0.92),
			},
			{ "crop", "AbdCrop", P.spread(0.05, 0.4, 2.6, { turn = 1.4, at = 0.2 }), GROUND },
			{ "drone_a", "AbdDrone", keys({ { 0.2, { x = 12, y = 6, s = 1.4 } }, { 1, { x = 5.5, y = 5, z = -2 } } }) },
			{
				"drone_b",
				"AbdDrone",
				keys({ { 0.3, { x = -12, y = 6, s = 1.4 } }, { 1, { x = -5.5, y = 5, z = -2 } } }),
			},
			seconds = 0.9,
		},
		abduct_beams = {
			{
				"cone",
				"AbdCone",
				keys({
					{ 0, { y = 6, s = 1.1, sy = 0.1 } },
					{ 0.3, { y = 0, sy = 1.3 }, "in" },
					{ 1, { yaw = 1.5, sx = 1.1, sz = 1.1 }, "line" },
				}),
				GROUND,
			},
			{ "rings", "AbdRings", keys({ { 0.2, { y = 5, s = 0.7 } }, { 1, { y = 1, yaw = 5, s = 0.9 } } }) },
			seconds = 1,
			fx = "fall",
		},
		abduct_pluck = {
			{
				"mother",
				"AbdSaucer",
				keys({ { 0, { y = 8.2, z = 2, s = 2.6 } }, { 1, { y = 8.6, yaw = 1.6 }, "line" } }, 0.1, 0.9),
			},
			{
				"shards",
				"AbdShards",
				keys({ { 0, { y = 0, s = 1.4 } }, { 1, { y = 5, yaw = 4, s = 1 }, "in" } }),
				GROUND,
			},
			{
				"claws",
				"AbdClaws",
				keys({
					{ 0, { y = 2, s = 2.2, sx = 1.5 } },
					{ 0.4, { sx = 0.8 }, "in" },
					{ 1, { y = 6, s = 1.2 }, "in" },
				}),
			},
			seconds = 0.6,
			fx = "rise",
		},
		abduct_depart = {
			{
				"mother",
				"AbdSaucer",
				keys({
					{ 0, { y = 8.6, z = 2, s = 2.6 } },
					{ 0.25, { y = 7.8 } },
					{ 1, { x = -10, y = 26, yaw = 5, s = 0.4 }, "in" },
				}, 0.05, 0.9),
			},
			{ "crop", "AbdCrop", P.pull(0.05, 2.6, 0.3, { turn = 5 }), GROUND },
			seconds = 0.6,
			at = 0.6,
			y = 5,
		},
	},
})
