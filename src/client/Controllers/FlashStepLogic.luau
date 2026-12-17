--!strict
-- Pure rules of the flash step (FlashStepController): distance clamp, ease, cooldown, camera lag spring, FOV envelope.
-- No Instances or services, so it runs headless (tests/luau/flashstep.spec.luau).

local FlashStepLogic = {}

FlashStepLogic.DISTANCE = 12 -- studs, the fixed step length
FlashStepLogic.DURATION = 0.18 -- seconds of travel
FlashStepLogic.COOLDOWN = 0 -- seconds between steps (none: only one step runs at a time)
FlashStepLogic.VANISH = 0.06 -- seconds to fade out at the start
FlashStepLogic.REAPPEAR = 0.22 -- seconds to fade back in (and for the black to clear)
FlashStepLogic.FOV_DELTA = 4 -- degrees the camera widens at the peak
FlashStepLogic.FOV_DELTA_REDUCED = 2 -- reducedMotion
FlashStepLogic.LAG = 2 -- studs the camera trails behind at the peak
FlashStepLogic.SPRING = 14 -- camera spring stiffness (rad/s), critically damped
FlashStepLogic.MARGIN = 1.6 -- studs kept clear of a wall (body radius)

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- Travel distance given the nearest obstacle ahead (nil or non-finite = clear). Never negative, never past `wanted`.
function FlashStepLogic.Travel(wanted: number, obstacle: number?, margin: number?): number
	if not finite(wanted) or wanted <= 0 then
		return 0
	end
	if not finite(obstacle) then
		return wanted
	end
	return math.clamp((obstacle :: number) - (margin or FlashStepLogic.MARGIN), 0, wanted)
end

-- Ease-out cubic: fast launch, soft landing. u clamps to 0..1.
function FlashStepLogic.EaseOut(u: number): number
	u = math.clamp(if finite(u) then u else 0, 0, 1)
	return 1 - (1 - u) ^ 3
end

-- Horizontal unit direction: the move input if it has any, else the facing, else nil.
function FlashStepLogic.Direction(move: Vector3, look: Vector3): Vector3?
	for _, v in { move, look } do
		local m = math.sqrt(v.X * v.X + v.Z * v.Z)
		if m > 0.05 then
			return Vector3.new(v.X / m, 0, v.Z / m)
		end
	end
	return nil
end

function FlashStepLogic.Ready(now: number, last: number?, cooldown: number?): boolean
	return last == nil or now - last >= (cooldown or FlashStepLogic.COOLDOWN)
end

-- Cooldown ring fill 0..1 (1 = ready).
function FlashStepLogic.Fill(now: number, last: number?, cooldown: number?): number
	local cd = cooldown or FlashStepLogic.COOLDOWN
	if last == nil or cd <= 0 then
		return 1
	end
	return math.clamp((now - last) / cd, 0, 1)
end

-- Camera lag: one critically damped spring step of offset x (velocity v) toward target. Stable for any dt.
function FlashStepLogic.Spring(x: number, v: number, target: number, dt: number, omega: number?): (number, number)
	local w = omega or FlashStepLogic.SPRING
	dt = math.clamp(dt, 0, 0.1)
	local d = x - target
	local e = math.exp(-w * dt)
	local nv = (v - w * (v + w * d) * dt) * e
	return target + (d + (v + w * d) * dt) * e, nv
end

-- FOV widening over the step (u 0..1): quick rise, long ease back; 0 at both ends.
function FlashStepLogic.FovEnvelope(u: number): number
	u = math.clamp(if finite(u) then u else 0, 0, 1)
	local rise = 0.3
	if u < rise then
		return math.sin(u / rise * math.pi / 2)
	end
	return math.cos((u - rise) / (1 - rise) * math.pi / 2)
end

return FlashStepLogic
