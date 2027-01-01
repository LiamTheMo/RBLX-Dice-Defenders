-- The Roll station at rest (workspace.Lobby_v3.Pois.RollingStation): the die hovers and tumbles over the lotus while ribbons of
-- light circle it (RollOrbit). While the roll cutscene plays (the station's Rolling attribute, set on this client only) its own
-- ribbons take over: 1 = started, 2 = the climax has burst, which also scatters the crystals.

local RunService = game:GetService("RunService")

local FxLib = require(script.Parent.Effects.FxLib)
local RollStationAudio = require(script.Parent.Effects.RollStationAudio)
local RollCutscene = require(script.Parent.Roll.Cutscene.RollCutscene)
local RollCutsceneSounds = require(script.Parent.Roll.Cutscene.RollCutsceneSounds)
local RollCutsceneData = require(script.Parent.Roll.Cutscene.RollCutsceneData)
local RollOrbit = require(script.Parent.Roll.Cutscene.RollOrbit)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local NetClient = require(script.Parent.NetClient)

local RollStation = {}

local RANGE = 190 -- studs from the camera: nothing moves past it
local SPIN = 0.9 -- rad/s at most (about 7 s per turn)
local HOVER, HOVER_SECS = 1, 8

local rng = Random.new()

local function randomSpin(): Vector3
	local axis = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
	if axis.Magnitude < 0.2 then
		axis = Vector3.yAxis
	end
	return axis.Unit * rng:NextNumber(0.35, SPIN)
end

local function run(station: Model, centre: Vector3, scale: number, onRemoved)
	local tier = if SettingsLogic.get("reducedMotion") == true then "Reduced" else FxLib.Tier(false)
	local at = CFrame.new(centre) * CFrame.Angles(0, math.pi, 0) -- the cutscene's frame, so its ribbons start on these orbits
	local orbit = RollOrbit.new(station, at, scale, RollCutsceneData.CometCount[tier][1], tier == "High")
	orbit.colour(Color3.fromHex(RollCutsceneData.IDLE_LIGHT))
	local rest = {} -- part -> its pose about the die's centre
	local audio = RollStationAudio.new(station, centre, scale)
	for _, name in { "RollingStation_Die", "RollingStation_DiePips" } do
		local part = station:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			rest[part] = CFrame.new(-centre) * part.CFrame
		end
	end

	local function onRolling()
		local rolling = station:GetAttribute("Rolling") or 0
		if audio and rolling ~= 0 then
			audio.stop()
		end
		orbit.enable(rolling == 0)
		local idle, orbiters = station:FindFirstChild("Idle"), station:FindFirstChild("Orbiters")
		for _, d in if idle then idle:GetDescendants() else {} do
			if d:IsA("ParticleEmitter") or d:IsA("Beam") then
				d.Enabled = rolling == 0
			end
		end
		for _, d in if orbiters then orbiters:GetDescendants() else {} do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = if rolling == 2 then 1 else 0
			end
		end
	end
	local rollingConn = station:GetAttributeChangedSignal("Rolling"):Connect(onRolling)
	onRolling()

	local clock, turn, spin, goal, nextGoal = 0, CFrame.new(), Vector3.zero, Vector3.zero, 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not station:IsDescendantOf(workspace) then
			conn:Disconnect()
			rollingConn:Disconnect()
			if audio then
				audio.destroy()
			end
			onRemoved()
			return
		end
		local camera = workspace.CurrentCamera
		if audio and not audio.alive() then
			audio.destroy()
			audio = nil
		end
		if not audio then
			audio = RollStationAudio.new(station, centre, scale)
		end
		if audio then
			local phase = NetClient.Last and NetClient.Last.Phase
			local muted = (station:GetAttribute("Rolling") or 0) ~= 0
				or RollCutscene.IsActive()
				or RollCutsceneSounds.HasScore()
				or (phase ~= nil and phase ~= "Lobby" and phase ~= "Ended") -- "Ended" = back in the lobby after a match
			audio.step(camera, muted)
		end
		if camera == nil or (camera.CFrame.Position - centre).Magnitude > RANGE then
			return
		end
		clock += dt
		orbit.step(clock)
		if clock > nextGoal then
			goal, nextGoal = randomSpin(), clock + rng:NextNumber(3, 6)
		end
		spin = spin:Lerp(goal, math.min(1, dt * 0.8)) -- eases between directions, no snapping
		if spin.Magnitude > 1e-4 then
			turn = CFrame.fromAxisAngle(spin.Unit, spin.Magnitude * dt) * turn
		end
		local pose = CFrame.new(centre + Vector3.yAxis * HOVER * math.sin(clock / HOVER_SECS * 2 * math.pi)) * turn
		for part, offset in rest do
			part.CFrame = pose * offset
		end
	end)
end

function RollStation.Start()
	task.spawn(function()
		local lobby = workspace:WaitForChild("Lobby_v3", 60)
		local pois = lobby and lobby:WaitForChild("Pois", 30)
		if not pois then
			return
		end
		local mounted = {}
		local function mount(station)
			if station.Name ~= "RollingStation" or not station:IsA("Model") or mounted[station] then
				return
			end
			mounted[station] = true
			task.spawn(function()
				local die = station:WaitForChild("RollingStation_Die", 30)
				local centre = station:GetAttribute("Centre")
				if die and station.Parent == pois and typeof(centre) == "Vector3" then
					run(station, centre, station:GetAttribute("Scale") or 1, function()
						mounted[station] = nil
					end)
				else
					mounted[station] = nil
				end
			end)
		end
		pois.ChildAdded:Connect(mount)
		for _, child in pois:GetChildren() do
			mount(child)
		end
	end)
end

return RollStation
