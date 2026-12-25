-- Daily login calendar (docs/GDD.md, claim id "LOGIN"): one claim every Daily.Every seconds pays the next day of the calendar. A missed day
-- only waits (nothing is lost), and after the last day comes Day 1 again. Every 7th day is a milestone the menu always shows.
-- Day 1 pays 1,000 Gems and 1,500 Gold; every later day 100 Gems and 250 Gold more than the one before it (milestones: Gems only).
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
	Every = 20 * 3600, -- seconds from a claim until the next day opens (*tune*): under a day, so the same evening hour always works
	Days = table.freeze({
		day(1, { Gold = 1500, Gems = 1000 }), -- ten Gem rolls
		day(
			2,
			{ Gold = 1750, Gems = 1100, TraitCrystals = 5, Items = table.freeze({ TabletCommon = 5 }) },
			nil,
			{ Legendary = 1 } -- the reason to come back a first time
		),
		day(3, { Gold = 2000, Gems = 1200, TraitCrystals = 10 }, nil, { Legendary = 1 }),
		day(4, { Gold = 2250, Gems = 1300, TraitCrystals = 15 }, nil, { Legendary = 1 }),
		day(5, { Gold = 2500, Gems = 1400, TraitCrystals = 20, Items = table.freeze({ TabletLegendary = 1 }) }),
		day(6, { Gold = 2750, Gems = 1500, TraitCrystals = 25, Items = table.freeze({ TabletMythic = 1 }) }),
		day(7, { Gems = 3000, TraitCrystals = 50 }, { RollPotion = 1800, TabletPotion = 1800 }, { Mythic = 1 }),
		day(8, { Gold = 3000, Gems = 1600, TraitCrystals = 10 }),
		day(9, { Gold = 3250, Gems = 1700, TraitCrystals = 10, Items = table.freeze({ TabletRare = 5 }) }),
		day(10, { Gold = 3500, Gems = 1800, TraitCrystals = 15, Items = table.freeze({ TabletEpic = 2 }) }),
		day(11, { Gold = 3750, Gems = 1900, TraitCrystals = 15 }, { RollPotion = 1800 }),
		day(12, { Gold = 4000, Gems = 2000, TraitCrystals = 20, Items = table.freeze({ TabletLegendary = 1 }) }),
		day(13, { Gold = 4250, Gems = 2100, TraitCrystals = 25, Items = table.freeze({ TabletMythic = 1 }) }),
		day(14, { Gems = 4000, TraitCrystals = 60 }, { RollPotion = 1800, TabletPotion = 1800 }, { Mythic = 1 }),
		day(15, { Gold = 4500, Gems = 2200, TraitCrystals = 10 }),
		day(16, { Gold = 4750, Gems = 2300, TraitCrystals = 15, Items = table.freeze({ TabletRare = 8 }) }),
		day(17, { Gold = 5000, Gems = 2400, TraitCrystals = 15, Items = table.freeze({ TabletEpic = 3 }) }),
		day(18, { Gold = 5250, Gems = 2500, TraitCrystals = 20 }, { RollPotion = 1800 }),
		day(19, { Gold = 5500, Gems = 2600, TraitCrystals = 25, Items = table.freeze({ TabletLegendary = 1 }) }),
		day(20, { Gold = 5750, Gems = 2700, TraitCrystals = 30, Items = table.freeze({ TabletMythic = 1 }) }),
		day(21, { Gems = 5000, TraitCrystals = 75 }, { RollPotion = 3600, TabletPotion = 3600 }, {
			Mythic = 1,
			Legendary = 2,
		}),
		day(22, { Gold = 6000, Gems = 2800, TraitCrystals = 15 }),
		day(23, { Gold = 6250, Gems = 2900, TraitCrystals = 15, Items = table.freeze({ TabletRare = 10 }) }),
		day(24, { Gold = 6500, Gems = 3000, TraitCrystals = 20, Items = table.freeze({ TabletEpic = 4 }) }),
		day(25, { Gold = 6750, Gems = 3100, TraitCrystals = 25 }, { RollPotion = 1800 }),
		day(26, { Gold = 7000, Gems = 3200, TraitCrystals = 30, Items = table.freeze({ TabletLegendary = 2 }) }),
		day(27, { Gold = 7250, Gems = 3300, TraitCrystals = 40, Items = table.freeze({ TabletMythic = 1 }) }),
		day(28, { Gems = 7500, TraitCrystals = 100 }, { RollPotion = 3600, TabletPotion = 3600 }, { Mythic = 2 }),
	}),
})
