--!strict
-- L07 Sealcube: cage corners with paper tags, unfolding panels, locking cage, floor lattice and the shattering seal
-- (props: tools/dice_props/L07.py, mockup: Assets/Models/Dice/_overhaul_v3/W4/L07_Sealcube/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function lock(s: number)
	return function(side: number)
		return keys(
			{
				{ 0, { x = side * 4, s = s } },
				{ 0.45, { x = 0 }, "in" },
				{ 0.55, { s = s * 0.95 } },
				{ 0.7, { s = s }, "back" },
				{ 1, { s = s * 1.12 } },
			},
			0.1,
			0.7
		)
	end
end

return PropBuild.die({
	id = "L07",
	name = "Sealcube",
	palette = { cool = "#2E63D2", hot = "#E8F4FF", mid = "#3A8CFF" },
	muzzleOffset = { 0, 1.6, -2.08 },
	moveBeats = { lattice = { 2 }, panic = { 3 }, realm = { 4, 5 }, seal = { 1 } },
	fx = { chip = "W2Facet", star = "Star8", mote = "Sparkle4" },
	ability = { "seal", "lattice", "panic", "realm_drop", "realm_close" },
	beats = {
		idle = {
			{ "corners", "SealCorners", hover({ s = 0.95 }, { turn = 0.16, bob = 0.1 }) },
			{ "tag_a", "SealTag", hover({ y = 0.9, s = 0.8 }, { orbit = 3.6, laps = 1, tilt = 0.5 }) },
			{ "tag_b", "SealTag", hover({ y = 0.9, s = 0.8 }, { orbit = 3.6, laps = 1, tilt = 0.5, phase = 0.5 }) },
			seconds = 8,
		},
		-- The box folds open and lets the die out.
		summon = {
			{
				"net",
				"SealNet",
				keys({
					{ 0, { y = FLOOR, s = 0.45, sy = 2 } },
					{ 0.5, { s = 0.8, sy = 1, yaw = 0.8 }, "back" },
					{ 1, { sy = 0.4, y = FLOOR } },
				}),
			},
			{
				"corners",
				"SealCorners",
				keys({ { 0.35, { y = 1, s = 1.7, yaw = -1.2 } }, { 1, { y = 0, s = 0.95, yaw = 0 } } }),
			},
			seconds = 1.1,
		},
		merge = (function()
			local l, r = P.pair("SealHalfL", "SealHalfR", lock(1.02))
			return { l, r, { "shards", "SealShards", P.pop(0, 0.75, { at = 0.5, z = 0.6 }) }, seconds = 0.9 }
		end)(),
		flight = { { "cage", "SealCage", P.shot(0.34, 4) }, seconds = 0.4, kind = "aim" },
		hit = {
			{
				"tag",
				"SealTag",
				keys({
					{ 0, { y = 1.2, z = -1.4, s = 1.7, roll = 0.6 } },
					{ 0.4, { z = -0.9, s = 1.1, roll = 0 }, "in" },
					{ 1, {} },
				}),
			},
			seconds = 0.4,
		},
		seal = {
			{
				"cage",
				"SealCage",
				keys(
					{
						{ 0, { y = 6, s = 1.05, yaw = 0.8 } },
						{ 0.35, { y = 0.6, s = 0.78, yaw = 0 }, "in" },
						{ 0.45, { sy = 0.88 } },
						{ 0.6, { sy = 1 }, "back" },
						{ 1, { yaw = 0.25 }, "line" },
					},
					0.08,
					0.8
				),
			},
			seconds = 0.8,
		},
		lattice = {
			{
				"lattice",
				"SealLattice",
				keys({
					{ 0, { y = 0.05, s = 0.15 } },
					{ 0.4, { s = 0.85, yaw = 0 }, "back" },
					{ 1, { s = 0.9 }, "line" },
				}),
				GROUND,
			},
			seconds = 0.9,
			fx = "rise",
		},
		panic = {
			{
				"tag_a",
				"SealTag",
				keys({
					{ 0, { x = 3, y = 2, s = 1.2, roll = -0.8 } },
					{ 0.4, { x = 0.9, y = 1.2, roll = 0.2 }, "in" },
					{ 1, { x = 0.7 } },
				}),
			},
			{
				"tag_b",
				"SealTag",
				keys({
					{ 0.1, { x = -3, y = 2, s = 1.2, roll = 0.8 } },
					{ 0.5, { x = -0.9, y = 1, roll = -0.2 }, "in" },
					{ 1, { x = -0.7 } },
				}),
			},
			{ "corners", "SealCorners", P.pull(0.6, 1.1, 0.62, { turn = 0 }) },
			seconds = 0.7,
			at = 0.4,
		},
		-- Ultimate: one cage over the whole lane, then it shatters.
		realm_drop = {
			{
				"cage",
				"SealCage",
				keys(
					{
						{ 0, { y = 16, s = 2.5 } },
						{ 0.45, { y = 6.2 }, "in" },
						{ 0.55, { sy = 0.92 } },
						{ 0.7, { sy = 1 }, "back" },
						{ 1, {} },
					},
					0.1,
					0.85
				),
			},
			{ "lattice", "SealLattice", P.spread(0.05, 0.2, 1.1, { at = 0.4 }) },
			seconds = 0.7,
			at = 0.45,
		},
		realm_close = {
			{
				"shards",
				"SealShards",
				keys(
					{ { 0, { y = 4, s = 0.6 } }, { 0.5, { s = 2.2, yaw = 0.3 } }, { 1, { s = 2.6, y = 3.2 }, "line" } },
					0.06,
					0.45
				),
			},
			{
				"cage",
				"SealCage",
				keys(
					{ { 0, { y = 6.2, s = 2.5 } }, { 0.3, { y = 3, s = 1.2 }, "in" }, { 0.4, { s = 0.6 } } },
					0.05,
					0.7
				),
			},
			{ "corners", "SealCorners", keys({ { 0, { y = 4, s = 1 } }, { 1, { yaw = 0.8, s = 3.2 } } }, 0.1, 0.4) },
			seconds = 0.7,
			at = 0.05,
			y = 3,
		},
	},
})
