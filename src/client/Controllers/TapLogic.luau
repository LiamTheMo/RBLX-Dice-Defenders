-- Pure rules of tap to hit (TapController): which target a press means, where the body stands, the punch curve.
local TapLogic = {}

local MIN_RADIUS = 30 -- px: a small or far target is still easy to hit with a finger
local TAP_SECONDS, TAP_PIXELS = 0.35, 12

type Point = { X: number, Y: number }

-- A HitCounter key as the Tap remote's kind and id: "obj7", or "lock2:5" (seat:cell) on boards of `cells` cells.
function TapLogic.Parse(key: string, cells: number): (string?, number?)
	local object = string.match(key, "^obj(%d+)$")
	if object then
		return "Object", tonumber(object)
	end
	local seat, cell = string.match(key, "^lock(%d+):(%d+)$")
	if seat and cell then
		return "Lock", ((tonumber(seat) :: number) - 1) * cells + (tonumber(cell) :: number)
	end
	return nil, nil
end

-- The spot { X, Y, R } (px; false = off screen) a press at x, y means: the one it is deepest inside, nil when it is in none.
function TapLogic.Pick(spots: { any }, x: number, y: number): number?
	local best, depth = nil, 1
	for i, spot in spots do
		if spot then
			local d = math.sqrt((spot.X - x) ^ 2 + (spot.Y - y) ^ 2) / math.max(spot.R, MIN_RADIUS)
			if d <= depth then
				best, depth = i, d
			end
		end
	end
	return best
end

-- Where the body stands to hit `target`: `off` studs short of it, on its own side, inside the walk bounds (relative to `origin`).
function TapLogic.Stand(root: any, target: any, off: number, bounds: any, origin: any): (number, number)
	local dx, dz = root.X - target.X, root.Z - target.Z
	local d = math.sqrt(dx * dx + dz * dz)
	local k = if d > off then off / d else 1
	return math.clamp(target.X + dx * k, origin.X + bounds.MinX, origin.X + bounds.MaxX),
		math.clamp(target.Z + dz * k, origin.Z + bounds.MinZ, origin.Z + bounds.MaxZ)
end

function TapLogic.IsTap(from: Point, to: Point, seconds: number): boolean
	return seconds <= TAP_SECONDS and (to.X - from.X) ^ 2 + (to.Y - from.Y) ^ 2 <= TAP_PIXELS ^ 2
end

-- Do two players (their MatchPlot attributes) play the same match? Every match of a server stands on the same spot, so distance
-- cannot tell, and the lobby (nil) is no match.
function TapLogic.SameMatch(mine: any, theirs: any): boolean
	return mine ~= nil and mine == theirs
end

-- How far the arm is out at t = 0..1 of a punch: snaps out, holds, eases back.
function TapLogic.Swing(t: number): number
	if t < 0.25 then
		return 1 - (1 - t / 0.25) ^ 3
	end
	return if t < 0.5 then 1 else 1 - (t - 0.5) / 0.5
end

return TapLogic
