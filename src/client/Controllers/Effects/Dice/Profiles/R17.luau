--!strict
-- R17 Temple Lion: warm bronze and red doors: a temple step, a gate, two paws with golden claws, a head that roars, three lions that leap
-- (sheet: Assets/Models/Dice/_overhaul_v3/uruk/R17_die.png; props: tools/dice_props/R17.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- The paws come down on the die from both sides.
local function paw(side: number)
	return keys({
		{ 0, { x = side * 5, y = 5.4, z = -0.6, yaw = -side * 0.7, roll = side * 0.5, s = 0.45 } },
		{ 0.34, { x = side * 1.7, y = 2.3, roll = -side * 0.05, s = 0.62 }, "in" },
		{ 0.46, { y = 2.6 } },
		{ 1, { x = side * 2, y = 2.8, roll = side * 0.1 }, "line" },
	}, 0.08, 0.72)
end

-- One lion crosses the row in a lane of its own.
local function leap(at: number, z: number, s: number)
	return keys({
		{ at, { x = 12, y = 0, z = z, yaw = math.pi / 2, pitch = 0.1, s = s } },
		{ at + 0.36, { x = 1, y = 2.6 }, "line" },
		{ at + 0.68, { x = -10, y = 0.2, pitch = -0.12 }, "line" },
	}, 0.08, 0.78)
end

return PropBuild.die({
	id = "R17",
	name = "Temple Lion",
	palette = { cool = "#8A3A14", hot = "#FFF1B8", mid = "#FFB300" },
	moveBeats = { pride = { 2, 3 }, roar = { 1, 3 } },
	fx = { chip = "Chip", star = "Star8" },
	ability = { "roar", "pride", "burst" },
	beats = {
		idle = {
			{ "dais", "LioDais", hover({ y = FLOOR, s = 0.8 }, { bob = 0.02 }) },
			seconds = 6,
		},
		summon = {
			{ "gate", "LioGate", P.rise(FLOOR - 7, FLOOR, 0.64, { z = 1.5 }) },
			seconds = 1.3,
			at = 0.3,
		},
		merge = (function()
			local l, r = P.pair("LioPawL", "LioPawR", paw)
			return {
				l,
				r,
				{ -- fades late: half clear, a mesh this layered shows its back
					"mask",
					"LioMask",
					keys({
						{ 0.28, { y = 6, z = 0.5, lean = 0.4, s = 0.1 } },
						{ 0.5, { s = 0.74 }, "back" },
						{ 0.92, { s = 0.78 }, "line" },
						{ 1, { s = 0.3 }, "in" },
					}, 0.02, 0.96),
				},
				seconds = 1.2,
				at = 0.36,
				y = 3,
			}
		end)(),
		flight = { { "claw", "LioClaw", P.shot(0.56, 0), { ribbon = { 0.6, 0.22 } } }, seconds = 0.4, kind = "aim" },
		hit = { { "burst", "LioBurst", P.pop(0.4, 0.55, { lean = 0.7 }) }, seconds = 0.4 },
		-- A lion head rises beside the row and roars down it.
		roar = {
			{
				"head",
				"LioHead",
				keys({
					{ 0, { x = 11, y = 1, yaw = math.pi / 2, s = 0.5 } },
					{ 0.26, { x = 8.4, y = 3, s = 0.86 }, "back" },
					{ 0.36, { x = 7.9, pitch = -0.08 } },
					{ 0.84, { x = 8.3, pitch = 0 }, "line" },
					{ 1, { x = 10, y = 1 }, "in" },
				}, 0.08, 0.84),
				GROUND,
			},
			{
				"roar",
				"LioRoar",
				keys({
					{ 0.28, { x = 6, y = 2.6, yaw = math.pi / 2, s = 0.35 } },
					{ 0.9, { x = -5, s = 1.15 }, "line" },
				}, 0.08, 0.6),
				GROUND,
			},
			seconds = 1.25,
			at = 0.5,
			y = 2,
		},
		-- Merge: three lions leap over the road.
		pride = {
			{ "lion_a", "LioLeap", leap(0, 2.2, 0.62), GROUND },
			{ "lion_b", "LioLeap", leap(0.12, -0.6, 0.72), GROUND },
			{ "lion_c", "LioLeap", leap(0.26, -3, 0.62), GROUND },
			seconds = 1.35,
			at = 0.36,
			y = 1.5,
		},
		-- On every enemy the lions reach.
		burst = { { "burst", "LioBurst", P.pop(0.6, 0.75, { lean = 0.7 }) }, seconds = 0.5, at = 0.05 },
	},
})
