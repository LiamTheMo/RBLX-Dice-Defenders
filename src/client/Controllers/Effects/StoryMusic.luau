-- The server sends the logical world in the match snapshot. A reused path
-- layout does not change a world's music.
local Waves = require(script.Parent.Parent.WaveTrackLogic)
local StoryMusic = {}
StoryMusic.Lobby = { name = "LobbyMusic", id = 128818109574804, gain = 0.24 }
StoryMusic.Battle = { name = "BattleMusic", id = 125533096359578, gain = 0.22 }
StoryMusic.Raid = { name = "RaidTheme", id = 81366916675030, gain = 0.26 }
StoryMusic.Culling = { name = "CullingTheme", id = 140230660264849, gain = 0.26 }
StoryMusic.ByWorld = {
	[1] = { name = "RiftDungeon", id = 95852707220346, gain = 0.22 },
	[2] = { name = "InfiniteRooms", id = 77664895028583, gain = 0.22 },
	[3] = { name = "SpiralTown", id = 71517966749873, gain = 0.22 },
	[4] = { name = "CursedSchool", id = 81991858941888, gain = 0.22 },
}

local shibuya = {
	StoryMusic.Raid,
	{ name = "RaidSiege", id = 118731340838844, gain = 0.26 },
	{ name = "RaidFinale", id = 98323552533475, gain = 0.26 },
}
local culling = {
	StoryMusic.Culling,
	{ name = "CullingCourt", id = 78947441884730, gain = 0.26 },
	{ name = "CullingStorm", id = 131128955052432, gain = 0.26 },
}
-- Legends of Uruk: the ids of the older raids stand in until its own are made (Assets/SFX/astra/ORDERS_URUK.csv).
local uruk = { name = "UrukTheme", id = 83124337519634, gain = 0.26 }
local flood = { name = "FloodTheme", id = 100359188843746, gain = 0.26 }
-- BossWave advances when the boss spawns, so the cues use the HUD's wave schedule instead.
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
			local fight = snapshot.Fight or {}
			if snapshot.Map == 6 then
				return culling[math.clamp(fight.Index or 1, 1, #culling)]
			elseif snapshot.Map == 7 then
				return uruk
			elseif snapshot.Map == 8 then
				return flood
			end
			return shibuya[math.clamp(fight.Phase or 1, 1, #shibuya)]
		end
		-- Boss waves keep the world's music: the owner removed the separate boss tracks (2026-12-26).
		return if snapshot.Mode == "Duel"
			then StoryMusic.Battle
			else StoryMusic.ByWorld[snapshot.World] or StoryMusic.Battle
	end
	return nil
end

return StoryMusic
