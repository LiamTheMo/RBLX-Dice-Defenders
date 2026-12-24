--!strict
-- R08 Bamboo: bamboo ring with cherry blossom, bamboo gag halves, pink flame shot, flame crown and bamboo spears
-- (props: tools/dice_props/R08.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/R08_Bamboo/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function gag(side: number)
	return keys({
		{ 0, { x = side * 3.6, y = 0.6, z = -2.4, s = 1 } },
		{ 0.45, { x = side * 0.05, y = 0.6, z = -2.6, s = 1.2 }, "in" },
		{ 0.6, { x = side * 0.25 } },
		{ 1, { x = side * 0.6, y = 0.9, roll = -side * 0.2 } },
	})
end
local function fire(y: number, s: number)
	return hover({ y = y, s = s }, { turn = 1, bob = 0.1, beats = 2 })
end

return PropBuild.die({
	id = "R08",
	name = "Bamboo",
	palette = { cool = "#A83872", hot = "#FFC1E4", mid = "#E65C9E" },
	muzzleOffset = { 0, 2.05, 0 },
	moveBeats = { bite = { 1 }, bloodfire = { 4, 5 }, nap = { 6 }, rage = { 7, 8 }, spark = { 2, 3 } },
	fx = { chip = "Leaf", star = "Star4", mote = "Ember" },
	ability = { "bite", "spark", "spark_victim", "bloodfire", "bloodfire_victim", "nap", "rage", "rage_victim" },
	beats = {
		idle = { { "ring", "BmbRing", hover({ y = -0.9, s = 0.98 }, { turn = 1, bob = 0.15 }) }, seconds = 6 },
		summon = {
			{ "spears", "BmbSpears", P.rise(-6, FLOOR, 0.85, { turn = 0.3 }) },
			{ "sakura", "BmbSakura", P.pop(3.6, 0.8, { at = 0.3, turn = 1 }) },
			seconds = 0.95,
			fx = "rise",
		},
		merge = (function()
			local l, r = P.pair("BmbHalfL", "BmbHalfR", gag)
			return { l, r, { "sakura", "BmbSakura", P.pop(3.4, 0.9, { at = 0.42, turn = 1 }) }, seconds = 0.9 }
		end)(),
		flight = { { "flame", "BmbShot", P.shot(0.78, 2) }, seconds = 0.4, kind = "aim" },
		hit = { { "sakura", "BmbSakura", P.pop(0.4, 0.6, { turn = 0.8, z = -0.6 }) }, seconds = 0.4 },
		bite = {
			{
				"spears",
				"BmbSpears",
				keys({
					{ 0, { y = -5, s = 0.55 } },
					{ 0.14, { y = 0 }, "back" },
					{ 0.85, { y = -0.2 } },
					{ 1, { y = -2 } },
				}, 0.03, 0.88),
				GROUND,
			},
			seconds = 1.5,
			at = 0.1,
			fx = "rise",
		},
		spark = { { "fire", "BmbFire", P.spread(FLOOR, 0.4, 1.3, { turn = 0.8 }) }, seconds = 0.55, fx = "rise" },
		spark_victim = { { "fire", "BmbFire", fire(-1.8, 0.4), { anchor = "enemy" } }, loop = true, seconds = 1 },
		bloodfire = {
			{
				"fire",
				"BmbFire",
				keys({
					{ 0, { y = 0.03, s = 0.5, sy = 0.2 } },
					{ 0.35, { yaw = 0.6, s = 1.1, sy = 1.3 }, "back" },
					{ 1, { yaw = 1.2, s = 1.3, sy = 0.9 }, "line" },
				}, 0.08, 0.68),
				GROUND,
			},
			{ "sakura", "BmbSakura", P.pop(3, 0.9, { at = 0.2, turn = 1 }), GROUND },
			seconds = 0.6,
			fx = "rise",
		},
		bloodfire_victim = { { "fire", "BmbFire", fire(-1.8, 0.55), { anchor = "enemy" } }, loop = true, seconds = 1 },
		nap = {
			{ "sakura", "BmbSakura", hover({ y = 3.4, s = 0.55 }, { bob = 0.3, rock = 0.3 }) },
			loop = true,
			seconds = 1,
		},
		-- Ultimate: flame crown and spinning bamboo while the rage lasts.
		rage = {
			{ "fire", "BmbFire", fire(FLOOR, 1.25) },
			{ "ring", "BmbRing", hover({ y = 1.6, s = 0.85 }, { turn = 1 }) },
			loop = true,
			seconds = 1,
		},
		rage_victim = {
			{ "fire", "BmbFire", fire(-1.8, 0.6), { anchor = "enemy" } },
			{ "sakura", "BmbSakura", hover({ y = 2.4, s = 0.4 }, { bob = 0.2 }), { anchor = "enemy" } },
			loop = true,
			seconds = 1,
		},
		status = {
			start = { { "fire", "BmbFire", P.rise(-3, -1.8, 0.45, { turn = 1 }) }, seconds = 0.3, fx = "rise" },
			loop = { { "fire", "BmbFire", fire(-1.8, 0.4), { anchor = "enemy" } }, loop = true, seconds = 1 },
			stop = { { "sakura", "BmbSakura", P.pop(0.6, 0.4) }, seconds = 0.22, fx = "none" },
		},
	},
})
