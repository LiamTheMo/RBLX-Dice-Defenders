--!strict
-- Pure rules of Effects/Feel (camera shake, hit stop, slow-mo, flashes, debris). No Instances or services, so it runs headless
-- (tests/luau/feel.spec.luau). Numbers follow docs/GAME_FEEL_BOSS_PLAYBOOK.md; every one is a tuning starting point.

local FeelLogic = {}

FeelLogic.TRAUMA_MAX = 1
FeelLogic.DECAY = 1.2 -- trauma per second (playbook 3.1)
FeelLogic.FREQ = 18 -- shake noise Hz
FeelLogic.AMP = 0.9 -- studs at trauma 1
FeelLogic.ROLL = 2.5 -- degrees at trauma 1 (top-down camera: mostly translation)
FeelLogic.FREEZE_MAX = 0.3 -- seconds, longest hit stop (playbook: > 20 frames feels like a bug)
FeelLogic.SLOWMO_MAX = 1.5 -- seconds, longest presentation slow-mo
FeelLogic.SLOWMO_MIN_SCALE = 0.1
FeelLogic.FRAME = 1 / 60
FeelLogic.DT_MAX = 0.1 -- a hitch never fast-forwards effects
FeelLogic.FLASH_MAX = 3 -- flashes per FLASH_WINDOW seconds, whole game (WCAG 2.3.1)
FeelLogic.FLASH_WINDOW = 1
FeelLogic.REDUCED_FLASH_ALPHA = 0.2
FeelLogic.REDUCED_SHAKE = 0.5
FeelLogic.DEBRIS_DESKTOP = 12
FeelLogic.DEBRIS_PHONE = 6
FeelLogic.CRACK_DESKTOP = 5
FeelLogic.CRACK_PHONE = 3
FeelLogic.POP_S = 0.18 -- debris pop (Back Out 140-220 ms)
FeelLogic.RING_DELAY_S = 0.04 -- per ring (30-50 ms)
FeelLogic.SINK_S = 0.3

export type Gate = {
	Shake: boolean,
	Punch: boolean,
	Slowmo: boolean,
	HitStop: boolean,
	Debris: boolean,
	ShakeScale: number,
	FlashMaxAlpha: number,
}

-- What the settings allow: screenShake off -> no Shake / Punch; reducedMotion -> no Slowmo / HitStop / Debris pop,
-- shake halved; reducedMotion or reduceFlashes -> flashes capped at 0.2 alpha.
function FeelLogic.Gate(screenShake: boolean, reduced: boolean, reduceFlashes: boolean?): Gate
	return {
		Shake = screenShake,
		Punch = screenShake and not reduced,
		Slowmo = not reduced,
		HitStop = not reduced,
		Debris = not reduced,
		ShakeScale = if reduced then FeelLogic.REDUCED_SHAKE else 1,
		FlashMaxAlpha = if reduced or reduceFlashes then FeelLogic.REDUCED_FLASH_ALPHA else 1,
	}
end

-- Trauma ------------------------------------------------------------------------------------------------

function FeelLogic.AddTrauma(trauma: number, add: number): number
	return math.clamp(trauma + math.max(add, 0), 0, FeelLogic.TRAUMA_MAX)
end

function FeelLogic.DecayTrauma(trauma: number, rate: number, dt: number): number
	return math.max(0, trauma - rate * dt)
end

-- Camera-space offset at trauma `trauma`, effect time `t`: x, y, z (studs), roll (radians). Magnitude trauma^2 (<= amp),
-- smooth math.noise, no state, so it can never accumulate. `dir` (a unit-ish vector) biases the kick along it.
function FeelLogic.Offset(
	trauma: number,
	t: number,
	freq: number,
	amp: number,
	rollDeg: number,
	dir: Vector3?
): (number, number, number, number)
	local s = trauma * trauma
	if s <= 0 then
		return 0, 0, 0, 0
	end
	local f = t * freq
	local nx = math.clamp(math.noise(1.3, f) * 2, -1, 1) -- noise can stray past +-0.5
	local ny = math.clamp(math.noise(7.1, f) * 2, -1, 1)
	local nr = math.clamp(math.noise(13.7, f) * 2, -1, 1)
	local x, y, z = nx * amp * s, ny * amp * s, 0
	if dir then
		local m = math.sqrt(dir.X * dir.X + dir.Y * dir.Y + dir.Z * dir.Z)
		if m > 1e-6 then
			local k = math.clamp(math.noise(21.9, f) * 2, -1, 1) * amp * s / m
			x, y, z = x * 0.4 + dir.X * k, y * 0.4 + dir.Y * k, dir.Z * k
		end
	end
	return x, y, z, math.rad(rollDeg) * nr * s
end

-- FOV delta (degrees) `u` (0..1) of the way through a punch: starts at `delta`, eases back with Back Out (a small overshoot).
function FeelLogic.BackOut(u: number): number
	local c1 = 1.70158
	local v = math.clamp(u, 0, 1) - 1
	return 1 + (c1 + 1) * v * v * v + c1 * v * v
end

function FeelLogic.PunchValue(delta: number, u: number): number
	if u <= 0 then
		return delta
	end
	return delta * (1 - FeelLogic.BackOut(u))
end

-- Effect clock (hit stop + slow-mo) --------------------------------------------------------------------------

export type Clock = { Now: number, Freeze: number, Slow: number, Scale: number }

function FeelLogic.NewClock(): Clock
	return { Now = 0, Freeze = 0, Slow = 0, Scale = 1 }
end

-- Hit stop: the longest request wins (never stacks), capped at FREEZE_MAX.
function FeelLogic.Freeze(c: Clock, seconds: number)
	c.Freeze = math.max(c.Freeze, math.clamp(seconds, 0, FeelLogic.FREEZE_MAX))
end

function FeelLogic.Slowmo(c: Clock, scale: number, seconds: number)
	c.Scale = math.clamp(scale, FeelLogic.SLOWMO_MIN_SCALE, 1)
	c.Slow = math.clamp(seconds, 0, FeelLogic.SLOWMO_MAX)
end

-- Advance by one real frame `dt`; returns the effect-time delta (0 while frozen, scaled while slow). Real time always
-- drains the freeze and slow timers, so a hitch or a missed call can never leave the clock stuck.
function FeelLogic.Step(c: Clock, dt: number): number
	dt = math.clamp(dt, 0, FeelLogic.DT_MAX)
	local frozen = math.min(c.Freeze, dt)
	c.Freeze -= frozen
	local live = dt - frozen
	local effective = live * (if c.Slow > 0 then c.Scale else 1)
	if c.Slow > 0 then
		c.Slow = math.max(0, c.Slow - dt)
		if c.Slow < 1e-6 then
			c.Slow = 0
			c.Scale = 1
		end
	end
	c.Now += effective
	return effective
end

-- 1 normally, the slow-mo scale while slow, 0 while frozen.
function FeelLogic.Rate(c: Clock): number
	if c.Freeze > 0 then
		return 0
	end
	return if c.Slow > 0 then c.Scale else 1
end

-- Flash limiter -----------------------------------------------------------------------------------------

export type Limiter = { Times: { number }, Max: number, Window: number }

function FeelLogic.NewLimiter(max: number?, window: number?): Limiter
	return { Times = {}, Max = max or FeelLogic.FLASH_MAX, Window = window or FeelLogic.FLASH_WINDOW }
end

-- true (and counts it) when one more flash at real time `now` stays within Max per Window.
function FeelLogic.Allow(l: Limiter, now: number): boolean
	local kept = {}
	for _, at in l.Times do
		if now - at < l.Window then
			table.insert(kept, at)
		end
	end
	l.Times = kept
	if #kept >= l.Max then
		return false
	end
	table.insert(kept, now)
	return true
end

-- Flash alpha after the settings gate.
function FeelLogic.FlashAlpha(alpha: number, gate: Gate): number
	return math.clamp(math.min(alpha, gate.FlashMaxAlpha), 0, 1)
end

-- Debris ---------------------------------------------------------------------------------------------------

function FeelLogic.DebrisCap(phone: boolean): number
	return if phone then FeelLogic.DEBRIS_PHONE else FeelLogic.DEBRIS_DESKTOP
end

function FeelLogic.CrackCap(phone: boolean): number
	return if phone then FeelLogic.CRACK_PHONE else FeelLogic.CRACK_DESKTOP
end

-- Parts a request gets: none under reduced motion, else the request clamped to the cap (and to what is still free in the pool).
function FeelLogic.DebrisCount(requested: number, phone: boolean, reduced: boolean, free: number?): number
	if reduced then
		return 0
	end
	local n = math.min(math.max(math.floor(requested), 0), FeelLogic.DebrisCap(phone))
	return if free then math.min(n, math.max(free, 0)) else n
end

export type Slot = { Angle: number, Radius: number, Ring: number, Delay: number, Yaw: number }

-- Slots of a debris ring set: `rings` rings (1-2 used; inner at 60% radius, outer at 100%), count split evenly (the
-- remainder goes outward), each ring starting 40 ms after the previous so the pop travels outward. Yaw 8-20 degrees, fixed.
function FeelLogic.Layout(count: number, radius: number, rings: number?): { Slot }
	local slots: { Slot } = {}
	local r = math.max(rings or 1, 1)
	local made = 0
	for ring = 1, r do
		local n = count // r + (if ring == r then count % r else 0)
		local rad = if r == 1 then radius else radius * (0.6 + 0.4 * (ring - 1) / (r - 1))
		for i = 1, n do
			made += 1
			table.insert(slots, {
				Angle = math.pi * 2 * (i - 1 + (ring - 1) * 0.5) / n,
				Radius = rad,
				Ring = ring,
				Delay = (ring - 1) * FeelLogic.RING_DELAY_S,
				Yaw = 8 + (made * 7) % 13,
			})
		end
	end
	return slots
end

-- Height factor of one debris block `age` seconds after the effect: 0 before its delay, Back Out up over `pop`, 1 while
-- held, back to 0 over `sink`. Second result false once it is done (return the part to the pool).
function FeelLogic.DebrisHeight(age: number, delay: number, pop: number, hold: number, sink: number): (number, boolean)
	local a = age - delay
	if a < 0 then
		return 0, true
	elseif a < pop then
		return FeelLogic.BackOut(a / pop), true
	elseif a < pop + hold then
		return 1, true
	elseif a < pop + hold + sink then
		return 1 - (a - pop - hold) / sink, true
	end
	return 0, false
end

-- Presets -----------------------------------------------------------------------------------------------------
-- Playbook numbers. hit = frames at 60 fps; punch = { fovDelta (negative = zoom in), ms }; flash = { alpha, ms } (colour
-- in Feel); vignette = { alpha, inMs, holdMs, outMs }; slowmo = { scale, ms }; debris = { Count, Radius, Rings };
-- dust = radius; crack = { size, ms }. Feel.Play multiplies trauma / radii / counts by its `scale` argument.

export type Preset = {
	trauma: number,
	decay: number?,
	freq: number?,
	roll: boolean?,
	hit: number?,
	punch: { number }?,
	flash: { number }?,
	vignette: { number }?,
	slowmo: { number }?,
	debris: { Count: number, Radius: number, Rings: number? }?,
	dust: number?,
	crack: { number }?,
}

FeelLogic.Presets = table.freeze({
	SlamLight = { trauma = 0.35, hit = 3, dust = 5, debris = { Count = 6, Radius = 5, Rings = 1 } },
	SlamHeavy = {
		trauma = 0.7,
		decay = 1.2,
		hit = 6,
		punch = { -3, 150 },
		flash = { 0.25, 80 },
		dust = 9,
		debris = { Count = 12, Radius = 9, Rings = 2 },
		crack = { 9, 2500 },
	},
	PhaseChange = {
		trauma = 0.8,
		decay = 0.8,
		freq = 12,
		roll = true,
		hit = 15,
		punch = { -6, 500 },
		flash = { 0.35, 100 },
		vignette = { 0.4, 120, 200, 500 },
		slowmo = { 0.3, 500 },
		dust = 14,
		debris = { Count = 12, Radius = 12, Rings = 2 },
	},
	ParryFreeze = {
		trauma = 0.5,
		hit = 9,
		punch = { -2, 120 },
		flash = { 0.3, 100 },
		vignette = { 0.35, 40, 60, 100 },
	},
	RushImpact = { trauma = 0.5, hit = 4, punch = { -2, 150 }, dust = 6 },
	MeteorImpact = {
		trauma = 0.8,
		hit = 5,
		punch = { -5, 200 },
		flash = { 0.35, 200 },
		dust = 8,
		debris = { Count = 12, Radius = 8, Rings = 2 },
		crack = { 8, 3000 },
	},
	BossDeath = {
		trauma = 1,
		decay = 0.7,
		freq = 10,
		roll = true,
		hit = 12,
		punch = { -6, 600 },
		flash = { 0.5, 250 },
		vignette = { 0.45, 150, 250, 700 },
		slowmo = { 0.3, 800 },
		dust = 16,
		debris = { Count = 12, Radius = 12, Rings = 2 },
	},
	Roar = { trauma = 0.45, decay = 0.6, freq = 10, roll = true, punch = { 2, 400 }, dust = 12 },
})

return FeelLogic
