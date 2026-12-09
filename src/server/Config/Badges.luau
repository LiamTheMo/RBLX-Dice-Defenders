-- Experience badges (BadgeService). Server-only. An Id of 0 means "not created yet": nothing is awarded for it.
-- Created 2026-12-08 with the free daily quota (icons: Assets/Badges/*.png): FirstRun, Wave10/30/50/75. The other nine are still to
-- create (free quota resets daily, 5 a day). Fill an Id in once the badge exists on the Creator Dashboard / Open Cloud; never invent one.
--   Waves   waves cleared in one non-Duel run -> badge key (every threshold at or below the run's waves is awarded)
--   Rolls   Roll.Buy result rarity -> badge key
--   Boss    a boss die dropped to the player (Quests.BossDieDrop) -> badge key
local Badges = {}

Badges.Defs = table.freeze({
	FirstRun = table.freeze({ Id = 2501581133737883, Name = "First Run", Description = "Finish your first run." }),
	Wave10 = table.freeze({ Id = 1290949031133905, Name = "Wave 10", Description = "Clear 10 waves in one run." }),
	Wave30 = table.freeze({ Id = 716747392376424, Name = "Wave 30", Description = "Clear 30 waves in one run." }),
	Wave50 = table.freeze({ Id = 962605188300758, Name = "Wave 50", Description = "Clear 50 waves in one run." }),
	Wave75 = table.freeze({ Id = 2794754894408107, Name = "Wave 75", Description = "Clear 75 waves in one run." }),
	Wave100 = table.freeze({ Id = 0, Name = "Wave 100", Description = "Clear 100 waves in one run." }),
	Wave150 = table.freeze({ Id = 0, Name = "Wave 150", Description = "Clear 150 waves in one run." }),
	Wave200 = table.freeze({ Id = 0, Name = "Wave 200", Description = "Clear 200 waves in one run." }),
	RollRare = table.freeze({ Id = 0, Name = "Rare Roll", Description = "Roll a Rare die." }),
	RollEpic = table.freeze({ Id = 0, Name = "Epic Roll", Description = "Roll an Epic die." }),
	RollLegendary = table.freeze({ Id = 0, Name = "Legendary Roll", Description = "Roll a Legendary die." }),
	RollMythic = table.freeze({ Id = 0, Name = "Mythic Roll", Description = "Roll a Mythic die." }),
	RollSecret = table.freeze({ Id = 0, Name = "Secret Roll", Description = "Roll a Secret die." }),
	BossDie = table.freeze({ Id = 0, Name = "Boss Die", Description = "Win a die from a boss." }),
})

-- Ascending, so Badges.WaveKeys can stop at the first one not reached.
Badges.Waves = table.freeze({
	{ Waves = 10, Key = "Wave10" },
	{ Waves = 30, Key = "Wave30" },
	{ Waves = 50, Key = "Wave50" },
	{ Waves = 75, Key = "Wave75" },
	{ Waves = 100, Key = "Wave100" },
	{ Waves = 150, Key = "Wave150" },
	{ Waves = 200, Key = "Wave200" },
})

Badges.Rolls = table.freeze({
	Rare = "RollRare",
	Epic = "RollEpic",
	Legendary = "RollLegendary",
	Mythic = "RollMythic",
	Secret = "RollSecret",
})

-- Every wave badge a run of `waves` cleared waves has earned.
function Badges.WaveKeys(waves: number): { string }
	local keys = {}
	for _, tier in Badges.Waves do
		if waves < tier.Waves then
			break
		end
		table.insert(keys, tier.Key)
	end
	return keys
end

for key, def in Badges.Defs do
	assert(type(def.Id) == "number" and def.Id >= 0, "Badges: bad Id on " .. key)
end
for _, tier in Badges.Waves do
	assert(Badges.Defs[tier.Key], "Badges: unknown wave key " .. tier.Key)
end
for _, key in Badges.Rolls do
	assert(Badges.Defs[key], "Badges: unknown roll key " .. key)
end

return table.freeze(Badges)
