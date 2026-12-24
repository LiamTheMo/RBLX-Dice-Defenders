--!strict
-- M03 Hellrush: three-finger claws, broken iron ring, crossing rakes, speed doubles, hooked chain, cracked floor (props:
-- tools/dice_props/M03.py, mockups: Assets/Models/Dice/_overhaul_v3/W3/M03_Hellrush/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR

local RED = { "#FFE5F1", "#FF4A6E", "#C01228" }

local function claws(pose: (number) -> P.Motion, rest: any): any
	local l, r = P.pair("HellClawL", "HellClawR", pose)
	table.insert(rest, 1, r)
	table.insert(rest, 1, l)
	return rest
end
-- Three slashes tear across: dir mirrors them.
local function rake(at: number, dir: number, s: number)
	return keys({
		{ at, { x = dir * 1.6, y = 2.2, z = -0.8, lean = 0.5, s = s * 0.5, sx = dir } },
		{ at + 0.25, { x = 0, y = 0.7, s = s } },
		{ math.min(1, at + 0.7), { x = -dir * 0.5, y = 0.3, s = s * 1.08 }, "line" },
	}, 0.08, 0.5)
end
-- The die's double tears down the lane from `z0` to `z1`.
local function double(at: number, x: number, z1: number, s: number)
	return keys({ { at, { x = x, z = -1, s = s } }, { at + 0.6, { z = z1 }, "inout" } }, 0.15, 0.6)
end

return PropBuild.die({
	id = "M03",
	name = "Hellrush",
	palette = { cool = "#9A1020", hot = "#FFE5F1", mid = "#FF2A3A" },
	muzzleOffset = { 0, 1.6, -2.08 },
	moveBeats = {
		cross = { 7 },
		feed = { 4 },
		lane = { 3 },
		leash = { 5 },
		overdrive = { 8, 9, 10 },
		peak = { 2 },
		rake = { 6 },
		rush = { 1 },
	},
	fx = { chip = "Chip", star = "StarBurst", mote = "Star4" },
	ability = {
		"rush",
		"peak",
		"lane",
		"feed",
		"leash",
		"rake",
		"cross",
		"overdrive",
		"overdrive_blur",
		"overdrive_scatter",
	},
	beats = {
		idle = claws(function(side)
			return hover({ x = side * 2, y = 0.4, z = 0.3, s = 0.8 }, { bob = 0.14, rock = side * 0.14, beats = 3 })
		end, {
			{ "ring", "HellRing", hover({ y = 0.6, z = 1.7, lean = 0.55, s = 0.86 }, { spin = -1 }) },
			seconds = 6,
		}),
		-- Both claws rip up through the floor and spring open around the new die.
		summon = claws(function(side)
			return keys({
				{ 0, { x = side * 0.6, y = -4.5, z = -0.4, roll = side * 1.6, s = 0.9 } },
				{ 0.4, { x = side * 1.7, y = 0.4, roll = side * 1.9, s = 1.05 } },
				{ 0.7, { x = side * 2, y = 0.5, z = 0.5, roll = -side * 0.1 }, "back" },
				{ 1, { y = 0.2, roll = 0, s = 0.75 }, "inout" },
			}, 0.08, 0.82)
		end, {
			{
				"rocks",
				"HellRocks",
				keys({
					{ 0.05, { y = FLOOR - 1, s = 0.4 } },
					{ 0.45, { y = FLOOR, s = 1.05 }, "back" },
					{ 1, { y = FLOOR - 0.6, s = 1.1 }, "in" },
				}),
			},
			seconds = 1.1,
		}),
		merge = {
			{
				"cross",
				"HellX",
				keys({
					{ 0, { y = 0.3, z = -2.4, lean = 0.6, roll = 0.7, s = 0.2 } },
					{ 0.4, { roll = 0, s = 0.95 }, "back" },
					{ 1, { s = 1.15 } },
				}),
			},
			{
				"ring",
				"HellRing",
				keys({
					{ 0, { y = 0.6, z = 1.7, lean = 0.55, roll = 3, s = 1.7 } },
					{ 0.45, { roll = 0, s = 0.8 }, "in" },
					{ 1, { roll = -0.8, s = 1.05 } },
				}),
			},
			seconds = 0.9,
		},
		flight = {
			{
				"claw",
				"HellLunge",
				keys(
					{ { 0, { s = 0.7 } }, { 0.25, { s = 1.05 } }, { 1, { roll = 4, s = 0.95 }, "line" } },
					0.05,
					0.999
				),
			},
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "rake", "HellRake", rake(0, 1, 0.6) }, seconds = 0.4 },
		rush = {
			{
				"double",
				"HellGhost",
				keys({ { 0, { z = 3.5, s = 1 } }, { 0.6, { z = 0 }, "in" }, { 1, { s = 1.25 } } }, 0.12, 0.6),
			},
			{ "rake", "HellRake", rake(0.3, 1, 0.85) },
			seconds = 0.55,
		},
		peak = {
			{ "rake", "HellRake", rake(0, -1, 1.25) },
			{
				"rocks",
				"HellRocks",
				keys({ { 0.15, { y = FLOOR, s = 0.3 } }, { 0.6, { s = 0.75 } }, { 1, { y = FLOOR - 0.5 }, "in" } }),
			},
			seconds = 0.6,
		},
		lane = {
			{ "double_a", "HellGhost", double(0, 0.9, -7, 0.85) },
			{ "double_b", "HellGhost", double(0.18, -0.9, -11, 0.95) },
			{
				"claw",
				"HellLunge",
				keys({ { 0.3, { z = -2, s = 1.1 } }, { 1, { z = -16, s = 1.7, roll = 2 }, "line" } }),
			},
			seconds = 0.75,
			kind = "lane",
		},
		feed = claws(function(side)
			return keys({
				{ 0, { x = side * 3.4, y = 0.6, s = 0.9 } },
				{ 0.5, { x = side * 1.2, y = 0.3, roll = side * 0.5, s = 0.75 }, "in" },
				{ 1, { x = side * 1.8, y = 0.8, roll = -side * 0.2, s = 1 } },
			})
		end, { seconds = 0.7 }),
		leash = {
			{
				"chain",
				"HellChain",
				keys({
					{ 0, { y = FLOOR, s = 0.5 } },
					{ 0.5, { yaw = 1.6, s = 1.25 }, "back" },
					{ 0.75, { yaw = 1.8 }, "line" },
					{ 1, { yaw = 2.6, s = 1.05 } },
				}),
			},
			seconds = 0.8,
		},
		rake = {
			{ "rake_a", "HellRake", rake(0, 1, 1) },
			{ "rake_b", "HellRake", rake(0.3, -1, 1) },
			seconds = 0.6,
		},
		cross = {
			{
				"cross",
				"HellX",
				keys({
					{ 0, { y = 0.8, z = -0.8, lean = 0.5, roll = -0.8, s = 0.3 } },
					{ 0.4, { roll = 0, s = 1.05 }, "back" },
					{ 1, { s = 1.2 } },
				}),
			},
			seconds = 0.6,
		},
		-- Ultimate: ring and claws tower over the die, doubles rake every victim, one last giant X.
		overdrive = claws(function(side)
			return keys({
				{ 0, { x = side * 1, y = -2, z = 1, s = 0.7 } },
				{ 0.5, { x = side * 2.6, y = 1.2, roll = -side * 0.25, s = 1.45 }, "back" },
				{ 1, { x = side * 2.9, y = 1.8, roll = side * 0.1, s = 1.55 }, "inout" },
			}, 0.1, 0.8)
		end, {
			{
				"ring",
				"HellRing",
				keys({
					{ 0, { y = 0.4, z = 1.9, lean = 0.5, roll = 3, s = 0.5 } },
					{ 0.6, { y = 1.4, roll = 0, s = 1.6 }, "back" },
					{ 1, { y = 1.8, roll = -0.8, s = 1.75 } },
				}, 0.1, 0.8),
			},
			seconds = 1.1,
		}),
		overdrive_blur = {
			{ "rake_a", "HellRake", rake(0, 1, 1.2) },
			{ "rake_b", "HellRake", rake(0.25, -1, 1.2) },
			{
				"double",
				"HellGhost",
				keys({ { 0.05, { x = 5, z = 1, yaw = math.pi / 2, s = 0.8 } }, { 0.6, { x = -5 }, "inout" } }),
			},
			seconds = 1,
		},
		overdrive_scatter = {
			{
				"cross",
				"HellX",
				keys({
					{ 0, { y = 0.6, z = -2.4, lean = 0.6, roll = 0.8, s = 0.4 } },
					{ 0.35, { roll = 0, s = 1.7 }, "back" },
					{ 1, { s = 1.95 } },
				}),
			},
			{
				"rocks",
				"HellRocks",
				keys({
					{ 0, { y = FLOOR, s = 0.5 } },
					{ 0.5, { y = FLOOR + 0.4, yaw = 0.3, s = 1.6 } },
					{ 1, { y = FLOOR - 0.8, s = 1.7 }, "in" },
				}),
			},
			seconds = 0.9,
		},
	},
})
