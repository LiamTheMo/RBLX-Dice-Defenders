--!strict
-- C12 Telekin: crossed cyan and magenta orbits, meeting arrows, force cube, twisted ring and lifting pillars
-- (props: tools/dice_props/C12.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/C12_Telekin/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function half(side: number)
	return keys({
		{ 0, { x = side * 3.0, y = 0.2, roll = side * 0.4, s = 0.88 } },
		{ 0.45, { x = side * 0.4, roll = 0, s = 1.1 }, "in" },
		{ 0.6, { x = side * 0.80 } },
		{ 1, { x = side * 1.30, s = 1.16 } },
	})
end

return PropBuild.die({
	id = "C12",
	name = "Telekin",
	palette = { cool = "#2A1F4D", hot = "#7DF3FF", mid = "#FF7AC8" },
	moveBeats = { crush = { 5, 6 }, rescue = { 3 }, shove = { 1 }, slam = { 2 }, snatch = { 4 } },
	fx = { chip = "W2Facet", star = "Star4" },
	ability = { "shove", "slam", "rescue", "snatch", "crush", "crush_zone" },
	beats = {
		idle = { { "orbits", "TelOrbits", hover({ y = 0.4, s = 1 }, { laps = 1, bob = 0.2 }) }, seconds = 6 },
		summon = {
			{
				"orbits",
				"TelOrbits",
				keys({
					{ 0, { y = 0.4, s = 0.2, yaw = 0 } },
					{ 0.4, { s = 1.15, yaw = 5 }, "back" },
					{ 1, { s = 1, yaw = 8 } },
				}, 0.06, 0.75),
			},
			{ "pillar", "TelPillar", P.rise(FLOOR - 1, FLOOR, 1.55, { sy = 1.1, turn = 1 }) },
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("TelHalfL", "TelHalfR", half)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "cube", "TelCube", P.shot(0.62, 5) }, seconds = 0.4, kind = "aim" },
		hit = { { "twist", "TelTwist", P.pull(0.2, 0.8, 0.36, { turn = 4 }) }, seconds = 0.4 },
		shove = {
			{
				"cube",
				"TelCube",
				keys(
					{ { 0, { y = 0.6, z = 4, s = 0.9 } }, { 0.45, { z = 0.4, s = 1.25 }, "in" }, { 1, { z = -3 } } },
					0.1,
					0.55
				),
			},
			seconds = 0.4,
			at = 0.4,
		},
		slam = {
			{
				"cube",
				"TelCube",
				keys({
					{ 0, { y = 6, lean = -math.pi / 2, s = 1.1 } },
					{ 0.4, { y = 1.2, s = 1.35 }, "in" },
					{ 1, { y = 1.6 } },
				}, 0.08, 0.55),
			},
			{ "twist", "TelTwist", P.spread(-1.5, 0.3, 0.8, { at = 0.35 }) },
			seconds = 0.42,
			at = 0.35,
		},
		rescue = {
			{ "pillar", "TelPillar", P.rise(-2, 0.03, 0.95, { turn = 1.5 }), GROUND },
			seconds = 0.5,
			fx = "rise",
		},
		snatch = {
			{
				"twist",
				"TelTwist",
				keys({
					{ 0, { y = -1.4, s = 0.9 } },
					{ 0.4, { y = 0.6, s = 0.6, yaw = 4 } },
					{ 1, { y = 3.4, s = 0.5, yaw = 9 }, "in" },
				}, 0.08, 0.7),
			},
			seconds = 0.5,
			fx = "pull",
		},
		crush = {
			{
				"left",
				"TelHalfL",
				keys(
					{ { 0, { x = 3, y = 0, s = 1 } }, { 0.45, { x = 0.2, s = 0.85 }, "in" }, { 1, { x = 0 } } },
					0.08,
					0.65
				),
			},
			{
				"right",
				"TelHalfR",
				keys(
					{ { 0, { x = -3, y = 0, s = 1 } }, { 0.45, { x = -0.2, s = 0.85 }, "in" }, { 1, { x = 0 } } },
					0.08,
					0.65
				),
			},
			seconds = 0.5,
			at = 0.42,
		},
		-- Ultimate: rings of light press down on the whole zone.
		crush_zone = {
			{
				"pillar",
				"TelPillar",
				keys({
					{ 0, { y = 0.03, s = 2, sy = 0.1 } },
					{ 0.25, { sy = 0.9, yaw = 1 }, "back" },
					{ 0.7, { sy = 0.6, yaw = 2.4 } },
					{ 1, { sy = 0.05, yaw = 3 }, "in" },
				}, 0.06, 0.8),
				GROUND,
			},
			{
				"twist",
				"TelTwist",
				keys({
					{ 0, { y = 6, s = 1.4 } },
					{ 0.7, { y = 1, s = 1.7, yaw = 5 }, "in" },
					{ 1, { y = 0.6, yaw = 6 } },
				}, 0.08, 0.8),
				GROUND,
			},
			seconds = 1,
			at = 0.5,
		},
	},
})
