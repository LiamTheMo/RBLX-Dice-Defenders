-- Match speed: a room runs at FAST x only while every human in it votes for it. The room clock maps real server time to
-- sim time (sim = anchor + (real - anchor) x mult); the match, bots and clients all read sim time, so 2x is the same game
-- played twice as fast. Pure Luau.

local Speed = {}

Speed.FAST = 2

-- FAST when at least one human is seated and all of them voted fast, else 1.
function Speed.Mult(votes: { [any]: boolean }, humans: { any }): number
	if #humans == 0 then
		return 1
	end
	for _, human in humans do
		if votes[human] ~= true then
			return 1
		end
	end
	return Speed.FAST
end

-- How many of `humans` have voted fast.
function Speed.Count(votes: { [any]: boolean }, humans: { any }): number
	local n = 0
	for _, human in humans do
		if votes[human] == true then
			n += 1
		end
	end
	return n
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
