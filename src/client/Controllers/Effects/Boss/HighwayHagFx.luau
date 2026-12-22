-- Highway Hag (W3B1): dash, hair snare, ember toll, tunnel howl, and her entrance / phase / stagger / death effects.
-- Storyboards: Assets/Models/Enemies/_v2/W3B1_HighwayHag/vfx_concepts. Targets, times and object lifetimes come from the server.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Settings = require(Effects.Parent.Settings.SettingsLogic)
local Clips = require(Effects.Parent.BossClipLogic)
local Fx = require(Effects.FxLib)
local Core = require(Effects.FxCore)
local Layers = require(Effects.EmitterLayers)
local Counter = require(Effects.HitCounter)
local Data = require(Effects.BossFxData)

local Hag = {}

local up = Vector3.yAxis
local tau = math.pi * 2
local FLAT = CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi, 0) -- a CFrame that looks at something -> its up vector does
local DIE_TOP = Layout.PadTop + 4 - Layout.Y -- a die's top above Layout.CellPosition
local DIE_MIDDLE = DIE_TOP - 2
local FOREVER = 600
local white = Color3.new(1, 1, 1)
local orange = Color3.fromHex("FF8129")
local gold = Color3.fromHex("FFC04A")
local pale = Color3.fromHex("FFDC8A")
local hair = Color3.fromHex("F4E8E4")
local crimson = Color3.fromHex("C4213F")
local deep = Color3.fromHex("12232E")
local stone = Color3.fromHex("6E6480")
local rock = Color3.fromHex("3A3148")

local running = {} -- [handle] = true: every scene and emitter still alive
local charges, objects, binds, auras = {}, {}, {}, {}
local epoch = 0
local arena -- of the running match: state records carry only the seat

local function still()
	return Settings.get("reducedMotion") == true
end

local function low()
	return Fx.Tier(still()) == "Low"
end

local function floor(p)
	return Vector3.new(p.X, Layout.Y + 0.24, p.Z)
end

local function snap(t)
	return 1 - (1 - math.clamp(t, 0, 1)) ^ 3
end

local function after(seconds, fn)
	local mine = epoch
	task.delay(seconds, function()
		if mine == epoch then
			fn()
		end
	end)
end

-- Emitters ------------------------------------------------------------------------------------------------------------

local function layer(texture, spec)
	spec.texture = "FxTex_" .. texture
	spec.lightEmission = spec.lightEmission or 0.55
	return spec
end

local function play(spec, pos, anchor)
	if Core.switchedOff("FxNoBoss") then
		return nil
	end
	local h = Layers.Play(spec, CFrame.new(pos), still(), 1, anchor, "Boss", nil, Clock.Mult())
	if h then
		for old in running do
			if old.isDone() then
				running[old] = nil
			end
		end
		running[h] = true
	end
	return h
end

local function embers(count, speed, size)
	return layer("Chip", {
		burst = count,
		color = { { 0, pale }, { 0.5, orange }, { 1, crimson } },
		lifetime = { 0.45, 0.95 },
		speed = { speed * 0.45, speed },
		spread = 70,
		drag = 2.2,
		accel = Vector3.new(0, 5, 0),
		size = { { 0, size * 0.5 }, { 0.2, size }, { 1, 0 } },
		transparency = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
		rotation = { -12, 12 },
		spark = true,
	})
end

local function dust(size, count)
	return layer("CurlSmoke2", {
		burst = count,
		color = rock,
		lightEmission = 0,
		lifetime = { 0.6, 1.1 },
		speed = { size * 0.8, size * 1.8 },
		spread = 85,
		drag = 4,
		size = { { 0, size * 0.4 }, { 1, size } },
		transparency = { { 0, 1 }, { 0.15, 0.55 }, { 1, 1 } },
		rotation = { 0, 360 },
		rotSpeed = { -40, 40 },
		low = "skip",
	})
end

-- One painted tongue of fire standing on the ground.
local function tongue(texture, height, at, life, lean)
	return layer(texture, {
		burst = 1,
		at = at,
		flash = true,
		lifetime = life,
		speed = 1.5,
		spread = 0,
		orientation = "FacingCameraWorldUp",
		attOffset = { 0, height * 0.38, 0 },
		rotation = { -lean, lean },
		size = { { 0, height * 0.35 }, { 0.22, height }, { 1, height * 0.72 } },
		transparency = { { 0, 0.4 }, { 0.12, 0 }, { 0.6, 0.15 }, { 1, 1 } },
	})
end

local function pillar(pos, height)
	play({
		tongue("S01_PaintTall", height, 0, 0.62, 0),
		tongue("S01_PaintTongueA", height * 0.78, 0.06, 0.6, 8),
		tongue("S01_PaintTongueB", height * 0.7, 0.14, 0.56, 8),
		tongue("S01_PaintRoll", height * 0.55, 0, 0.5, 0),
		embers(14, height * 1.9, 1),
		layer("SoftGlow", {
			burst = 1,
			flash = true,
			color = orange,
			lifetime = 0.45,
			size = { { 0, height * 0.5 }, { 0.3, height * 1.3 }, { 1, height } },
			transparency = { { 0, 0.45 }, { 1, 1 } },
		}),
	}, pos)
end

-- Fire that burns on a moving part until its handle is cancelled.
local function burn(size, rate)
	return {
		layer("S01_PaintTongueB", {
			rate = rate,
			window = { 0, FOREVER },
			lifetime = { 0.26, 0.46 },
			speed = { size * 0.6, size * 1.5 },
			spread = 12,
			rotation = { -16, 16 },
			size = { { 0, size * 0.5 }, { 0.3, size }, { 1, size * 0.25 } },
			transparency = { { 0, 0.5 }, { 0.2, 0.08 }, { 1, 1 } },
		}),
		layer("Chip", {
			rate = rate * 0.4,
			window = { 0, FOREVER },
			color = { { 0, pale }, { 1, orange } },
			lifetime = { 0.5, 0.9 },
			speed = { size * 0.8, size * 2 },
			spread = 40,
			size = { { 0, size * 0.16 }, { 1, 0 } },
			spark = true,
			low = "skip",
		}),
	}
end

-- Scenes --------------------------------------------------------------------------------------------------------------
-- A scene owns pooled meshes, flat sprites, ribbons and emitters, steps on the match clock and gives everything back when it ends.
-- finish(fade) makes `scene.out` run 1 -> 0 over `fade` seconds and then ends it.

local Scene = {}
Scene.__index = Scene

local function container()
	local f = workspace:FindFirstChild("HighwayHagFx")
	if not f then
		f = Instance.new("Folder")
		f.Name = "HighwayHagFx"
		f.Parent = workspace
	end
	return f
end

local function hidden()
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency, p.Size = 1, Vector3.one * 0.1
	p.Parent = container()
	return p
end

local function strip(texture, color)
	local host = hidden()
	local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	a.Parent, b.Parent = host, host
	beam.Attachment0, beam.Attachment1 = a, b
	beam.Texture = if texture then Core.EMITTER_TEXTURES["FxTex_" .. texture] else ""
	beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	beam.Color = ColorSequence.new(color)
	beam.LightEmission, beam.LightInfluence = 0.6, 0
	beam.Transparency = NumberSequence.new(1)
	beam.Parent = host
	return host, a, b, beam
end

function Scene:mesh(key, color, size, matte)
	local part = Fx.Part(key, {
		Parent = container(),
		Color = color,
		Material = if matte then Enum.Material.SmoothPlastic else Enum.Material.Neon,
		CFrame = CFrame.new(0, -500, 0),
	})
	if part then
		part.Size *= size
		table.insert(self.parts, part)
	end
	return part
end

-- A sprite lying in the XZ plane of a CFrame (up vector = normal, the picture's top = its look vector): put(cf, width, visibility).
function Scene:sprite(texture, color)
	local host, a, b, beam = strip(texture, color)
	beam.FaceCamera, beam.Segments = false, 1
	local along = CFrame.Angles(0, -math.pi / 2, 0)
	table.insert(self.hosts, host)
	return function(cf, width, shown)
		host.CFrame = cf
		a.CFrame, b.CFrame = CFrame.new(0, 0, -width / 2) * along, CFrame.new(0, 0, width / 2) * along
		beam.Width0, beam.Width1 = width, width
		beam.Transparency = NumberSequence.new(1 - math.clamp(shown, 0, 1) * self.out)
	end
end

-- A camera-facing band between two points that bends by `lift` studs: put(from, to, lift, width at from, width at to, visibility).
function Scene:ribbon(texture, color)
	local host, a, b, beam = strip(texture, color)
	beam.FaceCamera, beam.Segments = true, if low() then 8 else 16
	table.insert(self.hosts, host)
	return function(from, to, lift, w0, w1, shown)
		local across = to - from
		local right = if across.Magnitude > 0.05 then across.Unit else Vector3.xAxis
		host.CFrame = CFrame.new(from)
		a.WorldCFrame = CFrame.fromMatrix(from, (right + up * lift).Unit, up)
		b.WorldCFrame = CFrame.fromMatrix(to, (right - up * lift).Unit, up)
		beam.CurveSize0, beam.CurveSize1 = across.Magnitude * 0.4, across.Magnitude * 0.4
		beam.Width0, beam.Width1 = w0, w1
		beam.Transparency = NumberSequence.new(1 - math.clamp(shown, 0, 1) * self.out)
	end
end

function Scene:emit(spec, pos, anchor)
	local h = play(spec, pos, anchor)
	if h then
		table.insert(self.emitters, h)
	end
end

function Scene:finish(fade)
	if not self.fade then
		self.fade, self.fadeAt = fade, self.t
		for _, h in self.emitters do
			h.cancel()
		end
	end
end

function Scene:release()
	for _, part in self.parts do
		Fx.Release(part)
	end
	for _, h in self.emitters do
		h.cancel()
	end
	for _, host in self.hosts do
		host:Destroy()
	end
end

-- build(scene) returns step(t, u). `real` scenes follow the boss clips (real seconds), the others the match clock.
local function scene(duration, build, real)
	if Core.switchedOff("FxNoBoss") then
		return nil
	end
	local s = setmetatable({ parts = {}, hosts = {}, emitters = {}, t = 0, out = 1 }, Scene)
	local step = build(s)
	s.handle = Fx.Run(function(dt)
		s.t += if real then dt else dt * Clock.Mult()
		if s.fade then
			s.out = 1 - math.clamp((s.t - s.fadeAt) / s.fade, 0, 1)
		end
		step(s.t, math.min(s.t / duration, 1))
		return s.out <= 0 or s.t >= duration
	end, function()
		running[s.handle or s] = nil
		s:release()
	end)
	if s.handle == nil then
		s:release()
		return nil
	end
	running[s.handle] = true
	return s
end

local function appear(part, amount)
	part.Transparency = 1 - math.clamp(amount, 0, 1)
end

-- A flat ring that runs out from a point.
local function wave(pos, texture, color, width, seconds, delay)
	scene(seconds + (delay or 0), function(s)
		local ring = s:sprite(texture, color)
		return function(t)
			local u = math.clamp((t - (delay or 0)) / seconds, 0, 1)
			ring(
				CFrame.new(pos),
				if still() then width * 0.7 else width * (0.12 + 0.88 * snap(u)),
				if u > 0 then 1 - u ^ 2 else 0
			)
		end
	end)
end

-- Broken ground: a glowing crack and stones that are thrown up and fall.
local function crater(pos, width, stones, color, hold)
	scene(hold or 1.1, function(s)
		local crack = s:sprite("W2GroundCrack", color)
		local flung = {}
		for i = 1, if still() then 0 elseif low() then stones // 2 else stones do
			local part = s:mesh(
				if i % 2 == 0 then "FxShared_RockChipA" else "FxShared_RockChipB",
				rock,
				0.9 + (i % 3) * 0.45,
				true
			)
			if part then
				table.insert(flung, { part, i * 2.4, 5 + (i * 3) % 5, 13 + (i * 5) % 7 })
			end
		end
		return function(t, u)
			crack(CFrame.new(pos + up * 0.05), width * snap(t / 0.16), 1 - u ^ 3)
			for _, f in flung do
				local a, out, rise = f[2], f[3], f[4]
				local y = rise * t - 24 * t * t
				f[1].CFrame = CFrame.new(
					pos + Vector3.new(math.cos(a) * out * t * 1.7, math.max(y, 0.1), math.sin(a) * out * t * 1.7)
				) * CFrame.Angles(t * a, t * 5, 0)
				appear(f[1], 2.6 * (1 - u))
			end
		end
	end)
end

local function headOf(rig, pos)
	return RigJoint.Position(rig, "Head") or pos + up * 7
end

local function facing()
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame else CFrame.new(0, 30, 30)
end

-- 1. Highway Dash -----------------------------------------------------------------------------------------------------

local function dashWindup(info, model, rig, duration)
	local pos = floor(info.Position)
	local ahead = model:GetPivot().LookVector
	return scene(duration, function(s)
		local arrows, cracks = {}, {}
		for i = 1, 4 do
			arrows[i] = s:sprite("KA_Chevron", if i % 2 == 0 then gold else orange)
		end
		for i, hand in { "Hand_L", "Hand_R" } do
			cracks[i] = { s:sprite("MO_CrackWeb", orange), hand }
			local at = RigJoint.Position(rig, hand)
			if at then
				local sparks = embers(4, 9, 0.9)
				sparks.rate, sparks.window, sparks.spread = 14, { 0, duration }, 26
				s:emit({ sparks }, floor(at))
			end
		end
		return function(t, u)
			for i, arrow in arrows do
				local beat = if still() then 0.75 else 0.35 + 0.65 * math.max(0, math.cos((t * 2.6 - i * 0.22) * tau))
				local at = pos + ahead * (5.5 + 3.4 * i)
				arrow(CFrame.lookAt(at, at + ahead), 5, beat * math.clamp(t * 6 - i * 0.5, 0, 1))
			end
			for _, c in cracks do
				local at = RigJoint.Position(rig, c[2])
				if at then
					c[1](CFrame.new(floor(at)), 1.5 + 5 * u, u * 1.4)
				end
			end
		end
	end)
end

local function dashCast(info)
	local data = info.Info or {}
	if not (data.From and data.Distance) then
		return
	end
	local function road(k)
		return floor(Layout.PositionAt(data.From + (data.Distance - data.From) * k, info.Seat, info.Arena))
	end
	local from, to = road(0), road(1)
	crater(from, 12, 8, orange)
	wave(from, "M02_CoronaRing2", white, 13, 0.55)
	play({ dust(6, 6), tongue("S01_PaintRoll", 7, 0, 0.45, 0), embers(16, 22, 1.2) }, from)
	-- the burning wake follows the road, corners included
	local steps = if low() then 5 else 9
	scene(1.15, function(s)
		local wake = {}
		for i = 1, steps do
			wake[i] = {
				road((i - 1) / steps),
				road(i / steps),
				s:ribbon(nil, orange),
				s:ribbon(nil, pale),
			}
		end
		return function(t)
			for i, w in wake do
				local age = t - 0.02 * i
				local shown = if age < 0 then 0 else 1 - math.clamp((age - 0.15) / 0.75, 0, 1)
				w[3](w[1] + up * 1.6, w[2] + up * 1.6, 0, 4 * shown, 4 * shown, shown * 0.5)
				w[4](w[1] + up * 0.5, w[2] + up * 0.5, 0, 0.7 * shown, 0.7 * shown, shown)
			end
		end
	end)
	for i = 1, 3 do
		play({
			tongue("S01_PaintLick", 5, 0.05 * i, 0.5, 6),
			layer("Wisp1", {
				burst = 2,
				at = 0.04 * i,
				color = crimson,
				lifetime = { 0.5, 0.8 },
				speed = 2,
				size = { { 0, 4 }, { 1, 7 } },
				transparency = { { 0, 0.35 }, { 1, 1 } },
				low = "skip",
			}),
		}, road(i / 4) + up)
	end
	wave(to, "Shockwave", orange, 13, 0.5, 0.12)
	play({ tongue("S01_PaintFireball", 7, 0.1, 0.42, 20), embers(14, 20, 1.1), dust(5, 5) }, to)
end

-- 2. Hair Snare -------------------------------------------------------------------------------------------------------

local function hairWindup(info, rig, duration)
	local pos = floor(info.Position)
	return scene(duration, function(s)
		local locks = {}
		for i = 1, if low() then 4 else 7 do
			locks[i] = { s:ribbon(nil, if i % 3 == 0 then gold else hair), i }
		end
		local gust = s:sprite("GravitySpoke", pale)
		local motes = embers(3, 8, 0.8)
		motes.rate, motes.window = 12, { 0, duration }
		s:emit({ motes }, headOf(rig, pos))
		return function(t, u)
			local head = headOf(rig, pos)
			for _, l in locks do
				local a = tau * l[2] / #locks + (if still() then 0 else math.sin(t * 7 + l[2] * 2) * 0.5)
				local reach = 3 + 6 * snap(u)
				local tip = head
					+ Vector3.new(math.cos(a) * reach, 1.5 + math.sin(t * 9 + l[2]) * 1.4 + 3 * u, math.sin(a) * reach)
				l[1](head, tip, 1.1, 1.3, 0.06, u * 3)
			end
			gust(
				CFrame.new(pos) * CFrame.Angles(0, if still() then 0 else -t * 6, 0),
				15 - 5 * u,
				0.55 * math.min(u * 4, 1)
			)
		end
	end)
end

-- The lash itself, then the crown of hair spikes that closes round the die.
local function lash(from, target, index)
	local HIT = 0.16
	scene(0.85, function(s)
		local thick, edge = s:ribbon(nil, hair), s:ribbon(nil, gold)
		local spikes = {}
		for i = 1, if low() then 5 else 9 do
			local spike = s:mesh("FxShared_Spike", hair, 1, true)
			if spike then
				spike.Size = Vector3.new(0.95, 3.6 + (i % 3) * 0.9, 0.5)
				table.insert(spikes, { spike, tau * i / 9 })
			end
		end
		return function(t)
			local reach = snap(t / HIT)
			local fade = 1 - math.clamp((t - 0.42) / 0.3, 0, 1)
			local tip = from:Lerp(target + up * DIE_MIDDLE, reach)
			thick(from, tip, 0.75, 2.3 * fade, 0.9 * fade, fade)
			edge(from + up * 0.4, tip + up * 0.2, 0.8, 0.5 * fade, 0.2 * fade, fade)
			local open = snap((t - HIT) / 0.14)
			for _, sp in spikes do
				local lean = 0.5 - 0.32 * math.clamp((t - 0.45) / 0.3, 0, 1)
				sp[1].CFrame = CFrame.new(target)
					* CFrame.Angles(0, sp[2] + index, 0)
					* CFrame.new(0, 0.2, -2.7)
					* CFrame.Angles(-lean, 0, 0)
					* CFrame.new(0, sp[1].Size.Y * (open - 0.5), 0)
				appear(sp[1], if t < HIT then 0 else fade * 2)
			end
		end
	end)
	after(HIT / Clock.Mult(), function()
		play({
			tongue("S01_PaintBed", 5.5, 0, 0.5, 0),
			embers(9, 13, 0.9),
			layer("PipFeathers", {
				burst = 4,
				color = hair,
				lightEmission = 0.1,
				lifetime = { 0.5, 0.8 },
				speed = { 6, 12 },
				spread = 50,
				drag = 3,
				rotation = { 0, 360 },
				rotSpeed = { -160, 160 },
				size = { { 0, 1.8 }, { 1, 0.6 } },
				spark = true,
				low = "skip",
			}),
		}, target)
	end)
end

local function bind(id, s)
	if id and s then
		binds[id] = binds[id] or {}
		table.insert(binds[id], s)
	end
end

local function unbind(id, fade)
	for _, s in binds[id] or {} do
		s:finish(fade)
	end
	binds[id] = nil
end

-- Hair wound round a slowed die, tied to the knot by a strand, until the knot goes or the slow runs out.
local function wrap(target, seconds, id)
	bind(
		id,
		scene(seconds, function(s)
			local coil = s:mesh("HagWrap", hair, 0.8, true)
			local strand = s:ribbon(nil, hair)
			local base = if coil then coil.Size else Vector3.one
			return function(t)
				local on = snap((t - 0.2) / 0.25)
				local breathe = if still() then 0 else 0.02 * math.sin(t * 5)
				if coil then
					coil.Size = base * (1.35 - 0.35 * on + breathe)
					coil.CFrame = CFrame.new(target + up * DIE_MIDDLE) * CFrame.Angles(0, (1 - on) * 3, 0)
					appear(coil, on * s.out)
				end
				local knot = objects[id]
				if knot and (knot.center - target).Magnitude > 7 then
					strand(knot.center, target + up * DIE_TOP, -0.12, 0.9, 0.45, on)
				end
			end
		end)
	)
end

-- 3. Ember Toll -------------------------------------------------------------------------------------------------------

local function tollWindup(info, rig, duration)
	local pos = floor(info.Position)
	return scene(duration, function(s)
		local gem, heart = s:mesh("Fx_Diamond", orange, 1), s:mesh("Fx_Diamond", pale, 1)
		local halo, sigil = s:sprite("OrbitDiamonds", gold), s:sprite("DiamondSigil", orange)
		local host = hidden()
		table.insert(s.hosts, host)
		s:emit(burn(4.2, 12), pos, host)
		return function(t, u)
			local l, r = RigJoint.Position(rig, "Hand_L"), RigJoint.Position(rig, "Hand_R")
			local top = (if l and r then l:Lerp(r, 0.5) else pos + up * 7) + up * 2.2
			local grow = snap((u - 0.25) / 0.6)
			local spin = if still() then 0 else t * 4
			host.CFrame = CFrame.new(top)
			for i, g in { gem, heart } do
				local k = (if i == 1 then 1 else 0.62) * math.max(grow, 0.01)
				g.Size = Vector3.new(2.7, 5.4, 2.7) * k
				g.CFrame = CFrame.new(top) * CFrame.Angles(0, spin, 0)
				appear(g, if i == 1 then 0.55 else 1)
			end
			halo(CFrame.new(top) * CFrame.Angles(0.25, spin * 0.5, 0), 9 * grow, grow)
			sigil(CFrame.new(pos) * CFrame.Angles(0, -spin * 0.3, 0), 13 * snap(u * 2), 0.75 * u)
		end
	end)
end

-- A square brand burns under a marked die until the toll is paid, or the lantern breaks.
local function brand(target, seconds, id, cell)
	local burning = scene(seconds, function(s)
		local mark, rim = s:sprite("DiamondSigil", orange), s:sprite("RingThin", gold)
		local cord = s:ribbon(nil, orange)
		local thread = s:ribbon(nil, pale)
		s:emit(burn(1.9, 7), target + up * 0.4)
		return function(t)
			local on = snap(t / 0.2)
			local near = math.clamp(t / seconds, 0, 1)
			local beat = if still() then 1 else 0.75 + 0.25 * math.cos(t * (5 + 9 * near))
			mark(CFrame.new(target + up * 0.12) * CFrame.Angles(0, math.pi / 4, 0), 5.4 * on, beat)
			rim(CFrame.new(target + up * 0.1), 8.4 - 2.8 * near, 0.7)
			local lantern = objects[id]
			if lantern then
				local tip = target + up * DIE_TOP
				cord(lantern.center, tip, 0.28, 1.3 + 0.35 * beat, 0.8, on * 0.5)
				thread(lantern.center, tip, 0.28, 0.3, 0.2, on)
			end
		end
	end)
	if burning then
		burning.cell = cell
	end
	bind(id, burning)
end

local function tollCast(info, rig)
	local pos = floor(info.Position)
	local data = info.Info or {}
	local from = pos + up * 9
	crater(pos, 14, 8, orange)
	wave(pos, "M02_CoronaRing2", white, 19, 0.5)
	wave(pos, "Shockwave", orange, 24, 0.55, 0.06)
	for _, name in { "Hand_L", "Hand_R" } do
		local hand = RigJoint.Position(rig, name)
		if hand then
			play({
				tongue("S01_PaintRoll", 8, 0, 0.5, 0),
				tongue("S01_PaintTongueA", 7, 0.05, 0.5, 12),
				embers(9, 20, 1.2),
			}, floor(hand))
		end
	end
	for i, cell in data.Cells or {} do
		local target = Layout.CellPosition(cell, info.Seat, info.Arena)
		local FLY = 0.36
		scene(FLY, function(s)
			local comet, core = s:mesh("Fx_Diamond", orange, 1), s:mesh("Fx_Diamond", pale, 1)
			local tail = s:ribbon("S01_FlameTongue", orange)
			local host = hidden()
			table.insert(s.hosts, host)
			s:emit(burn(3.4, 34), from, host)
			local side = (target - from):Cross(up).Unit * (if i % 2 == 0 then 4 else -4)
			local function path(u)
				return from:Lerp(target + up * DIE_TOP, u) + (up * 5 + side) * (4 * u * (1 - u))
			end
			return function(_, u)
				local p, back = path(u), path(math.max(0, u - 0.4))
				host.CFrame = CFrame.new(p)
				local aim = CFrame.lookAt(p, path(math.min(1, u + 0.02)) + up * 0.001) * FLAT
				for k, g in { comet, core } do
					g.Size = Vector3.new(2, 4.4, 2) * (if k == 1 then 1 else 0.6)
					g.CFrame = aim
					appear(g, if k == 1 then 0.6 else 1)
				end
				tail(back, p, 0.2, 0.1, 2.6, 0.9)
			end
		end)
		after(FLY / Clock.Mult(), function()
			pillar(target, 9)
			wave(target + up * 0.1, "RingThick", gold, 9, 0.4)
			brand(target, (data.Delay or 7) + 0.8, data.ObjectId, cell)
		end)
	end
end

-- 4. Tunnel Howl ------------------------------------------------------------------------------------------------------

local function tunnel(info, rig, duration)
	local pos = floor(info.Position)
	local eye = facing().Position
	local toward = Vector3.new(eye.X - pos.X, 0, eye.Z - pos.Z)
	toward = if toward.Magnitude > 0.1 then toward.Unit else Vector3.zAxis
	local middle = pos - toward * 5.5 + up * 7
	local disc = CFrame.lookAt(middle, middle + toward + up * 0.35) * FLAT
	return scene(duration + 2, function(s)
		local hole = s:mesh("FxShared_Disc", deep, 1, true)
		local swirls = {
			{ s:sprite("SoulSpiral", crimson), 1.02, -1.7, 0.35, 0.95 },
			{ s:sprite("Spiral", orange), 0.95, -2.9, 0.55, 0.9 },
			{ s:sprite("Spiral", Color3.fromHex("2FB8B0")), 0.6, -4.4, 0.7, 0.55 },
			{ s:sprite("RingThick", orange), 1.24, 0, 0.75, 1 },
			{ s:sprite("OrbitDiamonds", gold), 1.4, 0.5, 0.9, 1 },
		}
		local studs, tags = {}, {}
		for i = 1, if low() then 6 else 10 do
			studs[i] = s:mesh("Fx_Diamond", if i % 2 == 0 then pale else gold, 1)
		end
		for i = 1, if low() then 2 else 5 do
			tags[i] = s:sprite("SealTag", pale)
		end
		local ground = s:sprite("Spiral", gold)
		s:emit({
			layer("ThinStreak", {
				rate = 30,
				window = { 0.45, duration },
				color = pale,
				lifetime = { 0.35, 0.55 },
				speed = { 18, 26 },
				shape = "Sphere",
				shapeStyle = "Surface",
				shapeInOut = "Inward",
				shapeRadius = 12,
				orientation = "VelocityParallel",
				size = { { 0, 0.5 }, { 0.4, 3 }, { 1, 0.3 } },
				spark = true,
			}),
			layer("CurlSmoke1", {
				rate = 9,
				window = { 0.45, duration },
				color = crimson,
				lightEmission = 0.1,
				lifetime = { 0.6, 0.9 },
				speed = { 9, 14 },
				shape = "Sphere",
				shapeStyle = "Surface",
				shapeInOut = "Inward",
				shapeRadius = 11,
				rotation = { 0, 360 },
				size = { { 0, 5 }, { 1, 0.6 } },
				transparency = { { 0, 1 }, { 0.4, 0.5 }, { 1, 1 } },
				low = "skip",
			}),
		}, middle)
		local safety = duration + 1
		return function(t)
			if t > safety then
				s:finish(0.4) -- the cast record was lost
			end
			local open = snap((t - 0.35) / 0.6)
			local width = 13 * open * (0.15 + 0.85 * s.out) * (if still() then 1 else 1 + 0.025 * math.sin(t * 8))
			local turn = if still() then 0 else t
			hole.Size = Vector3.new(width * 1.08, 0.25, width * 1.08)
			hole.CFrame = disc
			appear(hole, if open > 0 then s.out else 0)
			for _, w in swirls do
				w[1](disc * CFrame.new(0, w[4], 0) * CFrame.Angles(0, turn * w[3], 0), width * w[2], open * w[5])
			end
			for i, stud in studs do
				local a = tau * i / #studs + turn * 0.5
				stud.Size = Vector3.new(1.1, 2.1, 0.8) * math.max(open * s.out, 0.01)
				stud.CFrame = disc
					* CFrame.Angles(0, a, 0)
					* CFrame.new(0, 1, -width * 0.6)
					* CFrame.Angles(-math.pi / 2, 0, 0)
			end
			for i, tag in tags do
				local a = tau * i / #tags - turn * 0.9
				tag(disc * CFrame.Angles(0, a, 0) * CFrame.new(0, 1.3, -width * 0.8), 2.4, open)
			end
			ground(CFrame.new(pos + toward * 7) * CFrame.Angles(0, -turn * 3, 0), 9 * snap(t / 0.4), 1.2 - t)
			local head = RigJoint.Position(rig, "Head")
			if head and t < duration and not s.breath and t > duration - 0.4 then
				s.breath = true
				play({
					layer("SoftGlow", {
						burst = 1,
						flash = true,
						color = gold,
						lifetime = 0.45,
						size = { { 0, 9 }, { 1, 1.5 } },
						transparency = { { 0, 1 }, { 1, 0.1 } },
					}),
				}, head)
			end
		end
	end)
end

-- Three rolling rings of sound with spiral crests, orange, gold and crimson.
local function howl(pos, mouth)
	for i, color in { orange, gold, crimson } do
		local delay = (i - 1) * 0.14
		scene(0.95 + delay, function(s)
			local ring, glow = s:sprite("RingThick", color), s:sprite("Shockwave", color)
			local crests = {}
			for k = 1, if low() then 2 else 5 do
				crests[k] = s:sprite("Spiral", if i == 2 then white else gold)
			end
			return function(t)
				local u = math.clamp((t - delay) / 0.95, 0, 1)
				local width = 52 * (if still() then 0.6 else 0.08 + 0.92 * snap(u))
				local shown = if u > 0 then (1 - u) * 1.6 else 0
				ring(CFrame.new(pos + up * (0.2 + 0.25 * i)), width, shown)
				glow(CFrame.new(pos + up * 0.15), width * 1.12, shown * 0.5)
				for k, crest in crests do
					local a = tau * k / #crests + i * 0.6 + (if still() then 0 else t * 0.8)
					local r = width * 0.43
					crest(
						CFrame.new(pos + Vector3.new(math.cos(a) * r, 0.5 + 0.3 * i, math.sin(a) * r))
							* CFrame.Angles(0, -t * 9, 0),
						2.5 + 4 * u,
						shown
					)
				end
			end
		end)
	end
	play({
		layer("S01_Starburst2", {
			burst = 1,
			flash = true,
			lifetime = 0.35,
			size = { { 0, 3 }, { 0.4, 10 }, { 1, 12 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
		}),
		embers(18, 34, 1.2),
		dust(8, 6),
	}, mouth)
end

local function hush(target, seconds)
	scene(seconds, function(s)
		local mark, rays, pad = s:sprite("Spiral", gold), s:sprite("RayFan", pale), s:sprite("RingThin", gold)
		return function(t, u)
			local on = snap(t / 0.2) * math.min((1 - u) * seconds * 4, 1)
			local at = target + up * (DIE_TOP + 1.7)
			local view = CFrame.lookAt(at, facing().Position) * FLAT
			mark(view * CFrame.Angles(0, if still() then 0 else -t * 2.5, 0), 3.6 * on, 1)
			rays(view * CFrame.new(0, -0.1, 0), 5 * on, 0.45)
			pad(CFrame.new(target + up * 0.1), 5.6 * on, 0.8)
		end
	end)
end

local function howlCast(info, rig)
	local pos = floor(info.Position)
	local data = info.Info or {}
	howl(pos, headOf(rig, pos))
	crater(pos, 13, 6, gold)
	for _, cell in data.Cells or {} do
		hush(Layout.CellPosition(cell, info.Seat, info.Arena), data.Seconds or 5)
	end
	for _, side in { -1, 1 } do -- the two runners step out of small spirals
		local at = pos + facing().RightVector * side * 5
		scene(1.1, function(s)
			local gate = s:sprite("SoulSpiral", crimson)
			return function(t, u)
				gate(CFrame.new(floor(at)) * CFrame.Angles(0, -t * 7, 0), 6 * snap(t / 0.2) * (1 - u ^ 4), 1)
			end
		end)
		play({ dust(4, 4), embers(5, 9, 0.8) }, floor(at))
	end
end

-- Hooks ---------------------------------------------------------------------------------------------------------------

function Hag.Ability(id, hook, model, rig, info)
	arena = info.Arena
	if hook == "Windup" then
		local old = charges[info.Id]
		if old then
			old:finish(0.1)
		end
		local duration = math.clamp(info.CastAt - Clock.Now(), 0.1, 5)
		charges[info.Id] = if id == "HighwayDash"
			then dashWindup(info, model, rig, duration)
			elseif id == "HairSnare" then hairWindup(info, rig, duration)
			elseif id == "EmberToll" then tollWindup(info, rig, duration)
			else tunnel(info, rig, duration)
	elseif hook == "Cast" then
		local cancelled = info.Info and info.Info.Cancelled
		local charge = charges[info.Id]
		if charge then
			charge:finish(if cancelled then 0.35 elseif id == "TunnelHowl" then 1.1 else 0.08)
			charges[info.Id] = nil
		end
		if cancelled then
			return
		end
		if id == "HighwayDash" then
			dashCast(info)
		elseif id == "HairSnare" then
			local data = info.Info or {}
			local from = headOf(rig, info.Position)
			for i, cell in data.Cells or {} do
				local target = Layout.CellPosition(cell, info.Seat, info.Arena)
				lash(from, target, i)
				wrap(target, data.Seconds or 9, data.ObjectId)
			end
		elseif id == "EmberToll" then
			tollCast(info, rig)
		else
			howlCast(info, rig)
		end
	end
end

-- The toll falls due on a marked die, or every mark of a seat is lifted.
function Hag.State(record)
	local info = record.Info
	if record.Ability ~= "EmberToll" or type(info) ~= "table" then
		return
	end
	if info.Op == "strike" then
		for _, cell in info.Cells or {} do
			local target = Layout.CellPosition(cell, info.Seat, arena)
			pillar(target, 12)
			wave(target + up * 0.1, "M02_CoronaRing2", white, 10, 0.5)
			for _, list in binds do
				for _, s in list do
					if s.cell == cell then
						s:finish(0.25)
					end
				end
			end
		end
	end
end

local function drop(id)
	local obj = objects[id]
	if obj then
		objects[id] = nil
		Counter.Set("obj" .. id, nil, nil, nil)
		if obj.scene then
			obj.scene:finish(0.12)
		end
	end
	unbind(id, 0.25)
end

local LOOKS = {
	HairKnot = function(s, center)
		local knot, core = s:mesh("HagKnot", hair, 1.05, true), s:mesh("Fx_Diamond", orange, 1)
		local halo = s:sprite("OrbitDiamonds", gold)
		local base = if knot then knot.Size else Vector3.one
		return function(t, pulse)
			local spin = if still() then 0 else t * 1.1
			if knot then
				knot.Size = base * (snap(t / 0.25) * pulse * s.out)
				knot.CFrame = CFrame.new(center) * CFrame.Angles(0, spin, 0)
			end
			if core then
				core.Size = Vector3.new(1.3, 2.5, 1.3) * (pulse * s.out)
				core.CFrame = CFrame.new(center + up * 0.95) * CFrame.Angles(0, -spin * 2, 0)
			end
			halo(CFrame.new(center) * CFrame.Angles(0, -spin, 0), 6.4, 0.8)
		end
	end,
	TollLantern = function(s, center)
		local lantern, flame, core =
			s:mesh("HagLantern", stone, 1, true), s:mesh("Fx_Diamond", orange, 1), s:mesh("Fx_Diamond", pale, 1)
		local pad = s:sprite("DiamondSigil", orange)
		s:emit(burn(2.6, 12), center - up * 0.3)
		return function(t, pulse)
			local rise = snap(t / 0.3)
			local spin = if still() then 0 else t * 2.2
			if lantern then
				lantern.CFrame = CFrame.new(center - up * (0.42 + 5 * (1 - rise))) * CFrame.Angles(0, 0.35, 0)
				lantern.Color = if pulse > 1.02 then pale else stone
				appear(lantern, s.out)
			end
			for i, g in { flame, core } do
				g.Size = Vector3.new(1.25, 2, 1.25) * (rise * pulse * s.out * (if i == 1 then 1 else 0.6))
				g.CFrame = CFrame.new(center) * CFrame.Angles(0, spin, 0)
				appear(g, if i == 1 then 0.6 else 1)
			end
			pad(CFrame.new(center - up * 3.1) * CFrame.Angles(0, spin * 0.2, 0), 7, 0.8)
		end
	end,
	SpiralCoin = function(s, center)
		local coin = s:mesh("HagCoin", Color3.fromHex("F0AE32"), 1.45, true)
		local halo, pad = s:sprite("RingDash", pale), s:sprite("Spiral", gold)
		local base = if coin then coin.Size else Vector3.one
		return function(t, pulse)
			local view = facing().Position
			local face = CFrame.lookAt(center, Vector3.new(view.X, center.Y + 1, view.Z)) * FLAT
			local sway = if still() then 0 else math.sin(t * 2.2) * 0.55
			if coin then
				coin.Size = base * (snap(t / 0.25) * pulse * s.out)
				coin.CFrame = face * CFrame.Angles(0, 0, sway)
				coin.Color = if pulse > 1.02 then pale else Color3.fromHex("F0AE32")
			end
			halo(face * CFrame.new(0, -0.6, 0) * CFrame.Angles(0, if still() then 0 else t * 1.4, 0), 6.4, 0.9)
			pad(CFrame.new(floor(center)) * CFrame.Angles(0, if still() then 0 else -t * 3, 0), 7, 0.8)
		end
	end,
}

local SHARDS = {
	HairKnot = { "FxShared_Spike", hair },
	TollLantern = { "FxShared_RockChipA", stone },
	SpiralCoin = { "FxShared_RockChipB", gold },
}

local function shatter(kind, center)
	local shard = SHARDS[kind]
	scene(0.9, function(s)
		local flung = {}
		for i = 1, if still() then 0 elseif low() then 5 else 11 do
			local part = s:mesh(shard[1], shard[2], if kind == "HairKnot" then 1.7 else 1.5, true)
			if part then
				table.insert(flung, { part, i * 2.4, 7 + (i * 3) % 6, 9 + (i * 5) % 9 })
			end
		end
		return function(t, u)
			for _, f in flung do
				f[1].CFrame = CFrame.new(
					center
						+ Vector3.new(
							math.cos(f[2]) * f[3] * t * 1.6,
							f[4] * t - 20 * t * t,
							math.sin(f[2]) * f[3] * t * 1.6
						)
				) * CFrame.Angles(t * 7 + f[2], f[2], t * 4)
				appear(f[1], 3 * (1 - u))
			end
		end
	end)
	wave(center, "RingThin", pale, 13, 0.4)
	play({
		layer("S01_Starburst2", {
			burst = 1,
			flash = true,
			lifetime = 0.3,
			size = { { 0, 2 }, { 0.4, 7.5 }, { 1, 9 } },
			transparency = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
		}),
		embers(20, 20, 1.1),
	}, center)
end

function Hag.Object(record)
	local info = record.Info
	local id = info.ObjectId
	local obj = objects[id]
	if info.Op == "spawn" then
		drop(id)
		local pos = if info.Dist
			then Layout.PositionAt(info.Dist, info.Seat, info.Arena)
			elseif info.Cell then Layout.CellPosition(info.Cell, info.Seat, info.Arena)
			else Data.Socket(info.Arena, info.Seat, info.Socket)
		if not pos then
			return
		end
		local center = pos + up * (if info.Cell then DIE_TOP + 1.6 else 3.2)
		obj = { center = center, hitAt = -1, hits = info.Hits }
		objects[id] = obj
		local life = math.clamp(info.ExpireAt - Clock.Now(), 0.2, 40)
		obj.scene = scene(life + 1.5, function(s)
			local step = LOOKS[info.Kind](s, center)
			return function(t)
				if t > life + 1 and objects[id] == obj then
					drop(id) -- the end record was lost
				end
				local since = t - obj.hitAt
				if obj.struck then
					obj.struck, obj.hitAt, since = nil, t, 0
				end
				step(t, 1 + 0.28 * math.max(0, 1 - since / 0.16))
			end
		end)
	elseif not obj then
		return
	elseif info.Op == "hit" then
		obj.struck = true
		play({ embers(7, 14, 0.9) }, obj.center)
	else
		if info.Op == "break" then
			shatter(info.Kind, obj.center)
			local charge = charges[record.Id]
			if info.Mode == "Cancel" and charge then
				charge:finish(0.4)
				charges[record.Id] = nil
			end
		end
		drop(id)
		return
	end
	Counter.Set("obj" .. id, CFrame.new(obj.center + up * 3.4), info.Hits, info.MaxHits)
end

-- Life cycle ----------------------------------------------------------------------------------------------------------

-- Fire that never leaves her: the wrists, then the forearms, then the mane with four spiral coins round her.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local fires = {}
		local function fire(bone, size, rate, lift)
			local host = hidden()
			table.insert(s.hosts, host)
			table.insert(fires, { host, bone, lift or 0 })
			s:emit(burn(size, rate), Vector3.zero, host)
		end
		for _, side in { "_L", "_R" } do
			fire("Hand" .. side, 1.6 + 0.7 * phase, 9 + 2 * phase, 0.5)
			if phase >= 2 then
				fire("Forearm" .. side, 1.8 + 0.4 * phase, 7)
			end
		end
		local coins, orbit = {}, nil
		if phase >= 3 then
			fire("Head", 5, 11, 2.6)
			orbit = s:sprite("RingThin", orange)
			for i = 1, if low() then 2 else 4 do
				coins[i] = s:mesh("HagCoin", gold, 0.62)
			end
		end
		local pad = s:sprite("DiamondSigil", if phase >= 3 then crimson else orange)
		return function(t)
			for _, f in fires do
				local at = RigJoint.Position(rig, f[2])
				if at then
					f[1].CFrame = CFrame.new(at + up * f[3])
				end
			end
			local pos = floor(rig.model:GetPivot().Position) -- not e.part: the dash slides the model
			local spin = if still() then 0 else t
			pad(CFrame.new(pos) * CFrame.Angles(0, spin * 0.35 * phase, 0), 9 + phase, 0.34 + 0.08 * phase)
			if orbit then
				orbit(CFrame.new(pos + up * 4.4), 15.5, 0.6)
			end
			for i, coin in coins do
				local a = tau * i / #coins + spin * 1.3
				coin.CFrame = CFrame.new(
					pos + Vector3.new(math.cos(a) * 7.7, 4.4 + math.sin(t * 2 + i) * 0.5, math.sin(a) * 7.7)
				) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.pi / 2)
			end
		end
	end)
end

local function setAura(e, phase)
	local old = auras[e]
	if old and old.scene then
		old.scene:finish(0.2)
	end
	auras[e] = { phase = phase, scene = aura(e, phase) }
end

function Hag.Spawned(e)
	setAura(e, Clips.PhaseOf(e.hp, e.maxHp))
	if Clock.Now() - e.spawnAt > 3 then
		return -- joined late: no entrance
	end
	after(0.3, function() -- her hands hit the road
		local pos = floor(e.part.Position)
		crater(pos, 17, 12, orange, 1.8)
		wave(pos, "Shockwave", orange, 22, 0.5)
		play({
			dust(8, 9),
			embers(18, 26, 1.3),
			layer("ThinStreak", {
				burst = 10,
				color = gold,
				lifetime = { 0.25, 0.45 },
				speed = { 26, 44 },
				spread = 10,
				orientation = "VelocityParallel",
				size = { { 0, 5 }, { 1, 2 } },
				spark = true,
			}),
		}, pos)
	end)
	after(1.2, function() -- the first roar
		local pos = floor(e.part.Position)
		wave(pos, "M02_CoronaRing2", white, 20, 0.6)
		wave(pos, "RingThick", gold, 27, 0.6, 0.12)
		play({ embers(16, 24, 1.2) }, pos + up * 6)
	end)
end

function Hag.Hp(e)
	local state = auras[e]
	if not state or e.hp <= 0 then
		return
	end
	local phase = Clips.PhaseOf(e.hp, e.maxHp)
	if phase <= state.phase then
		return
	end
	setAura(e, phase)
	after(if phase == 2 then 0.5 else 0.76, function()
		local pos = floor(e.part.Position)
		if phase == 2 then -- she slaps the road and the fire runs up her arms
			crater(pos, 13, 8, orange)
			wave(pos, "Shockwave", orange, 20, 0.5)
			pillar(pos + facing().RightVector * 4, 8)
			pillar(pos - facing().RightVector * 4, 8)
		else -- the mane catches
			wave(pos, "M02_CoronaRing2", white, 23, 0.6)
			wave(pos, "RingThick", crimson, 30, 0.7, 0.1)
			pillar(pos + up * 6, 12)
		end
	end)
end

function Hag.Removed(e)
	local state = auras[e]
	if state then
		if state.scene then
			state.scene:finish(0.15)
		end
		auras[e] = nil
	end
	local charge = charges[e.id]
	if charge then
		charge:finish(0.15)
		charges[e.id] = nil
	end
end

function Hag.Killed(e)
	local pos = floor(e.part.Position)
	Hag.Removed(e)
	after(1.1, function() -- she goes down; the fire leaves her as diamonds and paper charms
		crater(pos, 14, 7, gold, 1.6)
		wave(pos, "RingThin", pale, 22, 0.8)
		local rising = embers(26, 13, 1.5)
		rising.spread, rising.lifetime, rising.accel = 34, { 0.9, 1.7 }, Vector3.new(0, 9, 0)
		play({
			rising,
			dust(8, 8),
			layer("SealTag", {
				burst = 7,
				color = pale,
				lightEmission = 0.15,
				lifetime = { 1, 1.7 },
				speed = { 6, 13 },
				spread = 40,
				drag = 1.4,
				rotation = { 0, 360 },
				rotSpeed = { -120, 120 },
				size = { { 0, 1.6 }, { 0.7, 1.4 }, { 1, 0 } },
				spark = true,
			}),
		}, pos + up * 2)
	end)
end

function Hag.Clear()
	epoch += 1
	for id in objects do
		Counter.Set("obj" .. id, nil, nil, nil)
	end
	for h in table.clone(running) do
		h.cancel()
	end
	for _, t in { running, charges, objects, binds, auras } do
		table.clear(t)
	end
end

return Hag
