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
local LoadingScreen = require(script.Parent.LoadingScreen)
local RarityCell = require(script.Parent.RarityCell)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local SharedSprites = require(script.Parent.SharedSprites)
local UiKit = require(script.Parent.UiKit)

local FlashStepController = {}

local player = Players.LocalPlayer
local BIND = "FlashStepCamera"
local FlashStepFx = require(script.Parent.Effects.FlashStepFx)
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
local INK = Color3.fromRGB(9, 14, 24) -- the lobby HUD's outline
local DASH_HUE = Color3.fromRGB(80, 170, 255)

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
		local delta = want - s.done
		s.done = want
		local v = r.AssemblyLinearVelocity
		r.CFrame = CFrame.lookAt(r.Position + dir * delta, r.Position + dir * (delta + 1))
		r.AssemblyLinearVelocity = Vector3.new(dir.X, 0, dir.Z) * (delta / math.max(dt, 1e-3)) + Vector3.yAxis * v.Y
		if s.fx then
			s.fx.advance(r.Position, want / length)
		end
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
	button.Hit.Visible = show
	button.Art.GroupTransparency = if show and canStep() then 0 else 0.45
end

-- Touch devices only (no keyboard): a round button up and to the left of the jump button, in the style of the lobby's menu cells.
local function buildButton()
	gui = UiKit.make("ScreenGui", {
		Name = "FlashStep",
		ResetOnSpawn = false,
		DisplayOrder = 5, -- below the lobby menus (6) and the Hud (7)
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player:WaitForChild("PlayerGui"))
	local round = UDim.new(0.5, 0)
	local pal = RarityCell.palette(DASH_HUE)
	local hit = UiKit.make("ImageButton", {
		Name = "Dash",
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -124, 1, -124),
		Size = UDim2.fromOffset(68, 68),
		Visible = false,
	}, gui)
	local art = UiKit.make("CanvasGroup", { -- one group, so it dims as a whole while the dash is not ready
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 8, 1, 8), -- room for the outline
	}, hit)
	local scale = UiKit.make("UIScale", {}, art)
	local function disc(parent: Instance, inset: number, color: ColorSequence, rotation: number)
		local d = UiKit.make("Frame", {
			BackgroundColor3 = UiKit.WHITE,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -inset, 1, -inset),
		}, parent)
		UiKit.make("UICorner", { CornerRadius = round }, d)
		UiKit.make("UIGradient", { Color = color, Rotation = rotation }, d)
		return d
	end
	disc(art, 0, ColorSequence.new(INK), 0)
	disc(art, 7, ColorSequence.new(pal.Rim[2], pal.Rim[1]), 90)
	local face = disc(art, 14, ColorSequence.new(pal.Fill[2], pal.Fill[1]), 45)
	local pattern = UiKit.make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = RarityCell.PatternImage,
		ImageTransparency = 0.72,
		Size = UDim2.fromScale(1, 1),
	}, face)
	UiKit.make("UICorner", { CornerRadius = round }, pattern)
	UiKit.make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = SharedSprites.GameFastForward.Image,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(36, 36),
		ZIndex = 2,
	}, art)
	local label = UiKit.make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "Dash",
		TextSize = 15,
		TextColor3 = UiKit.WHITE,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -11),
		Size = UDim2.new(1, 0, 0, 16),
		ZIndex = 3,
	}, art)
	UiKit.make("UIStroke", { Color = INK, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, label)
	UiKit.wire(hit, function(state)
		scale.Scale = if state == "Pressed" then 0.9 else 1
	end)
	hit.Activated:Connect(FlashStepController.Step) -- Step itself refuses while it is not ready
	button = { Hit = hit, Art = art }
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
		button.Hit:Destroy()
		button = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
end

return FlashStepController
