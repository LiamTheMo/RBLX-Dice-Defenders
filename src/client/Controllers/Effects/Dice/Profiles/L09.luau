--!strict
-- L09 Hagurama: the die lies on a sounding block in front of the brass scale; stamp, writs, cage, courtroom and guillotine are its sentences
-- (props: tools/dice_props/L09.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/L09_Gavel/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- The hammer swings down on its face: raised and tilted, strikes at 40 % of what is left, rests.
local function strike(y: number, s: number, at: number): P.Motion
	local w = 1 - at
	return keys({
		{ at, { x = -2.4 * s, y = y + 6 * s, z = -0.3, roll = -1.1, s = s * 0.9 } },
		{ at + w * 0.35, { x = 0, y = y, roll = 0, s = s }, "in" },
		{ at + w * 0.45, { y = y + 0.5 * s, roll = -0.1 } },
		{ 1, { y = y + 0.3 * s }, "line" },
	}, 0.08, 0.72)
end

return PropBuild.die({
	id = "L09",
	name = "Hagurama",
	palette = { cool = "#6E3A14", hot = "#FFF1C2", mid = "#FFB93A" },
	moveBeats = {
		confiscate = { 4 },
		court = { 5, 6 },
		guilty = { 2 },
		sentence = { 7, 8 },
		strike = { 3 },
		verdict = { 1 },
	},
	fx = { chip = "Chip", star = "Star4", mote = "Ember" },
	ability = {
		"verdict",
		"guilty",
		"strike",
		"confiscate",
		"court_floor",
		"court_strike",
		"sentence_bench",
		"sentence_blade",
	},
	beats = {
		idle = {
			{ "block", "GavelBlock", hover({ y = FLOOR, s = 1, sy = 0.42 }, {}) },
			{ "scale", "GavelScale", hover({ y = FLOOR, z = 2.7, s = 0.86 }, { rock = 0.05, beats = 2 }) },
			seconds = 6,
		},
		summon = {
			{ "bench", "GavelBench", P.rise(FLOOR - 5, FLOOR, 0.95, { z = 2.8 }) },
			{
				"writ_a",
				"GavelWrit",
				keys({
					{ 0.25, { x = 2, y = 2, z = -1.5, s = 0.3 } },
					{ 1, { x = 4.6, y = 4.6, roll = 1.2, yaw = 1.4, s = 0.6 } },
				}, 0.1, 0.6),
			},
			{
				"writ_b",
				"GavelWrit",
				keys({
					{ 0.3, { x = -2, y = 1.6, z = -1.5, s = 0.3 } },
					{ 1, { x = -4.8, y = 3.6, roll = -1, yaw = -1.2, s = 0.6 } },
				}, 0.1, 0.6),
			},
			{ "flare", "GavelFlare", P.spread(FLOOR, 0.2, 0.95, { at = 0.3 }) },
			seconds = 1.2,
			at = 0.35,
		},
		merge = {
			{ "hammer", "GavelHammer", strike(2.4, 0.95, 0) },
			{
				"block",
				"GavelBlock",
				keys({
					{ 0, { y = FLOOR, s = 1, sy = 0.42 } },
					{ 0.36, {} },
					{ 0.42, { sy = 0.3, s = 1.08 } },
					{ 1, { sy = 0.42, s = 1 } },
				}, 0.1, 0.85),
			},
			{ "flare", "GavelFlare", P.spread(FLOOR, 0.3, 1.25, { at = 0.34 }) },
			seconds = 0.9,
			at = 0.36,
		},
		flight = {
			{ "hammer", "GavelHammer", P.shot(0.36, -9), { ribbon = { 0.8, 0.18 } } },
			seconds = 0.45,
			kind = "aim",
		},
		hit = {
			{
				"flare",
				"GavelFlare",
				keys({
					{ 0, { y = 0.7, z = -1.8, lean = -0.7, s = 0.12 } },
					{ 0.4, { s = 0.36 } },
					{ 1, { yaw = 0.4, s = 0.4 } },
				}, 0.08, 0.4),
			},
			seconds = 0.4,
		},
		verdict = {
			{
				"stamp",
				"GavelStamp",
				keys({
					{ 0, { y = 8, roll = 0.3, s = 0.85 } },
					{ 0.35, { y = 2.2, roll = 0.08, s = 0.95 }, "in" },
					{ 0.5, { y = 2.5 } },
					{ 1, { y = 5.5, roll = 0.2 }, "in" },
				}, 0.08, 0.7),
			},
			{ "mark", "GavelMark", P.pop(0.9, 0.95, { at = 0.35, z = -2, lean = 0.5 }) },
			seconds = 0.8,
			at = 0.35,
		},
		guilty = {
			{
				"writ_a",
				"GavelWrit",
				keys({
					{ 0, { x = 3, y = 3, z = -2.4, roll = 0.9, s = 0.4 } },
					{ 0.35, { x = 1, y = 1.5, z = -1.7, lean = 0.35, roll = 0.12, s = 0.62 }, "in" },
					{ 1, {}, "line" },
				}, 0.1, 0.75),
			},
			{
				"writ_b",
				"GavelWrit",
				keys({
					{ 0.15, { x = -3, y = 1, z = -2.4, roll = -0.9, s = 0.4 } },
					{ 0.5, { x = -0.9, y = 0.3, z = -1.8, lean = 0.35, roll = -0.15, s = 0.62 }, "in" },
					{ 1, {}, "line" },
				}, 0.1, 0.75),
			},
			seconds = 0.9,
			at = 0.35,
		},
		strike = {
			{ "hammer", "GavelHammer", strike(3.8, 1.05, 0), GROUND },
			{ "flare", "GavelFlare", P.spread(0.05, 0.2, 0.8, { at = 0.34 }), GROUND },
			seconds = 0.65,
			at = 0.36,
		},
		-- Boss arrives: the cage comes down and the lock snaps.
		confiscate = {
			{ "cage", "GavelCage", P.slam(0, 1.45, 14), GROUND },
			{ "flare", "GavelFlare", P.spread(0.05, 0.4, 1.35, { at = 0.32 }), GROUND },
			seconds = 1.6,
			at = 0.36,
		},
		court_floor = {
			{
				"court",
				"GavelCourt",
				keys({
					{ 0, { y = -5, s = 1 } },
					{ 0.3, { y = -0.4, s = 1.1 }, "back" },
					{ 0.85, {}, "line" },
					{ 1, { y = -4 }, "in" },
				}, 0.06, 0.88),
				GROUND,
			},
			seconds = 1.8,
			fx = "rise",
		},
		court_strike = {
			{ "hammer", "GavelHammer", strike(0.6, 1.9, 0), GROUND },
			{ "flare", "GavelFlare", P.spread(0.5, 0.4, 1.7, { at = 0.34 }), GROUND },
			seconds = 1,
			at = 0.36,
		},
		-- Tap: the judge's bench rises behind the die, the guillotine falls on the toughest enemy.
		sentence_bench = {
			{ "bench", "GavelBench", P.rise(FLOOR - 6, FLOOR, 1.25, { z = 3.2 }) },
			{
				"hammer",
				"GavelHammer",
				keys({
					{ 0.2, { x = 1, y = 9, z = -0.6, roll = -0.9, s = 0.8 } },
					{ 0.5, { y = 2.5, roll = 0 }, "in" },
					{ 0.6, { y = 2.9 } },
					{ 1, {}, "line" },
				}, 0.1, 0.7),
			},
			seconds = 1.1,
			at = 0.5,
		},
		sentence_blade = {
			{
				"arch",
				"GavelArch",
				keys({
					{ 0, { y = -8, z = 0.6, s = 1.1 } },
					{ 0.25, { y = 0, s = 1.2 }, "back" },
					{ 0.85, {}, "line" },
					{ 1, { y = -3 }, "in" },
				}, 0.06, 0.85),
				GROUND,
			},
			{
				"axe",
				"GavelAxe",
				keys({
					{ 0.1, { y = 6.6, z = -1.7, s = 1.1 } },
					{ 0.36, { y = 7 } },
					{ 0.46, { y = 0.6 }, "in" },
					{ 1, {}, "line" },
				}, 0.1, 0.8),
				GROUND,
			},
			{ "flare", "GavelFlare", P.spread(0.05, 0.3, 1.5, { at = 0.45 }), GROUND },
			seconds = 1.5,
			at = 0.46,
		},
	},
})
