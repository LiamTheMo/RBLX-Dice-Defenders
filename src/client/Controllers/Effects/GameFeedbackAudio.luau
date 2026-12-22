-- Local menu, reward, movement and result feedback share a small player pool.
-- Each region owns its gain and priority so rapid clicks leave room for stingers.
local SoundService = game:GetService("SoundService")
local Settings = require(script.Parent.Parent.Settings.SettingsLogic)
local Assets = require(script.Parent.GameFeedbackAudioAssets)

local GameFeedbackAudio = {}
local LIMITS = { 4, 6, 8 }
local pools = {}
local active = {}
local last = {}
local output

local function refreshOutput()
	local current = SoundService:FindFirstChild("UiAudio")
	if current ~= output then
		for _, pool in pools do
			for _, player in pool do
				player:Destroy()
			end
		end
		table.clear(pools)
		table.clear(active)
		output = current
	end
	return output and output:IsA("AudioDeviceOutput")
end

local function makeVoice(id, pool)
	local player = Instance.new("AudioPlayer")
	player.Name = "Feedback_" .. id
	player.AudioContent = Content.fromUri("rbxassetid://" .. id)
	player.AutoLoad = true
	player.Parent = output
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	table.insert(pool, player)
	return player
end

local function poolFor(id, warm)
	local pool = pools[id]
	if not pool then
		pool = {}
		pools[id] = pool
	end
	while #pool < warm do
		makeVoice(id, pool)
	end
	return pool
end

function GameFeedbackAudio.Preload()
	if not refreshOutput() then
		return
	end
	for _, asset in Assets do
		poolFor(asset.id, if asset.start then 4 else 1)
		if asset.fallback then
			poolFor(asset.fallback, 1)
		end
	end
end

local function gain(setting)
	return Settings.get("masterVolume") * Settings.get(setting) / 10000
end

Settings.onChanged(function(setting)
	for player, voice in active do
		if player.Parent and (setting == "masterVolume" or voice.setting == setting) then
			player.Volume = voice.volume * gain(voice.setting)
		end
	end
end)

local function reserve(priority)
	local count, victim = 0, nil
	for player, voice in active do
		if not player.Parent or not player.IsPlaying then
			active[player] = nil
		else
			count += 1
			if voice.priority < priority and (not victim or voice.priority < active[victim].priority) then
				victim = player
			end
		end
	end
	if count < LIMITS[priority] then
		return true
	end
	return victim ~= nil, victim
end

local function available(id, victim)
	if victim and active[victim].id == id and victim.IsReady then
		return victim
	end
	local pool = poolFor(id, 1)
	for _, player in pool do
		if player.IsReady and not player.IsPlaying then
			return player
		end
	end
	if #pool < LIMITS[3] then
		local player = makeVoice(id, pool)
		if player.IsReady then
			return player
		end
	end
	return nil
end

-- Multiple variants share a short gate so large reward batches remain readable.
local function gate(key)
	if key == "RewardBurst" or key == "RewardScatter" then
		-- Reward groups can start just 60 ms apart. Give the scatter a shared gap
		-- across currencies, dice, and items so their departure cues do not stack.
		return "RewardScatterBatch", 0.30
	elseif string.match(key, "^RewardCollect") then
		return "RewardCollect", 0.04
	elseif string.match(key, "^DiceHit") then
		return "DiceHit", 0.10
	elseif string.match(key, "^TraitClick") then
		return "TraitClick", 0.06
	elseif string.match(key, "^UiPop") then
		return "UiPop", 0.04
	elseif key == "UiHover" then
		return "UiHover", 0.10
	end
	return key, 0.045
end

function GameFeedbackAudio.Play(key, setting, volumeMultiplier, pitch)
	local asset = Assets[key]
	setting = setting or "interfaceVolume"
	if not asset or gain(setting) <= 0 or not refreshOutput() then
		return false
	end
	local gateKey, gap = gate(key)
	local now = os.clock()
	if now - (last[gateKey] or -math.huge) < gap then
		return false
	end
	local admitted, victim = reserve(asset.priority)
	if not admitted then
		return false
	end
	local id, start, finish = asset.id, asset.start, asset.finish
	local player = available(id, victim)
	if not player and asset.fallback then
		id, start, finish = asset.fallback, nil, nil
		player = available(id, victim)
	end
	if not player then
		return false
	end
	last[gateKey] = now
	if victim then
		victim:Stop()
		active[victim] = nil
	end
	local volume = math.clamp(asset.gain * (volumeMultiplier or 1), 0, 1)
	player.PlaybackRegion = if start and finish then NumberRange.new(start, finish) else NumberRange.new(0, 0)
	player.TimePosition = start or 0
	player.PlaybackSpeed = math.clamp(pitch or 1, 0.7, 1.5)
	player.Volume = volume * gain(setting)
	player:SetAttribute("CueName", key)
	player:Play()
	active[player] = { id = id, priority = asset.priority, setting = setting, volume = volume }
	return true
end

return GameFeedbackAudio
