-- One board mix for both seats, scoped to the active Shibuya map. The four
-- one-shots share a bank but never steal the warning or the continuous fire.
local RunService = game:GetService("RunService")
local MatchClock = require(script.Parent.Parent.MatchClock)
local Settings = require(script.Parent.Parent.Settings.SettingsLogic)

local BurnAudio = {}
local BANK = 118120336664279
local CLIPS = {
	BurnIgnite = { 0.24, 1.14, 0.13 },
	BurnWarn = { 1.38, 2.98, 0.12 },
	BurnPipLost = { 3.22, 4.02, 0.15 },
	BurnDouse = { 4.26, 5.16, 0.15 },
}
local LOOP = 99625076221495
local LENGTH = CLIPS.BurnWarn[2] - CLIPS.BurnWarn[1]
local active

local function voice(folder, name, id)
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.AudioContent = Content.fromUri("rbxassetid://" .. id)
	player.AutoLoad = true
	player.Parent = folder
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.Parent = player
	return player, wire
end

-- Track the nearest real pip deadline. Re-read the match clock for speed
-- changes, and seek into a late warning rather than moving the strike.
local function updateWarning(mix)
	local now = MatchClock.Now()
	local deadline = math.huge
	for _, at in mix.deadlines do
		if at > now then
			deadline = math.min(deadline, at)
		end
	end
	local player = mix.players.BurnWarn
	local left = deadline - now
	if left > LENGTH or not mix.audible or not player.IsReady then
		if player.IsPlaying then
			player:Stop()
		end
		mix.warning = nil
	elseif mix.warning ~= deadline then
		player:Stop()
		mix.mult = MatchClock.Mult()
		player.PlaybackSpeed = 1
		player.TimePosition = CLIPS.BurnWarn[2] - left / mix.mult
		player:Play()
		mix.warning = deadline
	elseif mix.mult ~= MatchClock.Mult() then
		mix.mult = MatchClock.Mult()
		player.TimePosition = CLIPS.BurnWarn[2] - left / mix.mult
	end
	if deadline == math.huge and mix.tick then
		mix.tick:Disconnect()
		mix.tick = nil
	end
end

local function levels(mix)
	local volume = Settings.get("masterVolume") * Settings.get("sfxVolume") / 10000
	mix.audible = mix.output ~= nil and volume > 0
	for name, player in mix.players do
		player.Volume = volume * CLIPS[name][3]
		if not mix.audible and player.IsPlaying then
			player:Stop()
		end
	end
	local loop = mix.loop
	loop.Volume = volume * 0.048
	if mix.audible and mix.burning and loop.IsReady then
		if not loop.IsPlaying then
			loop:Play()
		end
	elseif loop.IsPlaying then
		loop:Stop()
	end
	updateWarning(mix)
end

function BurnAudio.Attach(folder)
	local mix = { players = {}, wires = {}, deadlines = {} }
	for name, clip in CLIPS do
		local player, link = voice(folder, name, BANK)
		player.PlaybackRegion = NumberRange.new(clip[1], clip[2])
		mix.players[name] = player
		table.insert(mix.wires, link)
	end
	local loop, link = voice(folder, "BurnLoop", LOOP)
	loop.Looping = true
	mix.loop = loop
	table.insert(mix.wires, link)
	active = mix
	local ready = loop:GetPropertyChangedSignal("IsReady"):Connect(function()
		levels(mix)
	end)
	local unsubscribe = Settings.onChanged(function(key)
		if key == "masterVolume" or key == "sfxVolume" then
			levels(mix)
		end
	end)
	local function route(output)
		mix.output = output
		for _, wire in mix.wires do
			wire.TargetInstance = output
		end
		levels(mix)
	end
	local function close()
		if active == mix then
			active = nil
		end
		if mix.tick then
			mix.tick:Disconnect()
		end
		unsubscribe()
		ready:Disconnect()
	end
	return route, close
end

function BurnAudio.Sync(groups, events)
	local mix = active
	if not mix then
		return
	end
	mix.burning = next(groups) ~= nil
	table.clear(mix.deadlines)
	for _, group in groups do
		if group.hot and group.deadline then
			table.insert(mix.deadlines, group.deadline)
		end
	end
	if #mix.deadlines > 0 and not mix.tick then
		mix.tick = RunService.Heartbeat:Connect(function()
			updateWarning(mix)
		end)
	end
	levels(mix)
	if mix.audible then
		for name in events do
			local player = mix.players[name]
			if player.IsReady then
				player:Stop()
				player.TimePosition = CLIPS[name][1]
				player:Play()
			end
		end
	end
end

function BurnAudio.Clear()
	local mix = active
	if mix then
		mix.burning = false
		table.clear(mix.deadlines)
		levels(mix)
		for _, player in mix.players do
			player:Stop()
		end
	end
end

return BurnAudio
