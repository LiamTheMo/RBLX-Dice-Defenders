-- Pure: the lasting statuses of one enemy as H-record fields (the client icon strip reads them; see Shared/EnemyStatus).
-- Only active statuses get a field, so a clean enemy adds nothing to the payload. Every value is an end time on the match
-- clock (`paused` shifts it like Wd/Bd/Ws):
--   Bu burn (E04 / XS01 DoT)   Pu poison, Ps its stacks   Su slow (any dice slow, rift, boss gravity)
--   Pl pull (E07 / rift rewind)   Tu tether (XE12 lease)   Lu link (XL09 web expiry)
--   Wk weak (a Moveset move: takes more from every die)   Sn stun (a Moveset move: held still)
local StatusStamps = {}

function StatusStamps.Build(enemy, now: number, paused: number): { [string]: number }
	local out = {}
	local burn, poison, stacks
	if enemy.dots then
		for _, dot in enemy.dots do
			if dot.endsAt > now then
				if dot.burn then
					burn = math.max(burn or 0, dot.endsAt)
				end
				if dot.poison then
					poison, stacks = math.max(poison or 0, dot.endsAt), math.max(stacks or 0, dot.stacks or 1)
				end
			end
		end
	end
	out.Bu, out.Pu, out.Ps = burn, poison, stacks
	out.Su, out.Pl, out.Tu, out.Lu = enemy.slowUntil, enemy.pullUntil, enemy.tetherUntil, enemy.linkUntil
	out.Wk, out.Sn = if enemy.weak then enemy.weak.at else nil, enemy.stunUntil
	for key, t in out do
		if t > now or key == "Ps" then
			out[key] = if key == "Ps" then t else t + paused
		else
			out[key] = nil
		end
	end
	return out
end

return StatusStamps
