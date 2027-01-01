--!strict
-- R05 Maichiru: frost ring, hexagon crystals, frost crescents, cold orb, ice case and a field of rime
-- (props: tools/dice_props/R05.py, mockup: Assets/Models/Dice/_overhaul_v3/W2/R05_Haze/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- Slow mark lifetime: the server's SlowUntil remainder in seconds when the caller knows it, else the sheet's 2.5 s.
local function statusMs(slowSeconds: number?): number
	local s = if type(slowSeconds) == "number" and slowSeconds > 0 then slowSeconds else 2.5
	return math.clamp(math.floor(s * 1000 + 0.5), 150, 10000)
end

-- Freeze shell length: the server's freeze seconds when known (FrozenUntil), else the sheet's 0.6 s.
local function freezeMs(freezeSeconds: number?): number
	local s = if type(freezeSeconds) == "number" and freezeSeconds > 0 then freezeSeconds else 0.6
	return math.clamp(math.floor(s * 1000 + 0.5), 150, 2000)
end

local function crescent(side: number)
	return keys({
		{ 0, { x = side * 3.4, y = 0.2, roll = side * 0.4, s = 0.82 } },
		{ 0.45, { x = side * 0.1, roll = 0, s = 1.02 }, "in" },
		{ 0.6, { x = side * 0.50 } },
		{ 1, { x = side * 1.00, s = 1.07 } },
	})
end

return PropBuild.die({
	id = "R05",
	name = "Maichiru",
	palette = { cool = "#6187A1", hot = "#BFF6FF", mid = "#00D9FF" },
	muzzleOffset = { 0, 2.05, 0 },
	moveBeats = { brittle = { 3 }, fog = { 6, 7 }, patch = { 5 }, rime = { 4 } },
	fx = { chip = "W2IceGlint", star = "W2IceSpark", mote = "W2Snowflake" },
	ability = { "freeze", "slow", "brittle", "rime", "patch", "fog", "fog_victim" },
	extra = { freezeMs = freezeMs, statusMs = statusMs },
	beats = {
		idle = {
			{ "ring", "HzeRing", hover({ y = -0.6, s = 1 }, { turn = 1 }) },
			{ "hex", "HzeHex", hover({ y = 3.2, s = 0.9 }, { turn = 1, bob = 0.25, beats = 2 }) },
			seconds = 6,
		},
		summon = {
			{ "field", "HzeField", P.spread(FLOOR, 0.15, 1, { turn = 0.3 }) },
			{ "ring", "HzeRing", P.rise(-3, 2.4, 0.95, { turn = 1.5 }) },
			seconds = 0.95,
		},
		merge = (function()
			local l, r = P.pair("HzeCresL", "HzeCresR", crescent)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "orb", "HzeOrb", P.shot(0.7, 2) }, seconds = 0.4, kind = "aim" },
		hit = { { "hex", "HzeHex", P.pop(0.4, 1.7, { turn = 1 }) }, seconds = 0.4 },
		freeze = {
			{
				"cube",
				"HzeCube",
				keys({
					{ 0, { y = -2, s = 0.6, sy = 0.2 } },
					{ 0.25, { s = 0.72, sy = 1.05 }, "back" },
					{ 1, { sy = 1 } },
				}, 0.08, 0.8),
				{ anchor = "enemy" },
			},
			seconds = 0.65,
		},
		slow = { { "ring", "HzeRing", P.pull(-0.6, 0.8, 0.45, { turn = 1 }) }, seconds = 0.36, fx = "pull" },
		brittle = {
			{
				"cube",
				"HzeCube",
				keys({
					{ 0, { y = -2, s = 0.6, sy = 0.2 } },
					{ 0.06, { s = 0.75, sy = 1.05 }, "back" },
					{ 0.94, { sy = 1 } },
					{ 1, { s = 0.95 } },
				}, 0.03, 0.95),
				{ anchor = "enemy" },
			},
			seconds = 4,
			at = 0.05,
		},
		rime = {
			{
				"field",
				"HzeField",
				keys({
					{ 0, { y = 0.03, s = 0.2, sy = 0.2 } },
					{ 0.25, { yaw = 0.2, s = 0.85, sy = 1.1 }, "back" },
					{ 1, { sy = 1 } },
				}, 0.05, 0.75),
				GROUND,
			},
			seconds = 1,
			fx = "rise",
		},
		patch = { { "field", "HzeField", hover({ y = 0.03, s = 1.15 }, {}), GROUND }, loop = true, seconds = 1 },
		-- Ultimate: a frost ring rolls out of the die and keeps circling everyone it caught.
		fog = {
			{
				"mist",
				"MrgMist",
				keys(
					{
						{ 0, { y = FLOOR, s = 0.3, sy = 0.4 } },
						{ 0.4, { s = 1.15, sy = 1, yaw = 1.6 }, "back" },
						{ 1, { s = 1.5, yaw = 4 }, "line" },
					},
					0.08,
					0.6
				),
			},
			{ "field", "HzeField", P.spread(FLOOR, 0.2, 1.4) },
			seconds = 1,
		},
		fog_victim = {
			{ "ring", "MrgMist", hover({ y = -1.8, s = 0.5 }, { laps = 1 }), { anchor = "enemy" } },
			loop = true,
			seconds = 2,
		},
		status = {
			start = {
				{
					"ring",
					"HzeRing",
					keys({
						{ 0, { y = 1.6, s = 0.7 } },
						{ 0.12, { y = -0.6, yaw = 1, s = 0.45 }, "back" },
						{ 1, { yaw = 6 }, "line" },
					}, 0.05, 0.94),
					{ anchor = "enemy" },
				},
				seconds = 2.65,
				at = 0.1,
			},
			loop = {
				{ "ring", "HzeRing", hover({ y = -0.6, s = 0.45 }, { turn = 1 }), { anchor = "enemy" } },
				loop = true,
				seconds = 2,
			},
			stop = { { "ring", "HzeRing", P.spread(-0.6, 0.45, 0.7, { turn = 0.5 }) }, seconds = 0.25, fx = "none" },
		},
	},
})
