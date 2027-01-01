--!strict
-- Daily Rewards menu logic: pure, no Instances. Display only; the server decides the streak, the day and the reward.
-- login = Meta.Login {Streak, ClaimedToday, NextClaimAt, NextDay?}; days = Catalog.Daily.Days {{Day, Rewards}}.

local QuestLogic = require(script.Parent.Parent.QuestLog.QuestLogic)

local DailyLogic = {}

DailyLogic.DAYS = 7

local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))

-- Catalog reward line -> reward cell (Controllers/RewardCell). Unlisted kinds (Cosmetic) are not drawn.
local CHIP = {
	Gold = { Kind = "Coin" },
	Gems = { Kind = "Gem" },
	TraitCrystals = { Kind = "TraitCrystal" },
	RaidTokens = { Kind = "RaidToken" },
	Lapis = { Kind = "Lapis" },
	Item = { Kind = "Item" },
	RollPotion = { Kind = "Item", Id = "PotionRoll", Label = "Potion", Rarity = "Rare" }, -- Amount = seconds of potion time
	Xp = { Kind = "Xp" },
	Die = { Kind = "Die" },
	ShinyDie = { Kind = "ShinyDie" }, -- the Shiny look of a die
	RandomDie = { Kind = "RandomDie" }, -- Id = the rarity of the die drawn at claim time
}

function DailyLogic.chip(line: { Kind: string, Id: string?, Amount: number, Die: string? }): any
	local look = CHIP[if line.Die then "Die" else line.Kind]
	return look
		and {
			Kind = look.Kind,
			Id = look.Id or line.Die or line.Id,
			Label = look.Label,
			Rarity = look.Rarity or (if string.match(line.Id or "", "^Potion") then "Rare" else nil),
			Plain = true,
			Text = DailyLogic.amountText(line),
		}
end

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

-- The day whose card shows CLAIM or the time left: the open one, else the next to open (DAYS + 1 once the week is claimed).
function DailyLogic.focusDay(login: { Streak: number, NextDay: number? }?): number
	return if login == nil then 1 else login.NextDay or clampStreak(login.Streak) + 1
end

-- The calendar as this player gets it: the next random die of the borrowed die's rarity is that very die (login.Lent, Rules/Claims).
function DailyLogic.days(catalog: any, login: any): { any }?
	local days = catalog and catalog.Daily and catalog.Daily.Days
	local lent = login and login.Lent and Display.Dice[login.Lent]
	if type(days) ~= "table" or not lent then
		return days
	end
	local out, found = table.clone(days), false
	for n = clampStreak(login.Streak) + 1, #out do
		for i, line in out[n].Rewards do
			if not found and line.Kind == "RandomDie" and line.Id == lent.Rarity then
				found = true
				local rewards = table.clone(out[n].Rewards)
				rewards[i] = { Kind = line.Kind, Id = line.Id, Amount = line.Amount, Die = login.Lent }
				out[n] = { Day = out[n].Day, Rewards = rewards }
			end
		end
	end
	return out
end

-- A day's best reward (the one its tile shows) and the others in their order: a die by its rarity, then a shard, a potion, Gems.
local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Exclusive = 6, Secret = 7 }
local WORTH = { RandomDie = 100, Die = 90, Item = 80, RollPotion = 70, Gems = 50 }
function DailyLogic.headline(day: { Rewards: { any } }): (any, { any })
	local best, score = day.Rewards[1], -1
	for _, r in day.Rewards do
		local s = (WORTH[r.Kind] or 0) + (if r.Kind == "RandomDie" then RANK[r.Id] or 0 else 0)
		if s > score then
			best, score = r, s
		end
	end
	local rest = {}
	for _, r in day.Rewards do
		if r ~= best and CHIP[r.Kind] then
			table.insert(rest, r)
		end
	end
	return best, rest
end

-- The results window's line while the day after the open (or last claimed) one pays a Legendary die or better, else nil.
function DailyLogic.tomorrowText(catalog: any, meta: any): string?
	local login = meta and meta.Login
	local days = DailyLogic.days(catalog, login)
	if type(days) ~= "table" or type(login) ~= "table" then
		return nil
	end
	local day = days[(login.NextDay or clampStreak(login.Streak)) % DailyLogic.DAYS + 1]
	local best = day and DailyLogic.headline(day)
	if best and best.Die then
		return `Come back tomorrow and {Display.Dice[best.Die].Name} is yours to keep!`
	elseif best and best.Kind == "RandomDie" and (RANK[best.Id] or 0) >= RANK.Legendary then
		return `Come back tomorrow for a FREE {best.Id} Die!`
	end
	return nil
end

-- The open day can be claimed from the results window: it is ready and draws no die (a drawn die has its own cutscene in the lobby).
function DailyLogic.claimHere(catalog: any, meta: any): boolean
	local days, login = catalog and catalog.Daily and catalog.Daily.Days, meta and meta.Login
	local day = if type(days) == "table" and type(login) == "table" and login.NextDay then days[login.NextDay] else nil
	return day ~= nil and DailyLogic.headline(day).Kind ~= "RandomDie"
end

-- "1k"; dice and shards are counted with a multiplication sign: "×1".
function DailyLogic.amountText(reward: { Kind: string, Amount: number }): string
	if reward.Kind == "RollPotion" then
		return math.floor(reward.Amount / 60) .. " min"
	end
	if reward.Kind == "Die" or reward.Kind == "RandomDie" or reward.Kind == "Item" then
		return "\u{00D7}" .. QuestLogic.short(reward.Amount)
	end
	return QuestLogic.short(reward.Amount)
end

-- A reward in words: "Legendary Die", "2 Mythic Dice", "5 Rare Shards", "30 min Roll Potion", "1.6k Gems".
local NAME = {
	TraitCrystals = "Trait Crystals",
	RollPotion = "Roll Potion",
	Xp = "XP",
}
function DailyLogic.lineText(line: { Kind: string, Id: string?, Amount: number, Die: string? }): string
	local many = line.Amount ~= 1
	local count = if many then QuestLogic.short(line.Amount) .. " " else ""
	if line.Die then
		return Display.Dice[line.Die].Name
	elseif line.Kind == "RandomDie" then
		return `{count}{line.Id} {if many then "Dice" else "Die"}`
	end
	local shard = line.Kind == "Item" and string.match(line.Id or "", "^Tablet(.+)")
	if shard then
		return `{count}{shard} {if many then "Shards" else "Shard"}`
	end
	return `{DailyLogic.amountText(line)} {NAME[line.Kind] or line.Kind}`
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

-- Seconds until each unclaimed day opens (now = server time): the next day opens at NextClaimAt, each later one login.Every after
-- the claim before it (counted from now while a day is open). Days that are open now or already claimed are absent; with the whole week
-- claimed, DAYS + 1 is the next week's Day 1.
function DailyLogic.times(
	login: { Streak: number, NextDay: number?, NextClaimAt: number?, Every: number? }?,
	now: number
): { [number]: number }
	local out = {}
	if login == nil or type(login.NextClaimAt) ~= "number" then
		return out
	end
	local first = clampStreak(login.Streak) + 1
	local base = if login.NextDay ~= nil then now else login.NextClaimAt
	local every = login.Every or 86400
	for day = first, math.max(first, DailyLogic.DAYS) do
		local left = base + (day - first) * every - now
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
