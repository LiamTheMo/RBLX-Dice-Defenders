-- Quest progress, claims, the run reward and daily/weekly tracking. Pure: callers
-- pass `now` (unix seconds). Every payment is one Rewards.Apply bundle. Progress
-- is derived, never stored: one-time quests read profile stats, the daily reads
-- profile.Daily.Kills, weeklies read profile.Weekly[quest.Weekly].
--
-- Effective day = max(Day(now), Daily.Day) and effective week = max(Week(now),
-- Weekly.Week) everywhere, so a clock that goes backwards can never reopen a claimed
-- day or week. Daily and Weekly roll only in SettleRun, and only when the effective
-- period is later than the stored one; View and Claim never roll.
local Balance = require(script.Parent.Parent.Config.Balance)
local Config = require(script.Parent.Parent.Config.Quests)
local Dice = require(script.Parent.Parent.Config.Dice)
local Economy = require(script.Parent.Economy)
local Formulas = require(script.Parent.Formulas)
local Rewards = require(script.Parent.Rewards)
local Shop = require(script.Parent.Shop)
local Validate = require(script.Parent.Validate)
local TraitDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TraitDefs"))
local FeatureLocks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)

-- The Guide step that needs a reroll waits while rerolls are closed: unclaimable, and the rest of the Guide goes on without it.
-- An admin (isAdmin) has rerolls open, so for them the step is a normal one.
local function soon(id: string, isAdmin: boolean?): boolean
	return id == TraitDefs.GuideStep and not FeatureLocks.CanAccess("TraitReroll", isAdmin == true)
end

local Quests = {}

Quests.Rng = Random.new() -- the shard drop rolls; tests swap it

local DAY = 86400
local MAX_KILLS_PER_RUN = 1_000_000

local function validNow(now: any): boolean
	return type(now) == "number" and now == now and now ~= math.huge and now >= 0
end

function Quests.Day(now: number): number
	return math.floor(now / DAY)
end

-- Weeks start Monday 00:00 UTC (day 0, 1970-01-01, was a Thursday).
function Quests.Week(now: number): number
	return math.floor((Quests.Day(now) + 3) / 7)
end

local function effectiveDay(profile, now: number): number
	return math.max(Quests.Day(now), profile.Daily.Day)
end

local function effectiveWeek(profile, now: number): number
	return math.max(Quests.Week(now), profile.Weekly.Week)
end

-- The quest's guaranteed shard {Id, Amount} for the row, or nil.
local function tabletOf(quest)
	local id, amount = next(quest.Reward.Items or {})
	return if id then { Id = id, Amount = amount } else nil
end

-- Stats the Guide quests read that are not a plain profile field.
local function countKeys(t: any): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
local Derived = {
	Rolls = function(profile)
		return profile.Stats.Rolls
	end,
	DiceUpgraded = function(profile) -- dice levelled past 1
		local n = 0
		for _, entry in profile.Dice do
			if entry.Level > 1 then
				n += 1
			end
		end
		return n
	end,
	DiceEquipped = function(profile)
		return #profile.Deck
	end,
	DiceOwned = function(profile)
		return countKeys(profile.Dice)
	end,
	DailyClaimed = function(profile) -- login rewards claimed (the streak never drops below its first day once claimed)
		return profile.Login.Streak
	end,
	ReleaseRedeemed = function(profile)
		return if profile.Redeemed.release then 1 else 0
	end,
	GuideClaimed = function(profile, isAdmin) -- Guide steps claimed (the completion reward waits for all of them)
		local n = 0
		for _, q in Config.List do
			if q.Guide and (profile.Claimed[q.Id] == true or soon(q.Id, isAdmin)) then -- a waiting step counts, or nobody could finish
				n += 1
			end
		end
		return n
	end,
	TabletsUsed = function(profile)
		return profile.Stats.Tablets
	end,
	TraitRerolls = function(profile)
		return profile.Stats.Rerolls
	end,
	DuelsPlayed = function(profile)
		return profile.Rating.Wins + profile.Rating.Losses
	end,
	QuestsClaimed = function(profile) -- any quest but a Guide step
		local n = countKeys(profile.Daily.Claimed) + countKeys(profile.Weekly.Claimed)
		for id in profile.Claimed do
			if not Config.ById[id].Guide then
				n += 1
			end
		end
		return n
	end,
}

-- (progress, claimed) for one quest on `day` / `week`; progress is capped at Goal.
local function status(profile, quest, day: number, week: number, isAdmin: boolean?): (number, boolean)
	if quest.Weekly then
		if profile.Weekly.Week ~= week then
			return 0, false -- not rolled yet: a new week starts empty
		end
		return math.min(quest.Goal, profile.Weekly[quest.Weekly]), profile.Weekly.Claimed[quest.Id] == true
	end
	if quest.Daily then
		if profile.Daily.Day ~= day then
			return 0, false -- not rolled yet: a new day starts empty
		end
		return math.min(quest.Goal, profile.Daily[quest.Stat or "Kills"]), profile.Daily.Claimed[quest.Id] == true
	end
	local derive = Derived[quest.Stat]
	local stat = if derive then derive(profile, isAdmin) else profile[quest.Stat]
	local value = if type(stat) == "boolean" then (if stat then 1 else 0) else stat
	return math.min(quest.Goal, value), profile.Claimed[quest.Id] == true
end

-- { Quests = {{Id, Name, Desc, Goal, Progress, Gold, Gems, Tablet = {Id, Amount}?, Claimed, Daily, Section}},
-- DailyResetAt, WeeklyResetAt } for the Meta push; Section is "Story", "Daily" or "Weekly".
function Quests.View(profile: any, now: number, isAdmin: boolean?)
	local day, week = effectiveDay(profile, now), effectiveWeek(profile, now)
	local list = {}
	for _, quest in Config.List do
		local progress, claimed = status(profile, quest, day, week, isAdmin)
		table.insert(list, {
			Id = quest.Id,
			Name = quest.Name,
			Desc = quest.Desc,
			Goal = quest.Goal,
			Progress = progress,
			Gold = quest.Reward.Gold or 0,
			Gems = quest.Reward.Gems or 0,
			TraitCrystals = quest.Reward.TraitCrystals or 0,
			RandomDie = quest.Reward.RandomDie,
			Tablet = tabletOf(quest),
			Claimed = claimed,
			Soon = if soon(quest.Id, isAdmin) then true else nil, -- the client shows SOON and skips it
			Daily = quest.Daily == true,
			Section = if quest.Daily
				then "Daily"
				elseif quest.Weekly then "Weekly"
				elseif quest.Guide then "Guide"
				elseif quest.GuideFinal then "GuideFinal"
				else "Story",
		})
	end
	-- Week w starts on day 7w - 3 (a Monday).
	return { Quests = list, DailyResetAt = (day + 1) * DAY, WeeklyResetAt = ((week + 1) * 7 - 3) * DAY }
end

-- The claim-time surprise for a Daily or Weekly quest (Config.Bonus): { Die = id } or { Potion = "RollPotion" | "TabletPotion",
-- Seconds } or nil. One roll: a random die first, then a potion; both are rare.
local function rollBonus(quest)
	local cfg = Config.Bonus[if quest.Daily then "Daily" elseif quest.Weekly then "Weekly" else ""]
	if cfg == nil then
		return nil
	end
	local roll = Quests.Rng:NextNumber() * 100
	if roll < cfg.DiePct then
		return { Die = Shop.RandomDie(cfg.DieRarity) }
	elseif roll < cfg.DiePct + cfg.PotionPct then
		return {
			Potion = if Quests.Rng:NextNumber() < 0.5 then "RollPotion" else "TabletPotion",
			Seconds = cfg.PotionSecs,
		}
	end
	return nil
end

-- Pays the quest's Reward bundle, then writes its flag (Daily, Weekly or Claimed)
-- with no yield between. Codes: BadTime, UnknownQuest, AlreadyClaimed, NotComplete,
-- or a Rewards.Apply code (Overflow); a rejection changes nothing. A paid claim returns (true, nil, bonus?), see rollBonus.
function Quests.Claim(profile: any, id: any, now: any, isAdmin: boolean?): (boolean, string?)
	if not validNow(now) then
		return false, "BadTime"
	end
	local quest = if type(id) == "string" then Config.ById[id] else nil
	if quest == nil then
		return false, "UnknownQuest"
	end
	local progress, claimed = status(profile, quest, effectiveDay(profile, now), effectiveWeek(profile, now), isAdmin)
	if claimed then
		return false, "AlreadyClaimed"
	end
	if progress < quest.Goal then
		return false, "NotComplete"
	end
	if soon(quest.Id, isAdmin) then
		return false, "ComingSoon"
	end
	if quest.Guide then -- Guide steps pay in order: progress counts early, the reward waits for the steps before it
		for _, other in Config.List do
			if other == quest then
				break
			elseif other.Guide and profile.Claimed[other.Id] ~= true and not soon(other.Id, isAdmin) then
				return false, "Locked"
			end
		end
	end
	local bundle = table.clone(quest.Reward)
	bundle.Items = table.clone(bundle.Items or {})
	if bundle.RandomDie then
		bundle.Dice, bundle.RandomDie = { [Shop.RandomDie(bundle.RandomDie)] = 1 }, nil
	end
	local bonus = rollBonus(quest)
	if bonus and bonus.Die then
		bundle.Dice = bundle.Dice or {}
		bundle.Dice[bonus.Die] = (bundle.Dice[bonus.Die] or 0) + 1
	end
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	if bonus and bonus.Potion then
		local field = if bonus.Potion == "RollPotion" then "RollPotionUntil" else "TabletPotionUntil"
		profile[field] = math.max(profile[field], now) + bonus.Seconds
	end
	if quest.Weekly then
		profile.Weekly.Claimed[quest.Id] = true
	elseif quest.Daily then
		profile.Daily.Claimed[quest.Id] = true
	else
		profile.Claimed[quest.Id] = true
	end
	return true, nil, bonus
end

-- Chance in percent that a cleared wave `wave` drops one of a Balance.TabletDrops entry (0 before its From wave).
function Quests.DropPct(drop: any, wave: number): number
	if wave < drop.From then
		return 0
	end
	return math.min(drop.MaxPct, drop.StartPct + drop.PerWavePct * (wave - drop.From))
end

-- The Mythic a cleared boss wave `wave` drops (id) or nil: StartPct from the first boss, rising from wave From, only for a released die.
function Quests.BossDieDrop(wave: number, variant: string?): string?
	local cfg, id = Balance.BossDieDrop, if variant then Balance.BossDice[variant] else nil
	if id == nil or Dice.Types[id] == nil then
		return nil
	end
	local pct = math.min(cfg.MaxPct, cfg.StartPct + cfg.PerWavePct * math.max(0, wave - cfg.From))
	return if Quests.Rng:NextNumber() * 100 < pct then id else nil
end

-- {[tabletId] = count} dropped by the one cleared wave `wave` (every shard rolls once), or nil when nothing dropped.
function Quests.WaveDrops(wave: number, boosted: boolean?, world: number?): { [string]: number }?
	local mul = (if boosted then Balance.TabletPotionMul else 1)
		* (if Worlds.Hard(world) then Balance.World2.RewardMul else 1)
	local items = nil
	for _, drop in Balance.TabletDrops do
		if Quests.Rng:NextNumber() * 100 < Quests.DropPct(drop, wave) * mul then
			items = items or {}
			items[drop.Item] = (items[drop.Item] or 0) + 1
		end
	end
	return items
end

-- {[tabletId] = count} for the waves 1..`waves` of a run (each wave rolls every shard once), or nil when nothing dropped.
function Quests.TabletDrops(waves: number, boosted: boolean?): { [string]: number }?
	local mul = if boosted then Balance.TabletPotionMul else 1
	local items = nil
	for _, drop in Balance.TabletDrops do
		for wave = drop.From, waves do
			if Quests.Rng:NextNumber() * 100 < Quests.DropPct(drop, wave) * mul then
				items = items or {}
				items[drop.Item] = (items[drop.Item] or 0) + 1
			end
		end
	end
	return items
end

-- What the paid "Double Rewards" grants again: the run's Gold, Gems, Xp, Trait Crystals and shards (never boss dice).
-- -> Profile.DoubleRun { RunId, Bundle }; RunId 0 = nothing to double.
function Quests.DoubleRun(runId: number, bundle: any): { RunId: number, Bundle: any }
	local again = {}
	for _, key in { "Gold", "Gems", "Xp", "TraitCrystals" } do
		again[key] = bundle[key]
	end
	if type(bundle.Items) == "table" and next(bundle.Items) then
		again.Items = table.clone(bundle.Items)
	end
	return { RunId = if next(again) then runId else 0, Bundle = again }
end

-- Pays the run reward once per run id as one Rewards bundle {Gold?, Xp?, Items?}
-- (zero parts left out), then updates the stats, adds the run's kills to today's and
-- this week's totals and gives each owned die of the match `deck` Mastery Xp = waves.
-- Returns (true, bundle) or (false, code); codes: BadKills, BadTime, BadRun,
-- BadWaves, BadResult, AlreadyGranted (a replay: no kills), or a Rewards.Apply code
-- (Overflow): on any refusal nothing changes, LastRewardRunId included.
function Quests.SettleRun(
	profile: any,
	runId: any,
	waves: any,
	kills: any,
	now: any,
	deck: { string }?,
	gemBonus: number?, -- fraction of extra run gems, e.g. 0.25 for +25% (rounded up)
	drops: { [string]: number }?, -- the shards already rolled wave by wave (none = a table, even empty); nil rolls them here
	dieDrops: { [string]: number }?, -- boss Mythics rolled wave by wave
	world: number?, -- 2 = Frost Peaks: rewards x World2.RewardMul, no BestWave, the rolled Trait Crystals
	crystals: number?, -- Trait Crystals rolled wave by wave in World 2
	stage: { Bundle: any, Flag: string? }? -- Stage mode: this bundle replaces the wave-based reward; Flag = the stage cleared (first-clear flag)
): (boolean, any)
	if not Validate.IsInt(kills, 0, MAX_KILLS_PER_RUN) then
		return false, "BadKills"
	end
	if not validNow(now) then
		return false, "BadTime"
	end
	if not Validate.IsInt(runId, 1, 2 ^ 31 - 1) then
		return false, "BadRun"
	end
	if not Validate.IsInt(waves, 0, Balance.MaxRunWaves) then
		return false, "BadWaves"
	end
	if profile.LastRewardRunId == runId then
		return false, "AlreadyGranted"
	end
	local gold, xp, baseGems = Formulas.RewardGold(waves), Formulas.RewardXp(waves), Formulas.RewardGems(waves)
	if not stage then -- Infinite mode pays more per wave: its enemies are as tough as the last stage's
		local mul = Balance.InfiniteMul
		gold, xp, baseGems = math.floor(gold * mul.Gold), math.floor(xp * mul.Xp), math.floor(baseGems * mul.Gems)
	end
	local gems = Formulas.BonusGems(baseGems, math.floor((gemBonus or 0) * 100 + 0.5))
	if Worlds.Hard(world) then
		local mul = Balance.World2.RewardMul
		gold, gems, xp = math.floor(gold * mul), math.floor(gems * mul), math.floor(xp * mul)
	end
	local bundle = {
		TraitCrystals = if crystals and crystals > 0 then crystals else nil,
		Gold = if gold > 0 then gold else nil,
		Gems = if gems > 0 then gems else nil,
		Xp = if xp > 0 then xp else nil,
		Dice = if dieDrops and next(dieDrops) then dieDrops else nil,
		Items = if drops
			then (if next(drops) then drops else nil)
			else Quests.TabletDrops(waves, profile.TabletPotionUntil > now),
	}
	if stage then
		bundle = stage.Bundle -- stage runs pay by stage, not by wave (and never drop dice, shards or crystals: those are Infinite mode)
	end
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	profile.LastRewardRunId = runId
	profile.DoubleRun = Quests.DoubleRun(runId, bundle)
	if stage then
		if stage.Flag then
			profile.StagesCleared[stage.Flag] = true
		end
	elseif world == 2 then -- Moonlit Mountain waves are not Rift Dungeon waves: they never open the next world
		profile.BestWave2 = math.max(profile.BestWave2 or 0, waves)
	elseif not Worlds.Valid(world) or world == 1 then
		profile.BestWave = math.max(profile.BestWave, waves)
	end -- worlds 3 and 4 keep no best wave yet (no profile field: docs/WORLD_REPLACEMENT.md)
	profile.RunsPlayed = math.min(Economy.MAX, profile.RunsPlayed + 1)
	local won = waves >= Balance.TrialWave
	profile.TrialCleared = profile.TrialCleared or won
	local day = effectiveDay(profile, now)
	if day > profile.Daily.Day then
		profile.Daily = { Day = day, Kills = 0, Runs = 0, Wave30 = 0, Wave50 = 0, Claimed = {} }
	end
	profile.Daily.Kills = math.min(Economy.MAX, profile.Daily.Kills + kills)
	profile.Daily.Runs = math.min(Economy.MAX, profile.Daily.Runs + 1)
	for field, wave in { Wave30 = 30, Wave50 = 50 } do
		profile.Daily[field] = math.min(Economy.MAX, profile.Daily[field] + (if waves >= wave then 1 else 0))
	end
	local week = effectiveWeek(profile, now)
	if week > profile.Weekly.Week then
		profile.Weekly = { Week = week, Kills = 0, Runs = 0, Wave50 = 0, Wave80 = 0, Wave100 = 0, Claimed = {} }
	end
	profile.Weekly.Kills = math.min(Economy.MAX, profile.Weekly.Kills + kills)
	profile.Weekly.Runs = math.min(Economy.MAX, profile.Weekly.Runs + 1)
	for field, wave in { Wave50 = 50, Wave80 = 80, Wave100 = 100 } do
		profile.Weekly[field] = math.min(Economy.MAX, profile.Weekly[field] + (if waves >= wave then 1 else 0))
	end
	profile.Stats.Kills = math.min(Economy.MAX, profile.Stats.Kills + kills)
	profile.Stats.Wins = math.min(Economy.MAX, profile.Stats.Wins + (if won then 1 else 0))
	if waves > 0 and type(deck) == "table" then
		local seen = {}
		for _, id in deck do
			if type(id) == "string" and Dice.Types[id] ~= nil and profile.Dice[id] ~= nil and not seen[id] then
				seen[id] = true
				local mastery = profile.Mastery[id] or { Xp = 0, Claimed = {} }
				mastery.Xp = math.min(Economy.MAX, mastery.Xp + waves)
				profile.Mastery[id] = mastery
			end
		end
	end
	return true, bundle
end

return Quests
