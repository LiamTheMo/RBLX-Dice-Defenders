-- The ClaimQuest router (docs/GDD.md) and the small claim domains: the
-- LOGIN calendar and play milestones. Pure: callers pass
-- `now` (os.time() seconds). Each claim validates fully, then pays one Rewards.Apply
-- bundle and writes its own once-only flag, with no yield between and the flag only
-- after Apply succeeded, so a rejection changes nothing.
-- Id spaces (disjoint, see claims.spec): quest ids (Config/Quests, and "DQ_<die>_<slot>" Dice quests), "LOGIN",
-- milestone ids (Config/Milestones), "LEVELUP" (Rules/Unlocks), "PASS" (Rules/Pass).
local Daily = require(script.Parent.Parent.Config.Daily)
local Dice = require(script.Parent.Parent.Config.Dice)
local DiceQuestDefs = require(game:GetService("ReplicatedStorage").Shared.DiceQuestDefs)
local Milestones = require(script.Parent.Parent.Config.Milestones)
local RankRewards = require(script.Parent.Parent.Config.RankRewards)
local QuestConfig = require(script.Parent.Parent.Config.Quests)
local Pass = require(script.Parent.Pass)
local Quests = require(script.Parent.Quests)
local Redeem = require(script.Parent.Redeem)
local Rewards = require(script.Parent.Rewards)
local Shop = require(script.Parent.Shop)
local Unlocks = require(script.Parent.Unlocks)

local Claims = {}

local DAY = 86400

local function validNow(now: any): boolean
	return type(now) == "number" and now == now and now ~= math.huge and now >= 0
end

-- "Quest", "Login", "Unlock", "Pass", "Milestone", "RankReward", or nil for an unknown id.
function Claims.Kind(id: any): string?
	if type(id) ~= "string" then
		return nil
	elseif QuestConfig.ById[id] or DiceQuestDefs.Parse(id) then
		return "Quest"
	elseif id == "LOGIN" then
		return "Login"
	elseif id == "LEVELUP" then
		return "Unlock"
	elseif id == "PASS" then
		return "Pass"
	elseif Milestones.ById[id] then
		return "Milestone"
	elseif RankRewards.ById[id] then
		return "RankReward"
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

-- When the next calendar day opens: Daily.Every after the last claim. A save from before LastAt opens at the UTC midnight it was promised.
function Claims.LoginOpensAt(login: any): number
	if (login.LastAt or 0) > 0 then
		return login.LastAt + Daily.Every
	end
	return if login.LastDay > 0 then (login.LastDay + 1) * DAY else 0
end

-- The die borrowed in the first game (Balance.LentDie), when this calendar day draws one of its rarity: then it is that one.
local function lentOn(profile, day): string?
	local die = Dice.Types[profile.Lent or ""]
	return if die and day.Random and day.Random[die.rarity] then profile.Lent else nil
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
	local lent = lentOn(profile, day)
	if day.Random then -- the dice are drawn now, so the same bundle is what the client animates
		bundle.Dice = table.clone(bundle.Dice or {})
		for rarity, n in day.Random do
			for i = 1, n do
				local die = if lent and i == 1 then lent else Shop.RandomDie(rarity)
				bundle.Dice[die] = (bundle.Dice[die] or 0) + 1
			end
		end
	end
	local ok, code = Rewards.Apply(profile, bundle)
	if not ok then
		return false, code
	end
	if lent then
		profile.Lent = ""
	end
	login.Streak, login.LastDay, login.LastAt = streak, Quests.Day(now), math.floor(now) -- LastDay: servers of an older version still read it
	return true, nil, if day.Random then bundle else nil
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
		return Unlocks.See(profile)
	elseif kind == "Pass" then
		return Pass.Claim(profile, isAdmin)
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
	end
	return false, "UnknownQuest"
end

-- Lobby display for the Meta push. Arrays only, read-only:
--   Login = {Streak, ClaimedToday, NextClaimAt, Every, NextDay?}: Streak counts the days of
--     the current cycle already claimed, NextDay the calendar day a claim now pays
--   Milestones, RankRewards = {{Id, Claimed, Claimable}}
--   LevelSeen = the level last celebrated (Rules/Unlocks): the client marks it as its show starts;
--   Locked = { [unlock id] = true } of what progress has not opened yet
--   Pass = the Odyssey Pass (Rules/Pass.View)
--   Codes = the Codes menu's tickets (Rules/Redeem.View: public codes only)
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

	return {
		Login = {
			Streak = streak,
			ClaimedToday = not open,
			NextClaimAt = opensAt,
			Every = Daily.Every, -- each later day opens this long after the claim before it
			NextDay = if open then streak + 1 else nil,
			Lent = if (profile.Lent or "") ~= "" then profile.Lent else nil, -- the next die of its rarity is this one
		},
		Milestones = milestones,
		MilestonesFrost = frostMilestones,
		RankRewards = rankRewards,
		LevelSeen = profile.LevelSeen,
		Locked = Unlocks.Locked(profile),
		Codes = Redeem.View(profile, now),
		Pass = Pass.View(profile),
	}
end

return Claims
