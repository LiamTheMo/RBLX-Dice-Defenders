--!strict
-- Pure sampler of DENSE baked clips (ruling W-010; same idea as BossWalk.PoseClip). No Instances, plain numbers.
-- Clip = { Fps, Frames, Duration?, Loop?, Events = {[name] = frame}?, Tracks = {[track] = Track} }
-- Track = { Pos, Rot, Scale, Alpha } flat per-frame arrays, any omitted = held at its default:
--   Pos 3 per frame (studs, anchor-relative, Roblox axes) | Rot 4 (quat x,y,z,w) | Scale 3 | Alpha 1 (0..1 opacity)
-- Between frames: lerp pos / scale / alpha, nlerp rot (shortest arc). Outside 0..duration: clamp (or wrap when Loop).

export type Track = { Pos: { number }?, Rot: { number }?, Scale: { number }?, Alpha: { number }? }
export type Clip = {
	Fps: number,
	Frames: number,
	Duration: number?,
	Loop: boolean?,
	Events: { [string]: number }?,
	Tracks: { [string]: Track },
}
export type Sample = {
	px: number,
	py: number,
	pz: number,
	qx: number,
	qy: number,
	qz: number,
	qw: number,
	sx: number,
	sy: number,
	sz: number,
	alpha: number,
}

local FxAnimLogic = {}

local STRIDE = { Pos = 3, Rot = 4, Scale = 3, Alpha = 1 }

-- Seconds the clip runs (frames / fps unless the clip states a Duration).
function FxAnimLogic.duration(clip: Clip): number
	return clip.Duration or clip.Frames / clip.Fps
end

function FxAnimLogic.done(clip: Clip, t: number): boolean
	return clip.Loop ~= true and t >= FxAnimLogic.duration(clip)
end

-- Authoring / data check: error string or nil.
function FxAnimLogic.validate(clip: Clip): string?
	if type(clip.Fps) ~= "number" or clip.Fps <= 0 or type(clip.Frames) ~= "number" or clip.Frames < 1 then
		return "Fps > 0 and Frames >= 1 required"
	end
	for name, track in clip.Tracks do
		for field, stride in STRIDE do
			local arr = (track :: any)[field]
			if arr ~= nil and #arr ~= stride * clip.Frames then
				return ("track %s.%s needs %d numbers, has %d"):format(name, field, stride * clip.Frames, #arr)
			end
		end
	end
	for name, frame in clip.Events or {} do
		if type(frame) ~= "number" or frame < 0 or frame > clip.Frames then
			return "event " .. name .. " outside the clip"
		end
	end
	return nil
end

-- Sample one track at time t (seconds). `out` is reused when given (no allocation in the render loop).
function FxAnimLogic.sample(clip: Clip, trackName: string, t: number, out: Sample?): Sample
	local track = clip.Tracks[trackName]
	if track == nil then
		error("no track " .. tostring(trackName), 2)
	end
	local frames = clip.Frames
	local f = t * clip.Fps
	local i0: number, i1: number, k: number
	if clip.Loop then
		f = f % frames
		i0 = math.floor(f)
		i1 = (i0 + 1) % frames
		k = f - i0
	else
		f = math.clamp(f, 0, frames - 1)
		i0 = math.floor(f)
		i1 = math.min(i0 + 1, frames - 1)
		k = f - i0
	end
	local s: Sample = out
		or { px = 0, py = 0, pz = 0, qx = 0, qy = 0, qz = 0, qw = 1, sx = 1, sy = 1, sz = 1, alpha = 1 }
	local pos, rot, scale, alpha = track.Pos, track.Rot, track.Scale, track.Alpha
	if pos then
		local a, b = i0 * 3, i1 * 3
		s.px, s.py, s.pz =
			pos[a + 1] + (pos[b + 1] - pos[a + 1]) * k,
			pos[a + 2] + (pos[b + 2] - pos[a + 2]) * k,
			pos[a + 3] + (pos[b + 3] - pos[a + 3]) * k
	else
		s.px, s.py, s.pz = 0, 0, 0
	end
	if rot then
		local a, b = i0 * 4, i1 * 4
		local bx, by, bz, bw = rot[b + 1], rot[b + 2], rot[b + 3], rot[b + 4]
		local ax, ay, az, aw = rot[a + 1], rot[a + 2], rot[a + 3], rot[a + 4]
		if ax * bx + ay * by + az * bz + aw * bw < 0 then
			bx, by, bz, bw = -bx, -by, -bz, -bw
		end
		local x, y, z, w = ax + (bx - ax) * k, ay + (by - ay) * k, az + (bz - az) * k, aw + (bw - aw) * k
		local len = math.sqrt(x * x + y * y + z * z + w * w)
		if len < 1e-9 then
			x, y, z, w, len = 0, 0, 0, 1, 1
		end
		s.qx, s.qy, s.qz, s.qw = x / len, y / len, z / len, w / len
	else
		s.qx, s.qy, s.qz, s.qw = 0, 0, 0, 1
	end
	if scale then
		local a, b = i0 * 3, i1 * 3
		s.sx, s.sy, s.sz =
			scale[a + 1] + (scale[b + 1] - scale[a + 1]) * k,
			scale[a + 2] + (scale[b + 2] - scale[a + 2]) * k,
			scale[a + 3] + (scale[b + 3] - scale[a + 3]) * k
	else
		s.sx, s.sy, s.sz = 1, 1, 1
	end
	s.alpha = if alpha then alpha[i0 + 1] + (alpha[i1 + 1] - alpha[i0 + 1]) * k else 1
	return s
end

-- Event names crossed in (t0, t1], in time order (pass t0 < 0 on the first call so a frame-0 event fires).
-- A looping clip also reports events across the wrap.
function FxAnimLogic.events(clip: Clip, t0: number, t1: number): { string }
	local list: { { name: string, at: number } } = {}
	local dur = FxAnimLogic.duration(clip)
	local function collect(a: number, b: number, shift: number)
		for name, frame in clip.Events or {} do
			local at = frame / clip.Fps
			if at > a and at <= b then
				table.insert(list, { name = name, at = at + shift })
			end
		end
	end
	if clip.Loop and t1 > t0 and dur > 0 then
		local cycle0 = math.floor(math.max(t0, 0) / dur)
		local cycle1 = math.floor(t1 / dur)
		for c = cycle0, cycle1 do
			local base = c * dur
			collect(if c == cycle0 then t0 - base else -1, if c == cycle1 then t1 - base else dur, base)
		end
	else
		collect(t0, t1, 0)
	end
	table.sort(list, function(x, y)
		if x.at ~= y.at then
			return x.at < y.at
		end
		return x.name < y.name
	end)
	local out = {}
	for i, e in list do
		out[i] = e.name
	end
	return out
end

return FxAnimLogic
