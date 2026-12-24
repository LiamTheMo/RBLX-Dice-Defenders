--!nocheck
-- Studio-only VFX lab. NEVER shipped (not under src/). Run on the CLIENT datamodel in Play via execute_luau:
-- paste this file, then add a call line, e.g.  Lab.Cutscene("M03", {t0 = 5.3, freeze = true})  or  Lab.Aura("CursedKing", false)
-- Lab.Clear() removes everything (also what to call before leaving Play). State lives in workspace._VfxLab + a render-step name,
-- so a later execute_luau call can Clear without the old closure.
local RS = game:GetService("RunService")
local Players = game:GetService("Players")
local STEP = "_VfxLabCam"
local COMP_FOV, COMP_PITCH = 49, 8.13 -- visible-pane compensation: the Studio viewport is partly covered by panes
local Lab = {}

local ctrl = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Controllers")
local function hideGuis() -- marked by attribute so a later execute_luau call can restore them
	for _, g in Players.LocalPlayer.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			g.Enabled = false
			g:SetAttribute("_labHid", true)
		end
	end
end

-- Whatever the cutscene / lobby camera does, this runs after it (Camera+2) and applies FOV 49 + pitch 8.13 (cutscene) or a fixed CFrame (aura).
local function bindCam(fn)
	pcall(function()
		RS:UnbindFromRenderStep(STEP)
	end)
	RS:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, fn)
end

function Lab.Cutscene(id: string, o: { t0: number?, speed: number?, freeze: boolean?, reduced: boolean? }?)
	o = o or {}
	local DC = require(ctrl.Play.DropCutscene.DropCutscene)
	hideGuis()
	bindCam(function()
		local cam = workspace.CurrentCamera
		if workspace:FindFirstChild("DropCutsceneStage") then
			cam.FieldOfView = COMP_FOV
			cam.CFrame = cam.CFrame * CFrame.Angles(-math.rad(COMP_PITCH), 0, 0)
		end
	end)
	if o.snaps then
		return Lab.SnapRun(DC, id, o)
	end
	DC.Play(id, o)
	return DC
end

-- Real cutscene from t=0 with an exact snap list. The show clock is driven by the lab (frozen run + Scrub every frame), emitters get
-- TimeScale = speed, so everything runs slow-mo from the real start. At each snap time the clock and every emitter PAUSE for `hold` s and a
-- marker square (viewport top-left 8x8, colour R255 G0 B=idx*10; green while running) tells the external grabber (_job snaploop.ps1) to take the frame.
-- Clock values below Timing.SHOW_START (0.6, black pre-show) run in wall time and only hold the marker for 0.35 s. Log: Lab.Log / workspace attribute _LabLog.
function Lab.SnapRun(DC, id, o)
	local Timing = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DropCutscene"))
	local SS, speed, hold = Timing.SHOW_START, o.speed or 0.25, o.hold or 1.2
	local snaps = o.snaps
	local o2 = table.clone(o)
	o2.snaps, o2.freeze, o2.t0, o2.speed = nil, true, nil, nil
	local gui = Instance.new("ScreenGui")
	gui.Name = "_LabMark"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 1000
	gui.ResetOnSpawn = false
	local mk = Instance.new("Frame")
	mk.Size = UDim2.fromOffset(8, 8)
	mk.BorderSizePixel = 0
	mk.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
	mk.Parent = gui
	gui.Parent = Players.LocalPlayer.PlayerGui
	local log = {}
	Lab.Log = log
	DC.Play(id, o2)
	local idx, c, last, wall0, pauseEnd = 1, 0, os.clock(), os.clock(), nil
	local function ts(v)
		local stage = workspace:FindFirstChild("DropCutsceneStage")
		if stage then
			for _, e in stage:GetDescendants() do
				if e:IsA("ParticleEmitter") and e.TimeScale ~= v then
					e.TimeScale = v
				end
			end
		end
	end
	local function mark(i)
		mk.BackgroundColor3 = if i then Color3.fromRGB(255, 0, i * 10) else Color3.fromRGB(0, 255, 0)
	end
	pcall(function()
		RS:UnbindFromRenderStep("_VfxLabSnap")
	end)
	RS:BindToRenderStep("_VfxLabSnap", Enum.RenderPriority.Camera.Value + 3, function()
		local now = os.clock()
		local st = DC.State()
		if st.phase == "idle" then
			return
		end
		gui.Enabled = true -- the cutscene disables every ScreenGui when the show starts
		local dt = now - last
		last = now
		local show = st.phase == "show"
		if pauseEnd then
			if now >= pauseEnd then
				pauseEnd = nil
				mark(nil)
				idx += 1
				ts(show and speed or 1)
			end
		elseif idx <= #snaps then
			if not show then
				c = now - wall0
			else
				c = math.max(c, SS) + dt * speed
			end
			local want = snaps[idx]
			if c >= want and (show or want < SS) then
				c = want
				pauseEnd = now + (if want < SS then 0.35 else hold)
				mark(idx)
				if show then
					ts(0)
				end
				table.insert(
					log,
					string.format(
						"snap %d t%d clock=%.3f wall=%.2f",
						idx,
						math.floor(want * 1000 + 0.5),
						c,
						now - wall0
					)
				)
				workspace:SetAttribute("_LabLog", table.concat(log, "\n"))
			end
		elseif show then
			c = c + dt * speed
		end
		if show then
			DC.Scrub(c)
			if not pauseEnd then
				ts(speed)
			end
		end
	end)
	return DC
end

function Lab.Scrub(t: number)
	require(ctrl.Play.DropCutscene.DropCutscene).Scrub(t)
end

function Lab.Clear()
	local stage = workspace:FindFirstChild("_VfxLab")
	if stage and stage:FindFirstChild("Control") then
		return stage.Control:Invoke("Clear")
	end
	pcall(function()
		RS:UnbindFromRenderStep(STEP)
	end)
	pcall(function()
		RS:UnbindFromRenderStep("_VfxLabSnap")
	end)
	local mk = Players.LocalPlayer.PlayerGui:FindFirstChild("_LabMark")
	if mk then
		mk:Destroy()
	end
	pcall(function()
		require(ctrl.Play.DropCutscene.DropCutscene).Abort()
	end)
	local f = workspace:FindFirstChild("_VfxLab")
	if f then
		f:Destroy()
	end
	for _, g in Players.LocalPlayer.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g:GetAttribute("_labHid") then
			g.Enabled = true
			g:SetAttribute("_labHid", nil)
		end
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
end

return Lab
