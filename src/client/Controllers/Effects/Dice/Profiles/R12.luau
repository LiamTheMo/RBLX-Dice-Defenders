--!strict
-- R12 Brolly: open umbrella over the die, umbrella spear, two umbrella shields and a golden splash
-- (props: tools/dice_props/R12.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/R12_Brolly/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function shield(side: number)
	return keys({
		{ 0, { x = side * 4, y = 0.2, roll = side * 0.0, s = 0.84 } },
		{ 0.45, { x = side * 1.1, roll = 0, s = 1.05 }, "in" },
		{ 0.6, { x = side * 1.50 } },
		{ 1, { x = side * 2.00, s = 1.10 } },
	})
end

-- Looping: a spear drops, sticks, and starts again from the sky, each at its own spot.
local function rain(phase: number)
	return function(t: number)
		local at = t * 3 + phase
		local n = math.floor(at) % 3
		local u = at % 1
		local a = (n + phase * 3) * 2.2
		local y = if u < 0.35 then 11 - 9.4 * (u / 0.35) ^ 2 else 1.6
		return {
			x = 2.6 * math.cos(a),
			y = y,
			z = 2.2 * math.sin(a),
			lean = -QUARTER,
			s = 0.85,
			a = if u < 0.06 then u / 0.06 elseif u > 0.8 then (1 - u) / 0.2 else 1,
		}
	end
end

return PropBuild.die({
	id = "R12",
	name = "Brolly",
	palette = { cool = "#1B263B", hot = "#FFDD57", mid = "#2D6A4F" },
	moveBeats = { ghosts = { 5, 6, 7 }, ["return"] = { 3 }, shelter = { 4 }, skewer = { 2 }, throw = { 1 } },
	fx = { chip = "Leaf", star = "Star4" },
	ability = { "throw", "skewer", "return", "shelter", "ghosts_cast", "ghosts_hit", "ghosts_rain" },
	beats = {
		idle = {
			{ "brolly", "BroOpen", hover({ y = 3.7, s = 1, lean = 0.12 }, { turn = 1, bob = 0.25, beats = 2 }) },
			seconds = 5,
		},
		summon = {
			{
				"brolly",
				"BroOpen",
				keys(
					{ { 0, { y = 9, s = 1.1 } }, { 0.5, { y = 4.4, yaw = 3 } }, { 1, { y = 3.7, yaw = 6, s = 1 } } },
					0.08,
					0.8
				),
			},
			{ "splash", "BroImpact", P.spread(FLOOR, 0.2, 1.1, { at = 0.3 }) },
			seconds = 0.95,
		},
		merge = (function()
			local l, r = P.pair("BroSideL", "BroSideR", shield)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "spear", "BroClosed", P.shot(0.72, 5) }, seconds = 0.4, kind = "aim" },
		hit = { { "splash", "BroImpact", P.spread(-0.6, 0.15, 0.5, { turn = 0.4 }) }, seconds = 0.4 },
		throw = {
			{
				"brolly",
				"BroOpen",
				keys(
					{
						{ 0, { y = 1.5, z = 4, lean = -1.1, s = 0.6 } },
						{ 0.5, { y = 0.6, z = 0, yaw = 5, s = 0.95 } },
						{ 1, { z = -3, yaw = 10 }, "line" },
					},
					0.08,
					0.68
				),
			},
			seconds = 0.35,
		},
		skewer = {
			{
				"spear",
				"BroClosed",
				keys(
					{ { 0, { y = 0.6, z = 6, s = 1 } }, { 0.4, { y = 0.4, z = 0.4, s = 1.2 }, "in" }, { 1, { z = -3 } } },
					0.08,
					0.6
				),
			},
			{ "splash", "BroImpact", P.spread(0, 0.1, 0.4, { at = 0.36, lean = QUARTER }) },
			seconds = 0.35,
		},
		["return"] = {
			{
				"brolly",
				"BroOpen",
				keys(
					{
						{ 0, { y = 0.6, z = -4, lean = -1.1, s = 0.9 } },
						{ 0.5, { z = 0, yaw = -5 } },
						{ 1, { y = 1.6, z = 4, yaw = -10, s = 0.6 }, "line" },
					},
					0.08,
					0.68
				),
			},
			seconds = 0.35,
		},
		shelter = {
			{
				"brolly",
				"BroOpen",
				keys(
					{
						{ 0, { y = 2, s = 0.3, sy = 2 } },
						{ 0.25, { y = 3.6, s = 1.5, sy = 1 }, "back" },
						{ 1, { y = 3.7, yaw = 1, s = 1.45 }, "line" },
					},
					0.06,
					0.82
				),
			},
			seconds = 0.8,
		},
		ghosts_cast = {
			{ "one", "BroClosed", P.rise(0, 7, 1.1, { lean = QUARTER }) },
			{ "splash", "BroImpact", P.spread(FLOOR, 0.2, 1.3, { turn = 0.4 }) },
			seconds = 0.55,
			fx = "rise",
		},
		ghosts_hit = {
			{
				"spear",
				"BroClosed",
				keys(
					{ { 0, { y = 7, lean = -QUARTER, s = 0.9 } }, { 0.45, { y = 1.4 }, "in" }, { 1, { y = 0.9 } } },
					0.08,
					0.65
				),
			},
			{ "splash", "BroImpact", P.spread(-1.8, 0.1, 0.55, { at = 0.4 }) },
			seconds = 0.35,
		},
		-- Ultimate: umbrella spears keep raining on the row.
		ghosts_rain = {
			{ "one", "BroClosed", rain(0), GROUND },
			{ "two", "BroClosed", rain(1 / 3), GROUND },
			{ "three", "BroClosed", rain(2 / 3), GROUND },
			{ "splash", "BroImpact", hover({ y = 0.03, s = 1 }, { turn = 1 }), GROUND },
			loop = true,
			seconds = 5,
			fx = "fall",
		},
	},
})
