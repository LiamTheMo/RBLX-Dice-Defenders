-- The lobby's three shops. Gold = the Gold sink (the pink stall), Raid = the Raid Token shop (the Hex Emperor beside the raid portal),
-- Uruk = the event's Lapis shop (King Gilga on the Odyssey island; Lock = the feature lock Rules/Market checks).
-- Offer = { Id, Bundle (Rules/Rewards; its cost is taken from Price), Price, Limit (buys per UTC day; nil = as many as you like), Section (its heading
-- in the menu) }. A shop may have a Pool: Picks of its offers, others every day, stand on the shelf after the fixed ones.
-- Each shop has one deal a day: DealOff off the price of one fixed offer (Rules/Market picks it).
-- Every price and limit is *tune*. Raid dice are never sold for tokens: they drop in the raids. This is the source of their evolution items (the two
-- raid bundles of Config/Shop hold a few, with the raid's Mythic die).
local Balance = require(script.Parent.Balance)
local EvoMats = require(script.Parent.EvoMats)
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)

local function offer(id: string, bundle: any, price: number, limit: number?, section: string)
	assert(type(price) == "number", "Market: no price for " .. id)
	return table.freeze({ Id = id, Bundle = table.freeze(bundle), Price = price, Limit = limit, Section = section })
end
local function item(id: string, n: number?)
	return { Items = table.freeze({ [id] = n or 1 }) }
end

local RELIC_PRICE = { Legendary = 25, Mythic = 45, Secret = 90 } -- the evolution item of a raid die; a last stage pays 10 tokens in Shibuya, 20 in The Culling
local raid = {}
for _, name in { "Shibuya", "The Culling" } do -- a line per raid: what all its dice need, then each die's own item
	local mat = EvoMats.RaidMats[name]
	table.insert(raid, offer(mat, item(mat, 5), 10, nil, name))
	for _, id in Balance.RaidDice do
		if EvoMats.RaidRelics[id] == name then
			table.insert(
				raid,
				offer("Relic" .. id, item("Relic" .. id), RELIC_PRICE[Display.Dice[id].Rarity], nil, name)
			)
		end
	end
end
table.insert(raid, offer("TraitCrystal", { TraitCrystals = 10 }, 30, 1, "Today's stock")) -- there every day
-- What changes daily, the same in both token shops; mul = what one Raid Token (about 1,000 Gold) is worth in the shop's own money.
local function dailyPool(mul: number)
	local function daily(id: string, bundle: any, price: number, limit: number)
		return offer(id, bundle, price * mul, limit, "Today's stock")
	end
	local pool = {
		daily("Gems", { Gems = 500 }, 10, 3),
		daily("GemChest", { Gems = 2500 }, 45, 1),
		daily("Gold", { Gold = 10000 }, 9, 3),
		daily("GoldChest", { Gold = 50000 }, 40, 1),
		daily("RollPotion", item("PotionRoll"), 7, 3),
		daily("Violet", item("EssenceViolet", 3), 8, 3),
		daily("Prismatic", item("EssencePrismatic"), 25, 2),
		daily("RareShard", item("TabletRare", 10), 12, 2),
		daily("EpicShard", item("TabletEpic", 3), 15, 2),
		daily("LegendaryShard", item("TabletLegendary"), 40, 1),
		daily("MythicShard", item("TabletMythic"), 150, 1),
	}
	for _, id in EvoMats.Pools.Legendary do
		table.insert(pool, daily(id, item(id), 8, 3))
	end
	return table.freeze(pool)
end

-- Lapis: a roll costs 20, a last stage pays 140-160 (Walls of Uruk) or 170-190 (The Black Flood).
local URUK_PRICE = { Legendary = 120, Mythic = 220, Exclusive = 320, Secret = 450 }
local uruk = {}
for _, list in { Balance.EventDice.Banner, Balance.EventDice.Drops, Balance.EventDice.Pass } do
	for _, id in list do
		local price = URUK_PRICE[Display.Dice[id].Rarity]
		if price then -- only Legendary and better evolve
			table.insert(uruk, offer("Relic" .. id, item("Relic" .. id), price, nil, "Evolution items"))
		end
	end
end
table.insert(uruk, offer("HeroEssence", item("EssencePrismatic"), 200, 3, "Evolution items"))
table.insert(uruk, offer("TraitCrystal", { TraitCrystals = 10 }, 300, 1, "Today's stock"))

return table.freeze({
	DealOff = 0.25,
	Shops = table.freeze({
		Gold = table.freeze({
			Currency = "Gold",
			Offers = table.freeze({
				offer("RollPotion", item("PotionRoll"), 7500, 3, "Boosts"),
				offer("TraitCrystal", { TraitCrystals = 1 }, 5000, 5, "Boosts"),
				offer("Gems", { Gems = 500 }, 10000, 3, "Boosts"),
				offer("Violet", item("EssenceViolet"), 3000, 5, "Evolution items"),
				offer("DailyEssence", item("EssenceAmber"), 8000, 3, "Evolution items"), -- the item changes every day (Rules/Market)
				offer("Prismatic", item("EssencePrismatic"), 25000, 1, "Evolution items"),
				offer("RareShard", item("TabletRare"), 1500, 5, "Shards"),
				offer("EpicShard", item("TabletEpic"), 6000, 3, "Shards"),
				offer("LegendaryShard", item("TabletLegendary"), 40000, 1, "Shards"),
			}),
		}),
		Raid = table.freeze({
			Currency = "RaidTokens",
			Offers = table.freeze(raid),
			Pool = dailyPool(1),
			Picks = 9, -- with the Trait Crystals: two full lines
		}),
		Uruk = table.freeze({
			Currency = "Lapis",
			Lock = "EventUruk", -- Shared/FeatureLocks
			Offers = table.freeze(uruk),
			Pool = dailyPool(10),
			Picks = 9,
		}),
	}),
})
