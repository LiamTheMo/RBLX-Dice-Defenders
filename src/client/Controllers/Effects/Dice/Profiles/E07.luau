--!strict
-- E07 Grasp: energy hand with a ringed orb, tilted rings, ring funnel, clapping hands, gravity well and crossed-ring cages
-- (props: tools/dice_props/E07.py, mockup: Assets/Models/Dice/_overhaul_v3/W3/E07_Grasp/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function clap(side: number)
	return keys({
		{ 0, { x = side * 2.4, y = 0.2, roll = side * 0.3, s = 0.85 } },
		{ 0.45, { x = -side * 0.2, y = 0.3, roll = 0, s = 1 }, "in" },
		{ 0.6, { x = side * 0.25 } },
		{ 1, { x = side * 0.8, y = 0.6 } },
	})
end

return PropBuild.die({
	id = "E07",
	name = "Grasp",
	palette = { cool = "#105668", hot = "#D3FCFF", mid = "#40F0FF" },
	muzzleOffset = { 0, 2.1, 0 },
	moveBeats = { grip = { 6 }, rescue = { 5 }, throw = { 9 }, well = { 7, 8 } },
	fx = { chip = "W2Facet", star = "Star4" },
	ability = { "pull", "fill", "telegraph", "boss_rim", "rescue", "grip", "well", "well_root", "throw" },
	extra = { bossSlowMs = 1500, pullFxMs = 1200 },
	beats = {
		idle = {
			{ "hand", "GrsHand", hover({ y = 2, z = 1, s = 0.62 }, { bob = 0.15, turn = 0.2 }) },
			{ "orb", "GrsOrb", hover({ y = 4.5, z = 0.4, s = 0.55 }, { bob = 0.15, laps = 1 }) },
			{ "rings", "GrsRings", hover({ y = 0.2, s = 1.05 }, { laps = 1 }) },
			seconds = 6,
		},
		summon = {
			{
				"funnel",
				"GrsFunnel",
				keys({
					{ 0, { y = FLOOR, s = 1.1, sy = 0.05 } },
					{ 0.5, { yaw = 1.5, sy = 1.1 }, "back" },
					{ 1, { y = FLOOR + 0.6, yaw = 3, sy = 1 }, "line" },
				}),
			},
			seconds = 1,
		},
		merge = (function()
			local l, r = P.pair("GrsHandR", "GrsHandL", clap)
			return { l, r, { "rings", "GrsRings", P.spread(0.3, 0.3, 1.2, { at = 0.4, turn = 2 }) }, seconds = 0.9 }
		end)(),
		flight = { { "orb", "GrsOrb", P.shot(0.75, 5) }, seconds = 0.4, kind = "aim" },
		hit = { { "cage", "GrsCage", P.pop(0.4, 0.6, { turn = 2 }) }, seconds = 0.4 },
		pull = {
			{ "rings", "GrsRings", P.pull(0.2, 1.8, 0.7, { turn = 5 }) },
			{ "orb", "GrsOrb", P.rise(1, 3.6, 0.9, { turn = 4 }) },
			seconds = 1.2,
			fx = "pull",
		},
		fill = {
			{
				"orb",
				"GrsOrb",
				keys(
					{
						{ 0, { y = 3.4, s = 0.25 } },
						{ 0.95, { yaw = 12, s = 0.95 }, "line" },
						{ 1, { yaw = 13, s = 0.3 }, "in" },
					},
					0.05,
					0.96
				),
			},
			seconds = 6.6,
			fx = "none",
		},
		telegraph = { { "cage", "GrsCage", P.pull(0.3, 1.7, 1, { turn = 2 }) }, seconds = 0.4, fx = "pull" },
		boss_rim = { { "rings", "GrsRings", P.pop(0.3, 0.9, { turn = 2 }) }, seconds = 0.4 },
		rescue = {
			{
				"funnel",
				"GrsFunnel",
				keys(
					{
						{ 0, { y = 0, s = 0.75, sy = 0.1 } },
						{ 0.5, { yaw = 2, sy = 1 }, "back" },
						{ 1, { y = 0.6, yaw = 4 }, "line" },
					},
					0.08,
					0.7
				),
				GROUND,
			},
			seconds = 0.62,
			fx = "rise",
		},
		grip = {
			{
				"hand",
				"GrsHand",
				keys(
					{
						{ 0, { y = -3.5, z = 0.9, s = 1, a = 1 } },
						{ 0.2, { y = -2.6, s = 1.15 }, "back" },
						{ 0.85, { yaw = 0.15, s = 1.1 }, "line" },
						{ 1, { y = -4 }, "in" },
					},
					0.05,
					0.9
				),
				{ anchor = "enemy" },
			},
			{
				"rings",
				"GrsRings",
				keys(
					{ { 0, { y = 0.2, s = 1.1 } }, { 0.25, { yaw = 1, s = 0.75 } }, { 1, { yaw = 6 }, "line" } },
					0.05,
					0.88
				),
				{ anchor = "enemy" },
			},
			seconds = 1.5,
			at = 0.15,
		},
		-- Ultimate: a gravity well opens under the crowd, everyone in it hangs in a ring cage.
		well = {
			{
				"well",
				"GrsWell",
				keys(
					{
						{ 0, { y = 0.03, s = 0.15 } },
						{ 0.12, { yaw = -1.5, s = 1.2 }, "back" },
						{ 0.9, { yaw = -12 }, "line" },
						{ 1, { yaw = -13, s = 0.2 }, "in" },
					},
					0.03,
					0.95
				),
				GROUND,
			},
			seconds = 3,
			at = 0.1,
			fx = "pull",
		},
		well_root = {
			{
				"cage",
				"GrsCage",
				keys(
					{
						{ 0, { y = 0.2, s = 1.4 } },
						{ 0.15, { yaw = 1, s = 0.95 } },
						{ 0.9, { yaw = 8 }, "line" },
						{ 1, { s = 1.3 } },
					},
					0.05,
					0.9
				),
				{ anchor = "enemy" },
			},
			seconds = 1.85,
			at = 0.1,
		},
		throw = {
			{
				"hand",
				"GrsHand",
				keys(
					{
						{ 0, { y = 0, z = 2.2, lean = 0.7, s = 1.15 } },
						{ 0.35, { lean = -0.9, z = 0.6, y = 0.6 }, "in" },
						{ 1, { lean = -1.2, y = 0.2 } },
					},
					0.1,
					0.65
				),
				GROUND,
			},
			{ "rings", "GrsRings", P.spread(0.3, 0.2, 0.8, { at = 0.3, turn = 2 }), GROUND },
			seconds = 0.76,
			at = 0.35,
		},
		status = {
			start = {
				{
					"cage",
					"GrsCage",
					keys(
						{
							{ 0, { y = 0.2, s = 1.3 } },
							{ 0.2, { yaw = 1, s = 0.8 } },
							{ 0.9, { yaw = 7 }, "line" },
							{ 1, { s = 1.1 } },
						},
						0.05,
						0.9
					),
					{ anchor = "enemy" },
				},
				seconds = 1.65,
				at = 0.1,
			},
			stop = { { "cage", "GrsCage", P.spread(0.2, 0.8, 1.2, { turn = 1 }) }, seconds = 0.25, fx = "none" },
		},
	},
})
