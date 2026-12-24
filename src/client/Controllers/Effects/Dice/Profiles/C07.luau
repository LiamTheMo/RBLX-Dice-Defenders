--!strict
-- C07 Voltnap: lightning bolts round the die, meeting bolt wings, zigzag shot, sky strike and a jagged ring
-- (props: tools/dice_props/C07.py, mockup: Assets/Models/Dice/_overhaul_v3/W2/C07_Voltnap/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local function wing(side: number)
	return keys({
		{ 0, { x = side * 2.6, y = 1.6, roll = side * 0.5, s = 0.80 } },
		{ 0.45, { x = side * 0.1, roll = 0, s = 1.0 }, "in" },
		{ 0.6, { x = side * 0.50 } },
		{ 1, { x = side * 1.00, s = 1.05 } },
	})
end

local EXTRA_SCALE = 0.6 -- the chained hit is smaller; the server chainMul is 0.6
local function bolt(phase: number)
	return hover({ y = 0.8, s = 0.6 }, { orbit = 3.6, laps = 1, bob = 0.3, beats = 3, phase = phase })
end

return PropBuild.die({
	id = "C07",
	name = "Voltnap",
	palette = { cool = "#FF8A00", hot = "#FFFFEE", mid = "#FFD400" },
	moveBeats = { flash = { 5 }, jump = { 3 }, static = { 4 }, storm = { 7 }, thunder = { 6 } },
	fx = { chip = "Bolt", star = "StarBurst" },
	ability = { "chain", "fire_special", "jump", "static", "flash", "thunder", "storm" },
	extra = {
		EXTRA_SCALE = EXTRA_SCALE,
		-- Chain cue: the server's boosted flag and a second enemy part (ctx.chainTo).
		chainWanted = function(ctx: any): boolean
			return ctx ~= nil and ctx.boosted == true and ctx.chainTo ~= nil
		end,
		-- ctx of the hit on the second target; the arc takes ~120 ms to arrive.
		extraHitCtx = function(ctx: any, chainCf: CFrame): any
			local extra = table.clone(ctx)
			extra.cf = chainCf
			extra.dieSize = (ctx.dieSize or 4) * EXTRA_SCALE
			extra.ageMs = (ctx.ageMs or 0) + 120
			return extra
		end,
	},
	beats = {
		idle = { { "one", "VolIcon", bolt(0) }, { "two", "VolIcon", bolt(0.5) }, seconds = 4 },
		summon = {
			{
				"strike",
				"VolStrike",
				keys(
					{ { 0.1, { y = FLOOR, s = 1.2, sy = 0.2 } }, { 0.3, { sy = 1.05 }, "in" }, { 1, { sy = 1 } } },
					0.04,
					0.5
				),
			},
			{ "jag", "VolJag", P.spread(FLOOR, 0.2, 1.15, { at = 0.28 }) },
			seconds = 0.9,
		},
		merge = (function()
			local l, r = P.pair("VolWingL", "VolWingR", wing)
			return { l, r, seconds = 0.9 }
		end)(),
		flight = { { "zig", "VolZig", P.shot(0.7, 0) }, seconds = 0.15, kind = "aim" },
		hit = { { "icon", "VolIcon", P.slam(0.8, 1.3, 2.5, { lean = 0.75 }) }, seconds = 0.4 },
		chain = {
			{ "icon", "VolIcon", P.pop(0.8, 1.1, { lean = 0.75 }) },
			seconds = 0.42,
			add = {
				{
					id = "arc",
					role = "TRAIL",
					kind = "beam",
					tier = "low",
					texture = "FxTex_SoftGlow",
					start_ms = 0,
					dur_ms = 150,
					curves = { size = "snap", alpha = "linearOut" },
					colors = { "#FFF066" },
					size_studs = { 0.9, 0.9, 0.9 },
					count = 0,
				},
			},
		},
		fire_special = { { "icon", "VolIcon", P.pop(3.4, 1.2, { lean = 0.6 }) }, seconds = 0.35 },
		jump = {
			{
				"zig",
				"VolZig",
				keys(
					{ { 0, { y = 5, lean = -math.pi / 2, s = 1.1 } }, { 0.4, { y = 1 }, "in" }, { 1, { y = 1 } } },
					0.08,
					0.5
				),
			},
			seconds = 0.35,
			add = {
				{
					id = "arc",
					role = "TRAIL",
					kind = "beam",
					tier = "low",
					texture = "FxTex_SoftGlow",
					start_ms = 0,
					dur_ms = 150,
					curves = { size = "snap", alpha = "linearOut" },
					colors = { "#FFD400" },
					size_studs = { 0.45, 0.45, 0.45 },
					count = 0,
				},
			},
		},
		static = {
			{ "jag", "VolJag", P.spread(0, 0.25, 0.5, { turn = 2 }) },
			{ "icon", "VolIcon", P.pop(3, 1, { lean = 0.6 }) },
			seconds = 0.4,
		},
		flash = {
			{
				"strike",
				"VolStrike",
				keys(
					{ { 0, { y = -1.6, s = 0.55, sy = 0.2 } }, { 0.25, { sy = 0.6 }, "in" }, { 1, { sy = 0.55 } } },
					0.05,
					0.4
				),
			},
			seconds = 0.35,
			at = 0.1,
		},
		thunder = {
			{
				"strike",
				"VolStrike",
				keys(
					{ { 0, { y = 0.03, s = 1.15, sy = 0.15 } }, { 0.25, { sy = 1.1 }, "in" }, { 1, { sy = 1.05 } } },
					0.04,
					0.45
				),
				GROUND,
			},
			{ "jag", "VolJag", P.spread(0.05, 0.2, 1, { at = 0.22 }), GROUND },
			seconds = 0.5,
			at = 0.2,
		},
		-- Ultimate: the bolt runs from enemy to enemy.
		storm = {
			{
				"strike",
				"VolStrike",
				keys(
					{ { 0, { y = -1.8, s = 0.9, sy = 0.2 } }, { 0.25, { sy = 0.95 }, "in" }, { 1, { sy = 0.9 } } },
					0.05,
					0.45
				),
			},
			{ "jag", "VolJag", P.spread(-1.75, 0.2, 0.75, { at = 0.2, turn = 1 }) },
			seconds = 0.42,
			at = 0.2,
		},
	},
})
