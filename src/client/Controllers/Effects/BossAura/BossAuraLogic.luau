--!strict
-- Pure parts of the boss aura: ramp curve, cull hysteresis, tier scaling, live-particle budget estimate.
local Logic = {}

export type Tier = "Full" | "Low" | "Reduced"
Logic.LIVE_FULL, Logic.LIVE_LOW, Logic.EMITTERS = 60, 30, 5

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

-- Phase blend 0 (default) .. 1 (special) from the swap clock.
function Logic.Mix(elapsed: number, over: number): number
	return if over <= 0 then 1 else math.clamp(elapsed / over, 0, 1)
end

-- Layer colour ramp as 3 stops: `colors` (start, mid, end) when the data gives it, else the flat `color` three times.
function Logic.Stops(l: any): { Color3 }
	local c = l.colors
	if c ~= nil then
		return { c[1], c[2] or c[1], c[3] or c[2] or c[1] }
	end
	return { l.color, l.color, l.color }
end

-- Stops blended default -> special by m.
function Logic.BlendStops(d: any, s: any, m: number): { Color3 }
	local a, b = Logic.Stops(d), Logic.Stops(s)
	return { a[1]:Lerp(b[1], m), a[2]:Lerp(b[2], m), a[3]:Lerp(b[3], m) }
end

function Logic.Lerp(a: number, b: number, m: number): number
	return a + (b - a) * m
end

-- Longest particle life over both phases: how long the ghost holder must survive after a boss is released.
function Logic.MaxLife(def: any): number
	local life = 0
	for _, phase in { def.phases.default, def.phases.special } do
		for _, l in phase.layers do
			life = math.max(life, l.lifetime[2])
		end
	end
	return life
end

-- Non-lerpable layer fields (texture, space, shape...) switch at the swap midpoint.
function Logic.Pick(d: any, s: any, m: number): any
	return if m >= 0.5 then s else d
end

-- Soft special light level: scales with the phase blend (0 in the default phase) and the aura ramp.
function Logic.LightLevel(light: any?, mix: number, ramp: number): number
	return if light == nil then 0 else light.brightness * mix * ramp
end

return Logic
