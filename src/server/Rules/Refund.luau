-- Revamp refund (docs/REVAMP_REFUND.md): the expected Gems and Gold it takes to win back what a profile owns, paid once.
-- Pure, no yields. Prices and odds come from Config/Roll and the level costs from Config/Progression: nothing is copied here.
--   Copies of rarity r the profile ever got = (1 unlock copy, free for a starter die) + spare Copies + copies spent on levels.
--   Gems of r  = Copies x ExpectedRolls(r) x the pool's one-roll price; Gold = the Gold its level-ups cost, exactly.
-- The player takes the record with the claim popup (client Refund menu, ClaimRefund remote -> Refund.Claim); the record is decided on join.
-- Profile.Refund = { Claimed, Gems, Coins, Version, Breakdown = { [rarity] = { Copies, Gems, Coins } }, Crystals?, CrystalsClaimed? }:
-- absent = not decided yet. Trait Crystals (docs/REFUND_TRAIT_CRYSTALS.md) have their own once-flag: Crystals == nil = not decided, so a
-- profile whose gem refund was decided long ago still gets its crystals exactly once; Claimed and CrystalsClaimed are paid separately.
local Balance = require(script.Parent.Parent.Config.Balance)
local Dice = require(script.Parent.Parent.Config.Dice)
local LegacyDice = require(script.Parent.Parent.Config.LegacyDice)
local Progression = require(script.Parent.Parent.Config.Progression)
local RollConfig = require(script.Parent.Parent.Config.Roll)
local Rewards = require(script.Parent.Rewards)
local Roll = require(script.Parent.Roll)
local Validate = require(script.Parent.Validate)
local DieMastery = require(game:GetService("ReplicatedStorage").Shared.DieMastery)
local TraitDefs = require(game:GetService("ReplicatedStorage").Shared.TraitDefs)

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
		copies += Progression.DieLevel.RefundCopiesBy[rarity][l] or 0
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

-- Expected rerolls to land a trait of `rarity` or better again: 1 / p, p = the share of Traits.Pick's rarity weights at or above it
-- (geometric mean). Common = 0 (nothing worth paying for); there is no pity on rerolls. nil = unknown rarity.
function Refund.ExpectedRerolls(rarity: any): number?
	local at = table.find(TraitDefs.Rarities, rarity)
	if at == nil or at == 1 then
		return if at == 1 then 0 else nil
	end
	local total, hit = 0, 0
	for i, r in TraitDefs.Rarities do
		total += TraitDefs.Weights[r]
		if i >= at then
			hit += TraitDefs.Weights[r]
		end
	end
	return total / hit
end

-- { Crystals, Capped, Breakdown = { [rarity] = { Count, Crystals } } }: per trait on an owned die (the active Trait and the StoredTrait
-- slot, unknown ids and corrupt entries skipped) ceil(ExpectedRerolls x TraitDefs.Cost) Crystals. Each trait is capped by itself at the
-- Secret figure (the dearest tier, so the cap only guards a bad table) and the profile at cfg.MaxCrystals. Spent crystals are not counted.
function Refund.TraitCrystals(profile: any, cfg: any?)
	cfg = cfg or Balance.RevampRefund
	local out = { Crystals = 0, Capped = false, Breakdown = {} }
	local owned = if type(profile) == "table" then profile.Dice else nil
	if type(owned) ~= "table" then
		return out
	end
	local top = math.ceil(Refund.ExpectedRerolls(TraitDefs.Rarities[#TraitDefs.Rarities]) * TraitDefs.Cost)
	local sum = 0
	for id, entry in owned do
		if type(id) == "string" and Dice.Types[id] ~= nil and type(entry) == "table" then
			for _, key in { "Trait", "StoredTrait" } do
				local trait = if type(entry[key]) == "string" then TraitDefs.ById[entry[key]] else nil
				local rerolls = if trait then Refund.ExpectedRerolls(trait.Rarity) else 0
				if rerolls and rerolls > 0 then
					local each = math.min(math.ceil(rerolls * TraitDefs.Cost), top)
					local row = out.Breakdown[trait.Rarity] or { Count = 0, Crystals = 0 }
					row.Count += 1
					row.Crystals += each
					out.Breakdown[trait.Rarity] = row
					sum += each
				end
			end
		end
	end
	out.Crystals = cap(sum, cfg.MaxCrystals or Balance.RevampRefund.MaxCrystals)
	out.Capped = out.Crystals < sum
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
		Crystals = if type(record) == "table" then record.Crystals else nil, -- the crystal decision is independent of the gem one
		CrystalsClaimed = if type(record) == "table" then record.CrystalsClaimed else nil,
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
	local gemsOwed, crystalsOwed = record.Claimed == false, record.CrystalsClaimed == false
	if not gemsOwed and not crystalsOwed then
		return false, "AlreadyClaimed"
	end
	local bundle = {}
	local gems = if gemsOwed and Validate.IsInt(record.Gems, 0, cfg.MaxGems) then record.Gems else 0
	local coins = if gemsOwed and Validate.IsInt(record.Coins, 0, cfg.MaxCoins) then record.Coins else 0
	local crystals = if crystalsOwed and Validate.IsInt(record.Crystals, 0, cfg.MaxCrystals or Balance.RevampRefund.MaxCrystals) then record.Crystals else 0
	if gems > 0 then
		bundle.Gems = gems
	end
	if coins > 0 then
		bundle.Gold = coins
	end
	if crystals > 0 then
		bundle.TraitCrystals = crystals
	end
	if next(bundle) and not Rewards.Apply(profile, bundle) then
		return false, "Overflow"
	end
	if gemsOwed then
		record.Claimed = true
	end
	if crystalsOwed then
		record.CrystalsClaimed = true
	end
	return true, bundle
end

-- What the claim popup shows: { Gems, Coins, Crystals, Breakdown = { [rarity] = { Copies, Gems, Coins } } } while a record is unclaimed, else nil.
function Refund.Pending(profile: any)
	local record = if type(profile) == "table" then profile.Refund else nil
	if type(record) ~= "table" then
		return nil
	end
	local gems, crystals = record.Claimed == false, record.CrystalsClaimed == false
	if not gems and not crystals then
		return nil
	end
	return {
		Gems = if gems then record.Gems else 0,
		Coins = if gems then record.Coins else 0,
		Crystals = if crystals then record.Crystals else 0,
		Breakdown = if gems then record.Breakdown else {},
	}
end

-- The join hook. Returns whether the profile changed (and must be saved). Flag off, or the profile already decided (a new
-- profile, or one refunded before): nothing at all. Otherwise it records the amounts from the OLD inventory, resets the dice when
-- asked, and leaves the record pending: the player takes it with the claim popup (Refund.Claim), so nothing is paid on join.
function Refund.OnJoin(profile: any, version: number, cfg: any?): boolean
	cfg = cfg or Balance.RevampRefund
	if cfg.Enabled ~= true or type(profile) ~= "table" or type(profile.Dice) ~= "table" then
		return false
	end
	local record = profile.Refund
	if record ~= nil and type(record) ~= "table" then
		return false
	end
	if record ~= nil and record.Overhaul == true then
		if record.Crystals ~= nil then
			return false -- both decided already
		end
		local crystals = Refund.TraitCrystals(profile, cfg).Crystals -- a gem refund decided earlier: only the crystals are new
		record.Crystals, record.CrystalsClaimed = crystals, crystals == 0
		return true
	end
	local result = Refund.Compute(profile, cfg)
	local crystals = Refund.TraitCrystals(profile, cfg).Crystals -- read before the reset below wipes the traits
	local gems, coins, breakdown = result.Gems, result.Coins, result.Breakdown
	-- A record from before the overhaul: its unclaimed amounts stay owed, and the dice owned now are refunded on top.
	if record ~= nil then
		if record.Claimed == false then
			gems, coins = math.min(gems + record.Gems, cfg.MaxGems), math.min(coins + record.Coins, cfg.MaxCoins)
			for rarity, row in record.Breakdown do
				local have = breakdown[rarity] or { Copies = 0, Gems = 0, Coins = 0 }
				breakdown[rarity] =
					{ Copies = have.Copies + row.Copies, Gems = have.Gems + row.Gems, Coins = have.Coins + row.Coins }
			end
		end
		if record.CrystalsClaimed == false then
			crystals = math.min(crystals + record.Crystals, cfg.MaxCrystals or Balance.RevampRefund.MaxCrystals)
		end
	end
	profile.Refund = {
		Claimed = gems == 0 and coins == 0, -- nothing owed: no popup
		Gems = gems,
		Coins = coins,
		Version = version,
		Breakdown = breakdown,
		Crystals = crystals,
		CrystalsClaimed = crystals == 0,
		Overhaul = true,
	}
	if cfg.ResetInventory == true then
		resetDice(profile)
	end
	return true
end

return Refund
