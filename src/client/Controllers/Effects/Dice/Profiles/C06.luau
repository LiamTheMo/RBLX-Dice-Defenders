--!strict
-- C06 Giryo: water rings and drops, two wave crests, drop comet, wrapping ribbon and a whirlpool
-- (props: tools/dice_props/C06.py, mockup: Assets/Models/Dice/_overhaul_v3/W2/C06_Ripple/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function crest(side: number)
	return keys({
		{ 0, { x = side * 3.4, y = 0.6, roll = side * 0.0, s = 0.88 } },
		{ 0.45, { x = side * 0.5, roll = 0, s = 1.1 }, "in" },
		{ 0.6, { x = side * 0.90 } },
		{ 1, { x = side * 1.40, s = 1.16 } },
	})
end

local function drop(phase: number)
	return hover({ y = 1, s = 0.7 }, { orbit = 3.5, laps = 1, bob = 0.35, beats = 2, phase = phase })
end

return PropBuild.die({
	id = "C06",
	name = "Giryo",
	palette = { cool = "#14578F", hot = "#D4F6FF", mid = "#6CE0FF" },
	moveBeats = { ribbon = { 2 }, squall = { 4 }, undertow = { 3 }, whirlpool = { 5 } },
	fx = { chip = "Bubble", star = "Star4" },
	ability = { "slow", "ribbon", "undertow", "squall", "whirlpool", "tidal" },
	extra = {
		statusMs = function(slowDuration: number?): number
			local s = if type(slowDuration) == "number" and slowDuration > 0 then slowDuration else 1.5
			return math.clamp(math.floor(s * 1000 + 0.5), 100, 2000)
		end,
	},
	beats = {
		idle = {
			{ "one", "RipDrop", drop(0) },
			{ "two", "RipDrop", drop(0.5) },
			{ "rings", "RipRings", hover({ y = FLOOR, s = 0.9 }, { turn = 0.3 }) },
			seconds = 5,
		},
		summon = {
			{ "rings", "RipRings", P.spread(FLOOR, 0.2, 1.15, { at = 0.25 }) },
			{
				"drop",
				"RipDrop",
				keys(
					{ { 0, { y = 9, s = 1.5 } }, { 0.35, { y = 2.8 }, "in" }, { 1, { y = 3.4, s = 1, yaw = 3 } } },
					0.06,
					0.65
				),
			},
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("RipCrestL", "RipCrestR", crest)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "comet", "RipComet", P.shot(0.7, 4) }, seconds = 0.15, kind = "aim" },
		hit = { { "wrap", "RipWrap", P.pop(-1.4, 0.42, { turn = 3 }) }, seconds = 0.4 },
		slow = {
			{
				"rings",
				"RipRings",
				keys({
					{ 0, { y = 0.03, s = 0.1 } },
					{ 0.15, { s = 0.5 }, "back" },
					{ 1, { s = 0.55, yaw = 2 }, "line" },
				}, 0.04, 0.8),
				GROUND,
			},
			seconds = 1.5,
			at = 0.05,
		},
		ribbon = {
			{
				"wrap",
				"RipWrap",
				keys({
					{ 0, { y = -0.5, s = 0.3 } },
					{ 0.35, { y = 0.1, s = 0.9, yaw = 3 }, "back" },
					{ 1, { y = 0.4, s = 0.75, yaw = 6 } },
				}, 0.08, 0.7),
				GROUND,
			},
			seconds = 0.65,
		},
		undertow = {
			{ "rings", "RipRings", P.pull(0.04, 1.2, 0.35, { turn = -3 }), GROUND },
			{
				"drop",
				"RipDrop",
				keys({ { 0.2, { y = 4.5, s = 1 } }, { 0.7, { y = 1, s = 0.8 }, "in" }, { 1, { y = 0.4 } } }, 0.1, 0.7),
				GROUND,
			},
			seconds = 0.65,
			fx = "pull",
		},
		squall = {
			{
				"wrap",
				"RipWrap",
				keys({
					{ 0, { y = FLOOR, s = 0.4 } },
					{ 0.3, { s = 1.15, sy = 1.6, yaw = 4 }, "back" },
					{ 1, { s = 1, yaw = 11 }, "line" },
				}, 0.06, 0.75),
			},
			{ "rings", "RipRings", P.spread(FLOOR, 0.3, 1.1) },
			seconds = 1,
		},
		-- Ultimate: a whirlpool turns under the whole zone.
		whirlpool = {
			{ "pool", "RipPool", hover({ y = 0.03, s = 1.35 }, { laps = 1 }), GROUND },
			{ "rings", "RipRings", hover({ y = 0.05, s = 1.5 }, { turn = 0.5 }), GROUND },
			loop = true,
			seconds = 1,
		},
		-- Merge: a breaking wave rolls down the lane.
		tidal = {
			{
				"wave",
				"MrgWave",
				keys(
					{
						{ 0, { y = FLOOR, z = 2, s = 0.6, sy = 0.3 } },
						{ 0.2, { z = -2, s = 1.5, sy = 1 }, "back" },
						{ 0.85, { z = -22 }, "line" },
						{ 1, { z = -25, sy = 0.15 }, "in" },
					},
					0.06,
					0.85
				),
			},
			kind = "lane",
			seconds = 1.1,
			fx = "none",
		},
		status = {
			start = {
				{
					"rings",
					"RipRings",
					keys(
						{ { 0, { y = -1.7, s = 0.1 } }, { 0.12, { s = 0.5 }, "back" }, { 1, { yaw = 2 }, "line" } },
						0.04,
						0.85
					),
					{ anchor = "enemy" },
				},
				seconds = 1.75,
				at = 0.04,
			},
			loop = {
				{ "drop", "RipDrop", hover({ y = 2.9, s = 0.5 }, { bob = 0.25, turn = 0.5 }), { anchor = "enemy" } },
				loop = true,
				seconds = 2,
			},
			stop = {
				{
					"drop",
					"RipDrop",
					keys({ { 0, { y = 2.9, s = 0.5 } }, { 1, { y = 0, s = 0.3 }, "in" } }, 0.05, 0.6),
					{ anchor = "enemy" },
				},
				seconds = 0.45,
				fx = "none",
			},
		},
	},
})
