--!strict
-- C14 Lucky Cat: jade coin and golden bell, koban plates, a golden paw and a koban shower
-- (props: tools/dice_props/C14.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/C14_LuckyCat/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function koban(side: number)
	return keys({
		{ 0, { x = side * 4, y = 3, yaw = 0, s = 0.9 } },
		{ 0.45, { x = side * 0.8, yaw = side * math.pi * 2, s = 1 }, "in" },
		{ 0.6, { x = side * 1.3 } },
		{ 1, { x = side * 2, y = 3.6, yaw = side * 9 } },
	})
end
local function press(s: number, y: number)
	return keys({
		{ 0, { y = y + 6, s = s, lean = 0.2 } },
		{ 0.35, { y = y, s = s * 1.1, lean = 0.6 }, "in" },
		{ 0.5, { y = y + 0.5 } },
		{ 1, { y = y + 1 } },
	}, 0.06, 0.6)
end

return PropBuild.die({
	id = "C14",
	name = "Lucky Cat",
	palette = { cool = "#163940", hot = "#C8D8D8", mid = "#EDB949" },
	moveBeats = { bounty = { 3 }, giant = { 4 }, jackpot = { 5 }, lucky = { 1 }, punt = { 2 } },
	fx = { chip = "M05_Coin", star = "Star4" },
	ability = { "lucky", "punt", "bounty", "giant", "jackpot" },
	beats = {
		idle = {
			{ "jade", "CatJade", hover({ y = 0.8, s = 0.75 }, { orbit = 3.6, laps = 1, bob = 0.25, beats = 2 }) },
			{
				"bell",
				"CatBell",
				hover({ y = 0.8, s = 0.75 }, { orbit = 3.6, laps = 1, rock = 0.25, beats = 4, phase = 0.5 }),
			},
			seconds = 5,
		},
		summon = {
			{
				"paw",
				"CatPaw",
				keys({
					{ 0, { y = 9, s = 1 } },
					{ 0.35, { y = 3.6 }, "in" },
					{ 0.5, { y = 4.4 } },
					{ 1, { y = 4.8, roll = 0.2 } },
				}, 0.06, 0.7),
			},
			{ "rain", "CatRain", keys({ { 0.15, { y = 4, s = 0.9 } }, { 1, { y = FLOOR - 0.6 }, "in" } }, 0.1, 0.6) },
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("CatKoban", "CatKoban", koban)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "koban", "CatShot", P.shot(0.7, 6) }, seconds = 0.4, kind = "aim" },
		hit = { { "paw", "CatPaw", press(0.5, 0.2) }, seconds = 0.4, at = 0.25 },
		lucky = {
			{
				"bell",
				"CatBell",
				keys({
					{ 0, { y = 3, s = 0.5, roll = -0.6 } },
					{ 0.3, { y = 4, s = 1.3, roll = 0.6 }, "back" },
					{ 0.6, { roll = -0.5 } },
					{ 1, { roll = 0 } },
				}, 0.08, 0.7),
			},
			seconds = 0.55,
			fx = "rise",
		},
		punt = {
			{
				"paw",
				"CatPaw",
				keys({
					{ 0, { x = 3, y = 1, roll = -0.9, s = 0.8 } },
					{ 0.4, { x = 0, y = 0.4, roll = 0.2, s = 0.95 }, "in" },
					{ 1, { x = -2.4, y = 1.4, roll = 0.9 } },
				}, 0.08, 0.6),
			},
			seconds = 0.4,
		},
		bounty = {
			{ "one", "CatKoban", P.rise(1, 4.4, 1, { turn = 8 }) },
			{ "two", "CatJade", P.rise(1, 3.4, 0.8, { x = 2.2, turn = -6 }) },
			seconds = 0.55,
			fx = "rise",
		},
		giant = {
			{
				"paw",
				"CatPaw",
				keys({
					{ 0, { y = 3, s = 0.5 } },
					{ 0.4, { y = 4.6, s = 1.5 }, "back" },
					{ 0.6, { roll = 0.25 } },
					{ 0.8, { roll = -0.25 } },
					{ 1, { roll = 0 } },
				}, 0.08, 0.78),
			},
			seconds = 0.6,
		},
		-- Ultimate: a shower of koban over a ringing bell.
		jackpot = {
			{
				"rain",
				"CatRain",
				keys({ { 0, { y = 5, s = 1.15 } }, { 1, { y = FLOOR - 1.5, yaw = 0.6 }, "line" } }, 0.08, 0.7),
			},
			{
				"bell",
				"CatBell",
				keys({
					{ 0, { y = 3.6, s = 0.6, roll = -0.6 } },
					{ 0.3, { s = 1.6, roll = 0.6 }, "back" },
					{ 0.6, { roll = -0.5 } },
					{ 1, { roll = 0.2 } },
				}, 0.08, 0.75),
			},
			seconds = 0.75,
		},
	},
})
