-- Daily login calendar (docs/GDD.md, claim id "LOGIN"): one claim every Daily.Every seconds pays the next day of the calendar. A missed day
-- only waits (nothing is lost), and after Day 7 comes Day 1 again. Day 7 is the week's big prize.
-- Day 1 pays 1,000 Gems and 1,500 Gold; every later day 100 Gems and 250 Gold more than the one before it (Day 7: Gems only).
-- Trait Crystals stay small before Day 7. At most three rewards besides the best one on Days 1-6: that is what a card of the menu holds.
-- Rewards are Rules/Rewards bundles *tune*; `potions` = seconds of Roll Potion, paid as items of 1800 s each (Rules/Claims).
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
		day(2, { Gold = 1750, Gems = 1100, TraitCrystals = 1 }, nil, { Legendary = 1 }), -- the reason to come back a first time
		day(3, { Gold = 2000, Gems = 1200, TraitCrystals = 2 }, nil, { Legendary = 1 }),
		day(4, { Gold = 2250, Gems = 1300, TraitCrystals = 3 }, nil, { Legendary = 1 }),
		day(5, { Gold = 2500, Gems = 1400, TraitCrystals = 4, Items = table.freeze({ TabletLegendary = 1 }) }),
		day(6, { Gold = 2750, Gems = 1500, TraitCrystals = 5, Items = table.freeze({ TabletMythic = 1 }) }),
		day(7, { Gems = 3000, TraitCrystals = 50 }, { RollPotion = 3600 }, { Mythic = 1 }),
	}),
})
