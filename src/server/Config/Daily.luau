-- Daily login calendar (docs/_archive/MVP.md, claim id "LOGIN"). Days[n] is paid on the
-- n-th consecutive UTC day; a missed day or the day after Day 7 pays Day 1 again.
-- Rewards are Rules/Rewards bundles *tune*; `potions` adds seconds of Roll / Tablet Potion time (Rules/Claims).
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
		day(1, { Gold = 500, Gems = 200, TraitCrystals = 1 }), -- a Gem roll
		day(2, { Gold = 1000, Gems = 250, TraitCrystals = 1, Items = table.freeze({ TabletCommon = 5 }) }),
		day(3, { Gold = 1500, Gems = 300, TraitCrystals = 3, Items = table.freeze({ TabletRare = 3 }) }),
		day(4, { Gold = 2000, Gems = 500, TraitCrystals = 3, Items = table.freeze({ TabletEpic = 2 }) }),
		day(5, { Gold = 2500, Gems = 750, TraitCrystals = 5, Items = table.freeze({ TabletLegendary = 1 }) }),
		day(6, { Gold = 3000, Gems = 1000, TraitCrystals = 5, Items = table.freeze({ TabletMythic = 1 }) }),
		day(7, { Gems = 2000, TraitCrystals = 10 }, { RollPotion = 1800, TabletPotion = 1800 }, { Mythic = 1 }),
	}),
})
