local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic)
local RollTrackLogic = require(script.Parent.RollTrackLogic)

-- Roll-cutscene cues (tools/make_roll_cutscene_sounds.py). Ids stay nil until uploaded: a cue without an id is a no-op.
-- Pitch is PlaybackSpeed, set per call from the design table; volume here is the cue's base level.
local RollCutsceneSounds = {}

RollCutsceneSounds.CUES = {
	Windup = { id = nil :: number?, volume = 0.8 },
	Whoosh = { id = nil :: number?, volume = 0.7 },
	Accent = { id = nil :: number?, volume = 0.8 },
	Chime = { id = nil :: number?, volume = 0.9 },
	Push = { id = nil :: number?, volume = 0.8 },
	Confirm = { id = nil :: number?, volume = 0.8 },
	QMark = { id = nil :: number?, volume = 0.8 },
	DarkPulse = { id = nil :: number?, volume = 0.6 },
	RiseTone = { id = nil :: number?, volume = 0.7 },
	Impact = { id = nil :: number?, volume = 1.0 },
	SecretChime = { id = nil :: number?, volume = 1.0 },
}

-- Owner-authored full-length scores (Assets/SFX/game/rolling anim), one per rarity; ids in _roll_job/moderation/audio_tracks.md.
-- Only these play: the synthesised CUES above keep nil ids on purpose.
RollCutsceneSounds.TRACKS = {
	Common = 119024546509839,
	Rare = 106892742061115,
	Epic = 140538721967551,
	Legendary = 72969383045100,
	Mythic = 139212878329334,
	Secret = 104450277223907,
} :: { [string]: number? }

-- UiSounds' per-player device ('UiAudio'); SoundService also holds a default output whose Player is nil, so ask by name first.
local function findOutput(): AudioDeviceOutput?
	local ui = SoundService:FindFirstChild("UiAudio")
	if ui and ui:IsA("AudioDeviceOutput") then
		return ui
	end
	return SoundService:FindFirstChildWhichIsA("AudioDeviceOutput")
end

local active: { AudioPlayer } = {}
local track: AudioPlayer? = nil
local trackPaused, trackSpeed, trackAt = false, 1, 0

-- Returns the player, or nil when the cue is unknown, has no id yet, or the volume settings are zero.
function RollCutsceneSounds.Play(cue: string, pitch: number?, volume: number?): AudioPlayer?
	local def = RollCutsceneSounds.CUES[cue]
	if not def or not def.id then
		return nil
	end
	local gain = SettingsLogic.get("masterVolume") * SettingsLogic.get("interfaceVolume") / 10000
	if gain <= 0 then
		return nil
	end
	local output = findOutput()
	if not output then
		return nil
	end

	local player = Instance.new("AudioPlayer")
	player.Name = "RollCut_" .. cue
	player.AudioContent = Content.fromUri("rbxassetid://" .. def.id)
	player.Volume = def.volume * (volume or 1) * gain
	player.PlaybackSpeed = pitch or 1
	player.Parent = output
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	player.Ended:Once(function()
		player:Destroy()
	end)
	table.insert(active, player)
	player:Play()
	return player
end

-- Starts the score for a rarity, joined at the cutscene clock (getTau, read again once the asset is ready, so a slow
-- load still lines up). Replaces a running one. Returns nil when silent.
function RollCutsceneSounds.PlayTrack(rarity: string, getTau: (() -> number)?): AudioPlayer?
	RollCutsceneSounds.StopTrack(0)
	local id = RollTrackLogic.Pick(RollCutsceneSounds.TRACKS, rarity)
	local gain = RollTrackLogic.Gain(SettingsLogic.get("masterVolume"), SettingsLogic.get("interfaceVolume"))
	local output = findOutput()
	if not id or gain <= 0 or not output then
		return nil
	end
	local player = Instance.new("AudioPlayer")
	player.Name = "RollTrack_" .. rarity
	player.AudioContent = Content.fromUri("rbxassetid://" .. id)
	player.Volume = gain
	player.PlaybackSpeed = trackSpeed
	player.Parent = output
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	player.Ended:Once(function()
		if track == player then
			track = nil
		end
		player:Destroy()
	end)
	track = player
	task.spawn(function() -- TimePosition set before the asset is ready is ignored: wait, then seek and play
		local t0 = os.clock()
		while player.Parent and not player.IsReady and os.clock() - t0 < 10 do
			task.wait()
		end
		if track ~= player or not player.Parent then
			return
		end
		if not player.IsReady then
			warn("[RollTrack] " .. rarity .. " (rbxassetid://" .. id .. ") did not load in 10 s")
			return
		end
		player.TimePosition = RollTrackLogic.StartAt(if getTau then getTau() else 0, player.TimeLength)
		if not trackPaused then
			player:Play()
		end
	end)
	return player
end

-- Debug hooks (admin panel SetTime / Pause / SetSpeed): keep the score on the cutscene clock.
function RollCutsceneSounds.SeekTrack(tau: number)
	if track and track.IsReady then
		track.TimePosition = RollTrackLogic.StartAt(tau, track.TimeLength)
	end
end

function RollCutsceneSounds.PauseTrack(on: boolean)
	trackPaused = on
	if track and track.IsReady then
		if on then -- AudioPlayer has no Pause: remember the spot, stop, and rejoin it on resume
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

-- Fades the score out over fadeSec (0 = cut now) and removes it.
function RollCutsceneSounds.StopTrack(fadeSec: number?)
	local player = track
	track = nil
	trackPaused, trackSpeed = false, 1
	if not player or not player.Parent then
		return
	end
	if fadeSec and fadeSec > 0 then
		local tween = TweenService:Create(player, TweenInfo.new(fadeSec), { Volume = 0 })
		tween.Completed:Once(function()
			player:Destroy()
		end)
		tween:Play()
	else
		player:Stop()
		player:Destroy()
	end
end

-- Cuts everything now (Secret blackout, abort); cleanup calls it too.
function RollCutsceneSounds.StopAll()
	RollCutsceneSounds.StopTrack(0)
	for _, player in active do
		if player.Parent then
			player:Stop()
			player:Destroy()
		end
	end
	table.clear(active)
end

return RollCutsceneSounds
