--!strict
-- R07 Tengar: festival drum, tasselled sticks that strike it, golden sound discs and waves of sound
-- (props: tools/dice_props/R07.py, mockup: Assets/Models/Dice/_overhaul_v3/W2/R07_Taiko/vfx_concept.png).
local PropBuild = require(script.Parent.Parent.PropBuild)
local P = require(script.Parent.Parent.PropMotion)
local keys, hover, FLOOR = P.keys, P.hover, P.FLOOR
local GROUND = { anchor = "ground" }

local QUARTER = math.pi / 2

-- Sticks swing in from both sides and hit the drum head.
local function strike(y: number, s: number)
	return function(side: number)
		return keys({
			{ 0, { x = side * 0.6, y = y + 2.2, roll = side * 0.9, s = s } },
			{ 0.34, { x = side * 0.3, y = y, roll = -side * 0.05 }, "in" },
			{ 0.5, { y = y + 1, roll = side * 0.35 } },
			{ 0.7, { y = y, roll = -side * 0.05 }, "in" },
			{ 1, { y = y + 1.4, roll = side * 0.6 } },
		}, 0.08, 0.82)
	end
end
local function drum(y: number, s: number, o: any?)
	local at = o and o.at or 0
	return keys({
		{ at, { y = y + 1.6, lean = QUARTER, s = s * 0.6 } },
		{ at + 0.25, { y = y, s = s }, "back" },
		{ at + 0.34, { sz = 0.86 } },
		{ at + 0.46, { sz = 1.08 } },
		{ at + 0.6, { sz = 1 } },
		{ 1, { y = y } },
	}, 0.08, 0.78)
end
local function beat(y: number, s: number, sticks: number, seconds: number, extra: any?)
	local l, r = P.pair("TkoStickL", "TkoStickR", strike(y + 2.6 * s, sticks))
	return { { "drum", "TkoDrum", drum(y, s) }, l, r, extra, seconds = seconds, at = 0.34 }
end

return PropBuild.die({
	id = "R07",
	name = "Tengar",
	palette = { cool = "#C93D26", hot = "#FFD36D", mid = "#F2A347" },
	muzzleOffset = { 0, 2.05, 0 },
	moveBeats = { bomb = { 1 }, cadence = { 4 }, encore = { 5 }, finale = { 2, 3 }, score = { 7, 8 }, tempo = { 6 } },
	fx = { chip = "Leaf", star = "StarBurst" },
	ability = { "bomb", "finale", "finale_victim", "cadence", "encore", "tempo", "score", "score_victim" },
	beats = {
		idle = (function()
			local l, r = P.pair("TkoStickL", "TkoStickR", function(side: number)
				return hover(
					{ x = side * 1.9, y = 3, roll = side * 0.25, s = 0.62 },
					{ bob = 0.35, rock = 0.18, beats = 4, phase = if side > 0 then 0 else 0.5 }
				)
			end)
			return { l, r, { "waves", "TkoWaves", hover({ y = FLOOR, s = 0.95 }, { turn = 0.5 }) }, seconds = 4 }
		end)(),
		summon = {
			{
				"drum",
				"TkoDrum",
				keys({
					{ 0, { y = 8, lean = QUARTER, s = 1 } },
					{ 0.35, { y = 3.5 }, "in" },
					{ 0.45, { sz = 0.8 } },
					{ 0.6, { sz = 1 } },
					{ 1, { y = 4 } },
				}, 0.08, 0.75),
			},
			{ "waves", "TkoWaves", P.spread(FLOOR, 0.2, 1.1, { at = 0.3, turn = 0.5 }) },
			seconds = 0.95,
			at = 0.35,
		},
		merge = beat(3.4, 0.85, 1, 0.9),
		flight = { { "disc", "TkoDisc", P.shot(0.75, 4) }, seconds = 0.4, kind = "aim" },
		hit = { { "waves", "TkoWaves", P.spread(0.2, 0.08, 0.38, { lean = QUARTER, turn = 0.6 }) }, seconds = 0.4 },
		bomb = {
			{
				"drum",
				"TkoDrum",
				keys({
					{ 0, { y = 6, lean = QUARTER, s = 0.7 } },
					{ 0.4, { y = 1.2, s = 0.9 }, "in" },
					{ 0.55, { sz = 0.8 } },
					{ 1, { sz = 1.1 } },
				}, 0.08, 0.65),
				GROUND,
			},
			{ "waves", "TkoWaves", P.spread(0.05, 0.1, 0.8, { at = 0.36 }), GROUND },
			seconds = 0.4,
			at = 0.4,
		},
		finale = beat(3.6, 1, 1.2, 0.65, { "waves", "TkoWaves", P.spread(FLOOR, 0.2, 1.5, { at = 0.3, turn = 0.6 }) }),
		finale_victim = {
			{
				"disc",
				"TkoDisc",
				keys({
					{ 0, { y = 6, lean = -QUARTER, s = 0.8 } },
					{ 0.4, { y = 0.8, s = 1 }, "in" },
					{ 1, { y = 0.4, s = 1.1 } },
				}, 0.08, 0.6),
			},
			{ "waves", "TkoWaves", P.spread(0.05, 0.08, 0.6, { at = 0.36 }), GROUND },
			seconds = 0.4,
			at = 0.4,
		},
		cadence = beat(3.2, 0.7, 0.85, 0.55),
		encore = {
			{ "one", "TkoWaves", P.spread(0.05, 0.1, 0.9, { turn = 0.6 }), GROUND },
			{ "disc", "TkoDisc", P.rise(0, 3, 0.8, { lean = QUARTER }) },
			seconds = 0.4,
			fx = "rise",
		},
		tempo = {
			{
				"waves",
				"TkoWaves",
				keys({
					{ 0, { y = FLOOR, s = 0.2 } },
					{ 0.04, { s = 0.6 }, "back" },
					{ 0.96, { yaw = 9 }, "line" },
					{ 1, { s = 0.75 } },
				}, 0.02, 0.96),
			},
			seconds = 6,
			at = 0.03,
		},
		-- Ultimate: the great drum is struck, then a drum falls on every victim.
		score = beat(
			4.2,
			1.35,
			1.6,
			0.85,
			{ "waves", "TkoWaves", P.spread(FLOOR, 0.2, 1.8, { at = 0.32, turn = 0.8 }) }
		),
		score_victim = {
			{ "drum", "TkoDrum", drum(1.4, 0.8) },
			{ "waves", "TkoWaves", P.spread(-1.8, 0.1, 0.8, { at = 0.32 }) },
			seconds = 0.7,
			at = 0.34,
		},
	},
})
