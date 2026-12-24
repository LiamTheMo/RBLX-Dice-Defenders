--!strict
-- R10 Maleye: hanging eye amulet, two eyelids that snap shut, eye dart, a great spiked eye with a light wedge and a floor eye
-- (props: tools/dice_props/R10.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/R10_Maleye/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function lid(side: number)
	return keys({
		{ 0, { x = side * 2.6, y = 3, roll = side * 0.4, s = 0.80 } },
		{ 0.45, { x = side * 0.0, roll = 0, s = 1 }, "in" },
		{ 0.6, { x = side * 0.40 } },
		{ 1, { x = side * 0.90, s = 1.05 } },
	})
end

-- The great eye opens above its victim and looks down.
local function open(y: number, s: number, at: number)
	return keys(
		{
			{ at, { y = y, s = s, sy = 0.08 } },
			{ at + 0.2, { sy = 1.15 }, "back" },
			{ 0.85, { sy = 1 } },
			{ 1, { sy = 0.08 } },
		},
		0.08,
		0.92
	)
end

return PropBuild.die({
	id = "R10",
	name = "Maleye",
	palette = { cool = "#101820", hot = "#FFE066", mid = "#7A1FA2" },
	moveBeats = { gaze = { 1 }, grudge = { 5 }, omen = { 6, 7 }, scald = { 2 }, steam = { 3, 4 } },
	fx = { chip = "Chip", star = "Star4" },
	ability = { "gaze", "scald", "steam", "steam_target", "grudge", "omen_cast", "omen_target" },
	beats = {
		idle = {
			{ "one", "MalAmulet", hover({ y = 1, s = 0.68 }, { orbit = 3.6, laps = 1, bob = 0.3, beats = 2 }) },
			{
				"two",
				"MalAmulet",
				hover({ y = 1, s = 0.68 }, { orbit = 3.6, laps = 1, bob = 0.3, beats = 2, phase = 0.5 }),
			},
			seconds = 5,
		},
		summon = {
			{ "eye", "MalGreat", open(3.8, 0.75, 0.1) },
			{ "seal", "MalSeal", P.spread(FLOOR, 0.2, 1, { turn = 0.4 }) },
			seconds = 0.95,
		},
		merge = (function()
			local l, r = P.pair("MalLidL", "MalLidR", lid)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "eye", "MalDart", P.shot(0.72, 3) }, seconds = 0.4, kind = "aim" },
		hit = { { "eye", "MalGreat", P.pop(0.4, 0.42, { z = -0.8, turn = 0.4 }) }, seconds = 0.4 },
		gaze = {
			{ "eye", "MalGreat", open(5.2, 0.85, 0) },
			{
				"beam",
				"MalBeam",
				keys(
					{
						{ 0.15, { y = 4.8, pitch = -QUARTER, s = 1, sz = 0.1 } },
						{ 0.35, { sz = 1.15 }, "back" },
						{ 1, { yaw = 0.8 }, "line" },
					},
					0.05,
					0.75
				),
			},
			seconds = 0.9,
		},
		scald = {
			{
				"beam",
				"MalBeam",
				keys(
					{
						{ 0, { y = 5, pitch = -QUARTER, s = 0.8, sz = 0.2 } },
						{ 0.4, { sz = 1.4 }, "back" },
						{ 1, { s = 1 } },
					},
					0.08,
					0.6
				),
			},
			seconds = 0.35,
		},
		steam = {
			{ "seal", "MalSeal", P.spread(-1.85, 0.15, 0.65, { turn = 0.6 }) },
			{ "eye", "MalAmulet", P.rise(0, 4, 1) },
			seconds = 0.7,
			fx = "rise",
		},
		steam_target = { { "eye", "MalAmulet", P.pop(1.6, 0.9, { turn = 1 }) }, seconds = 0.35, fx = "rise" },
		grudge = {
			{
				"seal",
				"MalSeal",
				keys(
					{
						{ 0, { y = -1.85, s = 0.15 } },
						{ 0.15, { yaw = 0.3, s = 0.6 }, "back" },
						{ 0.9, { yaw = 1.2 }, "line" },
						{ 1, { s = 0.75 } },
					},
					0.05,
					0.85
				),
			},
			{
				"eye",
				"MalAmulet",
				keys({ { 0, { y = 6, s = 0.8 } }, { 0.15, { y = 3.2 }, "in" }, { 1, { y = 3 } } }, 0.05, 0.85),
			},
			seconds = 1.2,
		},
		omen_cast = {
			{ "seal", "MalSeal", P.spread(FLOOR, 0.2, 1.25, { turn = 0.6 }) },
			{ "eye", "MalGreat", P.pop(4.4, 1.05) },
			seconds = 0.55,
		},
		-- Ultimate: a great eye opens over every enemy and burns it from above.
		omen_target = {
			{ "eye", "MalGreat", open(5.6, 1, 0) },
			{
				"beam",
				"MalBeam",
				keys(
					{
						{ 0.12, { y = 5.2, pitch = -QUARTER, s = 1.1, sz = 0.1 } },
						{ 0.25, { sz = 1.15 }, "back" },
						{ 0.8, { yaw = 1.6 }, "line" },
						{ 1, { sz = 0.2 } },
					},
					0.05,
					0.85
				),
			},
			{ "seal", "MalSeal", P.spread(-1.85, 0.2, 0.65, { at = 0.15, turn = 0.8 }) },
			seconds = 1.6,
		},
	},
})
