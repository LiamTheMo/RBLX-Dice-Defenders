-- Boss-die drop cutscene director. Client-only presentation: the drop is already in State.Loot (the server rolled it and,
-- in Solo, paused its own clock for DropCutscene.TOTAL); nothing here reads or changes a reward, damage or any server state.
--
--   DropCutscene.Start(id)     id in DropCutscene.IDS (M03 / M04 / M05). One run at a time; a second call while one runs is
--                              queued (max MAX_QUEUE) and plays after it. Unknown ids are ignored.
--   DropCutscene.Abort()       restore everything now, drop the queue; idempotent.
--   DropCutscene.IsActive()    true while a run (or its black overlay) is alive.
-- Debug (command bar / admin, no match needed):  DropCutscene.Play(id, { reduced = bool? })  DropCutscene.Stop()
--   DropCutscene.State() -> { phase, t, showT, queued }
--
-- Flow: black fades in (FADE_IN) -> the world is hidden (other ScreenGuis off, CoreGui off, controls off, camera taken) and a
-- clones-only stage far above the arena is built while it is black -> cut to the stage at t 0.6 (CUT_LIFT) -> SHOW timeline
-- (Shared/DropCutscene EVENTS, 9.0 s in all) -> black rises (fade_out), everything is restored at 8.6 -> black lifts over FADE_OUT.
-- Lab hook: Play(id, { t0 = clockSeconds, speed = 1, freeze = true }) shows one frame of the timeline at t0; Scrub(t) moves it. Every path out (done, abort, error, watchdog TOTAL + 2 s,
-- menu, camera swap, match over) goes through finish(), which restores the camera, controls, GUIs, emitters and stage.

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Audio = require(script.Parent.DropCutsceneAudio)
local Data = require(script.Parent.DropCutsceneData)
local FxCore = require(script.Parent.Parent.Parent.Effects.FxCore)
local Logic = require(script.Parent.DropCutsceneLogic)
local NetClient = require(script.Parent.Parent.Parent.NetClient)
local RollMusicDuck = require(script.Parent.Parent.Parent.Roll.Cutscene.RollMusicDuck)
local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic)
local Timing = require(ReplicatedStorage.Shared.DropCutscene)

local DropCutscene = {}
DropCutscene.IDS = Timing.IDS
DropCutscene.TOTAL = Timing.TOTAL
DropCutscene.MAX_QUEUE = 3

local STEP_NAME = "DropCutscene"
local S = Data.Stage

local run = nil -- the active run, nil when idle
local queue = {} -- ids waiting for the active run to end
local controlsOff = 0 -- counter so overlapping or aborted runs never leave controls off

local function try(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[DropCutscene] " .. tostring(err))
	end
	return ok
end

local function parts(inst: Instance): { BasePart }
	local list = {}
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end

-- Takes the display model clone down to plain anchored geometry: no scripts, lights, particles or decals of its own.
local function sanitize(model: Instance)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		elseif d:IsA("LuaSourceContainer") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Sound") then
			d:Destroy()
		end
	end
end

-- Hide / restore the world -----------------------------------------------------------------------------------------

local function setCoreGui(r, hidden: boolean)
	if hidden then
		r.core = {}
		for _, t in Enum.CoreGuiType:GetEnumItems() do
			if t ~= Enum.CoreGuiType.All and StarterGui:GetCoreGuiEnabled(t) then
				table.insert(r.core, t)
			end
		end
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	elseif r.core then
		for _, t in r.core do
			StarterGui:SetCoreGuiEnabled(t, true)
		end
		r.core = nil
	end
end

-- The Roblox topbar icons are not CoreGui-hidable on every client: SetCore TopbarEnabled covers them.
local function setTopbar(r, hidden: boolean)
	if hidden then
		r.topbar = pcall(StarterGui.SetCore, StarterGui, "TopbarEnabled", false)
	elseif r.topbar then
		r.topbar = nil
		pcall(StarterGui.SetCore, StarterGui, "TopbarEnabled", true)
	end
end

local function setControls(r, off: boolean)
	if off == (r.controls ~= nil) then
		return
	end
	if off then
		local ps = Players.LocalPlayer:FindFirstChild("PlayerScripts")
		local module = ps and ps:FindFirstChild("PlayerModule")
		if module == nil then
			return
		end
		local controls = require(module):GetControls()
		r.controls = controls
		controlsOff += 1
		controls:Disable()
	else
		local controls = r.controls
		r.controls = nil
		controlsOff = math.max(controlsOff - 1, 0)
		if controlsOff == 0 then
			controls:Enable()
		end
	end
end

local function setGuis(r, hidden: boolean)
	if hidden then
		r.guis = {}
		local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local children = if pg then pg:GetChildren() else {}
		for _, g in children do
			if g:IsA("ScreenGui") and g ~= r.gui and g.Enabled then
				g.Enabled = false
				table.insert(r.guis, g)
			end
		end
	elseif r.guis then
		for _, g in r.guis do
			if g.Parent then
				g.Enabled = true
			end
		end
		r.guis = nil
	end
end

-- Lighting: the live place's daylight (Atmosphere haze, sky, sun rays, grading) must not wash the stage; the old values are
-- kept in r.lit and written back exactly by restore().
local FLASH_WHITE = Color3.fromRGB(255, 248, 228)
local VOID_AMBIENT = Color3.fromRGB(116, 110, 124) -- near-neutral fill: the boss's steel stays grey and its cape maroon (a lilac fill tinted both); Neon stage parts ignore it
local OVERRIDES = {
	{ "Atmosphere", { Density = 0, Haze = 0, Glare = 0, Offset = 0 } },
	{ "SunRaysEffect", { Enabled = false } },
	{ "ColorCorrectionEffect", { Enabled = false } },
	{ "DepthOfFieldEffect", { Enabled = false } },
	{ "BloomEffect", { Enabled = false } }, -- the live place's bloom turned the stage into a lit wash; the cutscene adds its own pulse
}

local function setLighting(r, on: boolean)
	if on then
		r.lit = {}
		local function set(inst: any, prop: string, value: any)
			table.insert(r.lit, { inst, prop, inst[prop] })
			inst[prop] = value
		end
		set(game.Lighting, "Ambient", VOID_AMBIENT)
		set(game.Lighting, "OutdoorAmbient", VOID_AMBIENT)
		set(game.Lighting, "ExposureCompensation", 0)
		-- the live place's daylight (Brightness 3 + sky environment light) blew the boss out to a yellow wash: keep only a faint sun
		set(game.Lighting, "Brightness", S.sunBrightness)
		set(game.Lighting, "EnvironmentDiffuseScale", S.envDiffuse)
		set(game.Lighting, "EnvironmentSpecularScale", S.envSpecular)
		for _, o in OVERRIDES do
			for _, inst in game.Lighting:GetChildren() do
				if inst.ClassName == o[1] then
					for prop, value in o[2] do
						set(inst, prop, value)
					end
				end
			end
		end
	elseif r.lit then
		for i = #r.lit, 1, -1 do
			local e = r.lit[i]
			if e[1].Parent then
				pcall(function()
					e[1][e[2]] = e[3]
				end)
			end
		end
		r.lit = nil
	end
end

-- Puts the world back (emitters, camera, controls, CoreGui, GUIs, lighting, stage). Idempotent; each step isolated.
local function restore(r)
	if r.restored then
		return
	end
	r.restored = true
	try(RollMusicDuck.Restore) -- idempotent
	try(setLighting, r, false) -- writes every Lighting value back exactly as startShow found it
	for _, inst in r.post or {} do
		try(inst.Destroy, inst) -- the burst tint and bloom are ours: destroyed, nothing of the live Lighting touched
	end
	r.post = nil
	for _, h in r.fx do
		try(h.cancel)
	end
	table.clear(r.fx)
	if r.saved then
		try(function()
			local cam = workspace.CurrentCamera
			cam.CameraType = r.saved.type
			if r.saved.subject and r.saved.subject.Parent then
				cam.CameraSubject = r.saved.subject
			end
			cam.CFrame = r.saved.cframe
			cam.FieldOfView = r.saved.fov
			cam.Focus = r.saved.focus
		end)
	end
	try(setControls, r, false)
	try(setTopbar, r, false)
	try(setCoreGui, r, false)
	try(setGuis, r, false)
	if r.stage then
		try(r.stage.Destroy, r.stage)
	end
end

local function startNext()
	local id = table.remove(queue, 1)
	if id then
		DropCutscene.Start(id)
	end
end

local function finish(r, reason: string?)
	if r.finished then
		return
	end
	r.finished = true
	if reason then
		warn("[DropCutscene] abort: " .. reason)
		table.clear(queue) -- an interrupted run drops what was waiting behind it
	end
	restore(r)
	if r.audio then
		try(r.audio.Stop, r.audio) -- every cue stops with a short fade, whatever ended the run
	end
	try(RunService.UnbindFromRenderStep, RunService, STEP_NAME)
	for _, c in r.conns do
		c:Disconnect()
	end
	table.clear(r.conns)
	if r.gui then
		r.gui:Destroy()
	end
	if run == r then
		run = nil
		if reason == nil then
			task.defer(startNext)
		end
	end
end

-- Stage ------------------------------------------------------------------------------------------------------------

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon -- lit by nothing: the colour is exactly what is authored
	p.Color = color
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

local function lightAt(parent: Instance, name: string, pos: Vector3, color: Color3, range: number): PointLight
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.new(pos)
	part.Parent = parent
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Shadows = false
	light.Brightness = 0
	light.Parent = part
	return light
end

local function rimHighlight(parent: Instance, adornee: Instance, color: Color3, outline: number): Highlight
	local h = Instance.new("Highlight")
	h.Adornee = adornee
	h.FillTransparency = 1 -- a thin outline only: the model keeps its own colours
	h.OutlineColor = color
	h.OutlineTransparency = outline
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = parent
	return h
end

-- Part-name patterns removed from the boss clone on the stage (the storyboard panels frame the boss from the chest up, and no held props).
local HIDE_BELOW = {
	GoblinKing = {
		"Throne",
		"^GoblinKing_Leg",
		"^GoblinKing_Foot",
		"Ankle",
		"Belly_Cloth",
		"Belt_",
		"Hem",
		"Tail",
		"Scepter",
	},
	CursedKing = {
		"Boot",
		"Shin",
		"Thigh",
		"Pelvis",
		"Tasset",
		"Tabard",
		"CapeC",
		"Scepter",
		"Belt",
		"Buckle",
		"StoneCracks", -- the black bar decals on the chest
		"CapeTrim",
		"CapeA",
		"CapeB",
		"PauldronPlates",
	},
	CourtJester = { "_Leg", "_Shin", "_Foot", "Hips_", "HandR_Gold", "HandR_StarGem", "HandR_Wood" },
}

-- Arms of the stage clone, posed to reach at the camera (panel 3: big hands toward the viewer): the shoulder joint part, which side
-- of the body, the part patterns that swing with the arm and the ones that are the hand (made bigger by Tune handScale).
local ARMS = {
	GoblinKing = {
		{ shoulder = "J_ArmL", side = -1, parts = { "^GoblinKing_Arm_L_" }, hands = { "Arm_L_Hand" }, up = 0.5 },
		{ shoulder = "J_ArmR", side = 1, parts = { "^GoblinKing_Arm_R_" }, hands = { "Arm_R_Fist" }, up = 0.5 },
	},
	CursedKing = {
		{ shoulder = "J_ArmL", side = -1, parts = { "UpperArmL", "ForearmFistL" }, hands = { "ForearmFistL" } },
		{
			shoulder = "J_ArmR",
			side = 1,
			parts = { "UpperArmR", "ForearmFistR", "FistR" },
			hands = { "FistR", "ForearmFistR" },
		},
	},
	CourtJester = {
		{ shoulder = "J_ArmL", side = -1, parts = { "^CourtJester_ArmL_", "HandL_Glove" }, hands = { "HandL_Glove" } },
		{ shoulder = "J_ArmR", side = 1, parts = { "^CourtJester_ArmR_", "HandR_Glove" }, hands = { "HandR_Glove" } },
	},
}

-- Colour grade of the stage boss only (value / saturation multipliers per part-name pattern, over Tune bossVal / bossSat):
-- the model's palette reads hotter than the storyboard's (CursedKing cape hot magenta vs maroon).
local GRADE = {
	-- storyboard panel 3: the hat lobe and trim read orange, not pale yellow (the gold is overexposed under the key light)
	CourtJester = {
		{ "Gold", 0.9, 1.25 },
		{ "HatLobeR_Lobe", 0.75, 0.8 },
		{ "Collar", 0.8, 1 },
		{ "Glove", 0.78, 1.4 },
		{ "Mask", 0.8, 1.4 },
	}, -- the purple lobe reads violet (#6A2C9A), not pink-magenta
	CursedKing = {
		{ "Cape", 0.55, 0.95 },
		{ "Tabard", 0.6, 0.9 },
		{ "Fist", 0.55, 0.5 },
		{ "UpperArm", 0.6, 0.5 },
		{ "Chest", 0.7, 0.1 },
		{ "Pauldron", 0.65, 0.5 },
		{ "CrownGold", 0.85, 0.7 }, -- grey-ochre crown, not salmon
		{ "EarKnobs", 0.85, 0.7 },
		{ "GoldTorso", 0.7, 0.6 },
	},
	-- storyboard: olive skin (the model's lime #92B82A reads as a flat wash), maroon cape, cream ermine
	GoblinKing = {
		{ "Skin_", 0.72, 0.8 },
		{ "Arm_", 0.72, 0.8 },
		{ "Cape_Outer", 0.62, 0.9 },
		{ "Cape_Lining", 0.8, 1 },
		{ "Ermine", 0.8, 0.6 },
		{ "Skin_Torso", 0.7, 1 },
		{ "Belly", 0.7, 1 },
		{ "Crown_", 0.85, 1 },
	},
}

local function matches(name: string, pats: { string }): boolean
	for _, pat in pats do
		if name:find(pat) then
			return true
		end
	end
	return false
end

-- Rigidly swings each arm about its shoulder so shoulder -> hand points forward (toward the camera, slightly outward and up), then
-- pushes the hands further along that line and scales them up. Stage clone parts only (anchored): the model file is never touched.
local function reachArms(ghost: Model, arms: any, handScale: number, reach: number, aim: any?)
	local frame = ghost:GetPivot()
	for _, a in arms do
		local shoulder = ghost:FindFirstChild(a.shoulder, true)
		local group, hands, hc = {}, {}, Vector3.zero
		for _, p in parts(ghost) do
			if matches(p.Name, a.parts) then
				table.insert(group, p)
			end
			if matches(p.Name, a.hands) then
				table.insert(hands, p)
				hc += p.Position
			end
		end
		if shoulder and #hands > 0 then
			local pivot = (shoulder :: BasePart).Position
			local v = (hc / #hands - pivot)
			local dir = if aim and aim[a.side] then aim[a.side] else Vector3.new(a.side * 0.3, a.up or 0.12, -1) -- Tune armAim: per-arm asymmetry
			local w = frame:VectorToWorldSpace(dir).Unit
			local axis = v.Unit:Cross(w)
			local rot = if axis.Magnitude > 1e-4
				then CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(v.Unit:Dot(w), -1, 1)))
				else CFrame.identity
			for _, p in group do
				local cf = p.CFrame
				p.CFrame = CFrame.new(pivot + rot:VectorToWorldSpace(cf.Position - pivot))
					* (rot.Rotation * cf.Rotation)
			end
			for _, p in hands do
				p.Size *= handScale
				p.CFrame += w * (v.Magnitude * reach)
			end
		end
	end
end

-- A per-cutscene director lever (Data.Tune[id]) over its Data.Stage default.
local function tune(r, key: string): number
	local t = Data.Tune[r.id]
	local v = if t then t[key] else nil
	return if v ~= nil then v else S[key]
end

-- Tune holdRing { {size, tilt, spin, color} }: director-drawn swirl rings (flat parts with a thick ring image, not particles) round the
-- die through the hold; they carry the swirl past the particle limit and are faded to ~30% by 9.0 (the stage is destroyed at restore).
local function makeRing(r, def)
	local part = Instance.new("Part")
	part.Name = "HoldRing"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	local fit = if def.image then 0.7 else 1 -- a rotated square image must stay inside its canvas: no clipped corners
	part.Size = Vector3.new(def.size / fit, 0.05, def.size / fit)
	part.Parent = r.stage
	local labels = {}
	for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.LightInfluence, g.AlwaysOnTop, g.CanvasSize = face, 0, false, Vector2.new(512, 512)
		g.Parent = part
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(fit, fit)
		img.Image = FxCore.EMITTER_TEXTURES[def.image or "FxTex_RingThick"]
		img.ImageColor3 = def.color
		img.AnchorPoint, img.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		img.Parent = g
		table.insert(labels, img)
		if def.edge then -- the bright edge line of the band
			local edge = img:Clone()
			edge.Image = FxCore.EMITTER_TEXTURES.FxTex_RingThin or edge.Image
			edge.ImageColor3 = Color3.new(1, 1, 1)
			edge.Parent = g
			table.insert(labels, edge)
		end
	end
	return { part = part, labels = labels, def = def }
end

local function ramp01(t: number, a: number, b: number): number
	local x = math.clamp((t - a) / math.max(b - a, 1e-6), 0, 1)
	return x * x * (3 - 2 * x)
end

local function dieModel(id: string): Model?
	local folder = ReplicatedStorage:FindFirstChild("DiceModels")
	local m = folder and folder:FindFirstChild(id .. "_1")
	return if m and m:IsA("Model") then m else nil
end

local function bossModel(name: string?): Model?
	local folder = ReplicatedStorage:FindFirstChild("EnemyModels")
	local m = name and folder and folder:FindFirstChild(name)
	return if m and m:IsA("Model") then m else nil
end

-- Clones the die template onto the stage (once it has replicated); dieReady flips when its meshes and texture are loaded.
-- The die is posed like its icon: yaw about world up, then lean toward the camera (Data.Cutscenes[id].heroYaw / heroPitch).
local function addDie(r)
	local template = dieModel(r.id)
	if template == nil or r.stage == nil then
		r.dieReady = false
		return
	end
	local die = template:Clone()
	sanitize(die)
	die.Name = "Die"
	die.Parent = r.stage
	die:ScaleTo(S.dieScale)
	for _, p in parts(die) do -- Tune recolor { [name suffix] = Color3 }: the stage copy only (M03 violet pips and gems, not magenta)
		for suffix, col in (Data.Tune[r.id] or {}).recolor or {} do
			if p.Name:find(suffix .. "$") then
				p.Color = col
				if p:IsA("MeshPart") and p.TextureID ~= "" then -- Color is ignored under a TextureID: tint through a SurfaceAppearance instead
					local sa = Instance.new("SurfaceAppearance")
					-- only a plugin may write ColorMap: a game script keeps the texture and lets the part Color tint it (measured: Color multiplies a TextureID mesh)
					if pcall(function()
						sa.ColorMap = p.TextureID
					end) then
						sa.Color = col
						sa.Parent = p
					end
				end
			end
		end
	end
	local dim = tune(r, "bodyDim")
	if dim ~= 1 then -- the lit body reads navy-lilac under the reveal light: darken the body part (the lit parts keep their colour)
		for _, p in parts(die) do
			if p.Name:find("_Body$") then
				p.Color = p.Color:Lerp(Color3.new(), 1 - dim)
			end
		end
	end
	local rest = S.origin + Vector3.new(0, S.dieY, 0)
	r.dieRot = CFrame.Angles(math.rad(r.cfg.heroPitch), math.rad(r.cfg.heroYaw), 0)
	die:PivotTo(CFrame.new(rest) * r.dieRot)
	r.dieHl = rimHighlight(r.stage, die, r.cfg.glow:Lerp(Color3.new(1, 1, 1), 0.3), 0.3)
	r.die = die
	if r.cfg.dieSil then -- a stage-only black copy for the silhouette phase (the template and the real die are never touched)
		local sil = die:Clone()
		sil.Name = "DieSilhouette"
		local glowLit = r.cfg.glow:Lerp(Color3.new(1, 1, 1), 0.25)
		for _, d in sil:GetDescendants() do
			if d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("Texture") then
				d:Destroy()
			elseif
				d:IsA("BasePart")
				and (Data.Tune[r.id] or {}).silNoWolf
				and not (
					d.Name:find("Body")
					or d.Name:find("Pip")
					or d.Name:find("Trim")
					or d.Name:find("Gem")
					or (d.Name:find("Wolf") and not (Data.Tune[r.id] or {}).silBare) -- silBare: a bare cube, no coil
				)
			then
				d:Destroy() -- Tune silNoWolf (M03): the silhouette is the cube and its black coil; no nose / eyes (they read as a face)
			elseif d:IsA("BasePart") then
				-- Neon = unlit: a flat black shape; only the eyes and pips glow in the palette colour (storyboard panel 4)
				local tn = Data.Tune[r.id]
				local pipsLit = not (tn and tn.silPips == 0) -- M04: pips stay black, one dragon eye glows (clean outline)
				local lit = (pipsLit and d.Name:find("Pip")) or (d.Name:find("Eye") and tune(r, "silEyes") > 0) -- panel 4: two pips, no dragon eyes
				local trimCol = if tn then tn.silTrim else nil -- M03: the cube's edge frame in dark violet, so the top plane and corners read
				d.Color = if lit
					then r.cfg.glow:Lerp(Color3.new(), (Data.Tune[r.id] or {}).silPipDim or 0)
					elseif trimCol and d.Name:find("Trim") then trimCol
					else Color3.fromRGB(2, 1, 3)
				d.Material, d.Reflectance = Enum.Material.Neon, 0
				if d:IsA("MeshPart") then
					d.TextureID = ""
				end
			end
		end
		sil.Parent = r.stage
		r.dieSil = sil
		r.silHl = rimHighlight(r.stage, sil, glowLit, (Data.Tune[r.id] or {}).silRim or 0)
		-- the rim glow: a bigger palette-coloured copy pushed back along the view ray so only its edge shows around the black shape
		-- (placed every frame by updateShow); a copy at the same depth showed through as a filled face
		local shell = sil:Clone()
		shell.Name = "DieRim"
		for _, d in shell:GetDescendants() do
			if d:IsA("BasePart") then
				d.Color = glowLit
			end
		end
		shell.Parent = r.stage
		r.dieRim = shell
		r.dieBase, r.silBase, r.rimBase = {}, {}, {}
		for _, p in parts(die) do
			r.dieBase[p] = p.Transparency
		end
		for _, p in parts(sil) do
			r.silBase[p] = p.Transparency
		end
		for _, p in parts(shell) do
			r.rimBase[p] = p.Transparency
			p.Transparency = 1
		end
	end
	task.spawn(function() -- meshes and the baked top texture arrive asynchronously: do not show a bare body
		pcall(ContentProvider.PreloadAsync, ContentProvider, { die })
		r.dieReady = true
	end)
end

local function buildStage(r)
	local cfg = r.cfg
	local o = S.origin
	local stage = Instance.new("Folder")
	stage.Name = "DropCutsceneStage"
	r.stage = stage
	stage.Parent = workspace
	-- A near-black coloured void: six sealed walls, one colour, so no sky, horizon or floor seam can show at any angle.
	local c = cfg.void
	-- The void floor sits far below the ground glow (floorY is only the emitters' ground anchor): a floor part at the ground cut every
	-- particle crossing it with a hard horizontal edge. Walls reach down to it so nothing else shows below.
	block(stage, "Wall", Vector3.new(260, 240, 2), CFrame.new(o + Vector3.new(0, -10, -130)), c)
	block(stage, "Floor", Vector3.new(260, 1, 200), CFrame.new(o + Vector3.new(0, -130.5, -30)), c)
	block(stage, "Ceiling", Vector3.new(260, 2, 200), CFrame.new(o + Vector3.new(0, 110, -30)), c)
	block(stage, "Back", Vector3.new(260, 240, 2), CFrame.new(o + Vector3.new(0, -10, 70)), c)
	block(stage, "Left", Vector3.new(2, 240, 200), CFrame.new(o + Vector3.new(-130, -10, -30)), c)
	block(stage, "Right", Vector3.new(2, 240, 200), CFrame.new(o + Vector3.new(130, -10, -30)), c)
	-- No floor disc, pools, haze or light column: the ground glow is the Boss modules' particles only (panels: a glowing ring on a dark floor).
	-- key light from the camera side (the die and the boss show their own colours), rim lights at the boss's flanks
	r.key = lightAt(stage, "KeyLight", o + Vector3.new(-14, 24, 30), Color3.fromRGB(255, 244, 236), 90)
	r.key.Brightness = S.keyLight * tune(r, "keyMul")

	addDie(r)

	local boss = bossModel(cfg.boss)
	if boss then
		local ghost = boss:Clone()
		sanitize(ghost)
		r.ghostBase, r.ghostColor = {}, {} -- the real model: every part keeps its material, mesh and texture; only Transparency / a dimmed Color move
		for _, p in parts(ghost) do
			r.ghostBase[p] = p.Transparency
			r.ghostColor[p] = p.Color
			p.Transparency = 1
		end
		ghost.Name = "BossGhost"
		ghost.Parent = stage
		local lo, hi = math.huge, -math.huge -- height of the visible parts only: a hidden joint or stray part must not rescale the boss
		for p, tr in r.ghostBase do
			if tr < 1 and p:IsA("BasePart") then
				local h = p.Size.Y / 2 * math.abs(p.CFrame.UpVector.Y)
					+ (p.Size.X / 2) * math.abs(p.CFrame.RightVector.Y)
					+ (p.Size.Z / 2) * math.abs(p.CFrame.LookVector.Y)
				lo, hi = math.min(lo, p.Position.Y - h), math.max(hi, p.Position.Y + h)
			end
		end
		local size = { Y = if hi > lo then hi - lo else select(2, ghost:GetBoundingBox()).Y }
		local bp = cfg.bossPose or S -- a cutscene may place its boss (bossHeight / bossBehind / bossUp / bossLean)
		ghost:ScaleTo(bp.bossHeight / math.max(size.Y, 0.1))
		local target = o + Vector3.new(0, S.dieY + S.rise + bp.bossUp, -bp.bossBehind)
		local lean = math.rad(bp.bossLean)
		-- the model's front is -Z (its eyes and nose sit at -Z): aim that at the camera, leaning back so the face looks up at it
		ghost:PivotTo(CFrame.lookAt(target, target + Vector3.new(0, math.sin(lean), math.cos(lean))))
		-- centre on the model's pivot (its body), not the bounding box: a raised mace or staff drags the box off to one side
		local box = ghost:GetBoundingBox()
		local pv = ghost:GetPivot().Position
		ghost:PivotTo(ghost:GetPivot() + Vector3.new(target.X - pv.X, target.Y - box.Position.Y, target.Z - pv.Z))
		for _, pat in HIDE_BELOW[cfg.boss] or {} do -- panels show chest-up: drop the throne / legs / base pieces of the stage clone only
			for p in r.ghostBase do
				if p.Name:find(pat) then
					r.ghostBase[p] = nil
					p:Destroy()
				end
			end
		end
		if ARMS[cfg.boss] then
			reachArms(ghost, ARMS[cfg.boss], tune(r, "handScale"), tune(r, "handReach"), (Data.Tune[r.id] or {}).armAim)
		end
		local bVal, bSat = tune(r, "bossVal"), tune(r, "bossSat")
		for p in r.ghostColor do -- the grade is baked into the colours the dimming path starts from
			local h, sat, val = r.ghostColor[p]:ToHSV()
			local gv, gs = bVal, bSat
			for _, g in GRADE[cfg.boss] or {} do
				if p.Name:find(g[1]) then
					gv, gs = gv * g[2], gs * g[3]
				end
			end
			if p.Material ~= Enum.Material.Neon then
				r.ghostColor[p] = Color3.fromHSV(h, math.clamp(sat * gs, 0, 1), math.clamp(val * gv, 0, 1))
			end
		end
		local look = (Data.Tune[r.id] or {}).bossLook -- Tune bossLook (M05): cutscene-only look of the stage clone
		if look then
			for _, pat in look.drop do
				for p in r.ghostBase do
					if p.Name:find(pat) then
						r.ghostBase[p], r.ghostColor[p] = nil, nil
						p:Destroy()
					end
				end
			end
			for p in r.ghostColor do
				for pat, hexCol in look.color do
					if p.Name:find(pat) and p.Material ~= Enum.Material.Neon then
						r.ghostColor[p] = Color3.fromHex(hexCol)
					end
				end
			end
			for p in r.ghostColor do -- Tune bossLook.scale: reshape masses (about their centre)
				for pat, k in look.scale or {} do
					if p.Name:find(pat) then
						p.Size *= k
					end
				end
			end
			local front = ghost:GetPivot().LookVector
			for _, p in parts(ghost) do -- separated claws: a few small bone wedges fanned across each hand
				if p.Name:find("Arm_L_Hand") or p.Name:find("Arm_R_Fist") then
					local hs = math.max(p.Size.X, p.Size.Y, p.Size.Z)
					local right = front:Cross(Vector3.yAxis).Unit
					for i = 1, look.claws do
						local off = (i - (look.claws + 1) / 2) * hs * 0.2
						local pos = p.Position + front * (hs * 0.12) + right * off + Vector3.yAxis * (hs * 0.22)
						local c = Instance.new("WedgePart")
						c.Name = "Claw"
						c.Size = Vector3.new(hs * 0.14, hs * 0.14, hs * 0.2)
						c.CFrame = CFrame.lookAt(pos, pos + front * 0.6 + Vector3.yAxis * 0.8 - right * off * 0.08)
						c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow =
							true, false, false, false, false
						c.Material = Enum.Material.SmoothPlastic
						c.Transparency = 1
						c.Parent = ghost
						r.ghostBase[c], r.ghostColor[c] = 0, Color3.fromHex(look.clawColor or "#E8DCC0")
					end
					for i = 1, if look.shade then 3 else 0 do -- Tune bossLook.shade: dark lines separating the fingers
						local lx = (i - 2) * hs * 0.24
						local pos = p.Position + front * (hs * 0.52) + right * lx + Vector3.yAxis * (hs * 0.12)
						local c = Instance.new("Part")
						c.Name = "Shade"
						c.Size = Vector3.new(hs * 0.04, hs * 0.5, hs * 0.04)
						c.CFrame = CFrame.lookAt(pos, pos + front)
						c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow =
							true, false, false, false, false
						c.Material = Enum.Material.SmoothPlastic
						c.Transparency = 1
						c.Parent = ghost
						r.ghostBase[c], r.ghostColor[c] = 0, Color3.fromHex(look.shade)
					end
				end
			end
		end
		r.ghost = ghost
		r.ghostCf0, r.ghostScale0 = ghost:GetPivot(), ghost:GetScale()
		r.ghostHl = rimHighlight(stage, ghost, cfg.ghost[1], 1)
		r.rim = {}
		for _, side in (if cfg.rimLights == 1 then { -1 } else { -1, 1 }) do -- rimLights = 1 keeps the show to 3 lights
			table.insert(
				r.rim,
				lightAt(
					stage,
					"RimLight",
					target + Vector3.new(side * bp.bossHeight * 0.3, 1, 8),
					cfg.ghost[1],
					bp.bossHeight * 1.4
				)
			)
		end
	end
end

local function pollDie(r)
	if r.die == nil then -- the template may arrive late (first drop of a session)
		addDie(r)
	end
end

-- Show -------------------------------------------------------------------------------------------------------------

local function anchorCf(name: string): CFrame
	local o = S.origin
	if name == "boss" then -- the boss's chest height, where he stands behind the die
		return CFrame.new(o + Vector3.new(0, 14, -S.bossBehind))
	elseif name == "floor" then
		return CFrame.new(o + Vector3.new(0, S.floorY + 0.3, 0))
	elseif name == "apex" then
		return CFrame.new(o + Vector3.new(0, S.dieY + S.rise, 0))
	end
	return CFrame.new(o + Vector3.new(0, S.dieY, 0))
end

-- Burst light and screen pulse: a PointLight on an invisible part in front of the die lights the die body (the Neon stage
-- ignores it), plus a short colour tint and bloom pulse at the burst. Skipped (tint / bloom) on Low and reduced motion.
local function addBurstFx(r)
	if r.stage then
		local part = Instance.new("Part")
		part.Name = "BurstLight"
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Transparency = 1
		part.Size = Vector3.one
		part.CFrame = CFrame.new(S.origin + Vector3.new(0, S.dieY, 10))
		part.Parent = r.stage
		local light = Instance.new("PointLight")
		light.Color = r.cfg.glow:Lerp(Color3.new(1, 1, 1), 0.35)
		light.Range = S.lightRange
		light.Shadows = false
		light.Brightness = 0
		light.Parent = part
		r.lightPart, r.light = part, light
		-- the reveal's white core: a glow sprite BEHIND the die, so the die occludes it (a screen-space flash washed the die pale)
		local core = Instance.new("Part")
		core.Name = "FlashCore"
		core.Anchored, core.CanCollide, core.CanQuery, core.CanTouch, core.CastShadow = true, false, false, false, false
		core.Transparency = 1
		core.Size = Vector3.one
		core.Parent = r.stage
		local hm = tune(r, "haloMul") * tune(r, "dieMul") * tune(r, "dieBase") * 0.9 -- the halo follows the die size (die scale is 10% smaller)
		-- two glow sprites: a wide soft bloom (the flash) and a tight white-hot halo hugging the die (storyboard panel 5)
		local function glowEmitter(white: Color3, from: number, to: number, life: number, peak: number)
			if r.engineReduced then
				peak *= 0.6 -- Low emits once, not 3x: a full-strength sprite clips to a hard disc without the bloom
			end
			local e = Instance.new("ParticleEmitter")
			e.Texture = FxCore.EMITTER_TEXTURES.FxTex_SoftGlow or FxCore.EMITTER_TEXTURES.glow
			white = white:Lerp(r.cfg.glow, tune(r, "coreTint"))
			e.Color = ColorSequence.new(white, r.cfg.glow:Lerp(white, 0.35))
			e.Size =
				NumberSequence.new({ NumberSequenceKeypoint.new(0, from * hm), NumberSequenceKeypoint.new(1, to * hm) })
			e.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.2, 1 - peak),
				NumberSequenceKeypoint.new(0.6, 1 - peak * 0.7),
				NumberSequenceKeypoint.new(1, 1),
			})
			e.Lifetime = NumberRange.new(life)
			e.Speed = NumberRange.new(0)
			e.LightEmission = 1
			e.LightInfluence = 0
			e.Rate = 0
			e.Enabled = false
			e.Parent = core
			return e
		end
		local e = glowEmitter(FLASH_WHITE, 10, 22, 0.6, 0.95 * tune(r, "blowMul"))
		r.haloEmitter = glowEmitter(FLASH_WHITE, 17, 23, 1.1, 0.9 * tune(r, "blowMul"))
		r.auraEmitter = glowEmitter(r.cfg.glow:Lerp(FLASH_WHITE, 0.1), 16, 21, 1.4, 0.8 * tune(r, "auraMul")) -- the hold's steady glow around the die
		r.corePart, r.coreEmitter = core, e
	end
	if not r.engineReduced then
		local tint = Instance.new("ColorCorrectionEffect")
		tint.Name = "DropCutsceneTint"
		tint.Parent = game.Lighting
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "DropCutsceneBloom"
		bloom.Threshold = 0.95
		bloom.Size = 24
		bloom.Intensity = 0
		bloom.Parent = game.Lighting
		r.tint, r.bloom = tint, bloom
		r.post = { tint, bloom }
	end
end

-- Director-owned smoke, every phase: big soft dark curls of the cutscene's own colour at the left / right edges, the top corners and low
-- along the bottom (panels 2, 3, 5, 6). The emitter parts ride the camera, so the smoke stays on the frame edges whatever the camera does;
-- the puffs themselves are free in the world. Hand-emitted like every other cutscene emitter. Not played in reduced motion (still stage).
-- { x, y (fractions of the half frame), half width, half height (fractions), rate per second }
local SMOKE_SPOTS = {
	{ -1.05, 0, 0.4, 1.0, 1.4 },
	{ 1.05, 0, 0.4, 1.0, 1.4 },
	{ 0, -1.05, 1.1, 0.3, 1.6 },
	{ -0.85, -0.95, 0.5, 0.3, 1.0 }, -- low clouds in the bottom corners
	{ 0.85, -0.95, 0.5, 0.3, 1.0 },
	{ -0.9, 0.95, 0.4, 0.2, 0.6 },
	{ 0.9, 0.95, 0.4, 0.2, 0.6 },
}

local function addSmoke(r)
	if r.reduced or r.stage == nil then
		return
	end
	local dark = Color3.new(0, 0, 0)
	local pair = r.cfg.smoke or { r.cfg.glow, r.cfg.glow }
	local layers =
		{ -- dark body (not additive) and a lit curl on top of it: how much of the theme colour is kept, size in half frames
			{ tex = "FxTex_Smoke2", keep = 0.3, size = 1.1, le = 0, a = 0.38, rate = 1.0 },
			{ tex = "FxTex_Wisp2", keep = 0.65, size = 0.9, le = 0.1, a = 0.5, rate = 1.6 },
		}
	r.smoke = {}
	local folder = Instance.new("Folder")
	folder.Name = "Fx_Smoke"
	folder.Parent = r.stage
	for _, sp in SMOKE_SPOTS do
		for _, l in layers do
			local part = Instance.new("Part")
			part.Name = "Fx"
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
				true, false, false, false, false
			part.Transparency = 1
			part.Parent = folder
			local e = Instance.new("ParticleEmitter")
			e.Texture = FxCore.EMITTER_TEXTURES[l.tex] or FxCore.EMITTER_TEXTURES.glow
			local theme = if sp[1] < 0 then pair[1] elseif sp[1] > 0 then pair[2] else pair[1]:Lerp(pair[2], 0.5)
			e.Color = ColorSequence.new(dark:Lerp(theme, l.keep * tune(r, "smokeKeep")))
			local a = l.a * tune(r, "smokeMul")
			e.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 1 - a),
				NumberSequenceKeypoint.new(0.7, 1 - a * 0.8),
				NumberSequenceKeypoint.new(1, 1),
			})
			e.Lifetime = NumberRange.new(4, 5.5)
			e.Speed = NumberRange.new(0.3, 1.2)
			e.SpreadAngle = Vector2.new(180, 180)
			e.RotSpeed = NumberRange.new(-14, 14) -- slow curl, no spinning blobs
			e.Rotation = NumberRange.new(0, 360)
			e.Drag = 0.5
			e.LightEmission = l.le
			e.LightInfluence = 0
			e.Shape = Enum.ParticleEmitterShape.Box
			e.Rate = 0
			e.Enabled = false
			e.Parent = part
			table.insert(r.smoke, {
				part = part,
				emitter = e,
				spot = sp,
				size = l.size,
				rate = sp[5] * l.rate * (if r.engineReduced then 0.5 else 1),
				acc = 0,
			})
			e:Emit(math.ceil(sp[5] * l.rate * 2.5)) -- already smoky at the cut
		end
	end
end

-- Every frame: the emitters sit just behind the boss (or what the camera looks at, before he is on stage) and fill the frame edges.
local function stepSmoke(r, view: { pos: Vector3, target: Vector3, fov: number }, camCf: CFrame, dt: number)
	local focus = if r.ghost then r.ghost:GetPivot().Position else S.origin + view.target
	local d = 1.15 * (focus - camCf.Position).Magnitude
	local hh = d * math.tan(math.rad(view.fov / 2))
	local vp = workspace.CurrentCamera.ViewportSize
	local hw = hh * math.max(vp.X / math.max(vp.Y, 1), 1)
	local wide = (Data.Tune[r.id] or {}).smokeWide or 1 -- Tune smokeWide: smoke centres and puffs oversize past the frame (no visible cloud edge)
	for _, s in r.smoke do
		local sp = s.spot
		s.part.Size = Vector3.new(sp[3] * hw * 2, sp[4] * hh * 2, 2)
		s.part.CFrame = camCf * CFrame.new(sp[1] * hw * wide, sp[2] * hh * wide, -d)
		s.emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, s.size * hh * 0.7 * wide),
			NumberSequenceKeypoint.new(1, s.size * hh * 1.3 * wide),
		})
		s.acc += s.rate * dt
		local n = math.min(math.floor(s.acc), 4)
		if n > 0 then
			s.acc -= n
			s.emitter:Emit(n)
		end
	end
end

local function startShow(r, t: number)
	local cam = workspace.CurrentCamera
	r.saved = {
		type = cam.CameraType,
		subject = cam.CameraSubject,
		cframe = cam.CFrame,
		fov = cam.FieldOfView,
		focus = cam.Focus,
	}
	cam.CameraType = Enum.CameraType.Scriptable
	try(setLighting, r, true)
	try(addBurstFx, r)
	try(addSmoke, r)
	try(setControls, r, true)
	try(setCoreGui, r, true)
	try(setTopbar, r, true)
	try(setGuis, r, true)
	r.showStartT = t
	r.showClock = os.clock()
	r.showLen = if r.reduced then Data.REDUCED_HOLD else Timing.SHOW
	try(RollMusicDuck.Duck) -- BGM quiet for the show; brought back at fade_out (updateShow) or in restore()
	r.events = if r.reduced then r.cfg.reducedEvents else r.cfg.events
	r.lastShow = -math.huge
	r.phase = "show"
end

-- Cutscene-owned emitters. The stage is far from the arena and the arena's effects are irrelevant during the show, so the
-- layers are played on emitters created here (no shared 24-emitter pool, no per-effect cap) and destroyed with the stage.
-- Same layer spec as EmitterLayers; the Low / reduced tier drops spark and `low = "skip"` layers and halves the counts.

local function nseq(x: any): NumberSequence
	if type(x) == "number" then
		return NumberSequence.new(x)
	end
	local keys = {}
	for _, k in x do
		table.insert(keys, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	return NumberSequence.new(keys)
end

local function cseq(x: any): ColorSequence
	if typeof(x) == "Color3" then
		return ColorSequence.new(x)
	end
	local keys = {}
	for _, k in x do
		table.insert(keys, ColorSequenceKeypoint.new(k[1], k[2]))
	end
	return ColorSequence.new(keys)
end

local function range(x: any): NumberRange
	if type(x) == "number" then
		return NumberRange.new(x)
	end
	return NumberRange.new(x[1], x[2])
end

local function sample(keys: { { number } }, t: number): number
	if t <= keys[1][1] then
		return keys[1][2]
	end
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if t <= b[1] then
			return a[2] + (b[2] - a[2]) * (t - a[1]) / math.max(b[1] - a[1], 1e-6)
		end
	end
	return keys[#keys][2]
end

-- One emitter per layer, each on its own invisible anchored part (the shape levers follow the part's size).
local function makeEmitter(folder: Folder, cf: CFrame, layer: any, reduced: boolean)
	local radius = layer.shapeRadius
	local part = Instance.new("Part")
	part.Name = "Fx"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	local d = if radius then radius * 2 else 0.2
	part.Size = if layer.shape == "Sphere" then Vector3.new(d, d, d) else Vector3.new(d, 0.2, d)
	local off = layer.attOffset
	part.CFrame = if off then cf * CFrame.new(off[1], off[2], off[3]) else cf
	if layer.tilt then -- leans the emitter about the screen-horizontal axis (degrees): a flat ring reads as a tilted orbit ellipse
		part.CFrame *= CFrame.Angles(math.rad(layer.tilt), 0, 0)
	end
	if layer.roll then -- aims the emission fan about the view axis (degrees)
		part.CFrame *= CFrame.Angles(0, 0, math.rad(layer.roll))
	end
	part.Parent = folder
	local e = Instance.new("ParticleEmitter")
	e.Texture = FxCore.EMITTER_TEXTURES[layer.texture] or FxCore.EMITTER_TEXTURES.glow
	e.Color = cseq(layer.color)
	e.Size = nseq(layer.size or 1)
	e.Transparency = nseq(layer.transparency or 0)
	e.Squash = nseq(layer.squash or 0)
	e.Lifetime = range(layer.lifetime or 1)
	e.Speed = range(layer.speed or 0)
	e.RotSpeed = range(layer.rotSpeed or 0)
	e.Rotation = range(layer.rotation or 0)
	local spread = layer.spread or 0
	e.SpreadAngle = if type(spread) == "number" then Vector2.new(spread, spread) else spread
	e.Acceleration = layer.accel or Vector3.zero
	e.Drag = layer.drag or 0
	e.ZOffset = layer.zOffset or 0
	e.LightEmission = layer.lightEmission or 1
	e.LightInfluence = 0
	e.Orientation = Enum.ParticleOrientation[layer.orientation or "FacingCamera"]
	if layer.emissionDirection then
		e.EmissionDirection = Enum.NormalId[layer.emissionDirection]
	end
	if layer.shape then
		e.Shape = Enum.ParticleEmitterShape[layer.shape]
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle[layer.shapeStyle or "Volume"]
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut[layer.shapeInOut or "Outward"]
	end
	e.Rate = 0 -- emitted by hand in playEvent.tick
	e.Enabled = false
	e.Parent = part
	return e
end

-- Plays one event at `anchor`, starting at showT0; returns { tick(showT), cancel() }.
local function playEvent(r, e, showT0: number)
	local folder = Instance.new("Folder")
	folder.Name = "Fx_" .. e.name
	folder.Parent = r.stage
	local cf = anchorCf(e.anchor)
	local states = {}
	local last = 0
	for _, layer in e.layers do
		if r.engineReduced and (layer.spark or layer.low == "skip") then
			continue
		end
		local scale = if r.engineReduced and not layer.lowFull then 0.5 else 1 -- lowFull: a cheap hero layer (swooshes) keeps its full count on Low
		table.insert(states, {
			emitter = makeEmitter(folder, cf, layer, r.engineReduced),
			layer = layer,
			burst = math.ceil((layer.burst or 0) * scale),
			fired = false,
			rate = layer.rate or 0,
			acc = 0,
		})
	end
	return {
		tick = function(showT: number)
			local t = showT - showT0
			local dt = math.clamp(t - last, 0, 0.1)
			last = t
			for _, s in states do
				local layer = s.layer
				if not s.fired and t >= (layer.at or 0) then
					s.fired = true
					if s.burst > 0 then
						s.emitter:Emit(s.burst)
					end
				end
				local w = layer.window
				if w and s.rate > 0 and t >= w[1] and t < w[2] then
					-- Rate emission is thin and uneven in the engine (a rate of 30 showed ~3 sprites): emit by hand, steadily
					local rate = layer.tween and layer.tween.Rate
					local now = if rate then sample(rate, t) else s.rate
					s.acc += math.min(now, FxCore.MAX_RATE) * (if r.engineReduced and not layer.lowFull then 0.5 else 1) * dt
					local n = math.min(math.floor(s.acc), 12)
					if n > 0 then
						s.acc -= n
						s.emitter:Emit(n)
					end
				end
			end
		end,
		cancel = function()
			folder:Destroy()
		end,
	}
end

local function updateShow(r, showT: number)
	local poseT = Timing.SHOW_START
		+ (if r.reduced then (r.cfg.reducedPoseT or Timing.SHOW_START) - Timing.SHOW_START else showT) -- cutscene clock; reduced motion: nothing moves (one still pose)
	if not r.reduced and not r.unducked and poseT >= (Timing.Window("fade_out")) then
		r.unducked = true
		try(RollMusicDuck.Restore)
	end
	-- emitter events
	for _, e in Logic.Due(r.events, r.lastShow, showT) do
		local ok, h = pcall(playEvent, r, e, showT)
		if ok then
			table.insert(r.fx, h)
		else
			warn("[DropCutscene] event " .. e.name .. ": " .. tostring(h))
		end
	end
	r.lastShow = showT
	for _, h in r.fx do
		h.tick(showT)
	end
	local height = Logic.DieHeight(poseT)
	local key = Logic.Key(poseT)
	if r.lit then -- silhouette: dark void until the reveal, then a share of the palette glow; restore() writes the originals back
		local amb = VOID_AMBIENT:Lerp(r.cfg.glow, S.revealAmbient * tune(r, "ambMul") * key)
		game.Lighting.Ambient = amb
		game.Lighting.OutdoorAmbient = amb
	end
	local cam = workspace.CurrentCamera
	local view = Logic.Camera(poseT, r.cfg.camera)
	local camCf = Logic.CameraCf(S.origin, view)
	-- raise the die + boss group in the frame from the silhouette on: slide the camera down by a share of the visible height at the focus
	local lift = tune(r, "frameLift") * Logic.FrameLift(poseT)
	if lift > 0 then
		local dist = (S.origin + view.target - camCf.Position).Magnitude
		camCf *= CFrame.new(0, -lift * 2 * dist * math.tan(math.rad(view.fov / 2)), 0)
	end
	do -- the die sits lower in the frame as a silhouette (panel 4: clear of the boss's mouth), then rises to the reveal framing (Tune silDrop / dieRaise)
		local span = r.cfg.dieSil
		local frameH = 2 * (S.origin + view.target - camCf.Position).Magnitude * math.tan(math.rad(view.fov / 2))
		local from = if span then -tune(r, "silDrop") else 0
		local rs = (Data.Tune[r.id] or {}).dieRiseSpan -- Tune dieRiseSpan {a, b}: the die stays low (clear of the boss mouth) until a
		local u = if span then ramp01(poseT, if rs then rs[1] else span[2] - 0.6, if rs then rs[2] else span[2]) else 1
		height += frameH * (from + (tune(r, "dieRaise") - from) * u)
	end
	if r.die then
		local span = r.cfg.dieSil
		local size = (if r.reduced then 1 else Logic.DieSize(poseT, span, tune(r, "dieMul"))) * tune(r, "dieBase")
		local pulse = Logic.DiePulse(poseT) * size
		if pulse ~= r.pulse then
			r.pulse = pulse
			r.die:ScaleTo(S.dieScale * pulse)
			if r.dieSil then
				r.dieSil:ScaleTo(S.dieScale * pulse)
			end
		end
		-- yaw offset about the world up axis (turn in, hold sway), then the hero pose
		-- the silhouette keeps the reveal pose (no turn): its outline is the die's real one at the tilt it is revealed in
		local sil = r.dieSil and not r.reduced and Logic.DieMode(poseT, span) == "sil"
		local dieCf = CFrame.new(S.origin + Vector3.new(0, height, 0))
			* CFrame.Angles(0, if sil then 0 else Logic.DieYaw(poseT), 0)
			* r.dieRot
		r.die:PivotTo(dieCf)
		if r.dieSil then -- hidden -> black rim-lit silhouette -> the real die (reduced motion: the real die, still)
			r.dieSil:PivotTo(dieCf)
			local mode = if r.reduced then "real" else Logic.DieMode(poseT, span)
			if mode ~= r.dieMode then
				r.dieMode = mode
				for p, base in r.dieBase do
					p.Transparency = if mode == "real" then base else 1
				end
				for p, base in r.silBase do
					p.Transparency = if mode == "sil" then base else 1
				end
				for p, base in r.rimBase do
					p.Transparency = if mode == "sil" then base else 1
				end
				r.dieHl.Enabled = mode == "real"
				r.silHl.Enabled = mode == "sil"
			end
			if mode == "sil" then
				-- rim: the glow copy's apparent size over the black one grows 4.4 -> 5.25 and breathes; it sits `back` studs behind the die
				-- and is scaled up by the perspective ratio, so it looks centred and only a margin of it shows
				local u = Logic.SilProgress(poseT, span)
				local ratio = (S.silRim + S.silRimGrow * u) * tune(r, "silRimMul") * (1 + 0.1 * math.sin(poseT * 7))
				local toDie = dieCf.Position - camCf.Position
				local d = toDie.Magnitude
				local back = 5.5 * S.dieScale * pulse
				r.dieRim:ScaleTo(S.dieScale * pulse * (1 + ratio) * (d + back) / d)
				r.dieRim:PivotTo(dieCf + toDie.Unit * back)
				local c = Color3.new():Lerp(r.cfg.glow:Lerp(Color3.new(1, 1, 1), 0.25), 0.55 + 0.45 * u)
				for p in r.rimBase do
					p.Color = c
				end
			end
		end
	end
	if r.light then
		-- before the die is on stage this light only reaches the boss: it follows his exposure lever (the die's own reveal light is untouched)
		local mode = Logic.DieMode(poseT, r.cfg.dieSil)
		local silMul = tune(r, "silLightMul") -- < 0: the silhouette phase keeps lightMul; else its own (the boss chest is not blown out)
		r.light.Brightness = Logic.Light(poseT)
			* (if mode == "hidden"
				then tune(r, "keyMul")
				elseif mode == "sil" and silMul >= 0 then silMul
				else tune(r, "lightMul"))
			* (1 - tune(r, "endDim") * ramp01(poseT, 7.0, 8.4)) -- the last 1.4 s of the hold dims slowly
		r.lightPart.CFrame = CFrame.new(S.origin + Vector3.new(0, height, 10))
	end
	if r.tint then
		local pulse = Logic.Pulse(poseT)
		r.tint.TintColor = Color3.new(1, 1, 1):Lerp(r.cfg.glow, S.tint * tune(r, "tintMul") * pulse)
		r.tint.Brightness = S.flashBrightness * pulse
		r.bloom.Threshold = tune(r, "bloomThreshold")
		r.bloom.Intensity = S.bloom * tune(r, "flashMul") * pulse
			+ (if r.dieMode == "sil" then tune(r, "silBloom") else 0) -- sil: the rim glows
			+ (if r.dieMode == "real" then tune(r, "realBloom") else tune(r, "eyeBloom")) -- before the die: eyeBloom keeps the boss's neon eyes lit on Full. Any post bloom replaces the engine's neon glow: this keeps the pips / gems lit on Full as on Low
	end
	if r.flash and not r.reduced then -- one white -> palette flash at the reveal (Low: dimmer; reduced motion shows no flash at all)
		local f = Logic.Flash(poseT)
		-- warm white -> the palette colour lifted toward white: the raw palette colour at flash opacity read as a dirty grey veil
		r.flash.ImageColor3 = FLASH_WHITE:Lerp(r.cfg.glow:Lerp(FLASH_WHITE, 0.35), Logic.FlashMix(poseT))
		r.flash.ImageTransparency = 1
			- f * tune(r, "flashMul") * (if r.engineReduced then S.flashPeakLow else S.flashPeak)
	end
	if r.coreEmitter and not r.reduced and not r.coreFired and poseT >= (Timing.Window("reveal")) then
		r.coreFired = true
		local camPos = workspace.CurrentCamera.CFrame.Position
		r.corePart.CFrame =
			CFrame.new(S.origin + Vector3.new(0, height, 0) + (S.origin + Vector3.new(0, height, 0) - camPos).Unit * 4)
		r.coreEmitter:Emit(if r.engineReduced then 1 else 3)
		r.haloEmitter:Emit(if r.engineReduced then 1 else 3)
	end
	if r.auraEmitter and not r.reduced and r.coreFired then -- the die keeps a soft palette glow from the reveal on, through the fade
		local t = showT - (r.auraLast or showT)
		r.auraLast = showT
		r.auraAcc = (r.auraAcc or 0) + math.clamp(t, 0, 0.1) * (if r.engineReduced then 1.2 else 2.4)
		if poseT >= Timing.Window("reveal") + 0.5 and r.auraAcc >= 1 then
			r.auraAcc -= 1
			r.auraEmitter:Emit(1)
		end
		r.corePart.CFrame = CFrame.new(
			S.origin
				+ Vector3.new(0, height, 0)
				+ (S.origin + Vector3.new(0, height, 0) - workspace.CurrentCamera.CFrame.Position).Unit * 4
		)
	end
	if r.ghost and not r.reduced then
		local keys = r.cfg.ghostKeys -- a cutscene's own boss level over time (appear, faint ghost), else the shared curve
		local a = if keys then Logic.Keys(keys, poseT) else Logic.GhostAlpha(poseT)
		a = math.min(a, Logic.GhostCap(poseT, S.ghostFaint)) -- from the silhouette on every boss is a faint ghost, whatever its keys
		local seen, hold = tune(r, "ghostSeen"), tune(r, "ghostHold")
		a = Logic.GhostShow(a, S.ghostFaint, Logic.GhostLevel(poseT, seen, hold, tune(r, "ghostReveal")))
		local g = Logic.GhostGrow(poseT)
		if g ~= r.ghostG then -- bigger and higher once the camera pulls back to the die: he keeps his panel-3 size on screen
			r.ghostG = g
			r.ghost:ScaleTo(r.ghostScale0 * (1 + (tune(r, "ghostGrow") - 1) * g))
			r.ghost:PivotTo(r.ghostCf0 + Vector3.new(0, tune(r, "ghostUp") * g, 0))
		end
		if a > 0 or r.ghostShown then
			r.ghostShown = a > 0
			local peak = a * (r.cfg.ghostPeak or S.ghostAlpha)
			local grey = tune(r, "ghostGrey") * ramp01(poseT, 5.0, 6.5)
			local gt = (Data.Tune[r.id] or {}).greyTint or Color3.new(0.85, 1, 0.88) -- Tune greyTint: the hold ghost's grey target
			if peak + grey * 1e-3 ~= r.ghostPeakLast then
				r.ghostPeakLast = peak + grey * 1e-3
				-- a dim level is an OPAQUE darker boss (translucent parts showed through each other as stray ghost pieces); only the last
				-- quarter of the level fades to nothing. Neon parts (eyes) keep their glow.
				local opaque =
					math.max(math.min(peak * 8, 1), ((Data.Tune[r.id] or {}).opaqueMin or 0) * math.min(a * 10, 1)) -- Tune opaqueMin: a dim boss stays opaque
				if tune(r, "bossOpaque") > 0 then
					opaque = math.min(a * 40, 1) -- bossOpaque: only the last tenth of the level fades; never a half-see-through boss
				end
				local k = math.clamp(tune(r, "bossFloor") + (1 - tune(r, "bossFloor")) * a, 0, 1) -- a dim boss stays tinted, not near-black mud
				local solid = tune(r, "bossOpaque") > 0
				for p, base in r.ghostBase do
					if solid and base < 1 then
						base = 0 -- Tune bossOpaque: the clone's translucent parts (claws, cape) are drawn solid
					end
					p.Transparency = if base >= 1 or ((p.Name == "Claw" or p.Name == "Shade") and poseT > 5.0)
						then 1
						else 1 - (1 - base) * opaque
					if p.Material ~= Enum.Material.Neon then
						local c = r.ghostColor[p]
						if grey > 0 then -- Tune ghostGrey: the hold ghost fades to a green-grey, not olive mud
							local _, _, v = c:ToHSV()
							local w = math.min(v * 1.7 + 0.12, 1) -- light desaturated target
							c = c:Lerp(Color3.new(w * gt.R, w * gt.G, w * gt.B), grey * (1 - a))
						end
						p.Color = c:Lerp(Color3.new(), 1 - k)
						if p.Name == "Cape_Outer" then -- Tune capeDim: the dim ghost's cape hem stays a soft shape
							p.Color = p.Color:Lerp(Color3.new(), (1 - tune(r, "capeDim")) * (1 - a))
						end
					elseif tune(r, "eyeDim") > 0 then -- Tune eyeDim: clamp the eye glow
						r.neonBase = r.neonBase or {}
						r.neonBase[p] = r.neonBase[p] or p.Color
						p.Color = r.neonBase[p]:Lerp(Color3.new(), tune(r, "eyeDim"))
					end
				end
			end
			local rim = r.cfg.ghost[1]:Lerp(r.cfg.ghost[2], Logic.GhostMix(poseT))
			r.ghostHl.OutlineColor = rim
			r.ghostHl.OutlineTransparency = 1 - a * tune(r, "rimOutline")
			for _, l in r.rim do
				l.Color = rim
				l.Brightness = S.rimLight * tune(r, "rimMul") * a
			end
		end
	end
	local ringDefs = (Data.Tune[r.id] or {}).holdRing
	if ringDefs and not r.reduced and r.stage then
		if not r.rings then
			r.rings = {}
			for _, def in ringDefs do
				table.insert(r.rings, makeRing(r, def))
			end
		end
		local centre = if r.die then r.die:GetBoundingBox().Position else S.origin + Vector3.new(0, height, 0) -- the die's own centre
		local back = tune(r, "ringBack") -- studs away from the camera: the rings sit behind the boss, not across his crown
		for _, ring in r.rings do
			local wa, wb = table.unpack(ring.def.t or { 5.6, 8.6 })
			local vis = ramp01(poseT, wa, wa + 0.5) * (1 - ramp01(poseT, wb - 0.3, wb)) -- full strength through its window, gone over the last 0.3 s
			ring.part.CFrame = CFrame.new(centre + camCf.LookVector * (ring.def.back or back))
				* CFrame.Angles(
					0,
					math.rad((ring.def.wobble or 30) * math.sin(math.rad(ring.def.spin * (poseT - 5.6)))),
					0
				) -- a wobble, never edge-on
				* CFrame.Angles(math.rad(ring.def.tilt), 0, 0)
			for _, img in ring.labels do
				img.ImageTransparency = 1 - vis * (ring.def.alpha or 0.85)
				if ring.def.image then
					img.Rotation = (ring.def.turn or 0) * (poseT - 5.6) + (ring.def.phase or 0)
				end
			end
		end
	end
	-- CameraController (lobby, no match) flips the type back to Custom when it sees Scriptable: take it back every frame
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	cam.CFrame = camCf
	if r.smoke then
		stepSmoke(r, view, camCf, math.clamp(showT - (r.smokeLast or showT), 0, 0.1))
		r.smokeLast = showT
	end
	cam.Focus = CFrame.new(S.origin + view.target) -- streaming / depth of field follow the Focus: keep it on the stage, not the lobby
	cam.FieldOfView = view.fov
end

-- Overlay and frame -------------------------------------------------------------------------------------------------

local function makeOverlay(r)
	local gui = Instance.new("ScreenGui")
	gui.Name = "DropCutscene"
	gui.DisplayOrder = 1000
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	local frame = Instance.new("Frame")
	frame.Name = "Black"
	frame.BackgroundColor3 = Color3.new()
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.Active = false
	frame.Parent = gui
	-- vignette: dark edges (panels 2-6), four edge gradients under the black cut; shown for the show only (step)
	local vig = Instance.new("Frame")
	vig.Name = "Vignette"
	vig.BackgroundTransparency = 1
	vig.Size = UDim2.fromScale(1, 1)
	vig.ZIndex = 0
	vig.Active = false
	local vs = tune(r, "vignette")
	for _, e in
		{
			{ UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0), 90 },
			{ UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0.7), 270 },
			{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0, 0), 0 },
			{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0.78, 0), 180 },
		}
	do
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Color3.new()
		f.BorderSizePixel = 0
		f.Size, f.Position, f.ZIndex, f.Active = e[1], e[2], 0, false
		local g = Instance.new("UIGradient")
		g.Rotation = e[3]
		g.Transparency = NumberSequence.new(1 - vs, 1)
		g.Parent = f
		f.Parent = vig
	end
	vig.Visible = false
	vig.Parent = gui
	r.vig = vig
	-- a radial glow centred on the die, not a flat full-frame colour: alpha white over the dark stage reads as a grey veil
	local flash = Instance.new("ImageLabel")
	flash.Name = "Flash"
	flash.Image = FxCore.EMITTER_TEXTURES.FxTex_SoftGlow or FxCore.EMITTER_TEXTURES.glow
	flash.ImageColor3 = FLASH_WHITE
	flash.ImageTransparency = 1
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.AnchorPoint = Vector2.new(0.5, 0.5)
	flash.Position = UDim2.fromScale(0.5, 0.5)
	flash.Size = UDim2.fromScale(1.4, 1.4)
	flash.SizeConstraint = Enum.SizeConstraint.RelativeXX
	flash.Active = false
	flash.ZIndex = 2
	flash.Parent = gui
	r.flash = flash
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	r.gui, r.black = gui, frame
end

local function step(r)
	local now = os.clock()
	local t = now - r.t0
	if r.phase == "fadein" and t >= Timing.FADE_IN then
		r.phase = "build" -- the screen is black: build and clone freely
	end
	if r.phase == "build" then
		buildStage(r)
		r.phase = "wait"
		r.waitFrom = t
	end
	if r.phase == "wait" then
		pollDie(r)
		if t >= Timing.FADE_IN + Timing.BLACK_HOLD and (r.dieReady or t - r.waitFrom >= Data.BUILD_WAIT) then -- a die that never arrives plays as VFX only
			startShow(r, t)
		end
	end
	if r.phase == "show" then
		local showT = r.freezeT or (r.showOffset + (now - r.showClock) * r.speed)
		if showT >= r.showLen then
			restore(r) -- under the black: the match is back before the black lifts
			r.phase = "reveal"
			r.showStartT = t - r.showLen
		else
			updateShow(r, showT)
			r.showStartT = t - showT -- the black follows the show clock (speed / freeze / scrub), not the wall clock
		end
	end
	if r.audio then -- cutscene clock: wall time until the cut, then the (speed / scrub aware) show clock
		r.audio:Update(if r.showStartT then Timing.SHOW_START + t - r.showStartT else math.min(t, Timing.SHOW_START))
	end
	r.vig.Visible = r.phase == "show" and not r.reduced
	r.black.BackgroundTransparency = 1 - Logic.Black(t, r.showStartT or math.huge, r.showLen or Timing.SHOW)
	if r.phase == "reveal" and t >= r.showStartT + r.showLen + Timing.FADE_OUT then
		finish(r, nil)
	end
end

function DropCutscene.IsActive(): boolean
	return run ~= nil
end

function DropCutscene.Start(
	id: string,
	opts: { reduced: boolean?, debug: boolean?, t0: number?, speed: number?, freeze: boolean? }?
)
	if not (Timing.IDS[id] and Data.Cutscenes[id]) then
		return
	end
	if run then
		if #queue < DropCutscene.MAX_QUEUE then
			table.insert(queue, id)
		end
		return
	end
	opts = opts or {}
	local reduced = if opts.reduced ~= nil then opts.reduced == true else SettingsLogic.get("reducedMotion") == true
	local r = {
		id = id,
		cfg = Data.Cutscenes[id],
		reduced = reduced,
		engineReduced = reduced or SettingsLogic.get("effectsQuality") == "Low", -- the emitter tier halves / drops sparks
		phase = "fadein",
		t0 = os.clock(),
		fx = {},
		conns = {},
		debug = opts.debug == true,
		speed = math.clamp(opts.speed or 1, 0.05, 4),
		showOffset = math.max((opts.t0 or Timing.SHOW_START) - Timing.SHOW_START, 0), -- show seconds already elapsed at the cut
	}
	if opts.freeze then
		r.freezeT = r.showOffset
	end
	run = r
	if not opts.freeze then
		r.audio = Audio.Start(id, reduced)
	end
	if not try(makeOverlay, r) then
		finish(r, "overlay failed")
		return
	end
	RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 1, function()
		if run ~= r then
			return
		end
		local ok, err = pcall(step, r)
		if not ok then
			finish(r, tostring(err))
		end
	end)
	table.insert(
		r.conns,
		GuiService.MenuOpened:Connect(function()
			finish(r, "menu")
		end)
	)
	table.insert(
		r.conns,
		workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
			finish(r, "camera swapped")
		end)
	)
	table.insert(
		r.conns,
		NetClient.State:Connect(function(snap)
			if not r.debug and snap.Phase ~= "Playing" then
				finish(r, "match over")
			end
		end)
	)
	-- watchdog that does not depend on the render step still running
	task.delay((Timing.TOTAL + 2) / r.speed, function()
		if run == r and not r.freezeT then -- a frozen lab frame stays until Stop()
			finish(r, "watchdog")
		end
	end)
end

function DropCutscene.Abort()
	table.clear(queue)
	if run then
		finish(run, "stopped")
	end
end

function DropCutscene.Play(id: string, opts: { reduced: boolean?, t0: number?, speed: number?, freeze: boolean? }?)
	local o = table.clone(opts or {})
	o.debug = true
	DropCutscene.Start(id, o)
end

-- Lab: move a frozen run to cutscene clock t (seconds). No effect on a free-running one.
function DropCutscene.Scrub(t: number)
	if run and run.freezeT then
		run.freezeT = math.clamp(t - Timing.SHOW_START, 0, run.showLen - 0.001)
	end
end

DropCutscene.Stop = DropCutscene.Abort

function DropCutscene.State()
	local r = run
	if r == nil then
		return { phase = "idle", t = 0, showT = 0, queued = #queue }
	end
	return {
		phase = r.phase,
		t = os.clock() - r.t0,
		showT = if r.showClock then os.clock() - r.showClock else 0,
		queued = #queue,
	}
end

return DropCutscene
