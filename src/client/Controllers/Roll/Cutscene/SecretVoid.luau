-- The scenes only the Secret roll has (timeline Data.SecretVoid, maths RollCutsceneLogic, particles RollFx). Client-only.
--   SecretVoid.lights(parent, centre: CFrame, S) -> lights     the lobby around the station goes dark
--       lights.set(dim, veil)   lights.destroy()  puts Lighting back
--   SecretVoid.cut(gui) -> cut                                 the line of light that splits the dark, and its two halves
--       cut.step(line, open)
--   SecretVoid.new(parent, L: CFrame, S, id?, shell, rich, count) -> void   the black sea, the eclipse and the die
--       void.centre, void.light   void.step(tau, dt)   void.destroy()
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = require(script.Parent.RollCutsceneData)
local DiceBodyAnim = require(script.Parent.Parent.Parent.Effects.Dice.DiceBodyAnim)
local DiceVisuals = require(script.Parent.Parent.Parent.Dice.Visuals)
local Display = require(ReplicatedStorage.Shared.Display)
local Effects = require(script.Parent.Parent.Parent.Effects.Dice)
local FxCore = require(script.Parent.Parent.Parent.Effects.FxCore)
local Logic = require(script.Parent.RollCutsceneLogic)
local RollOrbit = require(script.Parent.RollOrbit)

local SecretVoid = {}

local V = Data.SecretVoid
local TEX = FxCore.EMITTER_TEXTURES
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local RED = Color3.fromHex(Data.Stages[6].fx)

local function vec(v)
	return Vector3.new(v[1], v[2], v[3])
end

local function still(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
end

local function part(parent, name, size, cf, class)
	local p = Instance.new(class or "Part")
	still(p)
	p.Name, p.Size, p.CFrame = name, size, cf
	p.Material, p.Color = Enum.Material.Neon, BLACK
	p.Parent = parent
	return p
end

-- One unlit black sheet square to the camera, behind everything: it fills the view on its own. A black room round the scene
-- does not work: the engine drops a ceiling it sees edge-on, and the sky shows through.
local function backdrop(parent, S)
	return part(parent, "Dark", Vector3.new(700 * S, 700 * S, 1), CFrame.new())
end

-- Lights out ---------------------------------------------------------------------------------------------------------

function SecretVoid.lights(parent, centre, S)
	local veilSheet = backdrop(parent, S)
	local toCamera = vec(Logic.Unit((Logic.Pose("M", { 0, 0, 0 }))))
	veilSheet.CFrame = centre * CFrame.lookAt(-toCamera * V.veilBack * S, Vector3.zero)
	local saved = {
		{ Lighting, "Ambient", Lighting.Ambient },
		{ Lighting, "OutdoorAmbient", Lighting.OutdoorAmbient },
		{ Lighting, "Brightness", Lighting.Brightness },
	}
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		table.insert(saved, { air, "Density", air.Density })
	end
	local lights = {}

	function lights.set(dim, veil)
		for _, s in saved do
			s[1][s[2]] = if type(s[3]) == "number" then s[3] * dim else BLACK:Lerp(s[3], dim)
		end
		veilSheet.Transparency = veil
	end

	function lights.destroy()
		for _, s in saved do
			s[1][s[2]] = s[3]
		end
		veilSheet:Destroy()
	end

	lights.set(1, 1)
	return lights
end

-- The cut --------------------------------------------------------------------------------------------------------------

function SecretVoid.cut(gui)
	local holder = Instance.new("Frame")
	holder.Name = "Cut"
	holder.AnchorPoint, holder.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	holder.Size, holder.Rotation, holder.BackgroundTransparency = UDim2.fromScale(2, 2), V.tilt, 1
	holder.ZIndex = 2
	holder.Parent = gui
	local function bar(height, colour, z)
		local f = Instance.new("Frame")
		f.BorderSizePixel, f.BackgroundColor3, f.ZIndex = 0, colour, z
		f.AnchorPoint, f.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		f.Size = height
		f.Parent = holder
		return f
	end
	local halves, edges = {}, {}
	for k = 1, 2 do
		halves[k] = bar(UDim2.fromScale(1, 0.5), BLACK, 1)
		halves[k].AnchorPoint = Vector2.new(0.5, if k == 1 then 1 else 0)
		edges[k] = bar(UDim2.new(1, 0, 0, 5), RED, 2)
	end
	local glow, line = bar(UDim2.new(), RED, 3), bar(UDim2.new(), WHITE, 4)
	for _, f in { glow, line } do
		local fade = Instance.new("UIGradient") -- pointed ends
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = f
	end

	local cut = {}
	function cut.step(across, open)
		for k = 1, 2 do
			local y = 0.5 + (if k == 1 then -1 else 1) * open * 0.5
			halves[k].Position, edges[k].Position = UDim2.fromScale(0.5, y), UDim2.fromScale(0.5, y)
			edges[k].BackgroundTransparency = if open > 0 then open else 1
		end
		local thin = 1 - open
		line.Size = UDim2.new(0.9 * across, 0, 0, 4 * thin)
		glow.Size = UDim2.new(0.75 * across, 0, 0, 14 * thin)
		glow.BackgroundTransparency = 0.45
		line.Visible, glow.Visible = open < 0.3, open < 0.3
		holder.Visible = across > 0 and open < 1
	end
	cut.step(0, 0)
	return cut
end

-- The void -------------------------------------------------------------------------------------------------------------

-- The light a die gives off: its own hue, bright and saturated whatever the shade of its body.
local function lightOf(id)
	local info = Display.Dice[id]
	if info == nil then
		return RED
	end
	local h, s = info.Color:ToHSV()
	return Color3.fromHSV(h, math.clamp(s, 0.6, 0.85), 1)
end

function SecretVoid.new(parent, L, S, id, shellTemplate, rich, count)
	local folder = Instance.new("Folder")
	folder.Name = "SecretVoid"
	folder.Parent = parent
	local C = L + Vector3.yAxis * V.up
	local light = lightOf(id)
	local dark = backdrop(folder, S)
	local water = part(folder, "Water", Vector3.new(240, 0.4, 240) * S, C * CFrame.new(0, (V.water - 0.4) * S, -30 * S))
	dark.Transparency, water.Transparency = 1, 1 -- built early: nothing of the void shows over the lobby before its first step

	-- cards of light: beams that always face the camera
	local host = part(folder, "Lights", Vector3.one, C)
	host.Transparency = 1
	local function card(texture, white, alpha)
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = host, host
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Texture, beam.TextureMode, beam.TextureSpeed = texture, Enum.TextureMode.Stretch, 0
		beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Segments = true, 1, 0, 1
		beam.Parent = host
		return { a = a, b = b, beam = beam, white = white, alpha = alpha }
	end
	local function place(c, at, size, turn, colour, k)
		local arm = Vector3.new(math.sin(turn), math.cos(turn), 0) * size / 2 * S
		c.a.Position, c.b.Position = at * S + arm, at * S - arm
		c.beam.Width0, c.beam.Width1 = size * S, size * S
		c.beam.Color = ColorSequence.new(colour:Lerp(WHITE, c.white))
		c.beam.Transparency = NumberSequence.new(1 - c.alpha * k)
	end
	local sky = {
		{ card(TEX.FxTex_SoftGlow, 0, 0.38), 7, 0 },
		{ card(TEX.FxTex_StarBurst, 0, 0.22), 5.6, 0.1 },
		{ card(TEX.FxTex_Shockwave, 0, 0.3), 2.5, 0 },
		{ card(TEX.FxTex_RingThin, 0.7, 1), 2.2, 0 },
		{ card(TEX.FxTex_RingThin, 0.2, 0.7), 2.36, 0 },
	}
	-- the same light on the water: the glow and the ring, upside down and dimmer
	local mirror = {
		{ card(TEX.FxTex_SoftGlow, 0, 0.35), 5, 0 },
		{ card(TEX.FxTex_RingThin, 0.2, 0.4), 2.2, 0 },
	}

	-- the black die the camera fell into, and its shards
	local shell = shellTemplate:Clone()
	shell:PivotTo(C)
	shell.Parent = folder
	local shards = {}
	for i = 1, if rich then V.shards else V.shards // 2 do
		local k = 1 + 1.6 * ((i * 5) % 7) / 7
		local p = part(folder, "Shard", Vector3.new(0.7, 1.5 * k, 1.2 * k) * S, C, "WedgePart")
		p.Transparency = 1
		shards[i] = p
	end

	-- the real die: the uploaded model, held ready and shown at the break
	local model = Instance.new("Model")
	model.Name = "Die"
	local anchor = part(model, "Anchor", Vector3.one * 2 * Data.DIE_HALF * S, C)
	anchor.Transparency = 1
	model.PrimaryPart = anchor
	local meshes = {}
	model.DescendantAdded:Connect(function(p)
		if p:IsA("BasePart") then
			still(p)
			table.insert(meshes, p)
		end
	end)
	model.Parent = folder
	if Display.Dice[id] then
		DiceVisuals.Apply(anchor, id, 1, light)
	end
	local rim = Instance.new("Highlight")
	rim.DepthMode, rim.FillTransparency, rim.OutlineTransparency = Enum.HighlightDepthMode.Occluded, 1, 0
	rim.Adornee, rim.Parent = shell, folder

	local orbit = RollOrbit.new(folder, C, S * 0.9, count, rich)
	orbit.colour(light)

	local void = { centre = C, light = light, die = anchor }
	local clock, stopIdle = 0, nil

	function void.step(tau, dt)
		clock += dt
		local age = tau - V.shatter
		local broken = age >= 0
		local colour = if broken then RED:Lerp(light, Logic.QuadOut(age / 0.35)) else RED

		-- camera, shaken by the break
		local pos, aim, fov = Logic.VoidCamera(tau)
		local shake = if broken then V.shake * math.exp(-6 * age) else 0
		local jolt = Vector3.new(math.sin(tau * 71), math.sin(tau * 83 + 1), 0) * shake
		local from, to = vec(pos) + jolt, vec(aim) + jolt * 0.4
		workspace.CurrentCamera.CFrame = C * CFrame.lookAt(from * S, to * S)
		workspace.CurrentCamera.FieldOfView = fov
		workspace.CurrentCamera.Focus = C -- the engine only draws near the Focus, which stays on the character (as ShowStage)
		dark.Transparency, water.Transparency = 0, 0.45
		dark.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -(vec(pos).Magnitude + V.sky + 80) * S)

		-- the eclipse stands behind the die as the camera sees it, and flares when the die breaks
		local away = -vec(pos).Unit
		local at = away * V.sky
		local rise = Logic.Smoothstep((tau - V.open[1] + 0.1) / 1.1)
		local flare = if broken then math.exp(-3 * age) else 0
		local size = V.eclipse * (0.9 + 0.1 * rise + 0.12 * flare)
		for i, c in sky do
			place(c[1], at - away * i, size * c[2], c[3] * clock, colour, (0.25 + 0.75 * rise) * (1 - 0.25 * flare))
		end
		local below = Vector3.new(at.X, 2 * V.water - at.Y, at.Z)
		for i, c in mirror do
			place(c[1], below - away * i, size * c[2], 0, colour, rise)
		end

		-- shell, shards, die
		local spin = CFrame.Angles(math.rad(48), 0, 0) * CFrame.Angles(0, Logic.VoidSpin(tau), 0)
		local bob = CFrame.new(0, 0.5 * math.sin(clock * 1.7) * S, 0)
		local ready = #meshes > 0
		local hide = if broken then 1 else 0
		if broken and not ready then -- the model has not streamed in: its light on the plain die instead of nothing
			hide = 0
		end
		shell:PivotTo(C * bob * spin)
		for _, p in if shell:IsA("BasePart") then { shell } else shell:GetDescendants() do
			if p:IsA("BasePart") then
				p.Transparency = hide
				p.Color = if broken then colour else BLACK
				p.Material = Enum.Material.Neon -- unlit: a hole in the light
			end
		end
		model:PivotTo(C * bob * spin)
		for _, p in meshes do
			p.LocalTransparencyModifier = if broken then 0 else 1
		end
		rim.Adornee = if broken and ready then model else shell
		rim.OutlineColor = colour:Lerp(WHITE, 0.35)
		rim.FillColor = WHITE
		rim.FillTransparency = if broken then math.clamp(age / 0.45, 0.05, 1) else 1
		for i, p in shards do
			p.Transparency = if broken then math.clamp((age - 1.1) / 0.7, 0, 1) else 1
			if broken then
				local turn = i * 1.7 + 5 * (1 - math.exp(-3 * age)) + 0.5 * age
				p.CFrame = C * CFrame.new(vec(Logic.ShardAt(i, age)) * S) * CFrame.Angles(turn, turn * 0.7, i)
				p.Color = if i % 3 == 0 then colour else BLACK
			end
		end

		-- the ribbons burst out of it and keep circling
		local out = if broken then Logic.QuadOut(age / 0.7) else 0
		orbit.step(clock * 2.4, { mult = 2.4, climb = 1, spread = Logic.Lerp(0.3, 1, out), alpha = out, count = count })

		if rich and stopIdle == nil and tau >= V.crown and ready then
			local ok, _, cancel = pcall(Effects.Play, id, "idle", {
				cf = C,
				dieSize = anchor.Size.X,
				anchor = anchor,
				follow = function()
					return if anchor.Parent then CFrame.new(anchor.Position) * C.Rotation else nil -- props face the camera
				end,
				parent = folder,
				dieKey = "SecretRoll",
				context = "lobby",
				reducedMotion = false,
			})
			stopIdle = if ok and cancel then cancel else function() end
		end
	end

	function void.destroy()
		if stopIdle then
			pcall(stopIdle, "destroy")
			pcall(Effects.Forget, "SecretRoll")
		end
		pcall(DiceBodyAnim.Detach, anchor)
		folder:Destroy()
	end

	return void
end

return SecretVoid
