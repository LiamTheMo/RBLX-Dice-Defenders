--!strict
-- C20 Poppet: three nails on a red thread, crossed nails, nail shot, wooden hammer and thread-bound nails
-- (props: tools/dice_props/C20.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/C20_Poppet/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function crossed(side: number)
	return keys({
		{ 0, { x = side * 3.6, y = 3, z = -1.6, roll = side * 0.6, s = 1 } },
		{ 0.45, { x = side * 0.2, roll = 0, s = 1.25 }, "in" },
		{ 0.6, { x = side * 0.4 } },
		{ 1, { x = side * 0.8, y = 3.4 } },
	})
end
-- Drives in at the first blow, sinks at the second.
local function nailed(s: number)
	return keys({
		{ 0, { y = 6, s = s } },
		{ 0.15, { y = 1.6 * s }, "in" },
		{ 0.3, { y = 1.6 * s } },
		{ 0.38, { y = 0.03 }, "in" },
		{ 1, { y = 0.03 } },
	}, 0.05, 0.8)
end
local function knock(s: number, y: number, at: number)
	return keys({
		{ at, { x = -1.4, y = y + 4.5, roll = 1, s = s } },
		{ at + 0.25, { x = 0, y = y, roll = -1.4, s = s * 1.05 }, "in" },
		{ at + 0.4, { y = y + 0.8, roll = -1.1 } },
		{ 1, { y = y + 1.6, roll = -0.8 } },
	}, 0.06, 0.6)
end

return PropBuild.die({
	id = "C20",
	name = "Poppet",
	palette = { cool = "#6B1E2A", hot = "#E9E3D0", mid = "#B8864A" },
	moveBeats = { curse = { 1 }, hammer = { 2 }, rain = { 4, 5 }, spread = { 3 } },
	fx = { chip = "Chip", star = "Star4" },
	ability = { "curse", "hammer", "spread", "rain_cast", "rain_target" },
	beats = {
		idle = { { "ring", "PopRing", hover({ y = 0.4, s = 1.05 }, { laps = 1, bob = 0.2, beats = 2 }) }, seconds = 6 },
		summon = {
			{
				"ring",
				"PopRing",
				keys(
					{ { 0, { y = 6, s = 1.3, yaw = 0 } }, { 0.35, { y = 0.3, s = 1.05 }, "in" }, { 1, { yaw = 1.5 } } },
					0.06,
					0.75
				),
			},
			{ "hammer", "PopHammer", knock(1.05, 4, 0.1) },
			seconds = 0.9,
			at = 0.35,
		},
		merge = (function()
			local l, r = P.pair("PopSideL", "PopSideR", crossed)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "nail", "PopShot", P.shot(0.7, 5) }, seconds = 0.4, kind = "aim" },
		hit = { { "nail", "PopNail", P.slam(-1.2, 0.72, 3) }, seconds = 0.4 },
		curse = { { "nail", "PopBound", nailed(1), GROUND }, seconds = 0.95, at = 0.36 },
		hammer = {
			{ "hammer", "PopHammer", knock(1, 4, 0), GROUND },
			{
				"nail",
				"PopNail",
				keys(
					{
						{ 0, { y = 1.5, s = 1 } },
						{ 0.25, { y = 1.5 } },
						{ 0.35, { y = 0.1 }, "in" },
						{ 1, { y = 0.1 } },
					},
					0.05,
					0.65
				),
				GROUND,
			},
			seconds = 0.42,
			at = 0.28,
		},
		spread = {
			{ "nail", "PopBound", nailed(0.9), GROUND },
			{ "ring", "PopRing", P.spread(1.4, 0.3, 0.7, { at = 0.36, turn = 1 }), GROUND },
			seconds = 0.95,
			at = 0.36,
		},
		-- Ultimate: the nails lift on their thread and drop on everyone.
		rain_cast = {
			{
				"ring",
				"PopRing",
				keys({ { 0, { y = 0.4, s = 0.8, yaw = 0 } }, { 1, { y = 5.4, s = 1.4, yaw = 6 }, "back" } }, 0.08, 0.7),
			},
			seconds = 0.55,
			fx = "rise",
		},
		rain_target = {
			{ "nail", "PopBound", nailed(1.3), GROUND },
			{ "ring", "PopRing", P.pull(1.8, 1, 0.5, { at = 0.3, turn = 2 }), GROUND },
			seconds = 0.95,
			at = 0.36,
		},
	},
})
