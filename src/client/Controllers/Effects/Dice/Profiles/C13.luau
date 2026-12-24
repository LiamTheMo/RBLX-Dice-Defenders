--!strict
-- C13 Paper Tag: three paper tags circling the die, paper dart, stuck tags and a vermilion floor seal
-- (props: tools/dice_props/C13.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/C13_PaperTag/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function tags(side: number)
	return keys({
		{ 0, { x = side * 4, y = 2.4, z = -1.6, yaw = side * 2, s = 0.8 } },
		{ 0.45, { x = side * 1, yaw = 0, s = 1 }, "in" },
		{ 0.6, { x = side * 1.2 } },
		{ 1, { x = side * 1.8, y = 3.2 } },
	})
end
-- A tag that flutters down and stays on the target.
local function stuck(s: number)
	return keys({
		{ 0, { y = 6, yaw = 2.6, lean = 0.2, s = s } },
		{ 0.2, { y = 1.6, yaw = 0, lean = 0.6 }, "in" },
		{ 0.28, { y = 1.9 } },
		{ 1, { y = 1.7, yaw = 0.2 } },
	}, 0.05, 0.75)
end

return PropBuild.die({
	id = "C13",
	name = "Paper Tag",
	palette = { cool = "#1A4A38", hot = "#E0C88C", mid = "#AB382D" },
	moveBeats = { rain = { 5, 6 }, scatter = { 3 }, scribe = { 2 }, seal = { 4 }, tag = { 1 } },
	fx = { chip = "L04_Chip4", star = "Star4" },
	ability = { "tag", "scribe", "scatter", "seal", "rain_cast", "rain_tag" },
	beats = {
		idle = { { "tags", "TagRing", hover({ y = 0.7, s = 1.02 }, { laps = 1, bob = 0.25, beats = 2 }) }, seconds = 6 },
		summon = {
			{
				"seal",
				"TagSeal",
				keys({
					{ 0, { y = FLOOR, s = 0.2, yaw = -2 } },
					{ 0.4, { s = 0.85, yaw = 0 }, "back" },
					{ 1, { yaw = 0.5 } },
				}, 0.06, 0.75),
			},
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("TagOne", "TagOne", tags)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "dart", "TagDart", P.shot(0.8, 2) }, seconds = 0.4, kind = "aim" },
		hit = { { "tag", "TagOne", P.slam(0.4, 0.62, 2.5, { lean = 0.6 }) }, seconds = 0.4 },
		tag = { { "tag", "TagOne", stuck(1), GROUND }, seconds = 1, at = 0.2 },
		scribe = {
			{
				"tag",
				"TagOne",
				keys({
					{ 0, { y = 3, s = 0.4, yaw = 0 } },
					{ 0.5, { y = 4.2, s = 1.2, yaw = math.pi * 2 }, "back" },
					{ 1, { y = 4.6 } },
				}, 0.08, 0.7),
			},
			seconds = 0.55,
			fx = "rise",
		},
		scatter = {
			{
				"dart",
				"TagDart",
				keys({
					{ 0, { y = 5, z = 3.5, lean = -0.9, s = 0.9 } },
					{ 0.45, { y = 0.5, z = 0, s = 1.15 }, "in" },
					{ 1, { y = -0.3, z = -1.4 } },
				}, 0.08, 0.55),
			},
			seconds = 0.4,
			at = 0.4,
		},
		seal = {
			{
				"seal",
				"TagSeal",
				keys({
					{ 0, { y = 0.04, s = 0.2, yaw = -2 } },
					{ 0.25, { s = 0.8, yaw = 0 }, "back" },
					{ 1, { yaw = 0.7 }, "line" },
				}, 0.05, 0.8),
				GROUND,
			},
			seconds = 1.4,
			at = 0.2,
		},
		-- Ultimate: tags rain on everyone and each one stamps its seal.
		rain_cast = {
			{
				"tags",
				"TagRing",
				keys({ { 0, { y = 0.6, s = 0.7, yaw = 0 } }, { 1, { y = 5, s = 1.3, yaw = 7 }, "back" } }, 0.08, 0.7),
			},
			seconds = 0.55,
			fx = "rise",
		},
		rain_tag = {
			{ "tag", "TagOne", stuck(1.25), GROUND },
			{ "seal", "TagSeal", P.spread(0.04, 0.2, 0.55, { at = 0.18, turn = 0.6 }), GROUND },
			seconds = 1,
			at = 0.2,
		},
	},
})
