--!strict
-- M08 Maelstrom: spirit orbs over a whirlpool, pale wisps, a curling wave, the shade hand, the funnel with the eye, the great spiral
-- (props: tools/dice_props/M08.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/M08_Maelstrom/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function orbAt(phase: number): P.Motion
	return hover({ y = 0.9, s = 1 }, { orbit = 3.4, laps = 1, tilt = 1.1, phase = phase })
end
-- A wisp climbs out of the pool on a spiral, its face leads.
local function climbing(phase: number, r: number, top: number, s: number): P.Motion
	return function(t)
		local a = phase + 5.2 * t
		return {
			x = -r * math.sin(a),
			z = -r * math.cos(a),
			y = FLOOR + (top - FLOOR) * P.out(t),
			yaw = a + math.pi / 2,
			pitch = 0.35,
			s = s * math.min(1, 0.3 + 2 * t),
			a = P.fade(t, 0.12, 0.75),
		}
	end
end
-- A wisp dives on the target from side `side`.
local function dive(side: number, at: number, s: number): P.Motion
	return keys({
		{ at, { x = side * 5, y = 4.5, z = 1.5, yaw = side * 1.1, pitch = -0.4, s = s * 0.5 } },
		{ at + 0.45, { x = side * 0.8, y = 1.2, z = -0.4, s = s }, "in" },
		{ 1, { x = -side * 1.8, y = 0.6, s = s * 0.6 }, "line" },
	}, 0.12, 0.65)
end

return PropBuild.die({
	id = "M08",
	name = "Maelstrom",
	palette = { cool = "#2A1270", hot = "#EBD9FF", mid = "#8A5CF0" },
	moveBeats = {
		absorb = { 1 },
		eye = { 7 },
		flow = { 2 },
		legion = { 6 },
		possess = { 5 },
		spiral = { 8, 9, 10 },
		swarm = { 3 },
		tide = { 4 },
	},
	fx = { chip = "PipWisp", star = "Star8", mote = "Sparkle4" },
	ability = {
		"absorb",
		"flow",
		"swarm",
		"tide",
		"possess",
		"legion",
		"eye",
		"spiral_gather",
		"spiral_drill",
		"spiral_burst",
	},
	beats = {
		idle = {
			{ "pool", "MaelPool", hover({ y = FLOOR, s = 0.92 }, { laps = 2 }) },
			{ "orb_a", "MaelOrb", orbAt(0) },
			{ "orb_b", "MaelOrb", orbAt(1 / 3) },
			{ "orb_c", "MaelOrb", orbAt(2 / 3) },
			seconds = 7,
		},
		summon = {
			{ "wisp_a", "MaelWisp", climbing(0, 3.2, 4.8, 0.95) },
			{ "wisp_b", "MaelWisp", climbing(2.1, 3.4, 3.2, 0.8) },
			{ "wisp_c", "MaelWisp", climbing(4.2, 3, 6, 0.85) },
			{ "pool", "MaelPool", P.spread(FLOOR, 0.2, 1.25, { turn = 5 }) },
			seconds = 1.4,
			at = 0.2,
		},
		-- Two orbs fall into one.
		merge = {
			{
				"orb_a",
				"MaelOrb",
				keys({
					{ 0, { x = 4.6, y = 2, z = -0.6, s = 1 } },
					{ 0.45, { x = 0.3, s = 1.1 }, "in" },
					{ 0.5, { s = 0.4 } },
				}, 0.12, 0.92),
			},
			{
				"orb_b",
				"MaelOrb",
				keys({
					{ 0, { x = -4.6, y = 2, z = -0.6, yaw = math.pi, s = 1 } },
					{ 0.45, { x = -0.3, s = 1.1 }, "in" },
					{ 0.5, { s = 0.4 } },
				}, 0.12, 0.92),
			},
			{
				"clash",
				"MaelClash",
				keys({
					{ 0.42, { y = 2, z = -0.8, lean = 0.5, s = 0.2 } },
					{ 0.62, { s = 1.1 }, "back" },
					{ 1, { roll = 0.5, s = 0.95 }, "line" },
				}, 0.06, 0.6),
			},
			{ "pool", "MaelPool", P.spread(FLOOR, 0.3, 1.25, { at = 0.4, turn = 2 }) },
			seconds = 0.95,
			at = 0.44,
		},
		flight = {
			{ "wisp", "MaelWisp", P.shot(0.62, 0), { ribbon = { 0.9, 0.2 } } },
			seconds = 0.45,
			kind = "aim",
		},
		hit = {
			{
				"clash",
				"MaelClash",
				keys({
					{ 0, { y = 0.7, z = -1.8, lean = 0.5, s = 0.12 } },
					{ 0.4, { roll = 0.4, s = 0.34 } },
					{ 1, { roll = 0.6, s = 0.38 } },
				}, 0.08, 0.4),
			},
			seconds = 0.4,
		},
		-- A fallen enemy's spirit is drawn into an orb over the die.
		absorb = {
			{
				"wisp",
				"MaelWisp",
				keys({
					{ 0, { x = -4.5, y = 4.6, z = -1, yaw = -math.pi / 2, s = 0.8 } },
					{ 0.7, { x = -0.4, y = 3.4, s = 0.25 }, "in" },
					{ 0.75, { s = 0.1 } },
				}, 0.15, 0.95),
			},
			{
				"clash",
				"MaelClash",
				keys({
					{ 0.1, { y = 3.4, z = -0.4, lean = 0.5, s = 0.2 } },
					{ 0.7, { roll = -1.2, s = 0.36 } },
					{ 0.8, { s = 0.62 }, "back" },
					{ 1, { s = 0.3 }, "in" },
				}, 0.1, 0.8),
			},
			seconds = 0.7,
			at = 0.6,
			y = 3.4,
			fx = "pull",
		},
		flow = {
			{
				"spiral",
				"MaelSpiral",
				keys({ { 0, { y = 1, z = -1, lean = 0.6, s = 0.2 } }, { 1, { roll = -3, s = 0.7 } } }, 0.1, 0.5),
			},
			seconds = 0.45,
		},
		swarm = {
			{ "wisp_a", "MaelWisp", dive(1, 0, 0.8) },
			{ "wisp_b", "MaelWisp", dive(-1, 0.18, 0.7) },
			seconds = 0.6,
			at = 0.4,
		},
		-- The wave rolls over the lane and drags everything together.
		tide = {
			{
				"wave",
				"MaelWave",
				keys({
					{ 0, { x = -9, y = -5, s = 1.1 } },
					{ 0.35, { x = -3.5, y = 0, s = 1.35 } },
					{ 0.8, { x = 4 }, "inout" },
					{ 1, { x = 6, y = -4, s = 1.2 }, "in" },
				}, 0.08, 0.85),
				GROUND,
			},
			{
				"pool",
				"MaelPool",
				keys({ { 0.2, { y = 0.1, s = 2.6 } }, { 1, { yaw = -7, s = 0.9 }, "in" } }, 0.15, 0.8),
				GROUND,
			},
			seconds = 1.5,
			at = 0.5,
			fx = "pull",
		},
		-- Boss arrives: the shade hand takes it by the head, the seal burns on.
		possess = {
			{
				"hand",
				"MaelHand",
				keys({
					{ 0, { y = 12.4, z = 0.8, s = 1.1 } },
					{ 0.35, { y = 4, s = 1.35 }, "in" },
					{ 0.45, { y = 4.4 } },
					{ 1, { y = 4 }, "line" },
				}, 0.08, 0.75),
				GROUND,
			},
			{ "seal", "MaelSpiral", P.pop(3.4, 1.2, { at = 0.35, z = -2.6, lean = 0.5, turn = 0 }), GROUND },
			{ "pool", "MaelPool", P.spread(0.05, 0.3, 1.25, { at = 0.25, turn = 4 }), GROUND },
			seconds = 1.5,
			at = 0.36,
		},
		legion = {
			{ "wisp_a", "MaelWisp", dive(-1, 0, 0.62) },
			{ "wisp_b", "MaelWisp", dive(1, 0.15, 0.62) },
			seconds = 0.5,
			at = 0.4,
		},
		eye = {
			{ "funnel", "MaelFunnel", hover({ y = 0, s = 1.15 }, { laps = 4 }), GROUND },
			{
				"eye",
				"MaelEye",
				hover({ y = 8.6, z = -1.2, lean = 0.6, s = 1.15 }, { bob = 0.35, rock = 0.06, beats = 2 }),
				GROUND,
			},
			{ "pool", "MaelPool", hover({ y = 0.05, s = 2.2 }, { laps = 3 }), GROUND },
			seconds = 6,
			loop = true,
		},
		-- Tap: every spirit held is wound up over the die and driven down the lane.
		spiral_gather = {
			{
				"orb",
				"MaelClash",
				keys({
					{ 0, { y = 3.6, z = -0.4, lean = 0.5, s = 0.2 } },
					{ 0.8, { roll = -4, s = 1.25 } },
					{ 1, { roll = -5, s = 0.3 }, "in" },
				}, 0.1, 0.9),
			},
			{ "wisp_a", "MaelWisp", climbing(0, 4.2, 4.4, 0.8) },
			{ "wisp_b", "MaelWisp", climbing(math.pi, 4.2, 4.4, 0.8) },
			{
				"pool",
				"MaelPool",
				keys({ { 0, { y = FLOOR, s = 1.7 } }, { 1, { yaw = 9, s = 0.7 }, "in" } }, 0.12, 0.8),
			},
			seconds = 0.9,
			fx = "pull",
		},
		spiral_drill = {
			{
				"drill",
				"MaelDrill",
				keys({
					{ 0, { y = 1.6, z = -1, s = 0.9, sx = 0.4, sy = 0.4, sz = 0.2 } },
					{ 0.35, { sx = 1, sy = 1, sz = 1, roll = -4 } },
					{ 1, { z = -5, roll = -13 }, "line" },
				}, 0.06, 0.8),
			},
			seconds = 1.1,
			kind = "lane",
		},
		spiral_burst = {
			{
				"clash",
				"MaelClash",
				keys({
					{ 0, { y = 3.4, z = -1, lean = 0.5, s = 0.4 } },
					{ 0.35, { s = 2.3 }, "back" },
					{ 1, { roll = 0.8, s = 2 }, "line" },
				}, 0.06, 0.5),
				GROUND,
			},
			{ "spiral", "MaelSpiral", P.spread(0.2, 0.6, 3, { lean = math.pi / 2, turn = 0 }), GROUND },
			{ "pool", "MaelPool", P.spread(0.05, 0.5, 2.4, { turn = 4 }), GROUND },
			seconds = 0.9,
			y = 2,
		},
	},
})
