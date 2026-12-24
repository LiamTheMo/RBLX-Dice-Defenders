-- The server sends the logical world in the match snapshot. A reused path
-- layout does not change a world's music.
local StoryMusic = {}

StoryMusic.Lobby = { name = "LobbyMusic", id = 128818109574804, gain = 0.24 }
StoryMusic.Battle = { name = "BattleMusic", id = 70430417021847, gain = 0.22 }
StoryMusic.Raid = { name = "RaidTheme", id = 134639079879382, gain = 0.18 }
StoryMusic.ByWorld = {
	[1] = { name = "RiftDungeon", id = 140737038670459, gain = 0.22 },
	[2] = { name = "InfiniteRooms", id = 121169104992133, gain = 0.22 },
	[3] = { name = "SpiralTown", id = 71517966749873, gain = 0.22 },
	[4] = { name = "CursedSchool", id = 121201860742680, gain = 0.22 },
}

function StoryMusic.Select(snapshot, resultsOpen: boolean)
	if resultsOpen then
		return nil
	end
	if snapshot.Phase == "Lobby" or snapshot.Phase == "Ended" then
		return StoryMusic.Lobby
	end
	if snapshot.Phase == "Playing" then
		if snapshot.RunKind == "Raid" then
			return StoryMusic.Raid
		end
		return StoryMusic.ByWorld[snapshot.World] or StoryMusic.Battle
	end
	return nil
end

return StoryMusic
