-- The ClaimQuest router (docs/GDD.md) and the small claim domains: the
-- LOGIN calendar, play milestones, achievements and die mastery. Pure: callers pass
-- `now` (os.time() seconds). Each claim validates fully, then pays one Rewards.Apply
-- bundle and writes its own once-only flag, with no yield between and the flag only
-- after Apply succeeded, so a rejection changes nothing.
-- Id spaces (disjoint, see claims.spec): quest ids (Config/Quests, and "DQ_<die>_<slot>" Dice quests), "LOGIN",
-- milestone ids (Config/Milestones), achievement ids (Config/Achievements) and
-- mastery "<dieId>:<level>" for a milestone level of Progression.Mastery, "LEVELUP" and "UNLOCKS" (Rules/Unlocks).
local Achievements = require(script.Parent.Parent.Config.Achievements)
local Daily = require(script.Parent.Parent.Config.Daily)
local Dice = require(script.Parent.Parent.Config.Dice)
local AwayRewards = require(game:GetService("ReplicatedStorage").Shared.AwayRewards)
local DiceQuestDefs = require(game:GetService("ReplicatedStorage").Shared.DiceQuestDefs)
local Milestones = require(script.Parent.Parent.Config.Milestones)
local RankRewards = require(script.Parent.Parent.Config.RankRewards)
local Progression = require(script.Parent.Parent.Config.Progression)
local QuestConfig = require(script.Parent.Parent.Config.Quests)
local Quests = require(script.Parent.Quests)
local Rewards = require(script.Parent.Rewards)
local Shop = require(script.Parent.Shop)
local Unlocks = require(script.Parent.Unlocks)

local Claims = {}

local DAY = 86400
local MASTERY = Progression.Mastery

-- Derived achievement progress, by Config/Achievements Stat.
local STAT = {
	RunsPlayed = function(p)
		return p.RunsPlayed
	end,
	TrialCleared = function(p)
		return if p.TrialCleared then 1 else 0
	end,
	Kills = function(p)
		return p.Stats.Kills
	end,
	Level = function(p)
		return (Progression.Level(p.Xp, Progression.Account))
	end,
	DiceOwned = function(p)
		local owned = 0
		for id in Dice.Types do
			if p.Dice[id] ~= nil then
				owned += 1
			end
		end
		return owned
	end,
}
for _, a in Achievements.List do
	assert(STAT[a.Stat], "Claims: no progress for achievement " .. a.Id)
end

local function validNow(now: any): boolean
	return type(now) == "number" and now == now and now ~= math.huge and now >= 0
end

-- (dieId, level) for "<dieId>:<level>" with a known die and a milestone level; the
-- level must be written plainly ("C01:05" is not an id).
local function masteryId(id: string): (string?, number?)
	local die, digits = string.match(id, "^(%w+):(%d+)$")
	if die == nil or Dice.Types[die] == nil then
		return nil, nil
	end
	local level = tonumber(digits)
	if tostring(level) ~= digits or MASTERY.Rewards[level] == nil then
		return nil, nil
	end
	return die, level
end

-- "Quest", "Login", "Unlock", "Milestone", "RankReward", "Achievement", "Mastery", or nil for an unknown id.
function Claims.Kind(id: any): string?
	if type(id) ~= "string" then
		return nil
	elseif QuestConfig.ById[id] or DiceQuestDefs.Parse(id) then
		return "Quest"
	elseif id == "LOGIN" then
		return "Login"
	elseif id == "LEVELUP" or id == "UNLOCKS" then
		return "Unlock"
	elseif Milestones.ById[id] then
		return "Milestone"
	elseif RankRewards.ById[id] then
		return "RankReward"
	elseif Achievements.ById[id] then
		return "Achievement"
	elseif masteryId(id) then
		return "Mastery"
	end
	return nil
end

-- Pays `bundle`, then sets flags[key]; nothing changes on a refusal.
local function pay(profile, bundle, flags, key: string): (boolean, string?)
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	flags[key] = true
	return true, nil
end

local function achievementProgress(profile, a): number
	return math.min(a.Goal, STAT[a.Stat](profile))
end

local function masteryEntry(profile, die: string)
	return if profile.Dice[die] ~= nil then profile.Mastery[die] else nil -- owned dice only
end

-- When the next calendar day opens: Daily.Every after the last claim. A save from before LastAt opens at the UTC midnight it was promised.
function Claims.LoginOpensAt(login: any): number
	if (login.LastAt or 0) > 0 then
		return login.LastAt + Daily.Every
	end
	return if login.LastDay > 0 then (login.LastDay + 1) * DAY else 0
end

-- Each claim pays the calendar's next day (Day 1 again after the last). A missed day never sends a player back.
local function claimLogin(profile, now: number): (boolean, string?, any?)
	local login = profile.Login
	if now < Claims.LoginOpensAt(login) then
		return false, "AlreadyClaimed" -- also a clock behind the last claim
	end
	local streak = login.Streak % #Daily.Days + 1
	local day = Daily.Days[streak]
	local bundle = table.clone(day.Reward)
	for kind, seconds in day.Potions or {} do
		Rewards.AddPotion(bundle, kind, seconds)
	end
	if day.Random then -- the dice are drawn now, so the same bundle is what the client animates
		bundle.Dice = table.clone(bundle.Dice or {})
		for rarity, n in day.Random do
			for _ = 1, n do
				local die = Shop.RandomDie(rarity)
				bundle.Dice[die] = (bundle.Dice[die] or 0) + 1
			end
		end
	end
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	login.Streak, login.LastDay, login.LastAt = streak, Quests.Day(now), math.floor(now) -- LastDay: servers of an older version still read it
	return true, nil, if day.Random then bundle else nil
end

-- Opens the away chest: pays what it holds and starts it over. Codes: NotComplete (under ChestMin), or a Rewards.Apply code.
function Claims.Chest(profile: any, now: number): (boolean, string?)
	if now - profile.ChestAt < AwayRewards.ChestMin then
		return false, "NotComplete"
	end
	local _, bundle = AwayRewards.Chest(profile.ChestAt, now)
	local ok, code = Rewards.Apply(profile, bundle)
	if ok then
		profile.ChestAt = math.floor(now)
	end
	return ok, code
end

-- Routes one ClaimQuest id. Codes: BadTime, UnknownQuest, AlreadyClaimed,
-- NotComplete, or a Rewards.Apply code (Overflow).
-- A paid milestone also returns the bundle it paid (its random dice resolved) as a third value. An Unlock pays nothing: it is marked as seen.
function Claims.Claim(profile: any, id: any, now: any, isAdmin: boolean?): (boolean, string?, any?)
	if not validNow(now) then
		return false, "BadTime"
	end
	local kind = Claims.Kind(id)
	if kind == "Quest" then
		return Quests.Claim(profile, id, now, isAdmin)
	elseif kind == "Login" then
		return claimLogin(profile, now)
	elseif kind == "Unlock" then
		return Unlocks.See(profile, id)
	elseif kind == "Milestone" or kind == "RankReward" then
		-- rank rewards (Config/RankRewards, paid at a DR) share the play milestones' flags; the ids never clash
		local m = Milestones.ById[id] or RankRewards.ById[id]
		local reached = if kind == "Milestone"
			then m.Reachable and (if m.World == 2 then profile.BestWave2 or 0 else profile.BestWave) >= m.Wave
			else profile.Rating.DR >= m.DR
		if profile.Milestones[id] then
			return false, "AlreadyClaimed"
		elseif not reached then
			return false, "NotComplete"
		end
		local bundle = m.Reward
		if m.Random then -- the dice are drawn now, so the same bundle is what the client animates
			bundle = table.clone(bundle)
			bundle.Dice = table.clone(bundle.Dice or {})
			for rarity, n in m.Random do
				for _ = 1, n do
					local die = Shop.RandomDie(rarity)
					bundle.Dice[die] = (bundle.Dice[die] or 0) + 1
				end
			end
		end
		local ok, code = pay(profile, bundle, profile.Milestones, id)
		return ok, code, if ok then bundle else nil
	elseif kind == "Achievement" then
		local a = Achievements.ById[id]
		if profile.Achievements[id] then
			return false, "AlreadyClaimed"
		elseif achievementProgress(profile, a) < a.Goal then
			return false, "NotComplete"
		end
		return pay(profile, a.Reward, profile.Achievements, id)
	elseif kind == "Mastery" then
		local die, level = masteryId(id)
		local key, entry = tostring(level), masteryEntry(profile, die)
		if entry ~= nil and entry.Claimed[key] then
			return false, "AlreadyClaimed"
		elseif entry == nil or Progression.Level(entry.Xp, MASTERY) < level then
			return false, "NotComplete"
		end
		return pay(profile, MASTERY.Rewards[level], entry.Claimed, key)
	end
	return false, "UnknownQuest"
end

-- Lobby display for the Meta push. Arrays only, read-only:
--   Login = {Streak, ClaimedToday, NextClaimAt, Every, NextDay?}: Streak counts the days of
--     the current cycle already claimed, NextDay the calendar day a claim now pays
--   Milestones, RankRewards = {{Id, Claimed, Claimable}}, Achievements = {{Id, Progress, Claimed}}
--   Mastery = {{Id, Level, Xp, XpGoal, Claimed = {levels}}} for owned dice, by Id
--   LevelSeen = the level last celebrated, Unlocks = {unlock ids due} (Rules/Unlocks): the client marks them as their shows start;
--   Locked = { [unlock id] = true } of what progress has not opened yet
function Claims.View(profile: any, now: number)
	local login = profile.Login
	local opensAt = Claims.LoginOpensAt(login)
	local open = now >= opensAt
	local streak = if open then login.Streak % #Daily.Days else login.Streak

	local milestones = {}
	for _, m in Milestones.List do
		local claimed = profile.Milestones[m.Id] == true
		table.insert(milestones, {
			Id = m.Id,
			Claimed = claimed,
			Claimable = not claimed and m.Reachable and profile.BestWave >= m.Wave,
		})
	end

	local frostMilestones = {}
	for _, m in Milestones.Frost do
		local claimed = profile.Milestones[m.Id] == true
		table.insert(frostMilestones, {
			Id = m.Id,
			Claimed = claimed,
			Claimable = not claimed and (profile.BestWave2 or 0) >= m.Wave,
		})
	end

	local rankRewards = {}
	for _, r in RankRewards.List do
		local claimed = profile.Milestones[r.Id] == true
		table.insert(
			rankRewards,
			{ Id = r.Id, Claimed = claimed, Claimable = not claimed and profile.Rating.DR >= r.DR }
		)
	end

	local achievements = {}
	for _, a in Achievements.List do
		table.insert(achievements, {
			Id = a.Id,
			Progress = achievementProgress(profile, a),
			Claimed = profile.Achievements[a.Id] == true,
		})
	end

	local mastery = {}
	for id in Dice.Types do
		if profile.Dice[id] ~= nil then
			local entry = profile.Mastery[id]
			local level, into, need = Progression.Level(if entry then entry.Xp else 0, MASTERY)
			local claimed = {}
			for _, lv in MASTERY.Milestones do
				if entry and entry.Claimed[tostring(lv)] then
					table.insert(claimed, lv)
				end
			end
			table.insert(mastery, { Id = id, Level = level, Xp = into, XpGoal = need, Claimed = claimed })
		end
	end
	table.sort(mastery, function(a, b)
		return a.Id < b.Id
	end)

	return {
		Login = {
			Streak = streak,
			ClaimedToday = not open,
			NextClaimAt = opensAt,
			Every = Daily.Every, -- each later day opens this long after the claim before it
			NextDay = if open then streak + 1 else nil,
		},
		Milestones = milestones,
		MilestonesFrost = frostMilestones,
		RankRewards = rankRewards,
		Achievements = achievements,
		Mastery = mastery,
		LevelSeen = profile.LevelSeen,
		Unlocks = Unlocks.Due(profile),
		Locked = Unlocks.Locked(profile),
	}
end

return Claims
