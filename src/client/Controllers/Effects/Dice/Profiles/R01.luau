--!strict
-- R01 Go Gunho: golden laurel, judge gavel, rank arrow, eye of the court, light bars and a floor seal
-- (props: tools/dice_props/R01.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/R01_Verdict/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function laurel(side: number)
	return keys({
		{ 0, { x = side * 3.6, y = 0.3, roll = side * 0.5, s = 0.84 } },
		{ 0.45, { x = side * 0.6, roll = 0, s = 1.05 }, "in" },
		{ 0.6, { x = side * 1.00 } },
		{ 1, { x = side * 1.50, s = 1.10 } },
	})
end

return PropBuild.die({
	id = "R01",
	name = "Go Gunho",
	palette = { cool = "#421C63", hot = "#FFF3C4", mid = "#EFAF23" },
	moveBeats = { exam = { 4, 5 }, judgement = { 6, 7 }, pass = { 3 }, rankup = { 1, 2 } },
	fx = { chip = "W2Facet", star = "Star4" },
	ability = { "rankup_flare", "rankup", "pass", "exam", "exam_hang", "judgement_sweep", "judgement" },
	beats = {
		idle = {
			{ "seal", "VrdSeal", hover({ y = FLOOR, s = 0.8 }, { turn = 0.35 }) },
			{
				"arrow",
				"VrdArrow",
				hover({ y = 3.4, lean = math.pi / 2, s = 0.42 }, { turn = 1, bob = 0.2, beats = 2 }),
			},
			seconds = 6,
		},
		summon = {
			{
				"beam",
				"VrdBeam",
				keys({
					{ 0, { y = FLOOR, s = 1.3, sy = 0.1 } },
					{ 0.3, { sy = 1.2 }, "back" },
					{ 1, { s = 1.5, sy = 0.9 }, "line" },
				}, 0.05, 0.6),
			},
			{ "seal", "VrdSeal", P.spread(FLOOR, 0.2, 0.95, { turn = 0.6 }) },
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("VrdLaurelL", "VrdLaurelR", laurel)
			return {
				l,
				r,
				{ "arrow", "VrdArrow", P.pop(3.6, 0.7, { at = 0.42, lean = math.pi / 2, turn = 2 }) },
				seconds = 0.9,
			}
		end)(),
		flight = { { "arrow", "VrdArrow", P.shot(0.62, 2) }, seconds = 0.4, kind = "aim" },
		hit = { { "seal", "VrdSeal", P.spread(0, 0.06, 0.24, { lean = math.pi / 2 }) }, seconds = 0.4 },
		rankup_flare = {
			{ "arrow", "VrdArrow", P.rise(0, 3.8, 0.8, { lean = math.pi / 2 }) },
			seconds = 0.25,
			fx = "rise",
		},
		rankup = {
			{
				"gavel",
				"VrdGavel",
				keys({
					{ 0, { x = 0, y = 5, roll = 0.9, s = 1 } },
					{ 0.35, { y = 0.3, roll = 0, s = 1.1 }, "in" },
					{ 0.5, { y = 0.8 } },
					{ 1, { y = 1.4 } },
				}, 0.06, 0.65),
				GROUND,
			},
			{ "seal", "VrdSeal", P.spread(0.05, 0.1, 0.5, { at = 0.32 }), GROUND },
			seconds = 0.5,
			at = 0.35,
		},
		pass = {
			{ "arrow", "VrdArrow", P.rise(-0.5, 2.6, 0.8, { lean = math.pi / 2, turn = 1 }) },
			seconds = 0.35,
			fx = "rise",
		},
		exam = {
			{
				"eye",
				"VrdEye",
				keys(
					{ { 0, { y = 3.4, s = 0.9, sy = 0.05 } }, { 0.4, { s = 1, sy = 1.1 }, "back" }, { 1, { sy = 1 } } },
					0.08,
					0.7
				),
			},
			seconds = 0.3,
		},
		exam_hang = {
			{ "eye", "VrdEye", hover({ y = 2.6, s = 0.5 }, { bob = 0.15 }), { anchor = "enemy" } },
			loop = true,
			seconds = 2,
		},
		-- Ultimate: light bars run down the lane, then the gavel falls on everyone.
		judgement_sweep = {
			{
				"bars",
				"VrdBeam",
				keys({
					{ 0, { z = -2, s = 1, sy = 0.2 } },
					{ 0.3, { sy = 1.1 }, "back" },
					{ 1, { z = -22, s = 1.5 }, "line" },
				}, 0.06, 0.75),
			},
			{
				"eye",
				"VrdEye",
				keys({ { 0, { y = 6.5, z = -2, s = 0.9 } }, { 1, { z = -22, s = 1.2 }, "line" } }, 0.08, 0.75),
			},
			seconds = 0.4,
			kind = "lane",
		},
		judgement = {
			{
				"gavel",
				"VrdGavel",
				keys({
					{ 0, { y = 8, roll = 1, s = 1.4 } },
					{ 0.35, { y = 0.3, roll = 0, s = 1.6 }, "in" },
					{ 0.5, { y = 0.9 } },
					{ 1, { y = 1.6 } },
				}, 0.05, 0.65),
				GROUND,
			},
			{ "seal", "VrdSeal", P.spread(0.05, 0.15, 0.7, { at = 0.32, turn = 0.4 }), GROUND },
			seconds = 0.45,
			at = 0.35,
		},
	},
})
