--!strict
-- Pure parts of the boss aura: ramp curve, cull hysteresis, tier scaling, live-particle budget estimate.
local Logic = {}

export type Tier = "Full" | "Low" | "Reduced"
Logic.LIVE_FULL, Logic.LIVE_LOW, Logic.EMITTERS = 60, 30, 6 -- 5 body layers + 1 feet layer
Logic.TRAILS_FULL, Logic.TRAILS_LOW = 4, 2 -- orbiting ribbons per boss (cap 5)

-- Piecewise-linear sample of { { t, v } } keys (clamped at both ends).
function Logic.Sample(keys: { { number } }, t: number): number
	local first, last = keys[1], keys[#keys]
	if t <= first[1] then
		return first[2]
	elseif t >= last[1] then
		return last[2]
	end
	for i = 2, #keys do
		local b = keys[i]
		if t <= b[1] then
			local a = keys[i - 1]
			return a[2] + (b[2] - a[2]) * (t - a[1]) / (b[1] - a[1])
		end
	end
	return last[2]
end

-- Culled flag after this frame: off beyond `distance`, back on only inside distance - hysteresis (no flicker at the edge).
function Logic.Cull(culled: boolean, distSq: number, distance: number, hysteresis: number): boolean
	local limit = if culled then distance - hysteresis else distance
	return distSq > limit * limit
end

-- Low and Reduced halve the rate (rounded up); Reduced also halves the speed.
function Logic.TierRate(rate: number, tier: Tier): number
	return if tier == "Full" then rate else math.ceil(rate / 2)
end

function Logic.TierSpeed(speed: number, tier: Tier): number
	return if tier == "Reduced" then speed * 0.5 else speed
end

-- Estimated live particles of a layer list at full ramp: sum of rate * mean lifetime.
function Logic.Budget(layers: { any }, tier: Tier): number
	local live = 0
	for _, l in layers do
		live += Logic.TierRate(l.rate, tier) * (l.lifetime[1] + l.lifetime[2]) / 2
	end
	return live
end

-- Transparency keys { { t, v } } over a particle life. Old curve: invisible at birth, `t0` at 25%, gone at the end.
-- `hold` curve: `t0` from birth to 20%, halfway to clear at 70%, clear at the end (stays readable on a light floor).
function Logic.FadeKeys(t0: number, hold: boolean?): { { number } }
	if hold then
		return { { 0, t0 }, { 0.2, t0 }, { 0.7, t0 + (1 - t0) * 0.5 }, { 1, 1 } }
	end
	return { { 0, 1 }, { 0.25, t0 }, { 1, 1 } }
end

function Logic.TrailCount(tier: Tier): number
	return if tier == "Full" then Logic.TRAILS_FULL else Logic.TRAILS_LOW
end

-- Position of ribbon i of n at time t relative to the torso: counter-rotating spiral, radius and height swing sinusoidally
-- from the feet to above the head (a sine in height, never a sawtooth, so the ribbon never jumps).
function Logic.TrailOffset(i: number, n: number, t: number, k: number, feetDrop: number, height: number): Vector3
	local phase = (i - 1) * 2 * math.pi / n
	local dir = if i % 2 == 0 then -1 else 1
	local ang = dir * 2.2 * t + phase
	local r = k * (1.7 + 0.5 * math.sin(1.3 * t + 2 * phase))
	local lo, hi = -feetDrop + 0.5 * k, height * k - feetDrop + k
	local y = lo + (hi - lo) * (0.5 + 0.5 * math.sin(0.9 * dir * t + 1.3 * phase))
	return Vector3.new(r * math.cos(ang), y, r * math.sin(ang))
end

-- Longest particle life: how long the ghost holder must survive after a boss is released.
function Logic.MaxLife(def: any): number
	local life = 0
	for _, l in def.layers do
		life = math.max(life, l.lifetime[2])
	end
	return life
end

-- Soft light level: follows the aura ramp.
function Logic.LightLevel(light: any?, ramp: number): number
	return if light == nil then 0 else light.brightness * ramp
end

return Logic
