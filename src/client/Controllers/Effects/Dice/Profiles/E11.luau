--!strict
-- E11 Soulmold: soul flames and a twisting ribbon, clay column, two souls joining, soul comet, stitched floor, soul pyre and burst
-- (props: tools/dice_props/E11.py, mockup: Assets/Models/Dice/_overhaul_v3/W4/E11_Soulmold/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

-- Fraction of the enemy's max HP the server tore off (chunk / maxHp), clamped; 0 when either is missing.
local function chunkFraction(chunk: number?, maxHp: number?): number
	if chunk == nil or maxHp == nil or chunk <= 0 or maxHp <= 0 then
		return 0
	end
	return math.clamp(chunk / maxHp, 0, 1)
end

-- "-N%" for floating text: one decimal at most, nil for no chunk.
local function chunkText(frac: number?): string?
	if frac == nil or frac <= 0 then
		return nil
	end
	return ("-%s%%"):format(tostring(math.floor(frac * 1000 + 0.5) / 10))
end

-- Data for the caller's HP-bar ghost (own gui, never parented to the enemy); reduced motion flashes it 150 ms.
local function ghostFor(chunk: number?, maxHp: number?, reduced: boolean?): { [string]: any }?
	local frac = chunkFraction(chunk, maxHp)
	if frac <= 0 then
		return nil
	end
	return {
		fraction = frac,
		color = "#FFD0FF",
		drainMs = if reduced then 150 else 400,
		easing = if reduced then "linear" else "quadOut",
		sparks = not reduced,
	}
end

local function curl(side: number)
	return keys({
		{ 0, { x = side * 3.4, y = 3, s = 0.8 } },
		{ 0.42, { x = side * 0.2, y = 2.6, s = 1 }, "in" },
		{ 0.6, { x = side * 0.3 } },
		{ 1, { x = side * 0.7, y = 3.4, roll = -side * 0.5 } },
	})
end

return PropBuild.die({
	id = "E11",
	name = "Soulmold",
	palette = { cool = "#6A3CD0", hot = "#FFD0FF", mid = "#CD38FC" },
	muzzleOffset = { 0, 2.1, 0 },
	moveBeats = { remold = { 6, 7 }, stitch = { 4 }, touch = { 3 }, unmake = { 5 } },
	fx = { chip = "SoulWisp", star = "Star8" },
	ability = { "chunk", "windup", "touch", "stitch", "unmake", "remold", "remold_cast" },
	extra = {
		CHUNK_EVERY = 4,
		WINDUP_MS = 250,
		DRAIN_MS = 400,
		RESET_MS = 150,
		chunkFraction = chunkFraction,
		chunkText = chunkText,
		ghostFor = ghostFor,
	},
	beats = {
		idle = {
			{ "ribbon", "SmdRibbon", hover({ y = 0.2, s = 1.02 }, { laps = 1, bob = 0.15 }) },
			{ "one", "SmdSoul", hover({ y = 0.4, s = 0.72 }, { orbit = 3.6, laps = 1, bob = 0.3, beats = 2 }) },
			{
				"two",
				"SmdSoul",
				hover({ y = 0.4, s = 0.72 }, { orbit = 3.6, laps = 1, bob = 0.3, beats = 2, phase = 0.5 }),
			},
			seconds = 6,
		},
		summon = {
			{
				"column",
				"SmdColumn",
				keys({
					{ 0, { y = -5, s = 1 } },
					{ 0.4, { y = FLOOR, yaw = 2 }, "back" },
					{ 1, { y = FLOOR + 0.4, yaw = 5 }, "line" },
				}),
			},
			seconds = 1,
			fx = "rise",
		},
		merge = (function()
			local l, r = P.pair("SmdDropV", "SmdDropP", curl)
			return { l, r, { "burst", "SmdBurst", P.spread(1.6, 0.2, 0.8, { at = 0.42, turn = 1 }) }, seconds = 0.9 }
		end)(),
		flight = { { "comet", "SmdComet", P.shot(0.72, 3) }, seconds = 0.4, kind = "aim" },
		hit = { { "burst", "SmdBurst", P.spread(-0.6, 0.1, 0.4, { turn = 0.6 }) }, seconds = 0.4 },
		-- A piece of the soul is torn out; the label shows the share the server took.
		chunk = {
			{
				"soul",
				"SmdSoul",
				keys(
					{
						{ 0, { y = 0, s = 0.5 } },
						{ 0.3, { y = 1.6, s = 1.2 }, "back" },
						{ 1, { y = 4.4, yaw = 2.5, s = 0.9 } },
					},
					0.08,
					0.75
				),
				{ anchor = "enemy" },
			},
			{
				"ribbon",
				"SmdRibbon",
				keys(
					{ { 0, { y = 0, s = 0.35 } }, { 0.4, { yaw = 2, s = 0.65 } }, { 1, { y = 2.6, yaw = 5, s = 0.4 } } },
					0.08,
					0.7
				),
				{ anchor = "enemy" },
			},
			seconds = 0.8,
			add = { PropBuild.label("text", 600, nil, "#B845F0", "enemy") },
		},
		windup = { { "ribbon", "SmdRibbon", P.pull(0.2, 1.4, 0.8, { turn = 2 }) }, seconds = 0.25, fx = "pull" },
		touch = {
			{
				"column",
				"SmdColumn",
				keys(
					{
						{ 0, { y = -2, s = 0.9, sy = 0.2 } },
						{ 0.4, { yaw = 2.5, s = 0.78, sy = 0.95 }, "back" },
						{ 1, { yaw = 6 }, "line" },
					},
					0.08,
					0.75
				),
			},
			seconds = 0.92,
			fx = "rise",
		},
		stitch = {
			{
				"stitch",
				"SmdStitch",
				keys(
					{ { 0, { y = FLOOR, s = 1.1, sx = 0.1 } }, { 0.4, { sx = 1.1 }, "back" }, { 1, { sx = 1 } } },
					0.08,
					0.75
				),
			},
			seconds = 0.8,
		},
		unmake = {
			{
				"pyre",
				"SmdPyre",
				keys(
					{
						{ 0, { y = -2, s = 0.5, sy = 0.2 } },
						{ 0.35, { s = 0.72, sy = 1.1 }, "back" },
						{ 1, { y = -1.4, s = 0.8 }, "line" },
					},
					0.08,
					0.65
				),
			},
			seconds = 0.61,
			fx = "rise",
		},
		-- Ultimate: the soul pyre stands over the die, every victim is caught in spikes and ribbon.
		remold = {
			{
				"burst",
				"SmdBurst",
				keys(
					{
						{ 0, { y = -1.9, s = 0.3 } },
						{ 0.25, { yaw = 0.8, s = 0.95 }, "back" },
						{ 0.85, { yaw = 2.4 }, "line" },
						{ 1, { s = 1.15 } },
					},
					0.06,
					0.85
				),
				{ anchor = "enemy" },
			},
			seconds = 0.96,
			at = 0.2,
		},
		remold_cast = {
			{
				"pyre",
				"SmdPyre",
				keys(
					{
						{ 0, { y = FLOOR, z = -1.6, s = 0.6, sy = 0.15 } },
						{ 0.4, { s = 1.05, sy = 1.15 }, "back" },
						{ 1, { s = 1.15, sy = 1.05 }, "line" },
					},
					0.1,
					0.7
				),
			},
			seconds = 0.68,
			fx = "rise",
		},
		status = {
			start = { { "ribbon", "SmdRibbon", P.pull(0.2, 1.2, 0.5, { turn = 2 }) }, seconds = 0.25, fx = "pull" },
			loop = {
				{ "ribbon", "SmdRibbon", hover({ y = 0.2, s = 0.52 }, { laps = 1 }), { anchor = "enemy" } },
				loop = true,
				seconds = 0.95,
			},
			stop = { { "ribbon", "SmdRibbon", P.spread(0.2, 0.5, 0.9, { turn = 1 }) }, seconds = 0.3, fx = "none" },
		},
	},
})
