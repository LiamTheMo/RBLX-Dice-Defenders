--!strict
-- E01 Balion: shadow crystals on a floor seal, curved blades, jagged half shells, spike ring, coil and vortex
-- (props: tools/dice_props/E01.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/E01_Umbra/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function half(side: number)
	return keys({
		{ 0, { x = side * 3.4, y = 0.4, roll = -side * 0.5, s = 0.8 } },
		{ 0.45, { x = side * 0.5, y = 0.3, roll = 0, s = 1.05 }, "in" },
		{ 0.6, { x = side * 0.9 } },
		{ 1, { x = side * 1.2, s = 1.1 } },
	})
end

return PropBuild.die({
	id = "E01",
	name = "Balion",
	palette = { cool = "#331451", hot = "#E6CFFF", mid = "#C091F5" },
	moveBeats = { echo = { 1 }, extract = { 4, 5 }, rise = { 2 }, surge = { 3 } },
	fx = { chip = "W2ShardA", star = "Star4" },
	ability = { "echo", "rise", "surge", "extract", "extract_ring" },
	beats = {
		idle = {
			{ "one", "UmbGem", hover({ y = 1.9, s = 0.8 }, { orbit = 3.5, laps = 1, bob = 0.3, beats = 2 }) },
			{
				"two",
				"UmbGem",
				hover({ y = 0.4, s = 0.65 }, { orbit = 3.5, laps = 1, bob = 0.3, beats = 2, phase = 0.5 }),
			},
			{ "seal", "UmbSeal", hover({ y = FLOOR, s = 0.92 }, { turn = 0.35 }) },
			seconds = 6,
		},
		summon = {
			{ "blades", "UmbBlades", P.rise(-5, FLOOR, 1.05, { turn = 0.6 }) },
			{ "seal", "UmbSeal", P.spread(FLOOR, 0.2, 1.05, { turn = -0.8 }) },
			seconds = 1,
		},
		-- Two jagged shells snap shut, a crystal shoots up between them.
		merge = (function()
			local l, r = P.pair("UmbHalfR", "UmbHalfL", half)
			return { l, r, { "gem", "UmbGem", P.pop(3.6, 1.1, { at = 0.4, turn = 3 }) }, seconds = 0.9 }
		end)(),
		flight = { { "dart", "UmbDart", P.shot(0.8, 4) }, seconds = 0.4, kind = "aim" },
		hit = { { "ring", "UmbRing", P.spread(0.2, 0.1, 0.42, { lean = 0.9, turn = 2 }) }, seconds = 0.4 },
		-- The second blow: a shadow dart drops straight into the target.
		echo = {
			{
				"dart",
				"UmbDart",
				keys({
					{ 0, { y = 5.5, lean = -QUARTER, s = 1 } },
					{ 0.4, { y = 0.6, s = 1.2 }, "in" },
					{ 1, { y = 0, s = 1.1 } },
				}, 0.08, 0.6),
			},
			{ "seal", "UmbSeal", P.spread(-1.4, 0.1, 0.55, { at = 0.3, turn = 1 }) },
			seconds = 0.42,
			at = 0.4,
		},
		rise = {
			{ "spikes", "UmbSpikes", P.rise(-5, FLOOR, 1, { turn = 0.3 }) },
			{
				"knight",
				"MrgKnight",
				keys(
					{
						{ 0.1, { y = -3, lean = 0.35, s = 0.6 } },
						{ 0.4, { y = 2.1, s = 0.95 }, "back" },
						{ 0.85, {}, "line" },
						{ 1, { y = 2.7 } },
					},
					0.08,
					0.8
				),
			},
			seconds = 1.2,
			fx = "rise",
		},
		surge = {
			{
				"coil",
				"UmbCoil",
				keys({
					{ 0, { y = FLOOR - 1, s = 0.7 } },
					{ 0.5, { y = FLOOR, yaw = 3, s = 1 } },
					{ 1, { y = 0, yaw = 5, s = 1.15 }, "line" },
				}, 0.1, 0.65),
			},
			seconds = 0.52,
			fx = "rise",
		},
		extract = {
			{
				"vortex",
				"UmbVortex",
				keys({ { 0, { y = FLOOR, s = 1.5 } }, { 1, { yaw = -4, s = 0.75 }, "line" } }, 0.12, 0.7),
			},
			{ "gem", "UmbGem", P.rise(0, 4, 1.2, { at = 0.35, turn = 4 }) },
			seconds = 0.72,
			fx = "pull",
		},
		extract_ring = {
			{ "ring", "UmbRing", hover({ y = 0.4, s = 1.02 }, { laps = 1, bob = 0.15 }) },
			loop = true,
			seconds = 1.5,
		},
	},
})
