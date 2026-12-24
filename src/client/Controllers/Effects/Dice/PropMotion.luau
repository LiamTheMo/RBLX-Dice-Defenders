--!strict
-- Dense-clip baker for the modelled effect props of the dice (tools/gen_dice_props.py; M05 / M06: tools/gen_joker_growth_props.py). A
-- motion is a plain function of the clip's 0..1 time; it is sampled once at require into the FxAnimLogic track format.
-- Pose fields (all optional): x y z = where the prop's modelling origin sits (studs, die centre = 0, die floor = FLOOR); lean / yaw /
-- pitch / roll in radians, applied lean(X) * yaw(Y) * pitch(X) * roll(Z); s = size, sx sy sz = extra stretch; a = opacity.
-- Motions are written with the viewer on -Z (where a prop's front points). The match camera stands on +Z of an unturned frame, so
-- the baker turns every clip half a turn, except "lane" clips: their frame looks down the lane (-Z) at the target. "aim" = a flight
-- whose frame looks at the target too (a prop's front leads).
local PropMeshes = require(script.Parent.PropMeshes)

local PropMotion = {}

PropMotion.FLOOR = -1.9 -- board floor under the centre of the 4-stud die

export type Pose = {
	x: number?,
	y: number?,
	z: number?,
	lean: number?,
	yaw: number?,
	pitch: number?,
	roll: number?,
	s: number?,
	sx: number?,
	sy: number?,
	sz: number?,
	a: number?,
}
export type Motion = (number) -> Pose

local FPS = 30

-- Mesh centre measured from the modelling origin (printed by the generator, Assets/.../W3/joker_growth_props.json).
local CENTRE: { [string]: { number } } = {
	JokerCards = { 0, 0, -0.142 },
	JokerCrown = { 0, 0.395, 0 },
	JokerFan = { 0, 2.774, 0.105 },
	JokerHalfPink = { -2.76, 0, 0 },
	JokerHalfGold = { -2.76, 0, 0 },
	JokerStorm = { 0.273, 0.061, -0.334 },
	GrowWings = { 0, 1.407, 2.002 },
	GrowGarden = { 0.067, 0.744, 0.188 },
	GrowVines = { 0, 0.408, 0 },
	GrowTwist = { 0, 1.416, 0 },
	GrowBlossom = { 0, 1.492, 0 },
	GrowBud = { 0.05, 1.195, 0 },
	GrowSeed = { 0, 0.973, 0 },
	GrowThorns = { 0.13, 2.083, 0.01 },
	GrowRoots = { 0.065, 0.684, -0.073 },
	GrowPod = { 0, 1.195, 0 },
	GrowSprouts = { -0.27, 0.776, 0.181 },
	GrowBramble = { 0.048, 0.938, 0.103 },
}
local ZERO = { 0, 0, 0 }

-- 0..1 progress of t inside [from, to].
function PropMotion.span(t: number, from: number, to: number): number
	return math.clamp((t - from) / (to - from), 0, 1)
end

function PropMotion.out(t: number): number
	return 1 - (1 - t) ^ 3
end

-- Ease out with a small overshoot (props pop open).
function PropMotion.back(t: number): number
	return 1 + 2.7 * (t - 1) ^ 3 + 1.7 * (t - 1) ^ 2
end

-- Opacity that opens until `up` and closes from `down` to the end of the clip (always 0 on the last frame).
function PropMotion.fade(t: number, up: number, down: number): number
	return math.min(1, t / up, (1 - t) / (1 - down))
end

local EASE = {
	line = function(u)
		return u
	end,
	out = PropMotion.out,
	back = PropMotion.back,
	["in"] = function(u)
		return u ^ 3
	end,
	inout = function(u)
		return u * u * (3 - 2 * u)
	end,
}
local UNIT = { s = 1, sx = 1, sy = 1, sz = 1, a = 1 }

-- Keyframed one-shot: { { time, pose, ease into it = "out" } ... }; a field left out keeps its last value. Fades in over the first `up`
-- and out from `down` (parts of the first..last key window; the prop is invisible outside it).
function PropMotion.keys(list: { { any } }, up: number?, down: number?): Motion
	local keys, last = {}, {}
	for i, k in list do
		local pose = table.clone(last)
		for f, v in k[2] do
			pose[f] = v
		end
		keys[i], last = { k[1], pose, EASE[k[3] or "out"] }, pose
	end
	local from, to = keys[1][1], keys[#keys][1]
	return function(t)
		local i = 1
		while i < #keys - 1 and t > keys[i + 1][1] do
			i += 1
		end
		local a, b = keys[i], keys[i + 1]
		local u = b[3](PropMotion.span(t, a[1], b[1]))
		local pose = {}
		for f, v in b[2] do
			local w = a[2][f] or UNIT[f] or 0
			pose[f] = w + (v - w) * u
		end
		pose.a = (pose.a or 1) * math.max(0, PropMotion.fade(PropMotion.span(t, from, to), up or 0.12, down or 0.75))
		return pose
	end
end

-- Ready-made one-shots; `o` overrides any pose field, plus `at` (0..1 start) and `turn` (yaw over the clip) where named.
local function with(pose: any, o: any?): any
	for f, v in o or {} do
		if f ~= "at" and f ~= "turn" and f ~= "to" then
			pose[f] = v
		end
	end
	return pose
end

-- Pops open at height y to size s, hangs, swells a little and fades.
function PropMotion.pop(y: number, s: number, o: any?): Motion
	local at, turn = o and o.at or 0, o and o.turn or 0
	return PropMotion.keys({
		{ at, with({ y = y, s = s * 0.15 }, o) },
		{ at + (1 - at) * 0.4, { s = s, yaw = turn * 0.7 }, "back" },
		{ 1, { s = s * 1.1, yaw = turn }, "line" },
	}, 0.08, 0.65)
end

-- Grows out of the floor point y0 up to y1 while turning, then sinks back a little.
function PropMotion.rise(y0: number, y1: number, s: number, o: any?): Motion
	local at, turn = o and o.at or 0, o and o.turn or 0
	return PropMotion.keys({
		{ at, with({ y = y0, s = s * 0.6, sy = 0.2 }, o) },
		{ at + (1 - at) * 0.45, { y = y1, s = s, sy = 1.08, yaw = turn * 0.7 }, "back" },
		{ 1, { y = y1 - 0.2, sy = 1, yaw = turn }, "line" },
	}, 0.08, 0.7)
end

-- Falls from `from` studs above, hits y at 35 %, squashes and settles.
function PropMotion.slam(y: number, s: number, from: number, o: any?): Motion
	local at = o and o.at or 0
	local w = 1 - at
	return PropMotion.keys({
		{ at, with({ y = y + from, s = s * 0.85, sy = 1.15 }, o) },
		{ at + w * 0.35, { y = y, s = s, sy = 1 }, "in" },
		{ at + w * 0.45, { sy = 0.82 } },
		{ at + w * 0.6, { sy = 1 }, "back" },
		{ 1, { y = y - 0.1 }, "line" },
	}, 0.08, 0.75)
end

-- Flat shape spreads over the floor (or the height y) from s0 to s1.
function PropMotion.spread(y: number, s0: number, s1: number, o: any?): Motion
	local at, turn = o and o.at or 0, o and o.turn or 0
	return PropMotion.keys({
		{ at, with({ y = y, s = s0 }, o) },
		{ at + (1 - at) * 0.7, { s = s1, yaw = turn * 0.8 } },
		{ 1, { s = s1 * 1.06, yaw = turn }, "line" },
	}, 0.08, 0.55)
end

-- A blade swings across the front: dir 1 / -1, tilt of the cut in rad.
function PropMotion.swing(y: number, s: number, dir: number, o: any?): Motion
	local at = o and o.at or 0
	return PropMotion.keys({
		{ at, with({ x = dir * 0.9, y = y + 0.5, z = -0.6, lean = 0.3, roll = dir * 1.3, s = s * 0.6 }, o) },
		{ at + (1 - at) * 0.4, { x = 0, y = y, roll = 0, s = s } },
		{ 1, { x = -dir * 0.3, y = y - 0.2, roll = -dir * 0.45, s = s * 1.06 }, "line" },
	}, 0.1, 0.5)
end

-- Drawn in: starts big and thin round the point, ends small on it.
function PropMotion.pull(y: number, s0: number, s1: number, o: any?): Motion
	local at, turn = o and o.at or 0, o and o.turn or 0
	return PropMotion.keys({
		{ at, with({ y = y, s = s0 }, o) },
		{ 1, { s = s1, yaw = turn }, "in" },
	}, 0.2, 0.85)
end

-- Projectile: opens at once and rolls `spin` rad on the way.
function PropMotion.shot(s: number, spin: number?, o: any?): Motion
	return PropMotion.keys(
		{
			{ 0, with({ s = s * 0.7 }, o) },
			{ 0.2, { s = s, roll = (spin or 0) * 0.2 } },
			{ 1, { roll = spin or 0 }, "line" },
		},
		0.05,
		0.999
	)
end

-- Endless idle around `pose`: bob (studs), laps (whole yaw turns per clip), turn / rock / nod (yaw / roll / lean swing, rad), beats
-- (swings per clip, whole), phase (0..1), orbit (radius: the pose itself circles, laps times), spin (whole roll turns per clip).
function PropMotion.hover(pose: Pose, o: { [string]: number }): Motion
	local tau = math.pi * 2
	return function(t)
		local p: any = table.clone(pose)
		local w = math.sin(tau * ((o.beats or 1) * t + (o.phase or 0)))
		local lap = tau * ((o.laps or 0) * t + (if o.orbit then o.phase or 0 else 0))
		p.y = (p.y or 0) + (o.bob or 0) * w
		p.yaw = (p.yaw or 0) + lap + (o.turn or 0) * w
		p.roll = (p.roll or 0) + (o.rock or 0) * w + tau * (o.spin or 0) * t
		p.lean = (p.lean or 0) + (o.nod or 0) * w
		if o.orbit then
			p.x, p.z = (p.x or 0) - o.orbit * math.sin(lap), (p.z or 0) - o.orbit * math.cos(lap)
			p.y += (o.tilt or 0) * math.sin(lap)
		end
		return p
	end
end

-- The same motion on a prop `k` times as big.
function PropMotion.scaled(f: Motion, k: number): Motion
	return function(t)
		local pose = table.clone(f(t))
		pose.s = (pose.s or 1) * k
		return pose
	end
end

-- Left and right half of a pair from one motion: side = 1 on the viewer's left, -1 on the right (Blender +x lands on Roblox -x).
function PropMotion.pair(left: string, right: string, pose: (number) -> Motion, opts: any?): ({ any }, { any })
	return { "left", left, pose(1), opts }, { "right", right, pose(-1), opts }
end

local function mul(ax, ay, az, aw, bx, by, bz, bw)
	return aw * bx + ax * bw + ay * bz - az * by,
		aw * by - ax * bz + ay * bw + az * bx,
		aw * bz + ax * by - ay * bx + az * bw,
		aw * bw - ax * bx - ay * by - az * bz
end

function PropMotion.rotation(p: Pose): (number, number, number, number)
	local l, y, i, r = (p.lean or 0) / 2, (p.yaw or 0) / 2, (p.pitch or 0) / 2, (p.roll or 0) / 2
	local qx, qy, qz, qw = mul(math.sin(l), 0, 0, math.cos(l), 0, math.sin(y), 0, math.cos(y))
	qx, qy, qz, qw = mul(qx, qy, qz, qw, math.sin(i), 0, 0, math.cos(i))
	return mul(qx, qy, qz, qw, 0, 0, math.sin(r), math.cos(r))
end

local function bake(mesh: string, motion: Motion, frames: number, loop: boolean, turn: boolean)
	local prop = PropMeshes[mesh]
	local c = if prop then prop.Centre else CENTRE[mesh] or ZERO
	local pos, rot, scale, alpha = {}, {}, {}, {}
	for f = 0, frames - 1 do
		local p = motion(f / (if loop then frames else frames - 1))
		local s = p.s or 1
		local sx, sy, sz = s * (p.sx or 1), s * (p.sy or 1), s * (p.sz or 1)
		local qx, qy, qz, qw = PropMotion.rotation(p)
		local vx, vy, vz = c[1] * sx, c[2] * sy, c[3] * sz -- centre offset, turned with the prop
		local tx, ty, tz = 2 * (qy * vz - qz * vy), 2 * (qz * vx - qx * vz), 2 * (qx * vy - qy * vx)
		local h = if turn then -1 else 1
		table.insert(pos, h * ((p.x or 0) + vx + qw * tx + qy * tz - qz * ty))
		table.insert(pos, (p.y or 0) + vy + qw * ty + qz * tx - qx * tz)
		table.insert(pos, h * ((p.z or 0) + vz + qw * tz + qx * ty - qy * tx))
		if turn then
			qx, qy, qz, qw = mul(0, 1, 0, 0, qx, qy, qz, qw)
		end
		for _, v in { qx, qy, qz, qw } do
			table.insert(rot, v)
		end
		for _, v in { sx, sy, sz } do
			table.insert(scale, v)
		end
		table.insert(alpha, math.clamp(p.a or 1, 0, 1))
	end
	return { Pos = pos, Rot = rot, Scale = scale, Alpha = alpha }
end

-- tracks: { [clip_track] = { mesh key, motion } }. A "flight" clip's last frame is its impact.
function PropMotion.clip(
	seconds: number,
	loop: boolean,
	tracks: { [string]: { any } },
	kind: ("flight" | "lane" | "aim")?
)
	local frames = math.max(8, math.ceil(seconds * FPS))
	local out = {}
	for name, t in tracks do
		out[name] = bake(t[1], t[2], frames, loop, kind ~= "lane" and kind ~= "aim")
	end
	return {
		Fps = frames / seconds,
		Frames = frames,
		Duration = seconds,
		Loop = loop,
		Tracks = out,
		Aim = kind == "aim",
		Events = if kind == "flight" or kind == "aim" then { impact = frames } else {},
	}
end

return PropMotion
