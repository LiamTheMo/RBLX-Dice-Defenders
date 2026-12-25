-- Camera per phase. During a run (Phase "Playing") a fixed Scriptable camera frames the path and the
-- board (Layout.Camera) and the character is dropped onto the board (Solo, Co-op and Duel) with movement controls on,
-- so the player can walk and jump around the map. When the run ends the character goes back to the lobby's
-- LobbySpawn. The client owns its character, so PivotTo replicates.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage.Shared.Layout)
local Worlds = require(ReplicatedStorage.Shared.Worlds)
local BoardView = require(script.Parent.BoardView)
local CameraFit = require(script.Parent.CameraFit)
local DropCutscene = require(script.Parent.Play.DropCutscene.DropCutscene)
local LoadingScreen = require(script.Parent.LoadingScreen)
local MoveControls = require(script.Parent.MoveControls)
local NetClient = require(script.Parent.NetClient)

local CameraController = {}

local DEFAULT_FOV = 70 -- Roblox's default camera field of view, restored when leaving the board

local onBoard = false
local view = Layout.Camera -- drawn for a PC; `fitted` is that view on this screen
local fitted = view
local arena, seat, layoutWorld = "Solo", 1, 1 -- what the player is looking at
local seen = ""
local dieInHand = false -- a finger drags a die: the thumbstick lies under the left of the board and would walk the character along
local bodyOn = false -- the character is standing on the board
local returnCFrame: CFrame? = nil -- fallback return spot if the lobby has no LobbySpawn

local bounds = Layout.WalkBounds.Solo -- the walkable box of this run's map (see Layout.WalkBounds)

-- The invisible wall: while the body is on the board, keep it inside the courtyard and kill the push into the edge.
local function clampBody()
	if not bodyOn then
		return
	end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (bodyOn and root and root:IsA("BasePart")) then
		return
	end
	local origin, p = Layout.ORIGIN, root.Position
	local x = math.clamp(p.X, origin.X + bounds.MinX, origin.X + bounds.MaxX)
	local z = math.clamp(p.Z, origin.Z + bounds.MinZ, origin.Z + bounds.MaxZ)
	if x ~= p.X or z ~= p.Z then
		local v = root.AssemblyLinearVelocity
		root.CFrame = root.CFrame.Rotation + Vector3.new(x, p.Y, z)
		root.AssemblyLinearVelocity = Vector3.new(if x ~= p.X then 0 else v.X, v.Y, if z ~= p.Z then 0 else v.Z)
	end
end

-- The lobby sea is a non-solid sheet at Y 0 with nothing under it, so a player who jumps in sinks to the kill height.
-- Below this Y (root part sits ~3 studs above the feet) a lobby player is put back on the spawn.
local SEA_RESCUE_Y = -4

local function rescueFromSea()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if bodyOn or not (root and root:IsA("BasePart")) or root.Position.Y > SEA_RESCUE_Y then
		return
	end
	local spawn = workspace:FindFirstChild("LobbySpawn", true)
	if spawn and spawn:IsA("BasePart") then
		character:PivotTo(spawn.CFrame + Vector3.yAxis * 3)
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

local function setControls()
	MoveControls.Hold("Match", onBoard and (dieInHand or not bodyOn))
end

local function setBody(on: boolean)
	local character = Players.LocalPlayer.Character
	if on == bodyOn or (on and character == nil) then
		return
	end
	if character then
		if on then
			local root = character:FindFirstChild("HumanoidRootPart")
			returnCFrame = if root and root:IsA("BasePart") then root.CFrame else nil
			character:PivotTo(CFrame.new(view.LookAt + Vector3.new(0, 4, 0))) -- drops onto the board's centre
		else
			local spawn = workspace:FindFirstChild("LobbySpawn", true)
			local target = if spawn and spawn:IsA("BasePart") then spawn.CFrame + Vector3.yAxis * 3 else returnCFrame
			if target then
				character:PivotTo(target)
			end
		end
	end
	bodyOn = on
	setControls()
end

local function apply()
	local camera = workspace.CurrentCamera
	if camera == nil then
		return
	end
	if onBoard then
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		camera.FieldOfView = fitted.FieldOfView
		camera.CFrame = CFrame.lookAt(fitted.Position, fitted.LookAt)
	elseif
		camera.CameraType == Enum.CameraType.Scriptable
		and not LoadingScreen.Active
		and not DropCutscene.IsActive()
	then -- the drop cutscene owns the camera (and its 35 degree FOV) while it runs
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = DEFAULT_FOV
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
end

local function fit()
	local camera = workspace.CurrentCamera
	if onBoard and camera then
		local size = camera.ViewportSize
		local safe = GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)
		fitted = CameraFit.View(view, arena, seat, layoutWorld, size.X, size.Y, safe.Min.X, size.X - safe.Max.X)
	end
	apply()
end

local cameraConnections: { RBXScriptConnection } = {}

local function watch()
	for _, c in cameraConnections do
		c:Disconnect()
	end
	table.clear(cameraConnections)
	local camera = workspace.CurrentCamera
	if camera then
		cameraConnections = {
			camera:GetPropertyChangedSignal("CameraType"):Connect(apply),
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit),
		}
	end
	fit()
end

local function onState(snapshot)
	local board = snapshot.Phase == "Playing"
	if bodyOn and not board then
		setBody(false) -- the match ended: the body goes back to the lobby
	end
	arena = if snapshot.Mode == "Duel" then "Duel" elseif snapshot.PlayerCount == 2 then "Coop" else "Solo"
	seat = snapshot.Seat or 1
	layoutWorld = snapshot.Map or Worlds.LayoutOf(snapshot.World)
	bounds = Layout.BoundsFor(arena, layoutWorld)
	local nextView = Layout.CameraFor(arena, snapshot.Seat, layoutWorld)
	local sight = `{arena}{seat}{layoutWorld}` -- the two seats of a map share a view, but not what a phone shows of it
	if board ~= onBoard or (board and (nextView ~= view or sight ~= seen)) then
		onBoard, view, seen = board, nextView, sight
		setControls()
		fit()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not board and root and root:IsA("BasePart") then -- back in the lobby: behind the player, not at the match camera's steep angle
			workspace.CurrentCamera.CFrame = CFrame.lookAt(
				root.CFrame:PointToWorldSpace(Vector3.new(0, 6.5, 12)),
				root.Position + Vector3.yAxis * 1.5
			)
		end
	end
	if board and not bodyOn then
		setBody(true) -- retried on the next snapshot while the character is still loading
	end
end

function CameraController.Start()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watch)
	watch()
	NetClient.State:Connect(onState)
	RunService.Heartbeat:Connect(clampBody)
	RunService.Heartbeat:Connect(rescueFromSea)
	RunService.Heartbeat:Connect(function()
		local held = BoardView.HeldByTouch()
		if held ~= dieInHand then
			dieInHand = held
			setControls()
		end
	end)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		bodyOn = false -- a fresh character spawns in the lobby
		setControls()
	end)
	if NetClient.Last then
		onState(NetClient.Last)
	end
end

return CameraController
