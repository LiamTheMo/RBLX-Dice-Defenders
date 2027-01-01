-- The match's clock on the client. Every time the server sends for a match (SpawnAt, CastAt, flights, countdowns) is sim
-- time; a room at 2x or 3x runs sim time that much faster than the server clock. The State snapshot carries the map
-- { Real, Sim, Mult } (sim = Sim + (server time - Real) x Mult); outside a match it is the plain server time.
-- Pure apart from workspace:GetServerTimeNow(): no requires, so any controller can use it.

local MatchClock = {}

local clock: { Real: number, Sim: number, Mult: number }? = nil

function MatchClock.Set(value: any)
	if type(value) == "table" and type(value.Real) == "number" and type(value.Sim) == "number" and type(value.Mult) == "number" and value.Mult > 0 then
		clock = value
	else
		clock = nil
	end
end

-- Sim time for a given server time (default: now).
function MatchClock.Now(server: number?): number
	local at = server or workspace:GetServerTimeNow()
	if clock == nil then
		return at
	end
	return clock.Sim + (at - clock.Real) * clock.Mult
end

-- Sim seconds per real second: 1, or 2 / 3 while the room runs fast.
function MatchClock.Mult(): number
	return if clock then clock.Mult else 1
end

return MatchClock
