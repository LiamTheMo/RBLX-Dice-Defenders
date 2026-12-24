--!strict
-- L01 Carapax: golden mandibles that snap shut, horn crown, closed shell, drill stinger, insect wings and a ring of claws
-- (props: tools/dice_props/L01.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/L01_Carapax/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- Both mandibles: side = 1 on the viewer's left.
local function mandibles(pose, opts: any?)
	return P.pair("CrpMandR", "CrpMandL", pose, opts)
end
local function bite(y: number, s: number, open: number)
	return function(side: number)
		return keys({
			{ 0, { x = side * open, y = y + 0.6, z = -0.4, roll = side * 0.5, s = s * 0.7 } },
			{ 0.3, { x = side * open * 1.1, y = y, roll = side * 0.65, s = s } },
			{ 0.5, { x = side * open * 0.55, roll = -side * 0.12 }, "in" },
			{ 1, { x = side * open * 0.6, roll = 0 }, "line" },
		}, 0.08, 0.7)
	end
end
-- Point down the shot; turns round its own axis.
local function drill(s: number, spin: number)
	return keys(
		{
			{ 0, { lean = math.pi / 2, s = s * 0.6 } },
			{ 0.2, { s = s, yaw = spin * 0.2 } },
			{ 1, { yaw = spin }, "line" },
		},
		0.05,
		0.999
	)
end
local function bury(tip: number, s: number, from: number)
	return keys({
		{ 0, { y = tip + 3.9 * s + from, s = s } },
		{ 0.35, { y = tip + 3.9 * s, yaw = 5 }, "in" },
		{ 0.8, { y = tip + 3.5 * s, yaw = 9 }, "line" },
		{ 1, { y = tip + 3.2 * s } },
	}, 0.08, 0.75)
end
local function flap(y: number, s: number, at: number)
	return keys({
		{ at, { y = y, z = 1.4, s = s * 0.3, sx = 0.4 } },
		{ at + 0.25, { s = s, sx = 1 }, "back" },
		{ at + 0.4, { sx = 0.6, lean = 0.3 } },
		{ at + 0.55, { sx = 1.05, lean = -0.1 } },
		{ 1, { y = y + 0.8, sx = 0.9 } },
	}, 0.08, 0.7)
end

return PropBuild.die({
	id = "L01",
	name = "Carapax",
	palette = { cool = "#7C2836", hot = "#FFE9A6", mid = "#F6C344" },
	muzzleOffset = { 0, 2.55, 1.87 },
	moveBeats = {
		apex = { 8, 9, 10, 11 },
		brood = { 5, 6 },
		brood2 = { 5, 6 },
		dive = { 1 },
		feast = { 12 },
		gorge = { 2 },
		gorgebrute = { 3 },
		molt = { 4 },
		wingslash = { 7 },
	},
	fx = { chip = "Ember", star = "StarBurst", mote = "Sparkle4" },
	ability = {
		"dive",
		"gorge",
		"gorgebrute",
		"molt",
		"brood",
		"brood_drop",
		"wingslash",
		"apex",
		"apex_burst",
		"apex_aura",
		"apex_impact",
		"feast",
	},
	beats = {
		idle = {
			{
				"jaw_l",
				"CrpMandR",
				hover({ x = 2.7, y = 0.1, z = -0.2, s = 0.8 }, { bob = 0.12, rock = 0.13, beats = 3 }),
			},
			{
				"jaw_r",
				"CrpMandL",
				hover({ x = -2.7, y = 0.1, z = -0.2, s = 0.8 }, { bob = 0.12, rock = -0.13, beats = 3 }),
			},
			seconds = 6,
		},
		-- The horn crown opens like a flower, the mandibles rise out of it.
		summon = {
			{
				"crown",
				"CrpCrown",
				keys({
					{ 0, { y = FLOOR, s = 0.45, sy = 1.7 } },
					{ 0.45, { s = 1.05, sy = 1, yaw = 0.8 }, "back" },
					{ 1, { y = FLOOR - 0.3, yaw = 1 } },
				}),
			},
			{
				"jaw_l",
				"CrpMandR",
				keys({
					{ 0.3, { x = 1.6, y = -1.8, s = 0.4 } },
					{ 0.7, { x = 2.9, y = 0.4, roll = 0.4, s = 1 }, "back" },
					{ 1, { x = 2.7, y = 0.1, roll = 0, s = 0.8 } },
				}),
			},
			{
				"jaw_r",
				"CrpMandL",
				keys({
					{ 0.3, { x = -1.6, y = -1.8, s = 0.4 } },
					{ 0.7, { x = -2.9, y = 0.4, roll = -0.4, s = 1 }, "back" },
					{ 1, { x = -2.7, y = 0.1, roll = 0, s = 0.8 } },
				}),
			},
			seconds = 1.1,
		},
		-- The shell closes round the die and bursts open.
		merge = {
			{
				"shell",
				"CrpShell",
				keys(
					{
						{ 0, { s = 2.1, yaw = -1.4 } },
						{ 0.45, { s = 1.22, yaw = 0 }, "in" },
						{ 0.6, { s = 1.28 } },
						{ 1, { s = 2.3 }, "in" },
					},
					0.25,
					0.65
				),
			},
			{ "crown", "CrpCrown", P.spread(FLOOR, 0.7, 1.3, { at = 0.45, turn = 0.6 }) },
			seconds = 0.9,
		},
		flight = { { "drill", "CrpStinger", drill(0.52, 9) }, seconds = 0.4, kind = "aim" },
		hit = { { "sting", "CrpStinger", bury(0.4, 0.34, 1.6) }, seconds = 0.4 },
		dive = {
			{ "sting", "CrpStinger", bury(0, 0.95, 6) },
			{ "ring", "CrpRing", P.spread(0, 0.1, 0.55, { at = 0.35 }) },
			seconds = 0.6,
			at = 0.35,
		},
		gorge = (function()
			local l, r = mandibles(bite(0.6, 1.05, 3.2))
			return { l, r, seconds = 0.5, at = 0.5 }
		end)(),
		gorgebrute = {
			{
				"arch",
				"CrpArch",
				keys({
					{ 0, { y = 4.5, z = -0.6, s = 0.6 } },
					{ 0.35, { y = 2.4, s = 1.1 }, "back" },
					{ 0.6, { sx = 0.82 }, "in" },
					{ 1, { y = 2.7, sx = 1 } },
				}),
			},
			seconds = 0.7,
			at = 0.55,
		},
		molt = {
			{
				"shell",
				"CrpShell",
				keys(
					{ { 0, { s = 1.2 } }, { 0.35, { s = 1.15, yaw = 0.2 } }, { 1, { s = 2.2, yaw = 0.8 } } },
					0.1,
					0.4
				),
			},
			seconds = 0.5,
			at = 0.35,
		},
		brood = {
			{ "ring", "CrpRing", P.rise(FLOOR - 1.5, FLOOR, 0.95, { turn = 1.2 }) },
			{ "crown", "CrpCrown", P.spread(FLOOR, 0.3, 0.85, { at = 0.2, turn = -0.5 }) },
			seconds = 0.8,
			fx = "rise",
		},
		brood_drop = { { "crown", "CrpCrown", P.slam(FLOOR, 0.8, 4) }, seconds = 0.5, fx = "fall" },
		wingslash = {
			{ "wings", "CrpWings", flap(1.2, 0.62, 0) },
			{
				"jaw",
				"CrpMandL",
				keys(
					{
						{ 0, { x = -2.4, y = 2.2, z = -0.8, roll = -1.1, s = 0.7 } },
						{ 0.5, { x = 0.4, y = 0.6, roll = 0.5, s = 0.95 } },
						{ 1, { x = 1.2, y = 0.2, roll = 0.8 }, "line" },
					},
					0.08,
					0.5
				),
			},
			seconds = 0.5,
		},
		-- Ultimate: the queen's stinger comes down, wings and the great arch unfold over the die, claws shut round the victims.
		apex = {
			{ "sting", "CrpStinger", bury(0, 1.5, 10) },
			{ "ring", "CrpRing", P.spread(0, 0.1, 0.8, { at = 0.35, turn = 0.8 }) },
			seconds = 0.6,
			at = 0.35,
		},
		apex_burst = {
			{ "wings", "CrpWings", flap(1.8, 1.05, 0) },
			{ "crown", "CrpCrown", P.spread(FLOOR, 0.4, 1.4, { turn = 0.8 }) },
			seconds = 0.5,
		},
		apex_aura = {
			{ "arch", "CrpArch", hover({ y = 2.2, z = 1.7, s = 0.82 }, { bob = 0.15, nod = 0.05 }) },
			{ "ring", "CrpRing", hover({ y = FLOOR - 0.6, s = 0.95 }, { turn = 0.3 }) },
			loop = true,
			seconds = 2,
		},
		apex_impact = {
			{
				"ring",
				"CrpRing",
				keys({
					{ 0, { y = -2.6, s = 1.5 } },
					{ 0.35, { y = 0.05, yaw = 0.5 }, "back" },
					{ 0.65, { s = 1.05, yaw = 1 }, "in" },
					{ 1, { y = -0.8, yaw = 1.2 } },
				}),
				GROUND,
			},
			seconds = 0.8,
		},
		feast = (function()
			local l, r = mandibles(bite(0.5, 0.75, 2.4))
			return { l, r, seconds = 0.32, at = 0.45 }
		end)(),
	},
})
