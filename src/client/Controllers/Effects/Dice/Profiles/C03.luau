--!strict
-- C03 Mauler: frost hammer, meeting hammers, ice chunk, floor cracks with ice spikes
-- (props: tools/dice_props/C03.py, mockup: Assets/Models/Dice/_overhaul_v3/W1/C03_Mauler/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function clash(side: number)
	return keys({
		{ 0, { x = side * 3.6, y = 3.2, roll = side * -0.9, s = 0.85 } },
		{ 0.45, { x = side * 1.7, roll = side * 0.35, s = 0.95 }, "in" },
		{ 0.6, { x = side * 2, roll = side * 0.1 } },
		{ 1, { x = side * 2.6, roll = side * -0.3 } },
	})
end
local function blow(s: number, y: number)
	return keys({
		{ 0, { x = -1.5, y = y + 5, roll = 1.2, s = s } },
		{ 0.35, { x = 0, y = y + s * 0.8, roll = -1.5, s = s * 1.1 }, "in" },
		{ 0.5, { y = y + s * 1.3, roll = -1.35 } },
		{ 1, { y = y + s * 2, roll = -1.1, s = s } },
	}, 0.06, 0.6)
end

return PropBuild.die({
	id = "C03",
	name = "Mauler",
	palette = { cool = "#455673", hot = "#F5FAFF", mid = "#84B2DF" },
	muzzleOffset = { 1.67, 2.28, 0.02 },
	moveBeats = { crack = { 3 }, aftershock = { 1, 2 }, quake = { 1, 2 }, slam = { 4, 5, 6 } },
	fx = { chip = "W2IceSpark", star = "Star4" },
	ability = { "quake", "quake_snow", "crack", "slam_windup", "slam", "slam_stun" },
	beats = {
		idle = {
			{ "hammer", "MauHammer", hover({ y = 5, s = 0.62, roll = 0.35 }, { turn = 0.5, bob = 0.25, rock = 0.12 }) },
			seconds = 4,
		},
		summon = {
			{
				"hammer",
				"MauHammer",
				keys({
					{ 0, { y = 9, roll = 1.4, s = 1 } },
					{ 0.35, { y = 4.2, roll = 0, s = 1 }, "in" },
					{ 1, { y = 5, s = 0.7 } },
				}, 0.06, 0.75),
			},
			{ "crack", "MauCrack", P.spread(FLOOR, 0.3, 1.15, { at = 0.32 }) },
			seconds = 0.9,
			at = 0.35,
		},
		merge = (function()
			local l, r = P.pair("MauHammer", "MauHammer", clash)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "chunk", "MauChunk", P.shot(0.75, 4) }, seconds = 0.4, kind = "aim" },
		hit = { { "hammer", "MauHammer", blow(0.5, -1) }, seconds = 0.4, at = 0.15 },
		quake = {
			{ "hammer", "MauHammer", blow(1.2, FLOOR) },
			{ "crack", "MauCrack", P.spread(FLOOR, 0.3, 1.35, { at = 0.32 }) },
			seconds = 1.2,
			at = 0.34,
		},
		quake_snow = {
			{
				"crack",
				"MauCrack",
				keys({
					{ 0, { y = 0.03, s = 0.2, sy = 0.3 } },
					{ 0.12, { s = 0.7, sy = 1 }, "back" },
					{ 1, { s = 0.72 }, "line" },
				}, 0.05, 0.8),
				GROUND,
			},
			seconds = 1.5,
			at = 0.05,
		},
		crack = {
			{
				"chunk",
				"MauChunk",
				keys({
					{ 0, { y = 4, lean = -1.6, s = 0.9 } },
					{ 0.05, { y = 2.8, s = 0.6 }, "in" },
					{ 1, { yaw = 6 }, "line" },
				}, 0.02, 0.92),
				{ anchor = "enemy" },
			},
			seconds = 4,
			at = 0.04,
		},
		slam_windup = {
			{
				"hammer",
				"MauHammer",
				keys({ { 0, { y = 4, s = 0.7 } }, { 1, { y = 8.4, roll = 0.9, s = 1.9 }, "back" } }, 0.1, 0.85),
			},
			seconds = 0.5,
			fx = "pull",
		},
		-- Ultimate: the giant hammer lands and ice breaks open along the row.
		slam = {
			{
				"hammer",
				"MauHammer",
				keys({
					{ 0, { y = 9, z = -2, lean = 0.9, s = 1.9 } },
					{ 0.3, { y = 2, z = -5, lean = -1.3, s = 2 }, "in" },
					{ 1, { y = 3 } },
				}, 0.05, 0.6),
			},
			{ "near", "MauCrack", P.spread(FLOOR, 0.3, 1.4, { z = -9, at = 0.28 }) },
			{ "far", "MauCrack", P.spread(FLOOR, 0.3, 1.7, { z = -18, at = 0.4, yaw = 1 }) },
			seconds = 0.75,
			kind = "lane",
			at = 0.3,
		},
		slam_stun = {
			{
				"crack",
				"MauCrack",
				keys({
					{ 0, { y = 0.03, s = 0.2, sy = 0.4 } },
					{ 0.12, { s = 0.85, sy = 1.3 }, "back" },
					{ 1, { yaw = 0.3 }, "line" },
				}, 0.04, 0.8),
				GROUND,
			},
			seconds = 1.5,
			at = 0.05,
		},
	},
})
