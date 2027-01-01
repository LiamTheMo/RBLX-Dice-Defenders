--!strict
-- L15 Winged Bull: carved stone with teal glaze and gold: a gate that shuts, wings on plinths that clap, a leg like a tower, the guardian itself
-- (sheet: Assets/Models/Dice/_overhaul_v3/uruk/L15_die.png; props: tools/dice_props/L15.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- The two wings slide in on their plinths and clap shut.
local function clap(side: number)
	return keys({
		{ 0, { x = side * 9, y = -9, z = 1, yaw = side * 0.5, s = 0.8 } },
		{ 0.2, { y = 0 }, "back" },
		{ 0.28, { x = side * 9.6 }, "line" },
		{ 0.42, { x = side * 0.5, yaw = 0 }, "in" },
		{ 0.5, { x = side * 0.9 } },
		{ 0.82, {}, "line" },
		{ 1, { y = -9 }, "in" },
	}, 0.05, 0.86)
end

return PropBuild.die({
	id = "L15",
	name = "Lamassu",
	palette = { cool = "#0B6F6A", hot = "#E4FFF9", mid = "#20CEB1" },
	moveBeats = { fifthleg = { 4, 5 }, guardian = { 3 }, ward = { 1 }, wings = { 2, 5 } },
	fx = { chip = "Chip", star = "Star4", mote = "Sparkle4" },
	ability = { "ward", "wings", "guardian", "fifthleg", "burst" },
	beats = {
		idle = {
			{
				"wing_l",
				"LamPinL",
				hover({ x = 2.9, y = 0.6, lean = 0.3, s = 0.62 }, { rock = 0.16, bob = 0.12, beats = 3 }),
			},
			{
				"wing_r",
				"LamPinR",
				hover({ x = -2.9, y = 0.6, lean = 0.3, s = 0.62 }, { rock = -0.16, bob = 0.12, beats = 3 }),
			},
			{ "tiles", "LamTiles", hover({ y = FLOOR, s = 0.94 }, { turn = 0.12, beats = 1 }) },
			seconds = 8,
		},
		summon = {
			{ "rubble", "LamRubble", P.rise(FLOOR - 4, FLOOR, 1, { turn = 0.2 }) },
			seconds = 1.3,
			at = 0.3,
		},
		merge = {
			{ "crown", "LamCrown", P.pop(5.4, 0.86, { lean = 0.45, at = 0.3, z = 0.4 }) },
			seconds = 1.2,
			at = 0.38,
			y = 5.5,
		},
		flight = {
			{ "feather", "LamFeather", P.shot(0.76, 3), { ribbon = { 0.55, 0.24 } } },
			seconds = 0.42,
			kind = "aim",
		},
		hit = { { "burst", "LamBurst", P.pop(0.4, 0.6, { lean = 0.7 }) }, seconds = 0.4 },
		-- The gate stands up behind the die and shuts over the board.
		ward = {
			{
				"gate",
				"LamGate",
				keys({
					{ 0, { y = FLOOR - 9, z = 2.8, s = 0.94 } },
					{ 0.34, { y = FLOOR + 0.6 }, "back" },
					{ 0.42, { y = FLOOR }, "in" },
					{ 0.84, {}, "line" },
					{ 1, { y = FLOOR - 9 }, "in" },
				}, 0.05, 0.88),
			},
			seconds = 1.5,
			at = 0.42,
			fx = "rise",
		},
		-- Merge: two stone wings clap shut over the road.
		wings = (function()
			local l, r = P.pair("LamWingL", "LamWingR", clap, GROUND)
			return {
				l,
				r,
				{
					"ray",
					"LamRay",
					keys({
						{ 0.41, { y = 0, z = -0.8, s = 1, sy = 0.2 } },
						{ 0.5, { sy = 1.15 }, "back" },
						{ 0.75, { sy = 0.9 }, "line" },
					}, 0.04, 0.55),
					GROUND,
				},
				seconds = 1.6,
				at = 0.42,
				y = 3,
			}
		end)(),
		-- Ultimate: the winged bull lands on the road.
		guardian = {
			{
				"bull",
				"LamBull",
				keys({
					{ 0, { y = 26, z = 3, yaw = -0.45, lean = -0.25, s = 1.35 } },
					{ 0.36, { y = 0, z = 0.6, lean = 0, s = 1.5 }, "in" },
					{ 0.42, { sy = 0.88 } },
					{ 0.54, { sy = 1 }, "back" },
					{ 0.84, { yaw = -0.3 }, "line" },
					{ 1, { y = 22, lean = -0.3 }, "in" },
				}, 0.05, 0.86),
				GROUND,
			},
			{ "crack", "LamCrack", P.spread(0.03, 0.4, 1.3, { at = 0.35 }), GROUND },
			seconds = 1.9,
			at = 0.36,
			y = 1.5,
		},
		-- Evolution 1: the leg comes down in the middle of them.
		fifthleg = {
			{
				"leg",
				"LamHoof",
				keys({
					{ 0, { y = 19, z = 0.6, s = 1.05 } },
					{ 0.32, { y = 0 }, "in" },
					{ 0.38, { sy = 0.93 } },
					{ 0.5, { sy = 1 }, "back" },
					{ 0.78, {}, "line" },
					{ 1, { y = 16 }, "in" },
				}, 0.05, 0.85),
				GROUND,
			},
			{ "crack", "LamCrack", P.spread(0.03, 0.3, 1, { at = 0.3 }), GROUND },
			seconds = 1.15,
			at = 0.32,
			y = 0.8,
		},
		-- On every enemy one of the big scenes hits.
		burst = {
			{ "burst", "LamBurst", P.pop(0.6, 0.8, { lean = 0.7, turn = 0 }) },
			seconds = 0.5,
			at = 0.05,
		},
	},
})
