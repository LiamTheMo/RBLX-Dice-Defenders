-- Quest catalog (docs/_archive/MVP.md). Ids are never reused: they key saved claim flags.
--   Stat   = profile stat that drives progress (RunsPlayed, BestWave, TrialCleared, TutorialDone)
--   Daily  = true: progress is today's kill count (Daily.Kills), or Daily[Stat] (Runs, Wave30, Wave50: runs that reached that wave) and resets each UTC day
--   Weekly = "Kills" | "Runs": progress is this week's Weekly[counter]; resets each Monday 00:00 UTC
--   Reward = Rules/Rewards bundle paid once (once per day or week for Daily and Weekly) *tune*
local function quest(fields)
	table.freeze(fields.Reward)
	return table.freeze(fields)
end

local List = table.freeze({
	quest({
		Id = "S1",
		Name = "First Steps",
		Desc = "Finish the tutorial",
		Goal = 1,
		Stat = "TutorialDone", -- derived (Rules/Quests): the tutorial reached its Gift stage, was skipped, or never ran
		Reward = { Gold = 500, Gems = 500 }, -- the tutorial gift (Rules/Tutorial.GiftQuest)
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
		Desc = "Defeat 150 enemies today",
		Goal = 150,
		Daily = true,
		Reward = { Gold = 300, Gems = 300 },
	}),
	quest({
		Id = "D2",
		Name = "Exterminator",
		Desc = "Defeat 400 enemies today",
		Goal = 400,
		Daily = true,
		Reward = { Gold = 500, Gems = 500 },
	}),
	quest({
		Id = "D3",
		Name = "Swarm Breaker",
		Desc = "Defeat 800 enemies today",
		Goal = 800,
		Daily = true,
		Reward = { Gold = 800, Gems = 800 },
	}),
	quest({
		Id = "D4",
		Name = "Wave Thirty X3",
		Desc = "Reach wave 30 in 3 runs today",
		Goal = 3,
		Daily = true,
		Stat = "Wave30",
		Reward = { Gold = 1000, Gems = 1000 },
	}),
	quest({
		Id = "D5",
		Name = "Wave Fifty X5",
		Desc = "Reach wave 50 in 5 runs today",
		Goal = 5,
		Daily = true,
		Stat = "Wave50",
		Reward = { Gold = 2500, Gems = 1500 },
	}),
	quest({
		Id = "W1",
		Name = "Weed Out",
		Desc = "Defeat 1000 enemies this week",
		Goal = 1000,
		Weekly = "Kills",
		Reward = { Gold = 1000, Gems = 1000 },
	}),
	quest({
		Id = "W2",
		Name = "Regular",
		Desc = "Finish 10 runs this week",
		Goal = 10,
		Weekly = "Runs",
		Reward = { Gold = 1500, Gems = 1500 },
	}),
	quest({
		Id = "W3",
		Name = "Bug Season",
		Desc = "Defeat 4000 enemies this week",
		Goal = 4000,
		Weekly = "Kills",
		Reward = { Gold = 2500, Gems = 2500 },
	}),
	quest({
		Id = "W4",
		Name = "Exterminator Prime",
		Desc = "Defeat 8000 enemies this week",
		Goal = 8000,
		Weekly = "Kills",
		Reward = { Gold = 4000, Gems = 4000 },
	}),
	quest({
		Id = "W5",
		Name = "Dedicated",
		Desc = "Finish 25 runs this week",
		Goal = 25,
		Weekly = "Runs",
		Reward = { Gold = 5000, Gems = 3000 },
	}),
})

local ById = {}
for _, q in List do
	ById[q.Id] = q
end

return table.freeze({ List = List, ById = table.freeze(ById) })
