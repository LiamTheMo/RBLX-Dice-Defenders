--!strict
-- E08 Dissonance: gold notes over a curved keyboard, organ pipes, keyboard ring, clef, violet staff, striking ghost keys and the ghost organ
-- (props: tools/dice_props/E08.py, mockup: Assets/Models/Dice/_overhaul_v3/W3/E08_Dissonance/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- Falling note of the ultimate.
local function drop(x: number, at: number, s: number)
	return keys(
		{
			{ at, { x = x, y = 8, roll = x * 0.2, s = s } },
			{ at + 0.35, { y = 1.9, roll = 0 }, "in" },
			{ 1, { y = 1.5, roll = -x * 0.1 } },
		},
		0.08,
		0.7
	)
end

return PropBuild.die({
	id = "E08",
	name = "Dissonance",
	palette = { cool = "#605276", hot = "#FFF2CD", mid = "#D9C7A0" },
	muzzleOffset = { 0, 2.12, 0 },
	moveBeats = {
		duet = { 6 },
		encore = { 7 },
		finale = { 8, 9 },
		haunt = { 5 },
		note = { 3 },
		recital = { 1, 2 },
		verse = { 4 },
	},
	fx = { chip = "Sparkle4", star = "Star8" },
	ability = { "recital", "recital_hit", "note", "verse", "haunt", "duet", "encore", "finale", "finale_hit" },
	beats = {
		idle = {
			{ "keys", "DisKeys", hover({ y = FLOOR + 0.35, s = 1 }, { bob = 0.1 }) },
			{ "one", "DisNote", hover({ x = 3, y = 1.8, z = 0.6, s = 0.6 }, { bob = 0.3, rock = 0.18, beats = 2 }) },
			{
				"two",
				"DisNote",
				hover({ x = -3, y = 1.8, z = 0.6, s = 0.6 }, { bob = 0.3, rock = 0.18, beats = 2, phase = 0.5 }),
			},
			seconds = 5,
		},
		summon = {
			{ "pipes", "DisPipes", P.rise(-7, FLOOR, 0.95, { z = 1.2 }) },
			{ "waves", "DisWaves", P.spread(FLOOR, 0.2, 0.95) },
			seconds = 1,
		},
		merge = {
			{
				"ring",
				"DisRing",
				keys({
					{ 0, { y = 5, s = 1.3 } },
					{ 0.45, { y = FLOOR + 0.3, yaw = 1.5, s = 0.95 }, "in" },
					{ 0.6, { y = FLOOR + 0.7 } },
					{ 1, { yaw = 2.6 }, "line" },
				}),
			},
			{ "clef", "DisClef", P.pop(3.6, 0.55, { at = 0.42 }) },
			seconds = 0.9,
		},
		flight = {
			{ "note", "DisNote", P.shot(0.6, 0, { yaw = 0.7 }), { ribbon = { 0.5, 0.25 } } },
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "note", "DisNote", P.pop(0.8, 0.6, { z = -0.8 }) }, seconds = 0.4 },
		recital = {
			{ "clef", "DisClef", P.pop(3.4, 0.85, { turn = 0.4 }) },
			{ "waves", "DisWaves", P.spread(FLOOR, 0.2, 1.25) },
			seconds = 0.9,
		},
		recital_hit = {
			{ "waves", "DisWaves", P.spread(0, 0.1, 0.45, { lean = 0.3 }) },
			{ "note", "DisNote", P.pop(1, 0.7, { z = -0.8 }) },
			seconds = 0.6,
		},
		note = {
			{ "note", "DisNote", P.rise(1, 4.2, 0.9, { turn = 0.5 }) },
			{ "waves", "DisWaves", P.spread(FLOOR, 0.3, 0.8) },
			seconds = 0.8,
			fx = "rise",
		},
		verse = {
			{
				"staff",
				"DisStaff",
				keys({
					{ 0, { y = -1, s = 0.7 } },
					{ 0.35, { y = 0.4, yaw = 1.6, s = 1.02 }, "back" },
					{ 1, { y = 0.9, yaw = 4 }, "line" },
				}),
			},
			seconds = 0.95,
			fx = "rise",
		},
		haunt = {
			{
				"keys",
				"DisGhost",
				keys(
					{
						{ 0, { y = 6, s = 0.8 } },
						{ 0.12, { y = 0 }, "in" },
						{ 0.2, { y = 1.2 } },
						{ 0.55, { y = 1 }, "line" },
						{ 0.62, { y = 0 }, "in" },
						{ 0.7, { y = 1.2 } },
						{ 1, { y = 2 }, "line" },
					},
					0.04,
					0.85
				),
				GROUND,
			},
			{ "waves", "DisWaves", P.spread(0.05, 0.2, 1.2, { at = 0.1 }), GROUND },
			seconds = 2,
			at = 0.12,
		},
		duet = {
			{
				"one",
				"DisNote",
				keys({
					{ 0, { x = 4, y = 1.4, s = 0.7 } },
					{ 0.5, { x = 1.5, y = 3, s = 0.9 } },
					{ 1, { x = 1.9, y = 3.6, roll = 0.3 } },
				}),
			},
			{
				"two",
				"DisNote",
				keys({
					{ 0, { x = -4, y = 1.4, s = 0.7 } },
					{ 0.5, { x = -1.5, y = 3, s = 0.9 } },
					{ 1, { x = -1.9, y = 3.6, roll = -0.3 } },
				}),
			},
			{ "ring", "DisRing", P.spread(FLOOR + 0.2, 0.7, 1.05, { turn = 1 }) },
			seconds = 0.84,
		},
		encore = {
			{ "pipes", "DisPipes", P.rise(-7, FLOOR, 1.05, { z = 1.2 }) },
			{
				"staff",
				"DisStaff",
				keys({
					{ 0.15, { y = 0, s = 0.8 } },
					{ 0.6, { y = 0.6, yaw = 2.5, s = 1.05 } },
					{ 1, { yaw = 4 }, "line" },
				}),
			},
			seconds = 0.96,
			fx = "rise",
		},
		-- Ultimate: the ghost organ rises behind the die, giant notes crash on every victim.
		finale = {
			{ "gate", "DisGate", P.rise(-9, FLOOR, 1.15, { z = 2.6 }) },
			{ "waves", "DisWaves", P.spread(FLOOR, 0.3, 1.8, { at = 0.3 }) },
			seconds = 0.98,
			at = 0.4,
		},
		finale_hit = {
			{ "a", "DisNote", drop(0, 0, 1.3), GROUND },
			{ "b", "DisNote", drop(1.9, 0.15, 0.8), GROUND },
			{ "waves", "DisWaves", P.spread(0.05, 0.15, 0.85, { at = 0.32 }), GROUND },
			seconds = 0.69,
			at = 0.35,
		},
	},
})
