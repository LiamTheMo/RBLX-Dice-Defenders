--!strict
-- E05 Penance: chain garland with bells, chain arch, iron shackle, flail, great bell with sound rings, dragging chain, slate slabs and the absolution seal
-- (props: tools/dice_props/E05.py, mockup: Assets/Models/Dice/_overhaul_v3/W2/E05_Penance/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function cuff(side: number)
	return keys({
		{ 0, { x = side * 3.4, y = 0.2, roll = side * 0.4, s = 0.85 } },
		{ 0.45, { x = side * 0.3, y = 0.1, roll = 0, s = 1.15 }, "in" },
		{ 0.55, { x = side * 0.6 } },
		{ 1, { x = side * 0.45, y = 0.3 } },
	})
end

return PropBuild.die({
	id = "E05",
	name = "Penance",
	palette = { cool = "#3A2D2B", hot = "#FFF2D9", mid = "#D9B188" },
	muzzleOffset = { 0, 2.12, 0 },
	moveBeats = { absolution = { 5, 6 }, drag = { 2 }, quake = { 3 }, toll = { 1 }, vigil = { 4 } },
	fx = { chip = "Chip", star = "Star8" },
	ability = { "toll", "drag", "quake", "vigil", "absolution", "absolution_strip" },
	beats = {
		idle = {
			{ "garland", "PenGarland", hover({ y = 0.9, s = 1 }, { laps = 1, rock = 0.04, nod = 0.04, beats = 2 }) },
			seconds = 9,
		},
		summon = {
			{ "arch", "PenArch", P.rise(-7, FLOOR, 1, { z = 0.4 }) },
			{ "rings", "PenRings", P.spread(FLOOR, 0.2, 0.85, { turn = 0.5 }) },
			seconds = 1.1,
		},
		merge = (function()
			local l, r = P.pair("PenShackR", "PenShackL", cuff)
			return { l, r, { "rings", "PenRings", P.spread(FLOOR, 0.3, 0.95, { at = 0.42 }) }, seconds = 0.9 }
		end)(),
		flight = { { "flail", "PenFlail", P.shot(0.72, 5) }, seconds = 0.4, kind = "aim" },
		hit = { { "rings", "PenRings", P.spread(-0.6, 0.08, 0.32, { turn = 0.5 }) }, seconds = 0.4 },
		-- The great bell drops over the target and swings once.
		toll = {
			{
				"bell",
				"PenBell",
				keys(
					{
						{ 0, { y = 7, s = 0.85 } },
						{ 0.3, { y = 1.6, s = 1 }, "in" },
						{ 0.45, { y = 2, roll = 0.3 } },
						{ 0.65, { roll = -0.25 }, "inout" },
						{ 1, { y = 2.4, roll = 0.1 }, "inout" },
					},
					0.06,
					0.8
				),
				GROUND,
			},
			{ "rings", "PenRings", P.spread(0.05, 0.2, 0.95, { at = 0.28, turn = 0.6 }), GROUND },
			seconds = 0.95,
			at = 0.3,
		},
		drag = {
			{
				"chain",
				"PenChain",
				keys(
					{
						{ 0, { y = 0.4, z = 5, s = 0.9, sz = 0.3 } },
						{ 0.4, { z = 3.5, sz = 0.9 } },
						{ 1, { z = 5, sz = 0.5 }, "in" },
					},
					0.1,
					0.8
				),
			},
			{
				"shackle",
				"PenShackL",
				keys({
					{ 0.2, { x = 0.6, y = 0.2, s = 0.9 } },
					{ 0.45, { x = 0, s = 0.6 } },
					{ 1, { roll = 0.4 }, "line" },
				}),
			},
			seconds = 0.56,
		},
		quake = {
			{
				"slabs",
				"PenSlabs",
				keys(
					{
						{ 0, { y = -4, s = 1, sy = 0.5 } },
						{ 0.1, { y = 0, sy = 1.1 }, "back" },
						{ 0.86, { yaw = 0.12, sy = 1 }, "line" },
						{ 1, { y = -4 }, "in" },
					},
					0.03,
					0.95
				),
				GROUND,
			},
			seconds = 3,
			at = 0.08,
		},
		vigil = {
			{
				"bell",
				"PenBell",
				keys(
					{
						{ 0, { y = 4.6, s = 0.2 } },
						{ 0.18, { y = 3.2, s = 0.42 }, "back" },
						{ 0.4, { roll = 0.35 }, "inout" },
						{ 0.65, { roll = -0.35 }, "inout" },
						{ 1, { roll = 0.2 }, "inout" },
					},
					0.06,
					0.85
				),
				{ anchor = "enemy" },
			},
			seconds = 1.4,
			at = 0.2,
		},
		-- Ultimate: a giant bell tolls over the target, its seal stays on the strip.
		absolution = {
			{
				"bell",
				"PenBell",
				keys(
					{
						{ 0, { y = 13, s = 1.5 } },
						{ 0.32, { y = 4.2, s = 1.9 }, "in" },
						{ 0.5, { y = 5, roll = 0.18 } },
						{ 0.75, { roll = -0.15 }, "inout" },
						{ 1, { y = 5.6, roll = 0.05 }, "inout" },
					},
					0.06,
					0.8
				),
				GROUND,
			},
			{ "rings", "PenRings", P.spread(0.05, 0.3, 1.8, { at = 0.3, turn = 0.5 }), GROUND },
			seconds = 0.93,
			at = 0.32,
		},
		absolution_strip = {
			{
				"seal",
				"PenSeal",
				keys(
					{
						{ 0, { y = 0.04, s = 0.2 } },
						{ 0.1, { yaw = 0.8, s = 1.25 }, "back" },
						{ 0.9, { yaw = 2 }, "line" },
						{ 1, { yaw = 2.1, s = 1.4 } },
					},
					0.03,
					0.92
				),
				GROUND,
			},
			seconds = 4,
			at = 0.05,
			fx = "rise",
		},
	},
})
