--!strict
-- R11 Bassline: big music notes, loudspeakers, sound rings and an equaliser well
-- (props: tools/dice_props/R11.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/R11_Bassline/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function speaker(side: number)
	return keys({
		{ 0, { x = side * 4.2, y = 0.1, roll = side * 0.0, s = 0.76 } },
		{ 0.45, { x = side * 2.8, roll = 0, s = 0.95 }, "in" },
		{ 0.6, { x = side * 3.20 } },
		{ 1, { x = side * 3.70, s = 1.00 } },
	})
end

local function note(phase: number)
	return hover({ y = 0.8, s = 0.72 }, { orbit = 3.7, laps = 1, bob = 0.4, rock = 0.25, beats = 3, phase = phase })
end

return PropBuild.die({
	id = "R11",
	name = "Bassline",
	palette = { cool = "#3B2A6E", hot = "#FFFFFF", mid = "#9AA5FF" },
	moveBeats = { crescendo = { 5 }, finale = { 6, 7 }, heavy = { 1, 2 }, weight = { 4 }, well = { 3 } },
	fx = { chip = "Sparkle4", star = "Star4" },
	ability = { "heavy_drop", "heavy_target", "well", "weight", "crescendo", "finale_cast", "finale_target" },
	beats = {
		idle = {
			{ "one", "BasNote", note(0) },
			{ "two", "BasNote", note(0.5) },
			{ "rings", "BasRings", hover({ y = FLOOR, s = 0.95 }, { bob = 0.05, beats = 4 }) },
			seconds = 4,
		},
		summon = {
			{
				"well",
				"BasWell",
				keys(
					{
						{ 0, { y = FLOOR, s = 0.95, sy = 0.05 } },
						{ 0.3, { sy = 1.4 }, "back" },
						{ 0.5, { sy = 0.7 } },
						{ 0.7, { sy = 1.2 } },
						{ 1, { sy = 0.3 } },
					},
					0.06,
					0.75
				),
			},
			seconds = 0.95,
		},
		merge = (function()
			local l, r = P.pair("BasSpeaker", "BasSpeaker", speaker)
			return { l, r, { "rings", "BasRings", P.spread(0, 0.3, 1.1, { at = 0.42, lean = QUARTER }) }, seconds = 0.9 }
		end)(),
		flight = {
			{ "note", "BasNote", P.shot(0.62, 0, { roll = 0.2 }), { ribbon = { 0.6, 0.25 } } },
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "rings", "BasRings", P.spread(0, 0.08, 0.36, { lean = QUARTER }) }, seconds = 0.4 },
		heavy_drop = {
			{
				"note",
				"BasNote",
				keys(
					{
						{ 0, { y = 8, s = 1.1 } },
						{ 0.4, { y = 0.6, s = 1.4 }, "in" },
						{ 0.55, { y = 1, sy = 0.85 } },
						{ 1, { y = 0.9, sy = 1 } },
					},
					0.08,
					0.7
				),
			},
			{ "rings", "BasRings", P.spread(-1.85, 0.1, 0.9, { at = 0.36 }) },
			seconds = 0.6,
			at = 0.4,
		},
		heavy_target = { { "note", "BasNote", P.slam(0.6, 0.9, 5) }, seconds = 0.35 },
		well = {
			{ "well", "BasWell", hover({ y = 0.03, s = 1.05 }, { turn = 1 }), GROUND },
			{ "note", "BasNote", hover({ y = 3.6, s = 0.7 }, { bob = 0.4, beats = 4, rock = 0.2 }), GROUND },
			loop = true,
			seconds = 4,
		},
		weight = {
			{
				"speaker",
				"BasSpeaker",
				keys(
					{
						{ 0, { y = 7, s = 0.9 } },
						{ 0.4, { y = 2.4, s = 1 }, "in" },
						{ 0.5, { sy = 0.8 } },
						{ 0.65, { sy = 1 } },
						{ 1, { y = 2.8 } },
					},
					0.08,
					0.72
				),
			},
			{ "rings", "BasRings", P.spread(-1.85, 0.1, 0.7, { at = 0.36 }) },
			seconds = 0.6,
			at = 0.4,
		},
		crescendo = {
			{ "one", "BasRings", P.spread(0, 0.1, 0.5, { lean = QUARTER }) },
			{ "two", "BasRings", P.spread(0, 0.1, 0.8, { at = 0.2, lean = QUARTER }) },
			seconds = 0.35,
		},
		-- Ultimate: every bar of the equaliser jumps, the drop hits every enemy.
		finale_cast = (function()
			local l, r = P.pair("BasSpeaker", "BasSpeaker", speaker)
			return {
				l,
				r,
				{
					"well",
					"BasWell",
					keys(
						{
							{ 0, { y = FLOOR, s = 1.2, sy = 0.05 } },
							{ 0.35, { sy = 1.8 }, "back" },
							{ 0.6, { sy = 1 } },
							{ 0.8, { sy = 1.6 } },
							{ 1, { sy = 0.6 } },
						},
						0.06,
						0.78
					),
				},
				seconds = 0.55,
			}
		end)(),
		finale_target = {
			{ "note", "BasNote", P.slam(0.8, 1.2, 6) },
			{ "rings", "BasRings", P.spread(-1.85, 0.1, 0.7, { at = 0.3 }) },
			seconds = 0.35,
		},
	},
})
