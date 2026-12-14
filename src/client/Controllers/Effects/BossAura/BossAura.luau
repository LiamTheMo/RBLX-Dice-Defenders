--!strict
-- Continuous aura of the SPECIAL boss only (the one that drops the die; EnemyView attaches only when e.special). Own emitters
-- (not the shared dice pool), one set per boss, hung on a body-part Attachment so they follow the walk pose, plus ribbon Trails
-- that curl around the torso (driven in Step). Ramp 0/0.5/1.5 s by setting Rate in Step (called per boss from EnemyView.onFrame, no
-- connection of its own); culled beyond 80 studs; Release fades 0.4 s then hands the emitters to a workspace folder so they
-- outlive the boss part.
-- shortcut: emitter sets are created and destroyed per boss (3 bosses at most), no pool; pool them if more overlap.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local FxCore = require(script.Parent.Parent.FxCore)
local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic)
local Data = require(script.Parent.BossAuraData)
local Logic = require(script.Parent.BossAuraLogic)

local BossAura = {}
local FADE = 0.4
local RESIDUE = 0.8 -- seconds after the boss is released until every aura particle, ribbon and holder is gone
local AURA_SCALE = 1 -- was 0.55 for 'aura fills the map'; the real cause was the spawn pop-in scaling emitters x1000 (fixed in EnemyView), so back to authored size
local BODY_HALF = 1.6 -- studs at authoring height: ribbon heads are hidden while they pass in front of the body from the camera
local live: { [any]: any } = {} -- enemy -> aura state
local folder: Folder?

local function tier(): Logic.Tier
	if SettingsLogic.get("reducedMotion") == true then
		return "Reduced"
	end
	local phone = UserInputService.TouchEnabled
		and not UserInputService.KeyboardEnabled
		and not UserInputService.MouseEnabled
	return if phone or SettingsLogic.get("effectsQuality") == "Low" then "Low" else "Full"
end

local function fxFolder(): Folder
	local f = folder
	if f == nil or f.Parent == nil then
		f = Instance.new("Folder")
		f.Name = "BossAuraFx"
		f.Parent = workspace
		folder = f
	end
	return f :: Folder
end

local function colorSeq(st: { Color3 }): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, st[1]),
		ColorSequenceKeypoint.new(0.5, st[2]),
		ColorSequenceKeypoint.new(1, st[3]),
	})
end

-- `shrink` (0.5..1) scales the sprite size: layers with `near` get it from the camera distance in Step.
local function setSize(em: ParticleEmitter, l: any, k: number, shrink: number)
	local size = l.size * k * shrink
	local env = size * (l.var or 0) -- random per-particle size spread
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * (l.grow or (if l.hold then 0.75 else 0.5)), env),
		NumberSequenceKeypoint.new(1, size, env),
	})
end

-- Everything except Rate is written once at Attach (the look never changes afterwards); `k` scales sizes and speeds by boss height.
local function configure(em: ParticleEmitter, l: any, k: number, tr: Logic.Tier)
	em.Texture = FxCore.EMITTER_TEXTURES[l.tex]
	em.LockedToPart = (l.space == "local" and l.host == nil) or l.lock == true
	em.SpreadAngle = if l.spread then Vector2.new(l.spread, l.spread) else Vector2.new(180, 180)
	em.Acceleration = l.accel or Vector3.zero
	em.Drag = l.drag or 0
	em.RotSpeed = if l.rotSpeed then NumberRange.new(l.rotSpeed[1], l.rotSpeed[2]) else NumberRange.new(0)
	em.ZOffset = l.zOffset or 0
	em.LightInfluence = 0 -- authored colours, not darkened to navy in shadowed arena corners
	em.Rotation = NumberRange.new(0, 360)
	em.Orientation = Enum.ParticleOrientation[l.orient or "FacingCamera"]
	em.Shape = Enum.ParticleEmitterShape[l.shape or "Box"]
	em.ShapeStyle = Enum.ParticleEmitterShapeStyle[l.shapeStyle or "Volume"]
	em.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	em.Color = colorSeq(l.colors)
	setSize(em, l, k, 1)
	local fade = {}
	for j, key in Logic.FadeKeys(l.transparency, l.hold, l.solid) do
		fade[j] = NumberSequenceKeypoint.new(key[1], key[2])
	end
	em.Transparency = NumberSequence.new(fade)
	em.Lifetime = NumberRange.new(l.lifetime[1], l.lifetime[2])
	em.LightEmission = l.lightEmission
	em.Speed = NumberRange.new(Logic.TierSpeed(l.speed, tr) * k)
	em.Squash = NumberSequence.new(l.squash or 0)
end

function BossAura.Attach(e: any, variant: string)
	local def = Data[variant]
	if def == nil or live[e] then
		return
	end
	local body = if e.rig and e.rig.motors then e.rig.motors[def.anchor] else nil
	local host: Instance = if body and body.Part1 then body.Part1 else e.part -- Torso exists on all three boss rigs (walk data); else the root part
	local att = Instance.new("Attachment")
	att.Name = "BossAura"
	att.Parent = host
	local k = (e.size or def.height) / def.height * AURA_SCALE
	local hosts: { [string]: Part } = {} -- world-space emitter holders, moved with the torso in Step: feet (ground pool), point (feet centre), halo (ellipsoid around the body)
	local tr = tier()
	local emitters = {}
	for i, l in def.layers do
		local parent: Instance = att
		local hostKey = l.host
		if hostKey then
			local h = hosts[hostKey]
			if h == nil then
				h = Instance.new("Part")
				h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch = true, false, false, false
				h.Transparency, h.Size = 1, Logic.HostSize(def, hostKey) * k
				h.Parent = fxFolder()
				hosts[hostKey] = h
			end
			parent = h
		end
		local em = Instance.new("ParticleEmitter")
		em.Rate = 0
		em.Enabled = false
		configure(em, l, k, tr)
		em.Parent = parent
		emitters[i] = em
	end
	local streams = {} -- low mist streams: an anchored world holder per stream carries its emitter, positioned in Step
	for i = 1, math.min(Logic.StreamCount(tr), #def.streams) do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Transparency, part.Size = 1, Vector3.one * 0.4
		local em = Instance.new("ParticleEmitter")
		em.Rate, em.Enabled = 0, false
		configure(em, def.streams[i], k, tr)
		em.Parent = part
		part.Parent = fxFolder()
		streams[i] = { part = part, em = em }
	end
	-- r31 ribbons: a thin bright CORE Trail and a softer wider GLOW Trail share one orbiting holder (same path, concentric)
	local function mkTrail(
		part: Part,
		width: number,
		colors: { Color3 },
		glow: number,
		tp: { number },
		ws: { number }
	): Trail
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, -width * k / 2, 0), Vector3.new(0, width * k / 2, 0)
		a0.Parent, a1.Parent = part, part
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime, t.MinLength, t.MaxLength, t.FaceCamera = def.trailLife or 1.1, 0.05, 40, true -- r35: short segments, no length cap
		t.LightEmission, t.LightInfluence = glow, 0
		t.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, tp[1]),
			NumberSequenceKeypoint.new(0.5, tp[2]),
			NumberSequenceKeypoint.new(1, 1),
		})
		t.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, ws[1]),
			NumberSequenceKeypoint.new(0.5, ws[2]),
			NumberSequenceKeypoint.new(1, 0),
		})
		t.Color = colorSeq(colors)
		t.Enabled = false
		t.Parent = part
		return t
	end
	local ribbons = {}
	for i = 1, Logic.RibbonCount(tr) do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Transparency, part.Size = 1, Vector3.one * 0.4
		local core = def.core
		local glow = mkTrail(
			part,
			def.glowWidth or 0.7,
			def.trail[(i - 1) % 2 + 1],
			def.glowLE or 0.3,
			def.glowT or { 0.25, 0.55 },
			{ 1, 0.6 }
		)
		local cr = mkTrail(
			part,
			def.coreWidth or 0.3,
			{ core, core, def.trail[(i - 1) % 2 + 1][2] },
			0.6,
			{ 0.05, 0.35 },
			{ 1, 0.6 }
		)
		part.Parent = fxFolder()
		ribbons[i] = { part = part, core = cr, glow = glow }
	end
	local light: PointLight? = nil
	if def.light and tr ~= "Reduced" then
		local pl = Instance.new("PointLight")
		pl.Color, pl.Range, pl.Brightness, pl.Shadows = def.light.color, def.light.range * k, 0, false
		pl.Enabled = false
		pl.Parent = att
		light = pl
	end
	local a = {
		def = def,
		att = att,
		emitters = emitters,
		streams = streams,
		ribbons = ribbons,
		light = light,
		hosts = hosts,
		feetDrop = (def.feetDrop or def.height / 2) * k,
		tier = tr,
		k = k,
		t0 = os.clock(),
		culled = false,
		maxLife = Logic.MaxLife(def),
		shrunk = {}, -- layer index -> size shrink last applied
	}
	live[e] = a
	for name, h in hosts do
		h.CFrame = CFrame.new(att.WorldPosition + Logic.HostOffset(def, name, a.feetDrop, k))
	end
	for i, em in emitters do
		em.Rate = Logic.TierRate(def.layers[i].rate, tr) * def.ramp[1][2]
		em:Emit(1) -- the aura exists on frame 1
		em.Enabled = true
	end
end

function BossAura.Step(e: any, now: number, cameraPos: Vector3)
	local a = live[e]
	if a == nil or a.att.Parent == nil then
		return
	end
	local d = a.def
	local offset = cameraPos - a.att.WorldPosition
	a.culled = Logic.Cull(a.culled, offset:Dot(offset), d.cull.distance, d.cull.hysteresis)
	local t = now - a.t0
	local ramp = Logic.Sample(d.ramp, t)
	local shrink = 1
	for i, em in a.emitters do
		local l = d.layers[i]
		em.Rate = Logic.TierRate(l.rate, a.tier) * ramp
		em.Enabled = not a.culled
		if l.near then
			shrink = Logic.CloseShrink(offset.Magnitude, l.near)
			if math.abs(shrink - (a.shrunk[i] or 1)) > 0.04 then
				a.shrunk[i] = shrink
				setSize(em, l, a.k, shrink)
			end
		end
	end
	for name, h in a.hosts do
		h.CFrame = CFrame.new(a.att.WorldPosition + Logic.HostOffset(d, name, a.feetDrop, a.k))
	end
	local center = a.att.WorldPosition
	local ns, nr = #a.streams, #a.ribbons
	for i, st in a.streams do
		local off, active = Logic.StreamPose(i, ns, t, a.k, a.feetDrop, d.height)
		st.part.CFrame = CFrame.new(center + off)
		st.em.Rate = Logic.TierRate(d.streams[i].rate, a.tier) * ramp
		st.em.Enabled = active and not a.culled and ramp >= 0.25 + 0.75 * (i - 1) / ns
	end
	for i, rb in a.ribbons do
		local off, active = Logic.RibbonPose(i, nr, t, a.k, a.feetDrop, d.height, d.crescent)
		rb.part.CFrame = CFrame.new(center + off) -- moved before enabling: the next arc starts where the head is, no streak from the old one
		local on = active
			and not a.culled
			and ramp >= 0.25 + 0.75 * (i - 1) / nr
			and not Logic.CoversBody(off, offset, BODY_HALF * a.k, a.feetDrop, d.height * a.k)
		rb.core.Enabled, rb.glow.Enabled = on, on
	end
	local pl = a.light
	if pl then
		local b = Logic.LightLevel(d.light, ramp)
		pl.Brightness = b
		pl.Enabled = b > 0.01 and not a.culled
	end
end

local function drop(e: any, hard: boolean)
	local a = live[e]
	if a == nil then
		return
	end
	live[e] = nil
	if hard then
		a.att:Destroy()
		for _, x in a.streams do
			x.part:Destroy()
		end
		for _, x in a.ribbons do
			x.part:Destroy()
		end
		for _, h in a.hosts do
			h:Destroy()
		end
		return
	end
	-- the boss part is about to be destroyed: a world part at the last position keeps the stragglers alive, but only briefly
	local ghost = Instance.new("Part")
	ghost.Anchored, ghost.CanCollide, ghost.CanQuery, ghost.CanTouch = true, false, false, false
	ghost.Transparency, ghost.Size = 1, Vector3.one * 0.2
	ghost.CFrame = CFrame.new(a.att.WorldPosition)
	ghost.Parent = fxFolder()
	a.att.Parent = ghost
	for _, em in a.emitters do
		em.LockedToPart = false
		em.Enabled = false -- no new particles
		task.delay(
			RESIDUE,
			function() -- everything is gone RESIDUE seconds after the boss: stragglers are cleared while already faint
				if em.Parent then
					em:Clear()
					em:Destroy()
				end
			end
		)
	end
	if a.light then
		TweenService:Create(a.light, TweenInfo.new(FADE), { Brightness = 0 }):Play()
	end
	for _, x in a.streams do -- streams stop where they are and die out with their lifetime
		x.em.Enabled = false
		Debris:AddItem(x.part, RESIDUE)
	end
	for _, x in a.ribbons do
		x.core.Enabled, x.glow.Enabled = false, false
		Debris:AddItem(x.part, RESIDUE)
	end
	for _, h in a.hosts do
		Debris:AddItem(h, RESIDUE + 0.2)
	end
	Debris:AddItem(ghost, RESIDUE + 0.2)
end

function BossAura.Release(e: any)
	drop(e, false)
end

function BossAura.ClearAll()
	for e in table.clone(live) do
		drop(e, true)
	end
end

function BossAura.Stats(): { live: number, sets: number, trails: number }
	local n, sets, trails = 0, 0, 0
	for _, a in live do
		sets += 1
		n += Logic.BossBudget(a.def, a.tier)
		trails += 2 * #a.ribbons
	end
	return { live = n, sets = sets, trails = trails }
end

return BossAura
