--!strict
-- S05 Soulbound: crossed katanas in a silver vow ring, the veiled queen who rises behind the die, her claws, a field of planted swords
-- (props: tools/dice_props/S05.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/S05_Soulbound/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }
local UP, DOWN = -1.2, math.pi -- lean that stands the floor ring up; roll that turns a blade point down

-- The queen comes out of the floor behind the die, hangs and reaches over it.
local function queen(s: number, at: number?): P.Motion
	local t = at or 0
	return keys({
		{ t, { y = FLOOR - 6, z = 2.2, s = s * 0.8 } },
		{ t + (1 - t) * 0.4, { y = FLOOR + 0.6, s = s }, "back" },
		{ t + (1 - t) * 0.75, { y = FLOOR + 0.9, lean = -0.12 }, "inout" },
		{ 1, { y = FLOOR + 1.6, s = s * 1.05 }, "line" },
	}, 0.1, 0.78)
end
local function falling(x: number, z: number, at: number, s: number): P.Motion
	return keys({
		{ at, { x = x + 0.8, y = 11, z = z, roll = DOWN - 0.12, s = s } },
		{ at + 0.4, { x = x, y = 3.2 * s, roll = DOWN }, "in" },
		{ at + 0.5, { y = 3.4 * s } },
		{ 1, {}, "line" },
	}, 0.06, 0.78)
end

return PropBuild.die({
	id = "S05",
	name = "Soulbound",
	palette = { cool = "#5B2FA8", hot = "#FBF6FF", mid = "#B48CFF" },
	moveBeats = {
		blades = { 5 },
		borrow = { 4 },
		claw = { 3 },
		purelove = { 7, 8, 9 },
		queen = { 1, 2 },
		vowfield = { 6 },
	},
	fx = { chip = "Chip", star = "Star4", mote = "Sparkle4" },
	ability = {
		"queen_rise",
		"queen_strike",
		"claw",
		"borrow",
		"blades",
		"vowfield",
		"love_queen",
		"love_beam",
		"love_hit",
	},
	beats = {
		idle = {
			{ "halo", "SoulHalo", hover({ y = 2.2, z = 2.1, lean = UP, s = 0.92 }, { bob = 0.12 }) },
			{
				"katana_a",
				"SoulKatana",
				hover(
					{ x = 2.5, y = 2.5, z = 1.6, lean = 0.1, roll = 0.8, s = 0.84, sx = 1.5 },
					{ bob = 0.12, rock = 0.04 }
				),
			},
			{
				"katana_b",
				"SoulKatana",
				hover(
					{ x = -2.5, y = 2.5, z = 1.9, lean = 0.1, roll = -0.8, s = 0.84, sx = 1.5 },
					{ bob = 0.12, rock = -0.04 }
				),
			},
			{ "floor", "SoulFloor", hover({ y = FLOOR, s = 0.86 }, { laps = 1 }) },
			seconds = 8,
		},
		summon = {
			{ "queen", "SoulQueen", queen(0.86) },
			{ "halo", "SoulHalo", P.spread(FLOOR, 0.2, 1.15, { turn = 1 }) },
			{ "floor", "SoulFloor", P.spread(FLOOR, 0.1, 0.95, { at = 0.3 }) },
			seconds = 1.6,
		},
		-- The two halves of the ring close, one blade seals them.
		merge = (function()
			local l, r = P.pair("SoulHaloL", "SoulHaloR", function(side)
				return keys({
					{ 0, { x = side * 3.4, y = 1, z = 1.2, lean = 0.3, roll = side * 0.7, s = 0.9 } },
					{ 0.45, { x = 0, roll = 0 }, "in" },
					{ 1, { y = 1.4, s = 1.05 }, "line" },
				}, 0.1, 0.7)
			end)
			return {
				l,
				r,
				{
					"katana",
					"SoulKatana",
					keys({
						{ 0.3, { y = 11, z = -1.6, lean = 0.2, roll = DOWN + 0.25, s = 1.15 } },
						{ 0.5, { y = 3.2 }, "in" },
						{ 1, { y = 3 }, "line" },
					}, 0.06, 0.6),
				},
				{ "floor", "SoulFloor", P.spread(FLOOR, 0.3, 1.1, { at = 0.45 }) },
				seconds = 0.95,
				at = 0.48,
			}
		end)(),
		flight = {
			{ "katana", "SoulKatana", P.shot(0.6, 0, { pitch = -math.pi / 2 }), { ribbon = { 0.9, 0.2 } } },
			seconds = 0.4,
			kind = "aim",
		},
		hit = {
			{
				"slash",
				"SoulSlash",
				keys(
					{ { 0, { y = 0.7, z = -1.8, lean = 0.5, s = 0.25 } }, { 0.4, { s = 0.5 } }, { 1, { s = 0.55 } } },
					0.08,
					0.4
				),
			},
			seconds = 0.4,
		},
		-- Tap from pip 1: she arrives over the die, both arms open; then her claws close on the strongest enemy.
		queen_rise = {
			{ "queen", "SoulQueen", queen(1.25) },
			{
				"halo",
				"SoulHalo",
				keys({
					{ 0.15, { y = 4.5, z = 3.4, lean = UP, s = 0.3 } },
					{ 0.5, { y = 6.4, s = 1.5 }, "back" },
					{ 1, { y = 7.2, yaw = 0.4 }, "line" },
				}, 0.1, 0.75),
			},
			{ "floor", "SoulFloor", P.spread(FLOOR, 0.2, 1.7, { turn = 0.8 }) },
			seconds = 1.7,
			fx = "rise",
		},
		queen_strike = {
			{
				"claw_a",
				"SoulClaw",
				keys({
					{ 0, { x = 5, y = 9.4, z = 2, yaw = 0.9, pitch = -0.6, s = 0.5 } },
					{ 0.4, { x = 0.9, y = 4, z = 0, s = 0.85 }, "in" },
					{ 1, { x = 0.3, y = 3.2, pitch = -0.9 }, "line" },
				}, 0.1, 0.65),
				GROUND,
			},
			{
				"claw_b",
				"SoulClaw",
				keys({
					{ 0.12, { x = -5, y = 9.4, z = 2, yaw = -0.9, pitch = -0.6, s = 0.5 } },
					{ 0.52, { x = -0.9, y = 4, z = 0, s = 0.85 }, "in" },
					{ 1, { x = -0.3, y = 3.2, pitch = -0.9 }, "line" },
				}, 0.1, 0.65),
				GROUND,
			},
			{ "slash", "SoulSlash", P.pop(3.4, 1.5, { at = 0.45, z = -1.6, lean = 0.5 }), GROUND },
			{ "floor", "SoulFloor", P.spread(0.05, 0.2, 1.2, { at = 0.4 }), GROUND },
			seconds = 1,
			at = 0.42,
		},
		claw = {
			{
				"claw",
				"SoulClaw",
				keys({
					{ 0, { x = 4, y = 5, z = 2, yaw = 0.9, pitch = -0.5, s = 0.35 } },
					{ 0.45, { x = 0.6, y = 1.2, z = 0, s = 0.6 }, "in" },
					{ 1, { x = -0.4, y = 0.4 }, "line" },
				}, 0.1, 0.65),
			},
			{ "slash", "SoulSlash", P.pop(0.8, 0.95, { at = 0.4, z = -1.2, lean = 0.5 }) },
			seconds = 0.6,
			at = 0.4,
		},
		-- The borrowed move: a glass copy of the neighbour stands in the ring for a moment.
		borrow = {
			{
				"glass",
				"SoulGlass",
				keys({
					{ 0, { y = 0.4, z = -0.4, s = 0.5, a = 0.65 } },
					{ 0.4, { y = 1.6, yaw = 0.6, s = 1.12 }, "back" },
					{ 1, { y = 3.4, yaw = 1.5, s = 0.9 }, "in" },
				}, 0.15, 0.55),
			},
			{ "halo", "SoulHalo", P.spread(FLOOR, 1.3, 0.75, { turn = 1.2 }) },
			seconds = 0.8,
			fx = "rise",
		},
		blades = {
			{ "katana", "SoulKatana", falling(0, -0.6, 0, 0.85) },
			{ "slash", "SoulSlash", P.pop(0.6, 0.6, { at = 0.4, z = -1.2, lean = 0.5 }) },
			seconds = 0.6,
			at = 0.4,
		},
		vowfield = {
			{
				"field",
				"SoulField",
				keys(
					{ { 0, { y = 9, s = 1.05 } }, { 0.3, { y = 0 }, "in" }, { 0.8, {} }, { 1, { y = -0.4 }, "line" } },
					0.08,
					0.8
				),
				GROUND,
			},
			{ "floor", "SoulFloor", P.spread(0.05, 0.4, 1.9, { at = 0.25, turn = 0.5 }), GROUND },
			seconds = 1.4,
			at = 0.3,
			fx = "rise",
		},
		-- Capstone: she takes the die in her arms, the ring opens and the beam runs the whole lane.
		love_queen = {
			{ "queen", "SoulQueen", queen(1.1) },
			{
				"halo",
				"SoulHalo",
				keys({
					{ 0.1, { y = 1, z = 1.4, lean = UP, s = 1.6 } },
					{ 0.6, { yaw = 0, s = 0.8 }, "in" },
					{ 1, { s = 1.3 } },
				}, 0.12, 0.7),
			},
			seconds = 1.4,
			fx = "pull",
		},
		love_beam = {
			{
				"beam",
				"SoulBeam",
				keys({
					{ 0, { y = 0.8, z = -1.4, s = 0.9, sx = 0.3, sy = 0.3, sz = 0.15 } },
					{ 0.3, { sx = 1, sy = 1, sz = 1.05 }, "out" },
					{ 0.8, { sx = 0.85, sy = 0.85, roll = 0.5 }, "line" },
					{ 1, { sx = 0.1, sy = 0.1 }, "in" },
				}, 0.06, 0.88),
			},
			{
				"halo",
				"SoulHalo",
				keys({
					{ 0, { y = 0.8, z = -2.2, lean = -math.pi / 2, s = 0.4 } },
					{ 0.4, { s = 0.9 }, "back" },
					{ 1, { yaw = 0, s = 1.1 }, "line" },
				}, 0.08, 0.7),
			},
			seconds = 0.9,
			kind = "lane",
		},
		love_hit = {
			{ "slash", "SoulSlash", P.pop(3.2, 0.9, { z = -1, lean = 0.5 }), GROUND },
			{ "floor", "SoulFloor", P.spread(0.05, 0.1, 0.5), GROUND },
			seconds = 0.5,
		},
	},
})
