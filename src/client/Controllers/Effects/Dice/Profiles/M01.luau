--!strict
-- M01 Komysh: iron wings, flame crown, winged-flame marks, fire comet, talon trap, blaze wheel, fire whirl
-- (props: tools/dice_props/M01.py, mockups: Assets/Models/Dice/_overhaul_v3/W1/M01_Dreadwing/vfx_concept*.png).
local G = require(script.Parent.Parent.W1GrandBuild)
local M = require(script.Parent.Parent.MythicBuild)
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR

local FIRE, HOTS = { "#FAD684", "#F8730C", "#8A2A06" }, { "#F9F0CE", "#FAD684", "#F8730C" }

-- Both wings from one motion: side = -1 (left mesh) / 1 (right mesh); yaw folds them to the front.
local function wings(pose: (number) -> P.Motion)
	return { "wing_l", "DreadWingL", pose(-1) }, { "wing_r", "DreadWingR", pose(1) }
end
local function pair(pose: (number) -> P.Motion, rest: { any }, plan: { [string]: any }): any
	local l, r = wings(pose)
	local out: any = { l, r, table.unpack(rest) }
	for k, v in plan do
		out[k] = v
	end
	return out
end

local function mark(at: number, size: number)
	return keys({
		{ 0, { y = at + 1.4, s = size * 0.3, yaw = -2.4 } },
		{ 0.4, { y = at, s = size, yaw = 0 }, "back" },
		{ 1, { y = at + 0.5 } },
	})
end

return PropBuild.die({
	id = "M01",
	name = "Komysh",
	palette = { cool = "#DD4501", hot = "#FAD684", mid = "#F8730C" },
	muzzleOffset = { -2.15, 1.66, 1.93 },
	moveBeats = {
		breath = { 1 },
		contagion = { 2, 3 },
		roar = { 7, 8, 9, 10, 11 },
		sovereign = { 6 },
		terror = { 4, 5 },
		wyrm = { 6 },
	},
	fx = { chip = "Ember", star = "StarBurst", mote = "Sparkle4" },
	ability = {
		"breath",
		"contagion",
		"contagion_mark",
		"terror",
		"terror_loop",
		"wyrm",
		"roar",
		"roar_crown",
		"roar_mark",
		"roar_mark_boss",
		"roar_howl",
		"dragon",
	},
	beats = {
		idle = pair(function(side)
			return hover(
				{ x = side * 1.7, y = 0.7, z = 1.5, yaw = side * 0.25, s = 0.7 },
				{ bob = 0.12, turn = side * 0.3, rock = side * 0.08, beats = 2 }
			)
		end, {
			{ "crown", "DreadCrown", hover({ y = 2.15, s = 0.78 }, { laps = 1, bob = 0.1, beats = 2 }) },
		}, {
			seconds = 6,
			add = {
				M.stream(
					"idle_glints",
					"SPARKS",
					"Sparkle4",
					"full",
					0.8,
					HOTS,
					3,
					1.4,
					2,
					{ spread = 120, att_offset = { 0, 1.4, 0 } }
				),
			},
		}),
		-- The wings snap open round a column of fire, the crown lights last.
		summon = pair(function(side)
			return keys({
				{ 0, { x = side * 0.7, y = -1.6, z = 1.2, yaw = side * 1.7, s = 0.35 } },
				{ 0.4, { y = 0.9, yaw = side * 1.5, s = 0.95 } },
				{ 0.62, { x = side * 1.7, yaw = -side * 0.1 }, "back" },
				{ 1, { y = 0.7, yaw = side * 0.25, s = 0.7 }, "inout" },
			}, 0.1, 0.8)
		end, {
			{
				"crown",
				"DreadCrown",
				keys({
					{ 0.45, { y = 1, s = 0.1, yaw = -3 } },
					{ 0.75, { y = 2.15, s = 1.05, yaw = 0 }, "back" },
					{ 1, { s = 0.8, yaw = 0.5 } },
				}),
			},
		}, {
			seconds = 1.1,
		}),
		-- The wings close into a cocoon, fire winds round it, they burst open on the new die.
		merge = pair(function(side)
			return keys({
				{ 0, { x = side * 2.4, y = 0.6, z = 1.4, yaw = -side * 0.2, s = 0.9 } },
				{ 0.4, { x = side * 1.9, z = 0.2, yaw = side * 2 }, "inout" },
				{ 0.52, { s = 0.82 } },
				{ 0.75, { x = side * 1.9, z = 1.5, yaw = -side * 0.15, s = 1.1 }, "back" },
				{ 1, { yaw = side * 0.25 } },
			}, 0.1, 0.8)
		end, {
			{
				"whirl",
				"DreadWhirl",
				keys({
					{ 0, { y = -1.4, yaw = 0, s = 1.1 } },
					{ 0.55, { y = 0, yaw = 6, s = 0.85 }, "line" },
					{ 1, { y = 1.6, yaw = 10, s = 1.4 } },
				}),
			},
		}, { seconds = 0.9 }),
		flight = {
			{
				"comet",
				"DreadComet",
				keys({ { 0, { s = 0.7 } }, { 0.2, { s = 0.95, roll = 1 } }, { 1, { roll = 7 }, "line" } }, 0.05, 0.999),
			},
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "mark", "DreadMark", mark(1, 0.55) }, seconds = 0.4 },
		breath = {
			{ "mark", "DreadMark", mark(2.4, 0.85) },
			seconds = 0.6,
		},
		-- The mark splits: two winged flames leap off to the next victims.
		contagion = {
			{
				"leap_a",
				"DreadMark",
				keys({
					{ 0, { y = 1.6, s = 0.5 } },
					{ 0.35, { x = -2.6, y = 5, s = 0.9, roll = 0.5 } },
					{ 1, { x = -8, y = 1.5, s = 0.5, roll = 1.3 }, "in" },
				}),
			},
			{
				"leap_b",
				"DreadMark",
				keys({
					{ 0, { y = 1.6, s = 0.5 } },
					{ 0.35, { x = 2.6, y = 5, s = 0.9, roll = -0.5 } },
					{ 1, { x = 8, y = 1.5, s = 0.5, roll = -1.3 }, "in" },
				}),
			},
			seconds = 0.6,
		},
		contagion_mark = {
			{ "mark", "DreadMark", mark(2.3, 0.9) },
			seconds = 0.6,
		},
		-- Eight iron talons shut over the enemy.
		terror = {
			{
				"talons",
				"DreadTalons",
				keys({
					{ 0, { y = -3.4, s = 1.1, yaw = -0.7 } },
					{ 0.35, { y = 0, s = 1.1, yaw = 0 }, "back" },
					{ 0.6, { s = 0.72, yaw = 0.5 }, "in" },
					{ 1, { y = -1.6 }, "in" },
				}, 0.08, 0.7),
				{ anchor = "ground" },
			},
			seconds = 0.9,
		},
		terror_loop = {
			{
				"talons",
				"DreadTalons",
				hover({ y = -0.6, s = 0.85 }, { laps = 1, bob = 0.12, beats = 2 }),
				{ anchor = "ground" },
			},
			loop = true,
			seconds = 2,
		},
		wyrm = {
			{ "whirl", "DreadWhirl", keys({ { 0, { y = -1, s = 0.5 } }, { 1, { y = 2.4, yaw = 8, s = 0.95 } } }) },
			{ "mark", "DreadMark", mark(3, 1.15) },
			seconds = 0.8,
		},
		-- Ultimate: a wheel of fire blades rolls out from under the die, the wings tower over it, every enemy is branded.
		roar = {
			{
				"blaze",
				"DreadBlaze",
				keys({
					{ 0, { y = FLOOR + 0.1, s = 0.25 } },
					{ 0.7, { yaw = -2.6, s = 1.9 } },
					{ 1, { yaw = -3.1, s = 2.15 }, "line" },
				}, 0.08, 0.6),
			},
			{
				"blaze_in",
				"DreadBlaze",
				keys({
					{ 0.15, { y = FLOOR + 0.5, s = 0.15 } },
					{ 0.8, { yaw = 2.8, s = 1.1 } },
					{ 1, { yaw = 3.4, s = 1.25 }, "line" },
				}, 0.1, 0.6),
			},
			seconds = 1,
		},
		roar_crown = pair(function(side)
			return keys({
				{ 0, { x = side * 1.2, y = 1, z = 1.6, yaw = side * 1.4, s = 0.6 } },
				{ 0.3, { x = side * 2, y = 2, yaw = -side * 0.2, s = 1.35 }, "back" },
				{ 0.6, { yaw = side * 0.35 }, "inout" },
				{ 0.8, { yaw = -side * 0.15 }, "inout" },
				{ 1, { y = 2.8, s = 1.45 } },
			}, 0.1, 0.82)
		end, {
			{
				"crown",
				"DreadCrown",
				keys({
					{ 0.1, { y = 2, s = 0.3 } },
					{ 0.45, { y = 2.6, s = 1.9 }, "back" },
					{ 1, { y = 3.6, yaw = 2, s = 2 } },
				}),
			},
		}, { seconds = 1.2 }),
		roar_mark = {
			{ "mark", "DreadMark", mark(2.6, 1.25) },
			seconds = 0.9,
		},
		roar_mark_boss = {
			{ "mark", "DreadMark", mark(2.6, 1) },
			seconds = 0.8,
		},
		roar_howl = {
			{ "whirl", "DreadWhirl", keys({ { 0, { y = 0, s = 0.7 } }, { 1, { y = 5, yaw = 9, s = 1.8 } } }) },
			seconds = 0.8,
			add = { G.flat("rh_ring", "RingThick", "full", 0, 700, 13, FIRE, 3, 0, { att_offset = { 0, -1.8, 0 } }) },
		},
		-- Merge: a dragon head rises over the die and breathes down the lane.
		dragon = {
			{
				"dragon",
				"MrgDragon",
				keys(
					{
						{ 0, { y = 2, z = 2.5, s = 0.4 } },
						{ 0.25, { y = 4.6, z = 0, pitch = -0.12, s = 1.25 }, "back" },
						{ 0.9, {}, "line" },
						{ 1, { y = 3, s = 0.9 } },
					},
					0.06,
					0.85
				),
			},
			{
				"breath",
				"MrgBreath",
				keys(
					{
						{ 0.25, { y = 4.2, z = -4.6, pitch = -0.14, s = 0.6, sz = 0.6 } },
						{ 0.55, { y = 3.8, s = 1.4, sz = 2.8 } },
						{ 0.85, { roll = 0.5, s = 1.6, sz = 3.2 }, "line" },
						{ 1, { s = 1.8 } },
					},
					0.1,
					0.72
				),
			},
			kind = "lane",
			seconds = 1.2,
			at = 0.25,
			y = 4,
		},
	},
})
