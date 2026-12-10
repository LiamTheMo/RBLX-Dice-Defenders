--!strict
-- Pure parts of the boss aura: ramp curve, cull hysteresis, tier scaling, live-particle budget estimate.
local Logic = {}

export type Tier = "Full" | "Low" | "Reduced"
Logic.LIVE_FULL, Logic.LIVE_LOW, Logic.EMITTERS = 150, 75, 8 -- W-028: special bosses are rare; emitters = layers + streams
Logic.STREAMS_FULL, Logic.STREAMS_LOW = 4, 2 -- smoke streams (ribbon bodies) per boss
Logic.TRAILS_FULL, Logic.TRAILS_LOW = 3, 1 -- thin bright core Trails on the first streams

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
function Logic.FadeKeys(t0: number, hold: boolean?, solid: boolean?): { { number } }
	if solid then
		return { { 0, t0 }, { 0.8, t0 }, { 1, 1 } }
	elseif hold then
		return { { 0, t0 }, { 0.2, t0 }, { 0.7, t0 + (1 - t0) * 0.5 }, { 1, 1 } }
	end
	return { { 0, 1 }, { 0.25, t0 }, { 1, 1 } }
end

-- Live estimate of a whole boss: layers plus its smoke streams (nominal, ignores the 72% active share of a stream).
function Logic.BossBudget(def: any, tier: Tier): number
	local streams = {}
	for i = 1, Logic.StreamCount(tier) do
		streams[i] = def.streams[i]
	end
	return Logic.Budget(def.layers, tier) + Logic.Budget(streams, tier)
end

function Logic.StreamCount(tier: Tier): number
	return if tier == "Full" then Logic.STREAMS_FULL else Logic.STREAMS_LOW
end

function Logic.TrailCount(tier: Tier): number
	return if tier == "Full" then Logic.TRAILS_FULL else Logic.TRAILS_LOW
end

-- Deterministic pseudo-random in [0,1) from (ribbon, cycle, salt): a ribbon picks a fresh start angle / height / radius every cycle.
local function hash(i: number, c: number, salt: number): number
	local x = math.sin(i * 12.9898 + c * 78.233 + salt * 37.719) * 43758.5453
	return x - math.floor(x)
end

Logic.RIBBON_ACTIVE = 0.72 -- fraction of a cycle a ribbon is drawn (it is switched off while it jumps to its next start)

-- Thin curling wisp i of n at time t relative to the torso. Each cycle (2-2.6 s) the head starts at a random angle and height, sweeps a PARTIAL arc
-- (86-137 degrees, never a belt), rises 1.5-3 studs and swells in radius (3-3.8 studs + a bulge) while it goes. Returns offset, active, e (0..1
-- progress along the arc). While active the path is continuous; the caller disables the Trail when not active so the jump to the next start draws nothing.
function Logic.RibbonPose(
	i: number,
	n: number,
	t: number,
	k: number,
	feetDrop: number,
	height: number
): (Vector3, boolean, number)
	local period = 2 + 0.15 * ((i * 3) % 5)
	local s = t / period + (i - 1) / n
	local c = math.floor(s)
	local u = s - c
	local e = math.min(u / Logic.RIBBON_ACTIVE, 1)
	local sweep = 1.5 + 0.9 * hash(i, c, 2)
	local dir = if i % 2 == 0 then -1 else 1
	local ang = hash(i, c, 1) * 2 * math.pi + dir * sweep * e
	local r = k * (3 + 0.8 * hash(i, c, 3)) + 0.4 * k * math.sin(math.pi * e)
	local rise = k * (1.5 + 1.5 * hash(i, c, 4))
	local lo, hi = -feetDrop + 0.6 * k, height * k * 0.85 - feetDrop
	local band = (i - 1 + hash(i, c, 5)) / n -- every ribbon owns a height band, so together they cover feet to above the head
	local y = lo + (hi - lo - rise) * band + rise * e
	return Vector3.new(r * math.cos(ang), y, r * math.sin(ang)), u < Logic.RIBBON_ACTIVE, e
end

-- True while a ribbon head at `off` (from the torso) is between the camera (`toCam` = camera - torso) and the body silhouette: the ribbon is
-- switched off there so it never crosses the chest or face, and reappears once it swings out to the side or behind.
function Logic.CoversBody(off: Vector3, toCam: Vector3, half: number, feetDrop: number, height: number): boolean
	local flat = Vector3.new(toCam.X, 0, toCam.Z)
	if flat.Magnitude < 1e-3 then
		return false
	end
	local dx, dz = flat.X / flat.Magnitude, flat.Z / flat.Magnitude
	return off.X * dx + off.Z * dz > 0
		and math.abs(off.X * -dz + off.Z * dx) < half
		and off.Y > -feetDrop
		and off.Y < height - feetDrop
end

-- World-space emitter holders (layer.host): "feet" = ground pool disc, "point" = tiny holder at the feet centre, "halo" = ellipsoid around the body.
-- Sizes are at the authoring height (the caller multiplies by k); offsets are from the torso and already in world studs (feetDrop is scaled).
function Logic.HostSize(def: any, host: string): Vector3
	if host == "halo" then
		return def.halo or Vector3.new(7, 8, 7)
	elseif host == "point" then
		return Vector3.new(0.4, 0.2, 0.4)
	end
	local f = def.feetSize or 5
	return Vector3.new(f, 0.2, f)
end

function Logic.HostOffset(def: any, host: string, feetDrop: number, k: number): Vector3
	if host == "halo" then
		return Vector3.new(0, (def.haloLift or 0) * k, 0)
	end
	return Vector3.new(0, -feetDrop + 0.45 * k, 0) -- a little above the floor so ground sprites do not z-fight it
end

-- Longest particle life (layers and streams): how long the ghost holder must survive after a boss is released.
function Logic.MaxLife(def: any): number
	local life = 0
	for _, l in def.layers do
		life = math.max(life, l.lifetime[2])
	end
	for _, l in def.streams or {} do
		life = math.max(life, l.lifetime[2])
	end
	return life
end

-- Soft light level: follows the aura ramp.
function Logic.LightLevel(light: any?, ramp: number): number
	return if light == nil then 0 else light.brightness * ramp
end

return Logic
