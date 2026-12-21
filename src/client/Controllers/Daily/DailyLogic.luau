--!strict
-- Daily Rewards menu logic: pure, no Instances. Display only; the server decides the streak, the day and the reward.
-- login = Meta.Login {Streak, ClaimedToday, NextClaimAt, NextDay?}; days = Catalog.Daily.Days {{Day, Rewards}}.

local QuestLogic = require(script.Parent.Parent.QuestLog.QuestLogic)

local DailyLogic = {}

DailyLogic.DAYS = 7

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

function DailyLogic.progressText(streak: number): string
	return clampStreak(streak) .. " / " .. DailyLogic.DAYS .. " DAYS"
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

-- The line under the cards: "Streak day 3 of 7  |  Tomorrow: 1k Gold, 20 Gems" once today is claimed, "Day 4 of 7 today" while a day is
-- open, nil before Meta. Tomorrow wraps to Day 1 after Day 7 (the server's streak % 7). Display only.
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
	local head = `Streak day {streak} of {DailyLogic.DAYS}`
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

-- Unix time the "Next claim in:" timer counts to, or nil (no timer while a day is claimable or before Meta).
function DailyLogic.timerTarget(login: { NextDay: number?, NextClaimAt: number? }?): number?
	if login == nil or login.NextDay ~= nil or type(login.NextClaimAt) ~= "number" then
		return nil
	end
	return login.NextClaimAt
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

-- Bigger amounts draw a bigger coin.
function DailyLogic.coinTier(amount: number): number
	if amount < 1000 then
		return 1
	elseif amount < 1500 then
		return 2
	end
	return 3
end

function DailyLogic.timerText(secondsLeft: number): string
	return QuestLogic.resetText(math.max(0, secondsLeft))
end

return DailyLogic
