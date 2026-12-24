--!strict
-- R04 GateHound: spiked collar with a blue flame, frost jaws, rows of flying fangs and a lane of fangs
-- (props: tools/dice_props/R04.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/R04_GateHound/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function snap(s: number, open: number)
	return keys({
		{ 0, { y = open, s = s * 0.8 } },
		{ 0.42, { y = 1.4 * s, s = s }, "in" },
		{ 0.58, { y = 1.8 * s } },
		{ 1, { y = 2.4 * s } },
	}, 0.08, 0.68),
		keys({
			{ 0, { y = -open, s = s * 0.8 } },
			{ 0.42, { y = -1.3 * s, s = s }, "in" },
			{ 0.58, { y = -1.6 * s } },
			{ 1, { y = -2 * s } },
		}, 0.08, 0.68)
end
local UP, LOW = snap(1, 4.5)
local SMALL_UP, SMALL_LOW = snap(0.55, 3)

return PropBuild.die({
	id = "R04",
	name = "GateHound",
	palette = { cool = "#1F3B6C", hot = "#C6DFF2", mid = "#77AEEE" },
	muzzleOffset = { 0, 1.85, -2.22 },
	moveBeats = {
		fangstorm = { 6 },
		glare = { 3, 4 },
		hellbite = { 7, 8 },
		lockjaw = { 2 },
		packhowl = { 5 },
		triplebite = { 1 },
	},
	fx = { chip = "W2ShardA", star = "Star4" },
	ability = { "triplebite", "lockjaw", "glare", "glare_hang", "packhowl", "fangstorm", "hellbite_sweep", "hellbite" },
	beats = {
		idle = {
			{ "collar", "HndCollar", hover({ y = 2.4, s = 0.85 }, { turn = 1, bob = 0.15, beats = 2 }) },
			{ "fangs", "HndRow", hover({ y = FLOOR, z = 3.1, s = 0.55 }, { bob = 0.08, beats = 2 }) },
			seconds = 5,
		},
		summon = {
			{ "front", "HndRow", P.rise(-5, FLOOR, 0.75, { z = -3 }) },
			{ "back", "HndRow", P.rise(-5, FLOOR, 0.75, { z = 3 }) },
			{ "collar", "HndCollar", P.slam(2.4, 0.95, 5) },
			seconds = 0.95,
			fx = "rise",
		},
		merge = { { "upper", "HndJawU", UP }, { "lower", "HndJawL", LOW }, seconds = 0.9 },
		flight = { { "fangs", "HndFangs", P.shot(0.7, 0), { ribbon = { 0.5, 0.2 } } }, seconds = 0.4, kind = "aim" },
		hit = { { "upper", "HndJawU", SMALL_UP }, { "lower", "HndJawL", SMALL_LOW }, seconds = 0.4 },
		-- Three rows of teeth, one after the other.
		triplebite = {
			{
				"fangs",
				"HndFangs",
				keys(
					{ { 0, { y = 1, z = 3, s = 1 } }, { 0.45, { y = 0.4, z = -1, s = 1.3 }, "in" }, { 1, { z = -3 } } },
					0.08,
					0.6
				),
			},
			{ "upper", "HndJawU", SMALL_UP },
			{ "lower", "HndJawL", SMALL_LOW },
			seconds = 0.4,
		},
		lockjaw = {
			{
				"collar",
				"HndCollar",
				keys({
					{ 0, { y = 3, s = 1.5 } },
					{ 0.12, { y = -0.8, s = 0.95 }, "in" },
					{ 0.85, { yaw = 1 }, "line" },
					{ 1, { s = 1.3 } },
				}, 0.04, 0.88),
				{ anchor = "enemy" },
			},
			{
				"lower",
				"HndJawL",
				keys(
					{ { 0, { y = -3, s = 0.8 } }, { 0.12, { y = -1.2, s = 0.8 }, "in" }, { 1, { y = -1.2 } } },
					0.04,
					0.88
				),
				{ anchor = "enemy" },
			},
			seconds = 1.5,
			at = 0.12,
		},
		glare = { { "collar", "HndCollar", P.pop(2.6, 1.2, { turn = 2 }) }, seconds = 0.4, fx = "rise" },
		glare_hang = {
			{ "collar", "HndCollar", hover({ y = 2.4, s = 0.42 }, { turn = 1, bob = 0.12 }), { anchor = "enemy" } },
			loop = true,
			seconds = 2,
		},
		packhowl = {
			{ "front", "HndRow", P.rise(-4, FLOOR, 0.85, { z = -3.4 }) },
			{ "back", "HndRow", P.rise(-4, FLOOR, 0.85, { z = 3.4 }) },
			seconds = 0.52,
			fx = "rise",
		},
		fangstorm = {
			{
				"one",
				"HndFangs",
				keys({
					{ 0, { x = 2, y = 5, lean = -1.1, s = 0.9 } },
					{ 0.5, { x = 0.3, y = 0.8, s = 1.1 }, "in" },
					{ 1, { x = 0, y = 0 } },
				}, 0.08, 0.6),
			},
			{
				"two",
				"HndFangs",
				keys({
					{ 0.15, { x = -2, y = 5, lean = -1.1, s = 0.9 } },
					{ 0.6, { x = -0.3, y = 0.8, s = 1.1 }, "in" },
					{ 1, { x = 0, y = 0 } },
				}, 0.08, 0.65),
			},
			seconds = 0.35,
		},
		-- Ultimate: fangs burst out of the lane, then the great jaws close.
		hellbite_sweep = {
			{
				"one",
				"HndRow",
				keys(
					{ { 0, { y = -3, z = -4, s = 0.9 } }, { 0.25, { y = 0 }, "back" }, { 1, { y = -1 } } },
					0.05,
					0.75
				),
			},
			{
				"two",
				"HndRow",
				keys(
					{ { 0.18, { y = -3, z = -11, s = 1.1 } }, { 0.45, { y = 0 }, "back" }, { 1, { y = -1 } } },
					0.05,
					0.8
				),
			},
			{
				"three",
				"HndRow",
				keys(
					{ { 0.36, { y = -3, z = -19, s = 1.3 } }, { 0.65, { y = 0 }, "back" }, { 1, { y = -0.5 } } },
					0.05,
					0.85
				),
			},
			seconds = 0.5,
			kind = "lane",
			fx = "rise",
		},
		hellbite = { { "upper", "HndJawU", UP }, { "lower", "HndJawL", LOW }, seconds = 0.4 },
	},
})
