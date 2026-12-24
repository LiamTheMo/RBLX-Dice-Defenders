--!strict
-- E02 Effigy: sun halo and praying stone hands, broken slabs, gold-edged shard, stone palm, mandala, tribute coins and pillars of judgement
-- (props: tools/dice_props/E02.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/E02_Effigy/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function clasp(side: number)
	return keys({
		{ 0, { x = side * 1.6, y = 2.6, roll = -side * 0.35, s = 0.75 } },
		{ 0.45, { x = 0, y = 2.5, roll = 0, s = 0.95 }, "in" },
		{ 0.6, { x = side * 0.15 } },
		{ 1, { x = 0, y = 2.9, s = 1 } },
	})
end
local function pillar(x: number, z: number, at: number)
	return P.rise(-8, FLOOR, 0.9, { at = at, x = x, z = z, roll = -x * 0.03 })
end
local function toss(x: number, z: number, at: number)
	return keys(
		{
			{ at, { x = x * 0.3, y = 0, z = z * 0.3, s = 0.5 } },
			{ at + 0.35, { x = x, y = 2.4, z = z, yaw = 4, s = 0.75 } },
			{ 1, { y = 0.6, yaw = 9 }, "in" },
		},
		0.1,
		0.8
	)
end

return PropBuild.die({
	id = "E02",
	name = "Effigy",
	palette = { cool = "#332B3B", hot = "#FBF1C8", mid = "#B89349" },
	muzzleOffset = { -1.7, 2.06, 0 },
	moveBeats = { kneel = { 1 }, prostrate = { 5 }, reckoning = { 6, 7 }, threshold = { 2 }, tribute = { 3, 4 } },
	fx = { chip = "Chip", star = "Star8" },
	ability = { "kneel", "threshold", "tribute", "tribute_flow", "prostrate", "reckoning", "reckoning_mark" },
	beats = {
		idle = {
			{ "halo", "EffHalo", hover({ y = 1.6, z = 2.3, s = 0.88 }, { spin = 1 }) },
			{ "left", "EffPray", hover({ x = 3.7, y = 0.5, s = 0.42 }, { bob = 0.25, beats = 2 }) },
			{ "right", "EffPray", hover({ x = -3.7, y = 0.5, s = 0.42 }, { bob = 0.25, beats = 2, phase = 0.5 }) },
			seconds = 8,
		},
		summon = {
			{ "slabs", "EffSlabs", P.rise(-4, FLOOR, 1, { turn = 0.4 }) },
			{ "halo", "EffHalo", P.pop(1.8, 1, { at = 0.3, z = 2.3 }) },
			seconds = 1,
		},
		-- The hands clap over the die in front of the sun halo.
		merge = (function()
			local l, r = P.pair("EffHandR", "EffHandL", clasp)
			return { l, r, { "halo", "EffHalo", P.pop(2.6, 1.05, { at = 0.35, z = 2 }) }, seconds = 0.9 }
		end)(),
		flight = { { "shard", "EffShard", P.shot(0.8, 3) }, seconds = 0.5, kind = "aim" },
		hit = { { "slabs", "EffSlabs", P.spread(-0.8, 0.1, 0.36, { turn = 0.6 }) }, seconds = 0.4 },
		kneel = {
			{ "palm", "EffPalm", P.slam(2.6, 0.95, 5), GROUND },
			{ "cracks", "EffSlabs", P.spread(0.05, 0.2, 0.6, { at = 0.33 }), GROUND },
			seconds = 0.6,
			at = 0.35,
		},
		threshold = {
			{ "mandala", "EffMandala", P.spread(0.05, 0.15, 0.62, { turn = 0.8 }), GROUND },
			seconds = 0.4,
			fx = "rise",
		},
		tribute = {
			{ "a", "EffCoin", toss(1.6, -0.6, 0) },
			{ "b", "EffCoin", toss(-1.4, -0.9, 0.08) },
			{ "c", "EffCoin", toss(0.2, 1.2, 0.16) },
			seconds = 0.8,
			fx = "rise",
		},
		tribute_flow = {
			{
				"coin",
				"EffCoin",
				keys(
					{
						{ 0, { y = 5.5, s = 1.1 } },
						{ 0.55, { y = 2.4, yaw = 6, s = 0.9 }, "in" },
						{ 1, { y = 1.2, yaw = 8, s = 0.3 } },
					},
					0.1,
					0.8
				),
			},
			{ "halo", "EffHalo", P.pop(1.8, 0.8, { at = 0.45, z = 2.2 }) },
			seconds = 0.64,
			at = 0.5,
		},
		prostrate = {
			{ "palm", "EffPalm", P.slam(2.4, 0.85, 6), GROUND },
			{ "mandala", "EffMandala", P.spread(0.05, 0.2, 0.55, { at = 0.3 }), GROUND },
			seconds = 0.7,
			at = 0.35,
		},
		-- Ultimate: pillars of judgement and a mandala rise round the die, then a mark burns over every victim.
		reckoning = {
			{ "left", "EffPillar", pillar(4.4, 0.6, 0) },
			{ "right", "EffPillar", pillar(-4.4, 0.6, 0.08) },
			{ "back", "EffPillar", pillar(0, 4, 0.16) },
			{ "mandala", "EffMandala", P.spread(FLOOR, 0.3, 1.35, { turn = 1 }) },
			seconds = 0.7,
			fx = "rise",
		},
		reckoning_mark = {
			{
				"mark",
				"EffMark",
				keys(
					{
						{ 0, { y = 3.4, roll = 1.6, s = 1.5 } },
						{ 0.5, { y = 1.2, roll = 0, s = 0.9 }, "in" },
						{ 1, { s = 1 } },
					},
					0.1,
					0.7
				),
			},
			seconds = 0.4,
			at = 0.4,
		},
	},
})
