--!strict
-- R02 Yoo Janhu: big coins, a gilded violet chest that opens, a coin spill and a coin fountain
-- (props: tools/dice_props/R02.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/R02_Bounty/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local LEFT = keys({
	{ 0, { x = 4, y = 3, yaw = 0, s = 1.1 } },
	{ 0.45, { x = 0.7, y = 3, yaw = 6, s = 1.2 }, "in" },
	{ 0.6, { x = 1.3 } },
	{ 1, { x = 2, y = 3.6, yaw = 9, s = 1 } },
})
local RIGHT = keys({
	{ 0, { x = -4, y = 3, yaw = 0, s = 1.1 } },
	{ 0.45, { x = -0.7, y = 3, yaw = -6, s = 1.2 }, "in" },
	{ 0.6, { x = -1.3 } },
	{ 1, { x = -2, y = 3.6, yaw = -9, s = 1 } },
})
-- The lid shuts on the base, the chest jumps.
local LID = keys({
	{ 0, { y = 7, s = 1.25, lean = 0.6 } },
	{ 0.45, { y = 4.6, lean = 0 }, "in" },
	{ 0.6, { y = 4.9 } },
	{ 1, { y = 4.75 } },
}, 0.08, 0.75)
local BASE = keys({
	{ 0, { y = 2, s = 0.6 } },
	{ 0.3, { y = 2.4, s = 1.25 }, "back" },
	{ 0.45, { sy = 0.85 } },
	{ 0.6, { sy = 1 } },
	{ 1, { y = 2.5 } },
}, 0.08, 0.75)
local function chest(s: number)
	return keys({
		{ 0, { y = 1.9, s = s * 0.4 } },
		{ 0.25, { y = 2.1, s = s * 1.12, sy = 1.1 }, "back" },
		{ 0.4, { s = s, sy = 0.92 } },
		{ 0.55, { sy = 1 } },
		{ 1, { y = 2.4 }, "line" },
	}, 0.06, 0.78)
end

return PropBuild.die({
	id = "R02",
	name = "Yoo Janhu",
	palette = { cool = "#351949", hot = "#F9E9AF", mid = "#F9BC20" },
	moveBeats = { bounty = { 2, 3 }, freebie = { 4 }, jackpot = { 6, 7 }, spoils = { 5 }, stipend = { 1 } },
	fx = { chip = "M05_Coin", star = "Star4" },
	ability = { "stipend", "bounty", "bounty_boss", "freebie", "spoils", "jackpot_cast", "jackpot" },
	beats = {
		idle = {
			{
				"one",
				"BtyCoin",
				hover({ y = 0.8, s = 0.8 }, { orbit = 3.5, laps = 1, spin = 3, bob = 0.3, beats = 2 }),
			},
			{
				"two",
				"BtyCoin",
				hover({ y = 0.8, s = 0.8 }, { orbit = 3.5, laps = 1, spin = 3, bob = 0.3, beats = 2, phase = 0.5 }),
			},
			seconds = 5,
		},
		summon = {
			{
				"fountain",
				"BtyFountain",
				keys({
					{ 0, { y = FLOOR, s = 1.1, sy = 0.1 } },
					{ 0.35, { sy = 1.25 }, "back" },
					{ 1, { s = 1.3, sy = 0.9 }, "line" },
				}, 0.06, 0.65),
			},
			seconds = 0.9,
		},
		merge = { { "one", "BtyCoin", LEFT }, { "two", "BtyCoin", RIGHT }, seconds = 0.9 },
		flight = {
			{ "coin", "BtyCoin", P.shot(0.7, 0, { turn = 12 }), { ribbon = { 0.7, 0.22 } } },
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "coins", "BtyFountain", P.spread(-0.8, 0.1, 0.42, { turn = 0.5 }) }, seconds = 0.4 },
		stipend = { { "coin", "BtyCoin", P.rise(0.5, 3.8, 1.2, { turn = 8 }) }, seconds = 0.45, fx = "rise" },
		bounty = { { "lid", "BtyLid", LID }, { "base", "BtyBase", BASE }, seconds = 0.8 },
		bounty_boss = {
			{ "chest", "BtyChest", chest(1.35) },
			{ "fountain", "BtyFountain", P.rise(2.4, 4.6, 0.8, { at = 0.3, turn = 0.4 }) },
			seconds = 1.2,
		},
		freebie = {
			{ "one", "BtyCoin", P.rise(1, 4.2, 1.1, { turn = 9 }) },
			{ "two", "BtyCoin", P.rise(1, 3.4, 0.8, { x = 1.8, turn = -9 }) },
			seconds = 0.5,
			fx = "rise",
		},
		spoils = {
			{
				"spill",
				"BtySpill",
				keys(
					{ { 0, { y = FLOOR, z = -1, s = 0.3 } }, { 0.4, { s = 1.1 }, "back" }, { 1, { s = 1.15 }, "line" } },
					0.08,
					0.75
				),
			},
			{ "coin", "BtyCoin", P.pop(3.2, 1.2, { turn = 6 }) },
			seconds = 0.7,
		},
		jackpot_cast = {
			{ "base", "BtyBase", BASE },
			{
				"lid",
				"BtyLid",
				keys({
					{ 0, { y = 4.7, s = 1.25 } },
					{ 0.4, { y = 4.8 } },
					{ 0.6, { y = 5.6, z = 1.4, lean = -0.9 }, "back" },
					{ 1, { y = 5.7, z = 1.6, lean = -1.1 } },
				}, 0.08, 0.8),
			},
			seconds = 0.9,
		},
		-- Ultimate: the open chest throws a fountain of coins over the row.
		jackpot = {
			{ "chest", "BtyChest", chest(1.6) },
			{
				"fountain",
				"BtyFountain",
				keys({
					{ 0.2, { y = 3.6, s = 0.5, sy = 0.2 } },
					{ 0.45, { s = 1.5, sy = 1.3 }, "back" },
					{ 1, { s = 1.8, sy = 1 }, "line" },
				}, 0.06, 0.75),
			},
			{ "spill", "BtySpill", P.spread(FLOOR, 0.3, 1.5, { at = 0.3, z = -1.5 }) },
			seconds = 1.2,
			at = 0.3,
		},
	},
})
