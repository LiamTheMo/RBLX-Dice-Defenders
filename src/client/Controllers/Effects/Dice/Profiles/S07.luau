--!strict
-- S07 True Mohido: bone needles, magenta thread and torn slate cloth; every sewn die is pulled in by thread
-- (props: tools/dice_props/S07.py, mockup: Assets/Models/Dice/_overhaul_v3/W4/S07_Patchwork/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

return PropBuild.die({
	id = "S07",
	name = "True Mohido",
	palette = { cool = "#33407A", hot = "#FFE4F4", mid = "#FF4FA3" },
	moveBeats = {
		crown = { 5 },
		fist = { 4 },
		masterpiece = { 6, 7 },
		spools = { 8 },
		stitch = { 1 },
		unravel = { 2, 3 },
	},
	fx = { chip = "Chip", star = "Star8", mote = "Sparkle4" },
	ability = {
		"stitch",
		"unravel_seam",
		"unravel_hands",
		"fist",
		"crown",
		"masterpiece",
		"masterpiece_pull",
		"spools",
	},
	beats = {
		idle = {
			{ "halo", "PwkHalo", hover({ y = 0.4, lean = 0.12, s = 1 }, { bob = 0.12, laps = 1 }) },
			{
				"needle_a",
				"PwkNeedle",
				hover({ y = 0.6, roll = 0.6, s = 0.66 }, { bob = 0.25, laps = 1, orbit = 3.9 }),
			},
			{
				"needle_b",
				"PwkNeedle",
				hover({ y = 0.6, roll = -0.6, s = 0.66 }, { bob = 0.25, laps = 1, orbit = 3.9, phase = 0.5 }),
			},
			seconds = 7,
		},
		-- A seam opens in the board and the die is pulled up through it on its own thread.
		summon = {
			{
				"seam",
				"PwkSeam",
				keys({
					{ 0, { y = FLOOR, s = 0.25 } },
					{ 0.35, { s = 0.72 }, "back" },
					{ 0.75, {}, "line" },
					{ 1, { s = 0.1 }, "in" },
				}, 0.06, 0.88),
			},
			{ "crown", "PwkCrown", P.rise(FLOOR - 2, 0.2, 0.95, { at = 0.25 }) },
			{ "shards", "PwkShards", P.spread(FLOOR + 0.6, 0.2, 1.05, { at = 0.32, turn = 0.6 }) },
			seconds = 1.5,
			at = 0.34,
		},
		-- Two needles draw the thread shut, a big cross stitch closes over the seam.
		merge = (function()
			local function pull(side: number): P.Motion
				return keys({
					{ 0, { x = side * 5.4, y = 2.6, roll = side * 1.2, s = 0.8 } },
					{ 0.4, { x = side * 0.5, y = 0.8, roll = side * 0.5 }, "in" },
					{ 0.75, { x = -side * 3.4, y = 2.6, roll = -side * 0.8 } },
					{ 1, { x = -side * 4.2, y = 3.4 }, "line" },
				}, 0.08, 0.75)
			end
			return {
				{ "needle_a", "PwkNeedle", pull(1), { ribbon = { 0.55, 0.3 } } },
				{ "needle_b", "PwkNeedle", pull(-1), { ribbon = { 0.55, 0.3 } } },
				{
					"cross",
					"PwkCross",
					keys({
						{ 0.36, { y = 2.9, lean = 0.7, s = 1.5 } },
						{ 0.55, { s = 0.85 }, "back" },
						{ 1, { s = 0.9 }, "line" },
					}, 0.1, 0.7),
				},
				{ "shards", "PwkShards", P.spread(1.4, 0.15, 0.9, { at = 0.4, turn = 0.5 }) },
				seconds = 1,
				at = 0.42,
			}
		end)(),
		flight = {
			{ "bolt", "PwkBolt", P.shot(0.62, 6), { ribbon = { 0.5, 0.35 } } },
			seconds = 0.42,
			kind = "aim",
		},
		hit = {
			{
				"cross",
				"PwkCross",
				keys(
					{
						{ 0, { y = 1, lean = 0.8, s = 0.12 } },
						{ 0.4, { s = 0.42 }, "back" },
						{ 1, { s = 0.46 }, "line" },
					},
					0.08,
					0.5
				),
			},
			seconds = 0.4,
		},
		stitch = {
			{
				"tie",
				"PwkTie",
				keys({
					{ 0, { y = 0, s = 1.25, yaw = -1.4 } },
					{ 0.35, { s = 0.82, yaw = 0 }, "back" },
					{ 1, { s = 0.8, yaw = 0.2 }, "line" },
				}, 0.08, 0.75),
				GROUND,
			},
			seconds = 0.9,
			at = 0.3,
			y = 1.6,
			fx = "pull",
		},
		-- Tap: the floor tears open under the whole lane and patched hands climb out.
		unravel_seam = {
			{
				"seam",
				"PwkSeam",
				keys({
					{ 0, { y = 0.05, s = 0.3, sz = 0.2 } },
					{ 0.25, { s = 1.55, sz = 1.15 }, "back" },
					{ 0.8, { sz = 1 }, "line" },
					{ 1, { sz = 0.05 }, "in" },
				}, 0.05, 0.92),
				GROUND,
			},
			{ "shards", "PwkShards", P.spread(1.2, 0.3, 1.7, { at = 0.12, turn = 0.5 }), GROUND },
			seconds = 2.4,
			at = 0.14,
			fx = "rise",
		},
		unravel_hands = (function()
			local function hand(x: number, lag: number, s: number, yaw: number): P.Motion
				return keys({
					{ lag, { x = x, y = -8, z = 0.4, yaw = yaw, s = s } },
					{ lag + 0.3, { y = 0, lean = -0.12 }, "back" },
					{ lag + 0.5, { lean = 0.35, roll = yaw * 0.4 } },
					{ 1, { y = -8, lean = 0.1 }, "in" },
				}, 0.05, 0.92)
			end
			return {
				{ "hand_a", "PwkHand", hand(-3.6, 0, 1.05, 0.35), GROUND },
				{ "hand_b", "PwkHand", hand(0.4, 0.1, 1.3, 0), GROUND },
				{ "hand_c", "PwkHand", hand(4, 0.05, 0.95, -0.35), GROUND },
				seconds = 1.8,
				at = 0.3,
				y = 3,
			}
		end)(),
		fist = {
			{
				"fist",
				"PwkFist",
				keys({
					{ 0, { y = -7.5, s = 1 } },
					{ 0.22, { y = 0.5, s = 1.12 }, "back" },
					{ 0.36, { y = 0, s = 1.05 } },
					{ 0.75, { yaw = 0.15 }, "line" },
					{ 1, { y = -7.5 }, "in" },
				}, 0.04, 0.92),
				GROUND,
			},
			{ "shards", "PwkShards", P.spread(0.5, 0.2, 0.9, { at = 0.16, turn = 0.4 }), GROUND },
			seconds = 1.2,
			at = 0.18,
			y = 3,
		},
		-- Evolution 1: the needle crown opens and throws.
		crown = {
			{
				"crown",
				"PwkCrown",
				keys({
					{ 0, { y = 0, z = 1.2, s = 0.5 } },
					{ 0.35, { y = 0.6, s = 1.15 }, "back" },
					{ 0.6, { roll = 0.12 } },
					{ 1, { y = 1.4, s = 1.45, roll = -0.1 }, "in" },
				}, 0.1, 0.7),
			},
			{ "cloak", "PwkCloak", P.pop(0, 1, { turn = 1 }) },
			seconds = 0.9,
			at = 0.55,
			y = 3,
		},
		-- Evolution 2: every patch it wears is thrown over the board, then drawn tight on the lane.
		masterpiece = {
			{ "cloak", "PwkCloak", P.spread(0.6, 0.7, 1.7, { turn = 1.6 }) },
			{ "crown", "PwkCrown", P.pop(0.4, 1.25, { z = 1.2 }) },
			seconds = 1.1,
			at = 0.3,
			y = 2,
		},
		masterpiece_pull = {
			{ "cross", "PwkCross", P.slam(0.1, 2.3, 16), GROUND },
			{ "shards", "PwkShards", P.pull(1.4, 2.2, 0.3, { turn = -1.5 }), GROUND },
			seconds = 1.2,
			at = 0.36,
			y = 1.5,
		},
		spools = {
			{ "fence", "PwkFence", hover({ y = -0.2, s = 1 }, { bob = 0.1, laps = 1 }), GROUND },
			{ "spool", "PwkSpool", hover({ y = 0, s = 0.6 }, { laps = -2 }), GROUND },
			seconds = 5,
			loop = true,
		},
	},
})
