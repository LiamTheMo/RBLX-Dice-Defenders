--!strict
-- L11 Framelock: a film ring and its reel; frames that lock, after-images, an unrolling film, lightning cuts, one giant still
-- (props: tools/dice_props/L11.py, mockups: Assets/Models/Dice/_overhaul_v3/W4/L11_Framelock/vfx_concept*.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- After-image of the die that slides away to the viewer's right.
local function image(n: number): P.Motion
	return keys({
		{ 0, { s = 1, a = 0.6 - 0.14 * n } },
		{ 0.5, { x = -2.1 * n, z = 0.3 * n, s = 1 - 0.07 * n } },
		{ 1, { x = -2.5 * n } },
	}, 0.1, 0.3)
end
-- One of three frames that snaps shut round the die.
local function lock(yaw: number): P.Motion
	return function(t)
		local u = P.out(P.span(t, 0, 0.35))
		local r = 7 - 3.4 * u
		return {
			x = -r * math.sin(yaw),
			z = -r * math.cos(yaw),
			y = 1.6,
			yaw = yaw,
			lean = 0,
			s = 0.95,
			a = P.fade(t, 0.1, 0.72),
		}
	end
end

return PropBuild.die({
	id = "L11",
	name = "Framelock",
	palette = { cool = "#0B4A7A", hot = "#E6FCFF", mid = "#4FC3F7" },
	moveBeats = {
		doubletake = { 5 },
		freezeframe = { 7, 8 },
		jumpcut = { 6 },
		reel = { 3 },
		rush = { 2 },
		still = { 1 },
		sync = { 4 },
	},
	fx = { chip = "CrystalShard", star = "Star4", mote = "Sparkle4" },
	ability = { "still", "rush", "reel", "sync", "doubletake", "jumpcut", "freeze_clap", "freeze_wall" },
	beats = {
		idle = {
			{ "film", "FilmLoop", hover({ y = -0.5, s = 0.92 }, { laps = 1, nod = 0.05 }) },
			{ "reel", "FilmReel", hover({ y = 2.6, z = 2.4, lean = 0.2, s = 1.05 }, { spin = 2, bob = 0.08 }) },
			seconds = 8,
		},
		summon = {
			{ "frame_a", "FilmFrame", lock(math.pi) },
			{ "frame_b", "FilmFrame", lock(math.pi / 3 + 0.25) },
			{ "frame_c", "FilmFrame", lock(-math.pi / 3 - 0.25) },
			{ "ticks", "FilmTicks", P.spread(FLOOR, 0.2, 0.95, { at = 0.3, turn = 1 }) },
			seconds = 1.1,
			at = 0.33,
		},
		-- The clapperboard snaps shut over the die.
		merge = {
			{
				"board",
				"FilmClap",
				keys(
					{ { 0, { y = FLOOR - 2, z = -0.2, s = 0.9 } }, { 0.25, { y = FLOOR }, "back" }, { 1, {}, "line" } },
					0.1,
					0.75
				),
			},
			{
				"arm",
				"FilmArm",
				keys({
					{ 0, { x = 3.24, y = FLOOR + 3.55, z = -0.2, roll = -0.8, s = 0.9 } },
					{ 0.25, { y = FLOOR + 5.55 }, "back" },
					{ 0.35, { roll = -0.95 } },
					{ 0.46, { roll = 0 }, "in" },
					{ 1, {}, "line" },
				}, 0.1, 0.75),
			},
			{
				"shards",
				"FilmShards",
				keys({ { 0.44, { y = 3.6, z = -1, lean = 0.4, s = 0.15 } }, { 1, { s = 0.72 } } }, 0.08, 0.45),
			},
			seconds = 1,
			at = 0.46,
			y = 3.4,
		},
		flight = {
			{ "frame", "FilmFrame", P.shot(0.5, 9), { ribbon = { 0.8, 0.16 } } },
			seconds = 0.32,
			kind = "aim",
		},
		hit = {
			{
				"cut",
				"FilmCut",
				keys(
					{ { 0, { y = 0.7, z = -1.8, lean = 0.5, s = 0.18 } }, { 0.4, { s = 0.42 } }, { 1, { s = 0.46 } } },
					0.08,
					0.4
				),
			},
			seconds = 0.35,
		},
		still = {
			{ "ice", "FilmIce", P.rise(-1.5, 0, 0.92), GROUND },
			{
				"frame",
				"FilmFrame",
				keys({
					{ 0, { y = 5, z = -2, lean = 0.3, s = 0.6 } },
					{ 0.3, { y = 1.9, s = 1.2 }, "in" },
					{ 1, {}, "line" },
				}, 0.08, 0.75),
				GROUND,
			},
			seconds = 0.8,
			at = 0.28,
		},
		rush = {
			{ "image_a", "FilmGhost", image(1) },
			{ "image_b", "FilmGhost", image(2) },
			seconds = 0.45,
		},
		reel = {
			{
				"roll",
				"FilmRoll",
				keys(
					{ { 0, { y = 0.8, z = -1, s = 0.9, sz = 0.1 } }, { 0.55, { sz = 1 } }, { 1, { z = -5 }, "in" } },
					0.06,
					0.72
				),
			},
			{
				"reel",
				"FilmReel",
				keys({
					{ 0, { y = 0.9, z = -1, yaw = math.pi / 2, s = 0.75 } },
					{ 0.55, { z = -17, roll = 0 } },
					{ 1, { z = -20, s = 0.6 }, "line" },
				}, 0.06, 0.72),
			},
			seconds = 0.7,
			kind = "lane",
		},
		sync = {
			{
				"ticks",
				"FilmTicks",
				keys({
					{ 0, { y = FLOOR, s = 0.4 } },
					{ 0.35, { yaw = 1.05, s = 1.5 }, "back" },
					{ 1, { yaw = 2.1, s = 1.55 }, "line" },
				}, 0.1, 0.7),
			},
			{ "image", "FilmGhost", keys({ { 0.2, { s = 1.05, a = 0.6 } }, { 1, { y = 2.4, s = 1.15 } } }, 0.1, 0.4) },
			seconds = 0.9,
			fx = "rise",
		},
		doubletake = {
			{
				"frame",
				"FilmFrame",
				keys({
					{ 0, { x = 0.9, y = 1.1, z = -1.2, lean = 0.4, s = 0.35, a = 0.8 } },
					{ 1, { x = -0.9, s = 0.62 } },
				}, 0.08, 0.5),
			},
			{ "cut", "FilmCut", P.pop(0.8, 0.45, { at = 0.2, z = -1.5, lean = 0.5 }) },
			seconds = 0.4,
		},
		jumpcut = {
			{
				"cut",
				"FilmCut",
				keys({
					{ 0, { x = 1.8, y = 1.8, z = -1.2, lean = 0.5, s = 0.4 } },
					{ 0.25, { x = 0, y = 1, s = 1 } },
					{ 1, { x = -0.5, y = 0.7, s = 1.08 }, "line" },
				}, 0.06, 0.45),
			},
			seconds = 0.45,
		},
		-- Tap: clap, then one giant frame holds the lane and breaks.
		freeze_clap = {
			{
				"board",
				"FilmClap",
				keys(
					{ { 0, { y = FLOOR - 2, z = -0.2, s = 1.1 } }, { 0.25, { y = FLOOR }, "back" }, { 1, {}, "line" } },
					0.1,
					0.75
				),
			},
			{
				"arm",
				"FilmArm",
				keys({
					{ 0, { x = 3.96, y = FLOOR + 4.8, z = -0.2, roll = -0.8, s = 1.1 } },
					{ 0.25, { y = FLOOR + 6.8 }, "back" },
					{ 0.4, { roll = -1.05 } },
					{ 0.55, { roll = 0 }, "in" },
					{ 1, {}, "line" },
				}, 0.1, 0.75),
			},
			seconds = 0.8,
			at = 0.55,
			y = 4,
		},
		freeze_wall = {
			{
				"wall",
				"FilmWall",
				keys({
					{ 0, { y = 14, z = -1, lean = 0.7, s = 1.2 } },
					{ 0.2, { y = 3.4, s = 1.45 }, "in" },
					{ 0.75, {}, "line" },
					{ 1, { s = 1.7 } },
				}, 0.06, 0.78),
				GROUND,
			},
			{ "ice", "FilmIce", P.rise(-3, 0, 1.6, { at = 0.18 }), GROUND },
			{ "ticks", "FilmTicks", P.spread(0.1, 0.4, 1.9, { at = 0.15, turn = 0.3 }), GROUND },
			{
				"shards",
				"FilmShards",
				keys({ { 0.72, { y = 3.6, z = -2, lean = 0.7, s = 0.3 } }, { 1, { s = 1.6 } } }, 0.08, 0.5),
				GROUND,
			},
			seconds = 1.8,
			at = 0.72,
			y = 3,
		},
	},
})
