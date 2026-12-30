-- Shared engine of the boss effect modules: emitters, pooled scenes on the match clock, modelled props, ground bursts, the life of
-- breakable objects, and the hooks BossFxRegistry calls. A boss module only draws. Guide: docs/BOSS_VFX.md.
--   local K = require(script.Parent.BossFxKit)("HighwayHagFx", { pale, main, deep, rock })     texture = another palette for its modelled props
--   return K.Module({ Windup = {...}, Cast = {...}, Looks = {...}, Shards = {...}, Aura = fn, ... })
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Abilities = require(game:GetService("ReplicatedStorage").Shared.BossAbilityLib).Abilities
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Settings = require(Effects.Parent.Settings.SettingsLogic)
local Clips = require(Effects.Parent.BossClipLogic)
local Fx = require(Effects.FxLib)
local Core = require(Effects.FxCore)
local Layers = require(Effects.EmitterLayers)
local Counter = require(Effects.HitCounter)
local Data = require(Effects.BossFxData)
local Motion = require(Effects.Dice.PropMotion)
local Props = require(Effects.Dice.PropMeshes)

local up = Vector3.yAxis
local tau = math.pi * 2
local FLAT = CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi, 0) -- a CFrame that looks at something -> its up vector does
local DIE_TOP = Layout.PadTop + 4 - Layout.Y -- a die's top above Layout.CellPosition
local DIE_MIDDLE = DIE_TOP - 2
local WHITE = Color3.new(1, 1, 1)

return function(name, palette)
	local running = {} -- [handle] = true: every scene and emitter still alive
	local charges, objects, binds, auras = {}, {}, {}, {}
	local epoch = 0
	local arena -- of the running match: state records carry only the seat
	local crowd = {} -- EnemyView's enemies, by id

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

	-- `color` replaces the boss's own ramp.
	local function embers(count, speed, size, color)
		return layer("Chip", {
			burst = count,
			color = color or { { 0, palette.pale }, { 0.5, palette.main }, { 1, palette.deep } },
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
			color = palette.rock,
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

	local function glow(color, size, life)
		return layer("SoftGlow", {
			burst = 1,
			flash = true,
			color = color,
			lifetime = life or 0.4,
			size = { { 0, size * 0.3 }, { 0.3, size }, { 1, size * 0.6 } },
			transparency = { { 0, 0.4 }, { 0.3, 0.15 }, { 1, 1 } },
		})
	end

	-- Bits that keep rising while a scene lives.
	local function motes(color, rate, size, life)
		return layer("Chip", {
			rate = rate,
			window = { 0, 60 },
			color = color,
			lifetime = { 0.7, life or 1.3 },
			speed = { 2, 5 },
			spread = 35,
			size = { { 0, size * 0.4 }, { 0.3, size }, { 1, 0 } },
			rotation = { 0, 360 },
			rotSpeed = { -90, 90 },
			spark = true,
		})
	end

	-- Scenes --------------------------------------------------------------------------------------------------------------
	-- A scene owns pooled meshes, flat sprites, ribbons and emitters, steps on the match clock and gives everything back when it ends.
	-- finish(fade) makes `scene.out` run 1 -> 0 over `fade` seconds and then ends it.

	local Scene = {}
	Scene.__index = Scene

	local function container()
		local f = workspace:FindFirstChild(name)
		if not f then
			f = Instance.new("Folder")
			f.Name = name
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
			if palette.texture and Props[key] then
				part.TextureID = palette.texture
			end
			table.insert(self.parts, part)
		end
		return part
	end

	-- A sprite lying in the XZ plane of a CFrame (up vector = normal, the picture's top = its look vector): put(cf, width, visibility).
	function Scene:sprite(texture, color)
		local host, a, b, beam = strip(texture, color)
		beam.FaceCamera, beam.Segments = false, 1
		local along = CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0) -- a flat Beam is as wide as its attachments' Y axis
		table.insert(self.hosts, host)
		return function(cf, width, shown)
			host.CFrame = cf
			a.CFrame, b.CFrame = CFrame.new(0, 0, -width / 2) * along, CFrame.new(0, 0, width / 2) * along
			beam.Width0, beam.Width1 = width, width
			beam.Transparency = NumberSequence.new(1 - math.clamp(shown, 0, 1) * self.out)
		end
	end

	-- A camera-facing band along a curve that leaves `from` along `fromDir` and arrives at `to` along `toDir`, `reach` studs of handle each:
	-- put(from, fromDir, to, toDir, reach, width at from, width at to, visibility).
	function Scene:curve(texture, color)
		local host, a, b, beam = strip(texture, color)
		beam.FaceCamera, beam.Segments = true, if low() then 8 else 16
		table.insert(self.hosts, host)
		local along = CFrame.Angles(0, math.pi / 2, 0) -- a Beam leaves an attachment along its X axis
		return function(from, fromDir, to, toDir, reach, w0, w1, shown)
			host.CFrame = CFrame.new(from)
			a.WorldCFrame = CFrame.lookAt(from, from + fromDir) * along
			b.WorldCFrame = CFrame.lookAt(to, to + toDir) * along
			beam.CurveSize0, beam.CurveSize1 = reach, reach
			beam.Width0, beam.Width1 = w0, w1
			beam.Transparency = NumberSequence.new(1 - math.clamp(shown, 0, 1) * self.out)
		end
	end

	-- The same between two points that bends by `lift`: put(from, to, lift, width at from, width at to, visibility).
	function Scene:ribbon(texture, color)
		local put = self:curve(texture, color)
		return function(from, to, lift, w0, w1, shown)
			local across = to - from
			local right = if across.Magnitude > 0.05 then across.Unit else Vector3.xAxis
			put(from, right + up * lift, to, right - up * lift, across.Magnitude * 0.4, w0, w1, shown)
		end
	end

	-- Bands that wind round an upright axis: put(foot, radius, height, phase, turns, width, visibility). Each strand tapers at both ends.
	function Scene:whirl(texture, color, strands)
		local pieces = if low() then 3 else 5
		local bands = {}
		for i = 1, strands * pieces do
			bands[i] = self:curve(texture, color)
		end
		return function(foot, radius, height, phase, turns, width, shown)
			local step = turns * tau / pieces
			local reach = math.sqrt((radius * step) ^ 2 + (height / pieces) ^ 2) / 3
			local function at(strand, k)
				local a = phase + tau * strand / strands + step * k
				local x, z = math.cos(a), math.sin(a)
				return foot + Vector3.new(x * radius, height * k / pieces, z * radius),
					Vector3.new(-z * radius * step, height / pieces, x * radius * step),
					width * math.sin(math.pi * (0.06 + 0.88 * k / pieces))
			end
			for i, put in bands do
				local strand, k = (i - 1) // pieces, (i - 1) % pieces
				local p, d, w = at(strand, k)
				local q, e, v = at(strand, k + 1)
				put(p, d, q, e, reach, w, v, shown)
			end
		end
	end

	-- A modelled prop (Dice/PropMeshes) at a PropMotion pose in the space of a CFrame: put(cf, pose, visibility). Its front is -Z and its
	-- origin the modelling origin (a foot, a hinge, the middle). glow = it is made of light.
	function Scene:prop(key, glow)
		local info = Props[key]
		local part = self:mesh(key, WHITE, 1, not glow)
		local size, cx, cy, cz = info.Size, info.Centre[1], info.Centre[2], info.Centre[3]
		return function(cf, p, shown)
			part = part or self:mesh(key, WHITE, 1, not glow) -- a boss may stand there before his meshes are loaded
			if not part then
				return
			end
			local s = math.max(p.s or 1, 0.01)
			local x, y, z = s * (p.sx or 1), s * (p.sy or 1), s * (p.sz or 1)
			part.Size = Vector3.new(size.X * x, size.Y * y, size.Z * z)
			part.CFrame = cf
				* CFrame.new(p.x or 0, p.y or 0, p.z or 0, Motion.rotation(p))
				* CFrame.new(cx * x, cy * y, cz * z)
			part.Transparency = 1 - math.clamp((p.a or 1) * (shown or 1) * self.out, 0, 1)
		end
	end

	-- Copies of a prop flying one after the other from a point to another: put(from, to, lift, t, size, visibility).
	function Scene:stream(key, count)
		local puts = {}
		for i = 1, if low() then math.ceil(count / 2) else count do
			puts[i] = self:prop(key)
		end
		return function(from, to, lift, t, size, shown)
			for i, put in puts do
				local u = ((if still() then 0 else t * 0.8) + i / #puts) % 1
				put(
					CFrame.new(from:Lerp(to, u) + up * (lift * 4 * u * (1 - u))),
					{ yaw = t * 3 + i, pitch = t * 2 + i, s = size * (0.4 + 0.6 * math.sin(math.pi * u)) },
					(shown or 1) * math.min(1, 6 * u, 6 * (1 - u))
				)
			end
		end
	end

	-- Copies of a prop in a ring, fronts outwards: put(centre, radius, phase, pose, visibility).
	function Scene:orbit(key, count)
		local puts = {}
		for i = 1, if low() then math.ceil(count / 2) else count do
			puts[i] = self:prop(key)
		end
		return function(cf, radius, phase, pose, shown)
			for i, put in puts do
				put(cf * CFrame.Angles(0, phase + tau * i / #puts, 0) * CFrame.new(0, 0, -radius), pose, shown)
			end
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
			if palette.texture and part.TextureID == palette.texture then
				part.TextureID = Props.AcrRibbon.Texture -- the pool hands it to anybody next
			end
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

	-- Lifts whatever is held on a die.
	local function release(cell, fade)
		for _, list in binds do
			for _, s in list do
				if s.cell == cell then
					s:finish(fade)
				end
			end
		end
	end

	-- Pieces thrown up and out that fall back: `key` is a mesh or a list of them, `out` / `rise` studs per second.
	local function fling(pos, key, count, out, rise, size, color, seconds)
		if still() then
			return
		end
		local length = seconds or 1
		scene(length, function(s)
			local flung = {}
			for i = 1, if low() then math.ceil(count / 2) else count do
				local part = s:mesh(
					if type(key) == "table" then key[i % #key + 1] else key,
					color or WHITE,
					size * (0.7 + 0.3 * (i % 3)),
					true
				)
				if part then
					table.insert(flung, { part, i * 2.4, 0.5 + 0.25 * (i * 3 % 5), rise * (0.7 + 0.1 * (i * 5 % 7)) })
				end
			end
			local ground = Layout.Y + 0.4 - pos.Y
			return function(t, u)
				for _, f in flung do
					local a, r = f[2], f[3] * out * t
					local y = math.max(f[4] * t - rise / (0.8 * length) * t * t, math.min(ground, 0))
					f[1].CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * r, y, math.sin(a) * r))
						* CFrame.Angles(t * 7 + a, a, t * 4)
					appear(f[1], 3 * (1 - u))
				end
			end
		end)
	end

	-- Broken ground: a glowing crack and stones that are thrown up and fall.
	local function crater(pos, width, stones, color, hold)
		scene(hold or 1.1, function(s)
			local crack = s:sprite("W2GroundCrack", color)
			return function(t, u)
				crack(CFrame.new(pos + up * 0.05), width * snap(t / 0.16), 1 - u ^ 3)
			end
		end)
		fling(pos, { "FxShared_RockChipA", "FxShared_RockChipB" }, stones, 12, 16, 1.35, palette.rock)
	end

	-- A prop playing one PropMotion clip in the space of `at`. o: k = size of the whole clip, delay, real = on the boss clips' clock.
	local function prop(at, key, motion, seconds, o)
		local k, delay = o and o.k or 1, o and o.delay or 0
		return scene(seconds + delay, function(s)
			local put = s:prop(key)
			return function(t)
				local p = motion(math.clamp((t - delay) / seconds, 0, 1))
				p.s, p.x, p.y, p.z = (p.s or 1) * k, (p.x or 0) * k, (p.y or 0) * k, (p.z or 0) * k
				put(at, p, if t < delay then 0 else 1)
			end
		end, o and o.real)
	end

	-- A looping pose (or none), frozen under reduced motion.
	local function idle(o, t)
		return if o.motion then o.motion(if still() then 0 else t / (o.every or 4) % 1) else {}
	end

	-- A prop that pops in at `at` (or falls `o.drop` studs on it), stays `seconds` and shrinks away. o: k, delay, motion + every = its idle loop, id = breakable object that
	-- holds it there, cell = its die (K.release).
	local function hold(at, key, seconds, o)
		local held = scene(seconds, function(s)
			local put, drop, delay = s:prop(key), o.drop, o.delay or 0
			return function(t)
				local p = idle(o, t)
				local grown = math.clamp((t - delay) / 0.3, 0, 1)
				p.s = (p.s or 1)
					* (o.k or 1)
					* (if drop then 1 else Motion.back(grown))
					* math.clamp((seconds - t) * 5, 0.01, 1)
				p.y = (p.y or 0) + (if drop then drop * (1 - grown ^ 2) else 0)
				if t < delay then
					p.a = 0
				end
				put(at, p)
			end
		end)
		if held then
			held.cell = o.cell
		end
		bind(o.id, held)
		return held
	end

	-- Something that travels with an enemy (e): build(scene) returns step(t, u, position). It ends when the enemy leaves.
	local function ride(e, seconds, build)
		return scene(seconds, function(s)
			local step = build(s)
			local at
			return function(t, u)
				if e.part and e.part.Parent then
					at = e.part.Position
				else
					s:finish(0.15)
				end
				if at then
					step(t, u, at)
				end
			end
		end)
	end

	local function headOf(rig, pos)
		return RigJoint.Position(rig, "Head") or pos + up * 7
	end

	-- The boss's own frame (front = -Z) at a point.
	local function stance(rig, at)
		local look = rig.model:GetPivot().LookVector
		return CFrame.lookAt(at, at + Vector3.new(look.X, 0, look.Z))
	end

	-- A frame whose front looks at the match camera.
	local function view(at)
		return CFrame.new(at) * CFrame.Angles(0, math.pi, 0)
	end

	local function facing()
		local camera = workspace.CurrentCamera
		return if camera then camera.CFrame else CFrame.new(0, 30, 30)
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

	local function shatter(shard, center)
		fling(center, shard[1], 11, 12, 14, shard[3] or 1.5, shard[2], 0.9)
		wave(center, "RingThin", palette.pale, 13, 0.4)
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

	local K = {
		FLAT = FLAT,
		DIE_TOP = DIE_TOP,
		DIE_MIDDLE = DIE_MIDDLE,
		objects = objects,
		binds = binds,
		still = still,
		low = low,
		floor = floor,
		snap = snap,
		after = after,
		layer = layer,
		play = play,
		embers = embers,
		dust = dust,
		hidden = hidden,
		scene = scene,
		appear = appear,
		glow = glow,
		motes = motes,
		wave = wave,
		crater = crater,
		fling = fling,
		prop = prop,
		hold = hold,
		release = release,
		ride = ride,
		stance = stance,
		view = view,
		headOf = headOf,
		facing = facing,
		bind = bind,
		unbind = unbind,
	}

	-- Camera feel (Effects/Feel): K.feel("Play", "SlamHeavy"), K.feel("Shake", 0.3). Only for bosses whose clips carry no feel events.
	function K.feel(what, ...)
		local args = { ... }
		pcall(function()
			require(Effects.Feel)[what](unpack(args))
		end)
	end

	function K.enemy(id)
		local e = crowd[id]
		return if e and e.part and e.part.Parent then e else nil
	end

	-- The first `cap` lane enemies of a seat, bosses left out.
	function K.lane(seat, cap)
		local list = {}
		for id, e in crowd do
			if #list < cap and e.kind ~= "Boss" and e.seat == seat and not e.dead and K.enemy(id) then
				table.insert(list, e)
			end
		end
		return list
	end

	-- The same, only those within `radius` studs of a point.
	function K.near(seat, pos, radius)
		local list = {}
		for _, e in K.lane(seat, if low() then 6 else 12) do
			if (e.part.Position - pos).Magnitude <= radius then
				table.insert(list, e)
			end
		end
		return list
	end

	-- A prop on an enemy's feet that turns with its walk while a gift of the boss lasts. o: k, back = studs behind it, y, bits = motes spec, pose(t).
	function K.wear(e, seconds, key, o)
		ride(e, seconds, function(s)
			local put, host = s:prop(key), hidden()
			table.insert(s.hosts, host)
			if o.bits then
				s:emit(o.bits, Vector3.zero, host)
			end
			local last, way = nil, Vector3.zAxis
			return function(t, u, at)
				if last then
					local step = Vector3.new(at.X - last.X, 0, at.Z - last.Z)
					way = if step.Magnitude > 0.01 then step.Unit else way
				end
				last = at
				host.CFrame = CFrame.new(at)
				local foot = floor(at) + up * (o.y or 0)
				local p = if o.pose then o.pose(if still() then 0 else t) else {}
				p.s = (p.s or 1) * o.k * snap(t / 0.2)
				put(CFrame.lookAt(foot, foot + way) * CFrame.new(0, 0, o.back or 0), p, (1 - u) * 8)
			end
		end)
	end

	-- The ops of a cast, one table each: the record carries the first one in its own fields and only the later ones in Also.
	function K.each(ability, data)
		local list = { { Op = Abilities[ability].Ops[1].Op, Cells = data.Cells, Seconds = data.Seconds } }
		return table.move(data.Also or {}, 1, #(data.Also or {}), 2, list)
	end

	function K.hand(rig, side)
		return RigJoint.Position(rig, "Hand_" .. side) or floor(rig.model:GetPivot().Position) + up * 7 * K.tall(rig)
	end

	-- The floor under a die.
	function K.cell(info, cell, at)
		return floor(Layout.CellPosition(cell, info.Seat, at or info.Arena))
	end

	-- `after` in match seconds, as scenes run.
	function K.later(seconds, fn)
		after(seconds / Clock.Mult(), fn)
	end

	-- Something that runs along the dice of a Slash: build(scene) -> step(frame that looks along the line, t, visibility);
	-- hit(floor under the die, seconds until it gets there, cell, i).
	function K.sweep(info, cells, seconds, build, hit)
		if #cells == 0 then
			return
		end
		local first, last = K.cell(info, cells[1]), K.cell(info, cells[#cells])
		local way = if #cells > 1 then (last - first).Unit else Vector3.xAxis
		scene(seconds + 0.3, function(s)
			local step = build(s)
			return function(t)
				local u = math.min(t / seconds, 1)
				local at = (first - way * 9):Lerp(last + way * 5, u * u * (3 - 2 * u))
				step(CFrame.lookAt(at, at + way), t, math.min(t * 12, (seconds + 0.3 - t) * 5))
			end
		end)
		for i, cell in cells do
			hit(K.cell(info, cell), seconds * (i + 0.6) / (#cells + 1.2), cell, i)
		end
	end

	-- A scene of `seconds` that stands on a die: lifted with the object `id` or by K.release(cell). build(scene) -> step(t, grown 0..1, left 0..1).
	function K.held(seconds, delay, cell, id, build)
		local held = scene(seconds, function(s)
			local step = build(s)
			return function(t)
				step(math.max(t - delay, 0), math.clamp((t - delay) / 0.3, 0, 1), math.clamp((seconds - t) * 5, 0, 1))
			end
		end)
		if held then
			held.cell = cell
		end
		bind(id, held)
	end

	-- Size of the boss against the 12 studs its props are modelled for.
	function K.tall(rig)
		return math.clamp(rig.model:GetExtentsSize().Y / 12, 0.6, 1.8)
	end

	-- Look of a breakable object: a prop on its spot that pops in, idles and is squashed by a hit. o: k, motion + every = its idle loop,
	-- more(scene, foot, center) -> step(t, pulse) = whatever else belongs to it.
	function K.stand(key, o)
		return function(s, center)
			local put = s:prop(key)
			local more = if o.more then o.more(s, s.foot, center) else nil
			local at = view(s.foot)
			return function(t, pulse)
				local p = idle(o, t)
				p.s = (p.s or 1) * (o.k or 1) * Motion.back(math.min(t / 0.35, 1))
				p.sx, p.sy, p.sz = (p.sx or 1) * pulse, (p.sy or 1) * (2 - pulse), (p.sz or 1) * pulse
				p.roll = (p.roll or 0) + (pulse - 1) * 0.7 * math.sin(t * 70)
				put(at, p)
				if more then
					more(t, pulse)
				end
			end
		end
	end

	-- def: Windup[ability](info, model, rig, seconds) -> scene, Cast[ability](info, rig), Fade[ability] = seconds the windup lingers after the cast,
	-- State(record, arena), Looks[kind](scene, center, id) -> step(t, pulse), Shards[kind] = { mesh, color, scale }, Aura(e, phase) -> scene,
	-- Expire[kind](foot) = an object that ran out by itself, Ahead = studs a route object is drawn further along, Top[kind] = height of its hit
	-- counter, Sync(snapshot), Entrance(e), Phase(e, phase) at PhaseAt[phase] seconds, Death(e). `after` works on real seconds, as the clips do.
	function K.Module(def)
		local module = {}

		function module.Ability(id, hook, model, rig, info)
			arena = info.Arena
			if hook == "Windup" then
				local old = charges[info.Id]
				if old then
					old:finish(0.1)
				end
				charges[info.Id] = def.Windup[id](info, model, rig, math.clamp(info.CastAt - Clock.Now(), 0.1, 5))
			elseif hook == "Cast" then
				local cancelled = info.Info and info.Info.Cancelled
				local charge = charges[info.Id]
				if charge then
					charge:finish(if cancelled then 0.35 else def.Fade and def.Fade[id] or 0.08)
					charges[info.Id] = nil
				end
				if not cancelled then
					def.Cast[id](info, rig)
				end
			end
		end

		function module.State(record, enemies)
			crowd = enemies or crowd
			if def.State and type(record.Info) == "table" then
				def.State(record, arena)
			end
		end

		function module.Sync(snapshot, enemies)
			crowd = enemies or crowd
			if def.Sync then
				def.Sync(snapshot)
			end
		end

		function module.Object(record)
			local info = record.Info
			local id = info.ObjectId
			local obj = objects[id]
			if info.Op == "spawn" then
				drop(id)
				local pos = if info.Dist
					then Layout.PositionAt(info.Dist + (def.Ahead or 0), info.Seat, info.Arena)
					elseif info.Cell then Layout.CellPosition(info.Cell, info.Seat, info.Arena)
					else Data.Socket(info.Arena, info.Seat, info.Socket)
				if not pos then
					return
				end
				local center = pos + up * (if info.Cell then DIE_TOP + 1.6 else 3.2)
				obj = {
					center = center,
					hitAt = -1,
					boss = record.Id,
					keep = info.Keep,
					cell = info.Cell,
					foot = if info.Cell then pos + up * DIE_TOP else floor(pos),
				}
				objects[id] = obj
				local life = math.clamp(info.ExpireAt - Clock.Now(), 0.2, 40)
				obj.scene = scene(life + 1.5, function(s)
					s.foot, s.boss = obj.foot, record.Id
					local step = def.Looks[info.Kind](s, center, id)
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
					shatter(def.Shards[info.Kind], obj.center)
					local charge = charges[record.Id]
					if info.Mode == "Cancel" and charge then
						charge:finish(0.4)
						charges[record.Id] = nil
					end
				elseif def.Expire and def.Expire[info.Kind] then
					def.Expire[info.Kind](obj.foot)
				end
				drop(id)
				return
			end
			Counter.Set(
				"obj" .. id,
				CFrame.new(obj.center + up * (def.Top and def.Top[info.Kind] or 3.4)),
				info.Hits,
				info.MaxHits
			)
		end

		local function setAura(e, phase)
			local old = auras[e]
			if old and old.scene then
				old.scene:finish(0.2)
			end
			auras[e] = { phase = phase, scene = def.Aura(e, phase) }
		end

		function module.Spawned(e, enemies)
			crowd = enemies or crowd
			setAura(e, Clips.PhaseOf(e.hp, e.maxHp, if e.standsSince then e.variant else nil))
			if Clock.Now() - (e.standsSince or e.spawnAt) <= 3 then -- joined late: no entrance
				def.Entrance(e)
			end
		end

		function module.Hp(e)
			local state = auras[e]
			if not state or e.hp <= 0 then
				return
			end
			local phase = Clips.PhaseOf(e.hp, e.maxHp, if e.standsSince then e.variant else nil)
			if phase > state.phase then
				setAura(e, phase)
				after(def.PhaseAt[phase], function()
					def.Phase(e, phase)
				end)
			end
		end

		function module.Removed(e)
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

		function module.Killed(e)
			module.Removed(e)
			for id, obj in table.clone(objects) do
				if obj.boss == e.id and not obj.keep then
					drop(id) -- it only served the boss
				end
			end
			def.Death(e)
		end

		function module.Clear()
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

		return module
	end

	return K
end
