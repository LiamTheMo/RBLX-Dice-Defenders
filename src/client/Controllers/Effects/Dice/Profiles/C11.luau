--!strict
-- C11 Turbo Gram: pink rimmed lightning, meeting chevrons, zigzag shot and a giant bolt star
-- (props: tools/dice_props/C11.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/C11_Hustle/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function chevron(side: number)
	return keys({
		{ 0, { x = side * 3.4, y = 0.6, roll = side * 0.0, s = 0.80 } },
		{ 0.45, { x = side * 0.4, roll = 0, s = 1.0 }, "in" },
		{ 0.6, { x = side * 0.80 } },
		{ 1, { x = side * 1.30, s = 1.05 } },
	})
end

return PropBuild.die({
	id = "C11",
	name = "Turbo Gram",
	palette = { cool = "#1B1F3B", hot = "#FFD23F", mid = "#FF4FA3" },
	moveBeats = { dash = { 2 }, lap = { 5, 6 }, relay = { 3 }, scramble = { 4 }, surge = { 1 } },
	fx = { chip = "L04_Chip4", star = "StarBurst" },
	ability = { "surge", "dash", "relay", "scramble", "lap_cast", "lap_hit" },
	beats = {
		idle = {
			{ "icon", "HusIcon", hover({ y = 4.3, s = 0.72 }, { turn = 0.5, bob = 0.25, beats = 2 }) },
			{ "left", "HusChevL", hover({ x = 3.2, y = 0.4, s = 0.55 }, { bob = 0.15, beats = 4 }) },
			{ "right", "HusChevR", hover({ x = -3.2, y = 0.4, s = 0.55 }, { bob = 0.15, beats = 4 }) },
			seconds = 4,
		},
		summon = {
			{
				"star",
				"HusStar",
				keys({
					{ 0, { y = 2, z = -2.2, s = 0.2, roll = -1 } },
					{ 0.35, { s = 1.05, roll = 0 }, "back" },
					{ 1, { y = 3, s = 0.9 } },
				}, 0.06, 0.65),
			},
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("HusChevL", "HusChevR", chevron)
			return { l, r, { "icon", "HusIcon", P.pop(3.8, 1, { at = 0.42 }) }, seconds = 0.9 }
		end)(),
		flight = { { "zig", "HusZig", P.shot(0.6, 0), { ribbon = { 0.6, 0.22 } } }, seconds = 0.4, kind = "aim" },
		hit = { { "icon", "HusIcon", P.slam(0.6, 0.75, 2.5) }, seconds = 0.4 },
		surge = { { "icon", "HusIcon", P.rise(1, 4.4, 1.1) }, seconds = 0.4, fx = "rise" },
		dash = {
			{
				"rush",
				"HusRush",
				keys(
					{ { 0, { y = 0.6, z = 4, s = 0.9 } }, { 0.5, { z = -0.8, s = 1.1 }, "in" }, { 1, { z = -4 } } },
					0.1,
					0.55
				),
			},
			{ "icon", "HusIcon", P.pop(0.8, 0.8, { at = 0.35 }) },
			seconds = 0.42,
			at = 0.4,
		},
		relay = {
			{
				"left",
				"HusChevL",
				keys(
					{ { 0, { x = 5, y = 0.6, s = 0.8 } }, { 0.5, { x = 2.2, s = 1.1 }, "back" }, { 1, { x = 1.8 } } },
					0.08,
					0.7
				),
			},
			{
				"right",
				"HusChevR",
				keys(
					{ { 0, { x = -5, y = 0.6, s = 0.8 } }, { 0.5, { x = -2.2, s = 1.1 }, "back" }, { 1, { x = -1.8 } } },
					0.08,
					0.7
				),
			},
			seconds = 0.55,
		},
		scramble = {
			{
				"rush",
				"HusRush",
				keys({
					{ 0, { y = 3.4, s = 0.5, yaw = 0 } },
					{ 0.5, { s = 1.1, yaw = 6 }, "back" },
					{ 1, { yaw = 12, s = 1 } },
				}, 0.08, 0.7),
			},
			seconds = 0.55,
		},
		-- Ultimate: the giant bolt star flares, then races through every enemy.
		lap_cast = {
			{
				"gauge",
				"MrgTurbo",
				keys(
					{
						{ 0, { y = 0.5, lean = 0.6, s = 0.3 } },
						{ 0.3, { y = 1.6, s = 0.85 }, "back" },
						{ 0.5, { roll = 0.1 }, "line" },
						{ 0.65, { roll = -0.1 }, "line" },
						{ 0.8, { roll = 0.08 }, "line" },
						{ 1, { y = 2.4, roll = 0, s = 0.95 }, "line" },
					},
					0.08,
					0.78
				),
			},
			seconds = 0.95,
			y = 4,
		},
		lap_hit = {
			{
				"rush",
				"HusRush",
				keys(
					{ { 0, { y = 0.6, z = 5, s = 1.2 } }, { 0.45, { z = -0.8, s = 1.5 }, "in" }, { 1, { z = -5 } } },
					0.1,
					0.55
				),
			},
			{ "star", "HusStar", P.pop(0.6, 0.6, { at = 0.35 }) },
			seconds = 0.45,
			at = 0.4,
		},
	},
})
