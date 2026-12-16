-- Roll pools (docs/_archive/MVP.md "Roll"; *tune*). Server-only: clients see the Catalog projection, never this module.
-- Odds are basis points per rarity for one roll (they sum to 10000); the dice of a rarity are every Config/Dice entry
-- of that rarity, drawn uniformly. Pity: a roll after Pity.Max - 1 in a row without a Pity.Rarity die is one of them
-- (the counter resets on any). Featured lists grantable ids only.
local Balance = require(script.Parent.Balance)
local Dice = require(script.Parent.Dice)

-- Boss-drop Mythics (Balance.BossDice) come only from bosses: never in a pool, never featured.
local bossOnly = {}
for _, id in Balance.BossDice do
	bossOnly[id] = true
end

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
	for id in Dice.Types do
		if not bossOnly[id] then
			table.insert(ids, id)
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
		Prices = { { Count = 1, Gems = 100 }, { Count = 10, Gems = 1000 } }, -- ROLL MAX is the Count 1 price x its count
		Odds = { -- draw order; Rules/Roll walks it against one roll of 1..10000
			{ Rarity = "Common", Bp = 5889 },
			{ Rarity = "Rare", Bp = 3000 },
			{ Rarity = "Epic", Bp = 1000 },
			{ Rarity = "Legendary", Bp = 100 },
			{ Rarity = "Mythic", Bp = 10 },
			{ Rarity = "Secret", Bp = 1 },
		},
		Pity = { Rarity = "Mythic", Max = 1500 },
		Featured = { "L07", "M04", "L01" }, -- Sealcube, Twin Void, Carapax (docs/DICE_ROSTER_V3.md D9)
	}),
})

Roll.MaxCount = 50 -- most rolls one ROLL MAX buys
Roll.VipDiscountPct = 10 -- VIP game pass perk: percent off every roll price
-- Roll Potion: these rarities' odds are multiplied while it lasts; Common gives up the added weight.
Roll.LuckMul = 1.5
Roll.LuckRarities = table.freeze({ Legendary = true, Mythic = true, Secret = true })

-- The Featured dice rotate: every FeaturedPeriod seconds a new banner of two Legendary dice and, in the middle, one Mythic,
-- picked by a shuffle seeded with the slot number, so every server shows the same ones. Display only: odds never change.
Roll.FeaturedPeriod = 1800
Roll.FeaturedCount = 3
function Roll.FeaturedSlot(now: number): number
	return math.floor(now / Roll.FeaturedPeriod)
end
function Roll.FeaturedAt(from, now: number): { string }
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
