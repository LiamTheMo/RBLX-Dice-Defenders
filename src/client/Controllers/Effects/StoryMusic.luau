-- The server sends the logical world in the match snapshot. A reused path
-- layout does not change a world's music.
local Waves = require(script.Parent.Parent.WaveTrackLogic)
local StoryMusic = {}
StoryMusic.Boss = { name = "BossMusic", id = 85615717154767, gain = 0.18 }

StoryMusic.Lobby = { name = "LobbyMusic", id = 128818109574804, gain = 0.24 }
StoryMusic.Battle = { name = "BattleMusic", id = 70430417021847, gain = 0.22 }
StoryMusic.Raid = { name = "RaidTheme", id = 134639079879382, gain = 0.18 }
StoryMusic.Culling = { name = "CullingTheme", id = 106079640117651, gain = 0.18 }
StoryMusic.ByWorld = {
	[1] = { name = "RiftDungeon", id = 140737038670459, gain = 0.22 },
	[2] = { name = "InfiniteRooms", id = 121169104992133, gain = 0.22 },
	[3] = { name = "SpiralTown", id = 71517966749873, gain = 0.22 },
	[4] = { name = "CursedSchool", id = 121201860742680, gain = 0.22 },
}

-- BossWave advances when the boss spawns. Use the HUD's schedule instead
-- so the music lasts until the wave ends, even on a one-frame kill.
local function inWaves(s)
	return s and s.Phase == "Playing" and s.RunKind ~= "Raid" and s.Mode ~= "Duel" and (s.Wave or 0) > 0
end

function StoryMusic.WaveCues(previous, current)
	local cleared = inWaves(previous)
		and (current.Phase == "Playing" or current.Phase == "Ended")
		and (current.WavesCompleted or 0) > (previous.WavesCompleted or 0)
	local cue
	if inWaves(current) and (not inWaves(previous) or current.Wave ~= previous.Wave) then
		cue = if Waves.isBoss(current.Wave)
			then "BossWaveWarning"
			elseif Waves.isBrute(current.Wave) then "MiniBossSpawn"
			else "WaveStart"
	end
	return cleared, cue
end

function StoryMusic.Select(snapshot, resultsOpen: boolean)
	if resultsOpen then
		return nil
	end
	if snapshot.Phase == "Lobby" or snapshot.Phase == "Ended" then
		return StoryMusic.Lobby
	end
	if snapshot.Phase == "Playing" then
		if snapshot.RunKind == "Raid" then
			return if snapshot.Map == 6 then StoryMusic.Culling else StoryMusic.Raid
		end
		if StoryMusic.ByWorld[snapshot.World] and inWaves(snapshot) and Waves.isBoss(snapshot.Wave) then
			return StoryMusic.Boss
		end
		return StoryMusic.ByWorld[snapshot.World] or StoryMusic.Battle
	end
	return nil
end

return StoryMusic
