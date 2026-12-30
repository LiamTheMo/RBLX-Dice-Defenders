--!strict
-- Shared runtime for 3D dice effects (rulings R3/R6): pooled MeshParts, pooled Trails/Beams, pooled
-- ParticleEmitters, one Heartbeat loop, global cap, easing/curves, quality tier. Policy (owner, 2026-11-27,
-- supersedes the old no-emitter rule): existing dice stay mesh-only; NEW effects may use layered
-- ParticleEmitters with built-in engine textures only (FxCore.EMITTER_TEXTURES), driven by EmitterLayers.
-- No uploads, SurfaceGui or Decal. After warm-up a pool only grows (Clone) up to its max; nothing is created per shot.
-- Pure logic lives in FxCore (tested headless); mesh ids/sizes come from FxMeshes (generated).

local AssetService = game:GetService("AssetService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local FxCore = require(script.Parent.FxCore)
local FxMeshes = require(script.Parent.FxMeshes)
local LoadQueue = require(ReplicatedStorage.Shared.LoadQueue)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic) :: any

export type Easing = FxCore.Easing
export type Key = FxCore.Key
export type Handle = FxCore.Handle
export type Limiter = FxCore.Limiter
export type Tier = FxCore.Tier

export type PartProps = {
	Parent: Instance?,
	CFrame: CFrame?,
	Size: Vector3?, -- explicit studs (already scaled)
	Scale: (number | Vector3)?, -- multiplies the mesh's base size instead of Size
	Color: Color3?,
	Material: Enum.Material?,
	Transparency: number?,
}

export type TrailProps = {
	Color: Color3?,
	Lifetime: number?, -- 0.1-0.4
	Width: number?, -- studs at the head
	WidthScale: NumberSequence?, -- default 1 -> 0
	LightEmission: number?,
	Transparency: number?, -- start transparency
}

export type BeamProps = {
	Color: Color3?,
	Width0: number?,
	Width1: number?,
	Segments: number?, -- 1 straight, ~8 curved
	CurveSize0: number?,
	CurveSize1: number?,
	LightEmission: number?,
	Transparency: number?,
}

export type EmitterHandle = { emitter: ParticleEmitter, att: Attachment }

export type TrailHandle = { trail: Trail, a0: Attachment, a1: Attachment }
export type BeamHandle = { beam: Beam, a0: Attachment, a1: Attachment }

local Fx = {}

Fx.Easing = FxCore.Easing
Fx.GLOBAL_CAP = FxCore.GLOBAL_CAP
Fx.Meshes = FxMeshes

local PART_POOL_MAX = 96
local TRAIL_POOL_MAX = 90 -- budget: <= 90 trails alive (30 starved flights on a full board)
local BEAM_POOL_MAX = 24 -- budget: <= 24 beams alive
local EMITTER_POOL_MAX = FxCore.EMITTER_POOL_MAX -- budget: <= 200 emitters alive in the whole game

-- Scale / curves (pure) --------------------------------------------------------------------------------

-- k = dieSize / 5; multiply every authored size by it.
Fx.Scale = FxCore.scale
Fx.Sample = FxCore.sample
Fx.Lerp = FxCore.lerp

-- Quality -----------------------------------------------------------------------------------------------

local function isPhone(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.MouseEnabled
end

function Fx.Tier(reducedMotion: boolean): Tier
	return FxCore.tier(reducedMotion, isPhone() or SettingsLogic.get("effectsQuality") ~= "High")
end

-- layer: "projectile" | "flash" | "trail" | "ring" | "shard" | "support" | "status"
Fx.LayerAllowed = FxCore.layerAllowed
Fx.FlashOpacity = FxCore.flashOpacity

-- Shared loop -------------------------------------------------------------------------------------------

local scheduler = FxCore.newScheduler(function(step)
	local conn = RunService.Heartbeat:Connect(step)
	return function()
		conn:Disconnect()
	end
end, FxCore.GLOBAL_CAP)

-- Per-style MAX_SHOTS: pass the limiter as the third argument of Fx.Run.
function Fx.Limiter(maxShots: number): Limiter
	return FxCore.newLimiter(maxShots)
end

-- Register a live effect. update(dt) returns true when finished; onEnd runs once on finish or cancel
-- (release your parts/trails there). Returns nil when over the global cap or the style's limiter:
-- the caller then skips the flourish (never gameplay) and must release anything it borrowed.
function Fx.Run(update: (number) -> boolean, onEnd: (() -> ())?, limiter: Limiter?): Handle?
	return scheduler.run(update, onEnd, limiter)
end

function Fx.Live(): number
	return scheduler.live()
end

-- Cancel everything (match end / cleanup). onEnd callbacks run, releasing pooled objects.
function Fx.Clear()
	scheduler.clear()
end

-- Part pools ---------------------------------------------------------------------------------------------

local DEFAULT_COLOR = Color3.new(1, 1, 1)
local DEFAULT_MATERIAL = Enum.Material.SmoothPlastic
local IDENTITY = CFrame.new()
local ALLOWED_PROPS = {
	Parent = true,
	CFrame = true,
	Size = true,
	Scale = true,
	Color = true,
	Material = true,
	Transparency = true,
}

local templates: { [string]: MeshPart } = {}
local partPools: { [string]: FxCore.Pool<MeshPart> } = {}
local partKey: { [MeshPart]: string } = {}

local function resetPart(part: MeshPart, key: string)
	part.Parent = nil
	part.Size = FxMeshes[key].Size
	part.CFrame = IDENTITY
	part.Color = DEFAULT_COLOR
	part.Material = DEFAULT_MATERIAL
	part.Transparency = 0
end

local function buildTemplate(key: string): MeshPart?
	local ok, result = pcall(function()
		return AssetService:CreateMeshPartAsync(Content.fromUri(FxMeshes[key].MeshId))
	end)
	if not ok then
		warn(("Fx: mesh %s failed to load: %s"):format(key, tostring(result)))
		return nil
	end
	local part = result :: MeshPart
	part.Name = key
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Locked = true
	part.Size = FxMeshes[key].Size
	local texture = FxMeshes[key].Texture
	if texture then
		part.TextureID = texture
		task.spawn(pcall, ContentProvider.PreloadAsync, ContentProvider, { texture }) -- else the first play shows a grey prop
	end
	return part
end

local function poolFor(key: string): FxCore.Pool<MeshPart>
	local pool = partPools[key]
	if pool then
		return pool
	end
	pool = FxCore.newPool(function(): MeshPart?
		local template = templates[key]
		if template == nil then
			return nil -- still loading: the flourish is skipped this time
		end
		local part = template:Clone()
		partKey[part] = key
		return part
	end, function(part: MeshPart)
		resetPart(part, key)
	end, PART_POOL_MAX)
	partPools[key] = pool
	return pool
end

local WARM_WORKERS = 12 -- there are over 500 meshes: all at once, a weak connection got none of them
local WARM_TRIES = 6

-- The engine readies a mesh for drawing only once it is on screen, for up to 20 seconds, preloaded or not, and the effect is missing until
-- then. So the first modelled prop of a pack (its first three letters: one die or one boss) puts the whole pack in view, each a dot too
-- faint to see. Tried in Studio: a prop that was a dot before shows at once.
local PRIME_SECONDS = 30
local primed: { [string]: boolean } = {}

local function dot(key: string)
	local part = templates[key]:Clone()
	part.Size *= 0.01
	part.Transparency = 0.97
	part.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -24)
	part.Parent = workspace
	task.delay(PRIME_SECONDS, part.Destroy, part)
end

local function prime(meshKey: string)
	local pack = string.sub(meshKey, 1, 3)
	if primed[pack] or FxMeshes[meshKey].source ~= "dice_props" then
		return
	end
	primed[pack] = true
	for key, info in FxMeshes do
		if templates[key] and info.source == "dice_props" and string.sub(key, 1, 3) == pack then
			dot(key)
		end
	end
end

Fx.Prime = prime

-- Load the template; its copies are made when they are first borrowed.
local function warmKey(key: string): boolean
	if templates[key] == nil then
		templates[key] = buildTemplate(key)
		if templates[key] and primed[string.sub(key, 1, 3)] and FxMeshes[key].source == "dice_props" then
			dot(key) -- its pack is in use already
		end
	end
	return templates[key] ~= nil
end

-- Load the given mesh keys (all of FxMeshes when omitted), a few at a time. Called once at load.
function Fx.Warm(keys: { string }?)
	local list = keys
	if list == nil then
		list = {}
		for key in FxMeshes do
			table.insert(list :: { string }, key)
		end
	end
	for _, key in list :: { string } do
		if FxMeshes[key] == nil then
			error("Fx.Warm: unknown mesh " .. key, 2)
		end
	end
	task.spawn(LoadQueue.Run, list :: { string }, WARM_WORKERS, WARM_TRIES, warmKey)
end

-- True once the mesh template of key has loaded (Fx.Part returns nil before that).
function Fx.Ready(meshKey: string): boolean
	return templates[meshKey] ~= nil
end

-- Borrow a MeshPart for a mesh key. Returns nil while loading or at the pool cap (drop the flourish).
function Fx.Part(meshKey: string, props: PartProps?): MeshPart?
	if FxMeshes[meshKey] == nil then
		error("Fx.Part: unknown mesh " .. meshKey, 2)
	end
	local p: { [string]: any } = (props or {}) :: any
	for name in p do
		if not ALLOWED_PROPS[name] then
			error("Fx.Part: unsupported prop " .. name, 2)
		end
	end
	local part = poolFor(meshKey).borrow()
	if part == nil then
		return nil
	end
	prime(meshKey)
	local scale = p.Scale
	if scale ~= nil then
		local base = FxMeshes[meshKey].Size
		part.Size = base * (scale :: any)
	elseif p.Size ~= nil then
		part.Size = p.Size
	end
	if p.CFrame ~= nil then
		part.CFrame = p.CFrame
	end
	if p.Color ~= nil then
		part.Color = p.Color
	end
	if p.Material ~= nil then
		part.Material = p.Material
	end
	if p.Transparency ~= nil then
		part.Transparency = p.Transparency
	end
	if p.Parent ~= nil then
		part.Parent = p.Parent -- last, after the properties are set
	end
	return part
end

-- Return a part to its pool (Parent=nil, every property reset). Safe on nil / non-pooled / released parts.
function Fx.Release(part: MeshPart?)
	if part == nil then
		return
	end
	local key = partKey[part]
	if key == nil then
		return
	end
	local pool = partPools[key]
	if pool then
		pool.release(part)
	end
end

-- Trail / Beam pools -----------------------------------------------------------------------------------------

local function newTrailHandle(): TrailHandle?
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Texture = "" -- plain colour ribbon, no texture
	trail.FaceCamera = true
	trail.Enabled = false
	return { trail = trail, a0 = a0, a1 = a1 }
end

local function resetTrail(h: TrailHandle)
	if h.a0.Parent == nil or h.a1.Parent == nil then
		return false -- its part was destroyed and took the attachments: drop the handle (it can never be re-parented)
	end
	h.trail.Enabled = false
	h.trail:Clear()
	h.trail.Parent = nil
	h.a0.Parent = nil
	h.a1.Parent = nil
end

local function newBeamHandle(): BeamHandle?
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Texture = ""
	beam.FaceCamera = true
	beam.Enabled = false
	return { beam = beam, a0 = a0, a1 = a1 }
end

local function resetBeam(h: BeamHandle)
	if h.a0.Parent == nil or h.a1.Parent == nil then
		return false
	end
	h.beam.Enabled = false
	h.beam.Parent = nil
	h.beam.Segments = 10
	h.beam.CurveSize0 = 0
	h.beam.CurveSize1 = 0
	h.a0.Parent = nil
	h.a1.Parent = nil
end

local trailPool = FxCore.newPool(newTrailHandle, resetTrail, TRAIL_POOL_MAX)
local beamPool = FxCore.newPool(newBeamHandle, resetBeam, BEAM_POOL_MAX)
trailPool.warm(FxCore.POOL_WARM)
beamPool.warm(FxCore.POOL_WARM)

-- Borrow a plain-colour Trail on `part` (moving part: the ribbon follows it). Returns nil at the cap.
function Fx.Trail(part: BasePart, props: TrailProps?): TrailHandle?
	local h = trailPool.borrow()
	if h == nil then
		return nil
	end
	local p = props or {}
	local width = p.Width or 0.2
	local trail = h.trail
	h.a0.Position = Vector3.new(0, width / 2, 0)
	h.a1.Position = Vector3.new(0, -width / 2, 0)
	h.a0.Parent = part
	h.a1.Parent = part
	local color = p.Color or DEFAULT_COLOR
	trail.Color = ColorSequence.new(color)
	trail.Lifetime = p.Lifetime or 0.15
	trail.LightEmission = p.LightEmission or 0.8
	trail.Transparency = NumberSequence.new(p.Transparency or 0, 1)
	trail.WidthScale = p.WidthScale or NumberSequence.new(1, 0)
	trail.MinLength = 0.05
	trail.Parent = part
	trail.Enabled = true
	return h
end

function Fx.ReleaseTrail(h: TrailHandle?)
	if h then
		trailPool.release(h)
	end
end

-- Borrow a Beam between two attachment parents (a0Parent/a1Parent: BaseParts or Attachments' hosts).
function Fx.Beam(a0Parent: Instance, a1Parent: Instance, props: BeamProps?): BeamHandle?
	local h = beamPool.borrow()
	if h == nil then
		return nil
	end
	local p = props or {}
	local beam = h.beam
	h.a0.Parent = a0Parent
	h.a1.Parent = a1Parent
	beam.Color = ColorSequence.new(p.Color or DEFAULT_COLOR)
	beam.Width0 = p.Width0 or 0.3
	beam.Width1 = p.Width1 or p.Width0 or 0.3
	beam.Segments = p.Segments or 1
	beam.CurveSize0 = p.CurveSize0 or 0
	beam.CurveSize1 = p.CurveSize1 or 0
	beam.LightEmission = p.LightEmission or 0.8
	beam.Transparency = NumberSequence.new(p.Transparency or 0)
	beam.Parent = a0Parent
	beam.Enabled = true
	return h
end

function Fx.ReleaseBeam(h: BeamHandle?)
	if h then
		beamPool.release(h)
	end
end

-- Emitter pool -------------------------------------------------------------------------------------------------
-- One ParticleEmitter on one Attachment (parented to Terrain, placed by WorldCFrame). Created once, reused:
-- release = FxCore.resetEmitter (Enabled=false, Rate=0, :Clear(), detach, defaults restored).

local EMITTER_DEFAULTS: { [string]: any } = {
	Texture = FxCore.EMITTER_TEXTURES.sparkles,
	Color = ColorSequence.new(DEFAULT_COLOR),
	Size = NumberSequence.new(1),
	Transparency = NumberSequence.new(0),
	Lifetime = NumberRange.new(1),
	Speed = NumberRange.new(0),
	SpreadAngle = Vector2.zero,
	Acceleration = Vector3.zero,
	EmissionDirection = Enum.NormalId.Top,
	Orientation = Enum.ParticleOrientation.FacingCamera,
	Drag = 0,
	RotSpeed = NumberRange.new(0),
	Rotation = NumberRange.new(0),
	Squash = NumberSequence.new(0),
	ZOffset = 0,
	LightEmission = 1,
	LightInfluence = 0, -- Instance.new defaults to 0 but Studio-inserted is 1: always explicit
	LockedToPart = false,
	TimeScale = 1,
}

local function newEmitterHandle(): EmitterHandle?
	local att = Instance.new("Attachment")
	local emitter = Instance.new("ParticleEmitter")
	for name, value in EMITTER_DEFAULTS do
		(emitter :: any)[name] = value
	end
	emitter.Enabled = false
	emitter.Rate = 0
	emitter.Parent = att
	return { emitter = emitter, att = att }
end

local function resetEmitter(h: EmitterHandle)
	local ok = pcall(function()
		FxCore.resetEmitter(h.emitter, EMITTER_DEFAULTS)
		h.emitter.Parent = h.att -- it stays on its own attachment; only the attachment leaves the world
		h.att.Parent = nil
	end)
	if not ok then -- an anchored emitter's part was destroyed first (Destroy takes its attachments with it): rebuild the pair in place
		local fresh = newEmitterHandle()
		if fresh then
			h.emitter, h.att = fresh.emitter, fresh.att
		end
	end
end

local emitterPool = FxCore.newPool(newEmitterHandle, resetEmitter, EMITTER_POOL_MAX)
emitterPool.warm(FxCore.POOL_WARM)

local function seqKeys(x: any, make: (number, any) -> any, seq: any): any
	if typeof(x) == "table" then
		local keys = {}
		for _, k in x :: { any } do
			table.insert(keys, make(k[1], k[2]))
		end
		return seq(keys)
	end
	return nil
end

local function numberSequence(x: any): NumberSequence
	if type(x) == "number" then
		return NumberSequence.new(x)
	end
	return seqKeys(x, NumberSequenceKeypoint.new, NumberSequence.new) or x
end

local function colorSequence(x: any): ColorSequence
	if typeof(x) == "Color3" then
		return ColorSequence.new(x)
	end
	return seqKeys(x, ColorSequenceKeypoint.new, ColorSequence.new) or x
end

local function numberRange(x: any): NumberRange
	if type(x) == "number" then
		return NumberRange.new(x)
	end
	if type(x) == "table" then
		return NumberRange.new(x[1], x[2])
	end
	return x
end

-- Whitelisted ParticleEmitter properties; each converter turns authoring data into the engine type.
local EMITTER_PROPS: { [string]: (any) -> any } = {
	Texture = function(v)
		local path = FxCore.EMITTER_TEXTURES[v]
		if path == nil then
			error("Fx.Emitter: unknown texture " .. tostring(v), 4)
		end
		return path
	end,
	Color = colorSequence,
	Size = numberSequence,
	Transparency = numberSequence,
	Squash = numberSequence,
	Lifetime = numberRange,
	Speed = numberRange,
	RotSpeed = numberRange,
	Rotation = numberRange,
	SpreadAngle = function(v)
		return if type(v) == "number" then Vector2.new(v, v) else v
	end,
	Orientation = function(v)
		return if type(v) == "string" then Enum.ParticleOrientation[v] else v
	end,
	Rate = function(v)
		return math.clamp(v, 0, FxCore.MAX_RATE) -- hard mobile cap
	end,
	Acceleration = function(v)
		return v
	end,
	Drag = function(v)
		return v
	end,
	ZOffset = function(v)
		return v
	end,
	LightEmission = function(v)
		return v
	end,
	Enabled = function(v)
		return v
	end,
}

local function setEmitterProp(h: EmitterHandle, name: string, value: any)
	local convert = EMITTER_PROPS[name]
	if convert == nil then
		error("Fx.Emitter: unsupported prop " .. name, 3)
	end
	(h.emitter :: any)[name] = convert(value)
end

-- Borrow an emitter placed at `cf` (world). props use authoring data (see EMITTER_PROPS: texture key,
-- {{t, v}} keys or plain numbers/Color3). Starts disabled with Rate as given: call Fx.Emit or Enabled=true.
-- Returns nil at the pool cap (drop the flourish).
function Fx.Emitter(cf: CFrame, props: { [string]: any }?): EmitterHandle?
	local p = props or {}
	for name in p do
		if EMITTER_PROPS[name] == nil then
			error("Fx.Emitter: unsupported prop " .. name, 2)
		end
	end
	local h = emitterPool.borrow()
	if h == nil then
		return nil
	end
	for name, value in p do
		setEmitterProp(h, name, value)
	end
	h.att.Parent = workspace.Terrain
	h.att.WorldCFrame = cf
	return h
end

function Fx.SetEmitter(h: EmitterHandle, name: string, value: any)
	setEmitterProp(h, name, value)
end

function Fx.Emit(h: EmitterHandle, n: number)
	h.emitter:Emit(n)
end

function Fx.ReleaseEmitter(h: EmitterHandle?)
	if h then
		emitterPool.release(h)
	end
end

function Fx.EmitterStats(): { live: number, total: number, max: number }
	return { live = emitterPool.live(), total = emitterPool.total(), max = EMITTER_POOL_MAX }
end

-- Orientation ---------------------------------------------------------------------------------------------------

-- Meshes are flat in Roblox XZ with the thin axis along +Y (rings lie flat: leave them alone).
-- Stars/flashes: tilt so +Y points at the current camera. roll spins the shape about its own normal.
function Fx.FaceCamera(cf: CFrame, roll: number?): CFrame
	local camera = workspace.CurrentCamera
	if camera == nil then
		return cf
	end
	local camPos = camera.CFrame.Position
	local pos = cf.Position
	if (camPos - pos).Magnitude < 1e-3 then
		return cf
	end
	local facing = CFrame.lookAt(pos, camPos) * CFrame.Angles(-math.pi / 2, 0, 0)
	if roll and roll ~= 0 then
		facing = facing * CFrame.Angles(0, roll, 0)
	end
	return facing
end

-- Load-time warm-up (templates load asynchronously; borrows return nil until ready).
Fx.Warm()

return Fx
