--!strict
-- L05 Vemora: hovering robot gauntlets, hangar plates, rocket fist, stomping foot, siren horn, rockets and the giant fist
-- (props: tools/dice_props/L05.py, mockup: Assets/Models/Dice/_overhaul_v3/W3/L05_Gigabot/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local TURN = math.pi / 2
local function fists(pose, opts: any?)
	return P.pair("GigGauntR", "GigGauntL", pose, opts)
end
-- The raised fist upside down: knuckles hit y.
local function pound(y: number, s: number, from: number)
	return keys({
		{ 0, { y = y + 1.4 * s + from, roll = math.pi, s = s } },
		{ 0.35, { y = y + 1.4 * s }, "in" },
		{ 0.45, { sy = 0.86 } },
		{ 0.6, { sy = 1 }, "back" },
		{ 1, { y = y + 1.6 * s }, "line" },
	}, 0.08, 0.78)
end

return PropBuild.die({
	id = "L05",
	name = "Vemora",
	palette = { cool = "#411983", hot = "#F6EEFF", mid = "#A24BFF" },
	muzzleOffset = { 0, 1.6, -2.08 },
	moveBeats = {
		aftershock = { 4 },
		missiles = { 6 },
		muster = { 5 },
		rampage = { 7, 8, 9 },
		roar = { 3 },
		stomp = { 1 },
		tremor = { 2 },
	},
	fx = { chip = "Chip", star = "StarBurst", mote = "Sparkle4" },
	ability = {
		"stomp",
		"tremor",
		"roar",
		"aftershock",
		"muster",
		"missiles",
		"rampage_fist",
		"rampage_slam",
		"rampage_mark",
		"stamp",
	},
	beats = {
		idle = {
			{
				"left",
				"GigGauntR",
				hover({ x = 3.25, y = 0.5, z = -0.3, s = 0.68 }, { bob = 0.2, turn = 0.12, beats = 2 }),
			},
			{
				"right",
				"GigGauntL",
				hover({ x = -3.25, y = 0.5, z = -0.3, s = 0.68 }, { bob = 0.2, turn = -0.12, beats = 2, phase = 0.5 }),
			},
			{ "horn", "GigHorn", hover({ y = 3.2, z = 1.5, lean = 0.35, s = 0.42 }, { turn = 0.9 }) },
			seconds = 6,
		},
		summon = (function()
			local l, r = fists(function(side)
				return keys({
					{ 0.35, { x = side * 1.5, y = -2, s = 0.4 } },
					{ 0.75, { x = side * 3.6, y = 0.9, yaw = -side * 0.5, s = 0.85 }, "back" },
					{ 1, { x = side * 3.25, y = 0.5, yaw = 0, s = 0.68 } },
				})
			end)
			return {
				{
					"hangar",
					"GigHangar",
					keys({
						{ 0, { y = FLOOR - 0.4, s = 0.75, sx = 0.5 } },
						{ 0.4, { y = FLOOR, s = 1, sx = 1.05 }, "back" },
						{ 1, { sx = 1.2, y = FLOOR - 0.5 }, "inout" },
					}),
				},
				l,
				r,
				seconds = 1.1,
			}
		end)(),
		-- The gauntlets smash together over the die.
		merge = (function()
			local l, r = fists(function(side)
				return keys({
					{ 0, { x = side * 5.6, y = 0.6, z = -1.2, yaw = side * TURN, s = 0.95 } },
					{ 0.45, { x = side * 1.5, z = -2.4 }, "in" },
					{ 0.6, { x = side * 2.4 } },
					{ 1, { x = side * 3.2, yaw = side * 0.4 } },
				})
			end)
			return {
				l,
				r,
				{
					"rings",
					"GigRings",
					keys({ { 0.42, { y = 0.6, z = -2, s = 0.3 } }, { 1, { z = -2.6, s = 1.1 } } }, 0.08, 0.4),
				},
				seconds = 0.9,
			}
		end)(),
		flight = { { "fist", "GigRocketFist", P.shot(0.6, 3) }, seconds = 0.4, kind = "aim" },
		hit = { { "rubble", "GigRubble", P.spread(-0.6, 0.12, 0.36) }, seconds = 0.4 },
		stomp = {
			{ "foot", "GigFoot", P.slam(0.05, 1.05, 7), GROUND },
			{ "rubble", "GigRubble", P.spread(0.05, 0.3, 0.85, { at = 0.33 }), GROUND },
			seconds = 0.7,
			at = 0.33,
		},
		tremor = {
			{ "rubble", "GigRubble", P.spread(FLOOR, 0.5, 1.35, { turn = 0.3 }) },
			{
				"rings",
				"GigRings",
				keys(
					{ { 0, { y = FLOOR + 0.4, lean = TURN, s = 0.4 } }, { 1, { y = FLOOR + 0.1, s = 1.5 } } },
					0.08,
					0.5
				),
			},
			seconds = 0.9,
		},
		roar = {
			{
				"horn",
				"GigHorn",
				keys({
					{ 0, { y = 2.4, z = 0.6, lean = -0.2, s = 0.5 } },
					{ 0.25, { y = 3.2, s = 1.05 }, "back" },
					{ 0.5, { s = 0.95 } },
					{ 0.75, { s = 1.08 } },
					{ 1, { s = 1 } },
				}),
			},
			{
				"rings",
				"GigRings",
				keys({ { 0.15, { y = 3.2, z = -1, s = 0.4 } }, { 1, { y = 2.6, z = -5, s = 1.3 } } }, 0.1, 0.5),
			},
			seconds = 1,
		},
		aftershock = { { "rubble", "GigRubble", P.spread(-1.2, 0.2, 0.75, { turn = 0.3 }) }, seconds = 0.5 },
		muster = (function()
			local l, r = fists(function(side)
				return keys({
					{ 0, { x = side * 3, y = -1, pitch = 0, s = 0.6 } },
					{ 0.4, { x = side * 3.4, y = 2.2, pitch = TURN, s = 1 }, "back" },
					{ 0.7, { y = 1.7 } },
					{ 1, { y = 2.4 } },
				})
			end)
			return {
				l,
				r,
				{ "rubble", "GigRubble", P.spread(FLOOR, 0.4, 1, { turn = 0.4 }) },
				seconds = 1.1,
				fx = "rise",
			}
		end)(),
		missiles = {
			{
				"rocket",
				"GigRocket",
				keys({
					{ 0, { x = 3.4, y = 9.5, lean = -TURN, roll = -0.35, s = 1.1 } },
					{ 0.5, { x = 0, y = 1, roll = 0 }, "in" },
					{ 0.55, { s = 0.1 } },
					{ 1, {} },
				}, 0.08, 0.55),
			},
			{ "rubble", "GigRubble", P.spread(-1, 0.1, 0.6, { at = 0.48 }) },
			seconds = 0.8,
			at = 0.5,
		},
		-- Ultimate: the great fist goes up over the die and comes down on the pack.
		rampage_fist = {
			{
				"tower",
				"GigTower",
				keys({
					{ 0, { y = 1, s = 0.7 } },
					{ 0.6, { y = 6.8, s = 1.3, yaw = 0.4 }, "back" },
					{ 1, { y = 9, s = 1.35 }, "in" },
				}),
			},
			{
				"rings",
				"GigRings",
				keys({ { 0, { y = FLOOR + 0.4, lean = TURN, s = 0.5 } }, { 1, { y = 2, s = 1.4 } } }, 0.08, 0.5),
			},
			seconds = 0.5,
			fx = "rise",
		},
		rampage_slam = { { "tower", "GigTower", pound(0.05, 1.9, 14), GROUND }, seconds = 0.7, at = 0.35 },
		rampage_mark = {
			{ "rubble", "GigRubble", P.spread(0.05, 0.2, 1.7, { at = 0.33, turn = 0.4 }), GROUND },
			{ "rubble_in", "GigRubble", P.spread(0.05, 0.1, 0.9, { at = 0.33, turn = -0.6 }), GROUND },
			seconds = 0.7,
			fx = "none",
		},
		-- Merge: one giant robot foot stamps the front enemies flat.
		stamp = {
			{ "foot", "MrgFoot", P.slam(0, 1.7, 16), GROUND },
			{ "burst", "MrgBurst", P.spread(0.05, 0.2, 1.6, { at = 0.33, turn = 0.3 }), GROUND },
			seconds = 1.05,
			at = 0.35,
			y = 1,
		},
	},
})
