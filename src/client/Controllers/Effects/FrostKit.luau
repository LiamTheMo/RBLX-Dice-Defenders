--!strict
-- Resources belong to one cast or persistent effect. Burst emitters must be released
-- before their anchors, then non-pooled children, then the borrowed mesh parts.
local Data = require(script.Parent.BossFxData)
local Fx = require(script.Parent.FxLib)
local Core = require(script.Parent.FxCore)
local Textures = require(script.Parent.FxTextures)
local Emitters = require(script.Parent.EmitterLayers)

local Kit = {}

-- Simultaneous boss flashes share a single additive field-of-view contribution.
-- Never restore an old camera value over a new camera controller's selection.
local pulses: { [any]: number } = {}
local view: Camera? = nil
local base, applied = 0, 0

local function setPulse(ctx: any, amount: number)
	pulses[ctx] = if amount > 0 then amount else nil
	local camera = workspace.CurrentCamera
	if view and view ~= camera and view.FieldOfView == applied then
		view.FieldOfView = base
	end
	if not camera then
		view = nil
		return
	end
	if view ~= camera or camera.FieldOfView ~= applied then
		base = camera.FieldOfView
	end
	view = camera
	local peak = 0
	for _, strength in pulses do
		peak = math.max(peak, strength)
	end
	camera.FieldOfView = base + peak
	applied = camera.FieldOfView
	if peak == 0 then
		view = nil
	end
end

function Kit.attach(ctx: any)
	local lab = ctx.lab
	local parts, cleanup, handles = {}, {}, {}
	local limits = Data.ParticleBudget[ctx.kind]
	local maxCost = if ctx.low then limits.Low else limits.Full
	local maxParts = Data.Budget[ctx.variant][ctx.kind]
	local folder = Instance.new("Folder")
	folder.Name = ctx.variant .. "_" .. ctx.kind
	folder.Parent = workspace
	ctx.folder = folder
	ctx.visible = function(layer: string)
		return not lab or ((not lab.Solo or lab.Solo == layer) and lab.Hide ~= layer)
	end
	ctx.cleanup = function(fn: () -> ())
		table.insert(cleanup, fn)
	end
	ctx.own = function(inst: Instance)
		ctx.cleanup(function()
			inst:Destroy()
		end)
		return inst
	end
	ctx.texture = function(key: string)
		local asset = Textures[key]
		return if asset and asset.Texture then asset.Texture else ""
	end

	ctx.mesh = function(layer: string, key: string, color: Color3, material: Enum.Material)
		if not ctx.visible(layer) or #parts >= maxParts then
			return nil
		end
		local entry = Fx.Meshes[key]
		local part: BasePart? = if entry then Fx.Part(key) else nil
		if not part then
			-- Templates can still be streaming on the first cast. Retain the
			-- marker and footprint without waiting on a network request.
			local proxy = Instance.new("Part")
			proxy.Name = key
			proxy.Anchored, proxy.CanCollide, proxy.CanTouch, proxy.CanQuery, proxy.CastShadow =
				true, false, false, false, false
			proxy.Size = if entry then entry.Size else Vector3.one
			part = proxy
		end
		part.Transparency = 1
		part.Color, part.Material = color, material
		part:SetAttribute("Layer", layer)
		part.Parent = folder
		table.insert(parts, part)
		return part
	end

	ctx.label = function(layer: string, adornee: BasePart)
		if not ctx.visible(layer) or not adornee then
			return nil
		end
		local gui = Instance.new("BillboardGui")
		gui.Name = "PillarCounter"
		gui.Adornee = adornee
		gui.AlwaysOnTop = true
		gui.Size = UDim2.new(1.2, 8, 0.85, 7)
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.TextColor3 = Data.Palette.BlizzardShaman.Numeral
		label.TextStrokeColor3 = Data.Palette.BlizzardShaman.Counter
		label.TextStrokeTransparency = 0.1
		label.Font = Enum.Font.GothamBold
		label.Text = ("Hits %d/10"):format(ctx.state.Hits)
		label.Parent = gui
		gui.Parent = folder
		return label
	end

	local pulseAt, strength = 0, 0
	local tint: ColorCorrectionEffect? = nil
	ctx.pulse = function(power: number)
		if ctx.low or not ctx.visible("Pulse") then
			return
		end
		if not tint then
			tint = Instance.new("ColorCorrectionEffect")
			tint.Name = "FrostContact"
			tint.Parent = workspace.CurrentCamera
		end
		pulseAt, strength = ctx.age(), math.clamp(power, 0, 1)
	end
	local function stopPulse()
		if tint then
			tint:Destroy()
			tint = nil
			setPulse(ctx, 0)
		end
	end
	ctx.stepPulse = function(t: number)
		if not tint then
			return
		end
		local u = math.clamp((t - pulseAt) / 0.16, 0, 1)
		if u >= 1 then
			stopPulse()
			return
		end
		local power = strength * (1 - u) ^ 3
		tint.TintColor = Color3.new(1 - 0.12 * power, 1 - 0.03 * power, 1)
		tint.Brightness = 0.035 * power
		setPulse(ctx, 0.8 * power)
	end

	ctx.emit = function(name: string, cf: CFrame, layers: { any }, anchor: BasePart?)
		if not ctx.visible(name) then
			return nil
		end
		local remaining, capacity = maxCost, limits.Handles
		for i = #handles, 1, -1 do
			local active = handles[i]
			if active.handle.isDone() then
				table.remove(handles, i)
			else
				remaining -= active.cost
				capacity -= active.count
			end
		end
		local kept, cost = {}, 0
		local tier = if ctx.low then "Low" else "High"
		for _, layer in layers do
			if #kept >= capacity then
				break
			end
			if Core.validateLayer(layer) or Emitters.validateExtras(layer) then
				continue
			end
			local burst = Core.scaleCount(tier, ctx.reduced, layer, layer.burst or 0)
			local rate = Core.scaleCount(tier, ctx.reduced, layer, layer.rate or 0)
			local amount = Core.layerLive(layer, burst, rate)
			if amount > 0 and cost + amount <= math.min(remaining, Core.LIVE_PER_EFFECT) then
				cost += amount
				table.insert(kept, layer)
			end
		end
		local handle = Emitters.Play(kept, cf, ctx.reduced, 1, anchor, "Boss", lab, ctx.mult)
		if handle then
			table.insert(handles, { handle = handle, cost = cost, count = #kept })
		end
		return handle
	end

	ctx.release = function()
		stopPulse()
		for _, entry in handles do
			entry.handle.cancel()
		end
		for i = #cleanup, 1, -1 do
			local ok, err = pcall(cleanup[i])
			if not ok then
				warn("[FrostKit] " .. tostring(err))
			end
		end
		for _, part in parts do
			if part:IsA("MeshPart") then
				part:ClearAllChildren()
				part:SetAttribute("Layer", nil)
				part.TextureID = ""
				Fx.Release(part)
			end
		end
		folder:Destroy()
	end
end

return Kit
