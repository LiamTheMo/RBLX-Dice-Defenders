--!strict
-- R13 Hemobow: ruby crystal bow, two limbs, feathered arrow, ruby pool and a comet arrow
-- (props: tools/dice_props/R13.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/R13_Hemobow/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function limb(side: number)
	return keys({
		{ 0, { x = side * 3.2, y = 2.7, roll = side * -0.3, s = 0.80 } },
		{ 0.45, { x = side * 0.0, roll = 0, s = 1 }, "in" },
		{ 0.6, { x = side * 0.40 } },
		{ 1, { x = side * 0.90, s = 1.05 } },
	})
end

local function fall(y: number, s: number)
	return keys(
		{ { 0, { y = y, s = s } }, { 0.4, { y = 0.1, s = s * 1.1 }, "in" }, { 1, { y = -0.2, sy = 0.8 } } },
		0.06,
		0.62
	)
end

return PropBuild.die({
	id = "R13",
	name = "Hemobow",
	palette = { cool = "#530C21", hot = "#F1C5BF", mid = "#C42D42" },
	moveBeats = { beam = { 1, 2 }, charge = { 3 }, comet = { 5, 6 }, pool = { 4 } },
	fx = { chip = "BloodBead", star = "Star4" },
	ability = { "piercing_arrow", "piercing_follow", "charged_arrow", "blood_pool", "comet_launch", "comet_hit" },
	beats = {
		idle = {
			{ "bow", "HemBow", hover({ y = 3.4, s = 0.85 }, { bob = 0.25, rock = 0.12, beats = 2 }) },
			{ "arrow", "HemArrow", hover({ y = 0.4, s = 0.5 }, { orbit = 3.6, laps = 1, bob = 0.2 }) },
			seconds = 5,
		},
		summon = {
			{ "pool", "HemPool", P.spread(FLOOR, 0.15, 1, { turn = 0.4 }) },
			{ "bow", "HemBow", P.rise(-2, 3.4, 0.95) },
			seconds = 0.95,
		},
		merge = (function()
			local l, r = P.pair("HemLimbL", "HemLimbR", limb)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "arrow", "HemArrow", P.shot(0.72, 3), { ribbon = { 0.4, 0.2 } } }, seconds = 0.4, kind = "aim" },
		hit = { { "pool", "HemPool", P.spread(-0.4, 0.06, 0.3, { lean = QUARTER }) }, seconds = 0.4 },
		piercing_arrow = {
			{
				"arrow",
				"HemArrow",
				keys(
					{
						{ 0, { y = 0.5, z = 7, s = 1.1 } },
						{ 0.45, { z = 0, yaw = 0, s = 1.25 }, "in" },
						{ 1, { z = -5 }, "line" },
					},
					0.08,
					0.68
				),
			},
			seconds = 0.4,
		},
		piercing_follow = {
			{
				"arrow",
				"HemArrow",
				keys({ { 0, { y = 0.5, z = 5, roll = 0, s = 0.9 } }, { 1, { z = -5, roll = 4 }, "line" } }, 0.12, 0.7),
			},
			seconds = 0.4,
		},
		charged_arrow = {
			{
				"arrow",
				"HemArrow",
				keys(
					{
						{ 0, { y = 6, z = 4, lean = -0.9, s = 1.2 } },
						{ 0.45, { y = 0.6, z = 0, s = 1.5 }, "in" },
						{ 1, { y = 0.4 } },
					},
					0.08,
					0.65
				),
			},
			{ "pool", "HemPool", P.spread(-1.85, 0.1, 0.4, { at = 0.4 }) },
			seconds = 0.4,
		},
		blood_pool = {
			{
				"pool",
				"HemPool",
				keys(
					{
						{ 0, { y = 0.03, s = 0.2 } },
						{ 0.1, { yaw = 0.1, s = 1.1 }, "back" },
						{ 0.9, { yaw = 0.4 }, "line" },
						{ 1, { s = 0.6 } },
					},
					0.03,
					0.92
				),
				GROUND,
			},
			seconds = 3,
			at = 0.05,
		},
		comet_launch = {
			{ "bow", "HemBow", P.pop(3.6, 1.3) },
			{
				"arrow",
				"HemArrow",
				keys({ { 0.2, { y = 3, lean = QUARTER, s = 1.2 } }, { 1, { y = 12 }, "in" } }, 0.08, 0.8),
			},
			seconds = 0.55,
			fx = "rise",
		},
		-- Ultimate: the arrow comes back down as a comet.
		comet_hit = {
			{ "comet", "HemComet", fall(12, 1.15) },
			{ "pool", "HemPool", P.spread(-1.85, 0.1, 0.75, { at = 0.36, turn = 0.4 }) },
			seconds = 0.4,
			at = 0.4,
		},
	},
})
