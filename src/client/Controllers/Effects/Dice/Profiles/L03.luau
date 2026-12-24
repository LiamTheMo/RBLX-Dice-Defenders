--!strict
-- L03 Lunaris: pearl crescent and sapphire slivers, full-moon star, moon dial, crescent fan and the crimson eclipse
-- (props: tools/dice_props/L03.py, mockup: Assets/Models/Dice/_overhaul_v3/W2/L03_Lunaris/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- Crescent lying flat, its back edge forwards.
local function cutter(s: number)
	return keys(
		{ { 0, { yaw = math.pi / 2, pitch = 1.15, s = s * 0.6 } }, { 0.25, { s = s } }, { 1, { s = s * 1.05 }, "line" } },
		0.05,
		0.999
	)
end
local function rain(s: number)
	return keys(
		{
			{ 0, { x = -2.6, y = 9, roll = -0.3, s = s * 0.8 } },
			{ 0.45, { x = 0, y = 1.2, s = s }, "in" },
			{ 1, { y = 0.7, s = s * 1.05 }, "line" },
		},
		0.08,
		0.6
	)
end

return PropBuild.die({
	id = "L03",
	name = "Lunaris",
	palette = { cool = "#1A417C", hot = "#EFF8FF", mid = "#74B9FF" },
	muzzleOffset = { 0, 1.83, -2.08 },
	moveBeats = {
		crimson = { 5, 6 },
		eclipse = { 7, 8, 9 },
		fan = { 2 },
		moonmark = { 4 },
		reach = { 3 },
		split = { 1 },
	},
	fx = { chip = "W2ShardA", star = "Star8", mote = "Sparkle4" },
	ability = {
		"split",
		"fan",
		"reach",
		"moonmark",
		"crimson",
		"crimson_bleed",
		"eclipse_gather",
		"eclipse_rain",
		"eclipse_exec",
	},
	beats = {
		idle = {
			{ "moon", "LunCrescent", hover({ x = 0.6, y = 0.7, z = 1.9, s = 1.02 }, { bob = 0.15, rock = 0.08 }) },
			{
				"slip_a",
				"LunSlip",
				hover({ y = 0.2, pitch = 1.1, yaw = math.pi / 2, s = 0.62 }, { orbit = 3.1, laps = 1, tilt = 0.8 }),
			},
			{
				"slip_b",
				"LunSlip",
				hover(
					{ y = 0.2, pitch = 1.1, yaw = math.pi / 2, s = 0.45 },
					{ orbit = 3.2, laps = 1, tilt = 0.8, phase = 0.5 }
				),
			},
			seconds = 8,
		},
		-- The moon splits in two and lets the die through.
		summon = {
			{
				"left",
				"LunCrescent",
				keys({
					{ 0, { x = 0, y = 2.4, z = 1, s = 0.4 } },
					{ 0.5, { x = 1.7, y = 0.5, s = 1.05 }, "back" },
					{ 1, { x = 0.6, y = 0.7, z = 1.9 }, "inout" },
				}),
			},
			{
				"right",
				"LunCrescent",
				keys(
					{
						{ 0, { x = 0, y = 2.4, z = 1, roll = math.pi, s = 0.4 } },
						{ 0.5, { x = -1.7, y = 0.5, s = 1.05 }, "back" },
						{ 1, { x = -3 }, "in" },
					},
					0.12,
					0.6
				),
			},
			{ "seal", "LunSeal", P.spread(FLOOR, 0.2, 1, { turn = 1.6 }) },
			seconds = 1.1,
		},
		merge = {
			{
				"left",
				"LunCrescent",
				keys(
					{
						{ 0, { x = 3.4, y = 0.5, z = 1.2, s = 0.9 } },
						{ 0.45, { x = 0.3, s = 1 }, "in" },
						{ 0.7, { s = 1.05 } },
					},
					0.1,
					0.7
				),
			},
			{
				"right",
				"LunCrescent",
				keys(
					{
						{ 0, { x = -3.4, y = 0.5, z = 1.2, roll = math.pi, s = 0.9 } },
						{ 0.45, { x = -0.3, s = 1 }, "in" },
						{ 0.7, { s = 1.05 } },
					},
					0.1,
					0.7
				),
			},
			{ "full", "LunFull", P.pop(0.6, 1, { at = 0.42, z = 1.5, turn = 0 }) },
			seconds = 0.9,
		},
		flight = { { "moon", "LunCrescent", cutter(0.5) }, seconds = 0.4, kind = "aim" },
		hit = { { "slash", "LunSlip", P.swing(0.8, 0.85, 1) }, seconds = 0.4 },
		split = {
			{ "slash_a", "LunCrescent", P.swing(1, 0.75, 1) },
			{ "slash_b", "LunCrescent", P.swing(1, 0.75, -1, { at = 0.2, yaw = math.pi }) },
			seconds = 0.45,
		},
		fan = {
			{
				"fan",
				"LunFan",
				keys({
					{ 0, { y = 0.4, z = -0.5, yaw = -0.9, s = 0.6 } },
					{ 0.7, { yaw = 0.7, s = 1.05 }, "inout" },
					{ 1, { yaw = 0.95, s = 1.1 } },
				}),
			},
			{ "seal", "LunSeal", P.spread(FLOOR, 0.4, 1.05, { turn = 0.8 }) },
			seconds = 0.6,
		},
		reach = {
			{
				"fan",
				"LunFan",
				keys(
					{
						{ 0, { y = 0, z = -1, s = 0.7 } },
						{ 0.7, { z = -9, s = 1.5 } },
						{ 1, { z = -12, s = 1.6 }, "line" },
					},
					0.08,
					0.6
				),
			},
			kind = "lane",
			seconds = 0.55,
		},
		moonmark = {
			{
				"dial",
				"LunDial",
				keys({
					{ 0, { y = 6, s = 0.4, yaw = -3 } },
					{ 0.3, { y = 3, s = 0.95, yaw = 0 }, "back" },
					{ 1, { y = 3.2, yaw = 1.2 }, "line" },
				}),
			},
			seconds = 1.2,
		},
		crimson = {
			{
				"dark",
				"LunDark",
				keys({
					{ 0, { y = 2, s = 0.4 } },
					{ 0.4, { y = 5, s = 1.15 }, "back" },
					{ 1, { y = 5.4, yaw = 0.6 }, "line" },
				}),
			},
			{ "seal", "LunSeal", P.spread(0.05, 0.4, 1.8, { turn = -1.5 }) },
			seconds = 0.9,
		},
		crimson_bleed = { { "blade", "LunBlade", rain(0.7) }, seconds = 0.45, at = 0.45 },
		-- Ultimate: the dark moon swallows the light, crimson crescents fall on everyone.
		eclipse_gather = {
			{
				"dark",
				"LunDark",
				keys({ { 0, { y = 6, z = 1.4, s = 0.6 } }, { 0.7, { y = 3.6, s = 1.35 }, "back" }, { 1, { s = 1.4 } } }),
			},
			{ "seal", "LunSeal", P.pull(FLOOR, 1.8, 0.9, { turn = -3 }) },
			seconds = 0.55,
			fx = "pull",
		},
		eclipse_rain = {
			{ "blade", "LunBlade", rain(1.25) },
			{ "seal", "LunSeal", P.spread(-1.4, 0.2, 0.6, { at = 0.4 }) },
			seconds = 0.7,
			at = 0.45,
		},
		eclipse_exec = { { "full", "LunFull", P.pop(1, 0.5) }, seconds = 0.35 },
	},
})
