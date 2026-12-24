--!strict
-- R16 Vowcoin: big vow coin on a wine ribbon, two coin halves, golden scale and a wine seal
-- (props: tools/dice_props/R16.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/R16_Vowcoin/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function piece(side: number)
	return keys({
		{ 0, { x = side * 3, y = 3.4, roll = side * 0.6, s = 0.80 } },
		{ 0.45, { x = side * 0.0, roll = 0, s = 1 }, "in" },
		{ 0.6, { x = side * 0.40 } },
		{ 1, { x = side * 0.90, s = 1.05 } },
	})
end

-- The coin falls flat and stamps the seal into the floor.
local function stamp(from: number, s: number)
	return keys(
		{
			{ 0, { y = from, lean = 0.4, s = s } },
			{ 0.35, { y = 0.5 * s, lean = QUARTER, s = s }, "in" },
			{ 0.5, { y = 0.9 * s } },
			{ 1, { y = 1.6 * s, lean = QUARTER - 0.3, yaw = 1 } },
		},
		0.06,
		0.7
	)
end
local function seal(s: number, at: number)
	return { "seal", "VowSeal", P.spread(0.03, 0.12, s, { at = at, turn = 0.2 }), GROUND }
end

return PropBuild.die({
	id = "R16",
	name = "Vowcoin",
	palette = { cool = "#6B1E2A", hot = "#F8DB8A", mid = "#C9A24A" },
	moveBeats = { forfeit = { 4, 5 }, tithe = { 3 }, vow = { 1, 2, 6 } },
	fx = { chip = "CoinRing", star = "Star4" },
	ability = { "vow_cost", "vow_strike", "tithe", "forfeit_cost", "forfeit_strike", "vow_return" },
	beats = {
		idle = {
			{ "token", "VowToken", hover({ y = 3.7, s = 0.72 }, { bob = 0.25, rock = 0.12, beats = 2 }) },
			{ "coin", "VowCoin", hover({ y = 0.3, s = 0.5 }, { orbit = 3.6, laps = 1, spin = 2, bob = 0.2 }) },
			seconds = 5,
		},
		summon = {
			{
				"coin",
				"VowCoin",
				keys(
					{ { 0, { y = 8, yaw = 0, s = 1 } }, { 0.4, { y = 3.6, yaw = 6, s = 1.15 } }, { 1, { yaw = 9 } } },
					0.08,
					0.78
				),
			},
			{ "seal", "VowSeal", P.spread(FLOOR, 0.15, 1, { turn = 0.3 }) },
			seconds = 0.95,
		},
		merge = (function()
			local l, r = P.pair("VowHalfL", "VowHalfR", piece)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = {
			{ "coin", "VowCoin", P.shot(0.5, 0, { turn = 12 }), { ribbon = { 0.8, 0.25 } } },
			seconds = 0.4,
			kind = "aim",
		},
		hit = { { "seal", "VowSeal", P.spread(0, 0.08, 0.3, { lean = QUARTER }) }, seconds = 0.4 },
		vow_cost = {
			{
				"token",
				"VowToken",
				keys(
					{ { 0, { y = 1, s = 0.5 } }, { 0.35, { y = 4, s = 1.1 }, "back" }, { 1, { y = 4.3 } } },
					0.08,
					0.78
				),
			},
			{ "seal", "VowSeal", P.spread(FLOOR, 0.2, 0.95) },
			seconds = 0.65,
		},
		vow_strike = { { "coin", "VowCoin", stamp(8, 1.1), GROUND }, seal(0.7, 0.32), seconds = 0.5, at = 0.35 },
		tithe = {
			{
				"scale",
				"VowScale",
				keys(
					{
						{ 0, { y = 2.6, s = 0.5 } },
						{ 0.3, { y = 4.2, s = 1.15 }, "back" },
						{ 0.5, { roll = 0.18 } },
						{ 0.75, { roll = -0.14 } },
						{ 1, { roll = 0 } },
					},
					0.08,
					0.82
				),
			},
			seconds = 0.65,
		},
		forfeit_cost = (function()
			local l, r = P.pair("VowHalfL", "VowHalfR", function(side: number)
				return keys(
					{
						{ 0, { x = 0, y = 3.6, s = 1.2 } },
						{ 0.3, { x = 0, s = 1.3 } },
						{ 0.45, { x = side * 0.8, roll = side * 0.3 }, "back" },
						{ 1, { x = side * 2.4, y = 2.6, roll = side * 1.2 }, "in" },
					},
					0.08,
					0.72
				)
			end)
			return { l, r, seconds = 0.65 }
		end)(),
		-- Ultimate: a giant coin stamps the broken vow on every victim.
		forfeit_strike = { { "coin", "VowCoin", stamp(11, 1.9), GROUND }, seal(1.05, 0.3), seconds = 0.5, at = 0.35 },
		vow_return = { { "scale", "VowScale", P.pop(4, 0.8), GROUND }, seal(0.6, 0.1), seconds = 0.5 },
	},
})
