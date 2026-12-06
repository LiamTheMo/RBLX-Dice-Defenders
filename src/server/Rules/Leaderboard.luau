-- Pure rules for the lobby leaderboards. An OrderedDataStore holds one integer per player, so the Wave board packs the
-- mode into the low digit: value = wave * 10 + mode (0 Solo, 1 Coop, 2 unknown: a BestWave saved before modes were tracked).

local Leaderboard = {}

Leaderboard.Size = 100
Leaderboard.Modes = table.freeze({ Solo = 0, Coop = 1, Unknown = 2 })
local NAMES = table.freeze({ [0] = "Solo", [1] = "Coop" })

function Leaderboard.EncodeWave(wave: number, mode: string?): number
	return math.max(0, math.floor(wave)) * 10 + (Leaderboard.Modes[mode or ""] or Leaderboard.Modes.Unknown)
end

-- -> wave, "Solo" | "Coop" | nil
function Leaderboard.DecodeWave(value: number): (number, string?)
	return value // 10, NAMES[value % 10]
end

-- The stored value after a new result: waves only ever rise. nil = keep the stored value (no write).
function Leaderboard.NextWave(old: number?, wave: number, mode: string?): number?
	local new = Leaderboard.EncodeWave(wave, mode)
	if new // 10 < 1 or (old ~= nil and old // 10 >= new // 10) then
		return nil
	end
	return new
end

return Leaderboard
