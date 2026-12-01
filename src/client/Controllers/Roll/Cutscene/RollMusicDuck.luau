--!strict
-- Lowers the lobby BGM while the roll cutscene plays (quiet but audible), then brings it back.
-- UiSounds owns the music players and rewrites their Volume on state/settings changes, so this never
-- stores a level of its own: it scales whatever the player has and restores only if nobody else touched it.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local RollMusicDuck = {}

local FACTOR = 0.25 -- 0.4 lobby gain -> 0.1: clearly lower, still heard
local FADE = 0.3

local ducked: { [AudioPlayer]: { before: number, to: number } } = {}

local function lobbyPlayer(): AudioPlayer?
	local p = SoundService:FindFirstChild("LobbyMusic", true)
	return if p and p:IsA("AudioPlayer") then p else nil
end

function RollMusicDuck.Duck()
	local p = lobbyPlayer()
	if not p or ducked[p] or not p.IsPlaying then
		return
	end
	local entry = { before = p.Volume, to = p.Volume * FACTOR }
	ducked[p] = entry
	TweenService:Create(p, TweenInfo.new(FADE), { Volume = entry.to }):Play()
end

-- Safe to call any number of times, including when nothing is ducked.
function RollMusicDuck.Restore()
	for p, entry in ducked do
		ducked[p] = nil
		-- skip if UiSounds already re-synced the volume (e.g. the player changed a setting mid-cutscene)
		if p.Parent and math.abs(p.Volume - entry.to) < 0.02 then
			TweenService:Create(p, TweenInfo.new(FADE), { Volume = entry.before }):Play()
		end
	end
end

return RollMusicDuck
