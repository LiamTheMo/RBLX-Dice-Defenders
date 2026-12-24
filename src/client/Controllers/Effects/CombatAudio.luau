-- A bank shares players across regions. Voice limits apply to the audible cue,
-- so a burst of basic shots cannot fill the slots reserved for a boss release.
local SoundService = game:GetService("SoundService")
local Settings = require(script.Parent.Parent.Settings.SettingsLogic)
local Assets = require(script.Parent.CombatAudioAssets)
local Cues = require(script.Parent.CombatAudioCueData)
local MatchClock = require(script.Parent.Parent.MatchClock)
local CombatAudio = {}

local LIMITS = { 4, 6, 8, 10 }
local MAX_PER_STEM = 3
local RETRY_SECONDS = 15
local born = setmetatable({}, { __mode = "k" }) -- when each voice started loading
local DICE_GAIN = 1.5 -- +3.5 dB over the cue table; bosses play at their own gains
local pools = {}
local active = {}
local last = {}
local nextPrune = 0
local generation = 0
local output

local function refreshOutput()
	local current = SoundService:FindFirstChild("UiAudio")
	if output ~= current then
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
	player.Name = "Combat_" .. id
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

local function poolFor(id)
	if not pools[id] then
		pools[id] = {}
		makeVoice(id, pools[id])
	end
	return pools[id]
end

function CombatAudio.Preload()
	if not refreshOutput() then
		return
	end
	for _, asset in Assets do
		if type(asset) == "table" then
			local pool = poolFor(asset.id)
			while #pool < (asset.warm or 1) do
				makeVoice(asset.id, pool)
			end
			if asset.fallback then
				poolFor(asset.fallback)
			end
		else
			poolFor(asset)
		end
	end
end

local function gain()
	return Settings.get("masterVolume") * Settings.get("sfxVolume") / 10000
end

Settings.onChanged(function(setting)
	if setting == "masterVolume" or setting == "sfxVolume" then
		local scale = gain()
		for player, voice in active do
			if player.Parent then
				player.Volume = voice.volume * scale
			end
		end
	end
end)

-- Reap finished regions and externally stopped players on demand. This avoids
-- per-hit timers and stale Ended callbacks after a player has been reused.
local function reserve(name, priority)
	local count, copies = 0, 0
	local victim, sameStem
	local oldest, oldestStem -- the longest-playing voices of the same priority
	for player, voice in active do
		if not player.Parent or not player.IsPlaying then
			active[player] = nil
		else
			count += 1
			if voice.name == name then
				copies += 1
			end
			if voice.priority < priority and (not victim or voice.priority < active[victim].priority) then
				victim = player
			end
			if
				voice.name == name
				and voice.priority < priority
				and (not sameStem or voice.priority < active[sameStem].priority)
			then
				sameStem = player
			end
			if voice.priority == priority then
				if not oldest or voice.startedAt < active[oldest].startedAt then
					oldest = player
				end
				if voice.name == name and (not oldestStem or voice.startedAt < active[oldestStem].startedAt) then
					oldestStem = player
				end
			end
		end
	end
	-- Full: an ability or boss cue takes over the oldest of its own rank instead of staying silent. Basic shots (priority 1)
	-- are still dropped, or a full board would keep cutting them short.
	if priority > 1 then
		victim, sameStem = victim or oldest, sameStem or oldestStem
	end
	if copies >= MAX_PER_STEM then
		return sameStem ~= nil, sameStem
	end
	if count < LIMITS[priority] then
		return true
	end
	return victim ~= nil, victim
end

local function available(asset, victim)
	local bank = type(asset) == "table"
	local id = if bank then asset.id else asset
	if victim and active[victim].id == id and victim.IsReady then
		return victim
	end
	local pool = poolFor(id)
	local loading = false
	for i = #pool, 1, -1 do
		local player = pool[i]
		if player.Parent ~= output then
			table.remove(pool, i)
		elseif not player.IsReady then
			loading = true
		elseif not player.IsPlaying then
			return player
		end
	end
	if not loading and #pool < (if bank then LIMITS[4] else MAX_PER_STEM) then
		local player = makeVoice(id, pool)
		if player.IsReady then
			return player
		end
	end
	retryStuck(id, pool)
	return nil
end

local function play(name, volume, pitch, priority, preferred, preferredPitch, windup)
	local scale = gain()
	if scale <= 0 or not refreshOutput() then
		return false
	end
	local custom = preferred and Assets[preferred] ~= nil
	local asset = Assets[if custom then preferred else name]
	if not asset then
		return false
	end
	local admitted, victim = reserve(if custom then preferred else name, priority)
	if not admitted then
		return false
	end
	local player = available(asset, victim)
	if not player and custom then
		custom = false
		asset = Assets[name]
		admitted, victim = reserve(name, priority)
		if not admitted or not asset then
			return false
		end
		player = available(asset, victim)
	end
	if not player and type(asset) == "table" and asset.fallback then
		asset = asset.fallback
		player = available(asset, victim)
	end
	if not player then
		return false
	end
	if custom then
		name, pitch = preferred, preferredPitch or 1
	end
	if victim then
		victim:Stop()
		active[victim] = nil
	end
	local start = 0
	if type(asset) == "table" then
		start = asset.start
		player.PlaybackRegion = NumberRange.new(start, asset.finish)
	end
	local level = math.clamp(volume, 0, 0.32)
	player.Volume = level * scale
	player.PlaybackSpeed = math.clamp(pitch, 0.5, 3)
	-- At 3x or after a late packet a warning may need more than 3x pitch.
	-- Skip only its quiet lead so the loud end still lands exactly on the cast.
	if custom and windup and preferredPitch and pitch > 3 and type(asset) == "table" then
		start = asset.finish - (asset.finish - start) * 3 / pitch
	end
	player.TimePosition = start
	player:SetAttribute("CueName", name)
	player:Play()
	active[player] = {
		id = if type(asset) == "table" then asset.id else asset,
		name = name,
		priority = priority,
		volume = level,
		windup = windup,
		startedAt = os.clock(),
	}
	return true, custom
end

function CombatAudio.Clear()
	generation += 1
	table.clear(last)
	for player in active do
		if player.Parent and player.IsPlaying then
			player:Stop()
		end
	end
	table.clear(active)
end

local function allowed(key, gap)
	local now = os.clock()
	if now >= nextPrune then
		nextPrune = now + 20
		for k, at in last do
			if now - at > 30 then
				last[k] = nil
			end
		end
	end
	if now - (last[key] or -math.huge) < gap then
		return false
	end
	last[key] = now
	return true
end

-- Marker offsets have already elapsed in DiceMovePlayer. Schedule only offsets
-- inside this beat and skip a stale transient when a late packet catches up.
local function layer(cue, accent, age, parent)
	local at = if accent then cue.accentAt else cue.onset
	local delay = (at - age) / 1000
	if delay < -0.12 then
		return
	end
	local function fire()
		if accent then
			if not cue.custom then
				play(cue.accent, cue.gain * DICE_GAIN * 0.45, cue.pitch, cue.priority)
			end
			return
		end
		local played, custom =
			play(cue.voice, cue.gain * DICE_GAIN, cue.pitch, cue.priority, cue.preferred, cue.preferredPitch)
		cue.custom = custom
		if cue.accent and cue.accentAt == cue.onset and not custom then
			play(cue.accent, cue.gain * DICE_GAIN * 0.45, cue.pitch, cue.priority)
		end
		return played
	end
	if delay <= 0 then
		return fire()
	end
	local scheduled = generation
	local deadline = os.clock() + delay + 0.12
	task.delay(delay, function()
		if os.clock() <= deadline and scheduled == generation and (parent == nil or parent.Parent ~= nil) then
			fire()
		end
	end)
end

function CombatAudio.Dice(id, phase, beat, ctx)
	local cue = Cues.Dice(id, phase, beat, ctx)
	if not cue then
		return false
	end
	-- A rate-limited cue is handled. Do not replay a generic hit sound for it
	-- through the impact receipt: that would defeat the combat mix limits.
	if not allowed(cue.key, cue.gap) then
		return true
	end
	if cue.group and not allowed(cue.group, 0.08) then
		return true
	end
	local age = ctx.ageMs or 0
	if ctx.impactAudio and cue.onset > age then
		return false -- the synchronous fallback owns this hit
	end
	local played = layer(cue, false, age, ctx.parent)
	if cue.accent and cue.accentAt > cue.onset and not cue.custom then
		layer(cue, true, age, ctx.parent)
	end
	return played == true
end

local function bossRegion(prefix, modelName, info, fallback)
	local key = Cues.BossRegion(prefix, modelName, info)
	return if key and Assets[key] then key else fallback
end

local function stopWarning(source)
	for player, voice in active do
		if voice.windup == source then
			if player.Parent then
				player:Stop()
			end
			active[player] = nil
		end
	end
end

function CombatAudio.Boss(variant, hook, info, modelName)
	local op = info.Info and info.Info.Op
	local source = tostring(info.Id or info.id or info.bossId or modelName or variant)
	-- A cancelled release can arrive without an object record. Always silence
	-- its own warning, even if the equivalent hook was just rate-limited.
	if info.Info and info.Info.Cancelled then
		stopWarning(source)
		return
	end
	if op == "break" and info.Info.Mode == "Cancel" then
		stopWarning(source)
	end
	local key = source .. ":" .. tostring(info.Ability or hook) .. ":" .. hook .. ":" .. tostring(op)
	if hook == "State" or (hook == "Object" and op == "expire") then
		local penalty = Cues.BossPenalty(info)
		-- Empty targets and cleanup records can precede a real loss on the same tick.
		if penalty and allowed(key, 0.16) then
			play("Strike", 0.19, 1, 4, penalty)
		end
		return
	end
	if not allowed(key, 0.16) then
		return
	end
	if hook == "Phase2" or hook == "Phase3" then
		local model = Cues.BossRegion("", modelName, info)
		if model and Assets[model .. hook] then
			play("Impact", 0.21, 1, 4, model .. hook)
		end
		return
	end
	local timbre = Cues.BossTheme(modelName, variant, info.Ability)
	local pair, lead = Cues.Boss(info.Ability)
	if hook == "Windup" or hook == "Cast" or hook == "Killed" then
		stopWarning(source)
	end
	if hook == "Windup" then
		local duration = if type(info.CastAt) == "number"
			then (info.CastAt - MatchClock.Now()) / MatchClock.Mult()
			else lead or 1
		if duration <= 0.08 then
			return
		end
		local rise, pitch = Cues.Rise(modelName, variant, duration, info.Ability)
		local _, custom = play("Charge", 0.16, 0.82 / duration, 4, rise, pitch, source)
		if not custom then
			play(timbre, 0.08, 0.85, 3, nil, nil, source)
		end
	elseif hook == "Cast" then
		play(if pair then pair.cast else timbre, 0.24, 0.9, 4, pair and pair.preferredCast)
	elseif hook == "Impact" then
		local contact = bossRegion("BossContact", modelName, info, pair and pair.preferredImpact)
		play(if pair then pair.impact else "Impact", 0.12, 0.85, 4, contact)
	elseif hook == "Spawned" then
		-- The entrance ends in a quiet idle breath. Its first warning or an
		-- early death takes over the voice, including at double speed.
		play("Charge", 0.18, 0.72, 4, bossRegion("BossSpawn", modelName, info, "BossSpawn"), nil, source)
	elseif hook == "Killed" then
		play("Stone", 0.22, 0.75, 4, bossRegion("BossDeath", modelName, info, "BossDeath"))
	elseif hook == "Object" then
		local prefix = Cues.BossObject(info)
		if prefix and allowed("object:" .. source .. ":" .. op, 0.12) then
			local broken = prefix == "BossBreak"
			play(if broken then "Crystal" else "Pop", 0.12, 0.9, 2, bossRegion(prefix, modelName, info, prefix))
		end
	end
end

return CombatAudio
