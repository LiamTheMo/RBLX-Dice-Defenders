--!strict
-- S09 Ashtara: morning star: silk that is pink outside and teal inside, golden light. One long veil winds through the enemies, seven turn round
-- them, a lion of light leaps along the road, the morning star comes down between two curtains (sheet: Assets/Models/Dice/_overhaul_v3/uruk/
-- S09_die.png; props: tools/dice_props/S09.py, uruk.py; Legends of Uruk, docs/EVENT_URUK.md).
local M = require(script.Parent.Parent.MythicBuild)
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }
local LIGHT = { "#FFFFFF", "#FFE9A8", "#FFB02E" }

-- The two halves of the star meet over the die and stand upright (they are cut between two points).
local function half(side: number)
	return keys({
		{ 0, { x = side * 5, y = 4.6, lean = 0.55, roll = side * 1.6 + 0.39, s = 0.5 } },
		{ 0.42, { x = 0, y = 6.2, roll = 0.39, s = 0.74 }, "in" },
		{ 0.52, { s = 0.86 }, "back" },
		{ 1, { y = 6.5, s = 0.8 }, "line" },
	}, 0.08, 0.8)
end

-- One of two curtains: closed until `at`, then swept aside.
local function curtain(at: number, y: number, s: number, gap: number)
	return function(side: number)
		return keys({
			{ 0, { x = side * -1.2 * s, y = y - 1, s = s * 0.9, sy = 0.7 } },
			{ at * 0.6, { y = y, s = s, sy = 1 } },
			{ at, { x = side * -0.8 * s } },
			{ at + 0.26, { x = side * gap, roll = side * -0.16 }, "back" },
			{ 1, { x = side * (gap + 1), y = y + 1, roll = side * -0.3 }, "line" },
		}, 0.08, 0.72)
	end
end

return PropBuild.die({
	id = "S09",
	name = "Ashtara",
	palette = { cool = "#C21760", hot = "#FFE9A8", mid = "#FFB02E" },
	moveBeats = { daybreak = { 4, 6 }, eightpoint = { 5, 6 }, starfall = { 3 }, veil = { 1, 6 }, veils = { 2, 6 } },
	fx = { chip = "Sparkle4", star = "Star8", mote = "Sparkle4" },
	ability = { "veil", "veils", "starfall", "daybreak", "eightpoint", "spark" },
	beats = {
		idle = {
			{ "veils", "IshVeils", hover({ y = FLOOR + 0.3, s = 0.9 }, { laps = 1, bob = 0.2, beats = 2 }) },
			{ "stars", "IshTwinkles", hover({ y = FLOOR + 0.2, s = 0.94 }, { turn = 0.35, bob = 0.3, beats = 2 }) },
			seconds = 12,
		},
		-- Two curtains part, light falls on the star in the floor.
		summon = (function()
			local l, r = P.pair("IshCurtainL", "IshCurtainR", curtain(0.3, FLOOR, 0.86, 1.5))
			return { l, r, { "floor", "IshFloor", P.spread(FLOOR, 0.1, 0.84, { at = 0.26 }) }, seconds = 1.7, at = 0.36 }
		end)(),
		-- Her sign over the die: the star in an open moon, rays behind it.
		merge = (function()
			local l, r = P.pair("IshHalfL", "IshHalfR", half)
			return {
				l,
				r,
				{
					"moon",
					"IshCrescent",
					keys({
						{ 0.1, { y = 2.4, lean = 0.55, s = 0.3 } },
						{ 0.42, { y = 5.6, s = 0.86 }, "back" },
						{ 1, { y = 5.9, s = 0.9 }, "line" },
					}, 0.1, 0.78),
				},
				{ "rays", "IshSpark", P.pop(5, 1.7, { at = 0.4, z = 1.7, lean = 0.55, turn = 0 }) },
				seconds = 1.2,
			}
		end)(),
		flight = { { "star", "IshShard", P.shot(0.78, 0), { ribbon = { 0.55, 0.24 } } }, seconds = 0.42, kind = "aim" },
		hit = { { "spark", "IshSpark", P.pop(0.4, 0.62, { lean = 0.7 }) }, seconds = 0.4 },
		-- One long veil winds through the row of enemies.
		veil = {
			{
				"veil",
				"IshWeave",
				keys({
					{ 0, { x = 6, y = 2.3, s = 0.55, sx = 0.2 } },
					{ 0.4, { x = 0, s = 0.92, sx = 1, pitch = -1.6 } },
					{ 1, { x = -5, pitch = -3.4, s = 0.95 }, "line" },
				}, 0.1, 0.6),
				GROUND,
			},
			seconds = 0.95,
			at = 0.28,
			y = 2,
		},
		-- Merge: seven veils turn round the enemies like a pinwheel and close in.
		veils = {
			{
				"veils",
				"IshWhirl",
				keys({
					{ 0, { y = 0.1, yaw = -1.6, s = 0.4 } },
					{ 0.34, { yaw = 0.6, s = 1.12 } },
					{ 0.6, { yaw = 2.2, s = 1 }, "inout" },
					{ 1, { yaw = 4.4, y = 0.8, s = 0.86 }, "line" },
				}, 0.08, 0.68),
				GROUND,
			},
			seconds = 1.25,
			at = 0.36,
			y = 2,
		},
		-- Ultimate: the curtains tear open over the road and the morning star comes down between them in a shaft of light.
		starfall = (function()
			local l, r = P.pair("IshCurtainL", "IshCurtainR", curtain(0.24, 4.5, 1.5, 4), GROUND)
			return {
				{
					"star",
					"IshFall",
					keys({
						{ 0.14, { y = 26, lean = 0.35, s = 1.5 } },
						{ 0.44, { y = 1.6, s = 1.7 }, "in" },
						{ 0.5, { y = 0.6, sy = 0.9 } },
						{ 0.6, { y = 1.2, sy = 1, s = 1.8 }, "back" },
						{ 1, { y = 1.6, s = 1.86 }, "line" },
					}, 0.04, 0.72),
					GROUND,
				},
				l,
				r,
				{ "floor", "IshFloor", P.spread(0.06, 0.2, 2.3, { at = 0.43 }), GROUND },
				seconds = 2.2,
				at = 0.44,
				y = 2.5,
				add = { M.shaft("light", "full", 420, 1500, 24, LIGHT, 0) },
			}
		end)(),
		-- Evolution 1: a lion of light leaps along the row.
		daybreak = {
			{
				"lion",
				"IshLion",
				keys({
					{ 0, { x = 12, y = 0.6, yaw = math.pi / 2, roll = 0, s = 0.8 } },
					{ 0.42, { x = 1, y = 3.6, s = 1.35 } },
					{ 0.72, { x = -7, y = 1.8 }, "line" },
					{ 1, { x = -14, y = 0.4, s = 1.2 }, "line" },
				}, 0.1, 0.8),
				GROUND,
			},
			{
				"road",
				"IshRoad",
				keys({
					{ 0, { x = 8, y = 0.05, s = 1, sx = 0.1 } },
					{ 0.55, { x = 0, sx = 1 } },
					{ 1, { x = -3, sz = 0.4 }, "line" },
				}, 0.08, 0.6),
				GROUND,
			},
			seconds = 1,
			at = 0.42,
			y = 1.5,
		},
		-- Evolution 2: eight stars stand round the enemies on a ring, then strike inwards.
		eightpoint = {
			{
				"stars",
				"IshEight",
				keys({
					{ 0, { y = 0.1, yaw = -0.5, s = 0.5 } },
					{ 0.3, { yaw = 0, s = 1.05 }, "back" },
					{ 0.5, { yaw = 0.06 }, "line" },
					{ 0.64, { yaw = 0.5, s = 0.34 }, "in" },
					{ 1, { s = 0.24 }, "line" },
				}, 0.1, 0.7),
				GROUND,
			},
			seconds = 0.95,
			at = 0.6,
			y = 1.5,
		},
		-- On every enemy one of the big scenes hits.
		spark = {
			{ "spark", "IshSpark", P.pop(0.6, 0.85, { lean = 0.7, turn = 0 }) },
			seconds = 0.5,
			at = 0.05,
		},
	},
})
