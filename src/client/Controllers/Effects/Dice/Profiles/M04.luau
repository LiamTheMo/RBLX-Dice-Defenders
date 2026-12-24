--!strict
-- M04 Twin Void: a red and a blue orb each held by a crescent, yin-yang swirl, void shell, void orb in violet crescents, rift pool
-- (props: tools/dice_props/M04.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/M04_TwinVoid/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR

local VIOLET = { "#F3D4FF", "#B845F0", "#4A12A0" }

-- Red on the viewer's left, blue (the same crescent turned half round) on the right.
local function crescents(pose: (number) -> P.Motion, rest: any): any
	table.insert(rest, 1, { "blue", "VoidCresBlue", pose(-1) })
	table.insert(rest, 1, { "red", "VoidCresRed", pose(1) })
	return rest
end
-- Orbs wind round the flight line.
local function helix(phase: number, r: number, s: number, laps: number): P.Motion
	return function(t)
		local a = phase + laps * math.pi * 2 * t
		return { x = r * math.cos(a), y = r * math.sin(a), roll = a, s = s, a = math.min(1, t / 0.08) }
	end
end

return PropBuild.die({
	id = "M04",
	name = "Twin Void",
	palette = { cool = "#281263", hot = "#FDE4FC", mid = "#B845F0" },
	muzzleOffset = { 0, 1.6, -2.08 },
	moveBeats = { collapse = { 6, 7, 8, 5 }, gather = { 1 }, purple = { 3, 4 }, red = { 2 }, rift = { 5 } },
	fx = { chip = "CrystalShard", star = "Star8", mote = "Sparkle4" },
	ability = {
		"gather",
		"red",
		"purple_cross",
		"purple_burst",
		"rift",
		"collapse_fuse",
		"collapse_beam",
		"collapse_crush",
	},
	beats = {
		idle = {
			{
				"orb_red",
				"VoidTwinRed",
				hover({ y = 1.3, lean = 0.4, s = 0.75 }, { orbit = 3.4, laps = 1, tilt = 0.9 }),
			},
			{
				"orb_blue",
				"VoidTwinBlue",
				hover({ y = 1.3, lean = 0.4, s = 0.75 }, { orbit = 3.4, laps = 1, tilt = 0.9, phase = 0.5 }),
			},
			{ "swirl", "VoidSwirl", hover({ y = P.FLOOR, s = 0.8 }, { laps = 1 }) },
			seconds = 6,
		},
		-- The void egg breaks open, two crescents peel off the die.
		summon = crescents(function(side)
			return keys({
				{
					0,
					{ x = side * 0.4, y = -1.5, z = -1, lean = 0.4, roll = if side < 0 then math.pi else 0, s = 0.45 },
				},
				{ 0.45, { x = side * 1, y = 0.2, s = 0.8 } },
				{ 1, { x = side * 3, y = 1.4, roll = (if side < 0 then math.pi else 0) + side * 0.9, s = 0.95 }, "in" },
			})
		end, {
			{
				"shell",
				"VoidShell",
				keys({
					{ 0, { y = FLOOR - 1.8, s = 0.6, sx = 0.6, sz = 0.6 } },
					{ 0.4, { y = FLOOR, s = 0.95, sx = 0.85, sz = 0.85 }, "back" },
					{ 1, { y = FLOOR - 1.6, sx = 1.15, sz = 1.15 }, "in" },
				}),
			},
			seconds = 1.1,
		}),
		merge = crescents(function(side)
			local turn = if side < 0 then math.pi else 0
			return keys({
				{ 0, { x = side * 2.6, y = 0.6, z = -0.6, lean = 0.6, roll = turn - 1.6, s = 0.9 } },
				{ 0.5, { x = side * 0.35, roll = turn + 1.6, s = 0.95 }, "in" },
				{ 1, { x = 0, roll = turn + 5, s = 1.25 } },
			})
		end, { seconds = 0.9 }),
		flight = {
			{ "red", "VoidTwinRed", helix(0, 0.75, 0.42, 1.5) },
			{ "blue", "VoidTwinBlue", helix(math.pi, 0.75, 0.42, 1.5) },
			seconds = 0.4,
			kind = "aim",
		},
		hit = {
			{
				"shards",
				"VoidRays",
				keys({ { 0, { y = 0.7, z = -0.8, lean = 0.5, s = 0.15 } }, { 1, { roll = 0.6, s = 0.6 } } }, 0.08, 0.4),
			},
			seconds = 0.4,
		},
		gather = {
			{ "orb", "VoidTwinBlue", keys({ { 0, { y = 1, lean = 0.4, s = 0.3 } }, { 1, { roll = -9, s = 1.05 } } }) },
			{ "swirl", "VoidSwirl", keys({ { 0, { y = FLOOR + 0.1, s = 1.3 } }, { 1, { yaw = 7, s = 0.45 }, "in" } }) },
			seconds = 0.8,
		},
		red = {
			{
				"orb",
				"VoidTwinRed",
				keys({
					{ 0, { y = 0.9, lean = 0.4, s = 0.4 } },
					{ 0.35, { roll = 2, s = 1.3 }, "back" },
					{ 1, { roll = 3, s = 0.9 } },
				}),
			},
			seconds = 0.6,
		},
		-- Red and blue fall together, the void orb shoots down the lane.
		purple_cross = {
			{
				"red",
				"VoidTwinRed",
				keys(
					{ { 0, { x = 2.4, y = 0.8, z = -0.5, s = 0.6 } }, { 0.5, { x = 0, z = -2, roll = 3 }, "in" } },
					0.15,
					0.8
				),
			},
			{
				"blue",
				"VoidTwinBlue",
				keys(
					{ { 0, { x = -2.4, y = 0.8, z = -0.5, s = 0.6 } }, { 0.5, { x = 0, z = -2, roll = 3 }, "in" } },
					0.15,
					0.8
				),
			},
			{
				"core",
				"VoidCore",
				keys({
					{ 0.4, { y = 0.8, z = -2, lean = -0.9, s = 0.3 } },
					{ 0.6, { s = 0.85 }, "back" },
					{ 1, { z = -14, roll = 7, s = 1 }, "in" },
				}),
			},
			seconds = 0.75,
			kind = "lane",
		},
		purple_burst = {
			{
				"core",
				"VoidCore",
				keys({
					{ 0, { y = 1, lean = 0.5, s = 0.5 } },
					{ 0.35, { s = 1.15, roll = 2 }, "back" },
					{ 0.7, { s = 0.15, roll = 5 }, "in" },
				}),
			},
			{
				"shards",
				"VoidRays",
				keys({ { 0.3, { y = 1, lean = 0.5, s = 0.2 } }, { 1, { roll = 0.8, s = 1.35 } } }, 0.1, 0.5),
			},
			seconds = 0.8,
		},
		rift = {
			{ "pool", "VoidPool", hover({ y = 0.05, s = 0.95 }, { laps = 1 }), { anchor = "ground" } },
			{ "swirl", "VoidSwirl", hover({ y = 0.15, s = 0.78 }, { laps = 3 }), { anchor = "ground" } },
			seconds = 6,
			loop = true,
		},
		-- Ultimate: the twins fuse over the die, the void orb rolls down the lane, a black sun crushes the centre.
		collapse_fuse = crescents(function(side)
			local turn = if side < 0 then math.pi else 0
			return keys({
				{ 0, { x = side * 1.5, y = 1, z = 0.8, lean = 0.5, roll = turn, s = 0.7 } },
				{ 0.5, { x = side * 1.2, y = 2, s = 1.5 }, "back" },
				{ 1, { x = side * 0.2, roll = turn + 2.6, s = 1.2 }, "in" },
			})
		end, {
			{
				"orb_red",
				"VoidTwinRed",
				keys({
					{ 0, { x = 2.6, y = 2.5, z = -0.4, lean = 0.4, s = 0.6 } },
					{ 0.85, { x = 0, y = 4, roll = 4, s = 1 }, "in" },
					{ 1, { s = 0.4 } },
				}),
			},
			{
				"orb_blue",
				"VoidTwinBlue",
				keys({
					{ 0, { x = -2.6, y = 2.5, z = -0.4, lean = 0.4, s = 0.6 } },
					{ 0.85, { x = 0, y = 4, roll = 4, s = 1 }, "in" },
					{ 1, { s = 0.4 } },
				}),
			},
			seconds = 1.1,
		}),
		collapse_beam = {
			{
				"core",
				"VoidCore",
				keys({
					{ 0, { y = 1.2, z = -1, lean = -0.9, s = 0.6 } },
					{ 0.25, { z = -3, s = 1.35 }, "back" },
					{ 1, { z = -17, roll = 9, s = 1.6 }, "in" },
				}),
			},
			seconds = 1,
			kind = "lane",
		},
		collapse_crush = {
			{
				"core",
				"VoidCore",
				keys({
					{ 0, { y = 4, lean = 0.5, s = 0.5 } },
					{ 0.3, { y = 3, roll = 3, s = 2.2 }, "back" },
					{ 0.62, { roll = 7, s = 2.4 }, "line" },
					{ 0.72, { roll = 8, s = 0.2 }, "in" },
					{ 0.8, { s = 0.1 } },
				}, 0.08, 0.92),
			},
			{
				"shards",
				"VoidRays",
				keys({ { 0.66, { y = 2.4, lean = 0.5, s = 0.3 } }, { 1, { roll = 0.8, s = 2.4 } } }, 0.1, 0.5),
			},
			{
				"pool",
				"VoidPool",
				keys({
					{ 0.02, { y = 0.1, s = 0.2 } },
					{ 0.35, { yaw = 1, s = 1.6 } },
					{ 0.85, { yaw = 2, s = 1.7 }, "line" },
				}, 0.1, 0.85),
				{ anchor = "ground" },
			},
			seconds = 2,
		},
	},
})
