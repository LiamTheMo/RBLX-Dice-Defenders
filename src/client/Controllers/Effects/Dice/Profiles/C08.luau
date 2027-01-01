--!strict
-- C08 Inasuki: red and blue triple claws, crossed cuts and a storm of slashes
-- (props: tools/dice_props/C08.py, mockup: Assets/Models/Dice/_overhaul_v3/W2/C08_Feral/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function claws(side: number)
	return keys({
		{ 0, { x = side * 4, y = 0.6, roll = side * 0.5, s = 1.1 } },
		{ 0.45, { x = side * 0.5, roll = 0, s = 1.25 }, "in" },
		{ 1, { x = side * -1.4, roll = side * -0.4 } },
	}, 0.1, 0.65)
end
local function rake(s: number, dir: number)
	return keys({
		{ 0, { x = dir * 2.6, y = 2.2, roll = dir * 0.5, s = s * 0.8 } },
		{ 0.45, { x = 0, y = 0.3, s = s }, "in" },
		{ 1, { x = dir * -1.6, y = -0.8 } },
	}, 0.08, 0.55)
end

return PropBuild.die({
	id = "C08",
	name = "Inasuki",
	palette = { cool = "#3977A4", hot = "#C9E8FF", mid = "#D83A4D" },
	moveBeats = { ambush = { 2 }, charge = { 4 }, gore = { 3 }, scissor = { 1 } },
	fx = { chip = "W2ShardA", star = "Star4" },
	ability = { "scissor", "ambush", "gore", "charge" },
	beats = {
		idle = {
			{ "red", "FerClawR", hover({ y = 0.4, s = 0.75 }, { orbit = 3.4, laps = 1, bob = 0.2 }) },
			{ "blue", "FerClawB", hover({ y = 0.4, s = 0.75 }, { orbit = 3.4, laps = 1, bob = 0.2, phase = 0.5 }) },
			seconds = 5,
		},
		summon = {
			{
				"cross",
				"FerCross",
				keys(
					{ { 0, { y = 1, z = -2.4, s = 0.4 } }, { 0.35, { s = 1.25 }, "back" }, { 1, { s = 1.35 }, "line" } },
					0.06,
					0.6
				),
			},
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("FerClawB", "FerClawR", claws)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "claws", "FerShot", P.shot(0.8, 3) }, seconds = 0.3, kind = "aim" },
		hit = { { "claws", "FerClawR", rake(0.75, 1) }, seconds = 0.38 },
		scissor = { { "red", "FerClawR", rake(1.05, 1) }, { "blue", "FerClawB", rake(1.05, -1) }, seconds = 0.4 },
		ambush = {
			{
				"claws",
				"FerShot",
				keys(
					{ { 0, { y = 6, lean = -math.pi / 2, s = 1.3 } }, { 0.4, { y = 0.8 }, "in" }, { 1, { y = 0.2 } } },
					0.08,
					0.55
				),
			},
			seconds = 0.4,
		},
		gore = {
			{
				"cross",
				"FerCross",
				keys(
					{ { 0, { y = 0.4, s = 0.3 } }, { 0.35, { s = 0.9 }, "back" }, { 1, { s = 1 }, "line" } },
					0.06,
					0.5
				),
			},
			seconds = 0.4,
		},
		-- Ultimate: a storm of red and blue cuts.
		charge = {
			{
				"boar",
				"MrgBoar",
				keys({
					{ 0, { x = 7, y = 1.4, z = -0.5, yaw = 1, lean = 0.35, s = 0.6 } },
					{ 0.5, { x = 0.6, y = 1.1, s = 0.74 }, "in" },
					{ 0.62, { x = 1.5, y = 1.7, roll = -0.15 } },
					{ 1, { x = 1.9, y = 1.9 }, "line" },
				}, 0.1, 0.65),
			},
			{ "storm", "FerStorm", P.pop(0.4, 0.95, { at = 0.42, turn = 1 }) },
			seconds = 0.6,
			at = 0.5,
		},
	},
})
