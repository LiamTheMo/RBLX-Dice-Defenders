--!strict
-- M02 Solstice: sun disc with burning rays, sun lotus, flame crescents, floor sun wheel, flame loop (props: tools/dice_props/M02.py,
-- mockups: Assets/Models/Dice/_overhaul_v3/W2/M02_Solstice/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR

local SUN = { "#FFF1B8", "#FFD866", "#FFB300" }

-- One swing of the great crescent: dir = 1 / -1.
local function swing(dir: number, s: number, y: number?)
	return keys({
		{ 0, { y = y or 0.6, z = -0.8, lean = 0.5, roll = dir * 1.9, s = s * 0.6 } },
		{ 0.45, { roll = -dir * 0.3, s = s } },
		{ 1, { roll = -dir * 1.1, s = s * 1.12 }, "line" },
	}, 0.08, 0.5)
end
-- Crescent wave rushing down the lane, banked by `roll`.
local function wave(at: number, roll: number, s: number)
	return keys(
		{ { at, { y = 0.4, z = -1, roll = roll, s = s * 0.6 } }, { at + 0.55, { z = -11, s = s }, "line" } },
		0.1,
		0.7
	)
end

return PropBuild.die({
	id = "M02",
	name = "Solstice",
	palette = { cool = "#E8590C", hot = "#FFF1B8", mid = "#FFB300" },
	muzzleOffset = { 0, 1.6, -2.08 },
	moveBeats = {
		clear = { 7 },
		dawn = { 8, 9, 10 },
		eight = { 6, 1 },
		kindle = { 3 },
		slash = { 1 },
		step = { 2, 1 },
		twelve = { 4, 5 },
	},
	fx = { chip = "Ember", star = "CK_Burst12", mote = "Sparkle4" },
	ability = {
		"slash",
		"step",
		"kindle",
		"twelve",
		"twelve_cut",
		"eight",
		"clear",
		"dawn",
		"dawn_corona",
		"dawn_burn",
	},
	beats = {
		idle = {
			{ "sun", "SunDisc", hover({ y = 0.5, z = 1.7, lean = 0.55, s = 0.82 }, { bob = 0.1, spin = 1 }) },
			{ "loop", "SunLoop", hover({ y = -0.2, s = 1.15, sy = 0.6 }, { laps = -2, bob = 0.1, beats = 2 }) },
			seconds = 8,
		},
		-- The sun lotus opens under the die, the disc climbs up behind it.
		summon = {
			{
				"lotus",
				"SunLotus",
				keys({
					{ 0, { y = FLOOR - 0.6, s = 0.35, sy = 1.6, yaw = -1 } },
					{ 0.45, { y = FLOOR, s = 1.02, sy = 1, yaw = 0 }, "back" },
					{ 1, { y = FLOOR - 0.8, s = 1.2, sy = 0.5 }, "in" },
				}),
			},
			{
				"sun",
				"SunDisc",
				keys({
					{ 0.25, { y = -3, z = 1.9, lean = 0.4, roll = -1.5, s = 0.5 } },
					{ 0.75, { y = 0.6, lean = 0.55, roll = 0, s = 1 }, "back" },
					{ 1, { roll = 0.3, s = 0.85 } },
				}),
			},
			seconds = 1.1,
		},
		merge = {
			{
				"sun",
				"SunDisc",
				keys({
					{ 0, { y = 0.3, z = -1, lean = 0.6, roll = -3, s = 0.2 } },
					{ 0.5, { z = 1.4, roll = 0, s = 1.12 }, "back" },
					{ 1, { roll = 0.8, s = 1.3 } },
				}),
			},
			{
				"loop",
				"SunLoop",
				keys({
					{ 0, { s = 1.6, yaw = 0 } },
					{ 0.5, { s = 0.9, yaw = 4 }, "in" },
					{ 1, { y = 1, s = 1.2, yaw = 6 } },
				}),
			},
			seconds = 0.9,
		},
		flight = {
			{
				"comet",
				"SunComet",
				keys({ { 0, { s = 0.6 } }, { 0.2, { s = 0.85 } }, { 1, { roll = math.pi * 2 }, "line" } }, 0.05, 0.999),
			},
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "cut", "SunSlash", swing(1, 0.62) }, seconds = 0.4 },
		slash = { { "cut", "SunSlash", swing(1, 1.05) }, seconds = 0.45 },
		step = {
			{ "wave_a", "SunComet", wave(0, 0.45, 1.3) },
			{ "wave_b", "SunComet", wave(0.2, -0.45, 1.55) },
			{ "wave_c", "SunComet", wave(0.4, 0, 1.9) },
			kind = "lane",
			seconds = 0.7,
		},
		kindle = {
			{
				"loop",
				"SunLoop",
				keys({
					{ 0, { y = -1.4, s = 0.6 } },
					{ 0.6, { y = 0.4, yaw = -5, s = 1.15 }, "line" },
					{ 1, { y = 2.4, yaw = -8, s = 0.7 }, "in" },
				}),
			},
			seconds = 0.8,
		},
		twelve = {
			{
				"wheel",
				"SunWheel",
				keys({
					{ 0, { y = FLOOR + 0.1, s = 0.2 } },
					{ 0.5, { yaw = 2, s = 1.05 }, "back" },
					{ 1, { yaw = 4, s = 1.35 }, "line" },
				}, 0.1, 0.65),
			},
			seconds = 1,
		},
		twelve_cut = {
			{
				"dance",
				"SunDance",
				keys({
					{ 0, { y = 0.6, lean = 0.5, roll = -2, s = 1.5 } },
					{ 0.5, { roll = 0.6, s = 0.85 }, "in" },
					{ 1, { roll = 3.4, s = 1.25 } },
				}),
			},
			seconds = 0.7,
		},
		eight = {
			{
				"dance",
				"SunDance",
				keys(
					{ { 0, { y = 0, lean = math.pi / 2, yaw = 0, s = 0.6 } }, { 1, { yaw = 6.6, s = 1.3 } } },
					0.12,
					0.6
				),
			},
			seconds = 0.7,
		},
		clear = {
			{ "cut_a", "SunSlash", swing(1, 1.35, 1) },
			{ "cut_b", "SunSlash", swing(-1, 1.35, 1) },
			seconds = 0.5,
		},
		-- Ultimate: a giant sun climbs out of the floor behind the die, its wheel burns down the lane, every enemy is ringed by crescents.
		dawn = {
			{
				"sun",
				"SunDisc",
				keys({
					{ 0, { y = -6, z = 4.5, lean = 0.3, roll = -0.8, s = 1.5 } },
					{ 0.65, { y = 1.8, lean = 0.45, roll = 0, s = 2.1 } },
					{ 1, { y = 2.6, roll = 0.25, s = 2.2 }, "line" },
				}, 0.1, 0.85),
			},
			{ "loop", "SunLoop", keys({ { 0.1, { y = -1, s = 0.7 } }, { 1, { y = 1, yaw = -7, s = 1.3 } } }) },
			seconds = 1.2,
		},
		dawn_corona = {
			{
				"wheel",
				"SunWheel",
				keys(
					{ { 0, { y = FLOOR + 0.5, z = -3, s = 0.4 } }, { 1, { z = -12, yaw = -5, s = 1.5 }, "line" } },
					0.12,
					0.7
				),
			},
			{
				"wave",
				"SunComet",
				keys({ { 0, { y = 1, z = -1, s = 1 } }, { 1, { z = -13, s = 2.4 }, "line" } }, 0.12, 0.7),
			},
			seconds = 0.9,
			kind = "lane",
		},
		dawn_burn = {
			{
				"dance",
				"SunDance",
				keys({
					{ 0, { y = 3, lean = math.pi / 2, s = 1.3 } },
					{ 0.55, { y = 0.4, yaw = -4, s = 0.75 }, "in" },
					{ 1, { yaw = -7, s = 1.1 } },
				}),
			},
		},
	},
	seconds = 0.7,
})
