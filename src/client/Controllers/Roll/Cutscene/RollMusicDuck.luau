--!strict
-- UiSounds selects the active loop and its gain. Cutscenes change just the
-- multiplier, so a settings change or a map switch never restores stale volume.
local TweenService = game:GetService("TweenService")

local RollMusicDuck = {}
local FACTOR = 0.25
local FADE = 0.3
local active: AudioPlayer?
local level = 0
local ducked = false
local fade: Tween?

local function apply(animate: boolean)
	if fade then
		fade:Cancel()
		fade = nil
	end
	local player = active
	if not player or not player.Parent then
		return
	end
	local target = level * (if ducked then FACTOR else 1)
	if animate and player.IsPlaying then
		local tween = TweenService:Create(player, TweenInfo.new(FADE), { Volume = target })
		fade = tween
		tween:Play()
	else
		player.Volume = target
	end
end

function RollMusicDuck.SetActive(player: AudioPlayer?, volume: number)
	if player == active and volume == level then
		return
	end
	active, level = player, volume
	apply(false)
end

function RollMusicDuck.Duck()
	if not ducked then
		ducked = true
		apply(true)
	end
end

function RollMusicDuck.Restore()
	if ducked then
		ducked = false
		apply(true)
	end
end

return RollMusicDuck
