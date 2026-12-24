--!strict
-- L10 Massfall: two tilted orbits with moons, a star core that gathers rocks, meteors, the black horizon and a collapsing star
-- (props: tools/dice_props/L10.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/L10_Massfall/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- An orbit ring turns inside its own tilted plane (lean is applied after yaw).
local function orbit(lean: number, laps: number, s: number): P.Motion
	return hover({ y = 0.8, lean = lean, s = s }, { laps = laps })
end

return PropBuild.die({
	id = "L10",
	name = "Massfall",
	palette = { cool = "#7E1B40", hot = "#FFE4F4", mid = "#FF5C9C" },
	moveBeats = {
		accrete = { 2 },
		collapse = { 6, 7 },
		horizon = { 5 },
		impact = { 1 },
		orbit = { 4 },
		starfall = { 3 },
	},
	fx = { chip = "CrystalShard", star = "Star8", mote = "Sparkle4" },
	ability = { "impact", "accrete", "starfall", "orbit", "horizon", "collapse_gather", "collapse_star" },
	beats = {
		idle = {
			{ "orbit_a", "MassOrbit", orbit(0.45, 1, 0.98) },
			{ "orbit_b", "MassOrbit", orbit(-0.75, -1, 0.86) },
			seconds = 8,
		},
		-- The star core drops through the die's place, the floor plates lift.
		summon = {
			{
				"star",
				"MassStar",
				keys({
					{ 0, { y = 13, s = 0.9 } },
					{ 0.3, { y = 2, yaw = 2, s = 1.1 }, "in" },
					{ 0.5, { y = 4.4, yaw = 3 } },
					{ 1, { yaw = 5, s = 0.7 }, "line" },
				}, 0.05, 0.7),
			},
			{ "slabs", "MassSlabs", P.rise(FLOOR - 1.5, FLOOR, 1.05, { at = 0.28 }) },
			seconds = 1.2,
			at = 0.3,
		},
		merge = {
			{
				"star_a",
				"MassStar",
				keys({
					{ 0, { x = 5, y = 3, s = 0.6 } },
					{ 0.45, { x = 0.4, roll = 2, s = 0.8 }, "in" },
					{ 1, { x = 0, roll = 3, s = 1.05 } },
				}, 0.1, 0.65),
			},
			{
				"star_b",
				"MassStar",
				keys({
					{ 0, { x = -5, y = 3, s = 0.6 } },
					{ 0.45, { x = -0.4, roll = -2, s = 0.8 }, "in" },
					{ 0.55, { x = 0, s = 0.3 } },
				}, 0.1, 0.9),
			},
			{ "shock", "MassShock", P.spread(3, 0.15, 0.95, { at = 0.43 }) },
			seconds = 0.9,
			at = 0.45,
		},
		flight = {
			{ "comet", "MassComet", P.shot(0.55, 3), { ribbon = { 0.9, 0.2 } } },
			seconds = 0.45,
			kind = "aim",
		},
		hit = {
			{
				"star",
				"MassStar",
				keys({
					{ 0, { y = 0.7, z = -1.8, s = 0.12 } },
					{ 0.4, { roll = 0.6, s = 0.42 } },
					{ 1, { roll = 0.9, s = 0.46 } },
				}, 0.08, 0.4),
			},
			seconds = 0.4,
		},
		impact = {
			{ "crater", "MassCrater", P.rise(-0.8, 0, 0.6), GROUND },
			seconds = 0.5,
		},
		accrete = {
			{
				"rocks",
				"MassRocks",
				keys({
					{ 0, { y = 3.8, s = 1.25 } },
					{ 0.8, { yaw = 2.2, s = 0.3 }, "in" },
					{ 1, { yaw = 2.6, s = 0.12 } },
				}, 0.12, 0.85),
			},
			{
				"star",
				"MassStar",
				keys({
					{ 0, { y = 3.8, s = 0.3 } },
					{ 0.75, { yaw = 2, s = 0.45 }, "line" },
					{ 0.85, { s = 0.85 }, "back" },
					{ 1, { s = 0.6 } },
				}, 0.12, 0.85),
			},
			seconds = 0.7,
			at = 0.7,
			y = 3.8,
			fx = "pull",
		},
		starfall = {
			{
				"meteor",
				"MassMeteor",
				keys({
					{ 0, { x = 5, y = 18.4, roll = -0.3, s = 1 } },
					{ 0.42, { x = 0.3, y = 3, s = 1.15 }, "in" },
					{ 1, { y = 2.2, sy = 0.5 } },
				}, 0.06, 0.6),
				GROUND,
			},
			{ "crater", "MassCrater", P.rise(-1, 0, 1.1, { at = 0.4 }), GROUND },
			{ "shock", "MassShock", P.spread(0.1, 0.2, 0.8, { at = 0.4 }), GROUND },
			seconds = 0.9,
			at = 0.42,
		},
		orbit = {
			{
				"moon",
				"MassMoon",
				keys({
					{ 0, { x = 4, y = 3.4, z = 1.4, yaw = 1.1, pitch = -0.4, s = 0.6 } },
					{ 0.5, { x = 0.3, y = 0.9, z = -0.4, s = 0.85 }, "in" },
					{ 1, { x = -1.4, y = 0.4, s = 0.5 }, "line" },
				}, 0.1, 0.6),
			},
			seconds = 0.45,
			at = 0.4,
		},
		horizon = {
			{ "disc", "MassHorizon", hover({ y = 0.05, s = 1.5 }, { laps = 3 }), GROUND },
			{ "rocks", "MassRocks", hover({ y = 2, s = 1.5 }, { laps = 2, bob = 0.3 }), GROUND },
			seconds = 5,
			loop = true,
		},
		-- Tap: the mass over the die folds in, then a dark star opens on the lane and falls into a point.
		collapse_gather = {
			{
				"star",
				"MassStar",
				keys({
					{ 0, { y = 4, s = 0.5 } },
					{ 0.6, { yaw = 3, s = 1.5 }, "back" },
					{ 1, { yaw = 5, s = 0.1 }, "in" },
				}, 0.1, 0.92),
			},
			{
				"rocks",
				"MassRocks",
				keys({ { 0, { y = 4, s = 1.6 } }, { 1, { yaw = 4, s = 0.2 }, "in" } }, 0.12, 0.85),
			},
			seconds = 0.8,
			fx = "pull",
			y = 4,
		},
		collapse_star = {
			{
				"hole",
				"MassHole",
				keys({
					{ 0, { y = 5, lean = 0.2, s = 0.2 } },
					{ 0.35, { yaw = 1.5, s = 1.35 }, "back" },
					{ 0.7, { yaw = 3, s = 1.5 }, "line" },
					{ 0.78, { yaw = 3.4, s = 0.15 }, "in" },
					{ 0.82, { s = 0.1 } },
				}, 0.06, 0.94),
				GROUND,
			},
			{
				"slabs",
				"MassSlabs",
				keys({
					{ 0.1, { y = -0.6, s = 1 } },
					{ 0.7, { y = 1.6, yaw = 0.5, s = 1.7 } },
					{ 1, { y = -1, s = 1.8 }, "in" },
				}, 0.1, 0.8),
				GROUND,
			},
			{ "shock", "MassShock", P.spread(1.4, 0.2, 1.7, { at = 0.74 }), GROUND },
			seconds = 1.7,
			at = 0.76,
			y = 3,
		},
	},
})
