-- One graph per active Cursed School arena. The bed goes to the local
-- output, the shared hum goes through the map's actual entrance portals.
local SoundService = game:GetService("SoundService")
local Settings = require(script.Parent.Parent.Settings.SettingsLogic)

local SchoolAudio = {}
local GROUP = "SchoolPortals"

local function wire(parent, source, target)
	local link = Instance.new("Wire")
	link.SourceInstance = source
	link.TargetInstance = target
	link.Parent = parent
	return link
end

local function loop(folder, name, id)
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.AudioContent = Content.fromUri("rbxassetid://" .. id)
	player.AutoLoad = true
	player.Looping = true
	player.Parent = folder
	return player
end

local function start(map)
	local folder = Instance.new("Folder")
	folder.Name = "SchoolAudio"
	folder.Parent = map
	local bed = loop(folder, "SchoolAmbience", 135015833153916)
	local hum = loop(folder, "SchoolGatePortal", 82634801616157)
	local emitters, connections = {}, {}
	local listener, output, bedLink
	local closed = false

	local function levels()
		local volume = Settings.get("masterVolume") * Settings.get("ambienceVolume") / 10000
		bed.Volume = volume * 0.135
		hum.Volume = volume * 0.105 / math.max(1, #emitters)
		for _, player in { bed, hum } do
			local audible = output and volume > 0 and (player == bed or (listener and #emitters > 0))
			if not audible then
				if player.IsPlaying then
					player:Stop()
				end
			elseif player.IsReady and not player.IsPlaying then
				player:Play()
			end
		end
	end

	local function gates()
		if closed then
			return
		end
		for _, emitter in emitters do
			emitter:Destroy()
		end
		table.clear(emitters)
		local vfx = map:FindFirstChild("Vfx")
		for _, part in if vfx then vfx:GetChildren() else {} do
			if part:IsA("BasePart") and part:FindFirstChild("PortalSuck") then
				local emitter = Instance.new("AudioEmitter")
				emitter.Name = "SchoolGateEmitter"
				emitter.AudioInteractionGroup = GROUP
				-- Overhead board cameras range from 70 to 105 studs away.
				emitter:SetDistanceAttenuation({ [0] = 1, [24] = 1, [68] = 0.78, [106] = 0.45, [145] = 0 })
				emitter.Parent = part
				wire(emitter, hum, emitter)
				table.insert(emitters, emitter)
			end
		end
		levels()
	end

	local function route()
		local device = SoundService:FindFirstChild("UiAudio")
		if device and not device:IsA("AudioDeviceOutput") then
			device = nil
		end
		local camera = workspace.CurrentCamera
		if listener and (camera ~= listener.Parent or device ~= output or not camera) then
			listener:Destroy()
			listener = nil
		end
		if output ~= device then
			if bedLink then
				bedLink:Destroy()
			end
			output = device
			bedLink = if output then wire(bed, bed, output) else nil
		end
		if camera and output and not listener then
			listener = Instance.new("AudioListener")
			listener.Name = "SchoolListener"
			listener.AudioInteractionGroup = GROUP
			listener.Parent = camera
			wire(listener, listener, output)
		end
		levels()
	end

	local function listen(event, handler)
		table.insert(connections, event:Connect(handler))
	end
	local function deviceChanged(device)
		if device.Name == "UiAudio" then
			route()
		end
	end
	local function portalChanged(child)
		if child.Name == "PortalSuck" then
			task.defer(gates) -- DescendantRemoving runs before the part leaves
		end
	end
	listen(map.DescendantAdded, portalChanged)
	listen(map.DescendantRemoving, portalChanged)
	listen(workspace:GetPropertyChangedSignal("CurrentCamera"), route)
	listen(SoundService.ChildAdded, deviceChanged)
	listen(SoundService.ChildRemoved, deviceChanged)
	listen(bed:GetPropertyChangedSignal("IsReady"), levels)
	listen(hum:GetPropertyChangedSignal("IsReady"), levels)
	local unsubscribe = Settings.onChanged(function(key)
		if key == "masterVolume" or key == "ambienceVolume" then
			levels()
		end
	end)
	gates()
	route()
	return function()
		closed = true
		unsubscribe()
		for _, connection in connections do
			connection:Disconnect()
		end
		if listener then
			listener:Destroy()
		end
		for _, emitter in emitters do
			emitter:Destroy()
		end
		folder:Destroy()
	end
end

-- BoardView detaches the entire arena in the lobby and can reuse that same
-- clone next match. Keep only its lifetime hooks while detached.
function SchoolAudio.Bind(map)
	local stop
	local function sync()
		if map:IsDescendantOf(workspace) then
			if not stop then
				stop = start(map)
			end
		elseif stop then
			stop()
			stop = nil
		end
	end
	map.AncestryChanged:Connect(sync)
	map.Destroying:Connect(function()
		if stop then
			stop()
			stop = nil
		end
	end)
	sync()
end

return SchoolAudio
