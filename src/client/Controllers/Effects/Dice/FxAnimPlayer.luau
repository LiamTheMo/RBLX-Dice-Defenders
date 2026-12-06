--!strict
-- View half of the baked-clip system (sampler: FxAnimLogic). Drives pooled neon MeshParts (FxLib.Part) from a dense
-- clip: part.CFrame = anchor * clip pose, Size = trackSize * dieScale * clip scale, Transparency from clip alpha.
-- ONE shared Heartbeat connection for every active clip (connected on first Play, dropped when none is left), at most
-- MAX_CLIPS at once (over it Play returns nil: skip the flourish, never gameplay). Nothing is created or destroyed in
-- the step; parts go back to the pool on Done / Stop / Clear. Studio / client only (needs Instances).
--   Player.Play(clip, anchor, tracks, opts?) -> Handle?
--     anchor  CFrame, or a function returning one (follows a moving die / enemy)
--     tracks  { [clipTrack] = { mesh = FxMeshes key, size = Vector3 (studs at the 4-stud die), color = Color3?,
--               baseTransparency = number? (default 0; 1 - alpha * (1 - base)), neon = boolean? (default true) } }
--     opts    { speed = 1, dieScale = 1 (dieSize / 4), parent = Instance?, onEvent = (name) -> ()?, onDone = () -> ()?,
--               paused = boolean? }
--   Handle: Stop(), Pause(on?), Seek(t) (absolute seconds, renders one frame, no clock: deterministic captures), Time(), Done()
--   Player.timeScale multiplies every clip's speed (lab slow-mo); Player.Clear() stops everything.

local RunService = game:GetService("RunService")

local FxAnimLogic = require(script.Parent.FxAnimLogic)

export type TrackSpec = { mesh: string, size: Vector3, color: Color3?, baseTransparency: number?, neon: boolean? }
export type Opts = {
	speed: number?,
	dieScale: number?,
	parent: Instance?,
	onEvent: ((string) -> ())?,
	onDone: (() -> ())?,
	paused: boolean?,
}
export type Handle = {
	Stop: () -> (),
	Pause: (on: boolean?) -> (),
	Seek: (t: number) -> (),
	Time: () -> number,
	Done: () -> boolean,
}

local Player = {}

Player.MAX_CLIPS = 16
Player.timeScale = 1
local MIN_SIZE = 0.05

type Active = {
	clip: FxAnimLogic.Clip,
	anchor: any,
	parts: { [string]: MeshPart },
	specs: { [string]: TrackSpec },
	opts: Opts,
	t: number,
	prev: number,
	paused: boolean,
	done: boolean,
	sample: FxAnimLogic.Sample,
	last: { [string]: { cf: CFrame, size: Vector3, tr: number } },
}

local active: { Active } = {}
local conn: RBXScriptConnection? = nil
local fx: any = nil -- FxLib, resolved lazily (the headless runner has no Instances)

local function lib(): any
	if fx == nil then
		fx = require(script.Parent.Parent.FxLib)
	end
	return fx
end

local function render(a: Active)
	local anchor: CFrame = if type(a.anchor) == "function" then a.anchor() else a.anchor
	local k = a.opts.dieScale or 1
	for name, part in a.parts do
		local s = FxAnimLogic.sample(a.clip, name, a.t, a.sample)
		local spec = a.specs[name]
		local cf = anchor * CFrame.new(s.px * k, s.py * k, s.pz * k, s.qx, s.qy, s.qz, s.qw)
		local size = Vector3.new(
			math.max(spec.size.X * k * s.sx, MIN_SIZE),
			math.max(spec.size.Y * k * s.sy, MIN_SIZE),
			math.max(spec.size.Z * k * s.sz, MIN_SIZE)
		)
		local tr = 1 - math.clamp(s.alpha, 0, 1) * (1 - (spec.baseTransparency or 0))
		local last = a.last[name]
		if last == nil then
			last = { cf = cf, size = size, tr = tr }
			a.last[name] = last
			part.CFrame, part.Size, part.Transparency = cf, size, tr
		else
			if last.cf ~= cf then
				last.cf = cf
				part.CFrame = cf
			end
			if last.size ~= size then
				last.size = size
				part.Size = size
			end
			if last.tr ~= tr then
				last.tr = tr
				part.Transparency = tr
			end
		end
	end
end

local function fire(a: Active)
	local cb = a.opts.onEvent
	if cb then
		for _, name in FxAnimLogic.events(a.clip, a.prev, a.t) do
			cb(name)
		end
	end
	a.prev = a.t
end

local function finish(a: Active)
	if a.done then
		return
	end
	a.done = true
	for _, part in a.parts do
		lib().Release(part)
	end
	table.clear(a.parts)
	local i = table.find(active, a)
	if i then
		table.remove(active, i)
	end
	if #active == 0 and conn then
		conn:Disconnect()
		conn = nil
	end
	local cb = a.opts.onDone
	if cb then
		cb()
	end
end

-- Advance every clip by dt real seconds (exported so a lab / spec can step without the clock).
function Player.step(dt: number)
	for i = #active, 1, -1 do
		local a = active[i]
		if a and not a.paused then
			a.t += dt * (a.opts.speed or 1) * Player.timeScale
			render(a)
			fire(a)
			if FxAnimLogic.done(a.clip, a.t) then
				finish(a)
			end
		end
	end
end

function Player.Play(
	clip: FxAnimLogic.Clip,
	anchor: CFrame | () -> CFrame,
	tracks: { [string]: TrackSpec },
	opts: Opts?
): Handle?
	if #active >= Player.MAX_CLIPS then
		return nil
	end
	local o: Opts = opts or {}
	local a: Active = {
		clip = clip,
		anchor = anchor,
		parts = {},
		specs = tracks,
		opts = o,
		t = 0,
		prev = -1,
		paused = o.paused == true,
		done = false,
		sample = { px = 0, py = 0, pz = 0, qx = 0, qy = 0, qz = 0, qw = 1, sx = 1, sy = 1, sz = 1, alpha = 1 },
		last = {},
	}
	for name, spec in tracks do
		if clip.Tracks[name] == nil then
			continue -- a layer without baked motion stays with the layer builders
		end
		local part = lib().Part(spec.mesh, {
			Parent = o.parent or workspace,
			Color = spec.color,
			Material = if spec.neon == false then Enum.Material.SmoothPlastic else Enum.Material.Neon,
			Transparency = 1,
		})
		if part then
			a.parts[name] = part
		end
	end
	if next(a.parts) == nil then
		return nil
	end
	table.insert(active, a)
	render(a)
	fire(a)
	if conn == nil then
		conn = RunService.Heartbeat:Connect(Player.step)
	end
	return {
		Stop = function()
			finish(a)
		end,
		Pause = function(on: boolean?)
			a.paused = on ~= false
		end,
		Seek = function(t: number)
			if a.done then
				return
			end
			a.t = math.max(t, 0)
			render(a)
			a.prev = a.t
		end,
		Time = function()
			return a.t
		end,
		Done = function()
			return a.done
		end,
	}
end

function Player.Active(): number
	return #active
end

function Player.Clear()
	for i = #active, 1, -1 do
		finish(active[i])
	end
end

return Player
