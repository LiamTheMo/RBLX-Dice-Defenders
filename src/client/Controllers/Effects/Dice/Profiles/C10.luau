--!strict
-- C10 Matsury: swallow-tailed rose ribbon round the die, ribbon curls, ribbon bolt and a tall ribbon spiral
-- (props: tools/dice_props/C10.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/C10_Ribbonlash/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function curl(side: number)
	return keys({
		{ 0, { x = side * 3.0, y = 0.6, roll = side * 0.4, s = 0.88 } },
		{ 0.45, { x = side * 0.3, roll = 0, s = 1.1 }, "in" },
		{ 0.6, { x = side * 0.70 } },
		{ 1, { x = side * 1.20, s = 1.16 } },
	})
end

local function lash(s: number, dir: number)
	return keys({
		{ 0, { x = dir * 3, y = 2, yaw = dir * 1.2, s = s * 0.8 } },
		{ 0.45, { x = 0, y = 0.4, yaw = dir * -0.6, s = s }, "in" },
		{ 1, { x = dir * -2, y = -0.4, yaw = dir * -1.6 } },
	}, 0.08, 0.55)
end

return PropBuild.die({
	id = "C10",
	name = "Matsury",
	palette = { cool = "#8B285D", hot = "#FFE2EE", mid = "#FF5E98" },
	moveBeats = { bounce = { 2 }, carry = { 3 }, heartstring = { 4, 5 }, sweep = { 1 } },
	fx = { chip = "SilkBand", star = "Star4" },
	ability = { "sweep", "bounce", "carry", "heartstring_cast", "heartstring_sweep" },
	beats = {
		idle = {
			{ "loop", "RbnLoop", hover({ y = 0.2, s = 1.02 }, { laps = 1, rock = 0.12, nod = 0.1 }) },
			seconds = 6,
		},
		summon = {
			{
				"spiral",
				"RbnSpiral",
				keys({
					{ 0, { y = FLOOR, s = 0.5, sy = 0.2 } },
					{ 0.4, { s = 0.95, sy = 1, yaw = 5 }, "back" },
					{ 1, { yaw = 9 } },
				}, 0.06, 0.7),
			},
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("RbnCurlL", "RbnCurlR", curl)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "ribbon", "RbnBolt", P.shot(0.75, 6), { ribbon = { 0.7, 0.2 } } }, seconds = 0.4, kind = "aim" },
		hit = { { "loop", "RbnLoop", P.pull(0.2, 0.75, 0.36, { turn = 4 }) }, seconds = 0.4 },
		sweep = {
			{ "ribbon", "RbnBolt", lash(1.3, 1) },
			{ "loop", "RbnLoop", P.pull(0.2, 0.9, 0.42, { turn = 3 }) },
			seconds = 0.4,
		},
		bounce = {
			{
				"ribbon",
				"RbnBolt",
				keys({
					{ 0, { y = 5, z = 3, lean = -0.8, s = 1.1 } },
					{ 0.4, { y = 0.4, z = 0 }, "in" },
					{ 1, { y = 3, z = -2.5, lean = 0.7 } },
				}, 0.08, 0.6),
			},
			seconds = 0.4,
		},
		carry = {
			{
				"left",
				"RbnCurlL",
				keys(
					{ { 0, { x = 2.6, y = -0.4, s = 0.6 } }, { 0.45, { x = 0.6, s = 0.8 }, "in" }, { 1, { y = 1.6 } } },
					0.08,
					0.6
				),
			},
			{
				"right",
				"RbnCurlR",
				keys({
					{ 0, { x = -2.6, y = -0.4, s = 0.6 } },
					{ 0.45, { x = -0.6, s = 0.8 }, "in" },
					{ 1, { y = 1.6 } },
				}, 0.08, 0.6),
			},
			seconds = 0.4,
		},
		-- Ultimate: the ribbon winds up round the die and lashes through everyone.
		heartstring_cast = {
			{
				"heart",
				"MrgHeart",
				keys(
					{
						{ 0, { y = 1, lean = 0.5, s = 0.2 } },
						{ 0.3, { y = 4, s = 1.05 }, "back" },
						{ 0.45, { s = 0.9 } },
						{ 0.6, { s = 1.12 }, "back" },
						{ 1, { y = 4.7, s = 1.05 }, "line" },
					},
					0.08,
					0.75
				),
			},
			{
				"spiral",
				"RbnSpiral",
				keys(
					{
						{ 0, { y = FLOOR, s = 0.7, sy = 0.2 } },
						{ 0.5, { s = 1.15, sy = 1.15, yaw = 5 }, "back" },
						{ 1, { s = 1.05, yaw = 10 } },
					},
					0.08,
					0.7
				),
			},
			seconds = 0.9,
			y = 4,
		},
		heartstring_sweep = {
			{ "ribbon", "RbnBolt", lash(1.7, -1) },
			{ "spiral", "RbnSpiral", P.pull(-1.8, 0.8, 0.45, { turn = 4 }) },
			seconds = 0.42,
		},
	},
})
