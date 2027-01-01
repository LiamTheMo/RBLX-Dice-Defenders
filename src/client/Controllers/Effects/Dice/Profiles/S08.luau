--!strict
-- S08 King Gilga: the golden king in red and gold: a ring of royal swords and a flame crown, weapons out of round golden ripples, golden chains, a crimson
-- blade with three turning rings, a red storm (props: tools/dice_props/S08.py, GIL.py; Legends of Uruk, docs/EVENT_URUK.md).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function half(side: number)
	return keys({
		{ 0, { x = side * 5, y = 4.4, roll = side * 2.4, s = 0.6 } },
		{ 0.45, { x = side * 0.5, y = 2.4, roll = side * 0.78, s = 0.76 }, "in" },
		{ 0.6, { roll = side * 0.62 }, "back" },
		{ 1, { y = 3.6, s = 0.8 }, "line" },
	})
end

local LYING = 1.36 -- a ripple that lies in the air, seen from the match camera

-- A ripple opens high over the enemy; `at` = when the weapon leaves it.
local function ripple(at: number)
	return keys({
		{ 0, { y = 11.5, lean = LYING, s = 0.1 } },
		{ at * 0.55, { s = 0.72 }, "back" },
		{ at, { s = 0.66, roll = 0.2 } },
		{ at + 0.06, { s = 0.84 } },
		{ 0.78, { s = 0.7, roll = 0.7 } },
		{ 1, { s = 0.05 }, "in" },
	}, 0.06, 0.9)
end

-- Straight down out of it, point first: its point looks out, then it stands in the enemy.
local function weapon(at: number, y: number, s: number)
	return keys({
		{ at * 0.6, { y = 11.8, lean = math.pi, s = s * 0.5 } },
		{ at, { y = 10.6, s = s * 0.8 } },
		{ at + 0.13, { y = y, s = s }, "in" },
		{ at + 0.2, { y = y + 0.25 } },
		{ 1, { y = y + 0.1 }, "line" },
	}, 0.2, 0.76)
end

-- Open Treasury: every enemy gets a different one of his weapons.
local function treasure(mesh: string, y: number, s: number)
	return {
		{ "weapon", mesh, weapon(0.24, y, s), GROUND },
		{ "ripple", "GilRipple", ripple(0.24), GROUND },
		seconds = 0.95,
		at = 0.36,
		y = 1,
	}
end

-- Rings of light run out over the ground from `at` on.
local function wide(at: number, s: number, turn: number)
	return keys({
		{ at, { y = 0.12, lean = math.pi / 2, s = 0.3 } },
		{ at + 0.3, { s = s * 0.8, roll = turn * 0.6 } },
		{ 1, { s = s, roll = turn }, "line" },
	}, 0.08, 0.6)
end

return PropBuild.die({
	id = "S08",
	name = "King Gilga",
	palette = { cool = "#8E1020", hot = "#FFF4CF", mid = "#FFC02E" },
	moveBeats = { armory = { 9, 4 }, chains = { 1 }, crownfall = { 5 }, redstorm = { 3 }, treasury = { 2, 6, 7, 8 } },
	fx = { chip = "Chip", star = "Star8", mote = "Sparkle4" },
	ability = { "chains", "treasury", "redstorm", "armory", "crownfall", "mace", "spear", "bow", "gate" },
	beats = {
		idle = {
			{ "swords", "GilCage", hover({ y = FLOOR, s = 0.72 }, { laps = 1 }) },
			{ "crown", "GilCrown", hover({ y = 3.1, lean = 0.12, s = 0.66 }, { laps = -1, bob = 0.16, beats = 2 }) },
			seconds = 9,
		},
		-- A ripple opens over the board, his crown comes out of it; then his swords stand round him.
		summon = {
			{
				"crown",
				"GilCrown",
				keys({
					{ 0.12, { y = 8, lean = 0.3, s = 0.3 } },
					{ 0.32, { y = 1.9, lean = 0.05, s = 1.1 }, "in" },
					{ 0.42, { sy = 0.85 } },
					{ 0.56, { sy = 1 }, "back" },
					{ 1, { y = 3.1, s = 0.66, yaw = 0.8 } },
				}, 0.06, 0.8),
			},
			{ "swords", "GilCage", P.spread(FLOOR, 0.12, 0.72, { at = 0.3, turn = 1.2 }) },
			{
				"ripple",
				"GilRipple",
				keys({
					{ 0, { y = 8.6, lean = LYING, s = 0.1 } },
					{ 0.14, { s = 1.25 }, "back" },
					{ 0.6, { s = 1.1, roll = 0.8 } },
					{ 0.85, { s = 0.05 }, "in" },
				}, 0.06, 0.9),
			},
			{ "floor", "GilSeal", P.spread(FLOOR, 0.05, 0.62, { at = 0.3, turn = 0.8 }) },
			seconds = 1.6,
			at = 0.32,
		},
		-- Two royal swords cross over the die.
		merge = (function()
			local l, r = P.pair("GilSword", "GilSword", half)
			return {
				l,
				r,
				{ "floor", "GilSeal", P.spread(FLOOR, 0.1, 0.92, { at = 0.42, turn = 0.8 }) },
				seconds = 1.1,
			}
		end)(),
		flight = {
			{
				"sword",
				"GilSword",
				keys({
					{ 0, { lean = -math.pi / 2, s = 0.4 } },
					{ 0.2, { s = 0.72, yaw = 0.8 } },
					{ 1, { yaw = 4 }, "line" },
				}, 0.05, 0.999),
				{ ribbon = { 0.3, 0.2 } },
			},
			seconds = 0.42,
			kind = "aim",
		},
		hit = { { "coins", "GilCoins", P.spread(0, 0.06, 0.32, { lean = 0.4, turn = 0.8 }) }, seconds = 0.4 },
		-- Held while the zone stands: the great sword in the road, its chains pulled tight.
		chains = {
			{ "chains", "GilSnare", hover({ y = 0, s = 1.2 }, { turn = 0.04, beats = 6 }), GROUND },
			{ "floor", "GilRipple", hover({ y = 0.1, lean = math.pi / 2, s = 1.7 }, { spin = 1 }), GROUND },
			seconds = 4,
			loop = true,
		},
		-- Merge: a ripple over every enemy, and out of each another of his weapons.
		treasury = treasure("GilAxe", 3.7, 1.15),
		mace = treasure("GilMace", 4.4, 1.15),
		spear = treasure("GilSpear", 4.6, 1.15),
		bow = treasure("GilBow", 3.9, 1),
		-- Ultimate: the crimson blade stands in the road, broad red bands wind up round it, rings of light race out over the ground.
		redstorm = {
			{
				"blade",
				"GilBlade",
				keys({
					{ 0, { y = 34, lean = math.pi, s = 2.2 } },
					{ 0.34, { y = 8.6 }, "in" },
					{ 0.4, { y = 8 } },
					{ 0.86, { yaw = 0.5 }, "line" },
					{ 1, { y = 12, s = 2 }, "in" },
				}, 0.04, 0.86),
				GROUND,
			},
			{
				"storm",
				"GilStorm",
				keys({
					{ 0.34, { y = 0, s = 0.4, sy = 0.3 } },
					{ 0.56, { s = 1.45, sy = 1.35, yaw = 5 } },
					{ 1, { s = 1.75, sy = 1.3, yaw = 10 }, "line" },
				}, 0.06, 0.7),
				GROUND,
			},
			{ "ring1", "GilRipple", wide(0.34, 3.6, 2), GROUND },
			{ "ring2", "GilRipple", wide(0.5, 4.4, -2), GROUND },
			seconds = 2.1,
			at = 0.34,
			y = 2,
		},
		-- Evolution 1: a ripple stands up behind the die (gate); one long spear flies out of it for each of the front enemies.
		armory = {
			{
				"spear",
				"GilSpear",
				keys({
					{ 0, { lean = -math.pi / 2, s = 0.5 } },
					{ 0.25, { s = 1.1 } },
					{ 1, { yaw = 1.5 }, "line" },
				}, 0.05, 0.999),
				{ ribbon = { 0.35, 0.18 } },
			},
			seconds = 0.4,
			at = 0.96,
			kind = "aim",
		},
		gate = {
			{
				"ripple",
				"GilRipple",
				keys({
					{ 0, { y = 2.6, z = 1.6, lean = 0.45, s = 0.1 } },
					{ 0.2, { s = 1.2 }, "back" },
					{ 0.75, { s = 1.05, roll = 1.2 }, "line" },
					{ 1, { s = 0.05 }, "in" },
				}, 0.06, 0.9),
			},
			seconds = 0.9,
			at = 0.2,
			y = 2.4,
		},
		-- Evolution 2: a crown as wide as the road falls round the enemies.
		crownfall = {
			{ "crown", "GilCrown", P.slam(0.05, 3.1, 24, { turn = 0.4 }), GROUND },
			{ "ring", "GilRipple", wide(0.35, 3.4, 1.5), GROUND },
			seconds = 1.4,
			at = 0.35,
			y = 1,
		},
	},
})
