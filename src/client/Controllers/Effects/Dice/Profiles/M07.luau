--!strict
-- M07 Tajii: a chain with a forked spearhead circles the die; spear, cleaver and three-section staff do the work
-- (props: tools/dice_props/M07.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/M07_Nullblade/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }
local DOWN = math.pi -- roll that turns a weapon point down

-- A weapon drops point first and sticks in the floor beside the die.
local function stuck(x: number, z: number, y: number, tilt: number, at: number, s: number): P.Motion
	return keys({
		{ at, { x = x, y = 13, z = z, roll = DOWN + tilt, s = s } },
		{ at + 0.3, { y = y }, "in" },
		{ at + 0.38, { roll = DOWN + tilt * 1.5 } },
		{ 1, { roll = DOWN + tilt }, "line" },
	}, 0.06, 0.8)
end

return PropBuild.die({
	id = "M07",
	name = "Tajii",
	palette = { cool = "#12493A", hot = "#E8FFF2", mid = "#5FDFA0" },
	moveBeats = {
		behead = { 6 },
		chain = { 2 },
		heavenfall = { 7, 8 },
		nullify = { 1 },
		reaper = { 5 },
		soulcut = { 3 },
		threepart = { 4 },
	},
	fx = { chip = "Chip", star = "Star4", mote = "Ember" },
	ability = {
		"nullify",
		"chain",
		"soulcut",
		"threepart",
		"reaper",
		"behead",
		"heavenfall_arm",
		"heavenfall_drop",
		"opening_spear",
	},
	beats = {
		idle = {
			{ "chain", "NullChain", hover({ y = 0.4, s = 0.95 }, { laps = 1, bob = 0.18, nod = 0.07 }) },
			{ "ring", "NullRing", hover({ y = FLOOR, s = 0.8 }, { laps = -1 }) },
			seconds = 9,
		},
		summon = {
			{ "cleaver", "NullCleaver", stuck(0.6, 2.4, 2.6, 0.12, 0, 0.95) },
			{ "spear", "NullSpear", stuck(3.4, 0.8, 2.6, -0.1, 0.12, 0.85) },
			{ "staff", "NullStaff", stuck(-3.4, 0.6, 2, 0.14, 0.24, 0.85) },
			{ "crack", "NullCrack", P.rise(FLOOR - 1, FLOOR, 0.9, { at = 0.28 }) },
			seconds = 1.2,
			at = 0.32,
		},
		-- Chains lock round the die and burst.
		merge = {
			{
				"wrap",
				"NullWrap",
				keys({
					{ 0, { y = 0.2, s = 1.5 } },
					{ 0.4, { yaw = 1.4, s = 0.9 }, "in" },
					{ 0.48, { s = 0.95 } },
					{ 0.55, { s = 1.3 } },
				}, 0.12, 0.85),
			},
			{
				"links",
				"NullLinks",
				keys({ { 0.45, { y = 0.4, s = 0.4 } }, { 1, { y = 1.2, yaw = 0.7, s = 1.45 } } }, 0.08, 0.5),
			},
			{ "ring", "NullRing", P.spread(FLOOR, 0.3, 1.25, { at = 0.4 }) },
			seconds = 0.9,
			at = 0.46,
		},
		flight = {
			{ "spear", "NullSpear", P.shot(0.5, 0, { pitch = -math.pi / 2 }), { ribbon = { 0.7, 0.18 } } },
			seconds = 0.35,
			kind = "aim",
		},
		hit = {
			{
				"slash",
				"NullSlash",
				keys({
					{ 0, { y = 0.7, z = -1.8, lean = 0.5, roll = 0.5, s = 0.2 } },
					{ 0.4, { s = 0.42 } },
					{ 1, { s = 0.46 } },
				}, 0.08, 0.4),
			},
			seconds = 0.4,
		},
		-- Boss arrives: four stakes chain it down over the null ring.
		nullify = {
			{ "anchors", "NullAnchors", P.slam(0, 1.05, 9), GROUND },
			{ "ring", "NullRing", P.spread(0.05, 0.2, 1.15, { at = 0.3, turn = 1 }), GROUND },
			seconds = 1.4,
			at = 0.35,
		},
		chain = {
			{
				"spear",
				"NullSpear",
				keys({
					{ 0, { x = 4.5, y = 6, z = -0.6, roll = DOWN - 0.7, s = 0.6 } },
					{ 0.35, { x = 0.9, y = 2, s = 0.8 }, "in" },
					{ 1, { x = 0.7, y = 1.8 }, "line" },
				}, 0.08, 0.7),
			},
			{
				"wrap",
				"NullWrap",
				keys({
					{ 0.15, { y = 0.6, s = 1.2 } },
					{ 0.5, { yaw = 1.6, s = 0.55 }, "in" },
					{ 1, { yaw = 1.8 }, "line" },
				}, 0.1, 0.7),
			},
			seconds = 0.7,
			at = 0.35,
		},
		soulcut = {
			{
				"ghost",
				"NullGhostA",
				keys(
					{ { 0, { y = 0.6, s = 0.5, a = 0.6 } }, { 1, { x = -1.6, y = 3, roll = -0.5, s = 0.7 } } },
					0.1,
					0.4
				),
			},
			{ "cleaver", "NullCleaver", P.swing(0.6, 0.7, 1, { z = -2 }) },
			seconds = 0.45,
		},
		threepart = {
			{
				"staff",
				"NullStaff",
				keys({
					{ 0, { x = 4.4, y = 8, z = -0.8, roll = DOWN - 1.9, s = 0.75 } },
					{ 0.4, { x = 1.8, y = 4.6, roll = DOWN - 0.6, s = 0.95 }, "in" },
					{ 1, { x = 1.7, y = 4.8 }, "line" },
				}, 0.08, 0.7),
				GROUND,
			},
			{ "crack", "NullCrack", P.rise(-0.8, 0, 0.62, { at = 0.38 }), GROUND },
			seconds = 0.65,
			at = 0.4,
		},
		-- Kill haste: the whole armoury runs round the die.
		reaper = {
			{
				"arsenal",
				"NullArsenal",
				keys({
					{ 0, { y = 0.4, s = 0.5 } },
					{ 0.35, { y = 1, yaw = 2.2, s = 0.95 }, "back" },
					{ 1, { yaw = 6.3 }, "line" },
				}, 0.1, 0.75),
			},
			{ "ring", "NullRing", P.spread(FLOOR, 0.4, 1.2, { turn = -1.5 }) },
			seconds = 1,
			fx = "rise",
		},
		behead = {
			{
				"slash",
				"NullSlash",
				keys({
					{ 0, { y = 1, z = -1.2, lean = 0.5, s = 0.3 } },
					{ 0.3, { s = 1.05 } },
					{ 1, { s = 1.15 }, "line" },
				}, 0.06, 0.45),
			},
			{
				"upper",
				"NullGhostA",
				keys({ { 0.1, { y = 0.9, s = 0.75, a = 0.65 } }, { 1, { x = 0.9, y = 3.2, roll = 0.5 } } }, 0.1, 0.5),
			},
			{
				"lower",
				"NullGhostB",
				keys({ { 0.1, { y = 0.9, s = 0.75, a = 0.65 } }, { 1, { x = -0.3, y = 0.3, roll = -0.1 } } }, 0.1, 0.5),
			},
			seconds = 0.6,
			at = 0.15,
		},
		-- Tap: every weapon lifts off, then the great spear falls out of the sky.
		heavenfall_arm = {
			{
				"arsenal",
				"NullArsenal",
				keys({
					{ 0, { y = 0, s = 0.6 } },
					{ 0.5, { y = 2.4, yaw = 3, s = 1.15 }, "back" },
					{ 1, { y = 9, yaw = 6, s = 0.5 }, "in" },
				}, 0.1, 0.8),
			},
			{ "ring", "NullRing", P.spread(FLOOR, 0.3, 1.5, { turn = 1.5 }) },
			seconds = 0.8,
			fx = "rise",
		},
		heavenfall_drop = {
			{
				"spear",
				"NullSpear",
				keys({
					{ 0, { y = 26, z = -0.4, roll = DOWN, s = 1.9 } },
					{ 0.28, { y = 6.4 }, "in" },
					{ 0.36, { y = 6.9 } },
					{ 1, { y = 6.6 }, "line" },
				}, 0.04, 0.8),
				GROUND,
			},
			{ "crack", "NullCrack", P.rise(-1.5, 0, 1.75, { at = 0.26 }), GROUND },
			{
				"links",
				"NullLinks",
				keys({ { 0.26, { y = 1.5, s = 0.5 } }, { 1, { y = 3.4, yaw = 0.8, s = 1.9 } } }, 0.08, 0.45),
				GROUND,
			},
			{ "ring", "NullRing", P.spread(0.05, 0.3, 2.4, { at = 0.26, turn = 0.6 }), GROUND },
			seconds = 1.3,
			at = 0.28,
			y = 1.5,
		},
		-- Merge: the spear falls out of the sky on each of the toughest enemies.
		opening_spear = {
			{
				"spear",
				"NullSpear",
				keys(
					{
						{ 0, { y = 16, roll = DOWN, s = 0.95 } },
						{ 0.3, { y = 3.2 }, "in" },
						{ 0.4, { y = 3.5 } },
						{ 1, { y = 3.3 }, "line" },
					},
					0.05,
					0.78
				),
				GROUND,
			},
			{ "crack", "NullCrack", P.rise(-1, 0, 0.7, { at = 0.28 }), GROUND },
			seconds = 0.85,
			y = 1.5,
		},
	},
})
