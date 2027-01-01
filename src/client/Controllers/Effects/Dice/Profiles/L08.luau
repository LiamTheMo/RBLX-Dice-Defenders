--!strict
-- L08 Mahuragu: eight-spoked judgement wheel over the die, lesson jewels, ivory blades, great halo and the golden verdict sword
-- (props: tools/dice_props/L08.py, mockup: Assets/Models/Dice/_overhaul_v3/W4/L08_Arbiter/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- A lesson: the wheel turns one notch and its jewel lights up.
local function learn(jewel: string)
	return {
		{
			"jewel",
			jewel,
			keys({
				{ 0, { y = 2.6, z = 0.6, s = 0.2 } },
				{ 0.45, { y = 4, s = 0.95 }, "back" },
				{ 1, { y = 4.3 }, "line" },
			}),
		},
		{
			"wheel",
			"ArbWheel",
			keys({
				{ 0, { y = 2.9, z = 1.5, lean = -0.2, s = 0.72 } },
				{ 0.5, { yaw = 0.785, s = 0.92 }, "back" },
				{ 1, { s = 0.85 } },
			}),
		},
		seconds = 0.5,
		y = 3.6,
	}
end
local blue: any = learn("ArbBlue")
blue.seconds = 0.5
local red: any = learn("ArbRed")
red.seconds = 0.6

return PropBuild.die({
	id = "L08",
	name = "Mahuragu",
	palette = { cool = "#366737", hot = "#FFFFF4", mid = "#A8FF3C" },
	muzzleOffset = { 0, 1.6, -2.08 },
	moveBeats = {
		chip = { 5 },
		halo = { 8 },
		learnB = { 2 },
		learnG = { 1 },
		learnK = { 3 },
		prime = { 6 },
		reckon = { 7 },
		turn = { 4 },
		verdict = { 9, 10 },
	},
	fx = { chip = "W2Facet", star = "Star8", mote = "Sparkle4" },
	ability = {
		"learng",
		"learnb",
		"learnk",
		"turn",
		"chip",
		"prime",
		"reckon",
		"halo",
		"verdict_rise",
		"verdict_slam",
	},
	beats = {
		idle = {
			{ "wheel", "ArbWheel", hover({ y = 3.3, z = 1.5, lean = -0.2, s = 0.85 }, { bob = 0.15, laps = 1 }) },
			{ "floor", "ArbFloor", hover({ y = FLOOR, s = 0.72 }, { laps = -1 }) },
			seconds = 8,
		},
		summon = {
			{
				"wheel",
				"ArbWheel",
				keys({
					{ 0, { y = 9, z = 0, s = 1.4 } },
					{ 0.5, { y = 2.8, yaw = 3, s = 1 } },
					{ 1, { y = 3.3, z = 1.5, lean = -0.2, yaw = 4, s = 0.85 }, "inout" },
				}),
			},
			{ "floor", "ArbFloor", P.spread(FLOOR, 0.2, 0.95, { turn = -1.6 }) },
			seconds = 1.1,
		},
		merge = {
			{
				"left",
				"ArbUpright",
				keys({
					{ 0, { x = 5, y = 0.2, z = -2.3, roll = 3, s = 0.7 } },
					{ 0.45, { x = 1.5, roll = 0, s = 0.8 }, "in" },
					{ 1, { x = 1.9, roll = -0.8 } },
				}),
			},
			{
				"right",
				"ArbUpright",
				keys({
					{ 0, { x = -5, y = 0.2, z = -2.3, roll = -3, s = 0.7 } },
					{ 0.45, { x = -1.5, roll = 0, s = 0.8 }, "in" },
					{ 1, { x = -1.9, roll = 0.8 } },
				}),
			},
			{ "floor", "ArbFloor", P.spread(FLOOR, 0.4, 1, { at = 0.42, turn = 1 }) },
			seconds = 0.9,
		},
		flight = {
			{
				"blade",
				"ArbCrescent",
				keys(
					{ { 0, { pitch = 0.3, s = 0.6 } }, { 0.25, { s = 0.95 } }, { 1, { s = 1 }, "line" } },
					0.05,
					0.999
				),
			},
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "shard", "ArbShard", P.slam(1, 0.7, 2.4) }, seconds = 0.4 },
		learng = learn("ArbGreen"),
		learnb = blue,
		learnk = red,
		turn = {
			{
				"wheel",
				"ArbUpright",
				keys({
					{ 0, { y = 1.2, z = -0.6, roll = -3, s = 0.5 } },
					{ 0.5, { roll = 0, s = 1.05 }, "back" },
					{ 1, { roll = 0.785 }, "inout" },
				}),
			},
			seconds = 0.7,
		},
		chip = {
			{ "shard_a", "ArbShard", P.slam(0.9, 0.95, 5, { roll = 0.35, x = -0.5 }) },
			{ "shard_b", "ArbShard", P.slam(0.7, 0.75, 5, { at = 0.15, roll = -0.3, x = 0.7 }) },
			seconds = 0.4,
			at = 0.4,
		},
		prime = {
			{
				"wheel",
				"ArbUpright",
				keys({
					{ 0, { y = 1.4, z = 2, s = 0.5 } },
					{ 0.4, { y = 2.4, s = 1.1, roll = 0.785 }, "back" },
					{ 1, { roll = 1.2 }, "line" },
				}),
			},
			{
				"rays",
				"ArbRays",
				keys({
					{ 0.25, { y = 2.4, z = 2, s = 0.4 } },
					{ 0.6, { s = 0.85, roll = -0.4 }, "back" },
					{ 1, { roll = -0.7, s = 0.95 }, "line" },
				}),
			},
			seconds = 0.9,
		},
		reckon = {
			{
				"wheel",
				"ArbWheel",
				keys({
					{ 0, { y = 3.3, z = 1.5, lean = -0.2, s = 0.85 } },
					{ 0.5, { y = 1, z = 0, lean = 0, yaw = 6, s = 1.7 } },
					{ 1, { y = FLOOR + 0.2, yaw = 9, s = 2 } },
				}),
			},
			{ "floor", "ArbFloor", P.spread(FLOOR, 0.6, 1.2, { at = 0.3, turn = -1 }) },
			seconds = 1,
		},
		halo = {
			{
				"halo",
				"ArbGreat",
				keys({
					{ 0, { y = 1.5, z = 2.3, s = 0.4 } },
					{ 0.4, { y = 2.6, s = 0.95, roll = 0.4 }, "back" },
					{ 1, { roll = 1 }, "line" },
				}),
			},
			{
				"rays",
				"ArbRays",
				keys({
					{ 0.2, { y = 2.6, z = 2.4, s = 0.6 } },
					{ 0.55, { s = 1.3 }, "back" },
					{ 1, { s = 1.4, roll = -0.4 }, "line" },
				}),
			},
			seconds = 0.9,
		},
		-- Ultimate: the great wheel rises over the accused, the golden sword falls through it.
		verdict_rise = {
			{
				"wheel",
				"ArbGreat",
				keys({
					{ 0, { y = 2, z = 0.8, s = 0.4 } },
					{ 0.6, { y = 6, s = 1.35, roll = 0.785 }, "back" },
					{ 1, { roll = 1 }, "line" },
				}),
			},
			{ "rays", "ArbRays", P.pop(6, 1.5, { at = 0.2, z = 0.9 }) },
			seconds = 0.5,
			fx = "rise",
		},
		verdict_slam = {
			{ "sword", "ArbPillar", P.slam(-0.4, 1.25, 14), GROUND },
			{ "floor", "ArbFloor", P.spread(0.05, 0.2, 1.25, { at = 0.33, turn = 0.6 }), GROUND },
			seconds = 0.7,
			at = 0.35,
		},
	},
})
