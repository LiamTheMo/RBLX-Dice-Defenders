-- One graph per active arena. The bed goes to the local output, the shared
-- hum goes through the school gates or the street's metro entrances.
local SoundService = game:GetService("SoundService")
local Settings = require(script.Parent.Parent.Settings.SettingsLogic)

local SchoolAudio = {}
local WORLDS = {
	{ name = "Rift", bed = { "RiftAmbience", 130255022667799, 0.068 } },
	{ name = "Rooms", bed = { "RoomsAmbience", 137580537145134, 0.06 } },
	{ name = "Spiral", bed = { "SpiralAmbience", 140516921918312, 0.058 } },
	-- Legends of Uruk: the ids of the spiral town and the rooms stand in until its own loops are made (Assets/SFX/astra/ORDERS_URUK.csv)
	[7] = { name = "Uruk", bed = { "UrukAmbience", 111051917545012, 0.07 } },
	[8] = { name = "Flood", bed = { "FloodAmbience", 95385513188425, 0.075 } },
}
local SCHOOL = {
	name = "School",
	group = "SchoolPortals",
	bed = { "SchoolAmbience", 87048072118116, 0.135 },
	hum = { "SchoolGatePortal", 128360806855694, 0.105 },
	emitter = "SchoolGateEmitter",
	container = "Vfx",
	marker = "PortalSuck",
	anchor = function(item)
		return if item:IsA("BasePart") and item:FindFirstChild("PortalSuck") then item else nil
	end,
}
local STREET = {
	name = "Shibuya",
	group = "ShibuyaMetro",
	bed = { "ShibuyaAmbience", 79274575676461, 0.085 },
	hum = { "MetroHum", 79346249607134, 0.082 },
	emitter = "MetroEmitter",
	container = "Props",
	marker = "Glow_blue",
	anchor = function(item)
		return if item.Name == "MetroEntrance" then item:FindFirstChild("Glow_blue") else nil
	end,
}
local CULLING = {
	name = "Culling",
	group = "CullingBarrier",
	bed = { "CullingAmbience", 75502578700440, 0.09 },
	hum = { "BarrierGate", 102398444130678, 0.095 },
	emitter = "BarrierEmitter",
	container = "Props",
	marker = "BarrierBreach",
	anchor = function(item)
		return if item.Name == "BarrierBreach" then item:FindFirstChild("Body") else nil
	end,
}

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

local function start(map, config)
	local folder = Instance.new("Folder")
	folder.Name = config.name .. "Audio"
	folder.Parent = map
	local bed = loop(folder, config.bed[1], config.bed[2])
	local hum = config.hum and loop(folder, config.hum[1], config.hum[2])
	local routeBoard, closeBoard
	if config == STREET then
		routeBoard, closeBoard = require(script.Parent.BurnAudio).Attach(folder)
	end
	local emitters, connections = {}, {}
	local listener, output, bedLink
	local closed = false

	local function levels()
		local volume = Settings.get("masterVolume") * Settings.get("ambienceVolume") / 10000
		bed.Volume = volume * config.bed[3] * 0.45
		if hum then
			hum.Volume = volume * config.hum[3] * 0.5 / math.max(1, #emitters)
		end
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
		local container = map:FindFirstChild(config.container)
		for _, item in if container then container:GetChildren() else {} do
			local part = config.anchor(item)
			if part and part:IsA("BasePart") then
				local emitter = Instance.new("AudioEmitter")
				emitter.Name = config.emitter
				emitter.AudioInteractionGroup = config.group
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
			if routeBoard then
				routeBoard(output)
			end
		end
		if hum and camera and output and not listener then
			listener = Instance.new("AudioListener")
			listener.Name = config.name .. "Listener"
			listener.AudioInteractionGroup = config.group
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
		if child.Name == config.marker then
			task.defer(gates) -- DescendantRemoving runs before the part leaves
		end
	end
	if hum then
		listen(map.DescendantAdded, portalChanged)
		listen(map.DescendantRemoving, portalChanged)
		listen(workspace:GetPropertyChangedSignal("CurrentCamera"), route)
		listen(hum:GetPropertyChangedSignal("IsReady"), levels)
		gates()
	end
	listen(SoundService.ChildAdded, deviceChanged)
	listen(SoundService.ChildRemoved, deviceChanged)
	listen(bed:GetPropertyChangedSignal("IsReady"), levels)
	local unsubscribe = Settings.onChanged(function(key)
		if key == "masterVolume" or key == "ambienceVolume" then
			levels()
		end
	end)
	route()
	return function()
		closed = true
		if closeBoard then
			closeBoard()
		end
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
local function bind(map, config)
	local stop
	local function sync()
		if map:IsDescendantOf(workspace) then
			if not stop then
				stop = start(map, config)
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

function SchoolAudio.BindWorld(map, world)
	if WORLDS[world] then
		bind(map, WORLDS[world])
	end
end

function SchoolAudio.Bind(map)
	bind(map, SCHOOL)
end

function SchoolAudio.BindShibuya(map)
	bind(map, STREET)
end

function SchoolAudio.BindCulling(map)
	bind(map, CULLING)
end

return SchoolAudio
