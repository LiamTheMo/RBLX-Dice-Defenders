--!strict
-- R06 Papilio: violet butterflies, split wings, moth dart, dream flower, drifting petals and a lotus
-- (props: tools/dice_props/R06.py, mockup: Assets/Models/Dice/_overhaul_v3/W2/R06_Papilio/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function wing(side: number)
	return keys({
		{ 0, { x = side * 3.6, y = 0.4, roll = side * 0.3, s = 0.76 } },
		{ 0.45, { x = side * 0.15, roll = 0, s = 0.95 }, "in" },
		{ 0.6, { x = side * 0.55 } },
		{ 1, { x = side * 1.05, s = 1.00 } },
	})
end

local function fly(orbit: number, y: number, s: number, laps: number, phase: number)
	return hover(
		{ y = y, lean = 0.5, s = s },
		{ orbit = orbit, laps = laps, bob = 0.35, beats = 2, rock = 0.35, phase = phase }
	)
end
-- One butterfly per spore stack circles the enemy.
local FLIES = { "one", "two", "three", "four" }
local function stack(n: number, s: number)
	local plan: any = { loop = true, seconds = 1 }
	for i = 1, n do
		plan[i] = { FLIES[i], "PapFly", fly(4.2 * s + 0.6, 1.8, s, 1, (i - 1) / n), { anchor = "enemy" } }
	end
	return plan
end

return PropBuild.die({
	id = "R06",
	name = "Papilio",
	palette = { cool = "#224641", hot = "#F3B8FF", mid = "#D975DE" },
	muzzleOffset = { 0, 2.05, 0 },
	moveBeats = { bloom = { 15, 16 }, nightbloom = { 19, 20 }, numb = { 18 }, venom = { 17 } },
	fx = { chip = "Leaf", star = "Star4" },
	ability = {
		"spread",
		"stack",
		"stk1",
		"stk2",
		"stk3",
		"stk4",
		"stk1_boss",
		"stk2_boss",
		"stk3_boss",
		"stk4_boss",
		"pop1",
		"pop2",
		"pop3",
		"pop4",
		"bloom",
		"bloom_victim",
		"venom",
		"numb",
		"nightbloom",
		"nightbloom_victim",
	},
	beats = {
		idle = {
			{ "one", "PapFly", fly(3.6, 1.4, 0.6, 1, 0) },
			{ "two", "PapFly", fly(3.6, 0.2, 0.5, 1, 0.5) },
			{ "petals", "PapPetals", hover({ y = -1.2, s = 1.2 }, { turn = 1, bob = 0.2 }) },
			seconds = 5,
		},
		summon = {
			{
				"bloom",
				"PapBloom",
				keys({
					{ 0, { y = FLOOR, s = 0.2, sy = 2 } },
					{ 0.4, { yaw = 0.4, s = 0.98, sy = 1 }, "back" },
					{ 1, { yaw = 0.7, s = 1.02 }, "line" },
				}, 0.08, 0.72),
			},
			{ "fly", "PapFly", P.rise(0, 4, 0.8, { turn = 1 }) },
			seconds = 0.95,
			fx = "rise",
		},
		merge = (function()
			local l, r = P.pair("PapWingL", "PapWingR", wing)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "moth", "PapShot", P.shot(0.6, 0) }, seconds = 0.4, kind = "aim" },
		hit = { { "flower", "PapFlower", P.pop(0.4, 0.75, { turn = 0.8, z = -0.6 }) }, seconds = 0.4 },
		spread = {
			{ "petals", "PapPetals", P.spread(0, 0.4, 1.5, { turn = 2 }) },
			{ "fly", "PapFly", P.rise(0.5, 3.6, 0.9) },
			seconds = 0.8,
		},
		stack = { { "fly", "PapFly", P.pop(1.6, 0.6, { lean = 0.4 }) }, seconds = 0.3 },
		stk1 = stack(1, 0.34),
		stk2 = stack(2, 0.34),
		stk3 = stack(3, 0.34),
		stk4 = stack(4, 0.34),
		stk1_boss = stack(1, 0.6),
		stk2_boss = stack(2, 0.6),
		stk3_boss = stack(3, 0.6),
		stk4_boss = stack(4, 0.6),
		pop1 = { { "fly", "PapFlower", P.pop(1, 0.52, { turn = 1 }) }, seconds = 0.3 },
		pop2 = { { "fly", "PapFlower", P.pop(1, 0.64, { turn = 1 }) }, seconds = 0.3 },
		pop3 = { { "fly", "PapFlower", P.pop(1, 0.76, { turn = 1 }) }, seconds = 0.3 },
		pop4 = { { "fly", "PapFlower", P.pop(1, 0.88, { turn = 1 }) }, seconds = 0.3 },
		bloom = {
			{
				"bloom",
				"PapBloom",
				keys({
					{ 0, { y = 0.03, s = 0.2, sy = 1.8 } },
					{ 0.4, { yaw = 0.3, s = 1, sy = 1 }, "back" },
					{ 1, { yaw = 0.5 }, "line" },
				}, 0.08, 0.7),
				GROUND,
			},
			seconds = 0.6,
			fx = "rise",
		},
		bloom_victim = { { "flower", "PapFlower", P.pop(0.4, 0.95, { turn = 1, z = -0.6 }) }, seconds = 0.35 },
		venom = {
			{ "bloom", "PapBloom", P.pop(0.03, 0.6, { turn = 0.5 }), GROUND },
			{ "petals", "PapPetals", P.spread(1.6, 0.3, 0.7, { turn = 2 }), GROUND },
			seconds = 1,
		},
		numb = {
			{
				"petals",
				"PapPetals",
				keys(
					{ { 0, { y = 1, s = 0.9 } }, { 0.15, { yaw = 1, s = 0.55 }, "back" }, { 1, { yaw = 6 }, "line" } },
					0.05,
					0.85
				),
				{ anchor = "enemy" },
			},
			{
				"flower",
				"PapFlower",
				keys(
					{ { 0, { y = 2.6, s = 0.2 } }, { 0.15, { s = 0.6 }, "back" }, { 1, { roll = 1 }, "line" } },
					0.05,
					0.85
				),
				{ anchor = "enemy" },
			},
			seconds = 1.5,
			at = 0.12,
		},
		-- Ultimate: a giant lotus opens under the die, a small one keeps every victim asleep.
		nightbloom = {
			{
				"bloom",
				"PapBloom",
				keys({
					{ 0, { y = FLOOR, s = 0.3, sy = 2.4 } },
					{ 0.4, { yaw = 0.4, s = 1.45, sy = 1.3 }, "back" },
					{ 1, { yaw = 0.8, s = 1.5 }, "line" },
				}, 0.08, 0.72),
			},
			{ "petals", "PapPetals", P.spread(2, 0.4, 1.8, { at = 0.2, turn = 2 }) },
			{ "fly", "PapFly", P.rise(1, 5, 1.2, { turn = 1 }) },
			seconds = 0.9,
		},
		nightbloom_victim = {
			{ "bloom", "PapBloom", hover({ y = 0.03, s = 0.5 }, {}), GROUND },
			{ "fly", "PapFly", fly(1.8, 2.2, 0.34, 1, 0), { anchor = "enemy" } },
			loop = true,
			seconds = 1,
		},
		status = {
			start = { { "petals", "PapPetals", P.pull(0.2, 0.9, 0.5, { turn = 1 }) }, seconds = 0.3, fx = "pull" },
			loop = {
				{ "petals", "PapPetals", hover({ y = 0, s = 0.45 }, { turn = 1 }), { anchor = "enemy" } },
				loop = true,
				seconds = 1,
			},
			stop = { { "petals", "PapPetals", P.spread(0.2, 0.45, 0.8, { turn = 0.5 }) }, seconds = 0.25, fx = "none" },
		},
	},
})
