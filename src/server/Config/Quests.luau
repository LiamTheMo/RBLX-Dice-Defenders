-- Quest catalog (docs/_archive/MVP.md). Ids are never reused: they key saved claim flags.
--   Stat   = profile stat that drives progress (RunsPlayed, BestWave, TrialCleared) or a derived one (Rules/Quests Derived)
--   Guide  = true: a Guidebook step (feature-teaching quest), listed in the Guide menu instead of Story
--   GuideFinal = true: the Guidebook's completion reward (Goal = the number of Guide steps; claimed apart from them)
--   Daily  = true: progress is today's kill count (Daily.Kills), or Daily[Stat] (Runs, Wave30, Wave50: runs that reached that wave) and resets each UTC day
--   Weekly = "Kills" | "Runs" | "Wave50" | "Wave80" | "Wave100": progress is this week's Weekly[counter] (WaveN = runs that reached wave N); resets each Monday 00:00 UTC
--   Reward = Rules/Rewards bundle paid once (+ RandomDie = rarity: one random die of it, drawn at claim) (once per day or week for Daily and Weekly) *tune*
local function quest(fields)
	if fields.Reward.Items then
		table.freeze(fields.Reward.Items)
	end
	table.freeze(fields.Reward)
	return table.freeze(fields)
end

local List = table.freeze({
	quest({
		Id = "G2",
		Name = "Daily Reward",
		Desc = "Claim a Daily reward",
		Goal = 1,
		Stat = "DailyClaimed",
		Guide = true,
		Reward = { Gold = 400, Gems = 100 },
	}),
	quest({
		Id = "S1",
		Name = "Roll for Dice",
		Desc = "Roll a die at the Roll station",
		Goal = 1,
		Stat = "Rolls",
		Guide = true,
		Reward = { Gold = 500, Gems = 100 },
	}),
	quest({
		Id = "G11",
		Name = "Equip 5 Dice",
		Desc = "Equip five dice in Dice",
		Goal = 5,
		Stat = "DiceEquipped",
		Guide = true,
		Reward = { Gold = 400, Gems = 100 },
	}),
	quest({
		Id = "G3",
		Name = "Start a Game",
		Desc = "Press SOLO in Play",
		Goal = 1,
		Stat = "RunsPlayed",
		Guide = true,
		Reward = { Gold = 300, Gems = 50 },
	}),
	quest({
		Id = "G5",
		Name = "Use a Tablet",
		Desc = "Use a tablet in Items",
		Goal = 1,
		Stat = "TabletsUsed",
		Guide = true,
		Reward = { Gold = 400, Gems = 100 },
	}),
	quest({
		Id = "G6",
		Name = "Upgrade a Die",
		Desc = "Level up one of your dice",
		Goal = 1,
		Stat = "DiceUpgraded",
		Guide = true,
		Reward = { Gold = 500, Gems = 150, TraitCrystals = 3 },
	}),
	quest({
		Id = "G7",
		Name = "Play a 1v1 Match",
		Desc = "Finish a 1v1 duel",
		Goal = 1,
		Stat = "DuelsPlayed",
		Guide = true,
		Reward = { Gold = 600, Gems = 150 },
	}),
	quest({
		Id = "G8",
		Name = "Reroll a Trait",
		Desc = "Reroll a die's trait",
		Goal = 1,
		Stat = "TraitRerolls",
		Guide = true,
		Reward = { Gold = 600, Gems = 150, TraitCrystals = 3 },
	}),
	quest({
		Id = "G9",
		Name = "Claim a Quest",
		Desc = "Claim any quest reward",
		Goal = 1,
		Stat = "QuestsClaimed",
		Guide = true,
		Reward = { Gold = 700, Gems = 200 },
	}),
	quest({
		Id = "G10",
		Name = "Redeem RELEASE",
		Desc = "Redeem the code RELEASE",
		Goal = 1,
		Stat = "ReleaseRedeemed",
		Guide = true,
		Reward = { Gold = 1000, Gems = 300 },
	}),
	quest({
		Id = "GF",
		Name = "Guidebook Complete",
		Desc = "Claim every Guidebook step",
		Goal = 10,
		Stat = "GuideClaimed",
		GuideFinal = true,
		Reward = { Gold = 5000, Gems = 1000, TraitCrystals = 10, RandomDie = "Legendary" },
	}),
	quest({
		Id = "S2",
		Name = "Wave Five",
		Desc = "Clear wave 5",
		Goal = 5,
		Stat = "BestWave",
		Reward = { Gold = 300, Gems = 100 },
	}),
	quest({
		Id = "S4",
		Name = "Wave Fifteen",
		Desc = "Reach wave 15 in any run",
		Goal = 15,
		Stat = "BestWave",
		Reward = { Gold = 500, Gems = 250 },
	}),
	quest({
		Id = "S5",
		Name = "Wave Thirty",
		Desc = "Reach wave 30 in any run",
		Goal = 30,
		Stat = "BestWave",
		Reward = { Gold = 1200, Gems = 500 },
	}),
	quest({
		Id = "S6",
		Name = "Wave Fifty",
		Desc = "Reach wave 50 in any run",
		Goal = 50,
		Stat = "BestWave",
		Reward = { Gold = 2500, Gems = 1500 },
	}),
	quest({
		Id = "S7",
		Name = "Dice Roller",
		Desc = "Play 25 runs",
		Goal = 25,
		Stat = "RunsPlayed",
		Reward = { Gold = 1000, Gems = 1000 },
	}),
	quest({
		Id = "D1",
		Name = "Pest Control",
		Desc = "Defeat 300 enemies",
		Goal = 300,
		Daily = true,
		Reward = { Gold = 300, Gems = 100, Items = { TabletCommon = 1 } },
	}),
	quest({
		Id = "D2",
		Name = "Exterminator",
		Desc = "Defeat 800 enemies",
		Goal = 800,
		Daily = true,
		Reward = { Gold = 500, Gems = 150, Items = { TabletCommon = 2 } },
	}),
	quest({
		Id = "D3",
		Name = "Swarm Breaker",
		Desc = "Defeat 1500 enemies",
		Goal = 1500,
		Daily = true,
		Reward = { Gold = 800, Gems = 200, Items = { TabletRare = 1 } },
	}),
	quest({
		Id = "D4",
		Name = "Wave Thirty X3",
		Desc = "Reach wave 30, 3 times",
		Goal = 3,
		Daily = true,
		Stat = "Wave30",
		Reward = { Gold = 1000, Gems = 250, Items = { TabletRare = 2 } },
	}),
	quest({
		Id = "D5",
		Name = "Wave Fifty X5",
		Desc = "Reach wave 50, 5 times",
		Goal = 5,
		Daily = true,
		Stat = "Wave50",
		Reward = { Gold = 2500, Gems = 300, Items = { TabletEpic = 1 } },
	}),
	quest({
		Id = "W1",
		Name = "Weed Out",
		Desc = "Defeat 5000 enemies",
		Goal = 5000,
		Weekly = "Kills",
		Reward = { Gold = 1000, Gems = 1000, Items = { TabletRare = 3 } },
	}),
	quest({
		Id = "W2",
		Name = "Halfway Hero",
		Desc = "Reach wave 50, 10 times",
		Goal = 10,
		Weekly = "Wave50",
		Reward = { Gold = 1500, Gems = 1500, Items = { TabletEpic = 1 } },
	}),
	quest({
		Id = "W3",
		Name = "Bug Season",
		Desc = "Defeat 15000 enemies",
		Goal = 15000,
		Weekly = "Kills",
		Reward = { Gold = 2500, Gems = 2000, Items = { TabletEpic = 2 } },
	}),
	quest({
		Id = "W4",
		Name = "Wave Eighty",
		Desc = "Reach wave 80, 10 times",
		Goal = 10,
		Weekly = "Wave80",
		Reward = { Gold = 4000, Gems = 2500, Items = { TabletEpic = 3 } },
	}),
	quest({
		Id = "W5",
		Name = "Century",
		Desc = "Reach wave 100, 5 times",
		Goal = 5,
		Weekly = "Wave100",
		Reward = { Gold = 5000, Gems = 3000, Items = { TabletLegendary = 1 } },
	}),
})

-- Claim-time surprise on top of the Reward: one roll per claim, never shown in the UI. DiePct / PotionPct are percents
-- (die checked first); DieRarity picks the random die, PotionSecs adds Roll or Tablet Potion time. Story quests have none.
local Bonus = table.freeze({
	Daily = table.freeze({ DiePct = 0.3, DieRarity = "Rare", PotionPct = 4, PotionSecs = 1800 }),
	Weekly = table.freeze({ DiePct = 1.5, DieRarity = "Epic", PotionPct = 12, PotionSecs = 3600 }),
})

local ById = {}
for _, q in List do
	ById[q.Id] = q
end

return table.freeze({ List = List, ById = table.freeze(ById), Bonus = Bonus })
