-- Roll pools (docs/GDD.md; *tune*). Server-only: clients see the Catalog projection, never this module.
-- Odds are basis points per rarity for one roll (they sum to 10000); the dice of a rarity are every Config/Dice entry
-- of that rarity: the featured ones share FeaturedShare of it, the others split the rest evenly (Roll.Split). Pity: a roll after Pity.Max - 1 in a row without a Pity.Rarity die is one of them
-- (the counter resets on any). Pity.Secret is a second counter of its own for the Secrets (Standard: 15000, the owner's number).
-- Featured lists grantable ids only.
local Balance = require(script.Parent.Balance)
local Dice = require(script.Parent.Dice)

-- Boss, raid and event dice (Balance.DropOnly) are never in the normal pool; a pool with Only holds exactly those dice.
local Roll = {}

local function freeze(t)
	for _, v in t do
		if type(v) == "table" and not table.isfrozen(v) then
			freeze(v)
		end
	end
	return table.freeze(t)
end

-- Adds Dice = {{Id, Rarity}} (sorted by Id) and ByRarity = {[rarity] = {ids}} for every rarity with weight.
local function pool(def)
	local byRarity, dice, ids = {}, {}, {}
	for _, odds in def.Odds do
		if odds.Bp > 0 then
			byRarity[odds.Rarity] = {}
		end
	end
	if def.Only then -- a banner with its own dice
		ids = table.clone(def.Only)
	else
		for id in Dice.Types do
			if not Balance.DropOnly[id] then
				table.insert(ids, id)
			end
		end
	end
	table.sort(ids)
	for _, id in ids do
		local rarity = Dice.Types[id].rarity
		if byRarity[rarity] then
			table.insert(byRarity[rarity], id)
			table.insert(dice, { Id = id, Rarity = rarity })
		end
	end
	def.ByRarity, def.Dice = byRarity, dice
	local total = 0
	for _, odds in def.Odds do
		total += odds.Bp
		assert(odds.Bp == 0 or #byRarity[odds.Rarity] > 0, "Roll: weighted rarity has no dice")
	end
	assert(total == 10000, "Roll: odds must sum to 10000 basis points")
	return freeze(def)
end

Roll.Pools = freeze({
	pool({
		Id = "Standard",
		Name = "Standard",
		Currency = "Gems", -- the profile counter a roll costs, and the key of its price rows
		Prices = { { Count = 1, Gems = 100 }, { Count = 10, Gems = 1000 } }, -- ROLL MAX is the Count 1 price x its count
		Odds = { -- draw order; Rules/Roll walks it against one roll of 1..10000
			{ Rarity = "Common", Bp = 5889 },
			{ Rarity = "Rare", Bp = 3000 },
			{ Rarity = "Epic", Bp = 1000 },
			{ Rarity = "Legendary", Bp = 100 },
			{ Rarity = "Mythic", Bp = 10 },
			{ Rarity = "Secret", Bp = 1 },
		},
		Pity = { Rarity = "Mythic", Max = 1500, Secret = 15000 },
		Featured = { "L07", "M04", "L01" }, -- Sealcube, Twin Void, Carapax (docs/DICE_ROSTER_V3.md D9)
	}),
	-- Legends of Uruk (docs/EVENT_URUK.md). Lapis is earned in the event modes and sold in packs (Config/Shop). *tune*
	pool({
		Id = "Event",
		Name = "Legends of Uruk",
		Lock = "EventUruk", -- Shared/FeatureLocks
		Currency = "Lapis",
		Prices = { { Count = 1, Lapis = 20 }, { Count = 10, Lapis = 200 } },
		Odds = {
			{ Rarity = "Common", Bp = 4500 },
			{ Rarity = "Rare", Bp = 3200 },
			{ Rarity = "Epic", Bp = 1700 },
			{ Rarity = "Legendary", Bp = 500 },
			{ Rarity = "Mythic", Bp = 90 },
			{ Rarity = "Secret", Bp = 10 },
		},
		Pity = { Rarity = "Mythic", Max = 300, Secret = 1000 },
		Only = Balance.EventDice.Banner,
		Featured = { "M10", "S08", "M11" }, -- its own three, always: the one Secret in the middle
	}),
})

Roll.MaxCount = 50 -- most rolls one ROLL MAX buys
Roll.VipDiscountPct = 10 -- VIP game pass perk: percent off every roll price
-- Roll Potion: these rarities' odds are multiplied while it lasts; Common gives up the added weight.
Roll.LuckMul = 1.5
Roll.SuperLuckMul = 2 -- the Super Roll Potion; it runs instead of the normal one, never on top
Roll.LuckRarities = table.freeze({ Legendary = true, Mythic = true, Secret = true })

-- A rolled or dropped die that also brings a Shiny card (the look of the die, no stats; Shared/TradeRules), in 1/10000. *tune*
Roll.ShinyBp = 100

-- The Featured dice rotate: every FeaturedPeriod seconds a new banner of two Legendary dice and, in the middle, one Mythic,
-- picked by a shuffle seeded with the slot number, so every server shows the same ones. The rarities' odds never change with it.
Roll.FeaturedPeriod = 1800
Roll.FeaturedCount = 3
Roll.FeaturedShare = 0.5 -- of a rarity's rolls that give one of its featured dice. *tune*

-- The featured dice of a rarity's `list`, its others, and the share of its rolls that goes to the featured ones (never below an even split).
function Roll.Split(list: { string }, featured: { string }): ({ string }, { string }, number)
	local up, rest = {}, {}
	for _, id in list do
		table.insert(if table.find(featured, id) then up else rest, id)
	end
	local share = if #up == 0 then 0 elseif #rest == 0 then 1 else math.max(Roll.FeaturedShare, #up / #list)
	return up, rest, share
end

-- [die id] = its exact chance in one roll, in percent.
function Roll.Chances(pool, featured: { string }): { [string]: number }
	local out = {}
	for _, odds in pool.Odds do
		local up, rest, share = Roll.Split(pool.ByRarity[odds.Rarity] or {}, featured)
		for _, id in up do
			out[id] = odds.Bp / 100 * share / #up
		end
		for _, id in rest do
			out[id] = odds.Bp / 100 * (1 - share) / #rest
		end
	end
	return out
end

function Roll.FeaturedSlot(now: number): number
	return math.floor(now / Roll.FeaturedPeriod)
end
function Roll.FeaturedAt(from, now: number): { string }
	if from.Only then
		return table.clone(from.Featured)
	end
	local legendary, mythic = table.clone(from.ByRarity.Legendary or {}), table.clone(from.ByRarity.Mythic or {})
	if #legendary < 2 or #mythic < 1 then
		return table.clone(from.Featured)
	end
	local rng = Random.new(Roll.FeaturedSlot(now))
	for _, list in { legendary, mythic } do
		for i = #list, 2, -1 do
			local j = rng:NextInteger(1, i)
			list[i], list[j] = list[j], list[i]
		end
	end
	return { legendary[1], mythic[1], legendary[2] } -- the middle slot is always a Mythic
end

local byId = {}
for _, p in Roll.Pools do
	byId[p.Id] = p
end
Roll.ById = table.freeze(byId)

return table.freeze(Roll)
