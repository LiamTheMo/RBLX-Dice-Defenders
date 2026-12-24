-- Pure rules for the lobby leaderboards. An OrderedDataStore holds one integer per player, so the Wave board packs the
-- mode into the low digit: value = wave * 10 + mode (0 Solo, 1 Coop, 2 unknown: a BestWave saved before modes were tracked).

local Leaderboard = {}

Leaderboard.Size = 100
Leaderboard.Exempt = table.freeze({ ["855002824"] = true }) -- UserIds (store keys) kept off every board: the owner
Leaderboard.WaveBoards = table.freeze({ "Wave", "Wave2", "Wave3" }) -- [world] = its Wave board; the event world 4 has none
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

-- Data store entries ({key, value}) without the exempt players, so everyone below them moves up.
function Leaderboard.Ranked(entries: { any }): { any }
	local out = {}
	for _, entry in entries do
		if not Leaderboard.Exempt[entry.key] then
			table.insert(out, entry)
		end
	end
	return out
end

-- Wave board seasons. A season lasts SEASON_SECONDS and the next one starts by itself with fresh Wave boards (stores keyed by season);
-- the season before it stays readable and is paid out once per player at the Leaderboard NPC, until the next one ends. Season 1 keeps
-- the original store names. Never move SEASON2_ENDS into the past: the season number, and so the stores, would jump.
local SEASON2_ENDS = 1800745200 -- epoch seconds: 2027-01-23 23:00 UTC
local SEASON_SECONDS = 30 * 86400

-- The season running at `now` (epoch seconds) and when it ends.
function Leaderboard.SeasonAt(now: number): (number, number)
	local past = math.max(0, (now - SEASON2_ENDS) // SEASON_SECONDS + 1) -- seasons ended since season 2
	return 2 + past, SEASON2_ENDS + past * SEASON_SECONDS
end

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
	tier(1, { Gems = 100000, Gold = 150000, TraitCrystals = 250, Items = table.freeze({ TabletMythic = 3 }) }),
	tier(2, { Gems = 50000, Gold = 75000, TraitCrystals = 100, Items = table.freeze({ TabletMythic = 2 }) }),
	tier(3, { Gems = 25000, Gold = 50000, TraitCrystals = 50, Items = table.freeze({ TabletMythic = 1 }) }),
	tier(10, { Gems = 12500, Gold = 25000, TraitCrystals = 25, Items = table.freeze({ TabletLegendary = 3 }) }),
	tier(50, { Gems = 6000, Gold = 12000, TraitCrystals = 12, Items = table.freeze({ TabletLegendary = 1 }) }),
	tier(100, { Gems = 2500, Gold = 5000, TraitCrystals = 6, Items = table.freeze({ TabletEpic = 2 }) }),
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
