--!strict
-- E03 Rimelord: ice crown and circling crystals, crystal burst, ice shells, lance, spike field, snowflake, ice prison and frost wave
-- (props: tools/dice_props/E03.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/E03_Rimelord/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function shell(side: number)
	return keys({
		{ 0, { x = side * 3.6, y = 0.2, roll = side * 0.3, s = 0.75 } },
		{ 0.45, { x = side * 0.15, y = 0.1, roll = 0, s = 1 }, "in" },
		{ 0.6, { x = side * 0.4 } },
		{ 1, { x = side * 1.6, roll = -side * 0.3 } },
	})
end
local function patch(z: number, at: number)
	return P.rise(-4, FLOOR, 1.15, { at = at, z = z, turn = 0.1 })
end

return PropBuild.die({
	id = "E03",
	name = "Rimelord",
	palette = { cool = "#051D31", hot = "#B5E5F5", mid = "#7FD6F8" },
	muzzleOffset = { 0.59, 2.19, 1.4 },
	moveBeats = {
		coldsnap = { 3 },
		deepwinter = { 7, 8, 9 },
		holdline = { 4 },
		ricochet = { 5, 6 },
		rime = { 2 },
		spikes = { 1 },
	},
	fx = { chip = "W2IceSpark", star = "W2Snowflake" },
	ability = {
		"spikes",
		"rime",
		"coldsnap",
		"holdline",
		"ricochet",
		"ricochet_hit",
		"deepwinter",
		"deepwinter_snow",
		"deepwinter_shell",
	},
	beats = {
		idle = {
			{ "crown", "RimCrown", hover({ y = 2.9, s = 0.85 }, { laps = 1, bob = 0.12, beats = 2 }) },
			{ "one", "RimCrystal", hover({ y = 0.6, s = 0.75 }, { orbit = 3.6, laps = 1, bob = 0.3, beats = 2 }) },
			{
				"two",
				"RimCrystal",
				hover({ y = 0.2, s = 0.75 }, { orbit = 3.6, laps = 1, bob = 0.3, beats = 2, phase = 0.5 }),
			},
			seconds = 7,
		},
		summon = {
			{ "burst", "RimBurst", P.rise(-4, FLOOR, 1.05, { turn = 0.2 }) },
			{ "crown", "RimCrown", P.slam(2.7, 0.95, 4, { at = 0.35 }) },
			seconds = 1,
		},
		merge = (function()
			local l, r = P.pair("RimHalfR", "RimHalfL", shell)
			return { l, r, { "burst", "RimBurst", P.rise(-4, FLOOR, 0.95, { at = 0.4 }) }, seconds = 0.9 }
		end)(),
		flight = { { "lance", "RimLance", P.shot(0.75, 3) }, seconds = 0.4, kind = "aim" },
		hit = { { "burst", "RimBurst", P.spread(-0.8, 0.1, 0.36, { turn = 0.4 }) }, seconds = 0.4 },
		-- Spikes stand on the zone for as long as it bites.
		spikes = {
			{
				"field",
				"RimField",
				keys(
					{
						{ 0, { y = -4, s = 1, sy = 0.4 } },
						{ 0.09, { y = 0, sy = 1.1 }, "back" },
						{ 0.14, { sy = 1 } },
						{ 0.88, {}, "line" },
						{ 1, { y = -4 }, "in" },
					},
					0.02,
					0.96
				),
				GROUND,
			},
			seconds = 4,
			at = 0.06,
			fx = "rise",
		},
		rime = {
			{
				"prison",
				"RimPrison",
				keys(
					{
						{ 0, { y = -3, s = 0.8, sy = 0.3 } },
						{ 0.2, { y = 0, sy = 1.08 }, "back" },
						{ 0.8, { sy = 1 }, "line" },
						{ 1, { s = 1.1 } },
					},
					0.05,
					0.85
				),
				GROUND,
			},
			{ "flake", "RimFlake", P.spread(0.05, 0.1, 0.6, { turn = 0.6 }), GROUND },
			seconds = 1.2,
			at = 0.1,
		},
		coldsnap = { { "flake", "RimFlake", P.pop(0.6, 0.42, { lean = 0.9, turn = 0.8 }) }, seconds = 0.3 },
		holdline = {
			{ "flake", "RimFlake", P.spread(0.05, 0.2, 0.85, { turn = 0.7 }), GROUND },
			{ "burst", "RimBurst", P.rise(-3, 0, 0.55, { at = 0.15 }), GROUND },
			seconds = 0.8,
		},
		ricochet = {
			{
				"lance",
				"RimLance",
				keys(
					{ { 0, { y = 0.4, z = 0, s = 0.9 } }, { 0.75, { z = -13, roll = 4 }, "line" }, { 1, { z = -14 } } },
					0.08,
					0.75
				),
				{ ribbon = { 0.7, 0.25 } },
			},
			kind = "lane",
			seconds = 0.5,
			fx = "none",
		},
		ricochet_hit = { { "crystal", "RimCrystal", P.pop(0.8, 1.2, { turn = 2 }) }, seconds = 0.3 },
		-- Ultimate: ice runs down the lane, a great snowflake turns in the sky, every enemy freezes in its own block.
		deepwinter = {
			{ "a", "RimField", patch(-4, 0) },
			{ "b", "RimField", patch(-10.5, 0.15) },
			{ "c", "RimField", patch(-17, 0.3) },
			kind = "lane",
			seconds = 0.9,
			fx = "none",
		},
		deepwinter_snow = {
			{
				"flake",
				"RimFlake",
				keys(
					{
						{ 0, { y = 9, lean = 0.75, s = 0.5 } },
						{ 0.35, { y = 6, yaw = 0.6, s = 1.5 }, "back" },
						{ 1, { yaw = 1.6, s = 1.6 }, "line" },
					},
					0.1,
					0.75
				),
			},
			{ "wave", "RimWave", P.spread(FLOOR, 0.3, 1.7, { at = 0.15, turn = 0.3 }) },
			seconds = 1.2,
			fx = "fall",
			y = 5,
		},
		deepwinter_shell = {
			{
				"prison",
				"RimPrison",
				keys(
					{
						{ 0, { y = -3, s = 0.9, sy = 0.3 } },
						{ 0.18, { y = 0, sy = 1.1 }, "back" },
						{ 0.85, { sy = 1 }, "line" },
						{ 1, { s = 1.15 } },
					},
					0.05,
					0.88
				),
				GROUND,
			},
			seconds = 1.2,
			at = 0.1,
		},
	},
})
