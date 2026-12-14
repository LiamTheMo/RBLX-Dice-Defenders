-- Play first-time milestones (docs/_archive/MVP.md): claimable once when BestWave >= Wave.
-- Runs are endless, so every milestone wave is Reachable. Ids key saved flags: never reuse.
-- Rewards are Rules/Rewards bundles *tune*. Random = { [rarity] = n }: n random dice of that rarity, drawn at claim time.
local function milestone(id: string, wave: number, reward, random: { [string]: number }?, world: number?)
	return table.freeze({
		Id = id,
		World = world, -- 2 = Frost Peaks: reached by BestWave2
		Wave = wave,
		Reachable = true,
		Reward = table.freeze(reward),
		Random = if random then table.freeze(random) else nil,
	})
end

local List = table.freeze({
	milestone("P10", 10, { Gems = 250, Dice = table.freeze({ R01 = 1 }), Items = table.freeze({ TabletCommon = 5 }) }), -- an ordinary milestone
	milestone("P20", 20, { Gold = 500, Items = table.freeze({ TabletRare = 1 }) }),
	milestone("P30", 30, { Gems = 500, Items = table.freeze({ TabletEpic = 1 }) }),
	milestone("P40", 40, { Gems = 500, Gold = 1000 }),
	milestone("P50", 50, { Gems = 500 }, { Legendary = 1 }),
	milestone("P60", 60, { Items = table.freeze({ TabletLegendary = 1 }) }),
	milestone("P70", 70, { Gems = 1000 }),
	milestone("P80", 80, {}, { Legendary = 3 }),
	milestone("P90", 90, { Gems = 500 }, { Mythic = 1 }),
	milestone("P100", 100, { Gems = 2000, Gold = 5000, Items = table.freeze({ TabletMythic = 1 }) }),
})

-- Frost Peaks first-time milestones (profile.BestWave2); a step above Dice Kingdom's. Ids F<wave>: never reuse.
local function frost(wave: number, reward, random: { [string]: number }?)
	return milestone("F" .. wave, wave, reward, random, 2)
end

local Frost = table.freeze({
	frost(10, { Gems = 500, Gold = 1000, Items = table.freeze({ TabletRare = 3 }) }),
	frost(20, { Gems = 750, TraitCrystals = 5, Items = table.freeze({ TabletEpic = 1 }) }),
	frost(30, { Gems = 1000, Gold = 2500, Items = table.freeze({ TabletEpic = 2 }) }),
	frost(40, { Gems = 1000, TraitCrystals = 10 }, { Legendary = 1 }),
	frost(50, { Gems = 1500, Gold = 5000, Items = table.freeze({ TabletLegendary = 1 }) }),
	frost(60, { Gems = 1500, TraitCrystals = 15 }),
	frost(70, { Gems = 2000, Items = table.freeze({ TabletLegendary = 2 }) }),
	frost(80, { Gems = 2000 }, { Legendary = 2 }),
	frost(90, { Gems = 2500, TraitCrystals = 25 }, { Mythic = 1 }),
	frost(100, { Gems = 5000, Gold = 10000, Items = table.freeze({ TabletMythic = 1 }) }),
})

local ById = {}
for _, m in List do
	ById[m.Id] = m
end
for _, m in Frost do
	ById[m.Id] = m
end

return table.freeze({ List = List, Frost = Frost, ById = table.freeze(ById) })
