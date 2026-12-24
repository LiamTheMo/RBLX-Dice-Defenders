-- Match speed: each human votes for 1x, 2x or 3x and the room runs at the lowest vote, so a faster speed needs all of them.
-- Co-op: a partner's 2x vote also backs a 3x vote, so one 3x Speed pass is enough for the pair.
-- 3x needs the 3x Speed pass (Config/Passes.TripleSpeed). The room clock maps real server time to sim time
-- (sim = anchor + (real - anchor) x mult); the match, bots and clients all read sim time, so 2x is the same game played twice
-- as fast. Pure Luau.

local Speed = {}

Speed.FAST = 2
Speed.TRIPLE = 3

-- The vote a player may cast: a 3x vote without the pass counts as 2x.
function Speed.Allowed(vote: number, ownsTriple: boolean): number
	return if ownsTriple then vote else math.min(vote, Speed.FAST)
end

-- The lowest vote of the seated humans (a missing vote is 1x), or in Co-op the highest once all vote 2x or faster; 1 when nobody is seated.
function Speed.Mult(votes: { [any]: number }, humans: { any }, coop: boolean?): number
	local low, high = Speed.TRIPLE, 1
	for _, human in humans do
		low, high = math.min(low, votes[human] or 1), math.max(high, votes[human] or 1)
	end
	return if #humans == 0 then 1 elseif coop and low >= Speed.FAST then high else low
end

-- How many of `humans` have voted for `speed` or faster.
function Speed.Count(votes: { [any]: number }, humans: { any }, speed: number): number
	local n = 0
	for _, human in humans do
		if (votes[human] or 1) >= speed then
			n += 1
		end
	end
	return n
end

-- The votes shown under the 3x button: in Co-op, once somebody wants 3x, a 2x vote counts too (see Mult).
function Speed.TripleCount(votes: { [any]: number }, humans: { any }, coop: boolean?): number
	local n = Speed.Count(votes, humans, Speed.TRIPLE)
	return if coop and n > 0 then Speed.Count(votes, humans, Speed.FAST) else n
end

function Speed.NewClock(now: number)
	return { real = now, sim = now, mult = 1 }
end

-- Moves the clock to real time `now` at the multiplier that held until now; returns the sim time.
function Speed.Advance(clock, now: number): number
	clock.sim += math.max(0, now - clock.real) * clock.mult
	clock.real = now
	return clock.sim
end

return Speed
