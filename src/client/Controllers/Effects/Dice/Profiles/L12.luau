--!strict
-- L12 Marionette: the die hangs from a control cross between two machine hands; rocket fists, a chest cannon, the great puppet's beam
-- (props: tools/dice_props/L12.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/L12_Marionette/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- The machine puppet assembles behind the die.
local function puppet(s: number, z: number): P.Motion
	return keys({
		{ 0, { y = FLOOR - 1.5, z = z, s = s * 0.55 } },
		{ 0.4, { y = FLOOR + 0.8, s = s }, "back" },
		{ 0.8, { y = FLOOR + 1, lean = 0.05 }, "line" },
		{ 1, { y = FLOOR + 1.8 }, "line" },
	}, 0.1, 0.78)
end

return PropBuild.die({
	id = "L12",
	name = "Marionette",
	palette = { cool = "#7A3E20", hot = "#E8FFF2", mid = "#5FE3B0" },
	moveBeats = {
		absolute = { 7, 8, 9 },
		cannon = { 3, 4 },
		rocket = { 2 },
		spare = { 6 },
		store = { 1 },
		strings = { 5 },
	},
	fx = { chip = "Chip", star = "Star4", mote = "Sparkle4" },
	ability = {
		"store",
		"rocket",
		"cannon_aim",
		"cannon_beam",
		"strings",
		"spare",
		"absolute_puppet",
		"absolute_beam",
		"absolute_hit",
	},
	beats = {
		idle = {
			{ "cross", "MarCross", hover({ y = 5.6, z = 0.4, s = 0.86 }, { bob = 0.14, turn = 0.12, rock = 0.05 }) },
			{
				"palm_l",
				"MarPalmL",
				hover({ x = 3.9, y = -0.6, z = 0.6, lean = 0.2, roll = 0.3, s = 0.62 }, { bob = 0.2, rock = 0.12 }),
			},
			{
				"palm_r",
				"MarPalmR",
				hover(
					{ x = -3.9, y = -0.6, z = 0.6, lean = 0.2, roll = -0.3, s = 0.62 },
					{ bob = 0.2, rock = -0.12, phase = 0.5 }
				),
			},
			seconds = 5,
		},
		summon = {
			{ "puppet", "MarPuppet", puppet(0.95, 1.8) },
			{ "flash", "MarFlash", P.spread(FLOOR, 0.2, 0.95, { at = 0.32 }) },
			seconds = 1.2,
			at = 0.35,
		},
		-- Two fists bump over the die.
		merge = {
			{
				"bump_l",
				"MarBumpL",
				keys({
					{ 0, { x = 4.5, y = 3.4, z = -0.4, lean = 0.2, s = 0.8 } },
					{ 0.42, { x = 0 }, "in" },
					{ 0.52, { x = 0.3 } },
					{ 1, { x = 0.5, y = 3.7 }, "line" },
				}, 0.1, 0.7),
			},
			{
				"bump_r",
				"MarBumpR",
				keys({
					{ 0, { x = -4.5, y = 3.4, z = -0.4, lean = 0.2, s = 0.8 } },
					{ 0.42, { x = 0 }, "in" },
					{ 0.52, { x = -0.3 } },
					{ 1, { x = -0.5, y = 3.7 }, "line" },
				}, 0.1, 0.7),
			},
			{ "flash", "MarFlash", P.spread(3.4, 0.1, 0.85, { at = 0.41 }) },
			seconds = 0.9,
			at = 0.43,
			y = 3.4,
		},
		flight = {
			{ "bolt", "MarBolt", P.shot(0.65, 3), { ribbon = { 0.7, 0.18 } } },
			seconds = 0.35,
			kind = "aim",
		},
		hit = {
			{
				"flash",
				"MarFlash",
				keys(
					{ { 0, { y = 0.7, lean = 0.9, z = -1.4, s = 0.08 } }, { 0.4, { s = 0.26 } }, { 1, { s = 0.3 } } },
					0.08,
					0.4
				),
			},
			seconds = 0.35,
		},
		store = {
			{ "rings", "MarRings", keys({ { 0, { y = 0.4, s = 1.1 } }, { 1, { yaw = 1.4, s = 0.75 } } }, 0.15, 0.5) },
			seconds = 0.4,
			fx = "none",
		},
		rocket = {
			{
				"fist",
				"MarFist",
				keys({
					{ 0, { x = 4.6, y = 4.6, z = 1.4, yaw = 1.15, pitch = -0.45, s = 0.7 } },
					{ 0.42, { x = 1.4, y = 1.2, z = -0.1, s = 0.95 }, "in" },
					{ 0.55, { x = 1.7 } },
					{ 1, { x = 1.6, y = 1 }, "line" },
				}, 0.08, 0.7),
			},
			{ "flash", "MarFlash", P.spread(1, 0.08, 0.45, { at = 0.4, lean = 0.7, z = -1 }) },
			seconds = 0.65,
			at = 0.42,
		},
		-- The core drains into the cannon, the beam runs down the lane.
		cannon_aim = {
			{
				"core",
				"MarCore",
				keys({
					{ 0, { y = 3.6, s = 0.5 } },
					{ 0.5, { yaw = 1.2, s = 1.15 }, "back" },
					{ 1, { yaw = 2, s = 0.9 } },
				}, 0.1, 0.75),
			},
			{ "rings", "MarRings", P.pull(3.6, 1.1, 0.35, { turn = 2 }) },
			seconds = 0.6,
			fx = "pull",
			y = 3.6,
		},
		cannon_beam = {
			{
				"cannon",
				"MarCannon",
				keys({
					{ 0, { y = FLOOR + 0.6, z = -1.4, s = 0.5 } },
					{ 0.25, { y = FLOOR + 1, s = 0.95 }, "back" },
					{ 0.35, { z = -0.8 } },
					{ 1, { z = -1.2 }, "line" },
				}, 0.08, 0.8),
			},
			{
				"beam",
				"MarBeam",
				keys({
					{ 0.25, { y = 0.9, z = -3.4, s = 0.75, sx = 0.4, sy = 0.4, sz = 0.2 } },
					{ 0.42, { sx = 1, sy = 1, sz = 1.15 } },
					{ 0.8, { roll = 0.6 }, "line" },
					{ 1, { sx = 0.1, sy = 0.1 }, "in" },
				}, 0.06, 0.85),
			},
			seconds = 0.9,
			kind = "lane",
		},
		strings = {
			{
				"cross",
				"MarCross",
				keys({
					{ 0, { y = 11, s = 0.6 } },
					{ 0.4, { y = 6, s = 0.7 } },
					{ 0.6, { y = 6.6, rock = 0 }, "inout" },
					{ 1, { y = 6.2, yaw = 0.3 }, "line" },
				}, 0.1, 0.75),
				GROUND,
			},
			seconds = 0.9,
			at = 0.4,
			y = 2,
		},
		spare = {
			{
				"ghost",
				"MarGhost",
				keys({
					{ 0, { x = 1.6, y = FLOOR, z = 1.8, s = 0.5, a = 0.7 } },
					{ 0.4, { x = 2.6, y = FLOOR + 0.4, s = 0.85 }, "back" },
					{ 1, { x = 3.4, y = FLOOR + 1.4, yaw = -0.3 }, "line" },
				}, 0.12, 0.65),
			},
			seconds = 0.9,
			fx = "rise",
		},
		absolute_puppet = {
			{ "puppet", "MarPuppet", puppet(1.5, 3) },
			{ "rings", "MarRings", P.pull(5.6, 1.8, 0.4, { turn = 3, z = 0.6 }) },
			{ "cross", "MarCross", P.rise(9, 14, 1.3, { z = 3 }) },
			seconds = 1.3,
			fx = "pull",
			y = 4.6,
		},
		absolute_beam = {
			{
				"beam",
				"MarBeam",
				keys({
					{ 0, { y = 2.4, z = -1, s = 1.1, sx = 0.4, sy = 0.4, sz = 0.15 } },
					{ 0.22, { sx = 1.7, sy = 1.5, sz = 1.15 } },
					{ 0.8, { sx = 1.5, sy = 1.35, roll = 0.8 }, "line" },
					{ 1, { sx = 0.1, sy = 0.1 }, "in" },
				}, 0.05, 0.86),
			},
			{ "flash", "MarFlash", P.spread(2.4, 0.2, 0.9, { z = -2, lean = -math.pi / 2 }) },
			seconds = 1.1,
			kind = "lane",
		},
		absolute_hit = {
			{ "flash", "MarFlash", P.spread(1.2, 0.1, 0.6, { lean = 0.4 }), GROUND },
			{ "core", "MarBolt", P.pop(2, 0.8, { pitch = 1.57 }), GROUND },
			seconds = 0.5,
		},
	},
})
