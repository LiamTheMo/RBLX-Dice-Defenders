--!strict
-- UiSounds selects the active loop and its gain. Cutscenes change just the
-- multiplier, so a settings change or a map switch never restores stale volume.
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Music = require(script.Parent.Parent.Parent.Effects.StoryMusic)
local Settings = require(script.Parent.Parent.Parent.Settings.SettingsLogic)

local RollMusicDuck = {}
local FACTOR = 0.25
local FADE = 0.3
local active: AudioPlayer?
local level = 0
local ducked = false
local cinematic = false
local silent = false
local fade: Tween?

-- The admin preview can start before its controller has received the normal
-- music selection. Adopt the current loop at its configured, unducked gain.
local function resolveActive()
	if active and active.Parent then
		return false
	end
	local device = SoundService:FindFirstChild("UiAudio")
	if not device then
		return false
	end
	local gains = { [Music.Lobby.name] = Music.Lobby.gain, [Music.Battle.name] = Music.Battle.gain }
	for _, track in Music.ByWorld do
		gains[track.name] = track.gain
	end
	for _, child in device:GetChildren() do
		local base = gains[child.Name]
		if child:IsA("AudioPlayer") and child.IsPlaying and base then
			active = child
			level = base * Settings.get("masterVolume") * Settings.get("musicVolume") / 10000
			return true
		end
	end
	return false
end

local function apply(animate: boolean)
	if fade then
		fade:Cancel()
		fade = nil
	end
	local player = active
	if not player or not player.Parent then
		return
	end
	local target = if silent or cinematic then 0 else level * (if ducked then FACTOR else 1)
	if animate and player.IsPlaying then
		local tween = TweenService:Create(player, TweenInfo.new(FADE), { Volume = target })
		fade = tween
		tween:Play()
	else
		player.Volume = target
	end
end

function RollMusicDuck.SetActive(player: AudioPlayer?, volume: number, fadeIn: boolean?)
	if player == active and volume == level then
		return
	end
	active, level = player, volume
	apply(fadeIn == true)
end

function RollMusicDuck.Duck(fullScore: boolean?)
	local resolved = resolveActive()
	if not ducked or resolved or cinematic ~= (fullScore == true) then
		cinematic = fullScore == true
		ducked = true
		apply(true)
	end
end

-- The Secret roll has an intentional hard rest, including the lobby bed.
function RollMusicDuck.Silence(on: boolean)
	if silent ~= on then
		resolveActive()
		silent = on
		apply(false)
	end
end

function RollMusicDuck.Restore()
	if ducked or silent then
		ducked = false
		silent = false
		cinematic = false
		apply(true)
	end
end

return RollMusicDuck
