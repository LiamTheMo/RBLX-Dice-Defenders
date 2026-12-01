-- Roll cutscene director (design.md, data in RollCutsceneData, maths in RollCutsceneLogic, VFX in RollFx). Client-only
-- presentation: the reward is the server's RollResult, decided before this runs; nothing here reads or changes it.
--
-- Public API (one run at a time; every call is safe when nothing is playing):
--   RollCutscene.Available(phase?) -> boolean
--       Station workspace.Lobby_v3.Pois.RollingStation has Die and RingGoldA, the camera is within 160 studs of the
--       die and (when given) phase == "Lobby". Start still works when false: it then plays only a short fade.
--   RollCutscene.Start(opts?) -> ()
--       opts = { reduced: boolean?            -- default: the reducedMotion setting
--                onDone: ((aborted: boolean) -> ())?  -- exactly once per run: at the black point (reward goes under the
--                                              black), or with aborted = true when the director aborts itself (watchdog,
--                                              respawn, menu, camera swap, error). Not called by Abort()/Stop().
--                onCue: ((name, pitch, volume, at?) -> ())?  -- sound cues (RollCutsceneData cue names, plus
--                                              "Roll_<Rarity>" whirr with at = TimePosition, "Whoosh", "Duck",
--                                              "Unduck", "StopAll"); no sound is played here
--                hideUi: ((hidden: boolean) -> ())? -- hide / show the game's own UI (shell, HUD); CoreGui is handled here
--              }
--       Takes the camera (Scriptable, BindToRenderStep at Camera+1), disables controls, hides CoreGui, builds a local
--       clone rig of the station (originals hidden for this client only) and holds at tau 0.30 until Known.
--   RollCutscene.Known(result) -> remaining seconds
--       result = RollResult ({ Results = { { Id, Rarity } } }); the top rarity picks the timeline. Call once.
--   RollCutscene.Skip()       -- what the skip input does (after 0.5 s, once known)
--   RollCutscene.Abort()      -- snap restore everything now; idempotent; does not call onDone
--   RollCutscene.IsActive() -> boolean
-- Debug (admin / command bar):
--   RollCutscene.Play(rarity, opts?)   -- Start + Known with a fake result; opts as Start plus
--                                         { id: string?, at: number? (tau), shot: number? (camera shot index), speed }
--   RollCutscene.Stop()                -- = Abort
--   RollCutscene.SetTime(tau)          -- jump (events between are skipped); only forward past the restore point
--   RollCutscene.Pause(on)  RollCutscene.SetSpeed(x)  RollCutscene.State() -> { tau, rarity, paused, speed }

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Data = require(script.Parent.RollCutsceneData)
local Logic = require(script.Parent.RollCutsceneLogic)
local RollFx = require(script.Parent.RollFx)
local RollCutsceneSounds = require(script.Parent.RollCutsceneSounds)
local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic)

local RollCutscene = {}

local STEP_NAME = "RollCut"
local RING_PARTS = { GoldA = "RingGoldA", GoldB = "RingGoldB", Purple = "RingPurple" }
local SKIP_INPUTS = {
	Enum.UserInputType.MouseButton1,
	Enum.UserInputType.Touch,
	Enum.KeyCode.ButtonA,
	Enum.KeyCode.Space,
	Enum.KeyCode.Return,
}
local PRE_FX = { { 0, "stage", 1 } } -- shared beats that run before the rarity is known
local PRE_CUES = { { 0, "Windup", 1.0, 0.8 } }
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local RED = Color3.fromHex(Data.SecretOverlay.barColour)

local run = nil -- the active run, nil when idle
local controlsOff = 0 -- counter so overlapping or aborted runs never leave controls off

-- Helpers ----------------------------------------------------------------------------------------------------------

local function V(v)
	return Vector3.new(v[1], v[2], v[3])
end

local function vec(p)
	return { p.X, p.Y, p.Z }
end

local function matCF(pos, m)
	return CFrame.new(pos.X, pos.Y, pos.Z, m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9])
end

local function cfMat(cf)
	local _, _, _, a, b, c, d, e, f, g, h, i = cf:GetComponents()
	return { a, b, c, d, e, f, g, h, i }
end

local function hex(h)
	return Color3.fromHex(h)
end

local function try(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[RollCutscene] " .. tostring(err))
	end
	return ok
end

-- Same name match as the station client script (RollingStation.client.luau `find`).
local function norm(n)
	return (n:gsub("%.%d+$", ""):gsub("_mesh$", ""))
end
local function find(root, key)
	for _, d in root:GetDescendants() do
		if (d:IsA("BasePart") or d:IsA("Model")) and norm(d.Name):sub(-#key) == key then
			local p = d.Parent
			if p and p:IsA("Model") and p ~= root and norm(p.Name):sub(-#key) == key then
				return p
			end
			return d
		end
	end
	return nil
end

local function station()
	local node = workspace
	for _, name in Data.Availability.path do
		node = node and node:FindFirstChild(name)
	end
	return node
end

local function parts(inst)
	local list = {}
	if inst:IsA("BasePart") then
		table.insert(list, inst)
	end
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end

local function cue(name, pitch, volume, at)
	local cb = run and run.opts.onCue
	if cb then
		task.spawn(pcall, cb, name, pitch or 1, volume or 1, at)
	end
end

function RollCutscene.Available(phase)
	if phase ~= nil and phase ~= Data.Availability.phase then
		return false
	end
	local st = station()
	local die = st and find(st, "Die")
	if die == nil or find(st, "RingGoldA") == nil then
		return false
	end
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - die:GetPivot().Position).Magnitude <= Data.Availability.range
end

-- Overlay ----------------------------------------------------------------------------------------------------------

local function makeOverlay(r)
	local gui = Instance.new("ScreenGui")
	gui.Name = "RollCutscene"
	gui.DisplayOrder = 1000
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local black = Instance.new("Frame")
	black.Name = "Black"
	black.BorderSizePixel = 0
	black.BackgroundColor3 = BLACK
	black.BackgroundTransparency = 1
	black.Size = UDim2.fromScale(1, 1)
	black.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	r.gui, r.black = gui, black
end

-- Station rig ------------------------------------------------------------------------------------------------------

local function buildRig(r, st)
	local dieSrc = find(st, "Die")
	-- Mesh pivots carry arbitrary import rotations, so L is yaw only (+Y up, +Z toward the stairs), centred on the
	-- ring pivot (RingGoldB/Purple sit on the true centre; RingGoldA's pivot is offset).
	local centre = find(st, "RingGoldB") or find(st, "RingPurple") or find(st, "RingGoldA")
	local L = CFrame.new(centre:GetPivot().Position) * CFrame.Angles(0, math.pi, 0)
	r.L = L
	local folder = Instance.new("Folder")
	folder.Name = "RollCutsceneRig"
	folder.Parent = workspace.CurrentCamera
	r.folder = folder
	r.hidden = {}
	local function clone(src)
		for _, p in parts(src) do
			table.insert(r.hidden, p)
			p.LocalTransparencyModifier = 1
		end
		local c = src:Clone()
		for _, p in parts(c) do
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.LocalTransparencyModifier = 0
		end
		c.Parent = folder
		return c
	end
	local die = clone(dieSrc)
	local dieL = L:Inverse() * dieSrc:GetPivot()
	r.die = die
	r.dieParts = parts(die)
	r.dieP0 = dieL.Position
	r.dieR = cfMat(dieL.Rotation)
	r.dieColour0 = (r.dieParts[1] and r.dieParts[1].Color) or WHITE
	local pipsSrc = find(st, "DiePips")
	if pipsSrc then
		r.pips = clone(pipsSrc)
		r.pipParts = parts(r.pips)
		r.pipsRel = dieSrc:GetPivot():Inverse() * pipsSrc:GetPivot()
		r.pipColour0 = (r.pipParts[1] and r.pipParts[1].Color) or BLACK
	end
	r.rings = {}
	for _, name in Data.RING_NAMES do
		local src = find(st, RING_PARTS[name])
		if src then
			local ringData = Data.Rings[name]
			local capL = (L:Inverse() * src:GetPivot()).Rotation
			r.rings[name] = {
				clone = clone(src),
				data = ringData,
				capRot = capL,
				-- the normal from the captured pose (equals Data n0 when the station frame matches the design)
				n0 = vec(capL * V(ringData.nLocal)),
				prevDepth = nil,
			}
			r.rings[name].parts = parts(r.rings[name].clone)
			r.rings[name].cf = src:GetPivot() -- until the first frame moves it
		end
	end
	-- sweep shell and highlight on the rig die
	local shell = (dieSrc:IsA("BasePart") and die:Clone()) or nil
	if shell then
		for _, c in shell:GetChildren() do
			c:Destroy()
		end
		shell.Name = "DieSweep"
		shell.Material = Enum.Material.Neon
		shell.Size *= Data.Sweep.shellScale
		shell.Transparency = 1
		shell.Parent = folder
		r.shell = shell
	end
	local hl = Instance.new("Highlight")
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.FillTransparency, hl.OutlineTransparency = 1, 1
	hl.Adornee = die
	hl.Parent = folder
	r.highlight = hl
	local anchor = Instance.new("Part")
	anchor.Name = "Anchor"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency, anchor.Size = 1, Vector3.one * 0.2
	anchor.CFrame = L * CFrame.new(r.dieP0)
	anchor.Parent = folder
	r.anchor = anchor
end

local function destroyRig(r)
	if r.hidden then
		for _, p in r.hidden do
			p.LocalTransparencyModifier = 0
		end
		r.hidden = nil
	end
	if r.folder then
		r.folder:Destroy()
		r.folder = nil
	end
end

local function setColour(list, c)
	if list then
		for _, p in list do
			p.Color = c
		end
	end
end

local function stageSurface(r, i)
	return if i == 0 then r.dieColour0 else hex(Data.Stages[i].surface)
end

local function stagePips(r, i)
	return if i == 0 then r.pipColour0 or BLACK else hex(Data.Stages[i].pips)
end

-- ??? marks (Secret) -------------------------------------------------------------------------------------------------

local function qmark(r, offset, popAt)
	if r.anchor == nil then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Size = UDim2.fromScale(5, 6) -- studs on a BillboardGui
	bb.StudsOffset = V(offset)
	bb.Adornee = r.anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = "?"
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = WHITE
	label.Parent = bb
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = hex(Data.SecretOverlay.strokeColour)
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Scale = if popAt then 0 else 1
	scale.Parent = label
	bb.Parent = r.anchor
	table.insert(r.qmarks, { scale = scale, at = popAt })
end

-- Secret dark sequence (UI on the overlay) ---------------------------------------------------------------------------

local function image(parent, name, color, size)
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.BackgroundTransparency = 1
	img.Image = "rbxasset://textures/glow.png"
	img.ImageColor3 = color
	img.ImageTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.SizeConstraint = Enum.SizeConstraint.RelativeYY
	img.Size = UDim2.fromScale(size, size)
	img.Parent = parent
	return img
end

local function dot(parent, px, rotation)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = RED
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(px, px)
	f.Rotation = rotation
	f.Parent = parent
	return f
end

local function buildSecret(r)
	local S = Data.SecretOverlay
	local ui = { bars = {}, motes = {}, diamonds = {} }
	ui.backlight = image(r.black, "Backlight", Color3.fromRGB(255, 210, 210), 0.9)
	ui.glow = image(r.black, "Glow", RED, 0.9)
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Reveal"
	vp.BackgroundTransparency = 1
	vp.AnchorPoint = Vector2.new(0.5, 0.5)
	vp.Position = UDim2.fromScale(0.5, 0.5)
	vp.SizeConstraint = Enum.SizeConstraint.RelativeYY
	vp.Size = UDim2.fromScale(S.viewport.heightScale, S.viewport.heightScale)
	vp.ImageColor3 = BLACK
	vp.ImageTransparency = 1
	vp.Ambient = Color3.new(0.35, 0.35, 0.4)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.Parent = r.black
	ui.vp = vp
	local maxExt = 6
	local models = ReplicatedStorage:FindFirstChild("DiceModels")
	local src = models and r.topId and models:FindFirstChild(r.topId .. "_1")
	if src and src:IsA("Model") then
		local m = src:Clone()
		m.Parent = vp
		local bb, size = m:GetBoundingBox()
		maxExt = math.max(size.X, size.Y, size.Z)
		ui.model, ui.centre = m, bb:Inverse() * m:GetPivot()
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = S.viewport.fov
	local dist = 0.5 * maxExt / (math.tan(math.rad(S.viewport.fov / 2)) * 0.6)
	cam.CFrame = CFrame.fromEulerAnglesYXZ(math.rad(S.viewport.pitch), math.rad(S.viewport.yaw), 0)
		* CFrame.new(0, 0, dist)
	cam.Parent = vp
	vp.CurrentCamera = cam
	-- 12 outline bars: front face (+Z) first, then the four depth edges, then the back face
	local edge = 1.04 * maxExt
	local h = edge / 2
	local function bar(axis, x, y, z)
		local p = Instance.new("Part")
		p.Anchored, p.Material, p.Color, p.Transparency = true, Enum.Material.Neon, RED, 1
		p.Parent = vp
		table.insert(ui.bars, { part = p, axis = axis, pos = Vector3.new(x, y, z) })
	end
	for _, z in { h, -h } do
		bar("X", 0, h, z)
		bar("Y", h, 0, z)
		bar("X", 0, -h, z)
		bar("Y", -h, 0, z)
		if z == h then
			for _, xy in { { h, h }, { -h, h }, { -h, -h }, { h, -h } } do
				bar("Z", xy[1], xy[2], 0)
			end
		end
	end
	ui.edge = edge
	for k = 1, 6 do
		ui.motes[k] = dot(r.black, 4, 0)
	end
	for k = 1, 16 do
		ui.diamonds[k] = dot(r.black, 8, 45)
	end
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ring.Visible = false
	ring.Parent = r.black
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 6
	stroke.Color = RED
	stroke.Parent = ring
	ui.ring, ui.stroke = ring, stroke
	r.secret = ui
end

local function updateSecret(r, tau)
	local ui = r.secret
	local k = Logic.SecretTrackAt(tau, r.reduced)
	local function hide(x)
		return x + (1 - x) * k.content
	end
	local yaw = math.rad(Data.SecretOverlay.viewport.yawDegPerSec * (tau - Data.Rarities.Secret.cut))
	local spin = CFrame.Angles(0, if r.reduced then 0 else yaw, 0)
	if ui.model then
		ui.model:PivotTo(spin * ui.centre)
	end
	ui.vp.ImageColor3 = BLACK:Lerp(WHITE, k.reveal)
	ui.vp.ImageTransparency = hide(k.silhouette)
	ui.backlight.ImageTransparency = hide(k.backlight)
	ui.glow.ImageTransparency = hide(k.glow)
	for i, b in ui.bars do
		local g = math.clamp(k.outline - (i - 1), 0, 1)
		local len = ui.edge * g
		local th = 0.04 * ui.edge
		b.part.Size = if b.axis == "X"
			then Vector3.new(len, th, th)
			elseif b.axis == "Y" then Vector3.new(th, len, th)
			else Vector3.new(th, th, len)
		b.part.CFrame = spin * CFrame.new(b.pos)
		b.part.Transparency = if g <= 0 then 1 else hide(k.outlineT)
	end
	local abs = r.black.AbsoluteSize
	local cx, cy, unit = abs.X / 2, abs.Y / 2, abs.Y
	for i, m in ui.motes do
		if k.motes then
			local a = i / #ui.motes * 2 * math.pi
			local d = 0.22 * unit + 20 * (tau - Data.SecretOverlay.motes[1])
			m.Position = UDim2.fromOffset(cx + math.cos(a) * d, cy + math.sin(a) * d)
			m.BackgroundTransparency = 0.5 + 0.5 * k.motes
		else
			m.BackgroundTransparency = 1
		end
	end
	for i, dm in ui.diamonds do
		local age = k.breakAge
		if age and age < 0.7 then
			local a = i / #ui.diamonds * 2 * math.pi
			local d = 0.25 * unit + (30 + 30 * ((i * 7) % 16) / 15) * age
			dm.Position = UDim2.fromOffset(cx + math.cos(a) * d, cy + math.sin(a) * d)
			dm.BackgroundTransparency = age / 0.7
		else
			dm.BackgroundTransparency = 1
		end
	end
	ui.ring.Visible = k.pulse ~= nil
	if k.pulse then
		local e = Logic.QuadOut(k.pulse)
		local s = 0.35 + (1.3 - 0.35) * e
		ui.ring.Size = UDim2.fromScale(s, s)
		ui.stroke.Transparency = 0.2 + 0.8 * e
	end
end

-- Restore and cleanup ------------------------------------------------------------------------------------------------

local function setCoreGui(r, hidden)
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

local function setControls(r, off)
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

-- Puts the world back (camera, controls, CoreGui, game UI, rig, Lighting, fx). Idempotent; each step isolated.
local function restore(r)
	if r.restored then
		return
	end
	r.restored = true
	try(RollFx.End)
	if r.saved then
		try(function()
			local cam = workspace.CurrentCamera
			cam.CameraType = r.saved.type
			local subject = r.saved.subject
			if subject == nil or subject.Parent == nil then -- respawned mid-cutscene: follow the new character
				local char = Players.LocalPlayer.Character
				subject = char and char:FindFirstChildOfClass("Humanoid")
			end
			cam.CameraSubject = subject
			cam.CFrame = r.saved.cframe
			cam.FieldOfView = r.saved.fov
		end)
	end
	try(setControls, r, false)
	try(setCoreGui, r, false)
	if r.opts.hideUi and r.uiHidden then
		r.uiHidden = false
		try(r.opts.hideUi, false)
	end
	try(destroyRig, r)
	if r.saved then
		cue("Unduck")
	end
end

local function fireDone(r, aborted)
	if r.doneFired then
		return
	end
	r.doneFired = true
	local cb = r.opts.onDone
	if cb then
		task.spawn(pcall, cb, aborted)
	end
end

local function finish(r, aborted, notify)
	if r.finished then
		return
	end
	r.finished = true
	-- the scores run 1.5 s past the cutscene as a tail over the reward popup: only an abort fades them
	if aborted then
		RollCutsceneSounds.StopTrack(0.3)
		cue("StopAll", 0.008, 0)
	end
	restore(r)
	try(RunService.UnbindFromRenderStep, RunService, STEP_NAME)
	try(ContextActionService.UnbindAction, ContextActionService, Data.Skip.action)
	for _, c in r.conns do
		c:Disconnect()
	end
	table.clear(r.conns)
	if r.gui then
		r.gui:Destroy()
	end
	if notify then
		fireDone(r, aborted)
	end
	if run == r then
		run = nil
	end
end

local function abortSelf(r, reason)
	if reason then
		warn("[RollCutscene] abort: " .. tostring(reason))
	end
	finish(r, true, true)
end

-- Frame ---------------------------------------------------------------------------------------------------------------

local function fireEvents(r, a, b)
	local rarity = r.rarity
	if rarity == nil then
		if not r.reduced and not r.fade then
			for _, e in Logic.EventsBetween(PRE_FX, a, b) do
				RollFx.Event(e[2], e[3])
			end
			for _, e in Logic.EventsBetween(PRE_CUES, a, b) do
				cue(e[2], e[3], e[4])
			end
		end
		return
	end
	if r.fade then
		return
	end
	local final = Logic.FinalStage(rarity)
	if r.reduced then
		local R = Data.Reduced
		local RS = if rarity == "Secret" then R.Secret else nil
		for _, e in Logic.EventsBetween(if RS then RS.cues else R.cues, a, b) do
			cue(e[2], e[3], e[4])
		end
		if a < R.colour[1] and b >= R.colour[1] then
			RollFx.Tint(final)
		end
		if a < R.radial and b >= R.radial then
			RollFx.Event("radial", final)
		end
		if RS and a < RS.qmarks and b >= RS.qmarks then
			for _, q in Data.Rarities.Secret.qmarks do
				qmark(r, q[2], nil)
			end
		end
		return
	end
	local spec = Data.Rarities[rarity]
	for _, e in Logic.EventsBetween(spec.fx, a, b) do
		RollFx.Event(e[2], e[3])
	end
	for _, e in Logic.EventsBetween(spec.colour, a, b) do
		RollFx.Hoop(e[2])
	end
	for _, e in Logic.EventsBetween(spec.cues, a, b) do
		cue(e[2], e[3], e[4])
	end
	for _, e in Logic.EventsBetween(spec.qmarks, a, b) do
		qmark(r, e[2], e[1])
	end
end

local function updateWorld(r, dt, tau)
	local rarity, reduced = r.rarity, r.reduced
	local lift = Logic.LiftAt(rarity, tau, reduced)
	if reduced and tau < Data.Reduced.cutToM then
		lift = 0
	end
	local e = lift / Data.LIFT
	local D = { 0, lift, 0 }
	-- clocks (never stop while the rig is up)
	r.mult = Logic.Approach(r.mult, Logic.SpeedAt(rarity, tau, reduced), dt)
	r.s = Logic.Advance(r.s, dt, r.mult)
	local climb = math.clamp(tau / (if rarity then Data.Ramp.rampEnd[rarity] else Data.HOLD_AT), 0, 1)
	RollFx.Ramp(climb, r.mult, dt)
	r.omega = Logic.Approach(r.omega, Logic.TumbleAt(rarity, tau, reduced), dt)
	r.dieR = Logic.TumbleStep(r.dieR, Logic.TumbleAxis(r.s), r.omega, dt)
	-- camera
	local cam = workspace.CurrentCamera
	local pos, aim, fov, kind, u = Logic.CameraAt(rarity, tau, { D = D, player = r.playerL, reduced = reduced })
	local camCF = r.L * CFrame.lookAt(V(pos), V(aim))
	if not reduced then -- slow one-way drift sideways, eased out over the push so the die ends centred
		camCF *= CFrame.new(Data.Camera.drift * climb * (if kind == "push" then 1 - u else 1), 0, 0)
	end
	if r.knownAt and not reduced then
		local w = Logic.BlendIn(r.elapsed - r.knownAt)
		if w < 1 then
			camCF = r.camFrom:Lerp(camCF, w)
			fov = Logic.Lerp(r.fovFrom, fov, w)
		end
	end
	cam.CFrame = camCF
	cam.FieldOfView = fov
	-- die: keeps its one-way tumble (fastest) right through the push; the camera stays outside the circumradius
	local dieRot = matCF(Vector3.zero, r.dieR)
	if kind == "push" and r.pushStart == nil then
		r.pushStart = tau
	end
	local diePos = r.dieP0:Lerp(V(D), e)
	local dieCF = r.L * CFrame.new(diePos) * dieRot
	r.die:PivotTo(dieCF)
	if r.pips then
		r.pips:PivotTo(dieCF * r.pipsRel)
	end
	if r.shell then
		r.shell.CFrame = dieCF
	end
	r.anchor.CFrame = r.L * CFrame.new(V(D))
	-- surface colour sweep
	local from, to, a = Logic.ColourAt(rarity, tau, reduced)
	setColour(r.dieParts, stageSurface(r, from):Lerp(stageSurface(r, to), a))
	if r.pips and to > 0 then
		setColour(r.pipParts, stagePips(r, from):Lerp(stagePips(r, to), a))
	end
	local su = Logic.SweepAt(rarity, tau, reduced)
	local p = if su then math.sin(math.pi * su) else 0
	if r.shell then
		r.shell.Color = stageSurface(r, math.max(to, 1)):Lerp(WHITE, Data.Sweep.lighten)
		r.shell.Transparency = 1 - 0.45 * p
	end
	r.highlight.FillTransparency = 1 - 0.4 * p
	r.highlight.OutlineTransparency = 1 - p
	r.highlight.OutlineColor = hex(Data.Stages[math.max(to, 1)].fx)
	r.highlight.FillColor = r.highlight.OutlineColor
	-- rings
	local camL = r.L:PointToObjectSpace(cam.CFrame.Position)
	local stage = math.max(Logic.StageAt(rarity and Data.Rarities[rarity].colour, tau), 1)
	local dieCentre = vec(diePos) -- rings revolve about the die centre itself (no sway), so they stay concentric
	for name, ring in r.rings do
		local c, rot = Logic.RingFrame(ring.data, r.s, dieCentre)
		ring.cf = r.L * matCF(V(c), rot) * ring.capRot
		ring.clone:PivotTo(ring.cf)
		local fadeT = 0
		if kind == "push" then
			local n = Logic.RingNormal(ring.data, r.s, ring.n0)
			local R = ring.data.R * Data.MESH_SCALE
			local dmin = math.huge
			for i = 0, 47 do
				local q = Logic.Add(c, Logic.RingPoint(n, R, i / 48 * 2 * math.pi))
				dmin = math.min(dmin, (V(q) - camL).Magnitude)
			end
			fadeT = Logic.RingFade(dmin, ring.data.tube * Data.MESH_SCALE)
		end
		if fadeT ~= ring.fadeT then
			ring.fadeT = fadeT
			for _, part in ring.parts do
				part.LocalTransparencyModifier = fadeT
			end
		end
		if name ~= "Purple" and not reduced then
			local depth = Logic.RingDepth(ring.data, r.s, ring.n0)
			local window = tau >= Data.Whoosh.window and (r.pushStart == nil or tau < r.pushStart)
			if ring.prevDepth and ring.prevDepth < 0 and depth >= 0 and window then
				if r.elapsed - (r.lastWhoosh or -math.huge) >= Data.Whoosh.minGap then
					r.lastWhoosh = r.elapsed
					cue("Whoosh", 0.9 + 0.1 * stage, Data.Whoosh.volume)
				end
			end
			ring.prevDepth = depth
		end
	end
	for _, q in r.qmarks do
		q.scale.Scale = if q.at then Logic.BackOut((tau - q.at) / 0.25) else 1
	end
end

local function step(r, dt)
	local dtv = if r.paused then 0 else dt * r.speed
	r.elapsed += dtv
	local tau = Logic.Clock(r.clock, r.elapsed)
	if r.skip == nil then
		fireEvents(r, r.lastTau, tau)
	end
	r.lastTau = tau
	if not r.restored and not r.fade then
		updateWorld(r, dtv, tau)
	end
	local sched = r.sched or Logic.Schedule("Common", r.reduced, r.fade)
	local overlay = if r.rarity or not r.fade then Logic.OverlayAt(sched, tau) else 1
	if r.skip then
		local k = r.elapsed - r.skip
		if k < Data.Skip.out then
			overlay = math.min(overlay, 1 - k / Data.Skip.out)
		else
			restore(r)
			fireDone(r, false)
			overlay = math.clamp((k - Data.Skip.out) / Data.Skip.up, 0, 1)
			if k >= Data.Skip.out + Data.Skip.up then
				finish(r, false, false)
				return
			end
		end
	end
	r.black.BackgroundTransparency = overlay
	if r.rarity == nil then
		return
	end
	if tau >= sched.restoreAt and not r.restored then
		restore(r)
	end
	if r.rarity == "Secret" and not r.fade and r.restored and r.skip == nil then
		if r.secret == nil then
			buildSecret(r)
		end
		updateSecret(r, tau)
	end
	if tau >= sched.doneAt then
		fireDone(r, false)
	end
	if tau >= sched.total then
		finish(r, false, false)
	end
end

-- API ----------------------------------------------------------------------------------------------------------------

function RollCutscene.IsActive()
	return run ~= nil
end

function RollCutscene.Start(opts)
	if run then
		finish(run, true, true)
	end
	opts = opts or {}
	local reduced = if opts.reduced ~= nil then opts.reduced == true else SettingsLogic.get("reducedMotion") == true
	local r = {
		opts = opts,
		reduced = reduced,
		fade = not RollCutscene.Available(),
		clock = nil,
		elapsed = 0,
		speed = 1,
		paused = false,
		lastTau = -1,
		s = 0,
		mult = 1,
		omega = 0,
		conns = {},
		qmarks = {},
	}
	r.clock = { t0 = 0, holdAt = if r.fade then 0 elseif reduced then Data.REDUCED_HOLD_AT else Data.HOLD_AT }
	r.deadline = os.clock() + Data.WATCHDOG
	run = r
	local ok = try(function()
		makeOverlay(r)
		if r.fade then
			return
		end
		local cam = workspace.CurrentCamera
		r.saved = { type = cam.CameraType, subject = cam.CameraSubject, cframe = cam.CFrame, fov = cam.FieldOfView }
		buildRig(r, station())
		local look = r.L:VectorToObjectSpace(cam.CFrame.LookVector)
		local camPos = r.L:PointToObjectSpace(cam.CFrame.Position)
		r.playerL = { pos = vec(camPos), aim = vec(camPos + look * 40), fov = cam.FieldOfView }
		cam.CameraType = Enum.CameraType.Scriptable
		setControls(r, true)
		try(setCoreGui, r, true)
		if opts.hideUi then
			r.uiHidden = true
			try(opts.hideUi, true)
		end
		local rings = {}
		for _, ring in r.rings do
			table.insert(rings, {
				cf = function()
					return ring.cf
				end,
				nLocal = V(ring.data.nLocal),
				-- carriers ride the sweep tips (farthest from the revolve axis), in the ring's pivot frame
				tip = ring.capRot:VectorToObjectSpace(V(Logic.RingTip(ring.data, 0, ring.n0))),
				R = ring.data.R * Data.MESH_SCALE,
				width = ring.data.trailWidth,
			})
		end
		RollFx.Begin({
			reduced = reduced,
			platform = r.L * CFrame.new(0, Data.PLATFORM_Y, 0), -- L is yaw only, so +Y stays up
			die = function()
				return if r.anchor then r.anchor.Position else r.L.Position
			end,
			camRight = function()
				return workspace.CurrentCamera.CFrame.RightVector
			end,
			rings = rings,
		})
		cue("Duck", 1, 0.35)
		ContextActionService:BindActionAtPriority(Data.Skip.action, function(_, state)
			if state == Enum.UserInputState.Begin then
				RollCutscene.Skip()
			end
			return Enum.ContextActionResult.Sink
		end, false, Data.Skip.priority, table.unpack(SKIP_INPUTS))
		local player = Players.LocalPlayer
		table.insert(
			r.conns,
			player.CharacterAdded:Connect(function()
				abortSelf(r, "respawn")
			end)
		)
		table.insert(
			r.conns,
			GuiService.MenuOpened:Connect(function()
				abortSelf(r, "menu")
			end)
		)
		table.insert(
			r.conns,
			workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
				abortSelf(r, "camera swapped")
			end)
		)
	end)
	if not ok then
		abortSelf(r, "start failed")
		return
	end
	RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt)
		if run ~= r then
			return
		end
		local fine, err = pcall(step, r, dt)
		if not fine then
			abortSelf(r, err)
		elseif run == r and not r.paused and r.speed == 1 and os.clock() > r.deadline then
			abortSelf(r, "watchdog")
		end
	end)
	-- watchdog that does not depend on the render step still running
	local function watchdog()
		if run ~= r then
			return
		end
		local left = r.deadline - os.clock()
		if left <= 0 and not r.paused and r.speed == 1 then
			abortSelf(r, "watchdog")
		else
			task.delay(math.max(left, 1), watchdog)
		end
	end
	task.delay(Data.WATCHDOG, watchdog)
end

function RollCutscene.Known(result)
	local r = run
	if r == nil then
		return 0
	end
	if r.rarity then
		return math.max(r.sched.total - Logic.Clock(r.clock, r.elapsed), 0)
	end
	local rarity, id = Logic.TopRarity(type(result) == "table" and result.Results or nil)
	local tauK = Logic.MarkKnown(r.clock, r.elapsed)
	r.rarity, r.topId = rarity, id
	r.sched = Logic.Schedule(rarity, r.reduced, r.fade)
	r.knownAt = r.elapsed
	local cam = workspace.CurrentCamera
	r.camFrom, r.fovFrom = cam.CFrame, cam.FieldOfView
	r.deadline = os.clock() + Logic.Deadline(0, tauK, rarity, r.reduced, r.fade)
	if not r.reduced and not r.fade then
		cue("Roll_" .. rarity, 1, 0.8, tauK)
		-- the owner's score starts here for the real flow and the admin preview alike, on the cutscene clock
		RollCutsceneSounds.PlayTrack(rarity, function()
			return Logic.Clock(r.clock, r.elapsed)
		end)
	end
	return r.sched.total - tauK
end

function RollCutscene.Skip()
	local r = run
	if r == nil or r.rarity == nil or r.skip or r.doneFired or r.fade then
		return
	end
	local tau = Logic.Clock(r.clock, r.elapsed)
	if tau < Data.Skip.after then
		return
	end
	if r.rarity == "Secret" and r.restored then
		local jump = if r.reduced then Data.Reduced.Secret.ret[1] else Data.Skip.secretJump
		if tau < jump then
			RollCutscene.SetTime(jump)
		end
		return
	end
	r.skip = r.elapsed
	cue("StopAll", 0.008, 0)
	RollCutsceneSounds.StopTrack(0.3)
	try(RollFx.Cancel)
end

function RollCutscene.Abort()
	if run then
		finish(run, true, false)
	end
end
RollCutscene.Stop = RollCutscene.Abort

-- Debug ------------------------------------------------------------------------------------------------------------

function RollCutscene.Play(rarity, opts)
	opts = opts or {}
	RollCutscene.Start(opts)
	if run == nil then
		return
	end
	RollCutscene.Known({ Results = { { Rarity = rarity, Id = opts.id } } })
	if opts.speed then
		RollCutscene.SetSpeed(opts.speed)
	end
	local spec = Data.Rarities[rarity]
	local at = opts.at or (opts.shot and spec and spec.camera[opts.shot] and spec.camera[opts.shot][1])
	if at then
		RollCutscene.SetTime(at)
	end
end

function RollCutscene.SetTime(tau)
	local r = run
	if r == nil or r.clock.tK == nil then
		return
	end
	r.elapsed = r.clock.tK + tau - r.clock.tauK
	r.lastTau = tau
	RollCutsceneSounds.SeekTrack(tau)
	r.knownAt = r.knownAt and math.min(r.knownAt, r.elapsed - Data.BLEND_IN)
end

function RollCutscene.Pause(on)
	if run then
		run.paused = on ~= false
		RollCutsceneSounds.PauseTrack(run.paused)
	end
end

function RollCutscene.SetSpeed(x)
	if run and type(x) == "number" and x > 0 then
		run.speed = x
		RollCutsceneSounds.SpeedTrack(x)
	end
end

function RollCutscene.State()
	local r = run
	if r == nil then
		return nil
	end
	return { tau = Logic.Clock(r.clock, r.elapsed), rarity = r.rarity, paused = r.paused, speed = r.speed }
end

return RollCutscene
