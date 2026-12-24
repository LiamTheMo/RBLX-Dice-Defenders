--!strict
-- Daily Rewards menu logic: pure, no Instances. Display only; the server decides the streak, the day and the reward.
-- login = Meta.Login {Streak, ClaimedToday, NextClaimAt, NextDay?}; days = Catalog.Daily.Days {{Day, Rewards}}.

local QuestLogic = require(script.Parent.Parent.QuestLog.QuestLogic)

local DailyLogic = {}

DailyLogic.DAYS = 28
DailyLogic.WEEK = 7 -- every 7th day is a milestone

-- Catalog reward Kind -> the view's reward kind (its icon). Unlisted kinds (Cosmetic) are not drawn.
DailyLogic.KIND = {
	Gold = "Coins",
	Gems = "Gems",
	TraitCrystals = "TraitCrystals",
	Item = "Potion", -- shards, Gold Pouch
	RollPotion = "RollPotion", -- Amount = seconds of potion time
	TabletPotion = "TabletPotion",
	Xp = "Potion",
	Die = "Die",
	RandomDie = "RandomDie", -- Id = the rarity of the die drawn at claim time
}

local function clampStreak(streak: number): number
	return math.clamp(math.floor(streak), 0, DailyLogic.DAYS)
end

function DailyLogic.cardState(day: number, login: { Streak: number, NextDay: number? }?): string
	if login == nil then
		return "Upcoming"
	elseif day <= clampStreak(login.Streak) then
		return "Claimed"
	elseif day == login.NextDay then
		return "Today"
	end
	return "Upcoming"
end

-- The day the menu centres on: the open one, or the one claimed today.
function DailyLogic.focusDay(login: { Streak: number, NextDay: number? }?): number
	return if login == nil then 1 else login.NextDay or math.max(1, clampStreak(login.Streak))
end

-- The rarest random die of a day (its headline on the milestone row), or its first reward.
local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Secret = 6 }
function DailyLogic.headline(day: { Rewards: { any } }): any
	local best = nil
	for _, r in day.Rewards do
		if r.Kind == "RandomDie" and (best == nil or (RANK[r.Id] or 0) > (RANK[best.Id] or 0)) then
			best = r
		end
	end
	return best or day.Rewards[1]
end

-- "+1,000"; dice are counted with a multiplication sign: "×1".
function DailyLogic.amountText(reward: { Kind: string, Amount: number }): string
	if reward.Kind == "RollPotion" or reward.Kind == "TabletPotion" then
		return math.floor(reward.Amount / 60) .. " min"
	end
	if reward.Kind == "Die" or reward.Kind == "RandomDie" then
		return "\u{00D7}" .. QuestLogic.short(reward.Amount)
	end
	return QuestLogic.short(reward.Amount)
end

-- Catalog days -> view days: {Day, Rewards = {{Kind (view), Id?, Amount}}}.
function DailyLogic.days(days: { any }): { any }
	local out = {}
	for _, d in days do
		local rewards = {}
		for _, line in d.Rewards or {} do
			local kind = DailyLogic.KIND[line.Kind]
			if kind then
				table.insert(rewards, { Kind = kind, Id = line.Id, Amount = line.Amount })
			end
		end
		table.insert(out, { Day = d.Day, Rewards = rewards })
	end
	return out
end

local NAME = {
	Coins = "Gold",
	Gems = "Gems",
	TraitCrystals = "Trait Crystals",
	RollPotion = "Roll Potion",
	TabletPotion = "Shard Potion",
	Potion = "Items",
	Die = "Dice",
	RandomDie = "Dice",
}

-- The line under the cards: "Day 3 of 28 claimed  |  Tomorrow: 1k Gold, 20 Gems" once today is claimed, "Day 4 of 28 today" while a day is
-- open, nil before Meta. Tomorrow wraps to Day 1 after the last day. Display only.
function DailyLogic.noteText(days: { any }, login: { Streak: number, NextDay: number? }?): string?
	if login == nil then
		return nil
	elseif login.NextDay ~= nil then
		return `Day {login.NextDay} of {DailyLogic.DAYS} today`
	end
	local streak = clampStreak(login.Streak)
	local nextDay = streak % DailyLogic.DAYS + 1
	local parts = {}
	for _, d in days do
		if d.Day == nextDay then
			for _, r in d.Rewards do
				local amount = DailyLogic.amountText(r)
				table.insert(parts, `{amount} {NAME[r.Kind] or r.Kind}`)
			end
		end
	end
	local head = `Day {streak} of {DailyLogic.DAYS} claimed`
	return if #parts > 0 then `{head}  |  Tomorrow: {table.concat(parts, ", ")}` else head
end

-- "Soon" = no Meta yet (the loading card); "Ready" only while the server offers a day.
function DailyLogic.claimState(login: { NextDay: number? }?): string
	if login == nil then
		return "Soon"
	elseif login.NextDay ~= nil then
		return "Ready"
	end
	return "Claimed"
end

-- Seconds until each unclaimed day opens (now = server time): the next day opens at NextClaimAt, each later one a day after.
-- Days that are open now or already claimed are absent. While a day is open NextClaimAt is the start of today, so the next
-- reset is the following midnight.
function DailyLogic.times(
	login: { Streak: number, NextDay: number?, NextClaimAt: number? }?,
	now: number
): { [number]: number }
	local out = {}
	if login == nil or type(login.NextClaimAt) ~= "number" then
		return out
	end
	local first = clampStreak(login.Streak) + 1
	local base = if login.NextDay ~= nil then math.floor(now / 86400) * 86400 else login.NextClaimAt
	for day = first, DailyLogic.DAYS do
		local left = base + (day - first) * 86400 - now
		if left > 0 then
			out[day] = left
		end
	end
	return out
end

function DailyLogic.timerText(secondsLeft: number): string
	return QuestLogic.resetText(math.max(0, secondsLeft))
end

return DailyLogic
