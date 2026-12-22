--!nonstrict
-- Runtime of the Crimson Knight (W1B3, kit CrimsonKnight, BossFx variant "CourtJester") VFX: BladeRush, ShadowRanks, ParryStance,
-- VowMark, CrimsonFury, the boss moments (entrance, idle ring, phase 2 / 3, death) and the two breakable objects (ParrySword,
-- OathSeal). Data, palettes, layer sets and Feel recipes: CrimsonKnightFxData; per ability what / why / kit / mockup:
-- docs/BOSS_VFX_CRIMSONKNIGHT.md.
--
-- Entry points, all called through Boss/BossFxRegistry (required lazily on first use):
--   Ability(id, hook, model, rig, info)   Windup / Cast / Impact of the five abilities
--   Object(record)                        A records Phase "object" for ParrySword and OathSeal
--   State(record, enemies)                A records Phase "state" (strike / clear / reflect / ward_end)
--   Sync(snapshot, enemies)               State snapshot BossEffects: marks seen late (reconnect) get their seal
--   Spawned(e, enemies) / Killed(e) / Removed(e)   boss moments: entrance + idle ring, death, cleanup (enemies = read only, Fury lane)
--   Clear()                               match end: every scope, ghost, wash and prop is released
-- Everything is purely visual: the server decided silence / mark / stun / haste. Each effect is a Scope (pooled mesh parts, plain
-- parts, SurfaceGui sprites, emitter handles, animations) run on one FxLib loop with a limiter; the scope's close releases or
-- destroys everything, so a cancelled, over-cap or finished effect leaves nothing behind. The look is the mockups': hard-edged
-- faceted shapes (our FxTex_CK_* sprites, Fx_Diamond / dome meshes, plain parts); particles only for sparks, chips, embers. The boss
-- body is never tinted (outline-only Highlight, real-material translucent ghosts). Reduced motion keeps the telegraph rings and drops ghosts, debris,
-- sparks and the wash; the Low tier (phones) halves particles, uses fewer ghosts and fewer outlined enemies. Feel is guarded:
-- the file loads without it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout)
local RigJoint = require(script.Parent.Parent.Parent.RigJoint)
local Data = require(script.Parent.CrimsonKnightFxData)

local CK = {}
CK.Abilities = {} -- [ability] = { Windup, Cast, Impact } (the spec checks every ability has all three)

local P = Data.Palette
local NEON = Enum.Material.Neon
local TAU = math.pi * 2

-- Lazy dependencies: FxLib builds meshes at require time, so the headless specs that load BossAbilityPlayer must not reach it.
local deps = nil
local function D()
	if deps == nil then
		local effects = script.Parent.Parent
		deps = {
			Fx = require(effects.FxLib),
			FxCore = require(effects.FxCore),
			Emit = require(effects.EmitterLayers),
			Settings = require(effects.Parent.Settings.SettingsLogic),
			Clock = require(effects.Parent.MatchClock),
			Counter = require(effects.HitCounter),
			Boss = require(effects.BossFxData),
		}
		local ok, feel = pcall(function()
			local m = effects:FindFirstChild("Feel")
			return if m then require(m) else nil
		end)
		deps.Feel = if ok then feel else nil
	end
	return deps
end

local function reduced(): boolean
	return D().Settings.get("reducedMotion") == true
end

local function low(): boolean
	return D().Fx.Tier(reduced()) == "Low"
end

local function feelRate(): number
	local f = D().Feel
	local ok, r = pcall(function()
		return if f and f.Rate then f.Rate() else 1
	end)
	return if ok and type(r) == "number" then r else 1
end

-- Fires every channel of a Data.Feel recipe (Feel gates each by the settings). `at` = world CFrame for presets.
local function feel(name: string, at: CFrame?, color: Color3?)
	local r, F = Data.Feel[name], D().Feel
	if r == nil or F == nil then
		return
	end
	pcall(function()
		if r.Shake then
			F.Shake(r.Shake, if r.Dir or r.Decay then { Dir = r.Dir, Decay = r.Decay } else nil)
		end
		if r.HitStop then
			F.HitStop(r.HitStop)
		end
		if r.Punch then
			F.Punch(r.Punch[1], r.Punch[2])
		end
		if r.Vignette then
			F.Vignette(r.Vignette[1], r.Vignette[2], r.Vignette[3], r.Vignette[4], r.Vignette[5])
		end
		if r.Preset then
			F.Play(r.Preset, at, r.PresetScale, color)
		end
	end)
end

local function feelCall(fnName: string, ...)
	local F = D().Feel
	if F and F[fnName] then
		pcall(F[fnName], ...)
	end
end

-- Scopes ------------------------------------------------------------------------------------------------------------------

local active = {} -- [scope] = true while its loop runs
local folderRef: Folder? = nil
local limiterRef = nil
local enemiesRef = nil
local knownArena = nil -- the layout arena key of the last boss ability (state records carry none)

local function root(): Folder
	local f = folderRef
	if f == nil or f.Parent == nil then
		f = Instance.new("Folder")
		f.Name = "CrimsonKnightFx"
		f.Parent = workspace
		folderRef = f
	end
	return f
end

local function limiter()
	if limiterRef == nil then
		limiterRef = D().Fx.Limiter(16)
	end
	return limiterRef
end

local function newScope(kind: string)
	local cap = Data.Budget[kind] or 8
	if low() then
		cap = math.ceil(cap * 0.6) -- phones: fewer parts
	end
	return {
		kind = kind,
		cap = cap,
		count = 0,
		parts = {},
		handles = {},
		anims = {},
		extra = {},
		stop = false,
		closed = false,
	}
end

local function close(scope)
	if scope.closed then
		return
	end
	scope.closed = true
	active[scope] = nil
	for _, h in scope.handles do
		pcall(h.cancel) -- emitters back to the pool before their anchors
	end
	for i = #scope.extra, 1, -1 do
		pcall(scope.extra[i])
	end
	for i = #scope.parts, 1, -1 do
		local o = scope.parts[i]
		if o.pooled then
			D().Fx.Release(o.inst)
		else
			o.inst:Destroy()
		end
		scope.parts[i] = nil
	end
	table.clear(scope.anims)
end

-- A pooled mesh part (nil at the part budget or while the mesh loads), starts invisible.
local function mesh(scope, key: string, color: Color3, size: Vector3, cf: CFrame)
	if scope.count >= scope.cap then
		return nil
	end
	local part = D().Fx.Part(
		key,
		{ Parent = root(), Color = color, Material = NEON, Size = size, CFrame = cf, Transparency = 1 }
	)
	if part then
		scope.count += 1
		table.insert(scope.parts, { inst = part, pooled = true })
	end
	return part
end

-- A plain part (blocks, balls); destroyed on close.
local function block(scope, color: Color3, size: Vector3, cf: CFrame, material: Enum.Material?, shape: Enum.PartType?)
	if scope.count >= scope.cap then
		return nil
	end
	local part = Instance.new("Part")
	part.Shape = shape or Enum.PartType.Block
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material, part.Color, part.Size, part.CFrame, part.Transparency = material or NEON, color, size, cf, 1
	part.Parent = root()
	scope.count += 1
	table.insert(scope.parts, { inst = part, pooled = false })
	return part
end

-- Rotation taking +Y onto `up` (the kit attachment's aim).
local function aim(up: Vector3): CFrame
	local y = Vector3.new(0, 1, 0)
	local d = y:Dot(up)
	if d > 0.9999 then
		return CFrame.identity
	elseif d < -0.9999 then
		return CFrame.Angles(math.pi, 0, 0)
	end
	return CFrame.fromAxisAngle(y:Cross(up).Unit, math.acos(d))
end

-- Plays a kit set (Data.Sets: one EmitterLayers play per kit attachment group, offset x k, aimed like the kit attachment) at `cf`
-- (the kit's +Y is cf's up axis, +Z its forward) on the shared emitter pool; every handle dies with the scope.
local function emit(scope, name: string, cf: CFrame, k: number, anchor: BasePart?)
	local groups = Data.Sets[name]
	if groups == nil then
		return nil
	end
	k = Data.EmitScale(name, k)
	local first
	for _, g in groups do
		local gcf = cf * CFrame.new(g.offset * k) * aim(g.up)
		local ok, h = pcall(D().Emit.Play, g.layers, gcf, reduced(), k, anchor, "Boss")
		if ok and h then
			table.insert(scope.handles, h)
			first = first or h
		end
	end
	return first
end

-- Runs build(scope) -> step(t, u) for `duration` seconds (or until scope.stop). Effect time pauses with Feel's hit stop.
local function run(kind: string, duration: number, build)
	local fx = D().Fx
	if fx.Live() >= fx.GLOBAL_CAP then
		return nil
	end
	local scope = newScope(kind)
	local ok, step = pcall(build, scope)
	if not ok then
		close(scope)
		warn("[CrimsonKnightFx] " .. kind .. " build failed: " .. tostring(step))
		return nil
	end
	local t = 0
	scope.handle = fx.Run(function(dt: number)
		if scope.closed then
			return true
		end
		t += dt * feelRate()
		scope.t = t
		if step then
			step(t, math.min(t / duration, 1))
		end
		for i = #scope.anims, 1, -1 do
			if scope.anims[i](t) then
				table.remove(scope.anims, i)
			end
		end
		return scope.stop or t >= duration
	end, function()
		close(scope)
	end, limiter())
	if scope.handle == nil then
		close(scope)
		return nil
	end
	active[scope] = true
	return scope
end

-- Geometry ---------------------------------------------------------------------------------------------------------------------

local function flat(d: number): Vector3
	return Vector3.new(d, 0.2, d)
end

local function groundAt(p: Vector3): Vector3
	return Vector3.new(p.X, Layout.Y + 0.15, p.Z)
end

-- Frame at `pos` whose +Z axis is `dir` (flat), +Y up.
local function frame(pos: Vector3, dir: Vector3): CFrame
	return CFrame.fromMatrix(pos, Vector3.new(0, 1, 0):Cross(dir), Vector3.new(0, 1, 0), dir)
end

-- A CFrame whose up axis points along `dir` (emitters shoot along their cf's up).
local function shootAlong(pos: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
end

local function measure(model: Model?): number
	local ok, size = pcall(function()
		return (model :: Model):GetExtentsSize()
	end)
	local h = if ok then size.Y else Data.BossHeight
	return if h > 4 and h < 90 then h else Data.BossHeight
end

local function jointPos(rig, name: string, fallback: Vector3): Vector3
	return RigJoint.Position(rig, name) or fallback
end

local function laneDirection(pos: Vector3, seat, arena): Vector3
	local board = Layout.CellPosition(8, seat, arena)
	local d = Vector3.new(board.X - pos.X, 0, board.Z - pos.Z)
	return if d.Magnitude > 1e-3 then d.Unit else Vector3.zAxis
end

local function cellPos(cell: number, seat, arena): Vector3
	return Layout.CellPosition(cell, seat, arena)
end

-- Everything an ability effect needs about the boss at one moment.
local function ctxOf(model: Model, rig, info)
	knownArena = info.Arena or knownArena
	local pos = groundAt(info.Position)
	local H = measure(model)
	local dir = laneDirection(pos, info.Seat, info.Arena)
	return {
		model = model,
		rig = rig,
		info = info,
		pos = pos,
		H = H,
		S = H / 17,
		dir = dir,
		seat = info.Seat,
		arena = info.Arena,
		hand = jointPos(rig, "Hand_R", pos + Vector3.new(0, H * 0.45, 0)),
		plant = pos + dir * (0.18 * H), -- where the sword goes into the floor, in front of the boss
	}
end

local function windupSeconds(c): number
	local d = D()
	return math.clamp(c.info.CastAt - d.Clock.Now(), 0.2, 2) / d.Clock.Mult()
end

-- Sprites (our FxTex_CK_* art on SurfaceGuis over invisible plain parts) ---------------------------------------------------------

local labelsOf = setmetatable({}, { __mode = "k" }) -- [sprite part] = its ImageLabels
local FRONT = { Enum.NormalId.Front }
local BOTH = { Enum.NormalId.Front, Enum.NormalId.Back }

-- A hard-edged sprite: flat on the floor by default (Top face), or a vertical panel (FRONT / BOTH). Starts invisible; fade() and
-- tint() drive it. nil at the part budget or when the texture key is unknown. Destroyed with the scope.
local function sprite(scope, key: string, color: Color3, size: Vector3, cf: CFrame, faces: { Enum.NormalId }?)
	if scope.count >= scope.cap then
		return nil
	end
	local img = D().FxCore.EMITTER_TEXTURES[key]
	if img == nil then
		return nil
	end
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency, part.Size, part.CFrame = 1, size, cf
	local labels = {}
	for _, face in faces or { Enum.NormalId.Top } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(256, 256)
		gui.LightInfluence = 0
		gui.Brightness = 1.5
		local l = Instance.new("ImageLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Image = img
		l.ImageColor3 = color
		l.ImageTransparency = 1
		l.Parent = gui
		gui.Parent = part
		table.insert(labels, l)
	end
	labelsOf[part] = labels
	part.Parent = root()
	scope.count += 1
	table.insert(scope.parts, { inst = part, pooled = false })
	return part
end

-- Opacity: 0 = invisible, 1 = fully drawn at `base` transparency (0 = opaque). Works for sprites, blocks and pooled meshes.
local function fade(part, alpha: number, base: number)
	if part then
		local v = 1 - (1 - base) * math.clamp(alpha, 0, 1)
		local labels = labelsOf[part]
		if labels then
			for _, l in labels do
				l.ImageTransparency = v
			end
		else
			part.Transparency = v
		end
	end
end

local function tint(part, color: Color3)
	local labels = if part then labelsOf[part] else nil
	if labels then
		for _, l in labels do
			l.ImageColor3 = color
		end
	elseif part then
		part.Color = color
	end
end

local function camPos(): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.new(0, 80, 80)
end

-- Panel whose front face looks at the camera (a FRONT sprite stays readable from the game camera).
local function facing(pos: Vector3): CFrame
	return CFrame.lookAt(pos, camPos())
end

-- Roll that turns a facing() panel so its image X axis runs along world `dir` as seen on screen.
local function rollAlong(pos: Vector3, dir: Vector3): CFrame
	local cam = facing(pos)
	local rx, ry = -dir:Dot(cam.RightVector), dir:Dot(cam.UpVector) -- RightVector of a lookAt-at-camera panel is screen left
	return cam * CFrame.Angles(0, 0, -math.atan2(ry, rx))
end

-- A ring / burst / crack sprite that grows from d0 to d1 and fades over `dur` (starting `delay` s from now).
local function pulse(
	scope,
	key: string,
	color: Color3,
	pos: Vector3,
	d0: number,
	d1: number,
	dur: number,
	a0: number?,
	delay: number?,
	yaw: number?
)
	local p = sprite(scope, key, color, flat(d0), CFrame.new(pos) * CFrame.Angles(0, yaw or 0, 0))
	if p == nil then
		return nil
	end
	local t0 = (scope.t or 0) + (delay or 0)
	table.insert(scope.anims, function(t)
		if t < t0 then
			return false
		end
		local u = math.clamp((t - t0) / dur, 0, 1)
		p.Size = flat(d0 + (d1 - d0) * (1 - (1 - u) ^ 3))
		fade(p, (1 - u) * (a0 or 1), 0)
		return u >= 1
	end)
	return p
end

-- Rock chips (grey beige, plain slate blocks) or faceted shards (pooled Fx_Diamond) thrown from `origin` on ballistic arcs,
-- fading over `life` s. `bias` leans the spray (a brake cone); everything is destroyed / released with the scope.
local function debris(
	scope,
	origin: Vector3,
	count: number,
	color: Color3,
	smin: number,
	smax: number,
	speed: number,
	life: number,
	bias: Vector3?,
	key: string?
)
	local items = {}
	local t0 = scope.t or 0
	for i = 1, count do
		local a = (i / count) * TAU + i * 0.7
		local sp = speed * (0.55 + 0.45 * ((i * 37) % 10) / 10)
		local sz = smin + (smax - smin) * (((i * 53) % 10) / 10)
		local part
		if key then
			part = mesh(scope, key, color, Vector3.new(sz * 0.55, sz * 1.5, sz * 0.4), CFrame.new(origin))
		else
			part = block(scope, color, Vector3.new(sz, sz * 0.7, sz * 0.9), CFrame.new(origin), Enum.Material.Slate)
		end
		if part then
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			if bias then
				d = (bias * 1.2 + d * 0.6).Unit
			end
			table.insert(
				items,
				{ part = part, v = Vector3.new(d.X * sp, 8 + ((i * 29) % 7), d.Z * sp), spin = 1 + (i % 5) }
			)
		end
	end
	table.insert(scope.anims, function(t)
		local age = t - t0
		for _, it in items do
			local x, y, z = Data.Ballistic(it.v.X, it.v.Y, it.v.Z, age, 34)
			it.part.CFrame = CFrame.new(origin + Vector3.new(x, math.max(y, 0.1), z))
				* CFrame.Angles(age * it.spin * 3, age * it.spin * 2, 0)
			fade(it.part, math.clamp(1 - age / life, 0, 1) ^ 0.6, 0.05)
		end
		return age >= life
	end)
end

-- A fan of faceted spikes (pooled Fx_Diamond) standing round `center` on a ring: grow in 0.12 s, hold, fade.
local function spikes(
	scope,
	center: Vector3,
	n: number,
	radius: number,
	hmin: number,
	hmax: number,
	color: Color3,
	hold: number,
	delay: number?
)
	local items = {}
	local t0 = (scope.t or 0) + (delay or 0)
	for i = 1, n do
		local h = hmin + (hmax - hmin) * (((i * 41) % 10) / 10)
		local part = mesh(scope, "Fx_Diamond", color, Vector3.new(h * 0.3, h, h * 0.26), CFrame.new(center))
		if part then
			table.insert(items, { part = part, a = (i / n) * TAU, h = h })
		end
	end
	table.insert(scope.anims, function(t)
		if t < t0 then
			return false
		end
		local age = t - t0
		local grow = math.clamp(age / 0.12, 0, 1)
		for _, it in items do
			local hh = it.h * grow
			local out = Vector3.new(math.cos(it.a), 0, math.sin(it.a))
			it.part.Size = Vector3.new(it.h * 0.3, math.max(hh, 0.1), it.h * 0.26)
			it.part.CFrame = CFrame.new(center + out * radius + Vector3.new(0, hh / 2, 0))
			fade(it.part, math.clamp((hold - age) / 0.25, 0, 1), 0.1)
		end
		return age >= hold
	end)
end

-- Polygonal flame tongues round `pos` (vertical CK_Flame panels facing outward), refreshed by the returned function(t, k) where
-- k is 0..1 strength: height ramps with k and flickers.
local function flames(scope, pos: Vector3, H: number, n: number, color: Color3)
	local list = {}
	local r = 0.2 * H
	for i = 1, n do
		local a = (i / n) * TAU
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = sprite(
			scope,
			"FxTex_CK_Flame",
			color,
			Vector3.new(0.34 * H, 0.1, 0.1),
			CFrame.lookAt(pos + out * r, pos + out * (r + 1)),
			BOTH
		)
		if p then
			table.insert(list, { part = p, out = out, i = i })
		end
	end
	local full = Data.Stud("FuryFlame", H)
	return function(t: number, k: number, center: Vector3?)
		local origin = center or pos
		for _, f in list do
			local flick = 0.82 + 0.18 * math.sin(t * 9 + f.i * 1.9)
			local hh = math.max(full * k * flick, 0.1)
			f.part.Size = Vector3.new(0.34 * H, hh, 0.1)
			f.part.CFrame = CFrame.lookAt(
				origin + f.out * r + Vector3.new(0, hh / 2, 0),
				origin + f.out * (r + 1) + Vector3.new(0, hh / 2, 0)
			)
			fade(f.part, 0.5 * math.min(k * 2, 1), 0.1)
		end
	end
end

-- Standing crystal-blade panel pair (an X so it reads from any side), returns a setter(cf centre, height, alpha).
local function crossPanels(scope, key: string, color: Color3, w: number, h: number)
	local a = sprite(scope, key, color, Vector3.new(w, h, 0.1), CFrame.new(), BOTH)
	local b = sprite(scope, key, color, Vector3.new(w, h, 0.1), CFrame.new(), BOTH)
	return function(pos: Vector3, hh: number, alpha: number)
		if a then
			a.Size, a.CFrame = Vector3.new(w, hh, 0.1), CFrame.new(pos)
			fade(a, alpha, 0)
		end
		if b then
			b.Size, b.CFrame = Vector3.new(w, hh, 0.1), CFrame.new(pos) * CFrame.Angles(0, math.pi / 2, 0)
			fade(b, alpha, 0)
		end
	end
end

-- A Highlight rim on a model (the "red / gold rim glow" of the windups); one at a time per scope, destroyed on close.
local function rim(scope, model: Instance, color: Color3)
	if model == nil then
		return nil
	end
	local h = Instance.new("Highlight")
	h.Name = "CKRim"
	h.FillColor, h.OutlineColor = color, color
	h.FillTransparency, h.OutlineTransparency = 1, 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	table.insert(scope.extra, function()
		h:Destroy()
	end)
	return h
end

-- Outline only: the fill is always off (the mockups never tint the boss); the outline is never above 60 percent.
local function setRim(h, _fill: number, outline: number)
	if h then
		h.FillTransparency = 1 - Data.Style.RimFill
		h.OutlineTransparency = 1 - math.clamp(outline, 0, 1) * (1 - Data.Style.RimOutlineMin)
	end
end

-- Afterimage ghosts ------------------------------------------------------------------------------------------------------------

local ghostPool = {} -- cleaned clones of the boss model, reused
local junk = {
	"Script",
	"LocalScript",
	"ModuleScript",
	"ParticleEmitter",
	"Trail",
	"Beam",
	"Light",
	"Highlight",
	"Sound",
	"BillboardGui",
	"SurfaceGui",
	"Humanoid",
	"Decal",
	"Texture",
}

local function newGhost(src: Model)
	local ok, clone = pcall(function()
		return src:Clone()
	end)
	if not ok or clone == nil then
		return nil
	end
	local parts = {}
	for _, d in clone:GetDescendants() do
		local drop = false
		for _, cls in junk do
			if d:IsA(cls) then
				drop = true
				break
			end
		end
		if drop then
			d:Destroy()
		elseif d:IsA("BasePart") then
			-- real materials and colours stay (never a Neon crimson silhouette); only collision / shadow are switched off
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow, d.Massless =
				true, false, false, false, false, true
			table.insert(parts, { part = d, orig = d.Transparency, color = d.Color })
			d.Transparency = 1
		end
	end
	return { model = clone, parts = parts }
end

local function takeGhost(src: Model, scaleMul: number?, shade: Color3?)
	local g = table.remove(ghostPool)
	if g == nil then
		g = newGhost(src)
	end
	if g then
		g.model:ScaleTo(src:GetScale() * (scaleMul or 1))
		for _, e in g.parts do
			-- shade multiplies the texture: ShadowRanks clones read as dark black-red shadow knights, BladeRush ghosts keep real colours
			e.part.Color = if shade then e.color:Lerp(shade, 0.8) else e.color
		end
		g.model.Parent = root()
	end
	return g
end

-- Opacity of a ghost (0 invisible .. Data.Style.GhostMaxAlpha): each part keeps its own transparency as the ceiling.
local function ghostAlpha(g, alpha: number)
	local a = math.clamp(alpha, 0, Data.Style.GhostMaxAlpha)
	for _, e in g.parts do
		e.part.Transparency = if e.orig >= 1 then 1 else 1 - (1 - e.orig) * a
	end
end

local SHADE = Color3.fromRGB(26, 4, 10) -- black-red tint of the ShadowRanks clones

local function giveGhost(g)
	for _, e in g.parts do
		e.part.Transparency = 1
	end
	g.model.Parent = nil
	table.insert(ghostPool, g)
end

local function clearGhosts()
	for _, g in ghostPool do
		g.model:Destroy()
	end
	table.clear(ghostPool)
end

-- Persistent registries -----------------------------------------------------------------------------------------------------------

local guards = {} -- [boss id] = { scope, pos, H, S, dir, objectId, model, broken, at }
local objects = {} -- [object id] = { kind, scope, hit(info), finish(op), cell?, pos }
local seals = {} -- [cell] = entry (the OathSeal standing over a cell)
local lastParry = -1000
local seenPhase = {} -- [boss id] = highest phase moment played
local idle = {} -- [enemy entry] = scope
local wash = nil -- the phase colour wash (ColorCorrectionEffect)

-- Phase colour wash (mockups 33 / 29): the floor and board go deep red. `strength` 0.35 (phase 2) / 0.55 (phase 3) is the share of
-- green and blue taken out (x0.85) plus a little darkening; eased in over 0.8 s, held, then faded. None in reduced motion.
local function washTo(strength: number, seconds: number)
	if reduced() then
		return
	end
	local Lighting = game:GetService("Lighting")
	if wash == nil or wash.Parent == nil then
		wash = Instance.new("ColorCorrectionEffect")
		wash.Name = "CrimsonWash"
		wash.Parent = Lighting
	end
	local TweenService = game:GetService("TweenService")
	local gb = 1 - 0.85 * strength
	TweenService:Create(wash, TweenInfo.new(0.8), { TintColor = Color3.new(1, gb, gb), Brightness = -0.08 * strength })
		:Play()
	task.delay(seconds, function()
		if wash and wash.Parent then
			local tween =
				TweenService:Create(wash, TweenInfo.new(1.0), { TintColor = Color3.new(1, 1, 1), Brightness = 0 })
			tween.Completed:Once(function()
				if wash then
					wash:Destroy()
					wash = nil
				end
			end)
			tween:Play()
		end
	end)
end

-- BladeRush ---------------------------------------------------------------------------------------------------------------------------

local BR = {}

-- Cells + seconds of the Slash entry of an ability record (info.Info.Also), nil when the record carries none.
local function rowCells(info)
	for _, e in (info.Info and info.Info.Also) or {} do
		if e.Op == "Slash" and type(e.Cells) == "table" and #e.Cells > 0 then
			return e.Cells, e.Seconds
		end
	end
	return nil, nil
end

local function rowSpan(cells, seat, arena)
	local spots, minX, maxX, sumZ, y = {}, math.huge, -math.huge, 0, 0
	for _, cell in cells do
		local p = cellPos(cell, seat, arena)
		table.insert(spots, p)
		minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
		sumZ += p.Z
		y = p.Y
	end
	return spots, minX, maxX, sumZ / #spots, y
end

-- Telegraph (mockup 53 p1/p2): four flat red chevrons down the lane pulsing at 2 Hz, a thin outline on the target row, three
-- crescent swooshes and a few shards at the feet, an outline-only red rim on the boss.
function BR.Windup(model, rig, info)
	local c = ctxOf(model, rig, info)
	local dur = windupSeconds(c)
	local len = 0.12 * Layout.PathLength
	local cells = rowCells(info)
	run("Windup", dur, function(scope)
		emit(scope, "BR_Windup", CFrame.new(c.pos), c.S)
		local h = rim(scope, model, P.Hot)
		local gap = len / 4
		local cw = math.min(Data.Stud("RushChevron", c.H) * 1.2, gap * 1.4, 18)
		local chev = {}
		for j = 1, 4 do
			local at = c.pos + c.dir * (gap * (j - 0.5)) + Vector3.new(0, 0.1, 0)
			chev[j] = sprite(
				scope,
				"FxTex_CK_Chevron",
				P.Hot,
				Vector3.new(cw, 0.1, cw * 0.5),
				frame(at, c.dir) * CFrame.Angles(0, math.pi, 0)
			)
		end
		local strips = {}
		if cells then
			local _, minX, maxX, z, y = rowSpan(cells, c.seat, c.arena)
			local w, d = (maxX - minX) + Data.CELL, Data.CELL
			local cx, yy = (minX + maxX) / 2, y + 0.3
			local defs = {
				{ Vector3.new(w, 0.12, 0.3), Vector3.new(cx, yy, z - d / 2) },
				{ Vector3.new(w, 0.12, 0.3), Vector3.new(cx, yy, z + d / 2) },
				{ Vector3.new(0.3, 0.12, d), Vector3.new(cx - w / 2, yy, z) },
				{ Vector3.new(0.3, 0.12, d), Vector3.new(cx + w / 2, yy, z) },
			}
			for _, def in defs do
				table.insert(strips, block(scope, P.Hot, def[1], CFrame.new(def[2])))
			end
		end
		local cres = {}
		local cl = Data.Stud("RushCrescent", c.H) * 0.45
		for k = 1, 3 do
			cres[k] = sprite(scope, "FxTex_CK_Crescent", P.Crimson, Vector3.new(cl, 0.1, cl * 0.5), CFrame.new(c.pos))
		end
		return function(t, u)
			setRim(h, 0, 0.7 * u)
			for j, ch in chev do
				fade(ch, (0.35 + 0.25 * (0.5 + 0.5 * math.sin(t * TAU * 2 - j))) * math.min(u * 4, 1), 0)
			end
			for _, s in strips do
				fade(s, 0.6 * math.min(u * 3, 1), 0.05)
			end
			for k, cr in cres do
				local a = t * 2.2 + k * TAU / 3
				cr.CFrame = CFrame.new(c.pos + Vector3.new(math.cos(a) * 0.2 * c.H, 0.2, math.sin(a) * 0.2 * c.H))
					* CFrame.Angles(0, -a, 0)
				fade(cr, 0.7 * math.min(u * 3, 1), 0)
			end
		end
	end)
end

-- Cleave (the clip's great-sword swing, Data.BladeTip): a swept ribbon of 14 segments (8 on Low) that follows the baked sword-tip path
-- (boss-local points, so it scales with the boss height), each segment appearing as the blade passes and fading over TrailFade; plus the
-- weight of the lunge: dust, rock chips, a small ring and a floor crack at the plant foot at the impact. Purely visual.
function BR.Slash(c)
	local still = reduced()
	local step = if low() then 2 else 1
	local tip = Data.BladeTip
	local P0 = Data.BladePlant
	run("Slash", 0.9, function(scope)
		local segs = {}
		local w = math.min(0.3 * c.H, 9)
		for i = 1, #tip - step, step do
			local a, b = tip[i], tip[i + step]
			local pa = Data.BladePoint(a[2], a[3], a[4], c.pos, c.dir, c.H)
			local pb = Data.BladePoint(b[2], b[3], b[4], c.pos, c.dir, c.H)
			local d = pb - pa
			local flatD = Vector3.new(d.X, 0, d.Z)
			if flatD.Magnitude > 0.05 then
				-- horizontal ribbon: long side along the motion, width pointing in to the boss (the blade body), mid-blade centre
				local inward = Vector3.new(c.pos.X - pa.X, 0, c.pos.Z - pa.Z)
				inward = if inward.Magnitude > 0.01 then inward.Unit else c.dir
				local mid = (pa + pb) / 2 + inward * (w * 0.5)
				local part = block(
					scope,
					P.Hot,
					Vector3.new(w, 0.12, math.max(d.Magnitude * 1.15, 0.4)),
					CFrame.lookAt(mid, mid + flatD.Unit)
				)
				table.insert(segs, { part = part, t = a[1] })
			end
		end
		local planted = false
		local plant = Data.BladePoint(P0[1], 0, P0[3], c.pos, c.dir, c.H)
		return function(t, _u)
			if not planted then
				planted = true
				local ring = Data.Stud("RushBrakeRing", c.H) * 0.7
				pulse(scope, "FxTex_CK_RuneSeal", P.Crimson, plant + Vector3.new(0, 0.1, 0), ring * 0.4, ring, 0.4, 0.9)
				local crack = sprite(
					scope,
					"FxTex_CK_CrackWeb",
					P.Hot,
					flat(Data.Stud("RushCrack", c.H) * 0.6),
					CFrame.new(plant + Vector3.new(0, 0.05, 0))
				)
				if crack then
					local t0 = scope.t or 0
					table.insert(scope.anims, function(tt)
						fade(crack, math.clamp(1 - (tt - t0) / 1.0, 0, 1) * 0.8, 0)
						return tt - t0 >= 1.0
					end)
				end
				if not still then
					debris(scope, plant + Vector3.new(0, 0.5, 0), 6, P.Chip, 1.0, 2.6, 16, 0.8, c.dir * 0.5)
				end
			end
			for _, sg in segs do
				local age = t - sg.t
				if sg.part then
					fade(sg.part, if age < 0 then 0 else math.clamp(1 - age / Data.TrailFade, 0, 1) * 0.85, 0.1)
				end
			end
		end
	end)
end

-- Dash (mockup 25 / 53 p3-p5): dust at the old spot, translucent clones of the knight (real materials, at most 35 percent opaque)
-- every 45 ms, speed lines; brake: ring, 8-point burst, beige chips, floor crack, kit dust (no glyphs). The sword itself is BR.Slash.
function BR.Cast(model, rig, info)
	local c = ctxOf(model, rig, info)
	local data = info.Info or {}
	local a, b = c.pos, c.pos + c.dir * (0.12 * Layout.PathLength)
	if type(data.From) == "number" and type(data.Distance) == "number" then
		a = groundAt(Layout.PositionAt(data.From, c.seat, c.arena))
		b = groundAt(Layout.PositionAt(data.From + data.Distance, c.seat, c.arena))
	end
	local path = b - a
	local dir = if path.Magnitude > 1 then path.Unit else c.dir
	local len = path.Magnitude
	local still = reduced()
	local ghostCap = if still then 0 elseif low() then math.ceil(Data.Budget.Ghosts / 2) else Data.Budget.Ghosts
	feel("BR_Dash", nil) -- the heavy impact beat (hit stop + shake + push), once per cast
	BR.Slash(c)
	run("Dash", 1.6, function(scope)
		local dash = Data.DashSeconds
		local launched, braked = false, false
		local trailAt = { 0.05, 0.12, 0.2 }
		local trailDone = 0
		local times = Data.GhostTimes(dash, ghostCap)
		local nextGhost = 1
		local live = {}
		table.insert(scope.extra, function()
			for _, l in live do
				giveGhost(l.ghost)
			end
		end)
		local lines = {}
		if not still then
			for i = 1, (if low() then 3 else 6) do
				lines[i] = block(scope, P.Crimson, Vector3.new(0.25, 0.12, math.min(0.8 * c.H, 30)), CFrame.new(a))
			end
		end
		return function(t, _u)
			if not launched then
				launched = true
				emit(scope, "BR_Launch", CFrame.new(a), c.S)
				if not still then
					debris(scope, a, 6, P.Chip, 1.2, 2.8, 14, 0.9, -dir * 0.8)
				end
			end
			local e = math.min(t / dash, 1)
			local head = a + dir * (len * e)
			while nextGhost <= #times and t >= times[nextGhost] do
				nextGhost += 1
				local g = takeGhost(model, 1)
				if g then
					local pv = model:GetPivot()
					g.model:PivotTo(CFrame.new(head.X, pv.Y, head.Z) * pv.Rotation)
					table.insert(live, { ghost = g, born = t })
				end
			end
			for i = #live, 1, -1 do
				local l = live[i]
				local alpha = Data.GhostAlpha(t - l.born)
				ghostAlpha(l.ghost, alpha)
				if alpha <= 0 then
					giveGhost(l.ghost)
					table.remove(live, i)
				end
			end
			local side = Vector3.new(-dir.Z, 0, dir.X)
			for i, ln in lines do
				local off = ((i - 1) % 3 - 1) * 4 + (if i > 3 then 2 else 0)
				local Lz = ln.Size.Z
				ln.CFrame = CFrame.lookAt(
					head - dir * (Lz * 0.5 + i * 1.5) + side * off + Vector3.new(0, 5 + (i % 3) * 3, 0),
					head + side * off + Vector3.new(0, 5 + (i % 3) * 3, 0)
				)
				fade(ln, math.clamp(1 - (t - dash) / 0.25, 0, 1) * 0.8, 0.1)
			end
			while trailDone < #trailAt and t >= trailAt[trailDone + 1] do
				trailDone += 1
				local at = a + dir * (len * trailAt[trailDone] / dash)
				emit(scope, "BR_Trail", shootAlong(at, -dir + Vector3.new(0, 0.3, 0)), c.S * 0.7)
			end
			if t >= dash and not braked then
				braked = true
				emit(scope, "BR_Brake", CFrame.new(b), c.S)
				feel("BR_Brake", CFrame.new(b), P.DarkArmor)
				local ring = Data.Stud("RushBrakeRing", c.H)
				pulse(scope, "FxTex_CK_RuneSeal", P.Crimson, b + Vector3.new(0, 0.1, 0), ring * 0.5, ring, 0.5, 0.9)
				pulse(scope, "FxTex_CK_Burst8", P.Pink, b + Vector3.new(0, 0.2, 0), ring * 0.3, ring * 0.7, 0.3, 1)
				local crack = sprite(
					scope,
					"FxTex_CK_CrackWeb",
					P.Hot,
					flat(Data.Stud("RushCrack", c.H)),
					CFrame.new(b + Vector3.new(0, 0.05, 0))
				)
				if crack then
					local t0 = t
					table.insert(scope.anims, function(tt)
						fade(crack, math.clamp(1 - (tt - t0) / 1.2, 0, 1) * 0.8, 0)
						return tt - t0 >= 1.2
					end)
				end
				if not still then
					debris(scope, b + Vector3.new(0, 0.5, 0), 10, P.Chip, 1.5, 4, 22, 1.0, dir)
				end
			end
		end
	end)
end

-- Row cut (mockup 25 / 53 p5-p6): ONE 8-cell red line with a white-pink core that sweeps across the row in the sword's direction (the
-- knight's right to its left) in RowSweep (0.2 s) from the impact, a yellow-orange spiky burst and red shard slivers at the start end and
-- again where it arrives, a white flash on each die as the line passes it, then a padlock with crossed chains and a red arc on each of the
-- five dice. The kit's blue disc and rings are not replayed.
function BR.Impact(model, rig, info)
	local c = ctxOf(model, rig, info)
	local cells, secs = rowCells(info)
	if cells == nil then
		return
	end
	local spots, minX, maxX, z, y = rowSpan(cells, c.seat, c.arena)
	local mid = Vector3.new((minX + maxX) / 2, y + 1.2, z)
	local lineLen = Data.Stud("RushLine", c.H)
	local burst = Data.Stud("RushBurst", c.H) * 1.6
	local lockD = Data.Stud("RushLock", c.H)
	local hold = math.clamp(secs or 4, 1, 8)
	local base = 0 -- the cut starts at the cleave impact (the cast beat)
	local sweep = Data.RowSweep
	local sdir = if c.dir.Z < 0 then -1 else 1 -- the blade travels from the knight's right to its left: -right along the row
	local startX = mid.X - sdir * lineLen / 2
	run("Impact", base + 1.2 + hold, function(scope)
		local line =
			sprite(scope, "FxTex_CK_Line", Color3.new(1, 1, 1), Vector3.new(lineLen, 0.1, 3.4), CFrame.new(mid))
		local locks, arcs = {}, {}
		for i, p in spots do
			locks[i] = sprite(
				scope,
				"FxTex_CK_Lock",
				Color3.new(1, 1, 1),
				Vector3.new(lockD, lockD, 0.1),
				facing(p + Vector3.new(0, 3, 0)),
				FRONT
			)
			arcs[i] = sprite(
				scope,
				"FxTex_CK_DashRing",
				P.Armor,
				Vector3.new(lockD * 1.1, lockD * 1.1, 0.1),
				facing(p + Vector3.new(0, 3, 0)),
				FRONT
			)
		end
		local started, flashed, ended, arrived = false, {}, false, false
		local lockAt = base + 1.0
		local function endBurst(e: Vector3)
			pulse(scope, "FxTex_CK_Burst8", P.Gold2, e, burst * 0.4, burst, 0.45, 1, 0, 0)
			pulse(scope, "FxTex_CK_Burst8", P.Flare, e, burst * 0.3, burst * 0.7, 0.35, 1, 0, math.pi / 8)
			emit(scope, "BR_RowEnd", CFrame.new(e), 1)
			emit(scope, "BR_RowStar", CFrame.new(e), 0.8)
		end
		return function(t, _u)
			if not started and t >= base then
				started = true
				endBurst(Vector3.new(startX, mid.Y, z))
			end
			local u = if started then math.clamp((t - base) / sweep, 0, 1) else 0
			local e = 1 - (1 - u) ^ 2 -- fast at the start, settling where the blade arrives
			if line and started then
				line.Size = Vector3.new(math.max(lineLen * e, 0.1), 0.1, 3.4)
				line.CFrame = CFrame.new(startX + sdir * lineLen * e / 2, mid.Y, z)
				fade(line, math.clamp((base + 1.0 - t) / 0.4, 0, 1) * math.min(u * 6 + 0.2, 1), 0)
			end
			if started and u >= 1 and not arrived then
				arrived = true
				feel("BR_Row", nil)
				endBurst(Vector3.new(startX + sdir * lineLen, mid.Y, z))
			end
			for i, p in spots do
				if started and not flashed[i] and (p.X - startX) * sdir <= lineLen * e then
					flashed[i] = true
					pulse(scope, "FxTex_CK_Burst8", P.White, p + Vector3.new(0, 1.6, 0), 3, 8, 0.18, 1)
				end
			end
			if t >= lockAt then
				local k = math.clamp((t - lockAt) / 0.18, 0, 1)
				local out = math.clamp((base + 1.2 + hold - t) / 0.4, 0, 1)
				for i, p in spots do
					local pop = if k < 1 then Data.Pop(t - lockAt, 0.18) else 1
					local pos = p + Vector3.new(0, 3, 0)
					if locks[i] then
						locks[i].Size = Vector3.new(lockD * pop, lockD * pop, 0.1)
						locks[i].CFrame = facing(pos)
						fade(locks[i], k * out, 0)
					end
					if arcs[i] then
						arcs[i].CFrame = facing(pos) * CFrame.Angles(0, 0, -t * 0.8)
						fade(arcs[i], k * out * 0.9, 0)
					end
				end
			end
			if not ended and t > base + 1.0 then
				ended = true
				emit(scope, "BR_Petals", CFrame.new(mid), 1)
			end
		end
	end)
end

-- ShadowRanks -----------------------------------------------------------------------------------------------------------------------

local SR = {}

-- Mockup 51 p1: a dark disc and a red target ring with four studs under the boss, dark motes. The boss is never tinted.
function SR.Windup(model, rig, info)
	local c = ctxOf(model, rig, info)
	local dur = windupSeconds(c)
	local D0 = Data.Stud("RanksRing", c.H)
	run("Windup", dur, function(scope)
		emit(scope, "SR_Windup", CFrame.new(c.pos), c.S)
		local disc = mesh(scope, "FxShared_Disc", P.Deep, flat(D0 * 0.9), CFrame.new(c.pos))
		local ringA =
			sprite(scope, "FxTex_CK_RuneSeal", P.Crimson, flat(D0), CFrame.new(c.pos + Vector3.new(0, 0.1, 0)))
		return function(_t, u)
			if disc then
				disc.Size = flat(D0 * 0.9 * (0.5 + 0.5 * math.min(u * 2, 1)))
				fade(disc, 0.35 * u, 0.2)
			end
			fade(ringA, 0.3 + 0.5 * u, 0)
		end
	end)
end

-- Mockup 51 p3 / 28: the plant. A thick raised ring (lip mesh + ring sprite), twelve faceted spikes, a crack web, a huge dark
-- silhouette of the knight behind at 40 percent, rock chips.
function SR.Cast(model, rig, info)
	local c = ctxOf(model, rig, info)
	feel("SR_Plant", nil)
	feelCall("Crack", CFrame.new(c.plant), 9 * c.S / 3, 2500)
	run("Cast", 1.6, function(scope)
		emit(scope, "SR_Plant", CFrame.new(c.plant), c.S)
		local d = Data.Stud("RanksRing", c.H)
		local lip = mesh(scope, "FxShared_RingThick", P.Armor, flat(d), CFrame.new(c.pos))
		local ringA = sprite(scope, "FxTex_CK_RuneSeal", P.Hot, flat(d), CFrame.new(c.pos + Vector3.new(0, 0.2, 0)))
		local web = sprite(
			scope,
			"FxTex_CK_CrackWeb",
			P.Hot,
			flat(Data.Stud("RanksCrack", c.H)),
			CFrame.new(c.pos + Vector3.new(0, 0.05, 0))
		)
		spikes(scope, c.pos, 12, d * 0.42, 0.2 * c.H * 0.7, Data.Stud("RanksSpike", c.H), P.Armor, 1.0)
		debris(scope, c.pos + Vector3.new(0, 0.5, 0), 6, P.Chip, 1.5, 3.5, 16, 0.9)
		local ghost = if reduced() then nil else takeGhost(model, 1.2, SHADE)
		if ghost then
			table.insert(scope.extra, function()
				giveGhost(ghost)
			end)
			local pv = model:GetPivot()
			ghost.model:PivotTo(pv * CFrame.new(0, 0, 0) + c.dir * -(0.3 * c.H))
		end
		return function(t, _u)
			local k = math.clamp(1 - (t - 0.2) / 1.2, 0, 1)
			fade(lip, k, 0.1)
			fade(ringA, k, 0)
			fade(web, k * 0.9, 0)
			if ghost then
				ghostAlpha(ghost, 0.4 * math.clamp(t / 0.15, 0, 1) * math.clamp((1.5 - t) / 0.4, 0, 1))
			end
		end
	end)
end

-- Mockup 51 p4 / 28: the shadow knight (a dark translucent clone, 0.9 of the boss) walks out of two dark crescent ribbons with a
-- smaller red ring and red diamonds.
function SR.Impact(model, rig, info)
	local c = ctxOf(model, rig, info)
	run("Impact", 1.8, function(scope)
		emit(scope, "SR_Rise", CFrame.new(c.pos), c.S)
		local d = Data.Stud("RanksRing", c.H) * 0.5
		local out = c.pos + Vector3.new(-c.dir.Z, 0, c.dir.X) * (0.6 * c.H)
		local ringA = sprite(scope, "FxTex_CK_RuneSeal", P.Crimson, flat(d), CFrame.new(out + Vector3.new(0, 0.1, 0)))
		local rib = {}
		for k = 1, 2 do
			rib[k] =
				sprite(scope, "FxTex_CK_Crescent", P.Shadow, Vector3.new(0.5 * c.H, 0.1, 0.25 * c.H), CFrame.new(out))
		end
		local ghost = if reduced() then nil else takeGhost(model, 0.9, SHADE)
		if ghost then
			table.insert(scope.extra, function()
				giveGhost(ghost)
			end)
		end
		return function(t, u)
			fade(ringA, math.clamp(1 - u, 0, 1) * 0.8, 0)
			for k, r in rib do
				local a = t * 2.4 + k * math.pi
				r.CFrame = CFrame.new(out + Vector3.new(0, 1 + t * 6 * (k * 0.5), 0)) * CFrame.Angles(0, a, 0)
				fade(r, math.clamp(1 - u * 1.2, 0, 1) * 0.85, 0)
			end
			if ghost then
				local pos = out + c.dir * (t * 6)
				local pv = model:GetPivot()
				ghost.model:PivotTo(CFrame.new(pos.X, pv.Y, pos.Z) * pv.Rotation)
				ghostAlpha(ghost, 0.35 * math.clamp(t / 0.3, 0, 1) * math.clamp((1.8 - t) / 0.5, 0, 1))
			end
		end
	end)
end

-- ParryStance -----------------------------------------------------------------------------------------------------------------------

local PS = {}

-- Mockup 54 p1/p2: a gold target ring (studs) at the boss feet, gold sparks, gold outline on the boss.
function PS.Windup(model, rig, info)
	local c = ctxOf(model, rig, info)
	local dur = windupSeconds(c)
	run("Windup", dur, function(scope)
		emit(scope, "PS_Windup", CFrame.new(c.hand), c.S * 0.8)
		local h = rim(scope, model, P.Gold)
		local d = Data.Stud("GuardRing", c.H)
		local ringA = sprite(scope, "FxTex_CK_RuneSeal", P.Gold, flat(d), CFrame.new(c.pos + Vector3.new(0, 0.1, 0)))
		return function(_t, u)
			setRim(h, 0, 0.8 * u)
			if ringA then
				ringA.Size = flat(d * (1.1 - 0.1 * u))
				fade(ringA, 0.4 + 0.6 * u, 0)
			end
		end
	end)
end

-- The guard dome (translucent faceted gold shell, 0.95 of the boss wide, with a thick gold floor ring and star points on its
-- equator) lives until the ward ends: 6 s, a break or a ward_end record; 1 Hz pulse.
local function startGuard(c)
	local id = c.info.Id
	if guards[id] then
		guards[id].scope.stop = true
	end
	local g = {
		pos = c.pos,
		H = c.H,
		S = c.S,
		dir = c.dir,
		model = c.model,
		rig = c.rig,
		seat = c.seat,
		arena = c.arena,
		at = os.clock(),
	}
	g.scope = run("Guard", Data.GuardSeconds + 1.5, function(scope)
		local Dm = Data.Stud("GuardDome", c.H)
		local dome = mesh(scope, "Fx_R01_Dome", P.Gold, Vector3.new(Dm, 0.75 * c.H, Dm), CFrame.new(c.pos))
		local ringA =
			sprite(scope, "FxTex_CK_RuneSeal", P.Gold2, flat(Dm * 1.05), CFrame.new(c.pos + Vector3.new(0, 0.15, 0)))
		local ringB = mesh(scope, "FxShared_RingThick", P.Gold2, flat(Dm * 1.0), CFrame.new(c.pos))
		local starL =
			sprite(scope, "FxTex_CK_Burst8", P.GoldEdge, Vector3.new(0.12 * c.H, 0.12 * c.H, 0.1), facing(c.pos), FRONT)
		local starR =
			sprite(scope, "FxTex_CK_Burst8", P.GoldEdge, Vector3.new(0.12 * c.H, 0.12 * c.H, 0.1), facing(c.pos), FRONT)
		g.dome = dome
		local still = reduced()
		return function(t, u)
			if g.broken then
				return
			end
			local pulse1 = if still then 0.5 else Data.Pulse(t)
			local grow = math.min(t / 0.18, 1)
			local tail = math.clamp((1 - u) * 6, 0, 1)
			if dome then
				dome.Size = Vector3.new(Dm * grow, 0.75 * c.H * grow, Dm * grow)
				fade(dome, (0.33 + 0.05 * pulse1) * grow * tail, 0)
			end
			fade(ringA, (0.8 + 0.2 * pulse1) * grow * tail, 0)
			fade(ringB, 0.6 * grow * tail, 0.1)
			local right = Vector3.new(-c.dir.Z, 0, c.dir.X)
			local eq = c.pos + Vector3.new(0, 0.38 * c.H, 0)
			for sgn, s in { [-1] = starL, [1] = starR } do
				if s then
					s.CFrame = facing(eq + right * sgn * Dm * 0.5)
					fade(s, grow * tail, 0)
				end
			end
		end
	end)
	if g.scope then
		guards[id] = g
		table.insert(g.scope.extra, function()
			if guards[id] == g then
				guards[id] = nil
			end
		end)
	end
	return g
end

-- Plant: gold shock ring, an 8-point gold star at the sword base, the kit burst.
function PS.Cast(model, rig, info)
	local c = ctxOf(model, rig, info)
	feel("PS_Plant", nil)
	feelCall("Crack", CFrame.new(c.plant), 3, 2000)
	run("Cast", 0.8, function(scope)
		emit(scope, "PS_Plant", CFrame.new(c.plant), c.S)
		pulse(
			scope,
			"FxTex_CK_RuneSeal",
			P.Gold,
			c.plant + Vector3.new(0, 0.2, 0),
			8,
			Data.Stud("GuardRing", c.H) * 0.7,
			0.5,
			0.9
		)
		pulse(scope, "FxTex_CK_Burst8", P.GoldEdge, c.plant + Vector3.new(0, 0.3, 0), 6, 18, 0.35, 1)
		return nil
	end)
end

function PS.Impact(model, rig, info)
	startGuard(ctxOf(model, rig, info))
end

-- A parry (mockup 54 p4/p5): a white-gold band round the dome equator, eight sharp spikes on the dome, hit stop (Feel preset); a gold
-- crescent flies to each silenced die trailing gold chips and the die flashes white-gold. record.Info = { Cells, Seat }.
local function reflect(record)
	local g = guards[record.Id]
	if g == nil then
		for _, any in guards do
			g = any
		end
	end
	if g == nil or g.broken then
		return
	end
	local now = os.clock()
	local gated = now - lastParry < Data.ParryGap
	lastParry = if gated then lastParry else now
	local seat = (record.Info and record.Info.Seat) or g.seat
	local from = g.pos + g.dir * (0.3 * g.H) + Vector3.new(0, 0.5 * g.H, 0)
	if not gated then
		feel("PS_Parry", CFrame.new(g.pos), P.Gold)
	end
	run("Impact", 1.0, function(scope)
		if not gated then
			emit(scope, "PS_Parry", CFrame.new(from), g.S * 0.55)
			local Dm = Data.Stud("GuardDome", g.H)
			pulse(
				scope,
				"FxTex_CK_RuneSeal",
				P.GoldEdge,
				g.pos + Vector3.new(0, 0.5 * g.H, 0),
				Dm * 0.9,
				Dm * 1.1,
				0.25,
				1
			)
			for k = 1, 8 do
				local a = (k / 8) * TAU
				local p = g.pos + Vector3.new(math.cos(a) * Dm * 0.46, 0.4 * g.H, math.sin(a) * Dm * 0.46)
				local sp = sprite(
					scope,
					"FxTex_CK_Burst8",
					P.GoldEdge,
					Vector3.new(0.12 * g.H, 0.12 * g.H, 0.1),
					facing(p),
					FRONT
				)
				if sp then
					local t0 = scope.t or 0
					table.insert(scope.anims, function(t)
						fade(sp, math.clamp(1 - (t - t0) / 0.3, 0, 1), 0)
						return t - t0 >= 0.3
					end)
				end
			end
		end
		local runs = {}
		local cl = math.min(Data.Stud("GuardDome", g.H), 30)
		for k, cell in (record.Info and record.Info.Cells) or {} do
			if k > 3 then
				break
			end
			local die = cellPos(cell, seat, g.arena) + Vector3.new(0, 1.6, 0)
			local arc = sprite(scope, "FxTex_CK_Crescent", P.Gold2, Vector3.new(cl, cl * 0.5, 0.1), facing(from), FRONT)
			local flash = sprite(scope, "FxTex_CK_Burst8", P.GoldEdge, flat(Data.CELL), CFrame.new(die))
			table.insert(runs, { from = from, to = die, arc = arc, flash = flash, hit = false, delay = 0.06 * (k - 1) })
			debris(scope, from, 8, P.Gold2, 1.2, 2.2, 6, 0.8, nil, "Fx_Diamond")
		end
		return function(t, _u)
			for _, r in runs do
				local u = math.clamp((t - r.delay) / 0.28, 0, 1)
				if t >= r.delay and r.arc then
					local pos = r.from:Lerp(r.to, u) + Vector3.new(0, 7 * math.sin(math.pi * u), 0)
					r.arc.CFrame = rollAlong(pos, (r.to - r.from).Unit)
					fade(r.arc, if u < 1 then 0.95 else 0, 0)
				end
				if u >= 1 and not r.hit then
					r.hit = true
					emit(scope, "PS_Counter", CFrame.new(r.to), 1)
					feel("PS_Counter", nil)
				end
				if r.flash and r.hit then
					local k = math.clamp(1 - (t - r.delay - 0.28) / 0.4, 0, 1)
					r.flash.CFrame = CFrame.new(r.to) * CFrame.Angles(0, t * 3, 0)
					fade(r.flash, k, 0)
				end
			end
		end
	end)
end

-- Three gold stars circling the head while the boss is stunned (the guard broke; mockup 54 p6).
local function stunStars(g)
	run("Moment", 2.0, function(scope)
		local stars = {}
		for i = 1, 3 do
			stars[i] = mesh(scope, "Fx_Star4", P.Gold, flat(g.S * 0.7), CFrame.new(g.pos))
		end
		return function(t, u)
			local head = jointPos(g.rig, "Head", g.pos + Vector3.new(0, g.H * 0.92, 0)) + Vector3.new(0, g.H * 0.08, 0)
			for i, s in stars do
				local a = (i / 3) * TAU + t * 5.2
				s.CFrame = CFrame.new(head + Vector3.new(math.cos(a) * g.S * 1.4, 0, math.sin(a) * g.S * 1.4))
					* CFrame.Angles(0, t * 4, 0)
				fade(s, math.min(1, (1 - u) * 4), 0.05)
			end
		end
	end)
end

-- The guard shatters (mockup 54 p6 / 57 p4): the dome flashes out and ten gold faceted shards scatter; the boss staggers.
local function breakGuard(g, stun: boolean)
	if g.broken then
		return
	end
	g.broken = true
	if g.scope then
		g.scope.stop = true
	end
	feel("PS_Break", nil)
	run("Impact", 1.2, function(scope)
		local at = g.pos + Vector3.new(0, g.H * 0.4, 0)
		emit(scope, "PS_Break", CFrame.new(at), g.S * 0.8)
		local Dm = Data.Stud("GuardDome", g.H)
		local dome = mesh(scope, "Fx_R01_Dome", P.Gold, Vector3.new(Dm, 0.75 * g.H, Dm), CFrame.new(g.pos))
		debris(scope, at, 10, P.Gold2, 2.6, 7, 16, 1.0, nil, "Fx_Diamond")
		return function(t, _u)
			local k = math.clamp(t / 0.3, 0, 1)
			if dome then
				dome.Size = Vector3.new(Dm * (1 + 0.25 * k), 0.75 * g.H * (1 + 0.25 * k), Dm * (1 + 0.25 * k))
				fade(dome, (1 - k) * 0.35, 0)
			end
		end
	end)
	if stun then
		stunStars(g)
	end
end

local function endGuard(g)
	if g and not g.broken and g.scope then
		g.scope.stop = true
	end
end

-- VowMark ---------------------------------------------------------------------------------------------------------------------------

local VM = {}

-- Mockup 56 p2: a small red ring at the blade tip, red diamonds gathering, thin outline on the boss.
function VM.Windup(model, rig, info)
	local c = ctxOf(model, rig, info)
	local dur = windupSeconds(c)
	run("Windup", dur, function(scope)
		local tip = c.plant + Vector3.new(0, 0.55 * c.H * 0.5, 0)
		emit(scope, "VM_Gather", CFrame.new(c.plant + Vector3.new(0, 0.25 * c.H, 0)), c.S * 0.8)
		local h = rim(scope, model, P.Seal)
		local ringA =
			sprite(scope, "FxTex_CK_RuneSeal", P.Crimson, Vector3.new(0.2 * c.H, 0.2 * c.H, 0.1), facing(tip), FRONT)
		return function(t, u)
			setRim(h, 0, 0.5 * u)
			if ringA then
				ringA.CFrame = facing(tip) * CFrame.Angles(0, 0, t * 1.5)
				fade(ringA, 0.4 + 0.6 * u, 0)
			end
		end
	end)
end

-- Mockup 56 p1/p3 / 35: seven thin red threads (the middle one thicker) from the blade tip to the die with diamonds on them, a red
-- target ring under the die; at 0.25 s the stamp: two crossed red chains and a 12-point burst (the seal object builds the seal).
function VM.Cast(model, rig, info)
	local c = ctxOf(model, rig, info)
	local cell = info.Info and info.Info.Cells and info.Info.Cells[1]
	if type(cell) ~= "number" then
		return
	end
	local die = cellPos(cell, c.seat, c.arena)
	feel("VM_Plant", nil)
	run("Cast", 1.2, function(scope)
		local from = c.plant + Vector3.new(0, 0.28 * c.H, 0)
		local threads, gems = {}, {}
		for i = 1, 7 do
			threads[i] = block(scope, P.Seal, Vector3.new(if i == 4 then 1 else 0.5, 0.5, 1), CFrame.new(from))
		end
		for i = 1, 5 do
			gems[i] = mesh(scope, "Fx_Diamond", P.Hot, Vector3.new(0.9, 1.6, 0.8), CFrame.new(from))
		end
		local cellD = Data.Stud("VowRing", c.H)
		local circle = sprite(scope, "FxTex_CK_RuneSeal", P.Hot, flat(cellD), CFrame.new(die.X, die.Y + 0.1, die.Z))
		local chains = {}
		for k = 1, 2 do
			chains[k] = sprite(
				scope,
				"FxTex_CK_Chain",
				P.Hot,
				Vector3.new(1.2 * Data.CELL, 0.1, 0.9),
				CFrame.new(die.X, die.Y + 0.5, die.Z) * CFrame.Angles(0, (k * 2 - 3) * math.pi / 4, 0)
			)
		end
		local stamped = false
		return function(t, _u)
			local travel = math.clamp(t / 0.25, 0, 1)
			local fan = Data.CELL * 0.45
			for i, th in threads do
				if th then
					local to = die + Vector3.new((i - 4) * fan / 3, 1.4, 0)
					local tip = from:Lerp(to, travel)
					th.Size = Vector3.new(th.Size.X, th.Size.Y, math.max((tip - from).Magnitude, 0.1))
					th.CFrame = CFrame.lookAt((from + tip) / 2, tip)
					fade(th, math.clamp((0.9 - t) / 0.6, 0, 1) * 0.8, 0.05)
				end
			end
			for i, gm in gems do
				if gm then
					local f = ((t * 1.8) + i / 5) % 1
					local to = die + Vector3.new(0, 1.6, 0)
					gm.CFrame = CFrame.new(from:Lerp(to, f * travel))
					fade(gm, math.clamp((0.9 - t) / 0.4, 0, 1), 0.1)
				end
			end
			if circle then
				circle.Size = flat(cellD * Data.Pop(t, 0.18))
				fade(circle, math.clamp(1 - t / 1.1, 0, 1), 0)
			end
			if t >= 0.25 and not stamped then
				stamped = true
				emit(scope, "VM_Stamp", CFrame.new(die.X, die.Y + 1, die.Z), 1)
				feel("VM_Stamp", nil)
				pulse(
					scope,
					"FxTex_CK_Burst12",
					P.White,
					Vector3.new(die.X, die.Y + 1.2, die.Z),
					Data.Stud("VowStar", c.H) * 0.5,
					Data.Stud("VowStar", c.H),
					0.3,
					1
				)
			end
			if stamped then
				local k = math.clamp(1 - (t - 0.25) / 0.9, 0, 1)
				for _, ch in chains do
					fade(ch, k * 0.9, 0)
				end
			end
		end
	end)
end

-- Aftermath: the sigil is scorched into the cell (a dark disc fading over 3.5 s).
function VM.Impact(model, rig, info)
	local c = ctxOf(model, rig, info)
	local cell = info.Info and info.Info.Cells and info.Info.Cells[1]
	if type(cell) ~= "number" then
		return
	end
	local die = cellPos(cell, c.seat, c.arena)
	run("Impact", 3.5, function(scope)
		local scorch = mesh(scope, "FxShared_Disc", P.Black, flat(7.5), CFrame.new(die.X, die.Y - 0.45, die.Z))
		return function(_t, u)
			fade(scorch, 1 - u, 0.5)
		end
	end)
end

-- Mockup 56 p5 / 58 p3: after the seal has been held visible for Data.StrikeLead a tall faceted crystal blade (two crossed panels,
-- 6 studs wide) falls in 100 ms with a white-red 12-point burst, a floor ring, two red cube chunks.
local function strike(cell: number, seat, arena)
	local die = cellPos(cell, seat, arena)
	local lead = Data.StrikeLead
	run("Impact", lead + 1.2, function(scope)
		local W = Data.Stud("VowBlade", Data.BossHeight) * 1
		local Hh = 44
		local setBlade = crossPanels(scope, "FxTex_CK_Crystal", P.Hot, W, Hh)
		local landed = false
		local cubes = {}
		for i = 1, 2 do
			cubes[i] = block(scope, P.Hot, Vector3.new(1.2, 1.2, 1.2), CFrame.new(die))
		end
		return function(t, _u)
			if t < lead then
				return
			end
			local age = t - lead
			local f = math.clamp(age / Data.BladeFall, 0, 1)
			local y = (Hh / 2 + 40) * (1 - f) + Hh / 2
			setBlade(
				Vector3.new(die.X, die.Y + y, die.Z),
				Hh,
				if f < 1 then 1 else math.clamp(1 - (age - Data.BladeFall) / 0.25, 0, 1)
			)
			if f >= 1 and not landed then
				landed = true
				feel("VM_Strike", nil)
				emit(scope, "VM_Strike", CFrame.new(die.X, die.Y + 1.4, die.Z), 1)
				local B = Data.Stud("VowBurst", Data.BossHeight)
				pulse(
					scope,
					"FxTex_CK_Burst12",
					P.White,
					Vector3.new(die.X, die.Y + 1.5, die.Z),
					B * 0.5,
					B * 1.1,
					0.35,
					1
				)
				pulse(
					scope,
					"FxTex_CK_Burst12",
					P.Hot,
					Vector3.new(die.X, die.Y + 1.4, die.Z),
					B * 0.7,
					B * 1.4,
					0.45,
					0.8
				)
				pulse(scope, "FxTex_CK_RuneSeal", P.Hot, Vector3.new(die.X, die.Y + 0.2, die.Z), 4, 14, 0.4, 0.9)
			end
			if landed then
				local a2 = age - Data.BladeFall
				for i, p in cubes do
					if p then
						local vx, vy, vz = Data.Ballistic((i * 2 - 3) * 3, 11, (i - 1.5) * 2, a2, 30)
						p.CFrame = CFrame.new(die.X + vx, die.Y + 2 + vy, die.Z + vz) * CFrame.Angles(a2 * 4, a2 * 3, 0)
						fade(p, math.clamp(1 - a2 / 0.7, 0, 1), 0.05)
					end
				end
			end
		end
	end)
end

-- CrimsonFury ---------------------------------------------------------------------------------------------------------------------

local CF = {}

local function laneEnemies(c, cap: number)
	local out = {}
	for _, e in enemiesRef or {} do
		if e.part and e.part.Parent and not e.dead and e.kind ~= "Boss" and e.seat == c.seat then
			table.insert(out, e)
		end
	end
	table.sort(out, function(a, b)
		return (a.part.Position - c.pos).Magnitude < (b.part.Position - c.pos).Magnitude
	end)
	for i = #out, cap + 1, -1 do
		out[i] = nil
	end
	return out
end

-- Mockup 55 p1/p2: outline on the lane enemies, a thick red ring with studs under the knight, polygonal flame tongues ramping.
function CF.Windup(model, rig, info)
	local c = ctxOf(model, rig, info)
	local dur = windupSeconds(c)
	local cap = if low() then Data.MaxEnemyAuras // 2 else Data.MaxEnemyAuras
	run("Windup", dur, function(scope)
		emit(scope, "CF_Windup", CFrame.new(c.pos), c.S)
		local h = rim(scope, model, P.Hot)
		local d = Data.Stud("FuryRing", c.H)
		local ringA = sprite(scope, "FxTex_CK_RuneSeal", P.Crimson, flat(d), CFrame.new(c.pos + Vector3.new(0, 0.1, 0)))
		local flame = flames(scope, c.pos, c.H, if low() then 5 else 8, P.Hot)
		local outlines = {}
		for _, e in laneEnemies(c, cap) do
			local target = if e.rig and e.rig.model then e.rig.model else e.part
			local o = rim(scope, target, P.Hot)
			if o then
				table.insert(outlines, o)
			end
		end
		return function(t, u)
			setRim(h, 0, 0.8 * u)
			if ringA then
				ringA.Size = flat(d * (1.15 - 0.15 * u))
				fade(ringA, (0.5 + 0.3 * Data.Pulse(t * 2)) * (0.4 + 0.6 * u), 0)
			end
			flame(t, u * 0.8)
			for _, o in outlines do
				setRim(o, 0, 0.5 + 0.4 * Data.Pulse(t * 1.5))
			end
		end
	end)
end

-- Mockup 55 p3 / 38: the slam. A big raised ring, an 8-point floor burst at the blade, red spikes, a hex crack web, three nested
-- crescent rings sweeping out, a thin dome outline.
function CF.Cast(model, rig, info)
	local c = ctxOf(model, rig, info)
	feel("CF_Slam", nil)
	feelCall("Crack", CFrame.new(c.plant), 3 * c.S, 2500)
	run("Cast", 1.4, function(scope)
		emit(scope, "CF_Slam", CFrame.new(c.plant), c.S)
		local d = Data.Stud("FurySlam", c.H)
		local lip = mesh(scope, "FxShared_RingThick", P.Hot, flat(d), CFrame.new(c.pos))
		local ringA = sprite(scope, "FxTex_CK_RuneSeal", P.Hot, flat(d), CFrame.new(c.pos + Vector3.new(0, 0.2, 0)))
		local web = sprite(
			scope,
			"FxTex_CK_CrackWeb",
			P.Hot,
			flat(Data.Stud("RanksCrack", c.H)),
			CFrame.new(c.pos + Vector3.new(0, 0.05, 0))
		)
		pulse(scope, "FxTex_CK_Burst8", P.Crimson, c.plant + Vector3.new(0, 0.3, 0), 6, 0.22 * c.H, 0.4, 0.6)
		for k = 1, 3 do
			pulse(
				scope,
				"FxTex_CK_Crescent",
				if k == 1 then P.Crimson else P.Hot,
				c.pos + Vector3.new(0, 0.3 + k * 0.05, 0),
				d * 0.4,
				d * (0.7 + 0.15 * k),
				0.6,
				0.9,
				0.08 * k,
				k * 0.5
			)
		end
		spikes(scope, c.pos, 8, d * 0.3, 0.2 * c.H * 0.6, 0.35 * c.H, P.Armor, 0.9)
		local shell = mesh(scope, "Fx_R01_Dome", P.Hot, Vector3.new(0.8 * c.H, 0.9 * c.H, 0.8 * c.H), CFrame.new(c.pos))
		return function(t, _u)
			local k = math.clamp(1 - (t - 0.1) / 1.2, 0, 1)
			fade(lip, k * 0.6, 0.2)
			fade(ringA, k * 0.5, 0)
			fade(web, k * 0.5, 0)
			fade(shell, math.clamp(1 - t / 0.4, 0, 1) * 0.1, 0)
		end
	end)
end

-- Mockup 55 p4 / 38: the 6 s of the haste: a polygonal flame aura on the boss, red diamond sparks, red outline and speed streaks on
-- the nearest lane enemies.
function CF.Impact(model, rig, info)
	local c = ctxOf(model, rig, info)
	local cap = if low() then Data.MaxEnemyAuras // 2 else Data.MaxEnemyAuras
	run("Fury", 6.3, function(scope)
		-- A scope-owned carrier lets the pooled particles follow skinned bones
		-- without parenting attachments to a model that may die mid-fury.
		local chest = jointPos(rig, "Chest", c.pos + Vector3.yAxis * (c.H * 0.5))
		local anchor = block(scope, P.Hot, Vector3.one * 0.1, CFrame.new(chest))
		if anchor then
			emit(scope, "CF_Aura", anchor.CFrame, c.S, anchor)
		else
			emit(scope, "CF_Aura", CFrame.new(c.pos + Vector3.new(0, c.H * 0.5, 0)), c.S)
		end
		local h = rim(scope, model, P.Hot)
		local flame = flames(scope, c.pos, c.H, if low() then 5 else 8, P.Hot)
		local worn = {}
		local nextScan = 0
		local still = reduced()
		return function(t, u)
			if not model.Parent then
				scope.stop = true
				return
			end
			local center = groundAt(model:GetPivot().Position)
			if anchor then
				anchor.Position = jointPos(rig, "Chest", center + Vector3.yAxis * (c.H * 0.5))
			end
			setRim(h, 0, 0.6)
			flame(t, math.min(t / 0.5, 1) * math.clamp((1 - u) * 6, 0, 1), center)
			if t >= nextScan then
				nextScan = t + 0.5
				for _, e in laneEnemies(c, cap) do
					if worn[e] == nil then
						local target = if e.rig and e.rig.model then e.rig.model else e.part
						local w = { outline = rim(scope, target, P.Hot) }
						if not still then
							w.trail =
								D().Fx.Trail(e.part, { Color = P.Hot, Lifetime = 0.3, Width = 1.6, LightEmission = 1 })
							if w.trail then
								table.insert(scope.extra, function()
									D().Fx.ReleaseTrail(w.trail)
								end)
							end
							emit(scope, "CF_Enemy", CFrame.new(e.part.Position), 1, e.part)
						end
						worn[e] = w
					end
				end
			end
			local out = math.clamp((1 - u) * 6, 0, 1)
			for e, w in worn do
				if e.part.Parent == nil then
					worn[e] = nil
				else
					setRim(w.outline, 0, (0.4 + 0.3 * Data.Pulse(t * 1.5)) * out)
				end
			end
		end
	end)
end

-- Breakable objects ----------------------------------------------------------------------------------------------------------------

local function objectPos(info): Vector3?
	if info.Dist then
		return Layout.PositionAt(info.Dist, info.Seat, info.Arena)
	elseif info.Cell then
		return Layout.CellPosition(info.Cell, info.Seat, info.Arena)
	end
	return D().Boss.Socket(info.Arena, info.Seat, info.Socket)
end

-- The planted greatsword (mockup 57): lit Metal gold blade (#FFC21A) with a pointed tip in the floor, curved crossguard with
-- up-turned tips, brown wrapped grip (3 bands), gold diamond pommel. `at` = floor point, hs = total height. No neon.
local function buildSword(scope, at: Vector3, facing_: Vector3, hs: number)
	local f = frame(at, facing_)
	local list = {}
	local function add(color, size, off: CFrame, material, shape)
		local p = block(scope, color, size, f * off, material or Enum.Material.Metal, shape)
		if p then
			p.Transparency = 0
			table.insert(list, { part = p, off = off, color = color })
		end
		return p
	end
	local tipH = hs * 0.1
	local bladeH = hs * 0.5
	local bw = math.min(hs * 0.16, 5)
	local gold = P.Gold2
	local base = tipH
	-- blade body and the point (a wedge pair pointing down into the floor)
	add(gold, Vector3.new(bw, bladeH, bw * 0.28), CFrame.new(0, base + bladeH / 2, 0))
	add(gold, Vector3.new(bw * 0.7, tipH, bw * 0.28), CFrame.new(0, tipH / 2, 0), nil, nil)
	-- crossguard: centre bar and two up-curved tips
	local gy = base + bladeH + 0.5
	add(gold, Vector3.new(bw * 2.0, 1.1, bw * 0.4), CFrame.new(0, gy, 0))
	for sgn = -1, 1, 2 do
		add(
			gold,
			Vector3.new(bw * 0.6, 1.0, bw * 0.36),
			CFrame.new(sgn * bw * 1.05, gy + 0.55, 0) * CFrame.Angles(0, 0, sgn * math.rad(-35))
		)
	end
	-- grip with three wrapped bands
	local gripH = hs * 0.2
	add(P.Grip, Vector3.new(bw * 0.3, gripH, bw * 0.3), CFrame.new(0, gy + 0.55 + gripH / 2, 0), Enum.Material.Leather)
	for i = 1, 3 do
		add(
			Color3.fromHex("#24120F"),
			Vector3.new(bw * 0.38, 0.35, bw * 0.38),
			CFrame.new(0, gy + 0.55 + gripH * (i / 4), 0),
			Enum.Material.Leather
		)
	end
	-- diamond pommel
	add(
		gold,
		Vector3.new(bw * 0.5, bw * 0.5, bw * 0.5),
		CFrame.new(0, gy + 0.55 + gripH + bw * 0.3, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45))
	)
	return { list = list, frame = f, height = hs, bladeH = bladeH + base }
end

local function placeSword(sw, offset: Vector3, flashAlpha: number)
	for _, e in sw.list do
		e.part.CFrame = sw.frame * e.off + offset
		e.part.Color = if flashAlpha > 0 then e.color:Lerp(P.White, flashAlpha) else e.color
	end
end

-- ParrySword (mockup 57): planted gold greatsword 0.55 of the boss tall on its socket with a gold floor ring. Hit: a white star at
-- mid-blade, a jagged crack down the blade, spikes, shake. Break: ten big gold faceted shards fan out, dome shatters.
local function spawnSword(id: number, info)
	local at = objectPos(info)
	if at == nil then
		return
	end
	local spec = Data.ObjectSpec.ParrySword
	local facing_ = laneDirection(at, info.Seat, info.Arena)
	local entry = { kind = "ParrySword", pos = at, hits = info.Hits, max = info.MaxHits }
	local life = math.clamp((info.ExpireAt or 0) - D().Clock.Now(), 1, 40) / math.max(D().Clock.Mult(), 1) + 0.5
	local hitAt, shakeUntil, shards, breakAt = -10, -10, nil, nil
	local cracks = {}
	entry.scope = run("Sword", life, function(scope)
		local sw = buildSword(scope, at, facing_, spec.Height)
		emit(scope, "PS_Hold", CFrame.new(at + Vector3.new(0, spec.Height * 0.4, 0)), 1)
		local ringD = 0.5 * Data.BossHeight
		local ringA = sprite(scope, "FxTex_CK_RuneSeal", P.Gold2, flat(ringD), CFrame.new(at.X, at.Y + 0.1, at.Z))
		function entry.hit(rec)
			entry.hits = rec.Hits
			hitAt, shakeUntil = scope.t or 0, (scope.t or 0) + 0.16
			local mid = at + Vector3.new(0, spec.Height * 0.45, 0)
			emit(scope, "PS_Hit", CFrame.new(mid), 1)
			pulse(scope, "FxTex_CK_Burst8", P.White, mid, 6, 18, 0.3, 1)
			pulse(scope, "FxTex_CK_Burst8", P.Gold2, mid, 8, 20, 0.35, 0.8, 0, math.pi / 8)
			local n = math.max((rec.MaxHits or spec.Hits) - (rec.Hits or 0), 1)
			local crack = block(
				scope,
				P.Deep,
				Vector3.new(0.12, 0.12, 2.2),
				sw.frame
					* CFrame.new(0, sw.bladeH * (0.2 + 0.2 * n), 0.27)
					* CFrame.Angles(0, 0, math.rad(25 * (n % 2 == 0 and 1 or -1)))
			)
			if crack then
				crack.Transparency = 0
				cracks[#cracks + 1] =
					{ part = crack, y = sw.bladeH * (0.2 + 0.2 * n), ang = 25 * (n % 2 == 0 and 1 or -1) }
			end
		end
		function entry.finish(op)
			if breakAt then
				return
			end
			breakAt = scope.t or 0
			if op == "break" then
				feel("PS_Break", nil)
				local mid = at + Vector3.new(0, spec.Height * 0.4, 0)
				emit(scope, "PS_Break", CFrame.new(mid), 1)
				shards = {}
				for i = 1, 8 do
					local a = (i / 8) * TAU
					local sz = 3 + (i % 3) * 2.4
					local s =
						mesh(scope, "Fx_Diamond", P.Gold2, Vector3.new(sz * 0.6, sz * 1.8, sz * 0.5), CFrame.new(at))
					if s then
						shards[i] = {
							part = s,
							v = Vector3.new(
								math.cos(a) * (8 + i % 3 * 3),
								12 + i % 4 * 2,
								math.sin(a) * (8 + i % 3 * 3)
							),
							spin = i * 1.7,
							start = at + Vector3.new(0, spec.Height * (0.2 + (i % 4) * 0.2), 0),
						}
					end
				end
				for _, e in sw.list do
					e.part.Transparency = 1
				end
				for _, cr in cracks do
					cr.part.Transparency = 1
				end
				fade(ringA, 0, 0)
				local latest
				for _, g in guards do
					if latest == nil or g.at > latest.at then
						latest = g
					end
				end
				if latest and not latest.broken then
					breakGuard(latest, true)
				end
				scope.stopAt = (scope.t or 0) + 1.1
			else
				scope.stopAt = (scope.t or 0) + 0.3
			end
		end
		return function(t, _u)
			if scope.stopAt and t >= scope.stopAt then
				scope.stop = true
			end
			local pulse1 = Data.Pulse(t)
			if shards == nil then
				local shake = if t < shakeUntil
					then Vector3.new(math.sin(t * 90) * 0.25, 0, math.cos(t * 77) * 0.25)
					else Vector3.zero
				local flashA = math.clamp(1 - (t - hitAt) / 0.07, 0, 1)
				local out = if scope.stopAt then math.clamp((scope.stopAt - t) / 0.3, 0, 1) else 1
				placeSword(sw, shake, flashA)
				for _, e in sw.list do
					e.part.Transparency = 1 - out
				end
				for _, cr in cracks do
					cr.part.CFrame = sw.frame * CFrame.new(0, cr.y, 0.27) * CFrame.Angles(0, 0, math.rad(cr.ang))
						+ shake
				end
				fade(ringA, (0.7 + 0.3 * pulse1) * out, 0)
			end
			if shards then
				local age = t - (breakAt or 0)
				for _, s in shards do
					local vx, vy, vz = Data.Ballistic(s.v.X, s.v.Y, s.v.Z, age, 34)
					s.part.CFrame = CFrame.new(s.start + Vector3.new(vx, vy, vz))
						* CFrame.Angles(age * s.spin * 3, age * s.spin, 0)
					fade(s.part, math.clamp(1 - age / 1.0, 0, 1), 0.05)
				end
			end
			D().Counter.Set(
				"obj" .. id,
				CFrame.new(at + Vector3.new(0, spec.Height + 2, 0)),
				if breakAt then nil else entry.hits,
				entry.max
			)
		end
	end)
	if entry.scope == nil then
		return
	end
	table.insert(entry.scope.extra, function()
		D().Counter.Set("obj" .. id, nil, nil, nil)
		if objects[id] == entry then
			objects[id] = nil
		end
	end)
	objects[id] = entry
end

-- OathSeal (mockups 56 p4, 58): the CK_OathSeal sprite (thick ring, hexagram, diamond, three arrows) 1.5 cells wide on a dark disc,
-- turning 20 deg/s, a dashed countdown ring turning the other way, three chain links at 12 / 4 / 8 o'clock, two orbiting crescents,
-- a blade glint over the last 2 s. Stamps with a scale pop. Hit: white flash, chain jolt, a link cracks. Break: links snap and fall,
-- the sigil dissolves upward. (The strike is `strike` above.)
local function spawnSeal(id: number?, cell: number, seat, arena, expireAt: number?, info)
	local base = cellPos(cell, seat, arena)
	local spec = Data.ObjectSpec.OathSeal
	local at = Vector3.new(base.X, base.Y - 0.35, base.Z)
	local old = seals[cell]
	if old and old.scope then
		old.scope.stop = true
	end
	local entry = { kind = "OathSeal", cell = cell, hits = info and info.Hits, max = info and info.MaxHits }
	local clock = D().Clock
	local left0 =
		math.clamp(((expireAt or (clock.Now() + Data.SealSeconds)) - clock.Now()) / math.max(clock.Mult(), 1), 0.5, 12)
	entry.scope = run("Seal", left0 + 1.6, function(scope)
		local Dd = Data.Stud("SealDiameter", Data.BossHeight)
		local disc = mesh(scope, "FxShared_Disc", P.Black, flat(Dd * 0.92), CFrame.new(at))
		local seal = sprite(scope, "FxTex_CK_OathSeal", P.Hot, flat(Dd), CFrame.new(at + Vector3.new(0, 0.1, 0)))
		local dashed =
			sprite(scope, "FxTex_CK_DashRing", P.Crimson, flat(Dd * 1.15), CFrame.new(at + Vector3.new(0, 0.15, 0)))
		local links, cracked = {}, {}
		for k = 1, spec.Links do
			links[k] = mesh(scope, "FxShared_ChainLink", P.Crimson, Vector3.new(0.66, 0.19, 1.0) * 2.4, CFrame.new(at))
		end
		local crescents = {}
		for k = 1, 2 do
			crescents[k] =
				sprite(scope, "FxTex_CK_Crescent", P.Hot, Vector3.new(Dd * 0.6, 0.1, Dd * 0.3), CFrame.new(at))
		end
		local glintStar = mesh(scope, "Fx_Star4", P.White, flat(3), CFrame.new(at))
		local glintBlade = block(scope, P.Hot, Vector3.new(0.25, 7, 0.25), CFrame.new(at))
		emit(scope, "VM_Hold", CFrame.new(at + Vector3.new(0, 0.6, 0)), 1)
		local born = scope.t or 0
		local jolt, flashUntil, ended, endAt, endOp, fallers = -10, -10, false, 0, nil, {}
		local still = reduced()
		function entry.hit(rec)
			entry.hits = rec.Hits
			jolt, flashUntil = scope.t or 0, (scope.t or 0) + 0.05
			emit(scope, "PS_Hit", CFrame.new(at + Vector3.new(0, 1.5, 0)), 0.8)
			pulse(scope, "FxTex_CK_Burst8", P.White, at + Vector3.new(0, 1.2, 0), 3, 9, 0.25, 1)
			local n = ((rec.MaxHits or spec.Hits) - (rec.Hits or 0))
			local which = ((n - 1) % spec.Links) + 1
			if cracked[which] == nil then
				cracked[which] =
					mesh(scope, "Fx_C10_CrackedLink", P.White, Vector3.new(0.5, 0.25, 0.15) * 4.4, CFrame.new(at))
			end
		end
		function entry.finish(op)
			if ended then
				return
			end
			ended, endAt, endOp = true, scope.t or 0, op
			if op == "break" then
				feel("VM_Break", nil)
				emit(scope, "VM_Break", CFrame.new(at + Vector3.new(0, 1.5, 0)), 1)
				for k = 1, spec.Links do
					local x, z = Data.LinkOrbit(k, spec.Links, scope.t or 0, Dd * 0.46)
					fallers[k] =
						{ from = at + Vector3.new(x, 1, z), v = Vector3.new(x * 0.8, 9 + k, z * 0.8), spin = k * 2.3 }
				end
				debris(scope, at + Vector3.new(0, 1, 0), 14, P.Armor, 1.0, 3.0, 9, 1.0, nil, "FxShared_Shard")
			elseif op == "strike" then
				for k = 1, spec.Links do
					local x, z = Data.LinkOrbit(k, spec.Links, scope.t or 0, Dd * 0.46)
					fallers[k] =
						{ from = at + Vector3.new(x, 1, z), v = Vector3.new(x * 1.2, 5, z * 1.2), spin = k * 3 }
				end
			end
			scope.stopAt = (scope.t or 0) + (if op == "expire" then 0.3 else 1.2)
		end
		return function(t, _u)
			if scope.stopAt and t >= scope.stopAt then
				scope.stop = true
			end
			local left = left0 - (t - born)
			local pop = if t - born < 0.18 and not still then Data.Pop(t - born, 0.18) else 1
			local pulse1 = if still then 0.5 else Data.Pulse(t)
			local k = if ended then math.clamp(1 - (t - endAt) / (if endOp == "expire" then 0.3 else 0.9), 0, 1) else 1
			local rise = if endOp == "break" then (t - endAt) * 5 else 0
			local flashA = if t < flashUntil then 1 else 0
			local turn = t * math.rad(20)
			if disc then
				disc.Size = flat(Dd * 0.92 * pop)
				fade(disc, 0.6 * k * math.min((t - born) / 0.1, 1), 0.2)
			end
			if seal then
				seal.Size = flat(Dd * pop)
				seal.CFrame = CFrame.new(at + Vector3.new(0, 0.1 + rise, 0)) * CFrame.Angles(0, turn, 0)
				tint(seal, if flashA > 0 then P.White else P.Hot)
				fade(seal, (0.85 + 0.15 * pulse1) * k, 0)
			end
			if dashed then
				local frac = Data.Countdown(left, Data.SealSeconds)
				dashed.Size = flat(Dd * (1.0 + 0.2 * frac) * pop)
				dashed.CFrame = CFrame.new(at + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, -turn * 2, 0)
				fade(dashed, 0.8 * k, 0)
			end
			for i, cr in crescents do
				local a = t * 1.6 + i * math.pi
				cr.CFrame = CFrame.new(at + Vector3.new(0, 0.5 + 0.4 * i, 0)) * CFrame.Angles(0, a, 0)
				fade(cr, 0.7 * k, 0)
			end
			for i, l in links do
				if l then
					local fall = fallers[i]
					if fall then
						local age = t - endAt
						local vx, vy, vz = Data.Ballistic(fall.v.X, fall.v.Y, fall.v.Z, age, 32)
						l.CFrame = CFrame.new(fall.from + Vector3.new(vx, vy, vz))
							* CFrame.Angles(age * fall.spin, age * 2, 0)
						fade(l, k, 0.05)
					else
						-- links sit at 12 / 4 / 8 o'clock on the ring and turn with the seal
						local a = (i / spec.Links) * TAU + turn
						local r = Dd * 0.46 + (if t - jolt < 0.15 then 0.7 else 0)
						l.CFrame = CFrame.new(at + Vector3.new(math.cos(a) * r, 0.9, math.sin(a) * r))
							* CFrame.Angles(0, -a + math.pi / 2, 0)
						fade(l, (cracked[i] and 0 or 1) * k, 0.05)
						local c = cracked[i]
						if c then
							c.CFrame = l.CFrame
							fade(c, k, 0.05)
						end
					end
				end
			end
			local grow = if ended then 0 else Data.GlintGrow(left)
			if glintStar then
				glintStar.Size = flat(3 * (0.4 + grow * 2.2))
				glintStar.CFrame = CFrame.new(at + Vector3.new(0, 11 + math.sin(t * 5) * 0.4, 0))
					* CFrame.Angles(0, t * 2, 0)
				fade(glintStar, grow, 0.05)
			end
			if glintBlade then
				glintBlade.Size = Vector3.new(0.25, 1 + 7 * grow, 0.25)
				glintBlade.CFrame = CFrame.new(at + Vector3.new(0, 10.5 - 3.5 * grow, 0))
				fade(glintBlade, grow * 0.8, 0.1)
			end
			if info and info.Hits then
				D().Counter.Set(
					"obj" .. (id or -cell),
					CFrame.new(at + Vector3.new(0, 12, 0)),
					if ended then nil else entry.hits,
					entry.max
				)
			end
		end
	end)
	if entry.scope == nil then
		return
	end
	table.insert(entry.scope.extra, function()
		if id then
			D().Counter.Set("obj" .. id, nil, nil, nil)
			if objects[id] == entry then
				objects[id] = nil
			end
		end
		if seals[cell] == entry then
			seals[cell] = nil
		end
	end)
	seals[cell] = entry
	if id then
		objects[id] = entry
	end
end

-- Registers a guard <-> sword link by order of arrival and the sword's own visuals. Returns true when handled.
function CK.Object(record): boolean
	local info = record.Info
	if type(info) ~= "table" or (info.Kind ~= "ParrySword" and info.Kind ~= "OathSeal") then
		return false
	end
	local ok, err = pcall(function()
		local id = info.ObjectId
		if info.Op == "spawn" then
			if info.Kind == "ParrySword" then
				spawnSword(id, info)
			elseif type(info.Cell) == "number" then
				spawnSeal(id, info.Cell, info.Seat, info.Arena, info.ExpireAt, info)
			end
		elseif info.Op == "hit" then
			local o = objects[id]
			if o and o.hit then
				o.hit(info)
			end
		else -- break / expire
			local o = objects[id]
			if o and o.finish then
				o.finish(info.Op)
			end
		end
	end)
	if not ok then
		warn("[CrimsonKnightFx] object failed: " .. tostring(err))
	end
	return true
end

-- State records (A, Phase "state"): strike / clear on VowMark, reflect / ward_end on ParryStance. Returns true when handled.
function CK.State(record, enemies): boolean
	if enemies then
		enemiesRef = enemies
	end
	local info = record.Info
	if type(info) ~= "table" then
		return false
	end
	if record.Ability == "ParryStance" then
		local ok, err = pcall(function()
			if info.Op == "reflect" then
				reflect(record)
			elseif info.Op == "ward_end" then
				endGuard(guards[record.Id])
			end
		end)
		if not ok then
			warn("[CrimsonKnightFx] state failed: " .. tostring(err))
		end
		return true
	elseif record.Ability == "VowMark" then
		local ok, err = pcall(function()
			if info.Op == "strike" then
				local cell = info.Cells and info.Cells[1]
				if type(cell) == "number" then
					local s = seals[cell]
					if s and s.finish then
						task.delay(Data.StrikeLead, function() -- the seal stays whole for 0.3 s before the blade lands
							pcall(s.finish, "strike")
						end)
					end
					strike(cell, info.Seat or record.Seat, info.Arena or knownArena)
				end
			elseif info.Op == "clear" then
				for _, s in seals do
					if s.finish then
						s.finish("expire")
					end
				end
			end
		end)
		if not ok then
			warn("[CrimsonKnightFx] state failed: " .. tostring(err))
		end
		return true
	end
	return false
end

-- Late joiners: a BossEffects mark entry without a seal gets one (no hit counter: the object record never reached this client).
function CK.Sync(snapshot, enemies)
	if enemies then
		enemiesRef = enemies
	end
	local effects, seat, arena = snapshot.BossEffects, snapshot.Seat, snapshot.Mode or snapshot.PlayerCount
	for _, e in effects or {} do
		if e.Kind == "mark" and type(e.Cell) == "number" and seals[e.Cell] == nil and e.Boss ~= nil then
			pcall(spawnSeal, nil, e.Cell, e.Seat or seat, arena, e.StrikeAt, nil)
		end
	end
end

function CK.Spawned(e, enemies)
	enemiesRef = enemies or enemiesRef
	CK.Moment("Spawn", e)
end

function CK.Killed(e)
	CK.Moment("Death", e)
end

function CK.Removed(e)
	if idle[e] then
		idle[e].stop = true
	end
end

-- Registry entry: `id` is the ability id; the Hook below does the dispatch.
function CK.Ability(id: string, hook: string, model, rig, info)
	if info.Ability == id then
		CK.Hook(hook, model, rig, info)
	end
end

-- Boss moments ----------------------------------------------------------------------------------------------------------------------

-- Phase moment (2 or 3, once per boss). Phase 2 (mockup 33): a double ring with studs, one long zig-zag floor crack, chips, red
-- diamonds, a 35 percent red wash. Phase 3 (mockup 29): a branching crack network to the board, four crescent ripples, 55 percent.
local function phaseMoment(c, n: number)
	local id = c.info.Id
	if (seenPhase[id] or 1) >= n then
		return
	end
	seenPhase[id] = n
	feel("Phase" .. n, CFrame.new(c.pos), P.Hot)
	feelCall("Crack", CFrame.new(c.pos), 6 * c.S, 4000)
	washTo(if n == 3 then 0.65 else 0.45, if n == 3 then 9 else 6) -- screen tint only (Lighting), never covers the dice icons
	local hold = if n == 3 then 6 else 4
	run("Moment", hold + 1, function(scope)
		emit(scope, "Roar", CFrame.new(c.pos), c.S)
		local h = rim(scope, c.model, if n == 3 then P.Gold2 else P.Hot)
		local d = Data.Stud("PhaseRing", c.H)
		pulse(scope, "FxTex_CK_RuneSeal", P.Crimson, c.pos + Vector3.new(0, 0.1, 0), d * 0.5, d, 0.7, 0.9)
		pulse(scope, "FxTex_CK_RuneSeal", P.Hot, c.pos + Vector3.new(0, 0.15, 0), d * 0.4, d * 0.8, 0.7, 0.9, 0.12)
		local crack
		if n == 3 then
			crack = sprite(
				scope,
				"FxTex_CK_CrackWeb",
				P.Hot,
				flat(Data.Stud("PhaseWeb", c.H)),
				CFrame.new(c.pos + Vector3.new(0, 0.05, 0))
			)
			for k = 1, 4 do
				pulse(
					scope,
					"FxTex_CK_Crescent",
					P.Hot,
					c.pos + Vector3.new(0, 0.2, 0),
					d * 0.3,
					d * (0.55 + 0.12 * k),
					0.7,
					0.8,
					0.1 * k,
					k * 1.3
				)
			end
		else
			local L = Data.Stud("PhaseCrack", c.H)
			crack = sprite(
				scope,
				"FxTex_CK_CrackLine",
				P.Hot,
				Vector3.new(L, 0.1, 7),
				CFrame.new(c.pos + Vector3.new(0, 0.05, 0))
			)
		end
		debris(scope, c.pos + Vector3.new(0, 0.5, 0), 6, P.Chip, 1.5, 3.5, 14, 0.9)
		local t0 = 0
		return function(t, u)
			setRim(h, 0, 0.9 * (1 - u))
			local draw = math.clamp((t - t0) / 1.2, 0, 1) -- the crack draws outward over 1.2 s
			if crack then
				local full = crack.Size
				crack.Size = Vector3.new(full.X, full.Y, full.Z)
				fade(crack, draw * math.clamp((hold - t) / 1.0, 0, 1) * 1.0, 0)
			end
		end
	end)
end

-- Spawn (mockup 40): a red target ring on the floor, a faceted translucent light pillar with shards rising, the knight lands in a
-- kneel with a ring burst, five red spikes, rock chips and a crack star. Starts the idle floor ring (mockup 32): a flat dark red
-- target ring 1.25 boss heights wide with four studs, a dark disc inside, red diamonds and two orange sparks drifting up.
local function spawnMoment(e)
	local part = e.part
	local H = if e.size and e.size > 4 then e.size else Data.BossHeight
	local S = H / 17
	local pos = groundAt(part.Position)
	feelCall("Shake", 0.15)
	run("Moment", 2.0, function(scope)
		emit(scope, "Entrance_Pillar", CFrame.new(pos), S * 0.6)
		local d = Data.Stud("EntranceRing", H)
		local ringA = sprite(scope, "FxTex_CK_RuneSeal", P.Hot, flat(d), CFrame.new(pos + Vector3.new(0, 0.1, 0)))
		local star = sprite(scope, "FxTex_CK_CrackWeb", P.Hot, flat(d * 0.5), CFrame.new(pos + Vector3.new(0, 0.05, 0)))
		local pw, ph = Data.Stud("EntrancePillar", H), 3 * H
		local pa = block(
			scope,
			P.Hot,
			Vector3.new(pw, ph, pw * 0.4),
			CFrame.new(pos + Vector3.new(0, ph / 2, 0)),
			Enum.Material.Neon
		)
		local pb = block(
			scope,
			P.Hot,
			Vector3.new(pw * 0.4, ph, pw),
			CFrame.new(pos + Vector3.new(0, ph / 2, 0)),
			Enum.Material.Neon
		)
		local pc = block(
			scope,
			P.Hot,
			Vector3.new(pw * 0.8, ph, pw * 0.8),
			CFrame.new(pos + Vector3.new(0, ph / 2, 0)) * CFrame.Angles(0, math.rad(45), 0),
			Enum.Material.Neon
		)
		local landed = false
		return function(t, _u)
			fade(
				ringA,
				math.clamp(t / 0.3, 0, 1) * (if t < 0.7 then 1 else math.clamp(1 - (t - 0.7) / 1.0, 0.25, 1)),
				0
			)
			fade(star, math.clamp(t / 0.3, 0, 1) * 0.8 * math.clamp(1 - (t - 1.2) / 0.7, 0, 1), 0)
			local pk = math.clamp(t / 0.4, 0, 1) * math.clamp((0.75 - t) / 0.25, 0, 1)
			for _, p in { pa, pb, pc } do
				fade(p, pk * 0.35, 0.05)
			end
			if t >= 0.7 and not landed then
				landed = true
				emit(scope, "Entrance", CFrame.new(pos), S)
				feel("Entrance", CFrame.new(pos), P.DarkArmor)
				local B = Data.Stud("EntranceBurst", H)
				pulse(scope, "FxTex_CK_RuneSeal", P.Hot, pos + Vector3.new(0, 0.2, 0), d, B, 0.6, 1)
				pulse(scope, "FxTex_CK_Burst8", P.White, pos + Vector3.new(0, 0.3, 0), d * 0.3, d * 0.8, 0.3, 1)
				spikes(scope, pos, 5, d * 0.3, 0.25 * H * 0.5, Data.Stud("EntranceSpike", H), P.Armor, 0.9)
				debris(scope, pos + Vector3.new(0, 0.5, 0), 4, P.Chip, 2, 4, 14, 1.0)
			end
		end
	end)
	if idle[e] == nil then
		idle[e] = run("Moment", 600, function(scope)
			local d = Data.Stud("IdleRing", H)
			local disc = mesh(scope, "FxShared_Disc", P.Deep, flat(Data.Stud("IdleDisc", H)), CFrame.new(pos))
			local ringA =
				sprite(scope, "FxTex_CK_RuneSeal", P.Crimson, flat(d), CFrame.new(pos + Vector3.new(0, 0.1, 0)))
			local still = reduced()
			local nextIdle = 0
			return function(t, _u)
				if part.Parent == nil or e.dead then
					scope.stop = true
					return
				end
				local gp = groundAt(part.Position)
				if t >= nextIdle and not still then
					nextIdle = t + 4
					emit(scope, "Idle", CFrame.new(gp), S)
				end
				local k = math.clamp(t / 1.5, 0, 1)
				if disc then
					disc.CFrame = CFrame.new(gp)
					fade(disc, 0.35 * k, 0.1)
				end
				if ringA then
					ringA.CFrame = CFrame.new(gp + Vector3.new(0, 0.1, 0))
					fade(ringA, (if still then 0.45 else 0.4 + 0.08 * math.sin(t * 1.3)) * k, 0)
				end
			end
		end)
		if idle[e] then
			table.insert(idle[e].extra, function()
				idle[e] = nil
			end)
		end
	end
end

-- Death (mockup 37): a red 12-point burst and gold-yellow slivers, the only gold dashed ring, 18 red faceted shards, rocks, a crack
-- star; the greatsword stays planted (gold, grip up) with petals rising. The model fade is EnemyView / EnemyFx as for every enemy.
local function deathMoment(e)
	local part = e.part
	local H = if e.size and e.size > 4 then e.size else Data.BossHeight
	local S = H / 17
	local pos = groundAt(part.Position)
	local facing_ = laneDirection(pos, e.seat, e.playerCount)
	if idle[e] then
		idle[e].stop = true
	end
	feel("Death", CFrame.new(pos), P.Hot)
	run("Moment", 3.4, function(scope)
		local chest = pos + Vector3.new(0, H * 0.55, 0)
		emit(scope, "Death", CFrame.new(chest), S)
		local B = Data.Stud("DeathRing", H)
		pulse(scope, "FxTex_CK_Burst12", P.Hot, chest, B * 0.5, B * 0.9, 0.5, 1)
		pulse(scope, "FxTex_CK_Burst8", P.Gold2, chest, B * 0.3, B * 0.7, 0.4, 0.9, 0, math.pi / 8)
		local ringG = sprite(scope, "FxTex_CK_DashRing", P.Gold2, flat(B), CFrame.new(pos + Vector3.new(0, 0.15, 0)))
		local crack =
			sprite(scope, "FxTex_CK_CrackWeb", P.Hot, flat(B * 0.7), CFrame.new(pos + Vector3.new(0, 0.05, 0)))
		debris(scope, chest, 18, P.Crimson, 2.5, 8, 18, 1.6, nil, "Fx_Diamond")
		debris(scope, pos + Vector3.new(0, 0.5, 0), 6, P.Chip, 2, 5, 14, 1.4)
		local sw = buildSword(scope, pos + facing_ * (0.12 * H), facing_, Data.ObjectSpec.ParrySword.Height)
		for _, w in sw.list do
			w.part.Transparency = 1
		end
		emit(scope, "Death_Petals", CFrame.new(pos + facing_ * (0.12 * H) + Vector3.new(0, 4, 0)), 1)
		return function(t, _u)
			fade(ringG, math.clamp(1 - t / 1.6, 0, 1) * math.clamp(t / 0.1, 0, 1), 0)
			fade(crack, math.clamp(t / 0.4, 0, 1) * math.clamp((3.0 - t) / 0.6, 0, 1), 0)
			local a = math.clamp((t - 0.5) / 0.3, 0, 1) * math.clamp((3.0 - t) / 0.4, 0, 1)
			for _, w in sw.list do
				w.part.Transparency = 1 - a
			end
		end
	end)
end

function CK.Moment(kind: string, e)
	if e == nil or e.part == nil then
		return
	end
	local ok, err = pcall(function()
		if kind == "Spawn" then
			spawnMoment(e)
		elseif kind == "Death" then
			deathMoment(e)
		end
	end)
	if not ok then
		warn("[CrimsonKnightFx] moment failed: " .. tostring(err))
	end
end

-- Hook set -----------------------------------------------------------------------------------------------------------------------------

CK.Abilities.BladeRush = { Windup = BR.Windup, Cast = BR.Cast, Impact = BR.Impact }
CK.Abilities.ShadowRanks = { Windup = SR.Windup, Cast = SR.Cast, Impact = SR.Impact }
CK.Abilities.ParryStance = { Windup = PS.Windup, Cast = PS.Cast, Impact = PS.Impact }
CK.Abilities.VowMark = { Windup = VM.Windup, Cast = VM.Cast, Impact = VM.Impact }
CK.Abilities.CrimsonFury = { Windup = CF.Windup, Cast = CF.Cast, Impact = CF.Impact }

-- BossFx.Call entry: true when `info.Ability` belongs to this boss (it then owns the hook; the Generic placeholder is skipped).
function CK.Hook(hook: string, model, rig, info): boolean
	local def = CK.Abilities[info.Ability]
	if def == nil then
		return false
	end
	local fn = def[hook]
	if fn == nil then
		return true
	end
	if info.Info and info.Info.Cancelled then
		return true
	end
	local ok, err = pcall(function()
		if hook == "Windup" then
			local n = Data.PhaseOpeners[info.Ability]
			if n then
				phaseMoment(ctxOf(model, rig, info), n)
			end
		end
		fn(model, rig, info)
	end)
	if not ok then
		warn("[CrimsonKnightFx] " .. info.Ability .. "." .. hook .. " failed: " .. tostring(err))
	end
	return true
end

-- Match end / arena rebuild: nothing may stay behind.
function CK.Clear()
	for scope in table.clone(active) do
		if scope.handle then
			scope.handle.cancel()
		end
		close(scope)
	end
	table.clear(guards)
	table.clear(objects)
	table.clear(seals)
	table.clear(seenPhase)
	table.clear(idle)
	clearGhosts()
	lastParry = -1000
	if wash then
		wash:Destroy()
		wash = nil
	end
	if folderRef then
		folderRef:Destroy()
		folderRef = nil
	end
end

function CK.Stats()
	local n = 0
	for _ in active do
		n += 1
	end
	local g = 0
	for _ in guards do
		g += 1
	end
	return { scopes = n, guards = g, ghosts = #ghostPool }
end

return CK
