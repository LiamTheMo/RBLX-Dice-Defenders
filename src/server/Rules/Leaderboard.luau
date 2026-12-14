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

-- Wave board seasons. Bumping Season starts fresh Wave boards (stores keyed by season); the season before it stays readable and is
-- paid out once per player at the Leaderboard NPC. Season 1 keeps the original store names.
Leaderboard.Season = 2

function Leaderboard.StoreName(board: string, season: number): string
	if board == "DR" then
		return "DD_LB_DR_v1"
	end
	return if season <= 1 then `DD_LB_{board}_v1` else `DD_LB_{board}_s{season}`
end

-- Placement rewards per Wave board, by rank (To = last rank of the tier). *tune*
local function tier(to: number, bundle: any)
	return table.freeze({ To = to, Bundle = table.freeze(bundle) })
end
Leaderboard.Tiers = table.freeze({
	tier(1, { Gems = 20000, Gold = 30000, TraitCrystals = 100, Items = table.freeze({ TabletLegendary = 3 }) }),
	tier(2, { Gems = 15000, Gold = 22000, TraitCrystals = 50, Items = table.freeze({ TabletLegendary = 2 }) }),
	tier(3, { Gems = 10000, Gold = 15000, TraitCrystals = 25, Items = table.freeze({ TabletLegendary = 1 }) }),
	tier(10, { Gems = 5000, Gold = 8000, TraitCrystals = 10, Items = table.freeze({ TabletEpic = 3 }) }),
	tier(50, { Gems = 2500, Gold = 4000, TraitCrystals = 5, Items = table.freeze({ TabletEpic = 1 }) }),
	tier(100, { Gems = 1000, Gold = 1500, TraitCrystals = 3, Items = table.freeze({ TabletRare = 2 }) }),
})

-- Rank of a player on a board with these waves (every entry of the top Size, any order) and `mine` as their own wave: 1 + the
-- players strictly ahead, so a tie shares a rank (two at wave 170 are both #1, the next is #3). nil past the last rewarded rank.
function Leaderboard.Rank(waves: { number }, mine: number): number?
	if mine < 1 then
		return nil
	end
	local rank = 1
	for _, wave in waves do
		if wave > mine then
			rank += 1
		end
	end
	return if rank <= Leaderboard.Tiers[#Leaderboard.Tiers].To then rank else nil
end

function Leaderboard.TierOf(rank: number?): any?
	for _, t in Leaderboard.Tiers do
		if rank ~= nil and rank >= 1 and rank <= t.To then
			return t
		end
	end
	return nil
end

-- One bundle from several (a player placed on both boards).
function Leaderboard.Merge(bundles: { any }): any
	local out = { Items = {} }
	for _, b in bundles do
		for key, value in b do
			if key == "Items" then
				for id, n in value do
					out.Items[id] = (out.Items[id] or 0) + n
				end
			else
				out[key] = (out[key] or 0) + value
			end
		end
	end
	if next(out.Items) == nil then
		out.Items = nil
	end
	return out
end

return Leaderboard
