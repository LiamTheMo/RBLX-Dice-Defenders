-- The loading screen: a full-screen picture, "LOADING", what is loading right now ("Lobby 40/88", "UI 12/430"), a yellow
-- progress bar and a SKIP button. Preload loads the stages side by side and reports here; the screen goes once the profile
-- and the essentials (lobby, main screen art) are in, or on SKIP; the camera then flies down to the player and the rest loads behind.
-- The picture is the live lobby seen from LOBBY_VIEW (sharp at any resolution): the whole island from above. Until the lobby is in, and on a match
-- server that has none, Sprites.Loading covers it: a picture taken from the same spot, so the change does not show.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Chrome = require(script.Parent.Bag.Chrome)
local NetClient = require(script.Parent.NetClient)
local Parts = require(script.Parent.Bag.Parts)
local Preload = require(script.Parent.Preload)
local Sprites = require(script.Parent.Sprites)
local UiKit = require(script.Parent.UiKit)

local IMAGE = Sprites.Loading
local AMBER = Color3.fromRGB(255, 190, 20) -- the Bag Copies bar colour

-- Camera high over the water south of the bridge: the whole island in one picture (*tune*; the lobby is centred on the origin,
-- its plaza at y 16, its radius about 160).
local LOBBY_VIEW = { Pos = Vector3.new(0, 135, -285), Look = Vector3.new(0, 18, -6), Fov = 55 }
local DEFAULT_FOV = 70
-- After the screen goes, the camera waits where it is until the body exists, then flies to the usual follow position
-- behind it (*tune*): distance back and height above the character, and the flight time.
local CAM_BACK, CAM_UP, FLY_TIME = 12, 6.5, 0.5
-- The screen goes once the server has the profile in (the first real State) and Preload has the essentials (8 seconds at most), or
-- after MAX_WAIT seconds when the profile is late (*tune*). The menus' art, dice icons and dice models keep loading in the background (Preload).
local MAX_WAIT = 30

local KEEP = { LoadingScreen = true, PreloadWarmup = true, TeleportingGui = true, AfkChamber = true } -- gui names that stay on

-- Tells the server the screen is gone: a run waiting on a reserved server (1v1, Solo, Co-op) starts once everyone has said so. Retried: the first tries can land before the remotes exist.
local function sendDone()
	task.spawn(function()
		for _ = 1, 60 do
			if NetClient.Request("LoadingDone") then
				return
			end
			task.wait(1)
		end
	end)
end

local LoadingScreen = { Active = false } -- Active: CameraController leaves the camera alone while the screen holds it

local function ready(snap): boolean
	return snap ~= nil and snap.Phase ~= nil and snap.Phase ~= "Loading"
end

function LoadingScreen.Start()
	if ready(NetClient.Last) and Preload.Ready then
		sendDone() -- everything is already in: no screen at all
		return
	end
	local gui = UiKit.make("ScreenGui", {
		Name = "LoadingScreen",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 900,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	-- Everything else stays hidden until the player is let in (even art that already finished loading): every other
	-- ScreenGui, the ones that appear meanwhile, and Roblox's own top bar, chat and backpack.
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local hidden: { [ScreenGui]: boolean } = {}
	local function hide(inst: Instance)
		if inst:IsA("ScreenGui") and not KEEP[inst.Name] and inst.Enabled then
			hidden[inst] = true
			inst.Enabled = false
		end
	end
	for _, inst in playerGui:GetChildren() do
		hide(inst)
	end
	local added = playerGui.ChildAdded:Connect(hide)
	local coreBefore = {}
	for _, kind in Enum.CoreGuiType:GetEnumItems() do
		if kind ~= Enum.CoreGuiType.All then
			local ok, on = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, kind)
			coreBefore[kind] = ok and on
		end
	end
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)

	local bg = UiKit.make("ImageButton", { -- a button, so it swallows input behind it
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(20, 40, 90),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Image = IMAGE,
		ScaleType = Enum.ScaleType.Crop,
	}, gui)
	local STEP = "LoadingScreenCamera"
	local pose, fov = CFrame.lookAt(LOBBY_VIEW.Pos, LOBBY_VIEW.Look), LOBBY_VIEW.Fov -- what the camera shows this frame
	local live, shown, closed = false, false, false -- live: the camera holds the lobby view; shown: the picture has faded off it
	-- Taken as soon as the lobby exists, behind the picture: a mesh's texture is only made ready once a camera looks at it, so
	-- without this the lobby showed grey floor and rocks for a moment.
	local function holdCamera()
		local snapshot = NetClient.Last
		if live or closed or not workspace:FindFirstChild("Lobby_v3") or (snapshot and snapshot.Phase == "Playing") then
			return
		end
		live = true
		LoadingScreen.Active = true
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function()
			local camera = workspace.CurrentCamera
			if camera then
				camera.CameraType = Enum.CameraType.Scriptable
				camera.FieldOfView = fov
				camera.CFrame = pose
			end
		end)
	end
	local function goLive()
		holdCamera()
		if not live or shown then
			return
		end
		shown = true
		TweenService:Create(bg, TweenInfo.new(0.35), { BackgroundTransparency = 1, ImageTransparency = 1 }):Play()
	end
	local shade = UiKit.make("Frame", { -- darkens the bottom so the text reads over the picture
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.4),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
	}, bg)
	UiKit.make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new(1, 0.25),
	}, shade)

	-- The menus' own pieces, so the font, stroke and bar match every other window: the Bag's Copies bar (Chrome.track, amber,
	-- fill outlined in a darker shade) with its counter inside, and "LOADING" right above it.
	local BAR_H = 18
	local track, fill = Chrome.track(bg, {
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.92),
		Size = UDim2.new(0.42, 0, 0, BAR_H),
		ZIndex = 5,
	}, AMBER)
	local what = Parts.text(track, {
		Name = "Count",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -8, 1, 0),
		Text = "",
		TextSize = 14,
		TextTruncate = Enum.TextTruncate.None,
		ZIndex = 8,
	}, 1)
	Parts.text(bg, {
		Name = "Loading",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.92, -(BAR_H / 2 + 6)),
		Size = UDim2.fromOffset(300, 40),
		Text = "LOADING",
		TextSize = 34,
		ZIndex = 5,
	}, 3)

	local skip = Parts.button(bg, {
		Name = "Skip",
		Style = "Purple",
		Label = "SKIP",
		TextSize = 22,
		Size = UDim2.fromOffset(110, 44), -- >= 44 px: a touch target
	})
	skip.AnchorPoint, skip.Position, skip.ZIndex = Vector2.new(1, 1), UDim2.new(1, -24, 1, -24), 6
	skip.Label.ZIndex = 7

	-- The player is let in: UI and Roblox's own gui back, the camera to the player.
	local function release()
		added:Disconnect()
		for gui_ in hidden do
			gui_.Enabled = true
		end
		for kind, was in coreBefore do
			if was and kind ~= Enum.CoreGuiType.PlayerList then -- the custom TabList owns the player list: never bring Roblox's back
				pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, true)
			end
		end
		if live then
			RunService:UnbindFromRenderStep(STEP)
			LoadingScreen.Active = false
			local camera = workspace.CurrentCamera
			if camera and camera.CameraType == Enum.CameraType.Scriptable then
				camera.FieldOfView = DEFAULT_FOV -- before the type: CameraController answers that change with the match view during a run
				local humanoid = Players.LocalPlayer.Character
					and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					camera.CameraSubject = humanoid
				end
				camera.CameraType = Enum.CameraType.Custom
			end
		end
	end

	-- The camera stays on the lobby view until the character exists (no zoomed-out flash), then flies in behind it.
	local function flyIn()
		local function inMatch(): boolean -- the run began meanwhile: its own camera takes over at once
			return NetClient.Last ~= nil and NetClient.Last.Phase == "Playing"
		end
		local deadline = os.clock() + 20
		local root
		repeat
			local character = Players.LocalPlayer.Character
			root = character and character:FindFirstChild("HumanoidRootPart")
			if not root then
				task.wait(0.05)
			end
		until root or inMatch() or os.clock() > deadline
		if root then
			task.wait(0.1) -- the server turns the body to face the island right after it spawns
			local p, look = root.Position, root.CFrame.LookVector
			local goal = CFrame.lookAt(p - look * CAM_BACK + Vector3.new(0, CAM_UP, 0), p + Vector3.new(0, 2, 0))
			local from, from_fov, t = pose, fov, 0
			while t < FLY_TIME and not inMatch() do
				t += RunService.RenderStepped:Wait()
				local a =
					TweenService:GetValue(math.min(t / FLY_TIME, 1), Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				pose, fov = from:Lerp(goal, a), from_fov + (DEFAULT_FOV - from_fov) * a
			end
		end
		release()
	end

	local function close()
		if closed then
			return
		end
		goLive() -- skipped early: still fly in from the lobby view
		closed = true
		sendDone()
		if live then
			task.spawn(flyIn)
		else
			release()
		end
		bg.Active = false
		for _, child in bg:GetChildren() do
			if child:IsA("GuiObject") then
				child.Visible = false
			end
		end
		TweenService:Create(bg, TweenInfo.new(0.35), { BackgroundTransparency = 1, ImageTransparency = 1 }):Play()
		task.delay(0.4, function()
			gui:Destroy()
		end)
	end
	skip.Activated:Connect(close)
	local function tryClose()
		if Preload.Ready and ready(NetClient.Last) then
			close()
		end
	end
	Preload.Essentials:Connect(tryClose)
	task.spawn(function()
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		holdCamera()
	end)
	NetClient.State:Connect(tryClose)
	task.delay(MAX_WAIT, close)
	Preload.Progress:Connect(function(stage: string, done: number, total: number, overall: number)
		if stage ~= "Lobby" then
			goLive() -- the island is loaded
		end
		what.Text = `{stage} {done}/{total}`
		fill.Visible = overall > 0
		TweenService:Create(fill, TweenInfo.new(0.15), { Size = UDim2.fromScale(math.clamp(overall, 0, 1), 1) }):Play()
	end)
end

return LoadingScreen
