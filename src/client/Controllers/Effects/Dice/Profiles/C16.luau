--!strict
-- C16 Echo Fist: stone fist with orange echo rings, meeting fists, flying fist and punches that repeat
-- (props: tools/dice_props/C16.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/C16_EchoFist/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function fists(side: number)
	return keys({
		{ 0, { x = side * 5, y = 1.4, z = -1.8, yaw = side * math.pi / 2, s = 1 } },
		{ 0.45, { x = side * 1.5, s = 1.15 }, "in" },
		{ 0.6, { x = side * 2 } },
		{ 1, { x = side * 2.6 } },
	})
end
local function punch(at: number, s: number, x: number)
	return keys({
		{ at, { x = x, y = 2.8, z = 4, lean = -0.45, s = s * 0.8 } },
		{ at + 0.3, { x = 0, y = 0.6, z = 0.4, s = s }, "in" },
		{ at + 0.42, { z = 0.9 } },
		{ 1, { z = 1.6, y = 1 } },
	}, 0.08, 0.6)
end

return PropBuild.die({
	id = "C16",
	name = "Echo Fist",
	palette = { cool = "#2A2438", hot = "#E8E3D6", mid = "#E0592A" },
	moveBeats = { afterglow = { 4 }, chorus = { 5 }, drum = { 3 }, echo = { 1 }, ghost = { 2 } },
	fx = { chip = "Dust", star = "StarBurst" },
	ability = { "echo", "ghost", "drum", "afterglow", "chorus" },
	beats = {
		idle = {
			{ "fist", "EchFist", hover({ y = 3.9, s = 0.62, lean = -0.2 }, { turn = 0.35, bob = 0.25, beats = 2 }) },
			{ "rings", "EchRings", hover({ y = 0.2, lean = -math.pi / 2, s = 1.12 }, { spin = 1 }) },
			seconds = 6,
		},
		summon = {
			{
				"fist",
				"EchFist",
				keys({
					{ 0, { y = 9, lean = -math.pi / 2, s = 1.2 } },
					{ 0.35, { y = 3.4, lean = -1 }, "in" },
					{ 1, { y = 3.9, lean = -0.2, s = 0.8 } },
				}, 0.06, 0.75),
			},
			{ "rings", "EchRings", P.spread(FLOOR + 0.2, 0.3, 1.35, { at = 0.3, lean = -math.pi / 2 }) },
			seconds = 0.9,
			at = 0.35,
		},
		merge = (function()
			local l, r = P.pair("EchFist", "EchFist", fists)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "fist", "EchFly", P.shot(0.62, 0) }, seconds = 0.4, kind = "aim" },
		hit = { { "fist", "EchFist", punch(0, 0.7, 0) }, seconds = 0.4, at = 0.28 },
		echo = {
			{ "fist", "EchFist", punch(0, 1, 0) },
			{ "rings", "EchRings", P.spread(0.4, 0.15, 0.65, { at = 0.28, lean = 0.8 }) },
			seconds = 0.58,
			at = 0.28,
		},
		ghost = {
			{ "one", "EchFly", punch(0, 0.75, 2) },
			{ "two", "EchFly", punch(0.2, 0.75, -2) },
			seconds = 0.4,
			at = 0.3,
		},
		drum = {
			{
				"fist",
				"EchFist",
				keys({
					{ 0, { y = 6, lean = -math.pi / 2, s = 1 } },
					{ 0.35, { y = 1.3, s = 1.1 }, "in" },
					{ 1, { y = 2.4 } },
				}, 0.08, 0.55),
				GROUND,
			},
			{ "rings", "EchRings", P.spread(0.2, 0.15, 0.8, { at = 0.32, lean = -math.pi / 2 }), GROUND },
			seconds = 0.45,
			at = 0.33,
		},
		afterglow = {
			{
				"rings",
				"EchRings",
				keys({
					{ 0, { y = 0.4, lean = -math.pi / 2, s = 0.4, roll = 0 } },
					{ 0.5, { s = 1.3, roll = 3 }, "back" },
					{ 1, { s = 1.45, roll = 5 } },
				}, 0.08, 0.7),
			},
			{ "fist", "EchFist", P.pop(3.8, 0.95) },
			seconds = 0.55,
		},
		-- Ultimate: a row of fists strikes one after the other.
		chorus = {
			{ "one", "EchFly", punch(0, 0.95, 2.6) },
			{ "two", "EchFly", punch(0.18, 0.95, -2.6) },
			{ "three", "EchFist", punch(0.36, 1.25, 0) },
			seconds = 0.5,
			at = 0.45,
		},
	},
})
