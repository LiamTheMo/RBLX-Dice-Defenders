--!strict
-- E06 Scargale: circling wind crescents, whirlwind, wind arch, pinwheel shot, claw cuts and huge crossing wind scars
-- (props: tools/dice_props/E06.py, mockup: Assets/Models/Dice/_overhaul_v3/W2/E06_Scargale/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function arch(side: number)
	return keys({
		{ 0, { x = side * 3, y = 0.4, z = -0.6, roll = side * 0.6, s = 0.8 } },
		{ 0.45, { x = side * 0.5, y = 0.6, roll = 0, s = 1.05 }, "in" },
		{ 1, { x = side * 1.1, y = 1, roll = -side * 0.35, s = 1.15 } },
	})
end

return PropBuild.die({
	id = "E06",
	name = "Scargale",
	palette = { cool = "#1F4D45", hot = "#F2FFF9", mid = "#4FD0A8" },
	muzzleOffset = { 0, 2.12, 0 },
	moveBeats = { gash = { 2 }, ripple = { 3 }, ruin = { 4, 5 }, scent = { 1 } },
	fx = { chip = "W2Facet", star = "Star4" },
	ability = { "scent", "gash", "ripple", "ruin", "ruin_recoil" },
	beats = {
		idle = {
			{ "wind", "ScgCrescents", hover({ y = 0.4, s = 1.02 }, { laps = 2, bob = 0.15 }) },
			{ "swirl", "ScgRipple", hover({ y = FLOOR, s = 0.85 }, { laps = 1 }) },
			seconds = 6,
		},
		summon = {
			{
				"whirl",
				"ScgWhirl",
				keys({
					{ 0, { y = FLOOR, s = 0.7, sy = 0.2 } },
					{ 0.5, { yaw = 4, s = 1, sy = 1 }, "back" },
					{ 1, { yaw = 9, s = 1.1 }, "line" },
				}),
			},
			{ "swirl", "ScgRipple", P.spread(FLOOR, 0.3, 1, { turn = 3 }) },
			seconds = 1,
		},
		merge = (function()
			local l, r = P.pair("ScgArchR", "ScgArchL", arch)
			return { l, r, { "pin", "ScgPin", P.pop(3.4, 0.7, { at = 0.4 }) }, seconds = 0.9 }
		end)(),
		flight = { { "pin", "ScgPin", P.shot(0.6, 12), { ribbon = { 0.6, 0.22 } } }, seconds = 0.4, kind = "aim" },
		hit = { { "claws", "ScgClaws", P.swing(0.3, 0.55, 1) }, seconds = 0.4 },
		scent = {
			{
				"pin",
				"ScgPin",
				keys(
					{
						{ 0, { y = 6, roll = 0, s = 0.3 } },
						{ 0.2, { y = 5.2, roll = 3, s = 0.7 }, "back" },
						{ 1, { y = 4.9, roll = 14 }, "line" },
					},
					0.06,
					0.85
				),
				{ anchor = "enemy" },
			},
			{
				"swirl",
				"ScgRipple",
				keys(
					{ { 0, { y = -1.7, s = 0.2 } }, { 0.3, { yaw = 2, s = 0.6 } }, { 1, { yaw = 6 }, "line" } },
					0.06,
					0.85
				),
				{ anchor = "enemy" },
			},
			seconds = 1.3,
			fx = "rise",
		},
		gash = {
			{ "claws", "ScgClaws", P.swing(0.4, 0.95, 1) },
			{ "back", "ScgClaws", P.swing(0.4, 0.8, -1, { at = 0.3 }) },
			seconds = 0.54,
		},
		ripple = {
			{
				"whirl",
				"ScgWhirl",
				keys(
					{
						{ 0, { y = -1.9, s = 0.5, sy = 0.3 } },
						{ 0.45, { yaw = 4, s = 0.75, sy = 0.95 }, "back" },
						{ 1, { y = -1.4, yaw = 9 }, "line" },
					},
					0.08,
					0.7
				),
			},
			seconds = 0.52,
			fx = "rise",
		},
		-- Ultimate: crossing wind scars tear through every victim, a tornado stands over the die.
		ruin = {
			{
				"scars",
				"ScgScars",
				keys(
					{
						{ 0, { y = 0.6, s = 0.3, sz = 0.3 } },
						{ 0.3, { s = 1, sz = 1 } },
						{ 1, { yaw = 0.12, s = 1.1 }, "line" },
					},
					0.06,
					0.6
				),
				GROUND,
			},
			{ "claws", "ScgClaws", P.swing(2, 1.3, 1, { at = 0.1 }), GROUND },
			seconds = 0.71,
			at = 0.2,
		},
		ruin_recoil = {
			{
				"whirl",
				"ScgWhirl",
				keys(
					{
						{ 0, { y = FLOOR, s = 0.8, sy = 0.3 } },
						{ 0.3, { yaw = 6, s = 1.5, sy = 1.15 }, "back" },
						{ 1, { yaw = 20, s = 1.6 }, "line" },
					},
					0.06,
					0.75
				),
			},
			{ "swirl", "ScgRipple", P.spread(FLOOR, 0.4, 1.5, { turn = 6 }) },
			seconds = 1.3,
			fx = "rise",
		},
	},
})
