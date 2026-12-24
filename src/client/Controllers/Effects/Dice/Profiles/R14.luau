--!strict
-- R14 Duskveil: violet veils, crescent moon, dusk orb, curtain ring and a veiled night dome
-- (props: tools/dice_props/R14.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/R14_Duskveil/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function veil(side: number)
	return keys({
		{ 0, { x = side * 2.6, y = 3.3, roll = side * -0.2, s = 0.76 } },
		{ 0.45, { x = side * 0.0, roll = 0, s = 0.95 }, "in" },
		{ 0.6, { x = side * 0.40 } },
		{ 1, { x = side * 0.90, s = 1.00 } },
	})
end

-- The curtain ring drops and stands until its time is up.
local function curtain(s: number, grow: number, stay: number)
	return keys(
		{
			{ 0, { y = 4, s = s, sy = 0.1 } },
			{ grow, { y = 0.03, sy = 1 }, "back" },
			{ stay, { yaw = 0.15 }, "line" },
			{ 1, { y = 2.5, sy = 0.3 } },
		},
		0.03,
		0.94
	)
end

return PropBuild.die({
	id = "R14",
	name = "Duskveil",
	palette = { cool = "#231337", hot = "#D5AFFF", mid = "#8C40DF" },
	moveBeats = { dim = { 3 }, drop = { 1 }, fold = { 4 }, hush = { 2 }, nightfall = { 6, 7 }, wide = { 5 } },
	fx = { chip = "SilkBand", star = "Star4", mote = "Sparkle4" },
	ability = { "drop", "hush", "dim", "fold", "wide", "nightfall_cast", "nightfall_field" },
	beats = {
		idle = (function()
			local l, r = P.pair("DskVeilL", "DskVeilR", function(side: number)
				return hover(
					{ x = side * 0.9, y = 2.7, s = 0.82 },
					{ bob = 0.2, rock = 0.07, beats = 2, phase = if side > 0 then 0 else 0.5 }
				)
			end)
			return { l, r, { "moon", "DskMoon", hover({ y = 4, s = 0.75 }, { bob = 0.25, rock = 0.15 }) }, seconds = 5 }
		end)(),
		summon = {
			{
				"curtain",
				"DskCurtain",
				keys(
					{
						{ 0, { y = 4, s = 1.1, sy = 0.1 } },
						{ 0.3, { y = FLOOR, sy = 1 }, "back" },
						{ 0.6, {} },
						{ 1, { y = 3, yaw = 0.4, sy = 0.2 } },
					},
					0.06,
					0.82
				),
			},
			{ "moon", "DskMoon", P.pop(4.2, 1) },
			seconds = 0.95,
		},
		merge = (function()
			local l, r = P.pair("DskVeilL", "DskVeilR", veil)
			return { l, r, { "moon", "DskMoon", P.pop(4.4, 1, { at = 0.42 }) }, seconds = 0.9 }
		end)(),
		flight = { { "orb", "DskOrb", P.shot(0.72, 2) }, seconds = 0.4, kind = "aim" },
		hit = { { "moon", "DskMoon", P.pop(0.4, 0.8, { z = -0.8, turn = 0.8 }) }, seconds = 0.4 },
		drop = { { "curtain", "DskCurtain", curtain(1.1, 0.1, 0.9), GROUND }, seconds = 3, at = 0.08 },
		hush = { { "curtain", "DskCurtain", curtain(0.75, 0.3, 0.8), GROUND }, seconds = 0.65 },
		dim = {
			{
				"moon",
				"DskMoon",
				keys(
					{ { 0, { y = 6, s = 0.6 } }, { 0.35, { y = 4, s = 1.4 }, "back" }, { 1, { roll = -0.4 }, "line" } },
					0.08,
					0.8
				),
			},
			{ "ring", "DskCurtain", P.spread(FLOOR, 0.5, 1.4, { sy = 0.15 }) },
			seconds = 0.65,
			fx = "pull",
		},
		fold = (function()
			local l, r = P.pair("DskVeilL", "DskVeilR", veil, GROUND)
			return { l, r, seconds = 0.65 }
		end)(),
		wide = {
			{ "curtain", "DskCurtain", curtain(1.6, 0.08, 0.92), GROUND },
			{
				"moon",
				"DskMoon",
				keys(
					{
						{ 0, { y = 9, s = 0.6 } },
						{ 0.08, { y = 6.6, s = 1 }, "back" },
						{ 0.5, { y = 6.9 } },
						{ 1, { y = 6.5 } },
					},
					0.03,
					0.94
				),
				GROUND,
			},
			seconds = 4,
			at = 0.06,
		},
		nightfall_cast = { { "dome", "DskDome", P.pop(FLOOR, 1.05, { turn = 0.4 }) }, seconds = 0.65, fx = "rise" },
		-- Ultimate: the night dome stands over the field.
		nightfall_field = {
			{
				"dome",
				"DskDome",
				keys(
					{
						{ 0, { y = 0.03, s = 1.4, sy = 0.05 } },
						{ 0.05, { sy = 1.1 }, "back" },
						{ 0.5, { yaw = 0.8, sy = 1 }, "line" },
						{ 0.95, { yaw = 1.6 }, "line" },
						{ 1, { sy = 0.1 } },
					},
					0.02,
					0.96
				),
				GROUND,
			},
			{
				"floor",
				"DskCurtain",
				keys(
					{
						{ 0, { y = 0.03, s = 0.6, sy = 0.05 } },
						{ 0.05, { s = 1.7 }, "back" },
						{ 1, { yaw = -1.5 }, "line" },
					},
					0.02,
					0.96
				),
				GROUND,
			},
			seconds = 8,
			at = 0.04,
		},
	},
})
