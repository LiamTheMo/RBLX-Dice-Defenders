--!strict
-- Continuous aura of the SPECIAL boss only (the one that drops the die; EnemyView attaches only when e.special). Own emitters
-- (not the shared dice pool), one set per boss, hung on a body-part Attachment so they follow the walk pose, plus ribbon Trails
-- that orbit the torso (driven in Step). Ramp 0/0.5/1.5 s by setting Rate in Step (called per boss from EnemyView.onFrame, no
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
local AURA_SCALE = 1 -- was 0.55 for 'aura fills the map'; the real cause was the spawn pop-in scaling emitters x1000 (fixed in EnemyView), so back to authored size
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

-- Everything except Rate is written once at Attach (the look never changes afterwards); `k` scales sizes and speeds by boss height.
local function configure(em: ParticleEmitter, l: any, k: number, tr: Logic.Tier)
	local size = l.size * k
	local env = size * (l.var or 0) -- random per-particle size spread
	em.Texture = FxCore.EMITTER_TEXTURES[l.tex]
	em.LockedToPart = l.space == "local" and not l.feet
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
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * (l.grow or (if l.hold then 0.75 else 0.5)), env),
		NumberSequenceKeypoint.new(1, size, env),
	})
	local fade = {}
	for j, key in Logic.FadeKeys(l.transparency, l.hold) do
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
	local feet: Part? -- world-space holder at the feet for ground-pool layers; follows the torso in Step
	local tr = tier()
	local emitters = {}
	for i, l in def.layers do
		local parent: Instance = att
		if l.feet then
			if feet == nil then
				local f = Instance.new("Part")
				f.Anchored, f.CanCollide, f.CanQuery, f.CanTouch = true, false, false, false
				f.Transparency, f.Size = 1, Vector3.one * 0.2
				f.Parent = fxFolder()
				feet = f
			end
			parent = feet :: Part
		end
		local em = Instance.new("ParticleEmitter")
		em.Rate = 0
		em.Enabled = false
		configure(em, l, k, tr)
		em.Parent = parent
		emitters[i] = em
	end
	local trails = {} -- orbiting ribbons: an anchored world holder per ribbon, positioned in Step
	for i = 1, Logic.TrailCount(tr) do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Transparency, part.Size = 1, Vector3.one * 0.2
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a1.Position = Vector3.new(0, 0.75 * k, 0)
		a0.Parent, a1.Parent = part, part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime, trail.MinLength, trail.FaceCamera = 0.9, 0.05, true
		trail.LightEmission, trail.LightInfluence = 0.8, 0
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.6, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		trail.Color = colorSeq(def.trail[(i - 1) % 2 + 1])
		trail.Enabled = false
		trail.Parent = part
		part.Parent = fxFolder()
		trails[i] = { part = part, trail = trail }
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
		trails = trails,
		light = light,
		feet = feet,
		feetDrop = (def.feetDrop or def.height / 2) * k,
		tier = tr,
		k = k,
		t0 = os.clock(),
		culled = false,
		maxLife = Logic.MaxLife(def),
	}
	live[e] = a
	if feet then
		feet.CFrame = CFrame.new(att.WorldPosition - Vector3.new(0, a.feetDrop, 0))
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
	for i, em in a.emitters do
		em.Rate = Logic.TierRate(d.layers[i].rate, a.tier) * ramp
		em.Enabled = not a.culled
	end
	if a.feet then
		a.feet.CFrame = CFrame.new(a.att.WorldPosition - Vector3.new(0, a.feetDrop, 0))
	end
	local n = #a.trails
	local center = a.att.WorldPosition
	for i, tr in a.trails do
		tr.part.CFrame = CFrame.new(center + Logic.TrailOffset(i, n, t, a.k, a.feetDrop, d.height))
		tr.trail.Enabled = not a.culled and ramp >= 0.25 + 0.75 * (i - 1) / n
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
		for _, tr in a.trails do
			tr.part:Destroy()
		end
		if a.feet then
			a.feet:Destroy()
		end
		return
	end
	-- the boss part is about to be destroyed: a world part at the last position keeps the fade alive
	local ghost = Instance.new("Part")
	ghost.Anchored, ghost.CanCollide, ghost.CanQuery, ghost.CanTouch = true, false, false, false
	ghost.Transparency, ghost.Size = 1, Vector3.one * 0.2
	ghost.CFrame = CFrame.new(a.att.WorldPosition)
	ghost.Parent = fxFolder()
	a.att.Parent = ghost
	for _, em in a.emitters do
		em.LockedToPart = false
		TweenService:Create(em, TweenInfo.new(FADE), { Rate = 0 }):Play()
	end
	if a.light then
		TweenService:Create(a.light, TweenInfo.new(FADE), { Brightness = 0 }):Play()
	end
	for _, tr in a.trails do -- ribbons freeze where they are and die out with their lifetime
		tr.trail.Enabled = false
		Debris:AddItem(tr.part, 1.5)
	end
	if a.feet then
		Debris:AddItem(a.feet, FADE + a.maxLife + 0.2)
	end
	task.delay(FADE, function()
		for _, em in a.emitters do
			em.Enabled = false
		end
	end)
	Debris:AddItem(ghost, FADE + a.maxLife + 0.2)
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
		n += Logic.Budget(a.def.layers, a.tier)
		trails += #a.trails
	end
	return { live = n, sets = sets, trails = trails }
end

return BossAura
