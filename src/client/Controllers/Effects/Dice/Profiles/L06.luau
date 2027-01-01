--!strict
-- L06 Raikashi: spirit flames, hollow cubes, lantern lotus, ghost dice, floor seal and the ghost bloom
-- (props: tools/dice_props/L06.py, mockup: Assets/Models/Dice/_overhaul_v3/W3/L06_Phantom/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function ram(x: number, z: number, at: number)
	return keys({
		{ at, { x = x, y = 1.8, z = z, yaw = -x * 0.3, s = 0.5 } },
		{ at + 0.3, { x = x * 0.25, y = 0.9, z = z * 0.25, yaw = 0, s = 0.72 }, "in" },
		{ 1, { x = x * 0.4, y = 1.3, z = z * 0.4, yaw = x * 0.3 } },
	}, 0.1, 0.5)
end

return PropBuild.die({
	id = "L06",
	name = "Raikashi",
	palette = { cool = "#12765E", hot = "#F1FFCD", mid = "#40FFC0" },
	muzzleOffset = { 0, 1.6, -2.08 },
	moveBeats = { echo = { 1 }, outofbody = { 6, 7 }, pact = { 4 }, slip = { 2 }, strike = { 3 }, twin = { 5 } },
	fx = { chip = "SoulWisp", star = "Star8", mote = "Sparkle4" },
	ability = { "echo", "slip", "strike", "pact", "twin", "outofbody_hollow", "outofbody_orbit", "haunt" },
	beats = {
		idle = {
			{ "wisp_a", "PhaWisp", hover({ y = -0.2, s = 0.66 }, { orbit = 3.2, laps = 1, tilt = 0.9 }) },
			{
				"wisp_b",
				"PhaWisp",
				hover({ y = -0.2, s = 0.66 }, { orbit = 3.2, laps = 1, tilt = 0.9, phase = 1 / 3 }),
			},
			{
				"wisp_c",
				"PhaWisp",
				hover({ y = -0.2, s = 0.66 }, { orbit = 3.2, laps = 1, tilt = 0.9, phase = 2 / 3 }),
			},
			{
				"cube",
				"PhaCube",
				hover({ x = -1.6, y = 1.9, z = 1.8, pitch = 0.25, s = 0.85 }, { bob = 0.2, laps = -1 }),
			},
			seconds = 8,
		},
		summon = {
			{
				"lotus",
				"PhaLotus",
				keys({
					{ 0, { y = FLOOR, s = 0.4, sy = 1.9 } },
					{ 0.5, { s = 0.95, sy = 1, yaw = 0.7 }, "back" },
					{ 1, { yaw = 0.9, y = FLOOR - 0.3 } },
				}),
			},
			{ "coil", "PhaCoil", keys({ { 0.1, { y = -1.5, s = 0.7 } }, { 1, { y = 1.4, yaw = -5, s = 0.95 } } }) },
			seconds = 1.1,
		},
		-- Two hollow cubes slide into the die.
		merge = {
			{
				"cube_a",
				"PhaCube",
				keys({
					{ 0, { x = 5, yaw = 0.6, s = 1.1 } },
					{ 0.45, { x = 0, yaw = 0, s = 1.55 }, "in" },
					{ 1, { s = 1.9 } },
				}, 0.1, 0.55),
			},
			{
				"cube_b",
				"PhaCube",
				keys({
					{ 0, { x = -5, yaw = -0.6, s = 1.1 } },
					{ 0.45, { x = 0, yaw = 0, s = 1.55 }, "in" },
					{ 1, { s = 2.1, yaw = 0.6 } },
				}, 0.1, 0.55),
			},
			{ "lotus", "PhaLotus", P.spread(FLOOR, 0.4, 1.1, { at = 0.42, turn = 0.6 }) },
			seconds = 0.9,
		},
		flight = { { "comet", "PhaComet", P.shot(0.95, 4) }, seconds = 0.4, kind = "aim" },
		hit = { { "wisp", "PhaWisp", P.pop(0.6, 0.95, { turn = 2 }) }, seconds = 0.4 },
		echo = {
			{ "ram_a", "PhaDie", ram(3.6, 1.2, 0) },
			{ "ram_b", "PhaDie", ram(-3.6, 1.2, 0.12) },
			{ "ram_c", "PhaDie", ram(0, -3.8, 0.24) },
			seconds = 0.6,
			at = 0.4,
		},
		slip = {
			{
				"seal",
				"PhaSeal",
				keys({
					{ 0, { y = FLOOR, s = 0.3 } },
					{ 0.45, { s = 0.98, yaw = 1.2 }, "back" },
					{ 1, { yaw = 1.9 }, "line" },
				}),
			},
			seconds = 0.9,
		},
		strike = {
			{
				"ram",
				"PhaDie",
				keys({
					{ 0, { y = 6, pitch = 0.6, s = 0.7 } },
					{ 0.4, { y = 1.1, pitch = 0, s = 1.15 }, "in" },
					{ 0.55, { sy = 0.8 } },
					{ 1, { y = 1.6, sy = 1, s = 1.3 } },
				}, 0.08, 0.6),
			},
			{ "wisp", "PhaWisp", P.pop(0, 1.3, { at = 0.4, turn = 2 }) },
			seconds = 0.6,
			at = 0.4,
		},
		pact = {
			{
				"coil",
				"PhaCoil",
				keys({
					{ 0, { y = -1.6, s = 0.8 } },
					{ 0.7, { y = 0.2, yaw = 5, s = 1.05 } },
					{ 1, { y = 1.2, yaw = 6.5 }, "line" },
				}),
			},
			{
				"cube",
				"PhaCube",
				keys(
					{ { 0.1, { y = 5, s = 0.5 } }, { 0.6, { y = 0, yaw = 1.57, s = 1.6 }, "in" }, { 1, { s = 1.75 } } },
					0.1,
					0.65
				),
			},
			seconds = 1,
			fx = "rise",
		},
		twin = {
			{
				"die_a",
				"PhaDie",
				keys({
					{ 0, { x = 0, y = 0.8, s = 0.6 } },
					{ 0.45, { x = 2.2, y = 1.8, yaw = 0.8, s = 0.95 }, "back" },
					{ 1, { x = 0.3, y = 0.8, yaw = 0 }, "in" },
				}),
			},
			{
				"die_b",
				"PhaDie",
				keys({
					{ 0, { x = 0, y = 0.8, s = 0.6 } },
					{ 0.45, { x = -2.2, y = 1.8, yaw = -0.8, s = 0.95 }, "back" },
					{ 1, { x = -0.3, y = 0.8, yaw = 0 }, "in" },
				}),
			},
			seconds = 0.6,
			at = 0.8,
		},
		-- Ultimate: the ghost leaves the die, then blooms round it.
		outofbody_hollow = {
			{
				"ghost",
				"PhaDie",
				keys({ { 0, { y = 0, s = 1.5 } }, { 1, { y = 5.6, yaw = 1.57, s = 2 } } }, 0.1, 0.75),
			},
			{ "lotus", "PhaLotus", P.spread(FLOOR, 0.5, 1.2, { turn = 0.6 }) },
			seconds = 0.4,
			fx = "rise",
		},
		outofbody_orbit = {
			{
				"bloom",
				"PhaBloom",
				keys({
					{ 0, { y = FLOOR, s = 0.3 } },
					{ 0.4, { s = 1.35, yaw = 0.8 }, "back" },
					{ 1, { yaw = 1.4, s = 1.45 }, "line" },
				}),
			},
			{
				"ghost",
				"PhaDie",
				keys({
					{ 0, { y = 5.6, s = 2 } },
					{ 0.6, { y = 4.6, yaw = 1.57 }, "inout" },
					{ 1, { y = 0, s = 1.5 }, "in" },
				}, 0.05, 0.8),
			},
			{ "coil", "PhaCoil", keys({ { 0, { y = -1, s = 1 } }, { 1, { y = 2, yaw = 8, s = 1.35 } } }) },
			seconds = 0.85,
		},
		-- Merge: a ghost swoops onto each of the toughest enemies.
		haunt = {
			{
				"ghost",
				"MrgGhost",
				keys(
					{
						{ 0, { x = 3, y = 7, z = 2, lean = 0.5, s = 0.3 } },
						{ 0.4, { x = 0, y = 2.4, z = 0, roll = 0.2, s = 0.78 } },
						{ 0.6, { roll = -0.15 }, "inout" },
						{ 1, { y = 4.8, roll = 0, s = 0.6 }, "in" },
					},
					0.1,
					0.7
				),
			},
			seconds = 0.85,
			at = 0.4,
		},
	},
})
