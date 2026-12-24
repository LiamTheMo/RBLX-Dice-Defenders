--!strict
-- Pure logic of the held-weapon pose player (no Instances, so specs run it headless): swing cooldown, tap detection, blend
-- weights and sampling of the baked Motor6D.Transform clips in Shared/WeaponAnims. Used by the client WeaponController and, for
-- the cooldown, by the server (WeaponService).
-- Clip layout: per joint one flat array, 7 numbers per frame (px py pz qx qy qz qw). A looping clip stores Frames samples (the
-- seam sample is dropped), a one-shot clip Frames + 1 (the last equals the idle pose).

local WeaponPlayer = {}

WeaponPlayer.BlendIn = 0.12 -- seconds from the animator pose into the clip (same as BossAbilityPlayer)
WeaponPlayer.BlendOut = 0.25 -- seconds from the last clip pose back to the idle hold
WeaponPlayer.TapMaxSeconds = 0.35 -- a touch counts as a tap when it ends within this and moves less than TapMaxPixels
WeaponPlayer.TapMaxPixels = 12
WeaponPlayer.ServerSlack = 0.85 -- the server accepts a swing after this share of the cooldown (network jitter)

export type Clip = { Frames: number, Loop: boolean, Joints: { [string]: { number } } }

-- A weapon timing (cooldown, clip, hit delay, sound delay) at room speed `mult` (1 to 3): the whole attack runs `mult` times faster.
function WeaponPlayer.ScaledSeconds(sec: number, mult: number): number
	return sec / math.max(mult, 1)
end

-- A swing may start once the cooldown AND the clip itself are over (`last` = start time of the previous one, nil = none).
function WeaponPlayer.CanSwing(now: number, last: number?, cooldown: number, clipSeconds: number): boolean
	return last == nil or now - last >= math.max(cooldown, clipSeconds)
end

-- Server side: the same test without the clip, shortened by the jitter slack.
function WeaponPlayer.ServerAccepts(now: number, last: number?, cooldown: number): boolean
	return last == nil or now - last >= cooldown * WeaponPlayer.ServerSlack
end

function WeaponPlayer.IsTap(dx: number, dy: number, seconds: number): boolean
	return seconds <= WeaponPlayer.TapMaxSeconds and dx * dx + dy * dy <= WeaponPlayer.TapMaxPixels ^ 2
end

-- Blend weight of a one-shot clip `t` seconds after it started: ramps in, holds 1 until the clip ends, ramps out; nil once the
-- blend-out is over (or before the start).
function WeaponPlayer.Weight(clipSeconds: number, t: number): number?
	if t < 0 or t > clipSeconds + WeaponPlayer.BlendOut then
		return nil
	end
	if t > clipSeconds then
		return 1 - (t - clipSeconds) / WeaponPlayer.BlendOut
	end
	return math.min(1, t / WeaponPlayer.BlendIn)
end

-- Fade-in weight of the idle hold `t` seconds after it began (1 from then on).
function WeaponPlayer.FadeIn(t: number): number
	return math.clamp(t / WeaponPlayer.BlendIn, 0, 1)
end

-- Picks the idle and attack clip out of a generated module: the Icicle layout nests them by name under Clips, the Wooden Bat
-- layout has Idle / Swing at the top.
function WeaponPlayer.Resolve(raw: any, idleName: string, attackName: string): (Clip?, Clip?)
	if type(raw) ~= "table" then
		return nil, nil
	end
	if type(raw.Clips) == "table" then
		return raw.Clips[idleName], raw.Clips[attackName]
	end
	return raw.Idle, raw.Swing
end

function WeaponPlayer.Seconds(clip: Clip, fps: number): number
	return clip.Frames / fps
end

-- The sample at fractional frame `frame` of one joint's array: position lerp and shortest-path quaternion nlerp. A loop wraps,
-- a one-shot clamps to its last frame. Returns px, py, pz, qx, qy, qz, qw.
function WeaponPlayer.Sample(
	data: { number },
	frames: number,
	loop: boolean,
	frame: number
): (number, number, number, number, number, number, number)
	local i0, i1, a
	if loop then
		frame = frame % frames
		i0 = math.floor(frame)
		a = frame - i0
		i1 = (i0 + 1) % frames
	else
		frame = math.clamp(frame, 0, frames)
		i0 = math.min(math.floor(frame), frames)
		a = frame - i0
		i1 = math.min(i0 + 1, frames)
	end
	local p, q = i0 * 7, i1 * 7
	local qx0, qy0, qz0, qw0 = data[p + 4], data[p + 5], data[p + 6], data[p + 7]
	local qx1, qy1, qz1, qw1 = data[q + 4], data[q + 5], data[q + 6], data[q + 7]
	if qx0 * qx1 + qy0 * qy1 + qz0 * qz1 + qw0 * qw1 < 0 then
		qx1, qy1, qz1, qw1 = -qx1, -qy1, -qz1, -qw1
	end
	local qx, qy, qz, qw = qx0 + (qx1 - qx0) * a, qy0 + (qy1 - qy0) * a, qz0 + (qz1 - qz0) * a, qw0 + (qw1 - qw0) * a
	local len = math.sqrt(qx * qx + qy * qy + qz * qz + qw * qw)
	if len < 1e-9 then
		qx, qy, qz, qw, len = 0, 0, 0, 1, 1
	end
	return data[p + 1] + (data[q + 1] - data[p + 1]) * a,
		data[p + 2] + (data[q + 2] - data[p + 2]) * a,
		data[p + 3] + (data[q + 3] - data[p + 3]) * a,
		qx / len,
		qy / len,
		qz / len,
		qw / len
end

return WeaponPlayer
