--!strict
-- S04 Sanguine: rose crown, longswords, heraldic seal, crest shield, ruby spikes, sword rain; the vow ends in a crystal rose
-- (props: tools/dice_props/S04.py, mockups: Assets/Models/Dice/_overhaul_v3/W1/S04_Sanguine/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function guard(phase: number)
	return hover({ y = 1.9, s = 0.72 }, { orbit = 3.5, laps = 1, bob = 0.18, beats = 3, phase = phase })
end
-- A sword stabs down into the floor at (x, z).
local function stab(x: number, z: number, at: number, s: number)
	local y = 3.4 * s
	return keys({
		{ at, { x = x, y = y + 8, z = z, s = s } },
		{ at + 0.3, { y = y }, "in" },
		{ math.min(1, at + 0.6), { y = y } },
		{ 1, { y = y + 0.5 } },
	}, 0.1, 0.8)
end

return PropBuild.die({
	id = "S04",
	name = "Sanguine",
	palette = { cool = "#590216", hot = "#F3D7DE", mid = "#D81D3F" },
	moveBeats = {
		bladeoath = { 2 },
		bladestorm = { 8 },
		challenge = { 5, 6 },
		crimsonvow = { 9, 10, 11, 12 },
		flyingblade = { 3 },
		oathedge = { 4 },
		retort = { 7 },
		second = { 13 },
		slash = { 1 },
	},
	fx = { chip = "CrystalShard", star = "Star4", mote = "BloodBead" },
	ability = {
		"slash",
		"bladeoath",
		"flyingblade",
		"oathedge",
		"challenge",
		"challenge_hold",
		"retort",
		"bladestorm",
		"crimsonvow",
		"crimsonvow_strike",
		"crimsonvow_sigil",
		"crimsonvow_after",
		"second",
	},
	beats = {
		idle = {
			{ "crown", "SangCrown", hover({ y = 3, z = 1.8, s = 0.72 }, { laps = 1, bob = 0.12, beats = 2 }) },
			{ "seal", "SangSeal", hover({ y = FLOOR, s = 0.86 }, { turn = 0.12 }) },
			{ "sword_a", "SangSword", guard(0) },
			{ "sword_b", "SangSword", guard(1 / 3) },
			{ "sword_c", "SangSword", guard(2 / 3) },
			seconds = 8,
		},
		summon = {
			{
				"sword",
				"SangSword",
				keys({
					{ 0, { y = 13, s = 1.5 } },
					{ 0.35, { y = 4.6 }, "in" },
					{ 0.45, { y = 4.4 } },
					{ 1, { y = 4.9 }, "line" },
				}, 0.05, 0.75),
			},
			{ "bed", "SangBed", P.rise(FLOOR - 3, FLOOR, 1.25, { at = 0.3 }) },
			{ "seal", "SangSeal", P.spread(FLOOR, 0.2, 1, { at = 0.3 }) },
			seconds = 1.2,
		},
		merge = {
			{
				"cross",
				"SangCross",
				keys({
					{ 0, { y = 3.6, z = -2.6, lean = 0.5, s = 0.6 } },
					{ 0.45, { y = 0.6, s = 1.05 }, "in" },
					{ 1, { y = 0.7, s = 1.12 }, "line" },
				}, 0.1, 0.7),
			},
			{ "laurel", "SangLaurel", P.spread(FLOOR + 0.1, 0.3, 1.1, { at = 0.4 }) },
			{ "crown", "SangCrown", P.pop(3, 1, { at = 0.45, turn = 2 }) },
			seconds = 0.9,
		},
		flight = {
			{ "sword", "SangFly", P.shot(0.7, 6), { ribbon = { 0.6, 0.18 } } },
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "slash", "SangSlash", P.swing(0.7, 0.45, 1) }, seconds = 0.4 },
		slash = {
			{ "slash", "SangSlash", P.swing(0.8, 1, 1) },
			{ "slash_b", "SangSlash", P.swing(0.8, 0.85, -1, { at = 0.35 }) },
			seconds = 0.3,
		},
		-- Swords fan out behind the die: a new oath.
		bladeoath = {
			{
				"fan",
				"SangFan",
				keys({
					{ 0, { y = -1.6, z = 1.6, s = 0.4 } },
					{ 0.5, { y = 0, s = 0.92 }, "back" },
					{ 1, { s = 0.95 }, "line" },
				}),
			},
			{ "laurel", "SangLaurel", P.spread(FLOOR + 0.1, 0.4, 1.05) },
			seconds = 0.5,
		},
		flyingblade = {
			{
				"sword",
				"SangFly",
				keys({
					{ 0, { y = 1, z = -1, s = 0.5 } },
					{ 0.25, { z = -2, s = 1.3 }, "back" },
					{ 1, { z = -16, roll = 9 }, "in" },
				}, 0.08, 0.9),
				{ ribbon = { 1, 0.2 } },
			},
			seconds = 0.6,
			kind = "lane",
		},
		oathedge = { { "cross", "SangCross", P.pop(1, 0.7, { z = -2.6 }) }, seconds = 0.2, fx = "none" },
		-- The crest is planted, a ring of rubies locks the duel.
		challenge = {
			{ "shield", "SangShield", P.slam(4.6, 0.85, 5, { lean = 0.75 }) },
			{ "ring", "SangRing", P.rise(-2.5, 0, 0.85, { at = 0.25, turn = 1 }), GROUND },
			seconds = 0.8,
			at = 0.35,
		},
		challenge_hold = {
			{ "ring", "SangRing", hover({ y = 0, s = 0.85 }, { laps = 1 }), GROUND },
			{ "shield", "SangShield", hover({ y = 5, lean = 0.75, s = 0.6 }, { bob = 0.2, turn = 0.5 }) },
			seconds = 5,
			loop = true,
		},
		retort = {
			{
				"shield",
				"SangShield",
				keys({
					{ 0, { y = 0.4, z = -2.4, lean = 0.4, s = 0.5 } },
					{ 0.3, { y = 0.8, s = 1.15 }, "back" },
					{ 0.6, {} },
					{ 1, { z = -3.6, s = 1.25 } },
				}),
			},
			{ "slash", "SangSlash", P.swing(0.8, 1.25, 1, { at = 0.4, z = -3 }) },
			seconds = 0.5,
		},
		-- Sword wheel round the die.
		bladestorm = {
			{
				"sword_a",
				"SangSword",
				keys({ { 0, { x = 1, y = 0.8, roll = 1.57, s = 0.7 } }, { 1, { x = 4.4, yaw = 9, s = 1.1 } } }),
			},
			{
				"fan",
				"SangFan",
				keys({ { 0, { y = 0.4, lean = -1.4, s = 0.5 } }, { 1, { roll = 0, yaw = 7, s = 1 } } }),
			},
			{
				"fan_b",
				"SangFan",
				keys({ { 0, { y = 0.4, lean = -1.4, yaw = 3.14, s = 0.5 } }, { 1, { yaw = 10.1, s = 1 } } }),
			},
			seconds = 0.7,
		},
		-- Ultimate: crown and seal swell, swords rain on the marked enemy, a giant sword opens the crystal rose.
		crimsonvow = {
			{ "sword_a", "SangSword", stab(2, -0.6, 0, 0.8), GROUND },
			{ "sword_b", "SangSword", stab(-2, -0.4, 0.12, 0.8), GROUND },
			{ "sword_c", "SangSword", stab(0.6, 1.8, 0.24, 0.8), GROUND },
			{ "ring", "SangRing", P.rise(-2.5, 0, 1, { at = 0.2, turn = 1.5 }), GROUND },
			seconds = 0.8,
			fx = "fall",
		},
		crimsonvow_strike = {
			{
				"sword",
				"SangSword",
				keys({ { 0, { y = 18, s = 2 } }, { 0.3, { y = 7 }, "in" }, { 1, { y = 7.3 }, "line" } }, 0.05, 0.8),
				GROUND,
			},
			{ "bloom", "SangBloom", P.rise(-3, 0, 1.15, { at = 0.28, turn = 0.4 }), GROUND },
			seconds = 1,
			at = 0.3,
		},
		crimsonvow_sigil = {
			{
				"crown",
				"SangCrown",
				keys({
					{ 0, { y = 3, s = 0.8 } },
					{ 0.45, { y = 4.6, yaw = 1.6, s = 1.6 }, "back" },
					{ 1, { y = 5, yaw = 3 }, "line" },
				}),
			},
			{ "seal", "SangSeal", P.spread(FLOOR, 0.6, 1.4) },
			{ "fan", "SangFan", P.pop(0, 1.2, { z = 1.8 }) },
			seconds = 0.9,
			fx = "rise",
		},
		crimsonvow_after = {
			{ "bloom", "SangBloom", P.spread(FLOOR, 0.3, 0.95, { turn = 1 }) },
			{ "crown", "SangCrown", keys({ { 0, { y = 5, s = 1.6 } }, { 1, { y = 2.9, yaw = 3, s = 0.72 } } }) },
			seconds = 1,
		},
		second = {
			{ "laurel", "SangLaurel", P.spread(FLOOR + 0.1, 0.4, 1.1, { turn = 0.6 }) },
			{ "cross", "SangCross", P.pop(1, 0.8, { z = -2.6 }) },
			seconds = 0.4,
			fx = "rise",
		},
	},
})
