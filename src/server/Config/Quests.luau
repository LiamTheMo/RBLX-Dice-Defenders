-- Quest catalog (docs/QUESTS_V2.md). Ids are never reused: they key saved claim flags.
--   Guide = true: a Guidebook step (feature-teaching quest), listed in the Guide menu; Chapter = 1 (default) or 2 (Guidebook II)
--   GuideFinal = true: a Guidebook chapter's completion reward (Goal = that chapter's step count; claimed apart from the steps)
--   Stat  = profile stat that drives a Guide step (Rules/Quests Derived) or a retired Story quest
--   Period = "Daily" | "Weekly": a pool quest; progress is Daily.C[Counter] / Weekly.C[Counter] (Counters below), shown only while the
--            day's (week's) deterministic pick (Rules/Quests DailySet / WeeklySet) holds it. Slot (A-D) / Band names its pool
--   Chest = true: the Daily / Weekly Chest, claimable once every quest of the day's (week's) set is claimed
--   Retired = true: a removed quest. Its id stays here forever so saved flags never index nil; it is never shown or claimable
--   Reward = Rules/Rewards bundle paid once (+ RandomDie = rarity: one random die of it, drawn at claim; + Title = Shared/TitleDefs id:
--            an optional title hook, inert while the profile has no Titles.Granted) *tune*
-- Dice quests are not listed here: Shared/DiceQuestDefs generates them ("DQ_<die>_<slot>").
local FeatureLocks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks)

local function quest(fields)
	if fields.Reward.Items then
		table.freeze(fields.Reward.Items)
	end
	if fields.Reward.Dice then
		table.freeze(fields.Reward.Dice)
	end
	table.freeze(fields.Reward)
	return table.freeze(fields)
end

local function pool(
	period: string,
	group: string,
	id: string,
	name: string,
	desc: string,
	counter: string,
	goal: number,
	reward
)
	return quest({
		Id = id,
		Name = name,
		Desc = desc,
		Goal = goal,
		Counter = counter,
		Period = period,
		Slot = if period == "Daily" then group else nil,
		Band = if period == "Weekly" then group else nil,
		Reward = reward,
	})
end
local function daily(slot, id, name, desc, counter, goal, reward)
	return pool("Daily", slot, id, name, desc, counter, goal, reward)
end
local function weekly(band, id, name, desc, counter, goal, reward)
	return pool("Weekly", band, id, name, desc, counter, goal, reward)
end

-- A retired quest keeps its id (and, for the old Story quests, the condition and Reward the v23 migration pays once).
local function retired(id: string, stat: string?, goal: number?, reward)
	return quest({
		Id = id,
		Name = "Retired",
		Desc = "",
		Goal = goal or 0,
		Stat = stat,
		Retired = true,
		Reward = reward or {},
	})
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
		Desc = "Fill all 5 slots in the Dice menu",
		Goal = 5,
		Stat = "DiceEquipped",
		Guide = true,
		Reward = { Gold = 400, Gems = 100 },
	}),
	quest({
		Id = "G3",
		Name = "Start a Game",
		Desc = "Play any Story stage",
		Goal = 1,
		Stat = "RunsPlayed",
		Guide = true,
		Reward = { Gold = 300, Gems = 50 },
	}),
	quest({
		Id = "G5",
		Name = "Use a Shard",
		Desc = "Use a shard from the Items menu",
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
		Goal = 9,
		Stat = "GuideClaimed",
		GuideFinal = true,
		Reward = { Gold = 5000, Gems = 1000, TraitCrystals = 10, RandomDie = "Legendary" },
	}),
	quest({
		Id = "G12",
		Name = "Summon Spree",
		Desc = "Summon 20 dice in runs",
		Goal = 20,
		Stat = "Summons",
		Guide = true,
		Chapter = 2,
		Reward = { Gold = 300, Gems = 100 },
	}),
	quest({
		Id = "G13",
		Name = "Merge Master",
		Desc = "Merge dice 10 times",
		Goal = 10,
		Stat = "Merges",
		Guide = true,
		Chapter = 2,
		Reward = { Gold = 400, Gems = 100 },
	}),
	quest({
		Id = "G14",
		Name = "Pip Climber",
		Desc = "Reach pip 5 with a die",
		Goal = 5,
		Stat = "PeakPip",
		Guide = true,
		Chapter = 2,
		Reward = { Gold = 500, Gems = 150 },
	}),
	quest({
		Id = "G15",
		Name = "First Stage",
		Desc = "Clear Rift Dungeon, Stage 1",
		Goal = 1,
		Stat = "FirstStage",
		Guide = true,
		Chapter = 2,
		Reward = { Gold = 600, Gems = 200 },
	}),
	quest({
		Id = "G16",
		Name = "Level Three",
		Desc = "Level a die up to 3",
		Goal = 3,
		Stat = "TopDieLevel",
		Guide = true,
		Chapter = 2,
		Reward = { Gold = 600, Gems = 150, TraitCrystals = 2 },
	}),
	quest({
		Id = "G17",
		Name = "Dice Quest",
		Desc = "Claim a quest in the Dice tab of Quests",
		Goal = 1,
		Stat = "DiceQuestClaims",
		Guide = true,
		Chapter = 2,
		Reward = { Gold = 800, Gems = 250 },
	}),
	quest({
		Id = "GF2",
		Name = "Guidebook II Complete",
		Desc = "Claim every Chapter II step",
		Goal = 6,
		Stat = "GuideClaimed2",
		GuideFinal = true,
		Chapter = 2,
		Reward = { Gold = 3000, Gems = 600, TraitCrystals = 5, RandomDie = "Epic" },
	}),
	-- Retired Story quests (v23): the migration pays an unclaimed completed one once, then sets its flag.
	retired("S2", "BestWave", 5, { Gold = 300, Gems = 100 }),
	retired("S4", "BestWave", 15, { Gold = 500, Gems = 250 }),
	retired("S5", "BestWave", 30, { Gold = 1200, Gems = 500 }),
	retired("S6", "BestWave", 50, { Gold = 2500, Gems = 1500 }),
	retired("S7", "RunsPlayed", 25, { Gold = 1000, Gems = 1000 }),
	-- Retired fixed Daily / Weekly quests (their per-period flags simply expire).
	retired("D1"),
	retired("D2"),
	retired("D3"),
	retired("D4"),
	retired("D5"),
	retired("W1"),
	retired("W2"),
	retired("W3"),
	retired("W4"),
	retired("W5"),
	-- Daily pool (20): one per slot is shown each UTC day; Fight, Build, Explore, Care.
	daily("A", "DA1", "Pest Control", "Defeat 300 enemies", "Kills", 300, { Gold = 250, Gems = 60 }),
	daily("A", "DA2", "Exterminator", "Defeat 600 enemies", "Kills", 600, { Gold = 350, Gems = 80 }),
	daily("A", "DA3", "Boss Hunter", "Defeat 5 bosses", "BossKills", 5, { Gems = 80, Items = { TabletCommon = 1 } }),
	daily("A", "DA4", "Team Sweep", "Defeat 150 enemies in Co-op", "CoopKills", 150, { Gold = 300, Gems = 70 }),
	daily("A", "DA5", "Deep Runner", "Reach wave 10 in 3 runs", "Wave10", 3, { Gems = 90, Items = { TabletRare = 1 } }),
	daily("B", "DB1", "Summon Rush", "Summon 60 dice", "Summons", 60, { Gold = 250, Gems = 60 }),
	daily("B", "DB2", "Merge Frenzy", "Merge dice 25 times", "Merges", 25, { Gold = 300, Gems = 70 }),
	daily("B", "DB3", "Pip Five", "Reach pip 5 on any die", "Pip5", 1, { Gems = 70, Items = { TabletCommon = 1 } }),
	daily("B", "DB4", "Pip Seven", "Reach pip 7 on any die", "Pip7", 1, { Gems = 110, Items = { TabletRare = 1 } }),
	daily("B", "DB5", "Summon Surge", "Summon 120 dice", "Summons", 120, { Gold = 400, Gems = 90 }),
	daily("C", "DC1", "Three Runs", "Finish 3 runs", "Runs", 3, { Gold = 300, Gems = 70 }),
	daily("C", "DC2", "Stage Clear", "Clear any stage", "StageClears", 1, { Gems = 90, Items = { TabletRare = 1 } }),
	daily("C", "DC3", "Double Clear", "Clear 2 stages", "StageClears", 2, { Gems = 120, Items = { TabletEpic = 1 } }),
	daily("C", "DC4", "Co-op Day", "Play 1 Co-op run", "CoopRuns", 1, { Gold = 300, Gems = 70 }),
	daily(
		"C",
		"DC5",
		"Wave Twelve",
		"Reach wave 12 in a run",
		"Wave12",
		1,
		{ Gems = 80, Items = { TabletCommon = 1 } }
	),
	daily(
		"C",
		"DC6",
		"Challenger",
		"Clear any Challenge",
		"ChallengeClears",
		1,
		{ Gems = 100, TraitCrystals = 1, Items = { EssenceViolet = 4 } }
	),
	daily("D", "DD1", "Level Up", "Level up a die", "Upgrades", 1, { Gold = 300, Gems = 70 }),
	daily("D", "DD2", "Lucky Rolls", "Roll 3 dice", "Rolls", 3, { Gems = 80, TraitCrystals = 1 }),
	daily("D", "DD3", "Duel Win", "Win a duel against a player", "DuelWins", 1, { Gems = 90, TraitCrystals = 1 }),
	daily("D", "DD4", "Trait Tinker", "Reroll a trait", "Rerolls", 1, { Gems = 60, TraitCrystals = 1 }),
	daily("D", "DD5", "Shard Spender", "Use 2 shards", "Shards", 2, { Gold = 300, Gems = 60 }),
	quest({
		Id = "DCH",
		Name = "Daily Chest",
		Desc = "Claim all of today's quests",
		Goal = 4,
		Period = "Daily",
		Chest = true,
		Reward = { Gold = 150, Gems = 100, TraitCrystals = 2, Items = { TabletRare = 1 } },
	}),
	-- Weekly pool (12): one per band is shown each week (Monday 00:00 UTC); Grind, Skill, Collect.
	weekly(
		"Grind",
		"WG1",
		"Weed Out",
		"Defeat 3,000 enemies",
		"Kills",
		3000,
		{ Gold = 1500, Gems = 450, Items = { TabletRare = 3 } }
	),
	weekly(
		"Grind",
		"WG2",
		"Bug Season",
		"Defeat 8,000 enemies",
		"Kills",
		8000,
		{ Gold = 2500, Gems = 650, Items = { TabletEpic = 2 } }
	),
	weekly("Grind", "WG3", "Run Marathon", "Finish 20 runs", "Runs", 20, { Gold = 2000, Gems = 500 }),
	weekly("Grind", "WG4", "Summon Storm", "Summon 600 dice", "Summons", 600, { Gold = 2000, Gems = 500 }),
	weekly(
		"Skill",
		"WS1",
		"Wave Twenty",
		"Reach wave 20, 3 times",
		"Wave20",
		3,
		{ Gems = 600, Items = { TabletEpic = 2 } }
	),
	weekly(
		"Skill",
		"WS2",
		"Wave Thirty",
		"Reach wave 30 once",
		"Wave30",
		1,
		{ Gems = 700, TraitCrystals = 3, Items = { TabletLegendary = 1 } }
	),
	weekly(
		"Skill",
		"WS3",
		"Boss Bane",
		"Defeat 40 bosses",
		"BossKills",
		40,
		{ Gems = 600, Items = { TabletEpic = 2 } }
	),
	weekly("Skill", "WS4", "Pip Seven Club", "Reach pip 7 on 10 dice", "Pip7", 10, { Gems = 600, TraitCrystals = 3 }),
	weekly(
		"Collect",
		"WC1",
		"Stage Sweep",
		"Clear 6 stages",
		"StageClears",
		6,
		{ Gems = 600, TraitCrystals = 3, Items = { TabletEpic = 1 } }
	),
	weekly(
		"Collect",
		"WC2",
		"Level Grinder",
		"Level up dice 8 times",
		"Upgrades",
		8,
		{ Gems = 500, TraitCrystals = 3 }
	),
	weekly(
		"Collect",
		"WC3",
		"Duel Week",
		"Win 5 duels against players",
		"DuelWins",
		5,
		{ Gems = 600, TraitCrystals = 5 }
	),
	weekly("Collect", "WC4", "Roll Week", "Roll 25 dice", "Rolls", 25, { Gems = 700, TraitCrystals = 5 }),
	quest({
		Id = "WCH",
		Name = "Weekly Chest",
		Desc = "Claim all of this week's quests",
		Goal = 3,
		Period = "Weekly",
		Chest = true,
		Reward = { Gold = 750, Gems = 500, TraitCrystals = 5, Items = { TabletLegendary = 1 } },
	}),
})

-- Claim-time surprise on top of the Reward: one roll per claim, never shown in the UI. DiePct / PotionPct are percents
-- (die checked first); DieRarity picks the random die, PotionSecs adds Roll or Shard Potion time. Guide and Dice quests have none.
local Bonus = table.freeze({
	Daily = table.freeze({ DiePct = 0.3, DieRarity = "Rare", PotionPct = 4, PotionSecs = 1800 }),
	Weekly = table.freeze({ DiePct = 1.5, DieRarity = "Epic", PotionPct = 12, PotionSecs = 3600 }),
})

local ById = {}
local Pools = { Daily = { A = {}, B = {}, C = {}, D = {} }, Weekly = { Grind = {}, Skill = {}, Collect = {} } }
for _, q in List do
	assert(ById[q.Id] == nil, "Config/Quests: duplicate id " .. q.Id)
	ById[q.Id] = q
	-- a locked feature's quest is never picked (it would also hold the Daily Chest shut); its id stays in ById
	local shut = q.Counter == "ChallengeClears" and FeatureLocks.Definitions.Challenges.Locked
	if q.Period and not q.Chest and not shut then
		table.insert(Pools[q.Period][q.Slot or q.Band], q)
	end
end
for _, byGroup in Pools do
	for _, defs in byGroup do
		table.freeze(defs)
	end
	table.freeze(byGroup)
end
table.freeze(Pools)

-- The counters a Daily / Weekly quest reads (Daily.C / Weekly.C keys): Rules/Quests.Bump and the profile cleaner whitelist them.
local Counters = {}
for _, name in
	{
		"Kills",
		"Runs",
		"BossKills",
		"CoopKills",
		"CoopRuns",
		"Wave10",
		"Wave12",
		"Wave20",
		"Wave30",
		"Summons",
		"Merges",
		"Pip5",
		"Pip7",
		"StageClears",
		"Upgrades",
		"Rolls",
		"DuelWins",
		"Rerolls",
		"Shards",
		"Evolves",
		"ChallengeClears",
	}
do
	Counters[name] = true
end
for _, q in List do
	assert(q.Counter == nil or Counters[q.Counter], "Config/Quests: unknown counter " .. tostring(q.Counter))
end

-- Anti-exploit gates (docs/QUESTS_V2.md 6.3): a run feeds quests only when waves >= MinWaves, the seat summoned >= MinSummons dice and
-- merged >= MinMerges times, and fewer than MaxRunsPerDay runs already counted today. Caps are per run.
local Gate = table.freeze({
	MinWaves = 5,
	MinSummons = 8,
	MinMerges = 1,
	MaxRunsPerDay = 12,
	Caps = table.freeze({ Kills = 20000, BossKills = 60 }),
})

return table.freeze({
	List = List,
	ById = table.freeze(ById),
	Bonus = Bonus,
	Pools = Pools,
	Counters = table.freeze(Counters),
	Gate = Gate,
})
