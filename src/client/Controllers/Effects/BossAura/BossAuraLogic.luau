--!strict
-- Pure parts of the boss aura: ramp curve, cull hysteresis, tier scaling, live-particle budget estimate.
local Logic = {}

export type Tier = "Full" | "Low" | "Reduced"
Logic.LIVE_FULL, Logic.LIVE_LOW, Logic.EMITTERS = 150, 75, 8 -- W-028: special bosses are rare; emitters = layers + streams
Logic.STREAMS_FULL, Logic.STREAMS_LOW = 4, 2 -- smoke streams (ribbon bodies) per boss
Logic.RIBBONS_FULL, Logic.RIBBONS_LOW = 5, 3 -- r31: thin ribbons; each is a bright CORE Trail + a softer wider GLOW Trail (2 Trails per ribbon)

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
	for i = 1, math.min(Logic.StreamCount(tier), #def.streams) do
		streams[i] = def.streams[i]
	end
	return Logic.Budget(def.layers, tier) + Logic.Budget(streams, tier)
end

function Logic.StreamCount(tier: Tier): number
	return if tier == "Full" then Logic.STREAMS_FULL else Logic.STREAMS_LOW
end

function Logic.RibbonCount(tier: Tier): number
	return if tier == "Full" then Logic.RIBBONS_FULL else Logic.RIBBONS_LOW
end

-- r31: a mist stream rides the ribbon path but stays on the floor (0.05-0.25 of the body height, below the knees), so smoke never stacks up the body.
function Logic.StreamPose(
	i: number,
	n: number,
	t: number,
	k: number,
	feetDrop: number,
	height: number
): (Vector3, boolean, number)
	local o, active, e = Logic.RibbonPose(i, n, t, k, feetDrop, height)
	return Vector3.new(o.X, -feetDrop + k * height * (0.05 + 0.2 * ((i * 3) % 4) / 3), o.Z), active, e
end

-- Size factor 0.5..1 for a sprite layer with a `near` distance: full size from `near` studs out, half size at the boss itself.
function Logic.CloseShrink(dist: number, near: number): number
	if near <= 0 then
		return 1
	end
	return math.clamp(dist / near, 0.5, 1)
end

-- Deterministic pseudo-random in [0,1) from (ribbon, cycle, salt): a ribbon picks a fresh start angle / height / radius every cycle.
local function hash(i: number, c: number, salt: number): number
	local x = math.sin(i * 12.9898 + c * 78.233 + salt * 37.719) * 43758.5453
	return x - math.floor(x)
end

Logic.RIBBON_ACTIVE = 0.85 -- fraction of a cycle a ribbon is drawn (it is switched off while it jumps to its next start)

-- r37 crescent style (CK, CJ; GK keeps the ring-like path): per-ribbon radius 2.4-4.2, rise 0.8-2.4 studs, orbit plane tilted 15-35 degrees so
-- from above the ribbons cross as arcs, not concentric hoops. 4 of every 5 ribbons ride above chest height (0.6-0.95 of the body height).
function Logic.CrescentPose(
	i: number,
	c: number,
	k: number,
	feetDrop: number,
	height: number,
	ang: number,
	e: number
): Vector3
	local r = k * (2.4 + 1.8 * ((i * 2) % 5) / 4) + 0.25 * k * math.sin(math.pi * e)
	local rise = k * (0.8 + 1.6 * hash(i, c, 4))
	local lifted = i % 5 ~= 2
	local frac = if lifted then 0.6 + 0.35 * hash(i, c, 5) else 0.3 + 0.2 * hash(i, c, 5)
	local tilt = math.rad(15 + 20 * hash(i, c, 6)) * (if i % 2 == 0 then -1 else 1)
	local phi = hash(i, c, 7) * 2 * math.pi
	local x, z = r * math.cos(ang), r * math.sin(ang)
	local w = -math.sin(phi) * x + math.cos(phi) * z -- component across the tilt axis
	local y = -feetDrop + frac * height * k - 0.5 * rise + rise * e + w * math.sin(tilt)
	local sc = (0.55 + 0.35 * hash(i, c, 8)) * math.cos(tilt) -- squashed across the axis: an ellipse from above, so arcs are crescents, not circles
	return Vector3.new(
		x + w * (1 - sc) * math.sin(phi),
		math.max(y, -feetDrop + 0.9 * k),
		z - w * (1 - sc) * math.cos(phi)
	)
end

-- Curling wisp i of n at time t relative to the torso. Each cycle (1.1-1.3 s) the head starts at a random angle and sweeps a PARTIAL arc
-- (172-206 degrees, never a belt) at 2.7-3.8 rad/s, so inside one Trail lifetime (~1 s) it turns >= 100 degrees even while the boss walks
-- (r29: the old 65-135 deg/s plus the boss drift left the world-space trail a shallow ~50-90 degree bow, which read as a straight beam).
-- Radius 2.6-3.5 studs (+ a small bulge), chest height (0.4-0.7 of the body height), rising at most 1.5 studs over the arc.
-- Returns offset, active, e (0..1 progress along the arc). While active the path is continuous; the caller disables the Trail when not active.
function Logic.RibbonPose(
	i: number,
	n: number,
	t: number,
	k: number,
	feetDrop: number,
	height: number,
	crescent: boolean?
): (Vector3, boolean, number)
	local period = 1.1 + 0.05 * (((i * 3) % 5) + if i == 5 then 1 else 0)
	local s = t / period + (i - 1) / n
	local c = math.floor(s)
	local u = s - c
	local e = math.min(u / Logic.RIBBON_ACTIVE, 1)
	local sweep = if crescent then 2.0 + 1.1 * hash(i, c, 2) else 3.0 + 0.6 * hash(i, c, 2) -- 172-206 degrees (crescent: 115-178)
	local dir = if i % 2 == 0 then -1 else 1
	local ang = hash(i, c, 1) * 2 * math.pi + dir * sweep * e
	local r = k * (2.6 + 0.7 * hash(i, c, 3)) + 0.2 * k * math.sin(math.pi * e)
	local rise = k * (0.8 + 0.7 * hash(i, c, 4))
	local lo, hi = 0.4 * height * k, 0.7 * height * k - rise -- chest band above the ground
	local band = (i - 1 + hash(i, c, 5)) / n -- the ribbons spread over the chest band
	local y = -feetDrop + lo + (hi - lo) * band + rise * e
	if crescent then
		return Logic.CrescentPose(i, c, k, feetDrop, height, ang, e), u < Logic.RIBBON_ACTIVE, e
	end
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
