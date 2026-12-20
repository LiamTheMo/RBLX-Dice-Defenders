--!strict
-- View half of the schema-2 decal / light / badge / screen layers (curve maths: LayerFxLogic, DiceVfxLogic.toPhase
-- turns a profile layer into the key tables read here). Every builder returns Layers.Runtime { step(ms) -> done,
-- release() } or nil (pool or cap hit: the flourish is dropped, never gameplay), and everything borrowed goes back
-- through release(). Studio / client only (Instances); the headless runner cannot run these.
--   decal   pooled flat Part + Decal (Top) at the ground point of ctx.groundCf / the enemy; max MAX_DECALS live
--   light   pooled Part + PointLight (Shadows off); max MAX_LIGHTS live
--   badge   pooled BillboardGui on a carrier part: FxTex_BadgePlate plate (falls back to a flat tinted plate while the
--           texture is missing) + text (layer.text, else ctx.badgeText from a server value); max MAX_BADGES live
--   label   pooled plate-less BillboardGui TextLabel (schema "text" kind): pops, rises layer.rise studs, fades; max
--           MAX_LABELS live
--   screen  ONE shared ColorCorrection tint (<= MAX_TINT blend) + camera FOV nudge, one at a time, restored on release

local FxCore = require(script.Parent.Parent.FxCore)

local LayerFx = {}

LayerFx.MAX_DECALS = 6
LayerFx.MAX_LIGHTS = 4
LayerFx.MAX_BADGES = 4
LayerFx.MAX_LABELS = 6
local BADGE_W, BADGE_H = 110, 44
local LABEL_W, LABEL_H = 160, 64 -- plate-less text: bigger than a badge so "+50%" reads on a phone and in a 1840 px capture
local DECAL_THICK = 0.05
local BADGE_LIFT = 2.5 -- studs above the anchor

type Runtime = { step: (ms: number) -> boolean, release: () -> () }

-- Where a layer sits: die / ground / enemy / projectile (follows the enemy or projectile part each frame).
local function pointOf(layer: { [string]: any }, ctx: any, ground: boolean): () -> Vector3
	local anchor = layer.anchor
	local base: Vector3 = (if anchor == "ground" then ctx.groundCf or ctx.cf else ctx.cf).Position
	local floorY = (ctx.groundCf or ctx.cf).Position.Y
	local last = base
	return function(): Vector3
		local part = if anchor == "enemy" then ctx.enemy elseif anchor == "projectile" then ctx.part else nil
		if part ~= nil and part.Parent ~= nil then
			last = part.Position
		end
		if ground and anchor == "enemy" then
			return Vector3.new(last.X, floorY, last.Z)
		end
		return last
	end
end

local function newPartPool(build: (Part) -> (), reset: (Part) -> (), max: number)
	return FxCore.newPool(function()
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		build(p)
		return p
	end, function(p)
		reset(p)
		p.Parent = nil
	end, max)
end

local decalPool: any, lightPool: any, badgePool: any, labelPool: any

function LayerFx.decal(layer: { [string]: any }, ctx: any, k: number, reduced: boolean): Runtime?
	if decalPool == nil then
		decalPool = newPartPool(function(p)
			local d = Instance.new("Decal")
			d.Face = Enum.NormalId.Top
			d.Transparency = 1
			d.Parent = p
		end, function(p)
			(p:FindFirstChildOfClass("Decal") :: Decal).Transparency = 1
		end, LayerFx.MAX_DECALS)
	end
	local part: Part? = decalPool.borrow()
	if part == nil then
		return nil
	end
	local decal = part:FindFirstChildOfClass("Decal") :: Decal
	decal.Texture = FxCore.EMITTER_TEXTURES[layer.texture] or ""
	decal.Color3 = layer.color
	part.Parent = ctx.parent or workspace
	local point = pointOf(layer, ctx, true)
	local groundRotation = if layer.anchor == "ground" and ctx.groundCf then ctx.groundCf.Rotation else CFrame.new()
	local size = {}
	for i, key in layer.size do
		size[i] = { t = key[1], v = key[2] * k }
	end
	local tr = {}
	for i, key in FxCore.flashTransparency(reduced, layer, layer.transparency) do
		tr[i] = { t = key[1], v = key[2] }
	end
	local p: Part = part
	return {
		step = function(ms: number): boolean
			local w = math.max(FxCore.sample(size, ms), 0.05)
			p.Size = Vector3.new(w, DECAL_THICK, w * layer.aspect)
			p.CFrame = CFrame.new(point() + Vector3.new(0, DECAL_THICK, 0)) * groundRotation
			decal.Transparency = FxCore.sample(tr, ms)
			return ms >= layer.dur
		end,
		release = function()
			decalPool.release(p)
		end,
	}
end

function LayerFx.light(layer: { [string]: any }, ctx: any, k: number, reduced: boolean): Runtime?
	if lightPool == nil then
		lightPool = newPartPool(function(p)
			local l = Instance.new("PointLight")
			l.Shadows = false
			l.Enabled = false
			l.Parent = p
		end, function(p)
			(p:FindFirstChildOfClass("PointLight") :: PointLight).Enabled = false
		end, LayerFx.MAX_LIGHTS)
	end
	local part: Part? = lightPool.borrow()
	if part == nil then
		return nil
	end
	local light = part:FindFirstChildOfClass("PointLight") :: PointLight
	light.Color = layer.color
	light.Range = math.clamp(layer.range * k, 1, 60)
	part.Parent = ctx.parent or workspace
	local point = pointOf(layer, ctx, false)
	local keys = {}
	for i, key in layer.brightness do
		keys[i] = { t = key[1], v = key[2] }
	end
	local p: Part = part
	return {
		step = function(ms: number): boolean
			p.CFrame = CFrame.new(point())
			light.Brightness = FxCore.sample(keys, ms) * (if reduced then 0.6 else 1)
			light.Enabled = true
			return ms >= layer.dur
		end,
		release = function()
			lightPool.release(p)
		end,
	}
end

local function makeBadge(p: Part)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Badge"
	gui.AlwaysOnTop = false -- see makeLabel
	gui.LightInfluence = 0
	gui.MaxDistance = 250
	gui.Size = UDim2.fromOffset(BADGE_W, BADGE_H)
	gui.Adornee = p
	gui.Enabled = false
	local plate = Instance.new("ImageLabel")
	plate.Name = "Plate"
	plate.BackgroundTransparency = 1
	plate.Size = UDim2.fromScale(1, 1)
	plate.ScaleType = Enum.ScaleType.Stretch
	plate.Parent = gui
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(0.86, 0.7)
	text.Position = UDim2.fromScale(0.07, 0.15)
	text.Font = Enum.Font.GothamBlack
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeColor3 = Color3.new(0, 0, 0)
	text.Parent = gui
	gui.Parent = p
end

function LayerFx.badge(layer: { [string]: any }, ctx: any, k: number, reduced: boolean): Runtime?
	local label: string? = ctx.badgeText or layer.text
	if label == nil then
		return nil
	end
	if badgePool == nil then
		badgePool = newPartPool(makeBadge, function(p)
			(p:FindFirstChild("Badge") :: BillboardGui).Enabled = false
		end, LayerFx.MAX_BADGES)
	end
	local part: Part? = badgePool.borrow()
	if part == nil then
		return nil
	end
	local gui = part:FindFirstChild("Badge") :: BillboardGui
	local plate = gui:FindFirstChild("Plate") :: ImageLabel
	local text = gui:FindFirstChild("Text") :: TextLabel
	local image = FxCore.EMITTER_TEXTURES["FxTex_BadgePlate"]
	plate.Image = image or ""
	plate.ImageColor3 = layer.color
	-- no plate texture yet: a flat tinted plate keeps the number readable
	plate.BackgroundTransparency = if image then 1 else 0.35
	plate.BackgroundColor3 = layer.color
	text.Text = label
	part.Parent = ctx.parent or workspace
	local point = pointOf(layer, ctx, false)
	local size, tr = {}, {}
	for i, key in layer.size do
		size[i] = { t = key[1], v = key[2] }
	end
	for i, key in layer.transparency do
		tr[i] = { t = key[1], v = key[2] }
	end
	local p: Part = part
	gui.Enabled = true
	return {
		step = function(ms: number): boolean
			p.CFrame = CFrame.new(point() + Vector3.new(0, BADGE_LIFT * k, 0))
			local s = if reduced then 1 else math.max(FxCore.sample(size, ms), 0.01) -- reduced motion: no pop
			local a = FxCore.sample(tr, ms)
			gui.Size = UDim2.fromOffset(BADGE_W * s, BADGE_H * s)
			plate.ImageTransparency = a
			plate.BackgroundTransparency = if image then 1 else 0.35 + 0.65 * a
			text.TextTransparency = a
			text.TextStrokeTransparency = math.max(a, 0.5)
			return ms >= layer.dur
		end,
		release = function()
			badgePool.release(p)
		end,
	}
end

local function makeLabel(p: Part)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.AlwaysOnTop = false -- true is not drawn by Studio screen/video capture (verified); depth-tested text is lifted clear of the die
	gui.LightInfluence = 0
	gui.MaxDistance = 250
	gui.Size = UDim2.fromOffset(LABEL_W, LABEL_H)
	gui.Adornee = p
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.GothamBlack
	text.TextScaled = true
	text.TextStrokeColor3 = Color3.new(0, 0, 0)
	text.TextStrokeTransparency = 0.4
	text.Parent = gui
	gui.Parent = p
end

function LayerFx.label(layer: { [string]: any }, ctx: any, k: number, reduced: boolean): Runtime?
	local label: string? = ctx.badgeText or layer.text
	if label == nil then
		return nil
	end
	if labelPool == nil then
		labelPool = newPartPool(makeLabel, function(p)
			(p:FindFirstChild("Label") :: BillboardGui).Enabled = false
		end, LayerFx.MAX_LABELS)
	end
	local part: Part? = labelPool.borrow()
	if part == nil then
		return nil
	end
	local gui = part:FindFirstChild("Label") :: BillboardGui
	local text = gui:FindFirstChild("Text") :: TextLabel
	text.Text = label
	text.TextColor3 = layer.color
	part.Parent = ctx.parent or workspace
	local point = pointOf(layer, ctx, false)
	local size, tr = {}, {}
	for i, key in layer.size do
		size[i] = { t = key[1], v = key[2] }
	end
	for i, key in layer.transparency do
		tr[i] = { t = key[1], v = key[2] }
	end
	local p: Part = part
	gui.Enabled = true
	return {
		step = function(ms: number): boolean
			local u = math.clamp(ms / math.max(layer.dur, 1), 0, 1)
			local lift = BADGE_LIFT * k + (if reduced then 0 else layer.rise * k * u) -- reduced motion: no rise
			p.CFrame = CFrame.new(point() + Vector3.new(0, lift, 0))
			local s = if reduced then 1 else math.max(FxCore.sample(size, ms), 0.01)
			local a = FxCore.sample(tr, ms)
			gui.Size = UDim2.fromOffset(LABEL_W * s, LABEL_H * s)
			text.TextTransparency = a
			text.TextStrokeTransparency = math.max(a, 0.4)
			return ms >= layer.dur
		end,
		release = function()
			labelPool.release(p)
		end,
	}
end

-- Screen tint + nudge ------------------------------------------------------------------------------------------
local tintInstance: ColorCorrectionEffect? = nil
local screenActive = false

function LayerFx.screen(layer: { [string]: any }, _ctx: any, _k: number, reduced: boolean): Runtime?
	if screenActive or reduced then -- one at a time; reduced motion never tints or nudges (Quality drops it too)
		return nil
	end
	screenActive = true
	local cc = tintInstance
	if cc == nil or cc.Parent == nil then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "DiceVfxTint"
		cc.Enabled = false
		cc.Parent = game:GetService("Lighting")
		tintInstance = cc
	end
	local tint: ColorCorrectionEffect = cc :: ColorCorrectionEffect
	local camera = workspace.CurrentCamera
	local tintKeys, nudgeKeys = {}, {}
	for i, key in layer.tint do
		tintKeys[i] = { t = key[1], v = key[2] }
	end
	for i, key in layer.nudge do
		nudgeKeys[i] = { t = key[1], v = key[2] }
	end
	local applied = 0
	tint.Enabled = true
	return {
		step = function(ms: number): boolean
			tint.TintColor = Color3.new(1, 1, 1):Lerp(layer.color, math.min(FxCore.sample(tintKeys, ms), 0.25))
			if camera and camera.Parent ~= nil then
				local delta = FxCore.sample(nudgeKeys, ms)
				camera.FieldOfView += delta - applied -- additive: other camera code is never overwritten
				applied = delta
			end
			return ms >= layer.dur
		end,
		release = function()
			if camera and camera.Parent ~= nil then
				camera.FieldOfView -= applied
			end
			applied = 0
			tint.TintColor = Color3.new(1, 1, 1)
			tint.Enabled = false
			screenActive = false
		end,
	}
end

return LayerFx
