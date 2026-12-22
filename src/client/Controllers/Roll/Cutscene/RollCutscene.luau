-- Roll cutscene director (design.md, data in RollCutsceneData, maths in RollCutsceneLogic, VFX in RollFx). Client-only
-- presentation: the reward is the server's RollResult, decided before this runs; nothing here reads or changes it.
--
-- Public API (one run at a time; every call is safe when nothing is playing):
--   RollCutscene.Available(phase?) -> boolean
--       Station workspace.Lobby_v3.Pois.RollingStation has a Die and its Centre attribute, the camera is within 160 studs of the
--       die and (when given) phase == "Lobby". Start still works when false: it then plays only a short fade.
--   RollCutscene.Start(opts?) -> ()
--       opts = { reduced: boolean?            -- default: the reducedMotion setting
--                onDone: ((aborted: boolean) -> ())?  -- exactly once per run: at the black point (reward goes under the
--                                              black), or with aborted = true when the director aborts itself (watchdog,
--                                              respawn, menu, camera swap, error). Not called by Abort()/Stop().
--                onCue: ((name, pitch, volume, at?) -> ())?  -- optional observer of the director's audio events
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
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Data = require(script.Parent.RollCutsceneData)
local Logic = require(script.Parent.RollCutsceneLogic)
local RollFx = require(script.Parent.RollFx)
local RollOrbit = require(script.Parent.RollOrbit)
local RollCutsceneSounds = require(script.Parent.RollCutsceneSounds)
local RollMusicDuck = require(script.Parent.RollMusicDuck)
local SecretVoid = require(script.Parent.SecretVoid)
local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic)

local RollCutscene = {}

local STEP_NAME = "RollCut"
local SKIP_INPUTS = {
	Enum.KeyCode.ButtonA,
	Enum.KeyCode.Space,
	Enum.KeyCode.Return,
}
local PRE_FX = { { 0, "stage", 1 } } -- shared beats that run before the rarity is known
local PRE_CUES = { { 0, "Windup", 1.0, 0.8 } }
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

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
	if name ~= "Duck" and name ~= "Unduck" then
		try(RollCutsceneSounds.Play, name, pitch, volume)
	end
	local cb = run and run.opts.onCue
	if cb then
		task.spawn(pcall, cb, name, pitch or 1, volume or 1, at)
	end
end

function RollCutscene.Available(phase)
	if phase ~= nil and phase ~= Data.Availability.phase and phase ~= "Ended" then
		return false
	end
	local st = station()
	local die = st and find(st, "Die")
	if die == nil or typeof(st:GetAttribute("Centre")) ~= "Vector3" then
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
	-- L is yaw only (+Y up, +Z toward the stairs), centred on the die's rest point; its distances are design studs, which the
	-- station's Scale turns into world studs.
	local S = st:GetAttribute("Scale") or 1
	local L = CFrame.new(st:GetAttribute("Centre")) * CFrame.Angles(0, math.pi, 0)
	r.S = S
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
	r.orbit = RollOrbit.new(folder, L, S, r.count(6), r.tier == "High")
	r.station = st
	st:SetAttribute("Rolling", 1) -- RollStation hands its own ribbons over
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
	if r.lights then
		r.lights.destroy()
		r.lights = nil
	end
	if r.void then
		r.void.destroy()
		r.void = nil
	end
	if r.hidden then
		for _, p in r.hidden do
			p.LocalTransparencyModifier = 0
		end
		r.hidden = nil
	end
	if r.station then
		r.station:SetAttribute("Rolling", nil)
		r.station = nil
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

-- Light of a stage's ribbons; 0 = the violet of the idle station.
local function stageLight(i)
	return if i == 0 then hex(Data.IDLE_LIGHT) else hex(Data.Stages[i].fx)
end

-- The Secret roll's own scenes (SecretVoid): lights out round the station, then the void after the blackout ---------------

-- Returns true once the void has the camera.
local function updateSecret(r, dt, tau)
	if r.reduced then
		if tau < r.sched.dark[2] then
			return false
		end
		tau = Data.SecretVoid.still
	elseif tau < Data.Rarities.Secret.beats[1] then
		return false
	end
	if r.lights == nil then
		r.lights = SecretVoid.lights(r.folder, r.L, r.S)
	end
	if not r.reduced and tau < Data.SecretVoid.dark[2] then
		local dim, veil, kick = Logic.LightsAt(tau)
		r.lights.set(dim, veil)
		r.kick = kick
		return false
	end
	if not r.inVoid then
		r.inVoid = true
		r.orbit.enable(false)
		r.lights.set(1, 1)
		local air = Lighting:FindFirstChildOfClass("Atmosphere")
		if air then
			air.Density = 0 -- lights.destroy puts it back
		end
		RollFx.Begin({
			reduced = r.reduced,
			scale = r.S,
			platform = r.void.centre * CFrame.new(0, Data.SecretVoid.water * r.S, 0),
			die = function()
				return r.void.die.Position
			end,
			light = hex(Data.Stages[6].fx),
		})
		if not r.reduced then
			r.cut = SecretVoid.cut(r.gui)
		end
	end
	if r.cut then
		r.cut.step(Logic.SlashAt(tau))
	end
	if tau >= Data.SecretVoid.shatter then
		RollFx.Light(r.void.light)
	end
	RollFx.Ramp(if tau >= Data.SecretVoid.shatter then 1 else 0.4, 1, dt)
	r.void.step(tau, dt)
	return true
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
	-- The complete rarity score ends on its authored timeline; an abort fades it.
	if aborted then
		RollCutsceneSounds.StopTrack(0.3)
		cue("StopAll", 0.008, 0)
	else
		RollCutsceneSounds.CancelLoad()
	end
	if r.saved then
		RollMusicDuck.Restore()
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
		for _, e in Logic.EventsBetween(if rarity == "Secret" then R.Secret.cues else R.cues, a, b) do
			cue(e[2], e[3], e[4])
		end
		if a < R.colour[1] and b >= R.colour[1] then
			RollFx.Tint(final)
		end
		if a < R.radial and b >= R.radial then
			RollFx.Event("radial", final)
		end
		return
	end
	local spec = Data.Rarities[rarity]
	for _, e in Logic.EventsBetween(spec.fx, a, b) do
		RollFx.Event(e[2], e[3])
		if e[2] == "radial" and r.station then
			r.station:SetAttribute("Rolling", 2) -- the burst scatters the crystals that circle the die
		end
	end
	for _, e in Logic.EventsBetween(spec.cues, a, b) do
		cue(e[2], e[3], e[4])
	end
end

local function updateWorld(r, dt, tau)
	local rarity, reduced = r.rarity, r.reduced
	if rarity == "Secret" and updateSecret(r, dt, tau) then
		return
	end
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
	local camCF = r.L * CFrame.lookAt(V(pos) * r.S, V(aim) * r.S)
	if not reduced then -- slow one-way drift sideways, eased out over the push so the die ends centred
		camCF *= CFrame.new(r.S * Data.Camera.drift * climb * (if kind == "push" then 1 - u else 1), 0, 0)
	end
	if r.knownAt and not reduced then
		local w = Logic.BlendIn(r.elapsed - r.knownAt)
		if w < 1 then
			camCF = r.camFrom:Lerp(camCF, w)
			fov = Logic.Lerp(r.fovFrom, fov, w)
		end
	end
	cam.CFrame = camCF
	cam.FieldOfView = fov - Data.SecretVoid.kick * (r.kick or 0)
	-- die: keeps its one-way tumble (fastest) right through the push; the camera stays outside the circumradius
	local dieRot = matCF(Vector3.zero, r.dieR)
	local diePos = r.dieP0:Lerp(V(D) * r.S, e)
	local dieCF = r.L * CFrame.new(diePos) * dieRot
	r.die:PivotTo(dieCF)
	if r.pips then
		r.pips:PivotTo(dieCF * r.pipsRel)
	end
	if r.shell then
		r.shell.CFrame = dieCF
	end
	r.anchor.CFrame = r.L * CFrame.new(V(D) * r.S)
	-- surface colour sweep
	local from, to, a = Logic.ColourAt(rarity, tau, reduced)
	setColour(r.dieParts, stageSurface(r, from):Lerp(stageSurface(r, to), a))
	if r.pips and to > 0 then
		setColour(r.pipParts, stagePips(r, from):Lerp(stagePips(r, to), a))
		if to == 6 then
			for _, list in { r.pipParts, r.dieParts } do
				for _, part in list do
					part.Material = Enum.Material.Neon -- the pips burn in the dark, the die takes no light at all
				end
			end
		end
	end
	local su = Logic.SweepAt(rarity, tau, reduced)
	local p = if su then math.sin(math.pi * su) else 0
	if r.shell then
		r.shell.Color = stageSurface(r, math.max(to, 1)):Lerp(WHITE, Data.Sweep.lighten)
		r.shell.Transparency = 1 - 0.45 * p
	end
	r.highlight.FillTransparency = 1 - 0.4 * p
	r.highlight.OutlineTransparency = if to == 6 then 1 - a else 1 - p -- the black die keeps its edge
	r.highlight.OutlineColor = hex(Data.Stages[math.max(to, 1)].fx)
	r.highlight.FillColor = r.highlight.OutlineColor
	-- the ribbons of light
	local stage = math.max(Logic.StageAt(rarity and Data.Rarities[rarity].colour, tau), 1)
	local spread, alpha = Logic.CometSpread(rarity, tau, reduced)
	r.orbit.step(r.s, { mult = r.mult, climb = climb, spread = spread, alpha = alpha, count = r.count(stage) })
	r.orbit.colour(stageLight(from):Lerp(stageLight(to), a))
	if not reduced then
		local depth = Logic.Dot(Logic.CometPoint(Data.Comets[1], r.s, climb, 1), Data.DepthAxis)
		local window = tau >= Data.Whoosh.window and spread == 1
		if r.prevDepth and r.prevDepth < 0 and depth >= 0 and window then
			if r.elapsed - (r.lastWhoosh or -math.huge) >= Data.Whoosh.minGap then
				r.lastWhoosh = r.elapsed
				cue("Whoosh", 0.9 + 0.1 * stage, Data.Whoosh.volume)
			end
		end
		r.prevDepth = depth
	end
end

local function step(r, dt)
	local dtv = if r.paused then 0 else dt * r.speed
	r.elapsed += dtv
	local tau = Logic.Clock(r.clock, r.elapsed)
	if not r.reduced and not r.fade and not r.skip then
		RollCutsceneSounds.SyncTrack(tau)
	end
	local secretRest = r.rarity == "Secret"
		and not r.reduced
		and not r.fade
		and not r.skip
		and tau >= Data.Rarities.Secret.cut
		and tau < Data.SecretVoid.slash[1]
	RollMusicDuck.Silence(secretRest == true)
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
	RollCutsceneSounds.StopAll()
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
		tier = RollFx.TierFor(reduced),
	}
	r.count = function(stage)
		return Data.CometCount[r.tier][stage]
	end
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
		r.playerL = { pos = vec(camPos / r.S), aim = vec(camPos / r.S + look * 40), fov = cam.FieldOfView }
		cam.CameraType = Enum.CameraType.Scriptable
		setControls(r, true)
		try(setCoreGui, r, true)
		if opts.hideUi then
			r.uiHidden = true
			try(opts.hideUi, true)
		end
		RollFx.Begin({
			reduced = reduced,
			scale = r.S,
			platform = r.L * CFrame.new(0, Data.PLATFORM_Y * r.S, 0), -- L is yaw only, so +Y stays up
			die = function()
				return if r.anchor then r.anchor.Position else r.L.Position
			end,
		})
		RollMusicDuck.Duck()
		cue("Duck", 1, 0.35)
		-- The roll cannot be skipped by the player: the keys are only sunk so they do not move the character.
		ContextActionService:BindActionAtPriority(Data.Skip.action, function()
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
	if rarity == "Secret" and not r.fade then -- now: the engine takes a second or two to draw new parts
		local built = try(function()
			r.void = SecretVoid.new(r.folder, r.L, r.S, id, r.die, r.tier == "High", 3)
		end)
		if not built then
			abortSelf(r, "void failed")
			return 0
		end
	end
	r.knownAt = r.elapsed
	local cam = workspace.CurrentCamera
	r.camFrom, r.fovFrom = cam.CFrame, cam.FieldOfView
	r.deadline = os.clock() + Logic.Deadline(0, tauK, rarity, r.reduced, r.fade)
	if not r.reduced and not r.fade then
		cue("Roll_" .. rarity, 1, 0.8, tauK)
		-- The full score joins the cutscene clock for both live rolls and previews.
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
