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

local DropCutscene = require(script.Parent.Play.DropCutscene.DropCutscene)
local Feedback = require(script.Parent.Effects.GameFeedbackAudio)
local FlashStepLogic = require(script.Parent.FlashStepLogic)
local FovOffset = require(script.Parent.Effects.FovOffset)
local LoadingScreen = require(script.Parent.LoadingScreen)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local UiKit = require(script.Parent.UiKit)

local FlashStepController = {}

local player = Players.LocalPlayer
local BIND = "FlashStepCamera"
local FlashStepFx = require(script.Parent.Effects.FlashStepFx)
local STEP_SPACING = 4 -- studs between ground probes along the path
-- The body swept along the path (torso and head; it starts a stud above the floor so low steps do not stop it), and the slightly
-- smaller one that must fit where the step ends.
local BODY, FIT, BODY_UP = Vector3.new(2.4, 4.2, 1.2), Vector3.new(1.8, 4, 0.9), Vector3.yAxis * 0.2
local BODY_GAP = 0.2 -- studs left between the swept body and what stopped it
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
local button: ImageButton? = nil
local conns: { RBXScriptConnection } = {}
local lockUntil = 0 -- os.clock() before which a new step is refused
local step: { [string]: any }? = nil -- the running step
local lag, lagVel, lagDir = 0, 0, Vector3.zero -- camera trail offset (studs) along lagDir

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

-- Studs the body can travel: up to the nearest solid (three rays, plus the whole body swept so corners and pillars beside the rays
-- count), only as far as it fits where it stops, and never past the first stretch with no floor under it.
local function pathLength(character: Model, root: BasePart, dir: Vector3, wanted: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	params.CollisionGroup = root.CollisionGroup -- only what the avatar itself bumps into
	local nearest: number? = nil
	for _, dy in { -2, 0, 1.5 } do
		local hit = workspace:Raycast(root.Position + Vector3.yAxis * dy, dir * (wanted + 2), params)
		if hit and (nearest == nil or hit.Distance < nearest) then
			nearest = hit.Distance
		end
	end
	local length = FlashStepLogic.Travel(wanted, nearest)
	local from = CFrame.lookAt(root.Position + BODY_UP, root.Position + BODY_UP + dir)
	local swept = workspace:Blockcast(from, BODY, dir * (wanted + BODY_GAP), params)
	if swept then
		length = math.min(length, FlashStepLogic.Travel(wanted, swept.Distance, BODY_GAP))
	end
	-- Casts miss anything the body already touches at the start, so the landing spot is checked on its own.
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { character }
	overlap.RespectCanCollide, overlap.CollisionGroup, overlap.MaxParts = true, root.CollisionGroup, 1
	local probe = Instance.new("Part")
	probe.Anchored, probe.CanCollide, probe.CanTouch, probe.Transparency, probe.Size = true, false, false, 1, FIT
	probe.Parent = workspace
	while length >= 1 do
		probe.CFrame = from + dir * length
		if #workspace:GetPartsInPart(probe, overlap) == 0 then
			break
		end
		length -= 1
	end
	probe:Destroy()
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

local function stopCamera()
	RunService:UnbindFromRenderStep(BIND)
	local camera = workspace.CurrentCamera
	if camera then
		FovOffset.Set(camera, "Step", nil)
	end
	lag, lagVel = 0, 0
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
	local u = if active then (s :: any).t / FlashStepLogic.DURATION else 1
	local delta = if reduced() then FlashStepLogic.FOV_DELTA_REDUCED else FlashStepLogic.FOV_DELTA
	-- the widen is the step's own envelope; after the step it eases down with the lag
	local k = if active then FlashStepLogic.FovEnvelope(u) else math.clamp(lag / FlashStepLogic.LAG, 0, 1)
	FovOffset.Set(camera, "Step", delta * k)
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
	end
	if humanoid then
		humanoid.AutoRotate = s.autoRotate
	end
	if s.fx then
		s.fx.finish(s.t < FlashStepLogic.DURATION)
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

-- One step of up to `distance` studs along `toward` (nil: the move input, else the facing). False when none was made.
local function dash(toward: Vector3?, distance: number): boolean
	if not canStep() then
		return false
	end
	local character, humanoid, root = parts()
	if not (character and humanoid and root) then
		return false
	end
	local dir = toward or FlashStepLogic.Direction(humanoid.MoveDirection, root.CFrame.LookVector)
	if dir == nil then
		return false
	end
	local length = pathLength(character, root, dir, distance)
	if length < 1 then
		return false -- boxed in: no step
	end
	lagDir = dir
	local s = {
		t = 0,
		autoRotate = humanoid.AutoRotate,
		dir = dir,
		saved = bodyTargets(character),
		coat = shadowCoat(character),
	}
	step = s
	local start = root.Position
	humanoid.AutoRotate = false
	if not reduced() then
		s.fx = FlashStepFx.Start(character, root, dir, length, SettingsLogic.get("effectsQuality") == "High")
	end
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
		-- Placed from the start point, with no sideways velocity: physics adding its own travel on top carried the body past `length`,
		-- into the wall it was meant to stop at.
		local at = Vector3.new(start.X, r.Position.Y, start.Z) + dir * want
		r.CFrame = CFrame.lookAt(at, at + dir)
		r.AssemblyLinearVelocity = Vector3.yAxis * r.AssemblyLinearVelocity.Y
		if s.fx then
			s.fx.advance(r.Position, want / length)
		end
		if s.t >= FlashStepLogic.DURATION then
			finish(s)
			Feedback.Play("FlashArrival", "sfxVolume")
		end
	end)
	return true
end

function FlashStepController.Step()
	dash(nil, FlashStepLogic.DISTANCE)
end

-- Steps all the way to a spot on the floor (TapController).
function FlashStepController.DashTo(goal: Vector3): boolean
	local _, _, root = parts()
	local way = if root then (goal - root.Position) * Vector3.new(1, 0, 1) else Vector3.zero
	return way.Magnitude >= 1 and dash(way.Unit, way.Magnitude)
end

local function cancel()
	local s = step
	if s then
		finish(s)
	end
	stopCamera()
end

-- A guide or first-match step has blacked out the screen: its bars swallow taps, so the button would do nothing.
local function blackedOut(): boolean
	local pg = player:FindFirstChildOfClass("PlayerGui")
	for _, name in { "WalkthroughDim", "FirstRunDim" } do
		local dim = pg and pg:FindFirstChild(name)
		local bar = dim and dim:IsA("ScreenGui") and dim.Enabled and dim:FindFirstChild("Dim1")
		if bar and bar:IsA("GuiObject") and bar.Visible then
			return true
		end
	end
	return false
end

local function updateButton()
	local _, humanoid = parts()
	local show = humanoid ~= nil
		and humanoid.Health > 0
		and not LoadingScreen.Active
		and not DropCutscene.IsActive()
		and not menuOpen()
		and not blackedOut()
	button.Visible = show
	button.ImageTransparency = if show and canStep() then 0 else 0.5
end

-- Touch devices only (no keyboard): Roblox's own jump button art turned to point right, up and to the left of the jump button.
local function buildButton()
	gui = UiKit.make("ScreenGui", {
		Name = "FlashStep",
		ResetOnSpawn = false,
		DisplayOrder = 5, -- below the lobby menus (6) and the Hud (7)
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	}, player:WaitForChild("PlayerGui"))
	local hit = UiKit.make("ImageButton", {
		Name = "Dash",
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Image = "rbxasset://textures/ui/Input/TouchControlsSheetV2.png",
		ImageRectSize = Vector2.new(144, 144),
		Rotation = 90,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Visible = false,
	}, gui)
	local function fit() -- the jump button is 70 px on phones and 120 px on tablets (Roblox TouchJump): same size, right beside it
		local screen = (gui :: ScreenGui).AbsoluteSize
		local small = math.min(screen.X, screen.Y) <= 500
		hit.Size = if small then UDim2.fromOffset(70, 70) else UDim2.fromOffset(120, 120)
		hit.Position = if small then UDim2.new(1, -122, 1, -107) else UDim2.new(1, -216, 1, -169)
	end
	fit();
	(gui :: ScreenGui):GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	UiKit.wire(hit, function(state)
		hit.ImageRectOffset = if state == "Pressed" then Vector2.new(146, 146) else Vector2.new(1, 146)
	end)
	hit.ImageRectOffset = Vector2.new(1, 146)
	hit.Activated:Connect(FlashStepController.Step) -- Step itself refuses while it is not ready
	button = hit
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
		button:Destroy()
		button = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
end

return FlashStepController
