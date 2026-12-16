-- Revamp refund (docs/REVAMP_REFUND.md): the expected Gems and Gold it takes to win back what a profile owns, paid once.
-- Pure, no yields. Prices and odds come from Config/Roll and the level costs from Config/Progression: nothing is copied here.
--   Copies of rarity r the profile ever got = (1 unlock copy, free for a starter die) + spare Copies + copies spent on levels.
--   Gems of r  = Copies x ExpectedRolls(r) x the pool's one-roll price; Gold = the Gold its level-ups cost, exactly.
-- The player takes the record with the claim popup (client Refund menu, ClaimRefund remote -> Refund.Claim); the record is decided on join.
-- Profile.Refund = { Claimed, Gems, Coins, Version, Breakdown = { [rarity] = { Copies, Gems, Coins } } }: absent = not decided yet.
local Balance = require(script.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Config.Dice)
local LegacyDice = require(script.Parent.Parent.Config.LegacyDice)
local Progression = require(script.Parent.Parent.Config.Progression)
local RollConfig = require(script.Parent.Parent.Config.Roll)
local Rewards = require(script.Parent.Rewards)
local Roll = require(script.Parent.Roll)
local Validate = require(script.Parent.Validate)
local DieMastery = require(game:GetService("ReplicatedStorage").Shared.DieMastery)

local Refund = {}

local STARTERS = {}
for _, id in Dice.Deck do
	STARTERS[id] = true
end

-- Expected rolls for ONE die of `rarity`: 1 / p, or for the pool's pity rarity the pity-capped mean (1 - (1 - p)^Max) / p
-- (roll n of a cycle happens iff the n - 1 before it missed, and roll Max is forced). nil = the pool never rolls that rarity.
function Refund.ExpectedRolls(pool, rarity: string): number?
	local bp = 0
	for _, odds in pool.Odds do
		if odds.Rarity == rarity then
			bp = odds.Bp
		end
	end
	if bp <= 0 then
		return nil
	end
	local p = bp / Roll.TOTAL_BP
	if pool.Pity.Rarity == rarity then
		return (1 - (1 - p) ^ pool.Pity.Max) / p
	end
	return 1 / p
end

local function cap(n: number, max: number): number
	if n ~= n or n <= 0 then
		return 0
	end
	return math.min(math.ceil(n), max)
end

-- Copies of the die ever obtained and the Gold its levels cost; entry = a stored { Level, Copies } (bad parts count as 0 / 1).
local function dieTotals(id: string, entry: any, rarity: string): (number, number)
	local level = if Validate.IsInt(entry.Level, 1, Progression.DieLevel.Max)
		then Progression.Clamp(rarity, entry.Level)
		else 1
	local copies = if STARTERS[id] then 0 else 1
	if Validate.IsInt(entry.Copies, 0, Validate.MAX_INT) then
		copies += entry.Copies
	end
	local gold = 0
	for l = 1, level - 1 do
		copies += Progression.CopiesFor(rarity, l) or 0
		gold += Progression.GoldCost(rarity, l) or 0
	end
	if Validate.IsInt(entry.Mas, 1, DieMastery.Max(rarity)) then
		copies += DieMastery.Spent(rarity, entry.Mas) -- copies spent on masteries (Rules/Mastery) are refunded like level-up copies
	end
	return copies, gold
end

-- { Gems, Coins, Capped, Breakdown } for a profile's Dice (any shape: unknown ids and corrupt entries are skipped).
-- `legacy` = true reads the ids as the retired v21 roster (Config/LegacyDice), for the v21 -> v22 migration.
function Refund.Compute(profile: any, cfg: any?, legacy: boolean?)
	cfg = cfg or Balance.RevampRefund
	local pool = RollConfig.ById[cfg.Pool]
	local price = if pool then Roll.Price(pool, 1, 0) else nil
	local out = { Gems = 0, Coins = 0, Capped = false, Breakdown = {} }
	local owned = if type(profile) == "table" then profile.Dice else nil
	if price == nil or type(owned) ~= "table" then
		return out
	end
	local perRarity = {}
	for id, entry in owned do
		local rarity = if type(id) ~= "string"
			then nil
			elseif legacy then LegacyDice.Rarity[id]
			else (Dice.Types[id] or {}).rarity
		if rarity ~= nil and type(entry) == "table" then
			local copies, gold = dieTotals(id, entry, rarity)
			local row = perRarity[rarity] or { Copies = 0, Gems = 0, Coins = 0 }
			row.Copies += copies
			row.Coins += gold
			perRarity[rarity] = row
		end
	end
	local gems, coins = 0, 0
	for rarity, row in perRarity do
		local rolls = Refund.ExpectedRolls(pool, rarity)
		if rolls == nil and rarity == "Mythic" then -- boss-only dice: priced like a rolled Mythic
			rolls = Refund.ExpectedRolls(pool, pool.Pity.Rarity)
		end
		row.Gems = if rolls then math.ceil(row.Copies * rolls * price) else 0
		if row.Copies > 0 or row.Coins > 0 then
			out.Breakdown[rarity] = row
		end
		gems += row.Gems
		coins += row.Coins
	end
	out.Gems, out.Coins = cap(gems, cfg.MaxGems), cap(coins, cfg.MaxCoins)
	out.Capped = out.Gems < gems or out.Coins < coins
	return out
end

-- v21 -> v22: the retired dice (`retired` = { [oldId] = stored entry }) are paid back into profile-shaped `record` (a cleaned
-- Refund record or nil) and the new record is returned: a pending one grows, a claimed or absent one becomes a new pending one.
-- Nothing to pay (no entries, or no copies and no Gold) returns `record` unchanged.
function Refund.AddRetired(record: any, retired: any, cfg: any?): any
	cfg = cfg or Balance.RevampRefund
	local result = Refund.Compute({ Dice = retired }, cfg, true)
	if result.Gems == 0 and result.Coins == 0 then
		return record
	end
	local pending = type(record) == "table" and record.Claimed == false
	local gems = result.Gems + (if pending then record.Gems else 0)
	local coins = result.Coins + (if pending then record.Coins else 0)
	local breakdown = {}
	for rarity, row in (if pending then record.Breakdown else {}) do
		breakdown[rarity] = table.clone(row)
	end
	for rarity, row in result.Breakdown do
		local have = breakdown[rarity] or { Copies = 0, Gems = 0, Coins = 0 }
		breakdown[rarity] =
			{ Copies = have.Copies + row.Copies, Gems = have.Gems + row.Gems, Coins = have.Coins + row.Coins }
	end
	return {
		Claimed = false,
		Gems = math.min(gems, cfg.MaxGems),
		Coins = math.min(coins, cfg.MaxCoins),
		Version = 22,
		Breakdown = breakdown,
	}
end

-- Resets the dice to the starter set (the only thing the refund takes): no traits, no levels, no spare copies.
local function resetDice(profile: any)
	local dice = {}
	for _, id in Dice.Deck do
		dice[id] = { Level = 1, Copies = 0 }
	end
	profile.Dice, profile.Deck, profile.Teams = dice, table.clone(Dice.Deck), {}
end

-- The popup's claim (the ClaimRefund remote): pays a pending record once. The grant and Claimed = true land in the same synchronous
-- step, so one save holds both. Returns (true, bundle) or (false, code): NoRefund (no record), AlreadyClaimed (idempotent: a repeat
-- pays nothing), Overflow (a balance would pass the cap: the record stays pending and can be retried).
function Refund.Claim(profile: any, cfg: any?): (boolean, any)
	cfg = cfg or Balance.RevampRefund
	local record = if type(profile) == "table" then profile.Refund else nil
	if type(record) ~= "table" then
		return false, "NoRefund"
	end
	if record.Claimed == true then
		return false, "AlreadyClaimed"
	end
	local bundle = {}
	local gems = if Validate.IsInt(record.Gems, 0, cfg.MaxGems) then record.Gems else 0
	local coins = if Validate.IsInt(record.Coins, 0, cfg.MaxCoins) then record.Coins else 0
	if gems > 0 then
		bundle.Gems = gems
	end
	if coins > 0 then
		bundle.Gold = coins
	end
	if next(bundle) and not Rewards.Apply(profile, bundle) then
		return false, "Overflow"
	end
	record.Claimed = true
	return true, bundle
end

-- What the claim popup shows: { Gems, Coins, Breakdown = { [rarity] = { Copies, Gems, Coins } } } while a record is unclaimed, else nil.
function Refund.Pending(profile: any)
	local record = if type(profile) == "table" then profile.Refund else nil
	if type(record) ~= "table" or record.Claimed ~= false then
		return nil
	end
	return { Gems = record.Gems, Coins = record.Coins, Breakdown = record.Breakdown }
end

-- The join hook. Returns whether the profile changed (and must be saved). Flag off, or the profile already decided (a new
-- profile, or one refunded before): nothing at all. Otherwise it records the amounts from the OLD inventory, resets the dice when
-- asked, and leaves the record pending: the player takes it with the claim popup (Refund.Claim), so nothing is paid on join.
function Refund.OnJoin(profile: any, version: number, cfg: any?): boolean
	cfg = cfg or Balance.RevampRefund
	if cfg.Enabled ~= true or type(profile) ~= "table" or type(profile.Dice) ~= "table" or profile.Refund ~= nil then
		return false
	end
	local result = Refund.Compute(profile, cfg)
	profile.Refund = {
		Claimed = result.Gems == 0 and result.Coins == 0, -- nothing owed: no popup
		Gems = result.Gems,
		Coins = result.Coins,
		Version = version,
		Breakdown = result.Breakdown,
	}
	if cfg.ResetInventory == true then
		resetDice(profile)
	end
	return true
end

return Refund
