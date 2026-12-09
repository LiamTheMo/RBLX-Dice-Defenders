--!strict
-- Continuous boss aura. Own emitters (not the shared dice pool), one set per boss, hung on a body-part Attachment so they
-- follow the walk pose. Ramp 0/0.5/1.5 s by setting Rate in Step (called per boss from EnemyView.onFrame, no connection
-- of its own); the default -> special swap re-tweens the same emitters; culled beyond 80 studs; Release fades 0.4 s then
-- hands the emitters to a workspace folder so they outlive the boss part.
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
local AURA_SCALE = 0.55 -- owner 2026-12-08: the aura ran off the map and out of view; sizes and speeds (so the reach) x0.55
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

-- Fields that cannot be lerped (texture, space, shape, spread...) come from one phase's layer; set only when the side flips.
local function setStatic(em: ParticleEmitter, l: any, feet: boolean)
	em.Texture = FxCore.EMITTER_TEXTURES[l.tex]
	em.LockedToPart = l.space == "local" and not feet
	em.SpreadAngle = if l.spread then Vector2.new(l.spread, l.spread) else Vector2.new(180, 180)
	em.Acceleration = l.accel or Vector3.zero
	em.Drag = l.drag or 0
	em.RotSpeed = if l.rotSpeed then NumberRange.new(l.rotSpeed[1], l.rotSpeed[2]) else NumberRange.new(0)
	em.ZOffset = l.zOffset or 0
	em.Shape = Enum.ParticleEmitterShape[l.shape or "Box"]
	em.ShapeStyle = Enum.ParticleEmitterShapeStyle[l.shapeStyle or "Volume"]
	em.ShapeInOut = Enum.ParticleEmitterShapeInOut[l.shapeInOut or "Outward"]
end

-- Emitter values at blend m (0 default .. 1 special), scaled by the boss height; `ramp` multiplies the rate.
-- Everything is rewritten on the same emitters: no rebuild, no pop.
local function apply(a, m: number, ramp: number)
	local special = m >= 0.5
	for i, em in a.emitters do
		local d, s = a.def.phases.default.layers[i], a.def.phases.special.layers[i]
		if a.side[i] ~= special then
			a.side[i] = special
			setStatic(em, Logic.Pick(d, s, m), d.feet == true)
		end
		if a.mixed ~= m then
			local size = Logic.Lerp(d.size, s.size, m) * a.k
			local st = Logic.BlendStops(d, s, m)
			em.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, st[1]),
				ColorSequenceKeypoint.new(0.5, st[2]),
				ColorSequenceKeypoint.new(1, st[3]),
			})
			em.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, size * 0.5),
				NumberSequenceKeypoint.new(1, size),
			})
			em.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, Logic.Lerp(d.transparency, s.transparency, m)),
				NumberSequenceKeypoint.new(1, 1),
			})
			em.Lifetime = NumberRange.new(
				Logic.Lerp(d.lifetime[1], s.lifetime[1], m),
				Logic.Lerp(d.lifetime[2], s.lifetime[2], m)
			)
			em.LightEmission = Logic.Lerp(d.lightEmission, s.lightEmission, m)
			em.Speed = NumberRange.new(Logic.TierSpeed(Logic.Lerp(d.speed, s.speed, m), a.tier) * a.k)
			em.Squash = NumberSequence.new(Logic.Lerp(d.squash or 0, s.squash or 0, m))
		end
		em.Rate = Logic.TierRate(Logic.Lerp(d.rate, s.rate, m), a.tier) * ramp
	end
	a.mixed = m
end

function BossAura.Attach(e: any, variant: string, special: boolean?)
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
	local emitters = {}
	for i, l in def.phases.default.layers do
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
		em.Parent = parent
		emitters[i] = em
	end
	local light: PointLight? = nil
	local tr = tier()
	if def.light and tr ~= "Reduced" then
		local pl = Instance.new("PointLight")
		pl.Color, pl.Range, pl.Brightness, pl.Shadows = def.light.color, def.light.range * k, 0, false
		pl.Enabled = false
		pl.Parent = att
		light = pl
	end
	local m = if special then 1 else 0
	local a = {
		def = def,
		att = att,
		emitters = emitters,
		side = {},
		light = light,
		feet = feet,
		feetDrop = (def.feetDrop or def.height / 2) * k,
		tier = tr,
		k = k,
		t0 = os.clock(),
		mix = m,
		from = m,
		to = m,
		swapAt = 0,
		over = 0.5,
		culled = false,
		maxLife = Logic.MaxLife(def),
	}
	live[e] = a
	if feet then
		feet.CFrame = CFrame.new(att.WorldPosition - Vector3.new(0, a.feetDrop, 0))
	end
	apply(a, m, 0)
	for _, em in emitters do
		em:Emit(1) -- the aura exists on frame 1
		em.Enabled = true
	end
end

function BossAura.SetPhase(e: any, phase: string, over: number?)
	local a = live[e]
	if a then
		a.from, a.to, a.swapAt, a.over = a.mix, if phase == "special" then 1 else 0, os.clock(), over or 0.5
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
	if a.mix ~= a.to then
		a.mix = a.from + (a.to - a.from) * Logic.Mix(now - a.swapAt, a.over)
	end
	local ramp = Logic.Sample(d.ramp, now - a.t0)
	apply(a, a.mix, ramp)
	for _, em in a.emitters do
		em.Enabled = not a.culled
	end
	if a.feet then
		a.feet.CFrame = CFrame.new(a.att.WorldPosition - Vector3.new(0, a.feetDrop, 0))
	end
	local pl = a.light
	if pl then
		local b = Logic.LightLevel(d.light, a.mix, ramp)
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

function BossAura.Stats(): { live: number, sets: number }
	local n, sets = 0, 0
	for _, a in live do
		sets += 1
		n += Logic.Budget(a.def.phases.default.layers, a.tier)
	end
	return { live = n, sets = sets }
end

return BossAura
