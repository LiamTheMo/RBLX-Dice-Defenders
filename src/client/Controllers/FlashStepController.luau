--!strict
-- Flash step: a short eased dash (Q or gamepad L1) with a trailing camera and a FOV widen.
-- The client owns its character, so the move replicates like walking; the server has no movement check to trip.
-- Camera: the default camera keeps following the avatar; a spring-lagged offset (RenderStepped, just after the camera
-- scripts) makes it trail, then eases back. Only while the camera is the default one (the board camera is fixed).
-- Rules live in FlashStepLogic; tunables are its constants (docs/FLASH_STEP.md).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local TweenService = game:GetService("TweenService")

local CastButton = require(script.Parent.CastButton)
local DropCutscene = require(script.Parent.Play.DropCutscene.DropCutscene)
local Feedback = require(script.Parent.Effects.GameFeedbackAudio)
local FlashStepLogic = require(script.Parent.FlashStepLogic)
local LoadingScreen = require(script.Parent.LoadingScreen)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local UiKit = require(script.Parent.UiKit)

local FlashStepController = {}

local player = Players.LocalPlayer
local BIND = "FlashStepCamera"
local STREAK_COUNT = 7
local STEP_SPACING = 4 -- studs between ground probes along the path
local BLOCKED = {
	[Enum.HumanoidStateType.Dead] = true,
	[Enum.HumanoidStateType.Physics] = true,
	[Enum.HumanoidStateType.Ragdoll] = true,
	[Enum.HumanoidStateType.FallingDown] = true,
	[Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.PlatformStanding] = true,
}

local SHADOW = Color3.fromRGB(12, 10, 18)

local gui: ScreenGui? = nil
local button: any = nil
local conns: { RBXScriptConnection } = {}
local lockUntil = 0 -- os.clock() before which a new step is refused
local step: { [string]: any }? = nil -- the running step
local lag, lagVel, lagDir = 0, 0, Vector3.zero -- camera trail offset (studs) along lagDir
local baseFov: number? = nil -- FOV before the step; nil when no widen is applied

local function reduced(): boolean
	return SettingsLogic.get("reducedMotion") == true
end

local function parts()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and root:IsA("BasePart") then
		return character :: Model, humanoid, root
	end
	return nil, nil, nil
end

local function menuOpen(): boolean
	local ok, lobby = pcall(require, script.Parent.Lobby)
	return ok and type(lobby) == "table" and lobby.MenuOpen ~= nil and lobby.MenuOpen() == true
end

local function canStep(): boolean
	local _, humanoid, root = parts()
	if not (humanoid and root) or step ~= nil or os.clock() < lockUntil then
		return false
	end
	return humanoid.Health > 0
		and not BLOCKED[humanoid:GetState()]
		and not humanoid.Sit
		and not root.Anchored
		and UserInputService:GetFocusedTextBox() == nil
		and not LoadingScreen.Active
		and not DropCutscene.IsActive()
		and not menuOpen()
end

-- Nearest solid ahead (three heights so a low or high ledge counts) and the first stretch with no floor under it.
local function pathLength(character: Model, root: BasePart, dir: Vector3, wanted: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local nearest: number? = nil
	for _, dy in { -2, 0, 1.5 } do
		local hit = workspace:Raycast(root.Position + Vector3.yAxis * dy, dir * (wanted + 2), params)
		if hit and (nearest == nil or hit.Distance < nearest) then
			nearest = hit.Distance
		end
	end
	local length = FlashStepLogic.Travel(wanted, nearest)
	local function floorAt(d: number): boolean
		return workspace:Raycast(root.Position + dir * d, Vector3.yAxis * -14, params) ~= nil
	end
	if floorAt(0) then -- airborne at the start: no floor rule
		local d = STEP_SPACING
		while d <= length + 0.01 do
			if not floorAt(math.min(d, length)) then
				return math.max(0, d - STEP_SPACING - 1)
			end
			d += STEP_SPACING
		end
	end
	return length
end

-- Body fade: every visible part/decal of the character goes to Transparency 1 and later back to what it was.
local function bodyTargets(character: Model): { [Instance]: number }
	local saved = {}
	for _, d in character:GetDescendants() do
		if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") or d:IsA("Texture") then
			saved[d] = (d :: any).Transparency
		end
	end
	return saved
end

local function fadeBody(saved: { [Instance]: number }, toHidden: boolean, seconds: number)
	for inst, original in saved do
		if inst.Parent then
			local goal = if toHidden then 1 else original
			if seconds <= 0 then
				(inst :: any).Transparency = goal
			else
				TweenService:Create(inst, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { Transparency = goal }):Play()
			end
		end
	end
end

-- A black coat on the body: solid at the vanish, clears while the body fades back in.
local function shadowCoat(character: Model): Highlight
	local h = Instance.new("Highlight")
	h.FillColor, h.OutlineColor = SHADOW, SHADOW
	h.FillTransparency, h.OutlineTransparency = 0, 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = character
	return h
end

-- Blurred speed lines: soft camera-facing beams along the dash direction that thin out and vanish.
local function streaks(position: Vector3, dir: Vector3)
	if reduced() then
		return
	end
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
	p.Size = Vector3.one
	p.CFrame = CFrame.lookAt(position, position + dir)
	p.Parent = workspace
	for i = 1, STREAK_COUNT do
		local x = (i / (STREAK_COUNT + 1) - 0.5) * 5
		local y = (((i * 37) % 11) / 11 - 0.5) * 5
		local half = 3 + (i % 3)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(x, y, -half), Vector3.new(x, y, half)
		a0.Parent, a1.Parent = p, p
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Texture = "rbxasset://textures/particles/smoke_main.dds"
		b.TextureMode = Enum.TextureMode.Stretch
		b.FaceCamera = true
		b.Color = ColorSequence.new(SHADOW)
		b.Transparency = NumberSequence.new(0.35)
		b.LightEmission = 0
		b.Width0, b.Width1 = 0.7, 0.7
		b.Parent = p
		TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Width0 = 0, Width1 = 0 }):Play()
	end
	Debris:AddItem(p, 0.5)
end

local function stopCamera()
	RunService:UnbindFromRenderStep(BIND)
	local camera = workspace.CurrentCamera
	if camera and baseFov then
		camera.FieldOfView = baseFov
	end
	baseFov, lag, lagVel = nil, 0, 0
end

local function cameraStep(dt: number)
	local camera = workspace.CurrentCamera
	local s = step
	if camera == nil then
		stopCamera()
		return
	end
	local active = s ~= nil
	local target = if active then FlashStepLogic.LAG * FlashStepLogic.EaseOut(math.min(1, (s :: any).t / 0.35)) else 0
	if reduced() then
		target = 0 -- no trail in reduced motion
	end
	lag, lagVel = FlashStepLogic.Spring(lag, lagVel, target, dt)
	if camera.CameraType == Enum.CameraType.Custom then
		camera.CFrame += lagDir * -lag
	end
	if baseFov then
		local u = if active then (s :: any).t / FlashStepLogic.DURATION else 1
		local delta = if reduced() then FlashStepLogic.FOV_DELTA_REDUCED else FlashStepLogic.FOV_DELTA
		-- the widen is the step's own envelope; after the step it eases down with the lag
		local k = if active then FlashStepLogic.FovEnvelope(u) else math.clamp(lag / FlashStepLogic.LAG, 0, 1)
		camera.FieldOfView = baseFov + delta * k
	end
	if not active and math.abs(lag) < 0.02 and math.abs(lagVel) < 0.05 then
		stopCamera()
	end
end

local function finish(s: { [string]: any })
	if step ~= s then
		return
	end
	step = nil
	if s.conn then
		s.conn:Disconnect()
	end
	local _, humanoid, root = parts()
	if root then
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0) -- hand control back at rest; the humanoid re-accelerates
		streaks(root.Position, s.dir)
	end
	if humanoid then
		humanoid.AutoRotate = s.autoRotate
	end
	local alive = humanoid ~= nil and humanoid.Health > 0
	fadeBody(s.saved, false, if alive then FlashStepLogic.REAPPEAR else 0) -- death: restore at once
	local coat: Highlight = s.coat
	if alive then
		TweenService
			:Create(coat, TweenInfo.new(FlashStepLogic.REAPPEAR), { FillTransparency = 1, OutlineTransparency = 1 })
			:Play()
		Debris:AddItem(coat, FlashStepLogic.REAPPEAR + 0.1)
	else
		coat:Destroy()
	end
	lockUntil = os.clock() + FlashStepLogic.REAPPEAR -- no new step until the body is back
	-- the camera spring keeps running by itself until it settles
end

function FlashStepController.Step()
	if not canStep() then
		return
	end
	local character, humanoid, root = parts()
	if not (character and humanoid and root) then
		return
	end
	local dir = FlashStepLogic.Direction(humanoid.MoveDirection, root.CFrame.LookVector)
	if dir == nil then
		return
	end
	local length = pathLength(character, root, dir, FlashStepLogic.DISTANCE)
	if length < 1 then
		return -- boxed in: no step
	end
	local camera = workspace.CurrentCamera
	if camera and baseFov == nil then
		baseFov = camera.FieldOfView
	end
	lagDir = dir
	local s = {
		t = 0,
		done = 0,
		autoRotate = humanoid.AutoRotate,
		dir = dir,
		saved = bodyTargets(character),
		coat = shadowCoat(character),
	}
	step = s
	humanoid.AutoRotate = false
	streaks(root.Position, dir)
	Feedback.Play("FlashVanish", "sfxVolume")
	fadeBody(s.saved, true, FlashStepLogic.VANISH)
	RunService:UnbindFromRenderStep(BIND)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, cameraStep)
	s.conn = RunService.PreSimulation:Connect(function(dt)
		local _, h, r = parts()
		if r == nil or h == nil or h.Health <= 0 or r ~= root then
			finish(s)
			return
		end
		s.t = math.min(s.t + dt, FlashStepLogic.DURATION)
		local want = length * FlashStepLogic.EaseOut(s.t / FlashStepLogic.DURATION)
		local delta = want - s.done
		s.done = want
		local v = r.AssemblyLinearVelocity
		r.CFrame = CFrame.lookAt(r.Position + dir * delta, r.Position + dir * (delta + 1))
		r.AssemblyLinearVelocity = Vector3.new(dir.X, 0, dir.Z) * (delta / math.max(dt, 1e-3)) + Vector3.yAxis * v.Y
		if s.t >= FlashStepLogic.DURATION then
			finish(s)
			Feedback.Play("FlashArrival", "sfxVolume")
		end
	end)
end

local function cancel()
	local s = step
	if s then
		finish(s)
	end
	stopCamera()
end

local function updateButton()
	local _, humanoid = parts()
	local show = humanoid ~= nil
		and humanoid.Health > 0
		and not LoadingScreen.Active
		and not DropCutscene.IsActive()
		and not menuOpen()
	local ready = show and canStep()
	button.Update({ State = if not show then "none" elseif ready then "ready" else "cooling", Fill = 1, CanTap = ready })
end

-- Touch devices only (no keyboard): a round chevron button up and to the left of the jump button.
local function buildButton()
	gui = UiKit.make("ScreenGui", {
		Name = "FlashStep",
		ResetOnSpawn = false,
		DisplayOrder = 5, -- below the lobby menus (6) and the Hud (7)
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	}, player:WaitForChild("PlayerGui"))
	button = CastButton.Create(gui :: ScreenGui, FlashStepController.Step)
	local hit: TextButton = button.Hit
	hit.AnchorPoint = Vector2.new(1, 1)
	hit.Position = UDim2.new(1, -130, 1, -130)
	local star = hit:FindFirstChild("Star")
	if star then
		star:Destroy() -- replaced by the chevrons below
	end
	for i = 0, 1 do
		for _, sign in { 1, -1 } do
			UiKit.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, -6 + i * 12, 0.5, sign * 5),
				Size = UDim2.fromOffset(16, 4),
				Rotation = sign * 40,
				BackgroundColor3 = Color3.fromRGB(190, 225, 255),
				BorderSizePixel = 0,
				ZIndex = 10,
			}, hit)
		end
	end
end

function FlashStepController.Start()
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		buildButton()
		table.insert(conns, RunService.Heartbeat:Connect(updateButton))
	end
	table.insert(
		conns,
		UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
			if processed then
				return
			end
			if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonL1 then
				FlashStepController.Step()
			end
		end)
	)
	table.insert(conns, player.CharacterRemoving:Connect(cancel))
end

function FlashStepController.Destroy()
	cancel()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	if button then
		button.Destroy()
		button = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
end

return FlashStepController
