--!strict
-- C01 Manacite: floating mana crystal, crystal halves, shard shot and crystal bursts
-- (props: tools/dice_props/C01.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/C01_Manacite/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function half(side: number)
	return keys({
		{ 0, { x = side * 3.2, y = 3.2, roll = side * 0.6, s = 0.76 } },
		{ 0.45, { x = side * 0.05, roll = 0, s = 0.95 }, "in" },
		{ 0.6, { x = side * 0.45 } },
		{ 1, { x = side * 0.95, s = 1.00 } },
	})
end

local function burst(z: number, at: number, s: number)
	return P.rise(FLOOR - 1.5, FLOOR, s, { z = z, at = at, turn = 0.4 })
end

return PropBuild.die({
	id = "C01",
	name = "Manacite",
	palette = { cool = "#531F81", hot = "#ECD5F9", mid = "#C77EF8" },
	muzzleOffset = { -1.42, 2.46, 1.46 },
	moveBeats = { fill = { 3 }, fillBig = { 4 }, overflow = { 5, 6 }, splash = { 1, 2 } },
	fx = { chip = "CrystalShard", star = "Star4" },
	ability = { "splash_charge", "splash", "fill", "fill_big", "overflow_cast", "overflow" },
	extra = {
		bonusText = function(mult: number?): string?
			if mult == nil or mult <= 1 then
				return nil
			end
			return ("+%d%%"):format(math.floor((mult - 1) * 100 + 0.5))
		end,
	},
	beats = {
		idle = {
			{ "crystal", "ManCrystal", hover({ y = 4, s = 0.75 }, { laps = 1, bob = 0.25, beats = 2 }) },
			seconds = 5,
		},
		summon = {
			{
				"crystal",
				"ManCrystal",
				keys(
					{
						{ 0, { y = 8, s = 1, yaw = 0 } },
						{ 0.35, { y = 3.6, yaw = 3 }, "in" },
						{ 1, { y = 4, s = 0.75, yaw = 7 } },
					},
					0.08,
					0.75
				),
			},
			{ "burst", "ManBurst", P.rise(FLOOR - 2, FLOOR, 1.35, { at = 0.3 }) },
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("ManHalfL", "ManHalfR", half)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "shard", "ManShard", P.shot(0.7, 5) }, seconds = 0.4, kind = "aim" },
		hit = { { "burst", "ManBurst", P.pop(-1, 0.4, { turn = 0.6 }) }, seconds = 0.4 },
		splash_charge = {
			{
				"crystal",
				"ManCrystal",
				keys(
					{
						{ 0, { y = 3, s = 0.4 } },
						{ 0.6, { y = 4.2, s = 1.15, yaw = 6 }, "back" },
						{ 1, { y = 5.6, s = 0.7, yaw = 9 }, "in" },
					},
					0.08,
					0.8
				),
			},
			seconds = 0.56,
			fx = "pull",
			y = 3.5,
		},
		splash = { { "burst", "ManBurst", P.rise(-2.5, 0.03, 1.15, { turn = 0.5 }), GROUND }, seconds = 0.8 },
		fill = { { "crystal", "ManCrystal", P.rise(1, 4, 0.8, { turn = 4 }) }, seconds = 0.4, fx = "rise" },
		fill_big = {
			{ "crystal", "ManCrystal", P.rise(1, 4.6, 1.25, { turn = 7 }) },
			{ "burst", "ManBurst", P.rise(FLOOR - 1.5, FLOOR, 1.2, { at = 0.2 }) },
			seconds = 0.65,
			fx = "rise",
		},
		overflow_cast = {
			{
				"crystal",
				"ManCrystal",
				keys(
					{
						{ 0, { y = 4, s = 1 } },
						{ 0.5, { y = 3, s = 1.5, yaw = 4 }, "back" },
						{ 1, { y = 0, s = 0.5, yaw = 7 }, "in" },
					},
					0.08,
					0.8
				),
			},
			seconds = 0.3,
			fx = "pull",
		},
		-- Ultimate: three crystal bursts erupt one after another down the lane.
		overflow = {
			{ "one", "ManBurst", burst(-4, 0, 1) },
			{ "two", "ManBurst", burst(-11, 0.15, 1.3) },
			{ "three", "ManBurst", burst(-18, 0.3, 1.6) },
			seconds = 0.6,
			kind = "lane",
		},
	},
})
