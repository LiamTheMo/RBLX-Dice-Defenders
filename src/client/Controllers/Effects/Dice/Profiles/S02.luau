--!strict
-- S02 Ruinshrine: red shrine gate over the die, relic posts, white-hot cuts, fire arrow, furnace; the ultimate raises the domain
-- (props: tools/dice_props/S02.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/S02_Ruinshrine/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function halves(pose: (number) -> P.Motion, rest: any): any
	local l, r = P.pair("RuinGateL", "RuinGateR", pose)
	table.insert(rest, 1, r)
	table.insert(rest, 1, l)
	return rest
end
local function relicAt(phase: number)
	return hover({ y = 0.4, s = 0.62 }, { orbit = 3.6, laps = 1, tilt = 0.5, phase = phase, rock = 0.12, beats = 2 })
end
-- A crescent flies down the lane.
local function wave(at: number, x: number, s: number, roll: number)
	return keys({
		{ at, { x = x, y = 0.8, z = -2, yaw = 1.57, roll = roll, s = s * 0.5 } },
		{ math.min(1, at + 0.7), { z = -16, s = s }, "in" },
	}, 0.15, 0.85)
end

return PropBuild.die({
	id = "S02",
	name = "Ruinshrine",
	palette = { cool = "#6E0F10", hot = "#FFEDEA", mid = "#E83A3A" },
	moveBeats = {
		arrow = { 5, 6 },
		cleave = { 2 },
		feast = { 9 },
		finger = { 8 },
		king = { 12 },
		rule = { 13 },
		scar = { 4 },
		shrine = { 14, 15, 16, 17 },
		sweep = { 3 },
		ten = { 11 },
		twin = { 7, 6 },
		volley = { 1 },
		wide = { 10 },
	},
	fx = { chip = "Chip", star = "Star4", mote = "Ember" },
	ability = {
		"volley",
		"cleave",
		"sweep",
		"scar",
		"arrow",
		"arrow_blast",
		"twin",
		"finger",
		"feast",
		"wide",
		"ten",
		"king",
		"rule",
		"shrine_rise",
		"shrine_domain",
		"shrine_cross",
		"shrine_ash",
	},
	beats = {
		idle = {
			{ "gate", "RuinGate", hover({ y = FLOOR, z = 1.5, s = 0.86 }, { bob = 0.05 }) },
			{ "floor", "RuinFloor", hover({ y = FLOOR, s = 0.85 }, { laps = 1 }) },
			{ "relic_a", "RuinRelic", relicAt(0) },
			{ "relic_b", "RuinRelic", relicAt(0.5) },
			seconds = 9,
		},
		-- The gate rams out of the ground, its halves slam together.
		summon = halves(function(side)
			return keys({
				{ 0, { x = side * 2.6, y = FLOOR - 4, z = 1.4, roll = side * 0.5, s = 0.9 } },
				{ 0.35, { y = FLOOR + 0.4 } },
				{ 0.55, { x = 0, y = FLOOR, roll = 0 }, "in" },
				{ 1, { s = 0.88 }, "line" },
			}, 0.08, 0.8)
		end, {
			{ "floor", "RuinFloor", P.spread(FLOOR, 0.2, 1.1, { at = 0.4 }) },
			{ "furnace", "RuinFurnace", P.rise(FLOOR - 3, FLOOR, 0.7, { at = 0.45, turn = 0.6 }) },
			seconds = 1.2,
		}),
		-- One cut splits the gate, the die stands in the gap.
		merge = halves(function(side)
			return keys({
				{ 0, { y = FLOOR, z = 1.2, s = 0.88 } },
				{ 0.35, {} },
				{ 0.6, { x = side * 1.8, roll = side * 0.22 } },
				{ 1, { x = side * 2.4, y = FLOOR - 1, roll = side * 0.6 }, "in" },
			}, 0.1, 0.75)
		end, {
			{
				"cut",
				"RuinCut",
				keys({
					{ 0.25, { y = 4, z = -1.4, roll = 0.8, s = 0.6 } },
					{ 0.45, { y = 1, s = 1.2 } },
					{ 1, { y = 0, s = 1.3 }, "line" },
				}, 0.1, 0.5),
			},
			{ "floor", "RuinFloor", P.spread(FLOOR, 0.3, 1.15, { at = 0.35 }) },
			seconds = 0.9,
			at = 0.4,
		}),
		flight = {
			{
				"cut",
				"RuinCut",
				P.shot(0.5, 0, { yaw = 1.57 }),
				{ ribbon = { 0.8, 0.16 } },
			},
			seconds = 0.4,
			kind = "aim",
		},
		hit = {
			{
				"cuts",
				"RuinCuts",
				keys({
					{ 0, { y = 0.8, z = -1, s = 0.25, roll = -0.4 } },
					{ 0.4, { s = 0.45, roll = 0 } },
					{ 1, { s = 0.5 } },
				}, 0.1, 0.4),
			},
			seconds = 0.4,
		},
		volley = {
			{ "cut_a", "RuinCut", P.swing(1, 0.7, 1) },
			{ "cut_b", "RuinCut", P.swing(0.6, 0.8, -1, { at = 0.25 }) },
			{ "cut_c", "RuinCut", P.swing(1.3, 0.9, 1, { at = 0.45 }) },
			seconds = 0.4,
		},
		cleave = {
			{ "cut", "RuinCut", P.swing(1, 1.35, 1) },
			{ "cuts", "RuinCuts", P.pop(0.9, 0.5, { at = 0.4, z = -0.8 }) },
			seconds = 0.5,
		},
		sweep = {
			{
				"cut",
				"RuinCut",
				keys({
					{ 0, { x = 3.5, y = 0.2, z = -4, lean = 1.4, roll = 1.2, s = 1.2 } },
					{ 0.7, { x = -3, z = -12, roll = -1.6, s = 1.9 } },
					{ 1, { x = -4, roll = -2.1 } },
				}, 0.1, 0.6),
			},
			seconds = 0.5,
			kind = "lane",
		},
		scar = {
			{ "cuts", "RuinCuts", P.pop(0.9, 0.75, { z = -0.8 }) },
			{ "floor", "RuinFloor", P.spread(0.05, 0.1, 0.55), GROUND },
			seconds = 0.5,
		},
		arrow = {
			{
				"arrow",
				"RuinArrow",
				keys({
					{ 0, { y = 1.6, z = 0, s = 0.4 } },
					{ 0.4, { z = -1, s = 1.2 }, "back" },
					{ 1, { z = -16, roll = 4 }, "in" },
				}, 0.1, 0.92),
				{ ribbon = { 1, 0.2 } },
			},
			seconds = 0.7,
			kind = "lane",
		},
		arrow_blast = {
			{ "furnace", "RuinFurnace", P.rise(-2.5, 0, 0.8, { turn = 0.8 }), GROUND },
			{ "floor", "RuinFloor", P.spread(0.05, 0.2, 0.9), GROUND },
			seconds = 0.6,
			fx = "rise",
		},
		twin = {
			{
				"arrow_a",
				"RuinArrow",
				keys({
					{ 0, { x = 1.4, y = 1.6, s = 0.4 } },
					{ 0.35, { x = 1.7, z = -1, s = 1 }, "back" },
					{ 1, { x = 0, z = -16, roll = 4 }, "in" },
				}, 0.1, 0.92),
			},
			{
				"arrow_b",
				"RuinArrow",
				keys({
					{ 0, { x = -1.4, y = 1.6, s = 0.4 } },
					{ 0.35, { x = -1.7, z = -1, s = 1 }, "back" },
					{ 1, { x = 0, z = -16, roll = -4 }, "in" },
				}, 0.1, 0.92),
			},
			seconds = 0.7,
			kind = "lane",
		},
		-- A relic is offered: it rises, spins and lights up.
		finger = {
			{
				"relic",
				"RuinRelic",
				keys({
					{ 0, { y = -1, z = -2.6, s = 0.6 } },
					{ 0.4, { y = 1.6, yaw = 3, s = 1.2 }, "back" },
					{ 1, { y = 3.6, yaw = 7, s = 0.5 }, "in" },
				}),
			},
			seconds = 0.6,
			fx = "rise",
		},
		feast = {
			{ "relic", "RuinRelic", keys({ { 0, { y = 3.6, s = 1 } }, { 1, { y = 0, yaw = 4, s = 0.3 }, "in" } }) },
			seconds = 0.3,
			fx = "pull",
		},
		wide = { { "cuts", "RuinCuts", P.pop(0.9, 0.7, { z = -0.6, roll = 0.5 }) }, seconds = 0.4 },
		ten = {
			{
				"relics",
				"RuinRelics",
				keys({
					{ 0, { y = 0.6, s = 0.2 } },
					{ 0.45, { s = 1.05, yaw = 1.4 }, "back" },
					{ 1, { y = 2.4, yaw = 2.6, s = 0.7 }, "in" },
				}),
			},
			seconds = 0.5,
		},
		king = {
			{ "cut_a", "RuinCut", P.swing(1.4, 1.5, 1) },
			{ "cut_b", "RuinCut", P.swing(1.4, 1.5, -1, { at = 0.2 }) },
			{ "floor", "RuinFloor", P.spread(0.05, 0.2, 0.9), GROUND },
			seconds = 0.5,
		},
		rule = {
			{ "gate", "RuinGate", P.slam(0, 0.85, 7, { z = 0.6 }), GROUND },
			{ "floor", "RuinFloor", P.spread(0.05, 0.2, 1, { at = 0.35 }), GROUND },
			{ "cuts", "RuinCuts", P.pop(1.2, 0.8, { at = 0.45, z = -1 }) },
			seconds = 0.9,
			at = 0.35,
		},
		-- Ultimate: gate and ten relics rise at the die, the domain opens over the lane, everything in it is cut, embers sink.
		shrine_rise = {
			{ "gate", "RuinGate", P.rise(FLOOR - 5, FLOOR, 1.25, { z = 1.8 }) },
			{
				"relics",
				"RuinRelics",
				keys({
					{ 0.1, { y = -1, s = 0.3 } },
					{ 0.6, { y = 1.4, yaw = 1.8, s = 1.25 }, "back" },
					{ 1, { y = 1.8, yaw = 2.6 }, "line" },
				}),
			},
			seconds = 0.8,
			fx = "rise",
		},
		shrine_domain = {
			{ "gate", "RuinGate", P.rise(-9, 0, 1.7, { z = 3 }), GROUND },
			{ "floor", "RuinFloor", P.spread(0.05, 0.3, 2.3, { turn = 0.3 }), GROUND },
			{ "furnace", "RuinFurnace", P.rise(-5, 0, 1.25, { at = 0.35, z = 3, turn = 0.8 }), GROUND },
			seconds = 1.1,
			fx = "rise",
		},
		shrine_cross = {
			{ "cuts", "RuinCuts", P.pop(2.4, 2, { z = -1 }) },
			{ "cut_a", "RuinCut", P.swing(2.2, 2.4, 1) },
			{ "cut_b", "RuinCut", P.swing(2.2, 2.4, -1, { at = 0.15 }) },
			seconds = 0.4,
			at = 0.2,
			y = 2,
		},
		shrine_ash = {
			{
				"gate",
				"RuinGate",
				keys({ { 0, { y = FLOOR, z = 1.8, s = 1.2 } }, { 1, { y = FLOOR - 6, s = 1.1 }, "in" } }),
			},
			{ "furnace", "RuinFurnace", P.rise(FLOOR - 2, FLOOR, 0.9, { turn = 1 }) },
			seconds = 1,
			fx = "rise",
		},
	},
})
