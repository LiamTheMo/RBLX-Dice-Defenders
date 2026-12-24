--!strict
-- R15 Clapswap: golden gloves that clap, a clap ring, two swap arrows, clap star and spreading waves
-- (props: tools/dice_props/R15.py, mockup: Assets/Models/Dice/_overhaul_v3/mockups/R15_Clapswap/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

local function clap(y: number, s: number, open: number)
	return function(side: number)
		return keys(
			{
				{ 0, { x = side * open, y = y, roll = -side * 0.5, s = s * 0.9 } },
				{ 0.35, { x = side * 0.5 * s, roll = -side * 0.12, s = s }, "in" },
				{ 0.5, { x = side * 0.8 * s } },
				{ 1, { x = side * open * 0.6, roll = -side * 0.5 } },
			},
			0.08,
			0.75
		)
	end
end
local function clapping(y: number, s: number, open: number, seconds: number, third: any?, fourth: any?)
	local l, r = P.pair("ClpHandL", "ClpHandR", clap(y, s, open))
	return { l, r, third, fourth, seconds = seconds, at = 0.35 }
end
local function star(y: number, s: number)
	return { "star", "ClpStar", P.pop(y, s, { at = 0.32, z = -0.6 }) }
end
local function swap(s: number, turn: number)
	return {
		"swap",
		"ClpSwap",
		keys(
			{
				{ 0, { y = 0.05, s = s * 0.4 } },
				{ 0.35, { yaw = turn * 0.6, s = s }, "back" },
				{ 1, { yaw = turn }, "line" },
			},
			0.08,
			0.72
		),
		GROUND,
	}
end

return PropBuild.die({
	id = "R15",
	name = "Clapswap",
	palette = { cool = "#A44625", hot = "#FFE69A", mid = "#E0C14A" },
	moveBeats = { again = { 3 }, clap = { 1 }, encore = { 6 }, slam = { 5 }, slide = { 4 }, swap = { 2 } },
	fx = { chip = "Chip", star = "StarBurst" },
	ability = { "clap_chain", "swap_pair", "again_pair", "row_slide", "slam_chain", "encore_pair" },
	beats = {
		idle = (function()
			local l, r = P.pair("ClpHandL", "ClpHandR", function(side: number)
				return hover(
					{ x = side * 3.6, y = 0.2, roll = -side * 0.4, s = 0.62 },
					{ bob = 0.3, rock = 0.18, beats = 3 }
				)
			end)
			return { l, r, seconds = 4 }
		end)(),
		summon = clapping(
			1.8,
			0.95,
			4.5,
			0.95,
			star(4, 0.9),
			{ "waves", "ClpWaves", P.spread(FLOOR, 0.2, 1.1, { at = 0.32, turn = 0.6 }) }
		),
		merge = clapping(1.4, 0.9, 4.5, 0.9, star(3.6, 0.9)),
		flight = { { "ring", "ClpRing", P.shot(0.8, 5) }, seconds = 0.4, kind = "aim" },
		hit = { { "star", "ClpStar", P.pop(0.4, 0.5, { z = -0.8, turn = 0.4 }) }, seconds = 0.4 },
		clap_chain = clapping(-0.8, 0.7, 3.4, 0.45, star(1, 0.6)),
		swap_pair = { swap(1, 4), seconds = 0.6 },
		again_pair = { swap(1.1, -4), { "star", "ClpStar", P.pop(3, 0.7, { at = 0.3 }), GROUND }, seconds = 0.6 },
		row_slide = {
			{ "waves", "ClpWaves", P.spread(0.05, 0.3, 1, { turn = 1 }), GROUND },
			{
				"ring",
				"ClpRing",
				keys({ { 0, { x = 5, y = 1.8, yaw = QUARTER, s = 1 } }, { 1, { x = -5 }, "line" } }, 0.1, 0.75),
				GROUND,
			},
			seconds = 0.6,
		},
		slam_chain = clapping(
			-0.6,
			0.95,
			4.2,
			0.45,
			star(1.4, 0.8),
			{ "waves", "ClpWaves", P.spread(-1.85, 0.1, 0.6, { at = 0.32 }) }
		),
		-- Ultimate: one giant clap, the whole board changes places.
		encore_pair = {
			swap(1.4, 6),
			{ "waves", "ClpWaves", P.spread(0.05, 0.3, 1.5, { at = 0.25, turn = 1 }), GROUND },
			{ "star", "ClpStar", P.pop(4, 1.2, { at = 0.25 }), GROUND },
			seconds = 0.6,
		},
	},
})
