--!strict
-- E12 Black Spark: ring of black lightning, bolt strike on a jagged floor star, spear, black flash star, floor cracks and a calm halo
-- (props: tools/dice_props/E12.py, mockup: Assets/Models/Dice/_overhaul_v3/W4/E12_Black_Spark/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function half(side: number)
	return keys({
		{ 0, { x = side * 3.4, y = 0.3, lean = 0.6, s = 0.9 } },
		{ 0.45, { x = side * 0.1, y = 0.3, s = 1.02 }, "in" },
		{ 0.6, { x = side * 0.5 } },
		{ 1, { x = side * 1.3, s = 1.05 } },
	})
end

return PropBuild.die({
	id = "E12",
	name = "Black Spark",
	palette = { cool = "#5A146D", hot = "#FFF5A8", mid = "#FF3D9A" },
	muzzleOffset = { 0, 2.12, 0 },
	moveBeats = { calm = { 5, 6 }, deep = { 1 }, flash = { 2 }, quake = { 4 }, rush = { 3 } },
	fx = { chip = "W2Facet", star = "StarBurst" },
	ability = { "deep", "flash", "rush", "quake", "calm", "calm_haste" },
	beats = {
		idle = { { "bolts", "BspBolts", hover({ y = 0.3, s = 1 }, { laps = 1, bob = 0.2, beats = 2 }) }, seconds = 4 },
		summon = {
			{
				"strike",
				"BspStrike",
				keys(
					{ { 0, { y = 9, s = 1 } }, { 0.22, { y = 1.9, s = 1.1 }, "in" }, { 1, { y = 1.9, s = 1 } } },
					0.04,
					0.45
				),
			},
			{ "star", "BspStar", P.spread(FLOOR, 0.15, 1.1, { at = 0.2, turn = 0.2 }) },
			seconds = 0.9,
			at = 0.22,
		},
		merge = (function()
			local l, r = P.pair("BspHalfL", "BspHalfR", half)
			return { l, r, { "flash", "BspFlash", P.pop(2.4, 0.8, { at = 0.42, z = 0.6 }) }, seconds = 0.9 }
		end)(),
		flight = { { "spear", "BspSpear", P.shot(0.8, 3) }, seconds = 0.4, kind = "aim" },
		hit = { { "flash", "BspFlash", P.pop(0.6, 0.42, { z = -0.8, turn = 0.4 }) }, seconds = 0.4 },
		deep = {
			{
				"spear",
				"BspSpear",
				keys(
					{ { 0, { y = 0.6, z = 7, s = 1 } }, { 0.4, { z = 0, s = 1.2 }, "in" }, { 1, { z = -2.5 } } },
					0.08,
					0.6
				),
			},
			{ "star", "BspStar", P.spread(-1.8, 0.1, 0.5, { at = 0.35 }) },
			seconds = 0.69,
		},
		-- Black flash: the eight-point star snaps open on the target.
		flash = {
			{
				"flash",
				"BspFlash",
				keys(
					{
						{ 0, { y = 0.8, z = -1, roll = 0.6, s = 0.2 } },
						{ 0.3, { roll = 0, s = 1.25 }, "back" },
						{ 1, { roll = -0.1, s = 1.1 } },
					},
					0.05,
					0.55
				),
			},
			seconds = 0.43,
			at = 0.1,
		},
		rush = {
			{
				"bolts",
				"BspBolts",
				keys(
					{ { 0, { y = 0.6, s = 0.7 } }, { 0.5, { yaw = 4, s = 1.2 } }, { 1, { yaw = 9, s = 1.4 }, "line" } },
					0.08,
					0.65
				),
			},
			seconds = 0.6,
		},
		-- Ultimate: one great bolt splits the floor.
		quake = {
			{
				"strike",
				"BspStrike",
				keys(
					{ { 0, { y = 12, s = 1.4 } }, { 0.22, { y = 0, s = 1.6 }, "in" }, { 1, { s = 1.45 } } },
					0.03,
					0.42
				),
				GROUND,
			},
			{ "cracks", "BspCracks", P.spread(0.03, 0.2, 1.7, { at = 0.2, turn = 0.1 }), GROUND },
			seconds = 0.79,
			at = 0.22,
		},
		calm = { { "halo", "BspHalo", P.pull(3.4, 1.1, 0.5, { turn = 1.5 }) }, seconds = 0.68, fx = "none" },
		calm_haste = {
			{
				"halo",
				"BspHalo",
				keys(
					{
						{ 0, { y = 6, s = 0.4 } },
						{ 0.3, { y = 3.4, yaw = 1, s = 0.95 }, "back" },
						{ 1, { y = 3, yaw = 3 }, "line" },
					},
					0.08,
					0.8
				),
			},
			{ "cracks", "BspStar", P.spread(FLOOR, 0.2, 0.9, { turn = 0.4 }) },
			seconds = 1.15,
			fx = "rise",
		},
	},
})
