--!strict
-- C18 Glaive: steel glaive, two crescent blades, crescent shot, green sweep and a circle sweep
-- (props: tools/dice_props/C18.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/C18_Glaive/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function blade(side: number)
	return keys({
		{ 0, { x = side * 3.0, y = 0.2, roll = side * 0.6, s = 0.92 } },
		{ 0.45, { x = side * 0.2, roll = 0, s = 1.15 }, "in" },
		{ 0.6, { x = side * 0.60 } },
		{ 1, { x = side * 1.10, s = 1.21 } },
	})
end

return PropBuild.die({
	id = "C18",
	name = "Glaive",
	palette = { cool = "#2F7A4E", hot = "#EDE9DC", mid = "#8A9097" },
	moveBeats = { momentum = { 2 }, spin = { 3, 4 }, throw = { 1 } },
	fx = { chip = "W2ShardA", star = "Star4" },
	ability = { "throw", "momentum", "spin", "spin_hit" },
	beats = {
		idle = {
			{
				"glaive",
				"GlvGlaive",
				hover({ y = 4.4, z = 0.6, s = 0.95, roll = 1.1, lean = 0.5 }, { turn = 0.35, bob = 0.25, rock = 0.08 }),
			},
			seconds = 5,
		},
		summon = {
			{
				"circle",
				"GlvCircle",
				keys({
					{ 0, { y = 0, s = 0.4, yaw = 0 } },
					{ 0.4, { s = 1, yaw = 5 }, "back" },
					{ 1, { s = 1.1, yaw = 8 } },
				}, 0.06, 0.55),
			},
			{
				"glaive",
				"GlvGlaive",
				keys({
					{ 0, { y = 8, roll = -4, s = 1 } },
					{ 0.4, { y = 2.8, roll = 0.7 }, "in" },
					{ 1, { y = 2.6, s = 0.85 } },
				}, 0.06, 0.8),
			},
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("GlvBladeL", "GlvBladeR", blade)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "blade", "GlvShot", P.shot(0.8, 0) }, seconds = 0.4, kind = "aim" },
		hit = {
			{
				"sweep",
				"GlvSweep",
				keys({
					{ 0, { y = 0.6, z = 1, yaw = 1.2, s = 0.5 } },
					{ 0.5, { yaw = -0.4, s = 0.75 } },
					{ 1, { yaw = -1.2, s = 0.85 }, "line" },
				}, 0.08, 0.5),
			},
			seconds = 0.38,
		},
		throw = {
			{
				"glaive",
				"GlvGlaive",
				keys({
					{ 0, { y = 3.4, z = 3, lean = -0.9, roll = 0, s = 0.8 } },
					{ 0.45, { y = 0.6, z = 0, roll = 7, s = 0.9 }, "in" },
					{ 1, { z = -2, roll = 12 } },
				}, 0.08, 0.6),
			},
			seconds = 0.42,
		},
		momentum = {
			{
				"glaive",
				"GlvGlaive",
				keys({
					{ 0, { y = 3, roll = 0, s = 0.7 } },
					{ 0.6, { y = 3.6, roll = 9, s = 1.1 } },
					{ 1, { roll = 12.6 } },
				}, 0.08, 0.75),
			},
			seconds = 0.55,
			fx = "rise",
		},
		-- Ultimate: a full circle sweep round the target and a cut on everyone in it.
		spin = {
			{
				"circle",
				"GlvCircle",
				keys({
					{ 0, { y = 0.2, s = 0.5, yaw = 0 } },
					{ 0.5, { s = 1.1, yaw = -5 } },
					{ 1, { s = 1.25, yaw = -8 }, "line" },
				}, 0.08, 0.6),
			},
			{
				"glaive",
				"GlvGlaive",
				keys(
					{ { 0, { y = 1, lean = -math.pi / 2, s = 1.2, roll = 0 } }, { 1, { roll = 9 }, "line" } },
					0.1,
					0.65
				),
			},
			seconds = 0.5,
		},
		spin_hit = {
			{
				"sweep",
				"GlvSweep",
				keys({
					{ 0, { y = 0.5, z = 1.4, yaw = -1.3, s = 0.7 } },
					{ 0.5, { yaw = 0.4, s = 1.05 } },
					{ 1, { yaw = 1.2, s = 1.15 }, "line" },
				}, 0.08, 0.55),
			},
			seconds = 0.4,
		},
	},
})
