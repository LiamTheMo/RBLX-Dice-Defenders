local TweenService = game:GetService("TweenService")
local Cinema = require(script.Parent.Parent.Parent.Effects.CinematicAudio)
local Assets = require(script.Parent.Parent.Parent.Effects.CinematicAudioAssets)
local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic)
local RollTrackLogic = require(script.Parent.RollTrackLogic)

local RollCutsceneSounds = {}
local levels = {
	Windup = 0.8,
	Whoosh = 0.7,
	Accent = 0.8,
	Chime = 0.9,
	Push = 0.8,
	Confirm = 0.8,
	QMark = 0.8,
	DarkPulse = 0.6,
	RiseTone = 0.7,
	Impact = 1,
	SecretChime = 1,
}

local active = {}
local pending: Cinema.Source?
local track: AudioPlayer?
local trackPaused, trackSpeed, trackAt = false, 1, 0
local scoreStarted = false
local nextCorrection = 0

local function gain()
	return 0.45 * RollTrackLogic.Gain(SettingsLogic.get("masterVolume"), SettingsLogic.get("interfaceVolume"))
end

SettingsLogic.onChanged(function(setting)
	if setting == "masterVolume" or setting == "interfaceVolume" then
		local scale = gain()
		if track then
			track.Volume = scale
		end
		for player, level in active do
			player.Volume = level * scale
		end
	end
end)

local function stopCues()
	for player in active do
		player:Destroy()
	end
	table.clear(active)
end

-- Reduced motion uses these short cues. In a full roll, only play them until
-- the score joins. The Secret blackout mutes the cues inside the score's rest.
function RollCutsceneSounds.Play(cue: string, pitch: number?, volume: number?): AudioPlayer?
	if cue == "StopAll" then
		stopCues()
		return nil
	end
	local level, region = levels[cue], Assets.Regions[cue]
	if scoreStarted or trackPaused or not level or not region or gain() <= 0 then
		return nil
	end
	local source = Cinema.Load(region.id, nil, region)
	if not source then
		return nil
	end
	local player = source.player
	local speed = (pitch or 1) * trackSpeed
	local started = os.clock()
	active[player] = level * (volume or 1)
	task.spawn(function()
		while active[player] and not player.IsReady and os.clock() - started < 0.12 do
			task.wait()
		end
		if not active[player] then
			return
		end
		local age = (os.clock() - started) * speed
		local at = Cinema.Position(region, player.TimeLength, age, false)
		if not at or not player.IsReady then
			active[player] = nil
			player:Destroy()
			return
		end
		Cinema.Connect(source, "RollCut_" .. cue, false)
		player.PlaybackSpeed = speed
		player.Volume = active[player] * gain()
		player.TimePosition = at
		player.Ended:Once(function()
			active[player] = nil
			player:Destroy()
		end)
		player:Play()
	end)
	return player
end

-- Resolve a single score per roll. Never switch takes mid-phrase.
function RollCutsceneSounds.PlayTrack(rarity: string, getTau: (() -> number)?): AudioPlayer?
	if track or pending then
		RollCutsceneSounds.StopTrack(0)
	end
	if gain() <= 0 then
		return nil
	end
	local primary = RollTrackLogic.Pick(Assets.RollTracks, rarity)
	local legacy = RollTrackLogic.Pick(Assets.FallbackRollTracks, rarity)
	local source = Cinema.Load(primary, legacy, nil)
	if not source then
		return nil
	end
	pending = source
	task.spawn(function()
		local started = os.clock()
		while pending == source and os.clock() - started < 10 do
			-- A prewarmed shrine score should win even if the older fallback
			-- happens to finish loading a fraction of a second earlier.
			if (source.player.IsReady or os.clock() - started >= 0.35) and Cinema.Ready(source) then
				break
			end
			task.wait()
		end
		if pending ~= source then
			return
		end
		pending = nil
		local player = source.player
		local tau = if getTau then getTau() else trackAt
		if not player.IsReady or tau >= player.TimeLength then
			Cinema.Discard(source)
			return
		end
		stopCues()
		track = player
		scoreStarted = true
		Cinema.Connect(source, "RollTrack_" .. rarity, false)
		player.Volume = gain()
		player.PlaybackSpeed = trackSpeed
		trackAt = RollTrackLogic.StartAt(tau, player.TimeLength)
		nextCorrection = os.clock() + 0.1
		player.TimePosition = trackAt
		player.Ended:Once(function()
			if track == player then
				track = nil
			end
			player:Destroy()
		end)
		if not trackPaused then
			player:Play()
		end
	end)
	return source.player
end

function RollCutsceneSounds.SeekTrack(tau: number)
	stopCues()
	trackAt = tau
	if track then
		trackAt = RollTrackLogic.StartAt(tau, track.TimeLength)
		track.TimePosition = trackAt
	end
	nextCorrection = os.clock() + 0.15
end

-- An unusually long render frame can advance the visual clock faster than
-- the audio device's initial playback. Correct only a perceptible drift;
-- ordinary frame-to-frame jitter must not repeatedly seek a sustained note.
function RollCutsceneSounds.SyncTrack(tau: number)
	local player = track
	local now = os.clock()
	if player and player.IsPlaying and not trackPaused and now >= nextCorrection and tau < player.TimeLength then
		if math.abs(player.TimePosition - tau) > 0.12 then
			trackAt = RollTrackLogic.StartAt(tau, player.TimeLength)
			player.TimePosition = trackAt
			nextCorrection = now + 0.25
		end
	end
end

function RollCutsceneSounds.PauseTrack(on: boolean)
	if on == trackPaused then
		return
	end
	trackPaused = on
	if on then
		stopCues()
	end
	if track then
		if on then
			trackAt = track.TimePosition
			track:Stop()
		else
			track.TimePosition = trackAt
			track:Play()
		end
	end
end

function RollCutsceneSounds.SpeedTrack(x: number)
	trackSpeed = x
	if track then
		track.PlaybackSpeed = x
	end
end

function RollCutsceneSounds.CancelLoad()
	if pending then
		Cinema.Discard(pending)
		pending = nil
	end
end

function RollCutsceneSounds.HasScore(): boolean
	return track ~= nil or pending ~= nil
end

function RollCutsceneSounds.StopTrack(fadeSec: number?)
	RollCutsceneSounds.CancelLoad()
	stopCues()
	local player = track
	track = nil
	scoreStarted = false
	trackPaused, trackSpeed, trackAt = false, 1, 0
	nextCorrection = 0
	if not player or not player.Parent then
		return
	end
	if fadeSec and fadeSec > 0 and player.IsPlaying then
		local tween = TweenService:Create(player, TweenInfo.new(fadeSec), { Volume = 0 })
		tween.Completed:Once(function()
			player:Destroy()
		end)
		tween:Play()
	else
		player:Destroy()
	end
end

function RollCutsceneSounds.StopAll()
	RollCutsceneSounds.StopTrack(0)
end

return RollCutsceneSounds
