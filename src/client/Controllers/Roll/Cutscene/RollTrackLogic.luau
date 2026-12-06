-- Pure rules for the owner's full-length rarity scores (Roll_<Rarity>.ogg, one per cutscene, aligned to cutscene time).
local RollTrackLogic = {}

-- Id for a rarity, or nil when unknown / not wired (a track without an id is a no-op).
function RollTrackLogic.Pick(tracks: { [string]: number? }, rarity: string?): number?
	if rarity == nil then
		return nil
	end
	return tracks[rarity]
end

-- Same master x interface gain as UiSounds / the cue player; 0 means stay silent.
function RollTrackLogic.Gain(master: number, interface: number): number
	return math.max(master, 0) * math.max(interface, 0) / 10000
end

-- TimePosition to join the score at: the cutscene clock, never negative, never past the file (len seconds).
function RollTrackLogic.StartAt(tau: number?, len: number): number
	return math.clamp(tau or 0, 0, math.max(len - 0.05, 0))
end

return RollTrackLogic
