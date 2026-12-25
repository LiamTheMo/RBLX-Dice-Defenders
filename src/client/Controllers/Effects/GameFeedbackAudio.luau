-- Local menu, reward, movement and result feedback share a small player pool.
-- Each region owns its gain and priority so rapid clicks leave room for stingers.
local SoundService = game:GetService("SoundService")
local Settings = require(script.Parent.Parent.Settings.SettingsLogic)
local Assets = require(script.Parent.GameFeedbackAudioAssets)

local GameFeedbackAudio = {}
local LIMITS = { 4, 6, 8 }
local RETRY_SECONDS = 15
local born = setmetatable({}, { __mode = "k" }) -- when each voice started loading
local pools = {}
local active = {}
local last = {}
local output
local NAVIGATION = { UiClick = true, UiOpen = true, UiClose = true }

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
	born[player] = os.clock()
	return player
end

-- A failed download never becomes ready and is not retried by the engine: swap such a voice for a fresh one, or its whole
-- bank stays silent for the session.
local function retryStuck(id, pool)
	for i, player in pool do
		if not player.IsReady and os.clock() - (born[player] or 0) > RETRY_SECONDS then
			born[player] = nil
			player:Destroy()
			table.remove(pool, i)
			makeVoice(id, pool)
			return
		end
	end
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
		poolFor(asset.id, asset.warm or (if asset.start then 4 else 1))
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

local function reserve(priority, key)
	local count, victim = 0, nil
	local oldest -- the longest-playing voice of the same priority
	local navigationVoice
	for player, voice in active do
		if not player.Parent or not player.IsPlaying then
			active[player] = nil
		else
			count += 1
			if NAVIGATION[key] and NAVIGATION[voice.key] then
				navigationVoice = player
			end
			if
				not voice.show
				and voice.priority < priority
				and (not victim or voice.priority < active[victim].priority)
			then
				victim = player
			end
			if
				voice.priority == priority
				and not voice.show
				and not NAVIGATION[voice.key]
				and (not oldest or voice.startedAt < active[oldest].startedAt)
			then
				oldest = player
			end
		end
	end
	-- Deliberate actions replace the preceding action cue. Hover uses its own
	-- voices so the short sounds can overlap during rapid pointer movement.
	if navigationVoice then
		return true, navigationVoice
	end
	if count < LIMITS[priority] then
		return true
	end
	-- Full: the new cue takes over the voice nearest its end, so a click in a busy fight is still heard.
	victim = victim or oldest
	return victim ~= nil, victim
end

local function available(id, victim, single)
	if victim and active[victim].id == id and victim.IsReady then
		return victim
	end
	local pool = poolFor(id, 1)
	for _, player in pool do
		if player.IsReady and not player.IsPlaying then
			return player
		end
	end
	if not single and #pool < LIMITS[3] then
		local player = makeVoice(id, pool)
		if player.IsReady then
			return player
		end
	end
	retryStuck(id, pool)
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
		return "UiPop", 0.075
	elseif key == "UiHover" then
		return "UiHover", 0.045
	elseif key == "UiClick" then
		return "UiClick", 0.08
	end
	return key, 0.045
end

local function play(key, setting, volumeMultiplier, pitch, show, age)
	local asset = Assets[key]
	setting = setting or "interfaceVolume"
	if not asset or (not show and gain(setting) <= 0) or not refreshOutput() then
		return false
	end
	local gateKey, gap = gate(key)
	local now = os.clock()
	if not show and now - (last[gateKey] or -math.huge) < gap then
		return false
	end
	-- The show owns its prewarmed score and bank. Never steal a menu voice
	-- or lose the opening because the ordinary feedback budget is full.
	local victim
	if not show then
		local admitted
		admitted, victim = reserve(asset.priority, key)
		if not admitted then
			return false
		end
	end
	local id, start, finish = asset.id, asset.start, asset.finish
	local player = available(id, victim, show and not start)
	if not player and asset.fallback then
		id, start, finish = asset.fallback, nil, nil
		player = available(id, victim)
	end
	if not player or (age and age >= player.TimeLength) then
		return false
	end
	last[gateKey] = now
	if victim then
		victim:Stop()
		active[victim] = nil
	end
	local volume = math.clamp(asset.gain * (volumeMultiplier or 1), 0, 1)
	player.PlaybackRegion = if start and finish then NumberRange.new(start, finish) else NumberRange.new(0, 0)
	player.TimePosition = (start or 0) + (age or 0)
	player.Looping = asset.looped == true
	player.PlaybackSpeed = math.clamp(pitch or 1, 0.7, 1.5)
	player.Volume = volume * gain(setting)
	player:SetAttribute("CueName", key)
	player:Play()
	active[player] = {
		id = id,
		key = key,
		priority = asset.priority,
		setting = setting,
		volume = volume,
		show = show,
		startedAt = now,
	}
	return true
end

function GameFeedbackAudio.Play(key, setting, volumeMultiplier, pitch)
	return play(key, setting, volumeMultiplier, pitch)
end

-- Give a cold pair a moment to load together before the stage clock starts.
-- A slow or unavailable asset must never block the reward.
function GameFeedbackAudio.PrepareShow(score, scene)
	if not score or not refreshOutput() then
		return
	end
	local deadline = os.clock() + 1.25
	repeat
		local ready = true
		for _, key in { score, scene } do
			local asset = Assets[key]
			if asset and not available(asset.id, nil, true) then
				ready = false
			end
		end
		if ready then
			return
		end
		task.wait()
	until os.clock() >= deadline
end

function GameFeedbackAudio.SetShowGain(show, scale)
	for player, voice in active do
		if voice.show == show and player.Parent and player.IsPlaying then
			player.Volume = voice.volume * gain(voice.setting) * scale
		end
	end
end

function GameFeedbackAudio.PlayShow(show, key, age, pitch)
	local asset = Assets[key]
	return play(key, asset and asset.setting or "sfxVolume", nil, pitch, show, age)
end

function GameFeedbackAudio.StopShow(show)
	for player, voice in active do
		if voice.show == show then
			active[player] = nil
			if player.Parent then
				player:Stop()
			end
		end
	end
end

return GameFeedbackAudio
