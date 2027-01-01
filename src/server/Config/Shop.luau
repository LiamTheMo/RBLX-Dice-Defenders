-- Shop offers (docs/GDD.md; *tune*). Server-only: clients see the Catalog projection (ProductId included, it is no secret).
--   Id        1..16 ASCII bytes, never reused (keys Purchases). GemsNNN ids keep their original NNN though the packs were
--             rebalanced (2026-12-24: 49 R$ = 500 Gems; ids key the first-buy bonus, so they must not change).
--   Tab       "Featured" | "Gems" | "Gold" | "Shards" | "Boosts" | "Crystals" (the Shop section that lists it)
--   Currency  "Gold" | "Gems" (Remote Buy pays it) | "Robux" (only Marketplace receipts grant it; Price is display only)
--   Grant     Rules/Rewards bundle given on purchase
--   RandomDie optional rarity: the buyer also gets one random die of it (picked on the server at grant time)
--   FirstBonus  optional true: the first purchase of this offer grants its Gems twice (counted in Profile.Purchases)
--   DrRestore optional true: gives back the DR lost in the last Duel loss (Profile.Rating.LostDR), once
--   RestoreFallbackGems  required with DrRestore: Gems paid instead when no loss is left to restore at receipt time
--   DoubleRun optional true: grants the last Solo/Co-op run's Gold, Gems, Xp, Crystals and shards a second time (Profile.DoubleRun), once
--   DoubleFallbackGems   required with DoubleRun: Gems paid instead when no run is left to double at receipt time
--   RollPotion      optional seconds: paid as Roll Potion items, 1800 s each (Config/Inventory; Config/Roll.LuckMul odds boost)
--   SuperRollPotion optional seconds: paid as Super Roll Potion items, 1800 s each (Config/Roll.SuperLuckMul)
--   Retired   optional true: no longer sold (not in Listed); a late receipt of its product still pays out
--   Pass      optional "Premium" | "Skip": the Odyssey Pass (Rules/Pass), sold from its own menu (Tab "Pass")
--   Lock      optional feature lock (Shared/FeatureLocks): the client lists the offer only for players who may enter that feature
--   Limit     optional: purchases per account (Profile.Purchases)
--   ProductId developer product id of a Robux offer (created via Open Cloud). An offer without one is not available
--             (the client shows "Not available yet"). Never invent one.
local Dice = require(script.Parent.Dice)
local Rewards = require(script.Parent.Parent.Rules.Rewards)
local Validate = require(script.Parent.Parent.Rules.Validate)

local Shop = {}

Shop.MaxReceipts = 100 -- newest Marketplace PurchaseIds kept per profile (Profile.Receipts)
Shop.Tabs = table.freeze({ "Featured", "Gems", "Gold", "Tablets", "Boosts", "Crystals", "Lapis", "Pass", "Results" }) -- Results: sold from the match results, not listed in the Shop menu

local function offer(fields)
	table.freeze(fields.Grant)
	return table.freeze(fields)
end

local list = {
	offer({
		Id = "Starter",
		Tab = "Featured",
		Name = "Starter Pack",
		Currency = "Robux",
		Price = 99,
		Limit = 1,
		ProductId = 3738128753, -- created via Open Cloud 2026-12-01
		RandomDie = "Legendary", -- the odds popup lists every Legendary die (Catalog RandomPool)
		Grant = { Gems = 10000, Gold = 15000, TraitCrystals = 25, Items = table.freeze({ TabletLegendary = 3 }) },
		RollPotion = 1800, -- a 30 min Roll Potion (Legendary+ luck)
	}),
	-- The two raid bundles: the raid's Mythic die (the only way to get one without its drop) and a third of what its evolutions ask of the raid,
	-- so three purchases cover both: 12 of its relic (4 + 8) and 30 of the raid's material (10 + 15).
	offer({
		Id = "ShibuyaBundle",
		Tab = "Featured",
		Name = "Shibuya Bundle",
		Currency = "Robux",
		Price = 579, -- *tune*
		Limit = 3,
		ProductId = 3752339648, -- created via Open Cloud 2026-12-25
		Grant = {
			Gems = 50000,
			TraitCrystals = 75,
			RaidTokens = 100,
			Items = table.freeze({ HexEmber = 10, RelicM09 = 4 }),
			Dice = table.freeze({ M09 = 1 }),
		},
	}),
	offer({
		Id = "CullingBundle",
		Tab = "Featured",
		Name = "Culling Bundle",
		Currency = "Robux",
		Price = 579, -- *tune*
		Limit = 3,
		ProductId = 3752339679, -- created via Open Cloud 2026-12-25
		Grant = {
			Gems = 50000,
			TraitCrystals = 75,
			RaidTokens = 100,
			Items = table.freeze({ ColonySeal = 10, RelicM07 = 4 }),
			Dice = table.freeze({ M07 = 1 }),
		},
	}),
	offer({
		Id = "MythBundle",
		Tab = "Featured",
		Name = "Mythic Bundle",
		Currency = "Robux",
		Price = 499, -- *tune*
		Limit = 3, -- per account; a used-up bundle leaves the shop
		ProductId = 3738128771, -- created via Open Cloud 2026-12-01
		RandomDie = "Mythic",
		Grant = { Gems = 25000, Gold = 40000, TraitCrystals = 25, Items = table.freeze({ TabletMythic = 3 }) },
	}),
	offer({
		Id = "Gems400", -- 2026-12-24: the gem packs cost about a quarter of before (500 Gems = 49, as the 2x Rewards fallback pays), same value tags
		Tab = "Gems",
		Name = "500 Gems",
		Currency = "Robux",
		Price = 49,
		ProductId = 3738121902, -- created via Open Cloud 2026-12-01
		Grant = { Gems = 500 },
	}),
	offer({
		Id = "Gems1200",
		Tab = "Gems",
		Name = "1k Gems",
		Currency = "Robux",
		Price = 65, -- value tag +50%,
		ProductId = 3738121987, -- created via Open Cloud 2026-12-01
		Grant = { Gems = 1000 },
	}),
	offer({
		Id = "Gems3500",
		Tab = "Gems",
		Name = "2.5k Gems",
		Currency = "Robux",
		Price = 119, -- value tag +100%,
		ProductId = 3738122006, -- created via Open Cloud 2026-12-01
		Grant = { Gems = 2500 },
	}),
	offer({
		Id = "Gems8000",
		Tab = "Gems",
		Name = "5k Gems",
		Currency = "Robux",
		Price = 195, -- value tag +150%,
		ProductId = 3738122026, -- created via Open Cloud 2026-12-01
		Grant = { Gems = 5000 },
	}),
	offer({
		Id = "Gems16000",
		Tab = "Gems",
		Name = "25k Gems",
		Currency = "Robux",
		Price = 599, -- value tag +300%,
		ProductId = 3741862804, -- created via Open Cloud 2026-12-09
		Grant = { Gems = 25000 },
	}),
	offer({
		Id = "Gold5k",
		Tab = "Gold",
		Name = "5,000 Gold",
		Currency = "Robux",
		Price = 49, -- *tune*
		ProductId = 3738128920, -- created via Open Cloud 2026-12-01
		Grant = { Gold = 5000 },
	}),
	offer({
		Id = "Gold20k",
		Tab = "Gold",
		Name = "20,000 Gold",
		Currency = "Robux",
		Price = 179, -- *tune*
		ProductId = 3738128935, -- created via Open Cloud 2026-12-01
		Grant = { Gold = 20000 },
	}),
	offer({
		Id = "Gold60k",
		Tab = "Gold",
		Name = "60,000 Gold",
		Currency = "Robux",
		Price = 499, -- *tune*
		ProductId = 3738128953, -- created via Open Cloud 2026-12-01
		Grant = { Gold = 60000 },
	}),
	offer({
		Id = "TabCommon10",
		Tab = "Tablets",
		Name = "10 Common Shards",
		Currency = "Robux",
		Price = 25, -- *tune*; Gems/Gold purchases are planned for a later merchant
		ProductId = 3740224431, -- created via Open Cloud 2026-12-05
		Grant = { Items = table.freeze({ TabletCommon = 10 }) },
	}),
	offer({
		Id = "TabRare10",
		Tab = "Tablets",
		Name = "10 Rare Shards",
		Currency = "Robux",
		Price = 49, -- *tune*
		ProductId = 3738128967, -- created via Open Cloud 2026-12-01
		Grant = { Items = table.freeze({ TabletRare = 10 }) },
	}),
	offer({
		Id = "TabEpic5",
		Tab = "Tablets",
		Name = "5 Epic Shards",
		Currency = "Robux",
		Price = 79, -- *tune*
		ProductId = 3738128995, -- created via Open Cloud 2026-12-01
		Grant = { Items = table.freeze({ TabletEpic = 5 }) },
	}),
	offer({
		Id = "TabLeg1",
		Tab = "Tablets",
		Name = "Legendary Shard",
		Currency = "Robux",
		Price = 99, -- *tune*
		ProductId = 3738129094, -- created via Open Cloud 2026-12-01
		Grant = { Items = table.freeze({ TabletLegendary = 1 }) },
	}),
	offer({
		Id = "TabMyth1",
		Tab = "Tablets",
		Name = "Mythic Shard",
		Currency = "Robux",
		Price = 499, -- *tune*
		ProductId = 3738129112, -- created via Open Cloud 2026-12-01
		Grant = { Items = table.freeze({ TabletMythic = 1 }) },
	}),
	offer({
		Id = "TabSecret1",
		Tab = "Tablets",
		Name = "Secret Shard",
		Currency = "Robux",
		Price = 4999, -- *tune*
		ProductId = 3738129136, -- created via Open Cloud 2026-12-01
		Grant = { Items = table.freeze({ TabletSecret = 1 }) },
	}),
	offer({
		Id = "TabPot1",
		Tab = "Boosts",
		Name = "Shard Potion",
		Currency = "Robux",
		Price = 49, -- *tune*
		ProductId = 3738134919, -- created via Open Cloud 2026-12-01
		RollPotion = 1800, -- Shard Potions are gone (2026-12-30): a late receipt pays Roll Potions
		Retired = true,
		Grant = {},
	}),
	offer({
		Id = "TabPot5",
		Tab = "Boosts",
		Name = "5 Shard Potions",
		Currency = "Robux",
		Price = 199, -- *tune*
		ProductId = 3738134937, -- created via Open Cloud 2026-12-01
		RollPotion = 9000,
		Retired = true,
		Grant = {},
	}),
	offer({
		Id = "Crystals10",
		Tab = "Crystals",
		Name = "10 Trait Crystals",
		Currency = "Robux",
		Price = 599, -- 2026-12-21: a third cheaper than the pricing guide, same value tags
		ProductId = 3742876229, -- created via Open Cloud 2026-12-11
		Grant = { TraitCrystals = 10 },
	}),
	offer({
		Id = "Crystals50",
		Tab = "Crystals",
		Name = "50 Trait Crystals",
		Currency = "Robux",
		Price = 1999, -- value tag +50%
		ProductId = 3742876462, -- created via Open Cloud 2026-12-11
		Grant = { TraitCrystals = 50 },
	}),
	offer({
		Id = "Crystals100",
		Tab = "Crystals",
		Name = "100 Trait Crystals",
		Currency = "Robux",
		Price = 2999, -- value tag +100%
		ProductId = 3742876487, -- created via Open Cloud 2026-12-11
		Grant = { TraitCrystals = 100 },
	}),
	offer({
		Id = "Crystals200",
		Tab = "Crystals",
		Name = "200 Trait Crystals",
		Currency = "Robux",
		Price = 4799, -- value tag +150%
		ProductId = 3742876514, -- created via Open Cloud 2026-12-11
		Grant = { TraitCrystals = 200 },
	}),
	offer({
		Id = "Crystals500",
		Tab = "Crystals",
		Name = "500 Trait Crystals",
		Currency = "Robux",
		Price = 7499, -- value tag +300%
		ProductId = 3742876533, -- created via Open Cloud 2026-12-11
		Grant = { TraitCrystals = 500 },
	}),
	offer({
		Id = "DrRestore",
		Tab = "Results",
		Name = "DR Restore",
		Currency = "Robux",
		Price = 25, -- the product's own price must match (Open Cloud PATCH developer-products)
		ProductId = 3738134955, -- created via Open Cloud 2026-12-01
		DrRestore = true,
		RestoreFallbackGems = 200, -- paid instead when nothing is left to restore at receipt time
		Grant = {},
	}),
	offer({
		Id = "DoubleRewards",
		Tab = "Results",
		Name = "2x Rewards",
		Currency = "Robux",
		Price = 49,
		ProductId = 3745363971, -- created via Open Cloud 2026-12-14
		DoubleRun = true,
		DoubleFallbackGems = 490, -- paid instead when nothing is left to double at receipt time (~49 R$ of Gems)
		Grant = {},
	}),
	offer({
		Id = "RollPot1",
		Tab = "Boosts",
		Name = "Roll Potion",
		Currency = "Robux",
		Price = 49, -- *tune*
		ProductId = 3738129149, -- created via Open Cloud 2026-12-01
		RollPotion = 1800,
		Grant = {},
	}),
	offer({
		Id = "RollPot5",
		Tab = "Boosts",
		Name = "5 Roll Potions",
		Currency = "Robux",
		Price = 199, -- *tune*
		ProductId = 3738129169, -- created via Open Cloud 2026-12-01
		RollPotion = 9000,
		Retired = true, -- 2026-12-30: the Super Roll Potion took its place
		Grant = {},
	}),
	offer({
		Id = "SuperPot1",
		Tab = "Boosts",
		Name = "Super Roll Potion",
		Currency = "Robux",
		Price = 99, -- *tune*: twice the luck gain of the 49 R$ one
		ProductId = 3756026105, -- created via Open Cloud 2026-12-30
		SuperRollPotion = 1800,
		Grant = {},
	}),
	-- Lapis, the coin of Legends of Uruk (a roll on its banner costs 20): sold while the event is open. Prices *tune*
	offer({
		Id = "Lapis200",
		Tab = "Lapis",
		Name = "200 Lapis",
		Currency = "Robux",
		Price = 99,
		Lock = "EventUruk",
		ProductId = 3756036438, -- created via Open Cloud 2026-12-30
		Grant = { Lapis = 200 },
	}),
	offer({
		Id = "Lapis500",
		Tab = "Lapis",
		Name = "500 Lapis",
		Currency = "Robux",
		Price = 199,
		Lock = "EventUruk",
		ProductId = 3756036484, -- created via Open Cloud 2026-12-30
		Grant = { Lapis = 500 },
	}),
	offer({
		Id = "Lapis1200",
		Tab = "Lapis",
		Name = "1,200 Lapis",
		Currency = "Robux",
		Price = 399,
		Lock = "EventUruk",
		ProductId = 3756036563, -- created via Open Cloud 2026-12-30
		Grant = { Lapis = 1200 },
	}),
	offer({
		Id = "Lapis3000",
		Tab = "Lapis",
		Name = "3,000 Lapis",
		Currency = "Robux",
		Price = 799,
		Lock = "EventUruk",
		ProductId = 3756036613, -- created via Open Cloud 2026-12-30
		Grant = { Lapis = 3000 },
	}),
	-- The Odyssey Pass (Config/Pass). Prices from the owner, 2026-12-29.
	offer({
		Id = "PassPremium",
		Tab = "Pass",
		Name = "Odyssey Pass Premium",
		Currency = "Robux",
		Price = 499,
		Lock = "EventUruk",
		ProductId = 3756384404, -- created via Open Cloud 2026-12-30
		Pass = "Premium",
		Grant = {},
	}),
	offer({
		Id = "PassSkip10",
		Tab = "Pass",
		Name = "Skip 10 Pass Levels",
		Currency = "Robux",
		Price = 499,
		Lock = "EventUruk",
		ProductId = 3756384429, -- created via Open Cloud 2026-12-30
		Pass = "Skip",
		Grant = {},
	}),
}

local tabs = {}
for _, t in Shop.Tabs do
	tabs[t] = true
end
local byId, byProduct = {}, {}
for _, o in list do
	assert(string.match(o.Id, "^%w+$") and #o.Id <= 16 and not byId[o.Id], "Shop: bad or taken id " .. o.Id)
	assert(tabs[o.Tab], "Shop: bad Tab on " .. o.Id)
	assert(o.Currency == "Gold" or o.Currency == "Gems" or o.Currency == "Robux", "Shop: bad Currency on " .. o.Id)
	assert(Validate.IsInt(o.Price, 1, Validate.MAX_INT), "Shop: bad Price on " .. o.Id)
	assert(o.Limit == nil or Validate.IsInt(o.Limit, 1, Validate.MAX_INT), "Shop: bad Limit on " .. o.Id)
	assert(Rewards.Valid(o.Grant), "Shop: bad Grant on " .. o.Id)
	assert(o.Currency == "Robux" or o.ProductId == nil, "Shop: ProductId on a currency offer " .. o.Id)
	assert(
		o.FirstBonus == nil or (o.FirstBonus == true and o.Grant.Gems ~= nil),
		"Shop: FirstBonus needs a Gems grant on " .. o.Id
	)
	assert(o.DrRestore == nil or o.Currency == "Robux", "Shop: DrRestore is a Robux offer " .. o.Id)
	assert(
		(o.RestoreFallbackGems ~= nil) == (o.DrRestore == true)
			and (o.RestoreFallbackGems == nil or Validate.IsInt(o.RestoreFallbackGems, 1, Validate.MAX_INT)),
		"Shop: DrRestore needs RestoreFallbackGems (and only it) on " .. o.Id
	)
	assert(o.DoubleRun == nil or o.Currency == "Robux", "Shop: DoubleRun is a Robux offer " .. o.Id)
	assert(
		(o.DoubleFallbackGems ~= nil) == (o.DoubleRun == true)
			and (o.DoubleFallbackGems == nil or Validate.IsInt(o.DoubleFallbackGems, 1, Validate.MAX_INT)),
		"Shop: DoubleRun needs DoubleFallbackGems (and only it) on " .. o.Id
	)
	assert(
		o.RollPotion == nil or (Validate.IsInt(o.RollPotion, 1, 86400 * 30) and o.RollPotion % 1800 == 0),
		"Shop: bad RollPotion on " .. o.Id
	)
	assert(
		o.SuperRollPotion == nil or (Validate.IsInt(o.SuperRollPotion, 1, 86400 * 30) and o.SuperRollPotion % 1800 == 0),
		"Shop: bad SuperRollPotion on " .. o.Id
	)
	if o.RandomDie then
		local any = false
		for _, d in Dice.Types do
			any = any or d.rarity == o.RandomDie
		end
		assert(any, "Shop: RandomDie rarity has no dice on " .. o.Id)
	end
	-- Rules/Shop pays by setting Grant[Currency] = -Price, which would silently replace such a grant
	assert(o.Currency == "Robux" or o.Grant[o.Currency] == nil, "Shop: offer grants its own price currency " .. o.Id)
	if o.ProductId ~= nil then
		assert(Validate.IsInt(o.ProductId, 1, 2 ^ 52) and not byProduct[o.ProductId], "Shop: bad ProductId " .. o.Id)
		byProduct[o.ProductId] = o
	end
	byId[o.Id] = o
end

local listed = {}
for _, o in list do
	if not o.Retired then
		table.insert(listed, o)
	end
end

Shop.Offers = table.freeze(list)
Shop.Listed = table.freeze(listed) -- what the client is offered
Shop.ById = table.freeze(byId)
Shop.ByProduct = table.freeze(byProduct) -- {[productId] = offer}; empty while no ids are set

return table.freeze(Shop)
