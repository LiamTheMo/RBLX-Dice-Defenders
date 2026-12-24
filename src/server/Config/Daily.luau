-- Daily login calendar (docs/GDD.md, claim id "LOGIN"): one claim per UTC day pays the next day of the calendar. A missed day
-- only waits (nothing is lost), and after the last day comes Day 1 again. Every 7th day is a milestone the menu always shows.
-- Rewards are Rules/Rewards bundles *tune*; `potions` = seconds of Roll / Shard Potion, paid as items of 1800 s each (Rules/Claims).
-- `random` = { [rarity] = n }: dice of that rarity drawn at claim time (Rules/Claims), shown as a "random die" line.
local function day(n: number, reward, potions, random)
	return table.freeze({
		Day = n,
		Reward = table.freeze(reward),
		Potions = if potions then table.freeze(potions) else nil,
		Random = if random then table.freeze(random) else nil,
	})
end

return table.freeze({
	Days = table.freeze({
		day(1, { Gold = 500, Gems = 200 }), -- a Gem roll
		day(2, { Gold = 1000, Gems = 250, TraitCrystals = 5, Items = table.freeze({ TabletCommon = 5 }) }),
		day(3, { Gold = 1500, Gems = 300, TraitCrystals = 10, Items = table.freeze({ TabletRare = 3 }) }),
		day(4, { Gold = 2000, Gems = 500, TraitCrystals = 15, Items = table.freeze({ TabletEpic = 2 }) }),
		day(5, { Gold = 2500, Gems = 750, TraitCrystals = 20, Items = table.freeze({ TabletLegendary = 1 }) }),
		day(6, { Gold = 3000, Gems = 1000, TraitCrystals = 25, Items = table.freeze({ TabletMythic = 1 }) }),
		day(7, { Gems = 2000, TraitCrystals = 50 }, { RollPotion = 1800, TabletPotion = 1800 }, { Mythic = 1 }),
		day(8, { Gold = 2000, Gems = 300, TraitCrystals = 10 }),
		day(9, { Gold = 2500, Gems = 350, TraitCrystals = 10, Items = table.freeze({ TabletRare = 5 }) }),
		day(10, { Gold = 3000, Gems = 400, TraitCrystals = 15, Items = table.freeze({ TabletEpic = 2 }) }),
		day(11, { Gold = 3500, Gems = 600, TraitCrystals = 15 }, { RollPotion = 1800 }),
		day(12, { Gold = 4000, Gems = 800, TraitCrystals = 20, Items = table.freeze({ TabletLegendary = 1 }) }),
		day(13, { Gold = 4500, Gems = 1000, TraitCrystals = 25, Items = table.freeze({ TabletMythic = 1 }) }),
		day(14, { Gems = 2500, TraitCrystals = 60 }, { RollPotion = 1800, TabletPotion = 1800 }, { Mythic = 1 }),
		day(15, { Gold = 3000, Gems = 350, TraitCrystals = 10 }),
		day(16, { Gold = 3500, Gems = 400, TraitCrystals = 15, Items = table.freeze({ TabletRare = 8 }) }),
		day(17, { Gold = 4000, Gems = 500, TraitCrystals = 15, Items = table.freeze({ TabletEpic = 3 }) }),
		day(18, { Gold = 4500, Gems = 700, TraitCrystals = 20 }, { RollPotion = 1800 }),
		day(19, { Gold = 5000, Gems = 900, TraitCrystals = 25, Items = table.freeze({ TabletLegendary = 1 }) }),
		day(20, { Gold = 5500, Gems = 1200, TraitCrystals = 30, Items = table.freeze({ TabletMythic = 1 }) }),
		day(21, { Gems = 3000, TraitCrystals = 75 }, { RollPotion = 3600, TabletPotion = 3600 }, {
			Mythic = 1,
			Legendary = 2,
		}),
		day(22, { Gold = 4000, Gems = 400, TraitCrystals = 15 }),
		day(23, { Gold = 4500, Gems = 500, TraitCrystals = 15, Items = table.freeze({ TabletRare = 10 }) }),
		day(24, { Gold = 5000, Gems = 600, TraitCrystals = 20, Items = table.freeze({ TabletEpic = 4 }) }),
		day(25, { Gold = 5500, Gems = 800, TraitCrystals = 25 }, { RollPotion = 1800 }),
		day(26, { Gold = 6000, Gems = 1000, TraitCrystals = 30, Items = table.freeze({ TabletLegendary = 2 }) }),
		day(27, { Gold = 6500, Gems = 1500, TraitCrystals = 40, Items = table.freeze({ TabletMythic = 1 }) }),
		day(28, { Gems = 5000, TraitCrystals = 100 }, { RollPotion = 3600, TabletPotion = 3600 }, { Mythic = 2 }),
	}),
})
