-- Quest progress, claims, the run reward and daily/weekly tracking (docs/QUESTS_V2.md). Pure: callers pass `now` (unix seconds).
-- Every payment is one Rewards.Apply bundle. Guide steps read profile stats; Daily and Weekly quests read the period's counters
-- (profile.Daily.C / Weekly.C) for the day's / week's deterministic pick (DailySet / WeeklySet); Endless quests read and spend
-- profile.Endless.C, which never resets; Dice quests (Shared/DiceQuestDefs)
-- read profile.DiceQuests and the die's saved Level / Evo. Counters only move through SettleRun (run counters, gated by Config.Gate)
-- and Bump (single events: a roll, a level-up, ...), both of which roll an elapsed period first.
--
-- Effective day = max(Day(now), Daily.Day) and effective week = max(Week(now), Weekly.Week) everywhere, so a clock that goes
-- backwards can never reopen a claimed day or week. Periods roll only in SettleRun / Bump, and only when the effective period is
-- later than the stored one; View and Claim never roll.
local Balance = require(script.Parent.Parent.Config.Balance)
local Config = require(script.Parent.Parent.Config.Quests)
local Board = require(script.Parent.Board)
local Dice = require(script.Parent.Parent.Config.Dice)
local Economy = require(script.Parent.Economy)
local Formulas = require(script.Parent.Formulas)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local Pass = require(script.Parent.Pass)
local Rewards = require(script.Parent.Rewards)
local Shop = require(script.Parent.Shop)
local Stages = require(script.Parent.Parent.Config.Stages)
local Validate = require(script.Parent.Validate)
local TraitDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TraitDefs"))
local TitleDefs = require(game:GetService("ReplicatedStorage").Shared.TitleDefs)
local DiceQuestDefs = require(game:GetService("ReplicatedStorage").Shared.DiceQuestDefs)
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

-- The reward's shards and materials for the row, sorted by id: {{Id, Amount, Name, Rarity}}.
local function itemsOf(reward)
	local out = {}
	for id, amount in reward.Items or {} do
		local item = Inventory.Items[id]
		table.insert(out, { Id = id, Amount = amount, Name = item.Name, Rarity = item.Rarity })
	end
	table.sort(out, function(a, b)
		return a.Id < b.Id
	end)
	return out
end

local function countKeys(t: any): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- Guide steps of one chapter that are claimed (a waiting step counts, or nobody could finish).
local function guideClaimed(profile, chapter: number, isAdmin: boolean?): number
	local n = 0
	for _, q in Config.List do
		if q.Guide and (q.Chapter or 1) == chapter and (profile.Claimed[q.Id] == true or soon(q.Id, isAdmin)) then
			n += 1
		end
	end
	return n
end

-- Stats the Guide quests read that are not a plain profile field.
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
	TopDieLevel = function(profile) -- the highest die level owned
		local top = 0
		for _, entry in profile.Dice do
			top = math.max(top, entry.Level)
		end
		return top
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
	GuideClaimed = function(profile, isAdmin) -- Chapter I steps claimed (the completion reward waits for all of them)
		return guideClaimed(profile, 1, isAdmin)
	end,
	GuideClaimed2 = function(profile, isAdmin)
		return guideClaimed(profile, 2, isAdmin)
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
	Summons = function(profile)
		return profile.Stats.Summons
	end,
	Merges = function(profile)
		return profile.Stats.Merges
	end,
	PeakPip = function(profile)
		return profile.Stats.PeakPip
	end,
	DiceQuestClaims = function(profile)
		return profile.Stats.DiceQuestClaims
	end,
	FirstStage = function(profile) -- World 1 Stage 1 cleared (Config/Stages flag "W1S1")
		return if profile.StagesCleared.W1S1 then 1 else 0
	end,
	SecondStage = function(profile) -- World 1 Stage 2 cleared
		return if profile.StagesCleared.W1S2 then 1 else 0
	end,
	QuestsClaimed = function(profile) -- any quest but a Guide step (a Dice quest counts too)
		local n = countKeys(profile.Daily.Claimed) + countKeys(profile.Weekly.Claimed)
		n += profile.Stats.DiceQuestClaims + profile.Endless.Claims
		for id in profile.Claimed do
			if not Config.ById[id].Guide then
				n += 1
			end
		end
		return n
	end,
}

-- The Daily / Weekly sets -----------------------------------------------------------------------------------------------
-- A group (Config.Groups) shows one quest of its pool per period. The pick is a walk: the first period's index is hashed
-- and each next one adds a hashed step of 1..n-1, so it never repeats the previous period's pick and is the same on every server
-- (integer arithmetic only, no Random). The walk is cached per group and advanced forward; asking for an earlier period restarts it.
-- shortcut: a period past MAX_UNIT (day 60000, year 2134) is picked by hash alone (repeats possible); upgrade if the game lives that long.
local MAX_UNIT = 60000
local PRIME = 2147483647

local function mix(x: number): number
	return (x % PRIME * 48271) % PRIME
end

local function hashed(unit: number, group: number): number
	return mix(mix(mix(unit * 7919 + group * 104729 + 1)))
end

local walks = {}
local function pickIndex(kind: string, group: number, n: number, unit: number): number
	if n <= 1 then
		return 1
	elseif unit > MAX_UNIT then
		return hashed(unit, group) % n + 1
	end
	local key = kind .. group
	local walk = walks[key]
	if walk == nil or unit < walk.Unit then
		walk = { Unit = 0, Index = hashed(0, group) % n + 1 }
		walks[key] = walk
	end
	while walk.Unit < unit do
		walk.Unit += 1
		walk.Index = (walk.Index - 1 + hashed(walk.Unit, group) % (n - 1) + 1) % n + 1
	end
	return walk.Index
end

local function pickSet(period: string, unit: number): { any }
	local set = {}
	for i, group in Config.Groups[period] do
		local pool = Config.Pools[period][group]
		set[i] = pool[pickIndex(period, i, #pool, unit)]
	end
	return set
end

-- The day's Daily quests (one per group) for UTC day number `day`: deterministic, never the same quest two days running.
function Quests.DailySet(day: number): { any }
	return pickSet("Daily", day)
end

-- The week's Weekly quests (one per group) for week number `week` (Quests.Week).
function Quests.WeeklySet(week: number): { any }
	return pickSet("Weekly", week)
end

local function setOf(period: string, day: number, week: number): { any }
	return if period == "Daily" then Quests.DailySet(day) else Quests.WeeklySet(week)
end

-- Infinite, Ranger and Challenges open once every stage of a world is cleared.
local NEEDS_WORLD = { RangerClears = true, ChallengeClears = true }
local function worldDone(profile): boolean
	for world = 1, Worlds.Count do
		if Stages.InfiniteOpen(profile.StagesCleared, world) then
			return true
		end
	end
	return false
end

-- The profile's own set: while a Daily quest's mode is still locked for this player, its group's Early quest (Config.Early) has the slot,
-- and keeps it for the day once claimed.
local function setFor(profile, period: string, day: number, week: number): { any }
	local set = setOf(period, day, week)
	if period ~= "Daily" then
		return set
	end
	for i, quest in set do
		local early = Config.Early[quest.Group]
		if early then
			local locked = NEEDS_WORLD[quest.Counter] or string.sub(quest.Counter, 1, 3) == "Inf"
			if
				(profile.Daily.Day == day and profile.Daily.Claimed[early.Id] == true)
				or (locked and not worldDone(profile))
			then
				set[i] = early
			end
		end
	end
	return set
end

-- (progress, claimed, available) for one Config quest on `day` / `week`; progress is capped at Goal. A Daily / Weekly quest that
-- is not in the current set is unavailable.
local function status(profile, quest, day: number, week: number, isAdmin: boolean?): (number, boolean, boolean)
	local period = quest.Period
	if period == "Endless" then -- never claimed: a claim spends the progress
		local have = profile.Endless.C[quest.Counter] or 0
		return math.min(quest.Goal, have), false, Config.EndlessOf[quest.Counter] == quest
	elseif period then
		local state, current = profile[period], if period == "Daily" then day else week
		local set = setFor(profile, period, day, week)
		local live = state[if period == "Daily" then "Day" else "Week"] == current
		if quest.Chest then
			local n = 0
			for _, q in set do
				if live and state.Claimed[q.Id] == true then
					n += 1
				end
			end
			return math.min(quest.Goal, n), live and state.Claimed[quest.Id] == true, true
		end
		if table.find(set, quest) == nil then
			return 0, false, false
		elseif not live then
			return 0, false, true -- not rolled yet: a new period starts empty
		end
		return math.min(quest.Goal, state.C[quest.Counter] or 0), state.Claimed[quest.Id] == true, true
	end
	local derive = Derived[quest.Stat]
	local stat = if derive then derive(profile, isAdmin) else profile[quest.Stat]
	local value = if type(stat) == "boolean" then (if stat then 1 else 0) else stat
	return math.min(quest.Goal, value), profile.Claimed[quest.Id] == true, true
end

-- A die's quest state: the stored counters plus the die's saved Level and Evo (Shared/DiceQuestDefs.Progress reads it).
local function dieState(profile, die: string)
	local saved, entry = profile.DiceQuests[die] or {}, profile.Dice[die] or {}
	return {
		Kills = saved.Kills or 0,
		Boss = saved.Boss or 0,
		Pip = saved.Pip or 0,
		Level = entry.Level or 1,
		Evo = entry.Evo or 0,
	}
end

local function diceClaimed(profile, die: string, slot: number): boolean
	local saved = profile.DiceQuests[die]
	return saved ~= nil and saved.Claimed[tostring(slot)] == true
end

local function rowOf(quest, progress: number, claimed: boolean, section: string, isAdmin: boolean?)
	return {
		Id = quest.Id,
		Name = quest.Name,
		Desc = quest.Desc,
		Goal = quest.Goal,
		Progress = progress,
		Gold = quest.Reward.Gold or 0,
		Gems = quest.Reward.Gems or 0,
		TraitCrystals = quest.Reward.TraitCrystals or 0,
		RandomDie = quest.Reward.RandomDie,
		Items = itemsOf(quest.Reward),
		Counter = quest.Counter, -- the client picks the row's art by it
		Claimed = claimed,
		Soon = if soon(quest.Id, isAdmin) then true else nil, -- the client shows SOON and skips it
		Daily = quest.Period == "Daily",
		Chest = if quest.Chest then true else nil,
		Chapter = if quest.Guide or quest.GuideFinal then quest.Chapter or 1 else nil,
		Section = section,
	}
end

-- { Quests = {{Id, Name, Desc, Goal, Progress, Gold, Gems, TraitCrystals, RandomDie?, Items = {{Id, Amount, Name, Rarity}}, Counter?, Claimed,
-- Daily, Chest?, Chapter?, Section}}, DiceQuests = {{Id, Kills, Boss, Pip, Level, Evo, Claimed = bitmask of claimed slots}} (owned dice only; names, goals and
-- rewards come from Shared/DiceQuestDefs), DailyResetAt, WeeklyResetAt } for the Meta push; Section is "Guide", "GuideFinal",
-- "Daily" or "Weekly" (the day's / week's set and its chest) or "Endless".
function Quests.View(profile: any, now: number, isAdmin: boolean?)
	local day, week = effectiveDay(profile, now), effectiveWeek(profile, now)
	local list = {}
	for _, quest in Config.List do
		if quest.Guide or quest.GuideFinal then
			local progress, claimed = status(profile, quest, day, week, isAdmin)
			table.insert(list, rowOf(quest, progress, claimed, if quest.Guide then "Guide" else "GuideFinal", isAdmin))
		end
	end
	for _, period in { "Daily", "Weekly" } do
		local set = setFor(profile, period, day, week)
		table.insert(set, Config.ById[if period == "Daily" then "DCH" else "WCH"])
		for _, quest in set do
			local progress, claimed = status(profile, quest, day, week, isAdmin)
			table.insert(list, rowOf(quest, progress, claimed, period, isAdmin))
		end
	end
	for _, quest in Config.Endless do
		table.insert(list, rowOf(quest, status(profile, quest, day, week), false, "Endless", isAdmin))
	end
	local diceRows = {}
	for _, die in DiceQuestDefs.Ids do
		if profile.Dice[die] ~= nil then
			local state, mask = dieState(profile, die), 0
			for slot = 1, DiceQuestDefs.Count(die) do
				if diceClaimed(profile, die, slot) then
					mask += 2 ^ (slot - 1)
				end
			end
			table.insert(diceRows, {
				Id = die,
				Kills = state.Kills,
				Boss = state.Boss,
				Pip = state.Pip,
				Level = state.Level,
				Evo = state.Evo,
				Claimed = mask,
			})
		end
	end
	-- Week w starts on day 7w - 3 (a Monday).
	return {
		Quests = list,
		DiceQuests = diceRows,
		DailyResetAt = (day + 1) * DAY,
		WeeklyResetAt = ((week + 1) * 7 - 3) * DAY,
	}
end

-- The claim-time surprise for a Daily or Weekly quest (Config.Bonus): { Die = id } or { Potion = "RollPotion",
-- Seconds } or nil. One roll: a random die first, then a potion; both are rare.
local function rollBonus(quest)
	local cfg = Config.Bonus[quest.Period or ""]
	if cfg == nil then
		return nil
	end
	local roll = Quests.Rng:NextNumber() * 100
	if roll < cfg.DiePct then
		return { Die = Shop.RandomDie(cfg.DieRarity) }
	elseif roll < cfg.DiePct + cfg.PotionPct then
		return {
			Potion = "RollPotion",
			Seconds = cfg.PotionSecs,
		}
	end
	return nil
end

-- The reward's optional title hook: inert unless the profile keeps a Titles.Granted set and the id names a real title.
local function grantTitle(profile, title: any)
	if
		type(title) == "string"
		and TitleDefs.ById[title] ~= nil
		and type(profile.Titles) == "table"
		and type(profile.Titles.Granted) == "table"
	then
		profile.Titles.Granted[title] = true
	end
end

-- Pays a Dice quest, then sets its flag with no yield between. The die must be owned.
local function claimDice(profile, die: string, slot: number): (boolean, string?)
	if profile.Dice[die] == nil then
		return false, "NotOwned"
	elseif diceClaimed(profile, die, slot) then
		return false, "AlreadyClaimed"
	elseif DiceQuestDefs.Progress(die, slot, dieState(profile, die)) < DiceQuestDefs.Goal(die, slot) then
		return false, "NotComplete"
	end
	local bundle = DiceQuestDefs.Reward(die, slot)
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	local saved = profile.DiceQuests[die] or { Kills = 0, Boss = 0, Pip = 0, Claimed = {} }
	saved.Claimed[tostring(slot)] = true
	profile.DiceQuests[die] = saved
	profile.Stats.DiceQuestClaims = math.min(Economy.MAX, profile.Stats.DiceQuestClaims + 1)
	return true, nil
end

-- Pays the quest's Reward bundle, then writes its flag (Daily, Weekly, Claimed or the die's) with no yield between. Codes: BadTime,
-- UnknownQuest, NotActive (a Daily / Weekly quest outside the current set), NotOwned (a Dice quest), AlreadyClaimed, NotComplete,
-- Locked, ComingSoon, or a Rewards.Apply code (Overflow); a rejection changes nothing. A paid Daily / Weekly claim returns
-- (true, nil, bonus?), see rollBonus.
function Quests.Claim(profile: any, id: any, now: any, isAdmin: boolean?): (boolean, string?)
	if not validNow(now) then
		return false, "BadTime"
	end
	local die, slot = DiceQuestDefs.Parse(id)
	if die then
		return claimDice(profile, die, slot)
	end
	local quest = if type(id) == "string" then Config.ById[id] else nil
	if quest == nil or quest.Retired then
		return false, "UnknownQuest"
	end
	local progress, claimed, available =
		status(profile, quest, effectiveDay(profile, now), effectiveWeek(profile, now), isAdmin)
	if not available then
		return false, "NotActive"
	elseif claimed then
		return false, "AlreadyClaimed"
	elseif progress < quest.Goal then
		return false, "NotComplete"
	elseif soon(quest.Id, isAdmin) then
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
	local title = bundle.Title
	bundle.Title = nil
	if bundle.RandomDie then
		bundle.Dice, bundle.RandomDie = { [Shop.RandomDie(bundle.RandomDie)] = 1 }, nil
	end
	local bonus = rollBonus(quest)
	if bonus and bonus.Die then
		bundle.Dice = bundle.Dice or {}
		bundle.Dice[bonus.Die] = (bundle.Dice[bonus.Die] or 0) + 1
	elseif bonus then
		Rewards.AddPotion(bundle, bonus.Potion, bonus.Seconds)
	end
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	Pass.Quest(profile, quest.Period, now, isAdmin)
	if quest.Period == "Endless" then -- what is over the Goal counts for the next round, but never finishes it: one claim per round
		local left = math.min(profile.Endless.C[quest.Counter] - quest.Goal, quest.Goal - 1)
		profile.Endless.C[quest.Counter] = if left > 0 then left else nil
		profile.Endless.Claims = math.min(Economy.MAX, profile.Endless.Claims + 1)
	elseif quest.Period then
		profile[quest.Period].Claimed[quest.Id] = true
	else
		profile.Claimed[quest.Id] = true
	end
	grantTitle(profile, title)
	return true, nil, bonus
end

-- RemoteGuard validator for ClaimQuests (ids): a list of 1..MAX_CLAIM_ALL distinct ids of 1..16 bytes.
local MAX_CLAIM_ALL = 400 -- every Dice quest plus every pool, with room to spare
function Quests.Shape(ids: any): boolean
	if type(ids) ~= "table" then
		return false
	end
	local n, seen = 0, {}
	for key, id in ids do
		n += 1
		if n > MAX_CLAIM_ALL or type(key) ~= "number" or type(id) ~= "string" or #id < 1 or #id > 16 or seen[id] then
			return false
		end
		seen[id] = true
	end
	return n > 0 and #ids == n
end

-- CLAIM ALL: pays every listed quest that is ready; the others are skipped (Guidebook steps too: they pay one at a time, in order).
-- Returns how many were paid and the rarities of the random dice among them ({ [rarity] = true }).
function Quests.ClaimAll(profile: any, ids: { string }, now: number): (number, { [string]: boolean })
	local paid, random = 0, {}
	for _, id in ids do
		local quest = Config.ById[id]
		if not (quest and (quest.Guide or quest.GuideFinal)) and Quests.Claim(profile, id, now) then
			paid += 1
			if quest and quest.Reward.RandomDie then
				random[quest.Reward.RandomDie] = true
			end
		end
	end
	return paid, random
end

-- Counters ----------------------------------------------------------------------------------------------------------------
-- Rolls an elapsed day / week: the stored period becomes the effective one and its counters and claim flags start empty.
local function rollPeriods(profile, now: number)
	local day = effectiveDay(profile, now)
	if day > profile.Daily.Day then
		profile.Daily = { Day = day, C = {}, Claimed = {} }
	end
	local week = effectiveWeek(profile, now)
	if week > profile.Weekly.Week then
		profile.Weekly = { Week = week, C = {}, Claimed = {} }
	end
end

local function addCounter(profile, counter: string, n: number)
	for _, period in { profile.Daily, profile.Weekly, if Config.EndlessOf[counter] then profile.Endless else nil } do
		period.C[counter] = math.min(Economy.MAX, (period.C[counter] or 0) + n)
	end
end

-- One event counted for the Daily, Weekly and Endless quests (a roll, level-up, evolve, trait reroll, shards used, a human duel win):
-- `counter` is a Config.Counters name, `n` a positive integer. Rolls an elapsed period first. Invalid input changes nothing.
function Quests.Bump(profile: any, counter: any, n: any, now: any)
	if
		type(counter) ~= "string"
		or not Config.Counters[counter]
		or not validNow(now)
		or not Validate.IsInt(n, 1, 1_000_000)
	then
		return
	end
	rollPeriods(profile, now)
	addCounter(profile, counter, n)
	if counter == "Evolves" then
		profile.Stats.Evolves = math.min(Economy.MAX, profile.Stats.Evolves + n)
	end
end

local function whole(x: any): number
	return if Validate.IsInt(x, 0, 1_000_000_000) then x else 0
end

-- Whether a settled run feeds the quests: the seat's own Active rule (docs/QUESTS_V2.md 6.3) and the per-day run cap.
-- `runStats` = { Summons, Merges, BossKills, Pip5, Pip7, Peak = {[die] = pip}, KillsBy = {[die] = n}, BossBy = {[die] = n}, Coop, Ranger, Flawless }
-- (Cleared, Odyssey, Admin: for the Odyssey Pass; Ranger = a cleared Ranger level, Flawless = a Story stage cleared with every heart).
function Quests.RunCounts(profile: any, waves: number, runStats: any): boolean
	local gate = Config.Gate
	return type(runStats) == "table"
		and waves >= gate.MinWaves
		and whole(runStats.Summons) >= gate.MinSummons
		and whole(runStats.Merges) >= gate.MinMerges
		and (profile.Daily.C.Runs or 0) < gate.MaxRunsPerDay
end

-- Adds one counted run to the quest counters, the Stats and the dice quests. `deck` limits the dice credited; `stage` = SettleRun's
-- (nil: an Infinite run).
local function countRun(profile, waves: number, kills: number, deck: any, rs, stage: any)
	local caps, coop = Config.Gate.Caps, rs.Coop == true
	local capped = math.min(caps.Kills, kills)
	local counters = {
		Kills = capped,
		Runs = 1,
		BossKills = math.min(caps.BossKills, whole(rs.BossKills)),
		CoopKills = if coop then capped else 0,
		CoopRuns = if coop then 1 else 0,
		InfWave10 = if not stage and waves >= 10 then 1 else 0,
		InfWave15 = if not stage and waves >= 15 then 1 else 0,
		InfWave20 = if not stage and waves >= 20 then 1 else 0,
		InfWave30 = if not stage and waves >= 30 then 1 else 0,
		InfWaves = if stage then 0 else waves,
		StageWaves = if stage then waves else 0,
		Flawless = if rs.Flawless == true then 1 else 0,
		Summons = whole(rs.Summons),
		Merges = whole(rs.Merges),
		Pip5 = whole(rs.Pip5),
		Pip7 = whole(rs.Pip7),
		StageClears = if stage and stage.Flag then 1 else 0,
		RangerClears = if stage and stage.Flag and rs.Ranger == true then 1 else 0,
	}
	for counter, n in counters do
		if n > 0 then
			addCounter(profile, counter, n)
		end
	end
	local stats, peak = profile.Stats, 0
	stats.Summons = math.min(Economy.MAX, stats.Summons + counters.Summons)
	stats.Merges = math.min(Economy.MAX, stats.Merges + counters.Merges)
	stats.StageClears = math.min(Economy.MAX, stats.StageClears + counters.StageClears)
	local fielded = {}
	if type(deck) == "table" then
		for _, die in deck do
			if type(die) == "string" and DiceQuestDefs.Has(die) and profile.Dice[die] ~= nil then
				fielded[die] = true
			end
		end
	end
	local function saved(die: string)
		local entry = profile.DiceQuests[die] or { Kills = 0, Boss = 0, Pip = 0, Claimed = {} }
		profile.DiceQuests[die] = entry
		return entry
	end
	if type(rs.Peak) == "table" then
		for die, pip in rs.Peak do
			if fielded[die] and Validate.IsInt(pip, 1, 99) then
				local entry = saved(die)
				entry.Pip = math.max(entry.Pip, math.min(pip, Board.MAX_PIP))
				peak = math.max(peak, entry.Pip)
			end
		end
	end
	stats.PeakPip = math.max(stats.PeakPip, peak)
	for field, source in { Kills = rs.KillsBy, Boss = rs.BossBy } do
		if type(source) == "table" then
			for die, n in source do
				if fielded[die] and Validate.IsInt(n, 1, 1_000_000_000) then
					local entry = saved(die)
					entry[field] = math.min(Economy.MAX, entry[field] + math.min(n, caps.Kills))
				end
			end
		end
	end
end

-- Chance in percent that a cleared wave `wave` drops one of a Balance.TabletDrops entry (0 before its From wave).
function Quests.DropPct(drop: any, wave: number): number
	if wave < drop.From then
		return 0
	end
	return math.min(drop.MaxPct, drop.StartPct + drop.PerWavePct * (wave - drop.From))
end

-- The Mythic a cleared boss wave `wave` drops (id) or nil: StartPct from the first boss, rising from wave From, only for a released die.
function Quests.BossDieDrop(wave: number, variant: string?, world: number?): string?
	local cfg, id = Balance.BossDieDrop, if variant then Balance.BossDice[variant] else nil
	if id == nil or Dice.Types[id] == nil or Dice.Types[id].world ~= (world or 1) then
		return nil
	end
	local pct = math.min(cfg.MaxPct, cfg.StartPct + cfg.PerWavePct * math.max(0, wave - cfg.From))
	return if Quests.Rng:NextNumber() * 100 < pct then id else nil
end

-- {[tabletId] = count} dropped by the one cleared wave `wave` (every shard rolls once), or nil when nothing dropped.
function Quests.WaveDrops(wave: number, world: number?): { [string]: number }?
	local mul = if Worlds.Hard(world) then Balance.World2.RewardMul else 1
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
function Quests.TabletDrops(waves: number): { [string]: number }?
	local items = nil
	for _, drop in Balance.TabletDrops do
		for wave = drop.From, waves do
			if Quests.Rng:NextNumber() * 100 < Quests.DropPct(drop, wave) then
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
-- Returns (true, bundle, pass XP) or (false, code); codes: BadKills, BadTime, BadRun,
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
	world: number?, -- 2-4: rewards x Formulas.WorldMul, no BestWave, the rolled Trait Crystals
	crystals: number?, -- Trait Crystals rolled wave by wave in World 2
	stage: { Bundle: any, TotalBundle: any?, Flag: string? }?, -- Bundle is unpaid remainder; TotalBundle includes previously paid waves
	runStats: any? -- this seat's run record (RunCounts); nil = the run feeds no quest counters, only Stats.Kills and Wins
): (boolean, any, number?)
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
	local pay = Formulas.WorldMul(world)
	gold, gems, xp = math.floor(gold * pay.Gold), math.floor(gems * pay.Gems), math.floor(xp * pay.Xp)
	local bundle = {
		TraitCrystals = if crystals and crystals > 0 then crystals else nil,
		Gold = if gold > 0 then gold else nil,
		Gems = if gems > 0 then gems else nil,
		Xp = if xp > 0 then xp else nil,
		Dice = if dieDrops and next(dieDrops) then dieDrops else nil,
		Items = if drops then (if next(drops) then drops else nil) else Quests.TabletDrops(waves),
	}
	if stage then
		bundle = stage.Bundle -- stage runs pay by stage, not by wave (and never drop dice, shards or crystals: those are Infinite mode)
	end
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	profile.LastRewardRunId = runId
	local resultBundle = if stage and stage.TotalBundle then stage.TotalBundle else bundle
	profile.DoubleRun = Quests.DoubleRun(runId, resultBundle)
	if stage then
		if stage.Flag then
			profile.StagesCleared[stage.Flag] = true
		end
	elseif world == 2 then -- Infinite Rooms waves are not Rift Dungeon waves: they never open the next world
		profile.BestWave2 = math.max(profile.BestWave2 or 0, waves)
	elseif not Worlds.Valid(world) or world == 1 then
		profile.BestWave = math.max(profile.BestWave, waves)
	end -- worlds 3 and 4 keep no best wave yet (no profile field: docs/WORLD_REPLACEMENT.md)
	profile.RunsPlayed = math.min(Economy.MAX, profile.RunsPlayed + 1)
	local won = waves >= Balance.TrialWave
	profile.TrialCleared = profile.TrialCleared or won
	rollPeriods(profile, now)
	local passXp = 0
	if Quests.RunCounts(profile, waves, runStats) then
		passXp = Pass.Run(profile, waves, runStats.Cleared == true, runStats.Odyssey == true, now, runStats.Admin)
		countRun(profile, waves, kills, deck, runStats, stage)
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
	return true, resultBundle, passXp
end

return Quests
