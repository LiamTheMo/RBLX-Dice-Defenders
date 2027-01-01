-- The Merge Streak blast (Balance.MergeStreak) in the world, as in Assets/UI/mockups/streak: a giant white die with violet edges flies from the
-- board to the front enemy, bursts into big pieces on the road, and one pink-white ring rolls over it.
-- StreakFx.Play(board, at, still) -> seconds until it lands; still = Reduced Motion (only the burst of sparks).
local EmitterLayers = require(script.Parent.EmitterLayers)
local P = require(script.Parent.Dice.PropMotion)
local PropShow = require(script.Parent.PropShow)

local VIOLET, PINK, WHITE = Color3.fromRGB(154, 77, 255), Color3.fromRGB(255, 79, 195), Color3.fromRGB(255, 246, 255)
local SECONDS, LAND = 1.6, 0.36 -- the show, and the share of it at which the die lands
local BIG = 4.2 -- times the size of the die on the board

local StreakFx = {}

local BURST = {
	{
		texture = "star",
		color = { { 0, WHITE }, { 0.35, PINK }, { 1, VIOLET } },
		size = { { 0, 2 }, { 1, 0 } },
		transparency = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
		lifetime = { 0.5, 0.9 },
		speed = { 20, 38 },
		drag = 3,
		accel = Vector3.new(0, -24, 0),
		spread = 180,
		burst = 28,
	},
	{
		texture = "glow",
		color = PINK,
		size = { { 0, 6 }, { 1, 16 } },
		transparency = { { 0, 0.2 }, { 1, 1 } },
		lifetime = 0.35,
		speed = 0,
		burst = 1,
	},
}

-- One broken piece: thrown out flat (x, z), up `up` studs, tumbling, gone when it is back on the road.
local function piece(x: number, z: number, up: number, s: number, spin: number): P.Motion
	return function(t)
		local u = P.span(t, LAND, 0.95)
		local out = 1 - (1 - u) ^ 2
		return {
			x = x * out,
			y = 3 + up * 4 * u * (1 - u) - 2 * u,
			z = z * out,
			lean = 0.7 + spin * u,
			roll = spin * 1.6 * u,
			s = s,
			a = if t < LAND then 0 else math.clamp((1 - u) * 5, 0, 1),
		}
	end
end

-- `from` = where the board is, seen from the spot (the show's own axes: z grows away from the viewer).
local function show(from: Vector3): { { any } }
	local die = P.keys({
		{ 0, { x = from.X, y = 5, z = from.Z, lean = 0.2, yaw = -1.5, roll = -1, s = 1.1 } },
		{ LAND * 0.6, { x = from.X * 0.35, y = 17, z = from.Z * 0.35, lean = 0.5, yaw = -0.5, roll = 0.35, s = BIG } },
		{ LAND, { x = 0, y = 5.5, z = 0, lean = 0.95, yaw = 0.35, roll = 0.8 }, "in" },
	}, 0.05, 0.99)
	return {
		{ "StkDie", die },
		{
			"StkSpeed",
			function(t)
				local p = die(t)
				return {
					x = p.x,
					y = (p.y or 0) + 2,
					z = (p.z or 0) + 1,
					lean = -0.35,
					roll = if from.X > 0 then -0.5 else 0.5,
					s = 2.3,
					a = if t < LAND * 0.45 then 0 else p.a,
				}
			end,
		},
		{ "StkShardA", piece(-9, 3, 9, 2, 3) },
		{ "StkShardB", piece(8, 4, 11, 2.1, -3.4) },
		{ "StkShardA", piece(2, 9, 13, 1.7, 4) },
		{ "StkShardC", piece(-4, -5, 8, 2, -5) },
		{ "StkShardB", piece(5, -5, 7, 1.5, 4.4) },
		{ "StkShardC", piece(11, -1, 6, 1.5, 6) },
		{ "StkShardC", piece(-11, -2, 7, 1.4, -6) },
		{ "StkRing", P.spread(0.5, 0.4, 5.2, { at = LAND, turn = 1 }) },
	}
end

function StreakFx.Play(board: Vector3, at: Vector3, still: boolean): number
	local late = if still then 0 else SECONDS * LAND
	task.delay(late, function()
		EmitterLayers.Play(BURST, CFrame.new(at + Vector3.yAxis * 3), still, 1)
	end)
	if not still then
		PropShow.Play(at, SECONDS, show(Vector3.new(at.X - board.X, 0, at.Z - board.Z)))
	end
	return late
end

return StreakFx
