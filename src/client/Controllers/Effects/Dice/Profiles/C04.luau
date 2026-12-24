--!strict
-- C04 Venomfang: two poison fangs, snapping fang jaws, venom drops and a ring of fangs
-- (props: tools/dice_props/C04.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/C04_Venomfang/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function jaws(s: number, mid: number)
	return keys(
		{
			{ 0, { y = mid + 3 * s, s = s * 0.8 } },
			{ 0.45, { y = mid + 0.9 * s, s = s }, "in" },
			{ 0.6, { y = mid + 1.2 * s } },
			{ 1, { y = mid + 1.8 * s } },
		},
		0.08,
		0.65
	),
		keys(
			{
				{ 0, { y = mid - 3 * s, s = s * 0.8 } },
				{ 0.45, { y = mid - 0.9 * s, s = s }, "in" },
				{ 0.6, { y = mid - 1.2 * s } },
				{ 1, { y = mid - 1.8 * s } },
			},
			0.08,
			0.65
		)
end
local UP, LOW = jaws(0.6, 0)
local BIG_UP, BIG_LOW = jaws(1.05, 0.6)
local function fang(phase: number, laps: number)
	return hover(
		{ y = 0.8, lean = -math.pi / 2, s = 0.62 },
		{ orbit = 3.5, laps = laps, bob = 0.25, beats = 2, phase = phase }
	)
end

return PropBuild.die({
	id = "C04",
	name = "Venomfang",
	palette = { cool = "#456218", hot = "#D6F060", mid = "#ABD920" },
	muzzleOffset = { -2.235, 1.39, -0.95 },
	moveBeats = { orbit = { 3, 4 }, pair = { 2 }, rend = { 1 } },
	fx = { chip = "C04_Drop", star = "Star4" },
	ability = { "rend", "pair", "orbit", "orbit_motes" },
	extra = { secondMuzzleOffset = { -2.235, 1.39, 0.95 } },
	beats = {
		idle = { { "one", "VenFang", fang(0, 1) }, { "two", "VenFang", fang(0.5, 1) }, seconds = 4 },
		summon = {
			{
				"upper",
				"VenJawU",
				keys({ { 0, { y = 8, s = 1.2 } }, { 0.4, { y = 3, s = 1.3 }, "in" }, { 1, { y = 4 } } }, 0.06, 0.7),
			},
			{
				"lower",
				"VenJawL",
				keys(
					{
						{ 0, { y = FLOOR - 2, s = 1.2 } },
						{ 0.4, { y = FLOOR, s = 1.3 }, "in" },
						{ 1, { y = FLOOR - 0.6 } },
					},
					0.06,
					0.7
				),
			},
			seconds = 0.9,
		},
		merge = { { "upper", "VenJawU", BIG_UP }, { "lower", "VenJawL", BIG_LOW }, seconds = 0.9 },
		flight = { { "fang", "VenFang", P.shot(0.7, 4), { ribbon = { 0.5, 0.16 } } }, seconds = 0.15, kind = "aim" },
		hit = { { "upper", "VenJawU", UP }, { "lower", "VenJawL", LOW }, seconds = 0.4 },
		rend = { { "upper", "VenJawU", BIG_UP }, { "lower", "VenJawL", BIG_LOW }, seconds = 0.36 },
		pair = {
			{
				"one",
				"VenFang",
				keys(
					{
						{ 0, { x = 2.4, y = 1, lean = -math.pi / 2, s = 0.5 } },
						{ 0.5, { y = 3.2, s = 0.95 }, "back" },
						{ 1, { y = 3.6 } },
					},
					0.1,
					0.65
				),
			},
			{
				"two",
				"VenFang",
				keys(
					{
						{ 0, { x = -2.4, y = 1, lean = -math.pi / 2, s = 0.5 } },
						{ 0.5, { y = 3.2, s = 0.95 }, "back" },
						{ 1, { y = 3.6 } },
					},
					0.1,
					0.65
				),
			},
			seconds = 0.35,
			fx = "rise",
		},
		-- Ultimate: a ring of fangs spins open round the die and strikes every enemy.
		orbit = {
			{
				"one",
				"VenFang",
				keys(
					{
						{ 0, { y = 1, z = -1.5, s = 0.6, yaw = 0 } },
						{ 0.5, { z = -3.6, s = 1.1, x = 2.4 }, "back" },
						{ 1, { z = -5, x = 4 } },
					},
					0.1,
					0.65
				),
			},
			{
				"two",
				"VenFang",
				keys(
					{
						{ 0, { y = 1, z = -1.5, s = 0.6, yaw = 0 } },
						{ 0.5, { z = -3.6, s = 1.1, x = -2.4 }, "back" },
						{ 1, { z = -5, x = -4 } },
					},
					0.1,
					0.65
				),
			},
			seconds = 0.4,
		},
		orbit_motes = {
			{
				"fang",
				"VenFang",
				keys(
					{
						{ 0, { y = 4.5, z = 3, lean = -0.9, s = 0.8 } },
						{ 0.5, { y = 0.5, z = 0, s = 1 }, "in" },
						{ 1, { y = -0.4, z = -1 } },
					},
					0.1,
					0.6
				),
			},
			{ "drop", "VenDrop", P.rise(1, 3, 0.7, { at = 0.4 }) },
			seconds = 0.4,
			at = 0.4,
		},
		status = {
			loop = {
				{ "drop", "VenDrop", hover({ y = 2.9, s = 0.45 }, { bob = 0.25, turn = 0.4 }), { anchor = "enemy" } },
				loop = true,
				seconds = 1,
			},
		},
	},
})
