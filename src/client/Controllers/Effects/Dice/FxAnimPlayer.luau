--!strict
-- View half of the baked-clip system (sampler: FxAnimLogic). Drives pooled neon MeshParts (FxLib.Part) from a dense
-- clip: part.CFrame = anchor * clip pose, Size = trackSize * dieScale * clip scale, Transparency from clip alpha.
-- ONE shared Heartbeat connection for every active clip (connected on first Play, dropped when none is left), at most
-- MAX_CLIPS at once (over it Play returns nil: skip the flourish, never gameplay). Nothing is created or destroyed in
-- the step; parts go back to the pool on Done / Stop / Clear. Studio / client only (needs Instances).
--   Player.Play(clip, anchor, tracks, opts?) -> Handle?
--     anchor  CFrame, or a function returning one (follows a moving die / enemy)
--     tracks  { [clipTrack] = { mesh = FxMeshes key, size = Vector3 (studs at the 4-stud die), color = Color3?,
--               baseTransparency = number? (default 0; 1 - alpha * (1 - base)), neon = boolean? (default true),
--               trail = { color0, color1, width, lifetime }? (a Trail, enabled after the first pose), halo = { size, color, lite }?
--               (ParticleEmitters on the part, locked to it) } }; the extras are destroyed with the part (Stop / Done / Clear)
--     opts    { speed = 1, dieScale = 1 (dieSize / 4), reach = studs a clip along -Z has to cover (stretched to end there)?, parent = Instance?, onEvent = (name) -> ()?, onDone = () -> ()?,
--               paused = boolean? }
--   Handle: Stop(), Pause(on?), Seek(t) (absolute seconds, renders one frame, no clock: deterministic captures), Time(), Done()
--   Player.timeScale multiplies every clip's speed (lab slow-mo); Player.Clear() stops everything.

local RunService = game:GetService("RunService")

local FxAnimLogic = require(script.Parent.FxAnimLogic)

export type TrackSpec = {
	mesh: string,
	size: Vector3,
	color: Color3?,
	baseTransparency: number?,
	neon: boolean?,
	trail: { color0: Color3, color1: Color3, width: number, lifetime: number }?, -- ribbon behind the part (studs at the 4-stud die)
	halo: { size: number, color: Color3, lite: boolean? }?, -- soft glow + flame wisp on the part (lite: glow only, fewer)
	anchor: (() -> CFrame)?, -- stands here instead of at the clip's anchor
}
export type Opts = {
	speed: number?,
	dieScale: number?,
	reach: number?,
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

Player.MAX_CLIPS = 48 -- every die idles, shoots and casts with clips: 15 idles (30 in 1v1) must leave room for shots and abilities
Player.timeScale = 1
local MIN_SIZE = 0.05

type Active = {
	clip: FxAnimLogic.Clip,
	anchor: any,
	parts: { [string]: MeshPart },
	extras: { Instance }, -- trails / halo emitters made for the parts, destroyed before the parts go back to the pool
	specs: { [string]: TrackSpec },
	opts: Opts,
	t: number,
	prev: number,
	paused: boolean,
	done: boolean,
	stretch: number,
	long: { [string]: boolean },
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
		local cf = (if spec.anchor then spec.anchor() else anchor)
			* CFrame.new(s.px * k, s.py * k, s.pz * k * a.stretch, s.qx, s.qy, s.qz, s.qw)
		local size = Vector3.new(
			math.max(spec.size.X * k * s.sx, MIN_SIZE),
			math.max(spec.size.Y * k * s.sy, MIN_SIZE),
			math.max(spec.size.Z * k * s.sz * (if a.long[name] then a.stretch else 1), MIN_SIZE)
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
	for _, extra in a.extras do
		extra:Destroy()
	end
	table.clear(a.extras)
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

-- How far (studs at the 4-stud die) a clip that runs down -Z gets, and which of its props are beams (they span the way, so they stretch).
local reachCache: { [FxAnimLogic.Clip]: { far: number, long: { [string]: boolean } } } = {}
function Player.reachOf(clip: FxAnimLogic.Clip, tracks: { [string]: TrackSpec }): (number, { [string]: boolean })
	local known = reachCache[clip]
	if known == nil then
		known = { far = 0, long = {} }
		for name, spec in tracks do
			local track = clip.Tracks[name]
			if track and track.Pos then
				local pos, scale = track.Pos, track.Scale
				for i = 1, #pos / 3 do
					local sx, sz = if scale then scale[i * 3 - 2] else 1, if scale then scale[i * 3] else 1
					local x, z = spec.size.X * sx, spec.size.Z * sz
					local beam = z > 12 and z > 1.4 * x
					known.long[name] = known.long[name] or beam
					known.far = math.max(known.far, -pos[i * 3] + (if beam then z / 2 else 0))
				end
			end
		end
		reachCache[clip] = known
	end
	return known.far, known.long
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

-- Trail + halo of one track part (Instances only at Play, never per frame). The Trail starts disabled: Play enables it after
-- the first pose so a pooled part's old position never draws a streak.
local function decorate(a: Active, part: MeshPart, spec: TrackSpec, k: number): Trail?
	local made: Trail? = nil
	local halo = spec.halo
	if halo then
		local at = Instance.new("Attachment")
		at.Parent = part
		table.insert(a.extras, at)
		local textures = require(script.Parent.Parent.FxTextures) :: any
		local function glow(tex: string, size: number, rate: number, life: number, trMid: number, spin: number)
			local e = Instance.new("ParticleEmitter")
			e.Texture = textures[tex].Texture
			e.Color = ColorSequence.new(halo.color)
			e.Size = NumberSequence.new(size * k)
			e.Lifetime = NumberRange.new(life)
			e.Rate = rate
			e.Speed = NumberRange.new(0)
			e.LightEmission = 1
			e.LockedToPart = true
			e.RotSpeed = NumberRange.new(-spin, spin)
			e.Rotation = NumberRange.new(0, 360)
			e.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.3, trMid),
				NumberSequenceKeypoint.new(1, 1),
			})
			e.Parent = at
		end
		glow("FxTex_SoftGlow", halo.size, if halo.lite then 2 else 3, 1, 0.45, 0)
		if not halo.lite then
			glow("FxTex_Wisp1", halo.size * 0.75, 7, 0.6, 0.45, 120)
		end
	end
	local tr = spec.trail
	if tr then
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		local half = tr.width * k / 2
		a0.Position, a1.Position = Vector3.new(0, half, 0), Vector3.new(0, -half, 0)
		a0.Parent, a1.Parent = part, part
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime = tr.lifetime
		t.FaceCamera = true
		t.LightEmission = 1
		t.MinLength = 0.02
		t.Color = ColorSequence.new(tr.color0, tr.color1)
		t.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		t.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.6, 0.5),
			NumberSequenceKeypoint.new(1, 0),
		})
		t.Enabled = false
		t.Parent = part
		table.insert(a.extras, a0)
		table.insert(a.extras, a1)
		table.insert(a.extras, t)
		made = t
	end
	return made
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
		extras = {},
		specs = tracks,
		opts = o,
		t = 0,
		prev = -1,
		paused = o.paused == true,
		done = false,
		stretch = 1,
		long = {},
		sample = { px = 0, py = 0, pz = 0, qx = 0, qy = 0, qz = 0, qw = 1, sx = 1, sy = 1, sz = 1, alpha = 1 },
		last = {},
	}
	if o.reach then
		local far, long = Player.reachOf(clip, tracks)
		if far > 3 then
			a.stretch, a.long = math.clamp(o.reach / (far * (o.dieScale or 1)), 0.35, 3), long
		end
	end
	local trails: { Trail } = {}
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
			local t = decorate(a, part, spec, o.dieScale or 1)
			if t then
				table.insert(trails, t)
			end
		end
	end
	if next(a.parts) == nil then
		return nil
	end
	table.insert(active, a)
	render(a)
	for _, t in trails do
		t.Enabled = true
	end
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
