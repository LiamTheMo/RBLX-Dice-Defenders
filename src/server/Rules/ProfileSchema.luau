-- Persisted player profile (docs/GDD.md). Pure: no Instances.
-- Default() builds a new profile; Migrate() validates stored data. The store
-- metadata (profileRevision, sessionLease) rides along but is not gameplay data.

local Achievements = require(script.Parent.Parent.Config.Achievements)
local Balance = require(script.Parent.Parent.Config.Balance)
local Codes = require(script.Parent.Parent.Config.Codes)
local Dice = require(script.Parent.Parent.Config.Dice)
local GiftConfig = require(script.Parent.Parent.Config.Gifts)
local PassConfig = require(script.Parent.Parent.Config.Passes)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local LegacyDice = require(script.Parent.Parent.Config.LegacyDice)
local Matchmaking = require(script.Parent.Parent.Config.Matchmaking)
local Milestones = require(script.Parent.Parent.Config.Milestones)
local Stages = require(script.Parent.Parent.Config.Stages)
local RankRewards = require(script.Parent.Parent.Config.RankRewards)
local Progression = require(script.Parent.Parent.Config.Progression)
local Quests = require(script.Parent.Parent.Config.Quests)
local RollConfig = require(script.Parent.Parent.Config.Roll)
local ShopConfig = require(script.Parent.Parent.Config.Shop)
local SettingsDefs = require(game:GetService("ReplicatedStorage").Shared.SettingsDefs)
local TraitDefs = require(game:GetService("ReplicatedStorage").Shared.TraitDefs)
local TitleDefs = require(game:GetService("ReplicatedStorage").Shared.TitleDefs)
local DieMastery = require(game:GetService("ReplicatedStorage").Shared.DieMastery)
local UnlockDefs = require(game:GetService("ReplicatedStorage").Shared.UnlockDefs)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
local DiceQuestDefs = require(game:GetService("ReplicatedStorage").Shared.DiceQuestDefs)
local Deck = require(script.Parent.Deck)
local Evolution = require(script.Parent.Evolution)
local Refund = require(script.Parent.Refund)
local Challenges = require(script.Parent.Challenges)
local Market = require(script.Parent.Market)
local Trade = require(script.Parent.Trade)
local Numbers = require(script.Parent.Numbers)
local Pass = require(script.Parent.Pass)
local RangerConfig = require(script.Parent.Parent.Config.Ranger)
local Teams = require(script.Parent.Teams)
local Unlocks = require(script.Parent.Unlocks)
local Validate = require(script.Parent.Validate)

local ProfileSchema = {}

ProfileSchema.VERSION = 25

local NEW_PLAYER_GEMS = 500 -- a brand-new profile starts with these
local LEGACY_STARTER_GEMS = 50 -- old profiles migrating from v3 once (v3 -> v4)

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[key] = deepCopy(inner)
	end
	return copy
end
ProfileSchema.DeepCopy = deepCopy

-- Rolls since the last guaranteed die per Config/Roll pool (`key`: "Max" = its Pity.Rarity, "Secret"): an integer in 0..limit-1, else 0.
-- Walks the pools, so a huge stored table costs nothing.
local function cleanRollPity(stored: any, key: string)
	local pity = {}
	for _, pool in RollConfig.Pools do
		local n = if type(stored) == "table" then stored[pool.Id] else nil
		pity[pool.Id] = if Validate.IsInt(n, 0, pool.Pity[key] - 1) then n else 0
	end
	return pity
end

-- Purchases per limited (or FirstBonus) Config/Shop offer: an integer in 1..Limit (FirstBonus: 1) (0 is not stored). Walks the offers.
local function cleanPurchases(stored: any)
	local purchases = {}
	if type(stored) == "table" then
		for _, offer in ShopConfig.Offers do
			local n = stored[offer.Id]
			local cap = offer.Limit or (if offer.FirstBonus then 1 else nil)
			if cap and Validate.IsInt(n, 1, cap) then
				purchases[offer.Id] = n
			end
		end
	end
	return purchases
end

-- Claimed global gift ids (Rules/Gift): 8..16 letters/digits, deduped, the newest GiftConfig.Ring kept in order.
local function cleanGifts(stored: any)
	local newest, seen = {}, {}
	if type(stored) == "table" then
		for i = #stored, 1, -1 do
			local id = stored[i]
			if type(id) == "string" and #id >= 8 and #id <= 16 and string.find(id, "^%w+$") and not seen[id] then
				seen[id] = true
				table.insert(newest, 1, id)
				if #newest >= GiftConfig.Ring then
					break
				end
			end
		end
	end
	return newest
end

-- Game passes an admin granted for free (Rules/Admin): { [passKey] = true } for keys in Config/Passes only.
local function cleanGrantedPasses(stored: any)
	local granted = {}
	if type(stored) == "table" then
		for key in PassConfig do
			if stored[key] == true then
				granted[key] = true
			end
		end
	end
	return granted
end

-- Marketplace PurchaseIds already granted: strings of 1..64 bytes, deduped, the newest MaxReceipts kept in order.
local function cleanReceipts(stored: any)
	local newest, seen = {}, {}
	if type(stored) == "table" then
		for i = #stored, 1, -1 do
			local id = stored[i]
			if type(id) == "string" and #id >= 1 and #id <= 64 and not seen[id] then
				seen[id] = true
				table.insert(newest, 1, id)
				if #newest >= ShopConfig.MaxReceipts then
					break
				end
			end
		end
	end
	return newest
end

local function starterDice()
	local owned = {}
	for _, id in Dice.Deck do
		owned[id] = { Level = 1, Copies = 0 }
	end
	return owned
end

function ProfileSchema.Default()
	return {
		Version = ProfileSchema.VERSION,
		Gold = 0,
		BestWave = 0,
		BestWave2 = 0, -- Frost Peaks
		StagesCleared = {}, -- Config/Stages flags "W<world>S<stage>" = true once cleared
		StageStars = {}, -- the stars of each Story stage: [flag] = bit mask, 1 cleared + 2 hearts + 4 goal (Rules/Stars)
		BoardClaims = {}, -- Wave board seasons whose placement rewards were taken: [season] = true
		RunsPlayed = 0,
		Funnels = {}, -- [funnel] = last step sent (Infrastructure/Analytics.Steps); nil = joined before those funnels existed, never counted
		Lent = "", -- the die borrowed in the first game, until the Daily has paid it (Rules/Claims); "" = none
		Onboarded = false, -- the first-match Spotlight steps (client OnboardingSteps) finished or skipped once
		PlaySeconds = 0, -- time spent in the game, added by ProfileService
		TrialCleared = false,
		SpeedVote = 1, -- the saved speed vote (1, 2 or 3) of every match (Rules/Speed)
		AllUnlocked = false, -- legacy profile field, retained for compatibility; it does not grant feature access
		LastRewardRunId = 0,
		StageWaveReward = { RunId = 0, Waves = 0, Gold = 0, Gems = 0, Xp = 0 },
		DoubleRun = { RunId = 0, Bundle = {} }, -- the last Solo/Co-op run's reward, kept for the paid Double Rewards
		profileRevision = 0,
		Dice = starterDice(),
		Refund = { -- a new profile owes nothing
			Claimed = true,
			Gems = 0,
			Coins = 0,
			Version = ProfileSchema.VERSION,
			Breakdown = {},
			Crystals = 0,
			CrystalsClaimed = true,
			Overhaul = true, -- decided for the overhaul roster: Refund.OnJoin redoes any record without this
		},
		Deck = {},
		Teams = {},
		Claimed = {},
		Daily = { Day = 0, C = {}, Claimed = {} }, -- C = Config/Quests counters of that UTC day
		Endless = { C = {}, Claims = 0 }, -- Endless quests: counters not yet spent by a claim, claims made; a save without it loads empty
		DiceQuests = {}, -- [dieId] = { Kills, Boss, Pip, Claimed = {["1"] = true} } (Shared/DiceQuestDefs)
		Redeemed = {},
		Gems = NEW_PLAYER_GEMS,
		TraitCrystals = 0,
		RaidTokens = 0, -- raids pay them, Config/EvoMats.Raid spends them
		Lapis = 0, -- the event modes pay it, the event banner spends it (a save without it loads 0)
		Xp = 0,
		Items = { TabletCommon = 1 }, -- the Guidebook's "Use a Shard" step needs one in the Bag from the first join
		CardNo = {}, -- { [card id] = { number, ... } } (Rules/Numbers)
		Cosmetics = { Owned = {}, Equipped = {} },
		Stats = {
			Kills = 0,
			Wins = 0,
			Rolls = 0,
			Tablets = 0,
			Rerolls = 0,
			Summons = 0,
			Merges = 0,
			PeakPip = 0,
			Evolves = 0,
			DiceQuestClaims = 0,
			StageClears = 0,
		},
		Weekly = { Week = 0, C = {}, Claimed = {} },
		Login = { Streak = 0, LastDay = 0, LastAt = 0 }, -- LastAt = os.time of the last Daily claim (0 in older saves: LastDay decides)
		NotifyId = "", -- the Roblox notification scheduled by the last Daily claim (Services/NotificationService)
		Milestones = {}, -- claimed ids: rank rewards (Config/RankRewards), unlocks (Shared/UnlockDefs), old play milestones
		LevelSeen = 1, -- the account level last celebrated (Rules/Unlocks)
		Achievements = {},
		Mastery = {},
		Settings = {},
		Titles = { Equipped = "", Granted = {} }, -- Shared/TitleDefs id; earned titles are derived (Rules/Titles), Granted = quest-granted ones
		RollPity = cleanRollPity(nil, "Max"),
		RollSecretPity = cleanRollPity(nil, "Secret"),
		Purchases = {},
		Receipts = {},
		Gifts = {},
		GrantedPasses = {},
		Pass = Pass.Clean(nil), -- the Odyssey Pass (Rules/Pass); a save without it starts at level 1
		Market = { Day = 0, B = {} }, -- today's market purchases (Rules/Market); a save without it loads empty
		Challenges = {}, -- paid Hourly / Daily challenge keys (Rules/Challenges); a save without it loads as {} (no VERSION bump)
		RollPotionUntil = 0,
		SuperRollUntil = 0,
		Rating = {
			DR = 0,
			Streak = 0,
			BestStreak = 0,
			Wins = 0,
			Losses = 0,
			Draws = 0,
			LastDuelRunId = 0,
			LostDR = 0,
			LostDRRunId = 0,
			Recent = {},
		},
	}
end

-- v10 -> v11: retired die -> same-rarity replacement.
local RETIRED_V11 = { E02 = "E08", E04 = "E07", L03 = "L06" }
local RETIRED_V12 = {
	R06 = "R02",
	R07 = "R03",
	E06 = "E03",
	E07 = "E05",
	E08 = "E01",
	E09 = "E03",
	E10 = "E05",
	L04 = "L02",
	L05 = "L02",
	L06 = "L01",
}
local EPIC_IDS_V13 = { E03 = "E02", E05 = "E03" }

-- An os.time() value (past count's cap), else 0.
local function cleanTime(value: any): number
	return if Validate.IsInt(value, 0, 2 ^ 40) then value else 0
end

local function clampInt(value: any, min: number, max: number, fallback: number): number
	return if Validate.IsInt(value, min, max) then value else fallback
end

-- Moves the retired entries of data.Dice and data.Mastery onto their targets (data is a copy).
local function convertRetired(data, retired)
	local dice, mastery = data.Dice, data.Mastery
	for old, new in retired do
		if type(dice) == "table" and type(dice[old]) == "table" then
			local from, to = dice[old], dice[new]
			local copies = clampInt(from.Copies, 0, Validate.MAX_INT, 0)
			if type(to) == "table" then
				dice[new] = {
					Level = math.max(
						clampInt(from.Level, 1, Progression.DieLevel.Max, 1),
						clampInt(to.Level, 1, Progression.DieLevel.Max, 1)
					),
					Copies = math.min(Validate.MAX_INT, copies + clampInt(to.Copies, 0, Validate.MAX_INT, 0) + 1),
				}
			else
				dice[new] = { Level = from.Level, Copies = from.Copies }
			end
		end
		if type(dice) == "table" then
			dice[old] = nil
		end
		if type(mastery) == "table" and type(mastery[old]) == "table" then
			local from, to = mastery[old], mastery[new]
			if type(to) == "table" then
				local claimed = if type(to.Claimed) == "table" then table.clone(to.Claimed) else {}
				if type(from.Claimed) == "table" then
					for level, flag in from.Claimed do
						if flag == true then
							claimed[level] = true
						end
					end
				end
				mastery[new] = {
					Xp = math.min(
						Validate.MAX_INT,
						clampInt(from.Xp, 0, Validate.MAX_INT, 0) + clampInt(to.Xp, 0, Validate.MAX_INT, 0)
					),
					Claimed = claimed,
				}
			else
				mastery[new] = from
			end
			mastery[old] = nil
		end
	end
	if type(data.Deck) == "table" then
		local used = {}
		for _, id in data.Deck do
			if type(id) == "string" and not retired[id] then
				used[id] = true
			end
		end
		for slot = 1, #Dice.Deck do
			local replacement = retired[data.Deck[slot]]
			if replacement then
				if used[replacement] then
					for _, starter in Dice.Deck do
						if not used[starter] then
							replacement = starter
							break
						end
					end
				end
				data.Deck[slot], used[replacement] = replacement, true
			end
		end
	end
end

-- Pure migrations: MIGRATIONS[n] upgrades a version-n profile (a copy) to n + 1.
local MIGRATIONS: { [number]: (any) -> any } = {
	-- v1 -> v2: the new fields start empty; sanitising below fills the defaults.
	[1] = function(data)
		data.Dice, data.Deck, data.Claimed, data.Daily = nil, nil, nil, nil
		return data
	end,
	-- v2 -> v3: Redeemed starts empty (any stray value is dropped).
	[2] = function(data)
		data.Redeemed = nil
		return data
	end,
	-- v3 -> v4: the starter Gems; any stray value of a new field is dropped.
	[3] = function(data)
		data.Gems, data.Xp, data.Materials, data.Items, data.Cosmetics = LEGACY_STARTER_GEMS, nil, nil, nil, nil
		return data
	end,
	-- v4 -> v5: the progress fields start empty (any stray value is dropped).
	[4] = function(data)
		data.Stats, data.Weekly, data.Login = nil, nil, nil
		data.Milestones, data.Achievements, data.Mastery = nil, nil, nil
		return data
	end,
	-- v5 -> v6: Settings starts empty (any stray value is dropped).
	[5] = function(data)
		data.Settings = nil
		return data
	end,
	-- v6 -> v7: Locked and Cosmetics.Equipped start empty (any stray value is dropped).
	[6] = function(data)
		data.Locked = nil
		if type(data.Cosmetics) == "table" then
			data.Cosmetics.Equipped = nil
		end
		return data
	end,
	-- v7 -> v8: RollPity and Stats.Rolls start empty (any stray value is dropped).
	[7] = function(data)
		data.RollPity = nil
		if type(data.Stats) == "table" then
			data.Stats.Rolls = nil
		end
		return data
	end,
	-- v8 -> v9: Purchases and Receipts start empty (any stray value is dropped).
	[8] = function(data)
		data.Purchases, data.Receipts = nil, nil
		return data
	end,
	-- v9 -> v10: the die level cap drops from 10 to Progression.DieLevel.Max. Levels above it clamp
	-- to it, with no refund: no code path ever raised a level before v10 (levels 8-10 can only be
	-- hand edits, never paid for). From v10 on, any future cap cut needs a refunding migration.
	[9] = function(data)
		local max = Progression.DieLevel.Max
		if type(data.Dice) == "table" then
			for id, entry in data.Dice do
				if
					(Dice.Types[id] or RETIRED_V12[id] or RETIRED_V11[id] or EPIC_IDS_V13[id])
					and type(entry) == "table"
					and Validate.IsInt(entry.Level, max + 1, 10)
				then
					entry.Level = max
				end
			end
		end
		return data
	end,
	-- v10 -> v11: E02/E04/L03 are removed; owned copies, mastery and deck slots move to E08/E07/L06.
	[10] = function(data)
		convertRetired(data, RETIRED_V11)
		return data
	end,
	[11] = function(data)
		convertRetired(data, RETIRED_V11)
		convertRetired(data, RETIRED_V12)
		return data
	end,
	[12] = function(data)
		-- Clear the retired Reactor ID before reusing it for Mirror.
		convertRetired(data, RETIRED_V11)
		convertRetired(data, RETIRED_V12)
		for _, field in { "Dice", "Mastery" } do
			local entries = data[field]
			if type(entries) == "table" then
				entries.E02, entries.E03, entries.E05 = entries.E03, entries.E05, nil
			end
		end
		if type(data.Deck) == "table" then
			for slot, id in data.Deck do
				data.Deck[slot] = EPIC_IDS_V13[id] or id
			end
		end
		return data
	end,
	-- v13 -> v14: Rating (Dice Rating) starts empty (any stray value is dropped).
	[13] = function(data)
		data.Rating = nil
		return data
	end,
	-- v14 -> v15: Rating.Recent (per-opponent cooldown list) starts empty.
	[14] = function(data)
		if type(data.Rating) == "table" then
			data.Rating.Recent = {}
		end
		return data
	end,
	-- v15 -> v16: Materials fold into Items (one stackable pool); a saved Materials count adds onto the same id.
	[15] = function(data)
		local items = if type(data.Items) == "table" then data.Items else {}
		if type(data.Materials) == "table" then
			for id, n in data.Materials do
				if Validate.IsInt(n, 1, Validate.MAX_INT) then
					local have = if Validate.IsInt(items[id], 1, Validate.MAX_INT) then items[id] else 0
					items[id] = math.min(have + n, Validate.MAX_INT)
				end
			end
		end
		data.Items, data.Materials = items, nil
		return data
	end,
	-- v16 -> v17: Gifts (claimed global gift ids) starts empty (any stray value is dropped).
	[16] = function(data)
		data.Gifts = nil
		return data
	end,
	-- v17 -> v18: Weapons starts empty (any stray value is dropped); v24 removes it.
	[17] = function(data)
		data.Weapons = nil
		return data
	end,
	-- v18 -> v19: Refund (Rules/Refund) starts absent = "not decided": the first join with Balance.RevampRefund on decides it.
	[18] = function(data)
		data.Refund = nil
		return data
	end,
	-- v19 -> v20: Dice[id].Evolved (a flag nothing set yet) becomes Dice[id].Evo, the evolution stage 0..2 (Rules/Evolution).
	[19] = function(data)
		if type(data.Dice) == "table" then
			for _, entry in data.Dice do
				if type(entry) == "table" then
					entry.Evo = if entry.Evolved == true then 1 else nil
					entry.Evolved = nil
				end
			end
		end
		return data
	end,
	-- v20 -> v21: Onboarded (the first-match Spotlight steps shown once); anyone who already finished a run has seen enough.
	-- Dice[id].Mas (die mastery level, Rules/Mastery) needs no step: absent = 0.
	[20] = function(data)
		data.Onboarded = type(data.RunsPlayed) == "number" and data.RunsPlayed > 0
		return data
	end,
}

local function count(value: any): number
	return if Validate.IsInt(value, 0, Validate.MAX_INT) then value else 0
end

-- Owned dice: known catalog ids only, Level 1..DieLevel.Max (anything else resets to 1), Copies a count; starters always present.
local function cleanDice(stored: any)
	local owned = starterDice()
	if type(stored) == "table" then
		for id, entry in stored do
			if type(id) == "string" and Dice.Types[id] ~= nil and type(entry) == "table" then
				owned[id] = {
					Level = if Validate.IsInt(entry.Level, 1, Progression.DieLevel.Max) then entry.Level else 1,
					Copies = count(entry.Copies),
					Trait = if TraitDefs.ById[entry.Trait] then entry.Trait else nil,
					StoredTrait = if TraitDefs.ById[entry.StoredTrait] then entry.StoredTrait else nil,
					Evo = if Validate.IsInt(entry.Evo, 1, Evolution.MaxStage(id)) then entry.Evo else nil, -- stage set by Rules/Evolution
					Mas = if Validate.IsInt(entry.Mas, 1, DieMastery.Max(Dice.Types[id].rarity))
						then entry.Mas
						else nil, -- mastery set by Rules/Mastery
					ShinyOff = if entry.ShinyOff == true or entry.Shiny == false then true else nil, -- the look of its card is switched off
					No = if Validate.IsInt(entry.No, 1) then entry.No else nil, -- "you were the 12th to get it" (Rules/Numbers)
				}
			end
		end
	end
	return owned
end

-- The revamp refund record (Rules/Refund): nil unless stored well-formed; counts are integers, Breakdown rows per known rarity.
local function cleanRefund(stored: any)
	if type(stored) ~= "table" or type(stored.Claimed) ~= "boolean" then
		return nil
	end
	local breakdown = {}
	if type(stored.Breakdown) == "table" then
		for rarity in Progression.DieLevel.Offset do
			local row = stored.Breakdown[rarity]
			if type(row) == "table" then
				breakdown[rarity] = { Copies = count(row.Copies), Gems = count(row.Gems), Coins = count(row.Coins) }
			end
		end
	end
	return {
		Claimed = stored.Claimed,
		Gems = count(stored.Gems),
		Coins = count(stored.Coins),
		Version = count(stored.Version),
		Breakdown = breakdown,
		Crystals = if stored.Crystals ~= nil then count(stored.Crystals) else nil, -- nil = the crystal refund is not decided yet
		CrystalsClaimed = if stored.Crystals ~= nil then stored.CrystalsClaimed ~= false else nil,
		Overhaul = if stored.Overhaul == true then true else nil,
	}
end

-- v21 -> v22 (docs/DICE_ROSTER_V3.md): the 43-die roster becomes the 63-die one. Old ids overlap the new ones (old R06 is now R01),
-- so this reads a snapshot of the old tables and rebuilds them: the 28 carried dice (LegacyDice.Carried) keep their whole entry
-- (Level, Copies, Trait, StoredTrait, Evo clamped to the new MaxStage, Mas), mastery, deck and team slots under the new id; the 15
-- retired ones are paid back through Refund.AddRetired and dropped. Runs once (version gated); ids unknown to the old roster vanish.
MIGRATIONS[21] = function(data)
	local carried = LegacyDice.Carried
	local oldDice = if type(data.Dice) == "table" then data.Dice else {}
	local oldMastery = if type(data.Mastery) == "table" then data.Mastery else {}
	local retired, dice, mastery = {}, {}, {}
	for oldId, entry in oldDice do
		if type(oldId) == "string" and type(entry) == "table" then
			local newId = carried[oldId]
			if newId then
				local moved = table.clone(entry)
				if Validate.IsInt(moved.Evo, 1, 2) then
					moved.Evo = math.min(moved.Evo, Evolution.MaxStage(newId))
					if moved.Evo < 1 then
						moved.Evo = nil
					end
				end
				dice[newId] = moved
			elseif LegacyDice.Rarity[oldId] then
				retired[oldId] = entry
			end
		end
	end
	for oldId, entry in oldMastery do
		local newId = if type(oldId) == "string" then carried[oldId] else nil
		if newId and type(entry) == "table" then
			mastery[newId] = entry
		end
	end
	-- A well-formed array of strings: old ids map (retired ones drop out); anything else stays for Deck.Check to reject.
	local function remap(list: any): any
		if type(list) ~= "table" then
			return list
		end
		local n = 0
		for _ in list do
			n += 1
		end
		if n ~= #list then
			return list
		end
		local out = {}
		for _, id in list do
			if type(id) ~= "string" then
				return list
			end
			local newId = carried[id]
			if newId then
				table.insert(out, newId)
			elseif not LegacyDice.Rarity[id] then
				table.insert(out, id)
			end
		end
		return out
	end
	data.Deck = remap(data.Deck)
	if type(data.Teams) == "table" then
		local teams = {}
		for slot, ids in data.Teams do
			local mapped = remap(ids)
			if type(mapped) == "table" and #mapped > 0 then
				teams[slot] = mapped
			end
		end
		data.Teams = teams
	end
	data.Dice, data.Mastery = dice, mastery
	data.Refund = Refund.AddRetired(cleanRefund(data.Refund), retired)
	return data
end

-- v22 -> v23 (docs/QUESTS_V2.md 6.2): Quests V2. The Story quests retire: one that was completed but not yet claimed is paid HERE,
-- once (Gold and Gems straight into the copy, its flag set in the same step; version gated and flagged, so a second load pays
-- nothing). The fixed Daily / Weekly quests retire (their per-period flags expire); their Kills / Runs counts fold into the new
-- counter tables. DiceQuests, the new Stats and Titles.Granted start empty (the cleaners fill the defaults).
MIGRATIONS[22] = function(data)
	local claimed = if type(data.Claimed) == "table" then data.Claimed else {}
	data.Claimed = claimed
	local values = { BestWave = count(data.BestWave), RunsPlayed = count(data.RunsPlayed) }
	local gold, gems = count(data.Gold), count(data.Gems)
	for _, quest in Quests.List do
		if
			quest.Retired
			and values[quest.Stat or ""] ~= nil
			and claimed[quest.Id] ~= true
			and values[quest.Stat] >= quest.Goal
		then
			gold = math.min(Validate.MAX_INT, gold + (quest.Reward.Gold or 0))
			gems = math.min(Validate.MAX_INT, gems + (quest.Reward.Gems or 0))
			claimed[quest.Id] = true
		end
	end
	data.Gold, data.Gems = gold, gems
	local function fold(old: any, fields: { string })
		local counters = {}
		if type(old) == "table" then
			for _, name in fields do
				local n = count(old[name])
				if n > 0 then
					counters[name] = n
				end
			end
		end
		return counters
	end
	local daily, weekly =
		if type(data.Daily) == "table" then data.Daily else {}, if type(data.Weekly) == "table" then data.Weekly else {}
	data.Daily = { Day = count(daily.Day), C = fold(daily, { "Kills", "Runs" }), Claimed = {} }
	data.Weekly = { Week = count(weekly.Week), C = fold(weekly, { "Kills", "Runs" }), Claimed = {} }
	data.DiceQuests = nil
	return data
end

-- v23 -> v24: weapons are gone (Match.Tap: bare hands). An owned Icicle is paid once in Gems, version gated.
MIGRATIONS[23] = function(data)
	local owned = if type(data.Weapons) == "table" then data.Weapons.Owned else nil
	if type(owned) == "table" and owned.Icicle == true then
		data.Gems = math.min(Validate.MAX_INT, count(data.Gems) + Balance.IcicleGems)
	end
	data.Weapons = nil
	return data
end

-- v25: the raid pays a currency, not the Emperor's Heart (10 tokens each).
MIGRATIONS[24] = function(data)
	if type(data.Items) == "table" and data.Items.EmperorHeart ~= nil then
		data.RaidTokens = math.min(Validate.MAX_INT, count(data.RaidTokens) + count(data.Items.EmperorHeart) * 10)
		data.Items.EmperorHeart = nil
	end
	return data
end

-- Keeps only `true` flags for the `list` entries that pass `accept` (default: all).
-- Walks the config list, not the stored table, so an oversized stored table costs nothing.
local function cleanFlags(stored: any, list, accept: ((any) -> boolean)?)
	local flags = {}
	if type(stored) == "table" then
		for _, entry in list do
			if stored[entry.Id] == true and (accept == nil or accept(entry)) then
				flags[entry.Id] = true
			end
		end
	end
	return flags
end

-- Shard Potions are gone (2026-12-30): each one in the Bag, and each started half hour still running, is a Roll Potion now.
local function currentItems(data: any)
	local items = if type(data.Items) == "table" then table.clone(data.Items) else {}
	for id, entry in if type(data.Dice) == "table" then data.Dice else {} do -- a look saved on the die (before cards) becomes its card
		if type(entry) == "table" and type(entry.Shiny) == "boolean" then
			items["Shiny" .. tostring(id)] = math.min(Validate.MAX_INT, count(items["Shiny" .. tostring(id)]) + 1)
		end
	end
	local left = math.clamp(cleanTime(data.TabletPotionUntil) - os.time(), 0, 86400 * 30)
	local n = count(items.PotionShard) + math.ceil(left / 1800)
	if n > 0 then
		items.PotionRoll = math.min(Validate.MAX_INT, count(items.PotionRoll) + n)
	end
	return items
end

local function cleanBoardClaims(stored: any)
	local claims = {}
	if type(stored) == "table" then
		for season = 1, 64 do
			if stored[season] == true then
				claims[season] = true
			end
		end
	end
	return claims
end

-- A stage cleared before stars existed (or opened by an admin) starts with one.
local function cleanStars(stored: any, cleared: any)
	local stars = {}
	for world = 1, Worlds.Count do
		for stage = 1, Stages.Count do
			local id = Stages.Flag(world, stage)
			local n = if type(stored) == "table" then stored[id] else nil
			if type(cleared) == "table" and cleared[id] == true then
				stars[id] = if Validate.IsInt(n, 1, 7) and n % 2 == 1 then n else 1
			end
		end
	end
	return stars
end

local function cleanStages(stored: any)
	local flags = {}
	for world = 1, Worlds.Count do
		for stage = 1, Stages.Count do
			local id = Stages.Flag(world, stage)
			if type(stored) == "table" and stored[id] == true then
				flags[id] = true
			end
		end
		for level = 1, RangerConfig.Levels do -- Ranger clears ("W<world>R<level>", Config/Ranger)
			local id = RangerConfig.Flag(world, level)
			if type(stored) == "table" and stored[id] == true then
				flags[id] = true
			end
		end
	end
	return flags
end

-- Play milestones and 1v1 rank rewards keep their claimed flags in one table.
local function cleanMilestones(stored: any)
	local flags = cleanFlags(stored, Milestones.LegacyList)
	for id in cleanFlags(stored, Milestones.LegacyFrost) do
		flags[id] = true
	end
	for id in cleanFlags(stored, RankRewards.List) do
		flags[id] = true
	end
	for id in cleanFlags(stored, UnlockDefs.List) do
		flags[id] = true
	end
	return flags
end

-- Redeemed code ids: `true` flags for ids in the Codes catalog only. Walks the
-- catalog, not the stored table, so an oversized stored table costs nothing.
local function cleanRedeemed(stored: any)
	local redeemed = {}
	if type(stored) == "table" then
		for _, entry in Codes.List do
			if stored[entry.Id] == true then
				redeemed[entry.Id] = true
			end
		end
	end
	return redeemed
end

-- Positive counts for ids in `catalog` only; walks the catalog like cleanRedeemed.
local function cleanCounts(stored: any, catalog)
	local counts = {}
	if type(stored) == "table" then
		for id in catalog do
			if Validate.IsInt(stored[id], 1, Validate.MAX_INT) then
				counts[id] = stored[id]
			end
		end
	end
	return counts
end

-- The run reward a paid Double Rewards repeats: counters and shards only (absent in older saves = nothing to double).
local function cleanDoubleRun(stored: any)
	local bundle, runId = {}, 0
	if type(stored) == "table" and type(stored.Bundle) == "table" and Validate.IsInt(stored.RunId, 1, 2 ^ 31 - 1) then
		for _, key in { "Gold", "Gems", "Xp", "TraitCrystals" } do
			if Validate.IsInt(stored.Bundle[key], 1, Validate.MAX_INT) then
				bundle[key] = stored.Bundle[key]
			end
		end
		local items = cleanCounts(stored.Bundle.Items, Inventory.Items)
		if next(items) then
			bundle.Items = items
		end
		runId = if next(bundle) then stored.RunId else 0
	end
	return { RunId = runId, Bundle = bundle }
end

-- Owned cosmetics, and Equipped = {[slot] = id} kept only for an owned id in its own Slot.
local function cleanCosmetics(stored: any)
	local owned, equipped = {}, {}
	local flags = if type(stored) == "table" then stored.Owned else nil
	local slots = if type(stored) == "table" then stored.Equipped else nil
	if type(flags) == "table" then
		for id, cosmetic in Inventory.Cosmetics do
			if flags[id] == true then
				owned[id] = true
				if type(slots) == "table" and slots[cosmetic.Slot] == id then
					equipped[cosmetic.Slot] = id
				end
			end
		end
	end
	return { Owned = owned, Equipped = equipped }
end

-- The whitelisted quest counters (Config/Quests.Counters) of a stored C table.
local function cleanCounters(stored: any)
	local counters = {}
	if type(stored) == "table" then
		for name in Quests.Counters do
			local n = count(stored[name])
			if n > 0 then
				counters[name] = n
			end
		end
	end
	return counters
end

local function cleanEndless(stored: any)
	local state = if type(stored) == "table" then stored else {}
	return { C = cleanCounters(state.C), Claims = count(state.Claims) }
end

-- Daily / Weekly state: the period number, the whitelisted counters and the claim flags of that period's
-- pool quests and chest (`period` = "Daily" | "Weekly").
local function cleanPeriod(stored: any, period: string)
	local state = if type(stored) == "table" then stored else {}
	local key = if period == "Daily" then "Day" else "Week"
	return {
		[key] = count(state[key]),
		C = cleanCounters(state.C),
		Claimed = cleanFlags(state.Claimed, Quests.List, function(quest)
			return quest.Period == period
		end),
	}
end

local function cleanDaily(stored: any)
	return cleanPeriod(stored, "Daily")
end

local function cleanWeekly(stored: any)
	return cleanPeriod(stored, "Weekly")
end

-- Per known die: its quest counters (Kills, Boss, Pip 0..7) and the claimed slots (keyed by the slot as a string: DataStores drop
-- sparse numeric keys). Unknown dice drop out; an entry with nothing in it is not kept.
local function cleanDiceQuests(stored: any)
	local out = {}
	if type(stored) == "table" then
		for _, id in DiceQuestDefs.Ids do
			local entry = stored[id]
			if type(entry) == "table" then
				local claimed = {}
				if type(entry.Claimed) == "table" then
					for slot = 1, DiceQuestDefs.Count(id) do
						if entry.Claimed[tostring(slot)] == true or entry.Claimed[slot] == true then
							claimed[tostring(slot)] = true
						end
					end
				end
				local kept = {
					Kills = count(entry.Kills),
					Boss = count(entry.Boss),
					Pip = if Validate.IsInt(entry.Pip, 0, 7) then entry.Pip else 0,
					Claimed = claimed,
				}
				if kept.Kills > 0 or kept.Boss > 0 or kept.Pip > 0 or next(claimed) ~= nil then
					out[id] = kept
				end
			end
		end
	end
	return out
end

-- Per known die: mastery Xp and the claimed milestone levels. Claimed is a set keyed
-- by the level as a string ("5"): DataStores and remotes drop sparse numeric keys.
local function cleanMastery(stored: any)
	local mastery = {}
	if type(stored) == "table" then
		for id in Dice.Types do
			local entry = stored[id]
			if type(entry) == "table" then
				local claimed = {}
				if type(entry.Claimed) == "table" then
					for _, level in Progression.Mastery.Milestones do
						if entry.Claimed[tostring(level)] == true or entry.Claimed[level] == true then
							claimed[tostring(level)] = true
						end
					end
				end
				mastery[id] = { Xp = count(entry.Xp), Claimed = claimed }
			end
		end
	end
	return mastery
end

-- Dice Rating record: counters are integers 0..MAX_INT (anything else resets to 0); the last duel run id is 31-bit.
-- Streak may not exceed BestStreak.
local function cleanRecent(stored: any)
	local recent = {}
	if type(stored) == "table" then
		for _, entry in stored do
			if
				#recent < Matchmaking.RecentMax
				and type(entry) == "table"
				and Validate.IsInt(entry.UserId, 1, 2 ^ 53)
				and Validate.IsInt(entry.At, 0, 2 ^ 40)
			then
				table.insert(recent, { UserId = entry.UserId, At = entry.At })
			end
		end
	end
	return recent
end

local function cleanRating(stored: any)
	local rating = if type(stored) == "table" then stored else {}
	local best = count(rating.BestStreak)
	return {
		DR = count(rating.DR),
		Streak = math.min(count(rating.Streak), best),
		BestStreak = best,
		Wins = count(rating.Wins),
		Losses = count(rating.Losses),
		Draws = count(rating.Draws),
		LastDuelRunId = clampInt(rating.LastDuelRunId, 0, 2 ^ 31 - 1, 0),
		LostDR = count(rating.LostDR),
		LostDRRunId = clampInt(rating.LostDRRunId, 0, 2 ^ 31 - 1, 0), -- absent (older saves) = 0: no restorable loss
		Recent = cleanRecent(rating.Recent),
	}
end

-- Saved client settings: the cleaned value of each registry key that has one (a missing key
-- reads as its default on the client). Walks the registry, so a huge stored table costs nothing.
local function cleanFunnels(stored: any): { [string]: number }?
	if type(stored) ~= "table" then
		return nil
	end
	local funnels = {}
	for name, step in stored do
		if type(name) == "string" and #name <= 40 and Validate.IsInt(step, 1, 100) then
			funnels[name] = step
		end
	end
	return funnels
end

local function cleanSettings(stored: any)
	local settings = {}
	if type(stored) == "table" then
		for _, def in SettingsDefs.DEFS do
			settings[def.id] = SettingsDefs.clean(def, stored[def.id])
		end
	end
	return settings
end

local function cleanTitles(stored: any)
	local granted = {}
	if type(stored) == "table" and type(stored.Granted) == "table" then
		for id in TitleDefs.ById do
			if stored.Granted[id] == true then
				granted[id] = true
			end
		end
	end
	return { Equipped = TitleDefs.clean(type(stored) == "table" and stored.Equipped or nil), Granted = granted }
end

-- Returns (profile) or (nil, problem). Problems: "Corrupt", "NewerVersion". A nil
-- A nil `stored` starts onboarding. Never mutates `stored`.
-- The raw migration chain up to (not past) `version`, unsanitised: lets specs read the old-roster id space of the steps before
-- v22. nil for a bad shape or a version that is not older than the target.
function ProfileSchema.MigrateTo(stored: any, version: number)
	if type(stored) ~= "table" or not Validate.IsInt(stored.Version, 1, version) then
		return nil
	end
	local data = deepCopy(stored)
	while data.Version < version do
		local step = MIGRATIONS[data.Version]
		if step == nil then
			return nil
		end
		data = step(data)
		data.Version += 1
	end
	return data
end

function ProfileSchema.Migrate(stored: any)
	if stored == nil then
		return ProfileSchema.Default()
	end
	if type(stored) ~= "table" or not Validate.IsInt(stored.Version, 1, 2 ^ 31) then
		return nil, "Corrupt"
	end
	if stored.Version > ProfileSchema.VERSION then
		return nil, "NewerVersion"
	end

	local data = stored
	if data.Version < ProfileSchema.VERSION then
		data = deepCopy(stored)
		while data.Version < ProfileSchema.VERSION do
			local step = MIGRATIONS[data.Version]
			if step == nil then
				return nil, "Corrupt"
			end
			data = step(data)
			data.Version += 1
		end
	end
	local dice = cleanDice(data.Dice)
	local stats = if type(data.Stats) == "table" then data.Stats else {}
	local login = if type(data.Login) == "table" then data.Login else {}
	local deck = if Deck.Check(dice, data.Deck) then table.clone(data.Deck) else table.clone(Dice.Deck)

	local items = cleanCounts(currentItems(data), Inventory.Items)
	local profile = {
		Version = ProfileSchema.VERSION,
		Gold = count(data.Gold),
		BestWave = count(data.BestWave),
		BestWave2 = count(data.BestWave2),
		StagesCleared = cleanStages(data.StagesCleared),
		StageStars = cleanStars(data.StageStars, data.StagesCleared),
		BoardClaims = cleanBoardClaims(data.BoardClaims),
		RunsPlayed = count(data.RunsPlayed),
		Funnels = cleanFunnels(data.Funnels),
		Lent = if type(data.Lent) == "string" and Dice.Types[data.Lent] then data.Lent else "",
		Onboarded = data.Onboarded == true,
		PlaySeconds = count(data.PlaySeconds),
		TrialCleared = data.TrialCleared == true,
		SpeedVote = if Validate.IsInt(data.SpeedVote, 1, 3)
			then data.SpeedVote
			elseif data.FastSpeed == true then 2
			else 1, -- FastSpeed: the older 2x-only vote
		AllUnlocked = data.AllUnlocked == true,
		LastRewardRunId = if Validate.IsInt(data.LastRewardRunId, 0, 2 ^ 31 - 1) then data.LastRewardRunId else 0, -- run ids are 31-bit
		StageWaveReward = {
			RunId = if type(data.StageWaveReward) == "table"
					and Validate.IsInt(data.StageWaveReward.RunId, 0, 2 ^ 31 - 1)
				then data.StageWaveReward.RunId
				else 0,
			Waves = if type(data.StageWaveReward) == "table" then count(data.StageWaveReward.Waves) else 0,
			Gold = if type(data.StageWaveReward) == "table" then count(data.StageWaveReward.Gold) else 0,
			Gems = if type(data.StageWaveReward) == "table" then count(data.StageWaveReward.Gems) else 0,
			Xp = if type(data.StageWaveReward) == "table" then count(data.StageWaveReward.Xp) else 0,
		},
		DoubleRun = cleanDoubleRun(data.DoubleRun),
		profileRevision = Validate.IsInt(data.profileRevision, 0, 2 ^ 52) and data.profileRevision or 0,
		adminEditId = if type(data.adminEditId) == "string" and #data.adminEditId == 36 then data.adminEditId else nil,
		Dice = dice,
		Refund = cleanRefund(data.Refund),
		Deck = deck,
		Teams = Teams.Clean(data.Teams, dice),
		Claimed = cleanFlags(data.Claimed, Quests.List, function(quest)
			return quest.Period == nil
		end),
		Daily = cleanDaily(data.Daily),
		Endless = cleanEndless(data.Endless),
		DiceQuests = cleanDiceQuests(data.DiceQuests),
		Redeemed = cleanRedeemed(data.Redeemed),
		Gems = count(data.Gems),
		TraitCrystals = count(data.TraitCrystals),
		RaidTokens = count(data.RaidTokens),
		Lapis = count(data.Lapis),
		Xp = count(data.Xp),
		Items = items,
		CardNo = Numbers.Clean(data.CardNo, items), -- the numbers of the Shiny cards
		Cosmetics = cleanCosmetics(data.Cosmetics),
		Stats = {
			Kills = count(stats.Kills),
			Wins = count(stats.Wins),
			Rolls = count(stats.Rolls),
			Tablets = count(stats.Tablets),
			Rerolls = count(stats.Rerolls),
			Summons = count(stats.Summons),
			Merges = count(stats.Merges),
			PeakPip = if Validate.IsInt(stats.PeakPip, 0, 7) then stats.PeakPip else 0,
			Evolves = count(stats.Evolves),
			DiceQuestClaims = count(stats.DiceQuestClaims),
			StageClears = count(stats.StageClears),
		},
		Weekly = cleanWeekly(data.Weekly),
		Login = {
			-- 8-28 = a save from the old 28-day calendar: the same day of the week
			Streak = if Validate.IsInt(login.Streak, 1, 28) then (login.Streak - 1) % 7 + 1 else 0,
			LastDay = count(login.LastDay),
			LastAt = cleanTime(login.LastAt),
		},
		NotifyId = if type(data.NotifyId) == "string"
				and string.match(data.NotifyId, "^[%w%-]+$")
				and #data.NotifyId <= 64
			then data.NotifyId
			else "",
		Milestones = cleanMilestones(data.Milestones),
		LevelSeen = if Validate.IsInt(data.LevelSeen, 1, Progression.Account.Max) then data.LevelSeen else 1,
		Achievements = cleanFlags(data.Achievements, Achievements.List),
		Mastery = cleanMastery(data.Mastery),
		Settings = cleanSettings(data.Settings),
		Titles = cleanTitles(data.Titles),
		RollPity = cleanRollPity(data.RollPity, "Max"),
		RollSecretPity = cleanRollPity(data.RollSecretPity, "Secret"),
		Purchases = cleanPurchases(data.Purchases),
		Receipts = cleanReceipts(data.Receipts),
		Gifts = cleanGifts(data.Gifts),
		GrantedPasses = cleanGrantedPasses(data.GrantedPasses),
		Challenges = Challenges.Clean(data.Challenges),
		Market = Market.Clean(data.Market),
		Trade = Trade.Clean(data.Trade), -- a trade a crash or a leave cut in half (Infrastructure/TradeDeal)
		Pass = Pass.Clean(data.Pass),
		RollPotionUntil = cleanTime(data.RollPotionUntil), -- os.time the Roll Potion lasts to
		SuperRollUntil = cleanTime(data.SuperRollUntil), -- same for the Super Roll Potion
		Rating = cleanRating(data.Rating),
	}
	if data.LevelSeen == nil then
		Unlocks.Keep(profile)
	end

	-- Store metadata: keep a well-formed lease so a held lease is honoured.
	local lease = data.sessionLease
	if
		type(lease) == "table"
		and type(lease.jobId) == "string"
		and type(lease.expiresAt) == "number"
		and lease.expiresAt == lease.expiresAt
		and lease.expiresAt ~= math.huge
		and lease.expiresAt ~= -math.huge
	then
		profile.sessionLease = { jobId = lease.jobId, expiresAt = lease.expiresAt }
	end
	return profile
end

return ProfileSchema
