--!strict
-- M10 Bull of Heaven: red clay hide, horns and hooves of lightning, gold rings, seven stars, floor that splits and glows
-- (sheet: Assets/Models/Dice/_overhaul_v3/uruk/M10_die.png; props: tools/dice_props/M10.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- Runs along the row, from the viewer's left to the right.
local function charge(y: number, hop: number, s: number)
	return keys({
		{ 0, { x = 17, y = y, yaw = math.pi / 2, s = s * 0.9 } },
		{ 0.3, { x = 5, y = y + hop, s = s }, "line" },
		{ 0.48, { x = -1, y = y }, "line" },
		{ 0.72, { x = -8, y = y + hop }, "line" },
		{ 1, { x = -18, y = y }, "line" },
	}, 0.12, 0.84)
end

-- The horns swing in from both sides and stand round the die.
local function gather(side: number)
	return keys({
		{ 0, { x = side * 6.5, y = -0.6, lean = 0.2, roll = side * -0.9, s = 0.5 } },
		{ 0.4, { x = side * 2.3, roll = 0, s = 0.98 }, "back" },
		{ 1, { x = side * 2.5 }, "line" },
	}, 0.08, 0.78)
end

-- One step of the bull: the leg comes down, stands and leaves.
local function step(s: number, z: number)
	return keys({
		{ 0, { y = 20, z = z, s = s } },
		{ 0.3, { y = 0 }, "in" },
		{ 0.36, { sy = 0.92 } },
		{ 0.48, { sy = 1 }, "back" },
		{ 0.76, {}, "line" },
		{ 1, { y = 17 }, "in" },
	}, 0.05, 0.85)
end

return PropBuild.die({
	id = "M10",
	name = "Gugalanna",
	palette = { cool = "#C23A02", hot = "#FFF1B8", mid = "#FFA51F" },
	moveBeats = { chasm = { 3 }, drought = { 4 }, gore = { 1, 6 }, hoofbeat = { 5, 6 }, stampede = { 2, 6 } },
	fx = { chip = "Chip", star = "Star4", mote = "Ember" },
	ability = { "gore", "stampede", "chasm", "drought", "hoofbeat", "burst" },
	beats = {
		idle = {
			{
				"horn_l",
				"GugHornL",
				hover({ x = 2.5, y = -0.9, lean = 0.25, s = 0.74 }, { rock = 0.05, bob = 0.1, beats = 2 }),
			},
			{
				"horn_r",
				"GugHornR",
				hover({ x = -2.5, y = -0.9, lean = 0.25, s = 0.74 }, { rock = -0.05, bob = 0.1, beats = 2 }),
			},
			seconds = 7,
		},
		summon = {
			{
				"strike",
				"GugStrike",
				keys({
					{ 0, { y = 12, z = 0.6, s = 1 } },
					{ 0.16, { y = FLOOR }, "in" },
					{ 0.24, { sx = 0.7 } },
					{ 0.3, { sx = 1.15 } },
					{ 0.5, { sx = 0.5 }, "line" },
				}, 0.03, 0.3),
			},
			{ "break", "GugBreak", P.rise(FLOOR - 3, FLOOR, 0.98, { turn = 0.15, at = 0.14 }) },
			seconds = 1.4,
			at = 0.18,
		},
		merge = (function()
			local l, r = P.pair("GugHornL", "GugHornR", gather)
			return {
				l,
				r,
				{ "crest", "GugCrest", P.pop(5.6, 0.8, { lean = 0.45, at = 0.36, z = 0.5 }) },
				{ "rays", "GugRays", P.spread(FLOOR, 0.3, 0.9, { at = 0.36, turn = 0.3 }) },
				seconds = 1.3,
				at = 0.4,
				y = 4,
			}
		end)(),
		flight = { { "horn", "GugShot", P.shot(0.66, 4), { ribbon = { 0.5, 0.22 } } }, seconds = 0.42, kind = "aim" },
		hit = { { "burst", "GugBurst", P.pop(0.4, 0.6, { lean = 0.7 }) }, seconds = 0.4 },
		-- Head down, straight through the row.
		gore = {
			{ "head", "GugHead", charge(0.2, 0, 1.25), GROUND },
			seconds = 0.95,
			at = 0.44,
			y = 1.5,
		},
		-- Merge: the whole bull leaps over them with the seven stars in its flank.
		stampede = {
			{ "bull", "GugBull", charge(0, 2.6, 1.7), GROUND },
			{ "rays", "GugRays", P.spread(0.05, 0.3, 1.2, { at = 0.44 }), GROUND },
			seconds = 1.2,
			at = 0.46,
			y = 1.5,
		},
		-- Ultimate: one step splits the road from side to side.
		chasm = {
			{ "leg", "GugLeg", step(1.35, 3.4), GROUND },
			{
				"chasm",
				"GugChasm",
				keys({
					{ 0.28, { y = -1.5, sx = 0.1, s = 1.1 } },
					{ 0.44, { y = 0, sx = 1.05 }, "back" },
					{ 0.86, { sx = 1.1 }, "line" },
					{ 1, { y = -2 }, "in" },
				}, 0.05, 0.88),
				GROUND,
			},
			seconds = 2.1,
			at = 0.3,
			y = 1.5,
		},
		-- Evolution 1: the floor dries out under them and glows.
		drought = {
			{
				"floor",
				"GugCracked",
				keys({
					{ 0, { y = -0.7, sx = 0.2, s = 1 } },
					{ 0.4, { y = 0, sx = 1.05 } },
					{ 0.82, { sx = 1.1 }, "line" },
					{ 1, { y = -0.7 }, "in" },
				}, 0.1, 0.84),
				GROUND,
			},
			seconds = 1.6,
			at = 0.3,
			fx = "rise",
		},
		-- Evolution 2: one hoof in a ring of seven stars.
		hoofbeat = {
			{ "leg", "GugLeg", step(1, 0.4), GROUND },
			{ "stars", "GugSeven", P.spread(0.05, 0.3, 1.15, { at = 0.28, turn = 0.9 }), GROUND },
			seconds = 1.3,
			at = 0.3,
			y = 0.8,
		},
		-- On every enemy one of the big scenes hits.
		burst = {
			{ "burst", "GugBurst", P.pop(0.6, 0.8, { lean = 0.7, turn = 0 }) },
			seconds = 0.5,
			at = 0.05,
		},
	},
})
