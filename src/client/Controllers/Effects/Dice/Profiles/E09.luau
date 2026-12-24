--!strict
-- E09 Snapfist: spring boxing gloves, launch spring, lattice bubble, crystal shards, impact stars and a cracked crater
-- (props: tools/dice_props/E09.py, mockup: Assets/Models/Dice/_overhaul_v3/W3/E09_Snapfist/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function bump(side: number)
	return keys({
		{ 0, { x = side * 4, y = 2.6, roll = side * QUARTER, s = 0.7 } },
		{ 0.42, { x = side * 1.5, y = 2.8, s = 0.85 }, "in" },
		{ 0.55, { x = side * 2 } },
		{ 1, { x = side * 2.4, y = 3, s = 0.8 } },
	})
end
-- A glove that shoots out of the die along the lane and springs back.
local function jab(x: number, y: number, at: number)
	return keys(
		{
			{ at, { x = x, y = y, z = 0, pitch = -QUARTER, yaw = -x * 0.08, s = 0.7 } },
			{ at + 0.3, { z = -4.4, x = x * 1.5, s = 1 }, "in" },
			{ 1, { z = -1.5, x = x, s = 0.8 } },
		},
		0.08,
		0.7
	)
end

return PropBuild.die({
	id = "E09",
	name = "Snapfist",
	palette = { cool = "#146B75", hot = "#FDFCDC", mid = "#2EC4B6" },
	muzzleOffset = { 0, 2.12, 0 },
	moveBeats = { bubble = { 1 }, burst = { 2, 3 }, dent = { 5 }, quake = { 6, 7 }, rush = { 4 } },
	fx = { chip = "W2Facet", star = "StarBurst" },
	ability = { "bubble", "burst", "burst_stun", "rush", "dent", "quake", "quake_crater" },
	beats = {
		idle = {
			{
				"left",
				"SnpGlove",
				hover({ x = 3.6, y = 0.9, roll = -0.2, s = 0.66 }, { bob = 0.35, rock = 0.1, beats = 3 }),
			},
			{
				"right",
				"SnpGlove",
				hover(
					{ x = -3.6, y = 0.9, yaw = 0, roll = 0.2, s = 0.66 },
					{ bob = 0.35, rock = 0.1, beats = 3, phase = 0.5 }
				),
			},
			seconds = 5,
		},
		summon = {
			{
				"spring",
				"SnpSpring",
				keys({
					{ 0, { y = FLOOR, s = 0.95, sy = 0.1 } },
					{ 0.3, { sy = 1.25 }, "back" },
					{ 0.45, { sy = 0.8 } },
					{ 0.6, { sy = 1.05 } },
					{ 1, { sy = 0.3 }, "in" },
				}),
			},
			{ "rings", "SnpRings", P.spread(FLOOR, 0.2, 1, { turn = 0.8 }) },
			seconds = 1,
		},
		-- Both gloves bump over the die: impact star between them.
		merge = (function()
			local l, r = P.pair("SnpGlove", "SnpFist", bump)
			return { l, r, { "star", "SnpStar", P.pop(3, 1, { at = 0.4, z = 0.4 }) }, seconds = 0.9 }
		end)(),
		flight = {
			{ "glove", "SnpGlove", P.shot(0.7, 0, { pitch = -QUARTER }), { ribbon = { 0.6, 0.25 } } },
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "star", "SnpStar", P.pop(0.5, 0.6, { z = -0.8 }) }, seconds = 0.4 },
		bubble = {
			{
				"bubble",
				"SnpBubble",
				keys(
					{
						{ 0, { y = 0.4, s = 0.3 } },
						{ 0.4, { yaw = 1, s = 1.12 }, "back" },
						{ 0.6, { s = 1 } },
						{ 1, { yaw = 2, y = 0.7 }, "line" },
					},
					0.1,
					0.75
				),
			},
			seconds = 0.52,
			fx = "pull",
		},
		burst = {
			{ "shards", "SnpShards", P.spread(0.4, 0.3, 1.1, { turn = 0.6 }) },
			{
				"fist",
				"SnpFist",
				keys({ { 0, { y = -2, s = 0.6 } }, { 0.3, { y = 2.4, s = 1 }, "in" }, { 1, { y = 3.4 } } }, 0.1, 0.6),
			},
			seconds = 0.71,
		},
		burst_stun = {
			{
				"bubble",
				"SnpBubble",
				keys(
					{
						{ 0, { y = 0.4, s = 0.4 } },
						{ 0.25, { yaw = 1, s = 0.9 }, "back" },
						{ 0.85, { yaw = 3 }, "line" },
						{ 1, { s = 1.15 } },
					},
					0.06,
					0.86
				),
				{ anchor = "enemy" },
			},
			seconds = 0.8,
			at = 0.15,
		},
		rush = {
			{ "a", "SnpGlove", jab(1.7, 1.6, 0) },
			{ "b", "SnpGlove", jab(-1.7, 0.6, 0.12) },
			{ "c", "SnpGlove", jab(0.2, 2.6, 0.24) },
			seconds = 0.57,
		},
		dent = {
			{
				"fist",
				"SnpFist",
				keys(
					{
						{ 0, { y = 6, roll = math.pi, s = 0.8 } },
						{ 0.35, { y = 2.6, s = 1.1 }, "in" },
						{ 0.5, { y = 3.1 } },
						{ 1, { y = 3.6 } },
					},
					0.08,
					0.7
				),
				{ anchor = "enemy" },
			},
			{ "star", "SnpStar", P.pop(1, 0.8, { at = 0.32, z = -1 }), { anchor = "enemy" } },
			seconds = 0.61,
			at = 0.34,
		},
		-- Ultimate: one giant glove falls out of the sky, the crater stays.
		quake = {
			{
				"fist",
				"SnpFist",
				keys(
					{
						{ 0, { y = 14, roll = math.pi, s = 2.4 } },
						{ 0.34, { y = 5.2, s = 2.7 }, "in" },
						{ 0.48, { y = 6 } },
						{ 1, { y = 7.5 } },
					},
					0.06,
					0.72
				),
				GROUND,
			},
			{ "rings", "SnpRings", P.spread(0.05, 0.3, 1.7, { at = 0.32, turn = 0.5 }), GROUND },
			seconds = 0.75,
			at = 0.34,
		},
		quake_crater = {
			{
				"crater",
				"SnpCrater",
				keys(
					{
						{ 0, { y = 0.03, s = 0.2 } },
						{ 0.06, { yaw = 0.25, s = 1.2 }, "back" },
						{ 0.9, { yaw = 0.5 }, "line" },
						{ 1, { s = 0.9, sy = 0.2 } },
					},
					0.02,
					0.93
				),
				GROUND,
			},
			seconds = 4,
			at = 0.04,
			fx = "rise",
		},
	},
})
