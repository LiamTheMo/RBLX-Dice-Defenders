--!strict
-- L02 Warchant: tattered war banner, tusks, crossed bone clubs, coal comets, war drum, tusk pyre and a hellfire flower
-- (props: tools/dice_props/L02.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/L02_Warchant/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function tusks(pose, opts: any?)
	return P.pair("WarTuskR", "WarTuskL", pose, opts)
end
local function jut(x: number, z: number, s: number, at: number, y: number, turn: number?)
	return function(side: number)
		return keys({
			{ at, { x = side * x * 0.7, y = y - 3 * s, z = z, yaw = side * (turn or 0), s = s } },
			{ at + 0.35, { x = side * x, y = y }, "back" },
			{ 1, { y = y - 0.4 }, "line" },
		}, 0.08, 0.75)
	end
end

return PropBuild.die({
	id = "L02",
	name = "Warchant",
	palette = { cool = "#333411", hot = "#FFD470", mid = "#F95C00" },
	muzzleOffset = { 0, 2.18, -2.05 },
	moveBeats = { blast = { 9 }, chant = { 2 }, collapse = { 5, 6, 7, 8 }, crush = { 1 }, pyre = { 3, 4 } },
	fx = { chip = "Ember", star = "StarBurst", mote = "Star4" },
	ability = {
		"crush",
		"chant",
		"pyre",
		"pyre_loop",
		"collapse",
		"collapse_blast",
		"collapse_orb",
		"collapse_hellfire",
		"blast",
	},
	beats = {
		idle = {
			{ "banner", "WarBanner", hover({ y = FLOOR, z = 2.5, s = 0.95 }, { rock = 0.025, nod = 0.03, beats = 2 }) },
			{ "coals", "WarOrb", hover({ y = FLOOR + 0.35, s = 1.02 }, { laps = 1 }) },
			seconds = 6,
		},
		-- Tusks break out of the floor round a fire column, the banner goes up behind.
		summon = (function()
			local l, r = tusks(jut(2.7, 0, 1, 0, FLOOR))
			return {
				l,
				r,
				{ "banner", "WarBanner", P.rise(-6, FLOOR, 0.95, { at = 0.35, z = 2.5 }) },
				{ "burst", "WarBurst", P.spread(FLOOR, 0.2, 0.85, { turn = 0.6 }) },
				seconds = 1.1,
			}
		end)(),
		merge = {
			{
				"clubs",
				"WarClubs",
				keys({
					{ 0, { y = 4.5, z = -1.4, roll = -1.2, s = 0.8 } },
					{ 0.45, { y = 0.6, z = -2.2, roll = 0, s = 1.15 }, "in" },
					{ 0.6, { s = 1.02 } },
					{ 1, { y = 1, s = 1.1 } },
				}),
			},
			{ "burst", "WarBurst", P.spread(FLOOR, 0.3, 1.05, { at = 0.42, turn = 0.4 }) },
			seconds = 0.9,
		},
		flight = { { "comet", "WarComet", P.shot(0.95, 6) }, seconds = 0.4, kind = "aim" },
		hit = { { "burst", "WarBurst", P.spread(0, 0.12, 0.36, { turn = 0.5 }) }, seconds = 0.4 },
		-- A coal star drags the pack together.
		crush = {
			{
				"orb",
				"WarOrb",
				keys({ { 0, { y = 2, s = 1.5 } }, { 1, { y = 1.6, yaw = -7, s = 0.7 }, "in" } }, 0.12, 0.85),
				GROUND,
			},
			seconds = 0.8,
			fx = "pull",
		},
		chant = {
			{
				"drum",
				"WarDrum",
				keys(
					{
						{ 0, { y = 5, z = 0.6, s = 0.6 } },
						{ 0.2, { y = 2.2, s = 0.95 }, "in" },
						{ 0.28, { sy = 0.75 } },
						{ 0.45, { sy = 1.06 } },
						{ 0.55, { sy = 0.75 }, "in" },
						{ 0.75, { sy = 1.04 } },
						{ 1, { y = 2.5, sy = 1 } },
					},
					0.06,
					0.8
				),
			},
			{
				"ring",
				"WarPyre",
				keys(
					{
						{ 0.15, { y = FLOOR, s = 0.5, sy = 0.25 } },
						{ 0.6, { s = 1.15, yaw = 1.5 } },
						{ 1, { s = 1.3, yaw = 2.2 }, "line" },
					},
					0.1,
					0.55
				),
			},
			seconds = 1.2,
			at = 0.2,
		},
		pyre = {
			{ "pyre", "WarPyre", P.rise(-4, 0.05, 1, { turn = 3 }), GROUND },
			{ "burst", "WarBurst", P.spread(0.05, 0.2, 0.8, { turn = 0.5 }), GROUND },
			seconds = 0.8,
			fx = "rise",
		},
		pyre_loop = { { "pyre", "WarPyre", hover({ y = 0.05, s = 1 }, { laps = 1 }), GROUND }, loop = true, seconds = 2 },
		-- Ultimate: four tusks round a coal star, the star bursts into a hellfire flower.
		collapse = (function()
			local l, r = tusks(jut(3.4, -1.6, 1.25, 0, 0.05, 0.5), GROUND)
			local l2, r2 = tusks(jut(3.4, 1.8, 1.25, 0.12, 0.05, -0.5), GROUND)
			l2[1], r2[1] = "back_l", "back_r"
			return {
				l,
				r,
				l2,
				r2,
				{
					"orb",
					"WarOrb",
					keys({ { 0.1, { y = 5, s = 0.6 } }, { 1, { y = 3.4, yaw = -7, s = 1.2 } } }, 0.1, 0.85),
					GROUND,
				},
				seconds = 0.8,
				fx = "pull",
				y = 3,
			}
		end)(),
		collapse_blast = {
			{ "burst", "WarBurst", P.spread(-1.2, 0.3, 2.1, { turn = 0.5 }) },
			{ "burst_in", "WarBurst", P.spread(-0.6, 0.2, 1.3, { at = 0.08, turn = -0.9 }) },
			seconds = 0.8,
			at = 0.05,
		},
		collapse_orb = {
			{
				"orb",
				"WarOrb",
				keys({
					{ 0, { y = 2.6, s = 0.3 } },
					{ 0.6, { y = 3.6, yaw = -4, s = 0.95 }, "back" },
					{ 1, { y = 6, yaw = -7 }, "in" },
				}),
			},
			seconds = 0.5,
			fx = "rise",
		},
		collapse_hellfire = {
			{
				"pyre",
				"WarPyre",
				keys({
					{ 0, { y = -2, s = 1, sy = 0.4 } },
					{ 0.4, { y = -1.6, s = 1.5, sy = 1.1, yaw = 2 }, "back" },
					{ 1, { yaw = 4, sy = 1.25 }, "line" },
				}),
			},
			seconds = 0.9,
			fx = "rise",
		},
		blast = { { "burst", "WarBurst", P.spread(0.05, 0.2, 0.72, { turn = 0.4 }), GROUND }, seconds = 0.35 },
	},
})
