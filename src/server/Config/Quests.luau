-- Quest catalog (docs/QUESTS_V2.md). Ids are never reused: they key saved claim flags.
--   Guide = true: a Guidebook step (feature-teaching quest), listed in the Guide menu; Chapter = 1 (default) or 2 (Guidebook II)
--   GuideFinal = true: a Guidebook chapter's completion reward (Goal = that chapter's step count; claimed apart from the steps)
--   Stat  = profile stat that drives a Guide step (Rules/Quests Derived) or a retired Story quest
--   Period = "Daily" | "Weekly": a pool quest; progress is Daily.C[Counter] / Weekly.C[Counter] (Counters below), shown only while the
--            day's (week's) deterministic pick (Rules/Quests DailySet / WeeklySet) holds it. Group names its pool (Groups below)
--   Period = "Endless": always open and claimable again and again; progress is Endless.C[Counter], and a claim spends Goal of it
--   Chest = true: the Daily / Weekly Chest, claimable once Goal quests of the day's (week's) set are claimed (not all of them: a new
--            player cannot do Ranger, Infinite or Evolve quests yet)
--   Early = true: the group's stand-in for a player whose modes are still locked (Rules/Quests setFor); never part of the day's pick
--   At most four reward kinds a quest (the menu's reward cells fit four)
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
	group: string?,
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
		Group = group,
		Reward = reward,
	})
end
local function daily(slot, id, name, desc, counter, goal, reward)
	return pool("Daily", slot, id, name, desc, counter, goal, reward)
end
local function weekly(band, id, name, desc, counter, goal, reward)
	return pool("Weekly", band, id, name, desc, counter, goal, reward)
end
local function endless(id, name, desc, counter, goal, reward)
	return pool("Endless", nil, id, name, desc, counter, goal, reward)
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
		Id = "G3",
		Name = "Start a Game",
		Desc = "Play any Story stage",
		Goal = 1,
		Stat = "RunsPlayed",
		Guide = true,
		Reward = { Gold = 300, Gems = 50 },
	}),
	quest({
		Id = "G18",
		Name = "Merge Two Dice",
		Desc = "Merge two matching dice in a run",
		Goal = 1,
		Stat = "Merges",
		Guide = true,
		Reward = { Gold = 300, Gems = 50 },
	}),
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
		Id = "G19",
		Name = "Clear Stage 2",
		Desc = "Clear Rift Dungeon, Stage 2",
		Goal = 1,
		Stat = "SecondStage",
		Guide = true,
		-- fresh dice want a fight, not a menu: half the players left the guide where it asked for a shard here. The next step uses one,
		-- and day one has no sure source of them *tune*
		Reward = { Gold = 500, Gems = 150, Items = { TabletCommon = 3 } },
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
		Id = "G9",
		Name = "Claim a Quest",
		Desc = "Claim any quest reward",
		Goal = 1,
		Stat = "QuestsClaimed",
		Guide = true,
		Reward = { Gold = 700, Gems = 200 },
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
		Desc = "Claim any Dice quest",
		Goal = 1,
		Stat = "DiceQuestClaims",
		Guide = true,
		Chapter = 2,
		Reward = { Gold = 800, Gems = 250 },
	}),
	quest({
		Id = "G8",
		Name = "Reroll a Trait",
		Desc = "Reroll a die's trait",
		Goal = 1,
		Stat = "TraitRerolls",
		Guide = true,
		Chapter = 2,
		Reward = { Gold = 600, Gems = 150, TraitCrystals = 3 },
	}),
	quest({
		Id = "G10",
		Name = "Redeem ODYSSEY",
		Desc = "Redeem the code ODYSSEY",
		Goal = 1,
		Stat = "ReleaseRedeemed",
		Guide = true,
		Chapter = 2,
		Reward = { Gold = 1000, Gems = 300 },
	}),
	quest({
		Id = "GF2",
		Name = "Guidebook II Complete",
		Desc = "Claim every Chapter II step",
		Goal = 8,
		Stat = "GuideClaimed2",
		GuideFinal = true,
		Chapter = 2,
		Reward = { Gold = 5000, Gems = 2000, TraitCrystals = 20, RandomDie = "Legendary" },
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
	-- Dropped by the 2026-12-23 overhaul: any-mode wave quests (Infinite mode has its own slot and band now).
	retired("DA5"),
	retired("DC5"),
	retired("WS1"),
	retired("WS2"),
	-- Daily pool: one per slot is shown each UTC day. A Fight, B Build, C Story, D Dice, E Infinite, F Modes.
	daily("A", "DA1", "Pest Control", "Defeat 150 enemies", "Kills", 150, { Gold = 300, Gems = 150 }),
	daily("A", "DA2", "Exterminator", "Defeat 300 enemies", "Kills", 300, { Gold = 500, Gems = 200 }),
	daily("A", "DA6", "Horde Breaker", "Defeat 500 enemies", "Kills", 500, { Gold = 800, Gems = 250 }),
	daily("A", "DA3", "Boss Hunter", "Defeat 5 bosses", "BossKills", 5, { Gems = 200, Items = { TabletRare = 1 } }),
	daily("A", "DA7", "Giant Slayer", "Defeat 10 bosses", "BossKills", 10, { Gems = 250, TraitCrystals = 1 }),
	daily("B", "DB1", "Summon Rush", "Summon 60 dice", "Summons", 60, { Gold = 300, Gems = 150 }),
	daily("B", "DB5", "Summon Surge", "Summon 120 dice", "Summons", 120, { Gold = 500, Gems = 200 }),
	daily("B", "DB2", "Merge Frenzy", "Merge dice 25 times", "Merges", 25, { Gold = 300, Gems = 150 }),
	daily("B", "DB6", "Merge Mania", "Merge dice 60 times", "Merges", 60, { Gold = 500, Gems = 200 }),
	daily("B", "DB3", "Pip Five", "Reach pip 5 on 3 dice", "Pip5", 3, { Gems = 150, Items = { TabletRare = 1 } }),
	daily("B", "DB4", "Pip Seven", "Reach pip 7 on any die", "Pip7", 1, { Gems = 250, Items = { TabletRare = 2 } }),
	daily("C", "DC1", "Three Runs", "Finish 3 runs", "Runs", 3, { Gold = 400, Gems = 150 }),
	daily("C", "DC7", "Five Runs", "Finish 5 runs", "Runs", 5, { Gold = 600, Gems = 200 }),
	daily("C", "DC2", "Stage Clear", "Clear any stage", "StageClears", 1, { Gems = 150, Items = { TabletRare = 1 } }),
	daily("C", "DC3", "Double Clear", "Clear 2 stages", "StageClears", 2, { Gems = 200, Items = { TabletRare = 2 } }),
	daily("C", "DC8", "Stage Hopper", "Clear 4 stages", "StageClears", 4, { Gems = 300, Items = { TabletEpic = 1 } }),
	daily("D", "DD1", "Level Up", "Level up a die", "Upgrades", 1, { Gold = 400, Gems = 120 }),
	daily("D", "DD6", "Power Up", "Level up dice 3 times", "Upgrades", 3, { Gold = 800, Gems = 200 }),
	daily("D", "DD2", "Lucky Rolls", "Roll 3 dice", "Rolls", 3, { Gems = 150, TraitCrystals = 1 }),
	daily("D", "DD7", "Roll Party", "Roll 10 dice", "Rolls", 10, { Gems = 250, TraitCrystals = 2 }),
	daily("D", "DD4", "Trait Tinker", "Reroll a trait", "Rerolls", 1, { Gems = 120, TraitCrystals = 1 }),
	daily("D", "DD8", "Trait Hunter", "Reroll traits 5 times", "Rerolls", 5, { Gems = 200, TraitCrystals = 2 }),
	daily("D", "DD5", "Shard Spender", "Use 2 shards", "Shards", 2, { Gold = 400, Gems = 150 }),
	daily("E", "DE1", "Infinite Ten", "Reach wave 10 in Infinite", "InfWave10", 1, { Gold = 400, Gems = 200 }),
	daily(
		"E",
		"DE2",
		"Infinite Fifteen",
		"Reach wave 15 in Infinite",
		"InfWave15",
		1,
		{ Gems = 250, Items = { TabletRare = 2 } }
	),
	daily(
		"E",
		"DE3",
		"Infinite Twenty",
		"Reach wave 20 in Infinite",
		"InfWave20",
		1,
		{ Gems = 300, Items = { TabletEpic = 1 } }
	),
	daily("E", "DE4", "Infinite Climb", "Clear 30 waves in Infinite", "InfWaves", 30, { Gold = 600, Gems = 250 }),
	daily(
		"E",
		"DE5",
		"Infinite Marathon",
		"Clear 60 waves in Infinite",
		"InfWaves",
		60,
		{ Gems = 350, TraitCrystals = 2 }
	),
	daily(
		"F",
		"DF1",
		"Ranger Patrol",
		"Clear any Ranger level",
		"RangerClears",
		1,
		{ Gems = 300, Items = { EssenceViolet = 4 } }
	),
	daily(
		"F",
		"DC6",
		"Challenger",
		"Clear any Challenge",
		"ChallengeClears",
		1,
		{ Gems = 250, Items = { EssenceViolet = 4 } }
	),
	daily(
		"F",
		"DF2",
		"Double Challenge",
		"Clear 2 Challenges",
		"ChallengeClears",
		2,
		{ Gems = 350, TraitCrystals = 2 }
	),
	daily("F", "DD3", "Duel Win", "Win a duel against a player", "DuelWins", 1, { Gems = 200, TraitCrystals = 1 }),
	daily("F", "DC4", "Co-op Day", "Play 1 Co-op run", "CoopRuns", 1, { Gold = 400, Gems = 150 }),
	daily("F", "DA4", "Team Sweep", "Defeat 75 enemies in Co-op", "CoopKills", 75, { Gold = 500, Gems = 200 }),
	quest({
		Id = "DE0",
		Name = "Wave Rider",
		Desc = "Clear 25 waves in Story",
		Goal = 25,
		Counter = "StageWaves",
		Period = "Daily",
		Group = "E",
		Early = true,
		Reward = { Gold = 400, Gems = 150 },
	}),
	quest({
		Id = "DF0",
		Name = "Flawless",
		Desc = "Clear a stage with all 3 hearts",
		Goal = 1,
		Counter = "Flawless",
		Period = "Daily",
		Group = "F",
		Early = true,
		Reward = { Gems = 150, TraitCrystals = 1 },
	}),
	quest({
		Id = "DCH",
		Name = "Daily Chest",
		Desc = "Claim any 4 of today's quests",
		Goal = 4,
		Period = "Daily",
		Chest = true,
		Reward = { Gold = 1000, Gems = 400, TraitCrystals = 3, Items = { TabletEpic = 1 } },
	}),
	-- Weekly pool: one per band is shown each week (Monday 00:00 UTC).
	weekly(
		"Grind",
		"WG1",
		"Weed Out",
		"Defeat 1,500 enemies",
		"Kills",
		1500,
		{ Gold = 2500, Gems = 900, Items = { TabletRare = 3 } }
	),
	weekly(
		"Grind",
		"WG2",
		"Bug Season",
		"Defeat 4,000 enemies",
		"Kills",
		4000,
		{ Gold = 4000, Gems = 1400, Items = { TabletEpic = 2 } }
	),
	weekly("Grind", "WG3", "Run Marathon", "Finish 20 runs", "Runs", 20, { Gold = 3000, Gems = 1000 }),
	weekly(
		"Grind",
		"WS3",
		"Boss Bane",
		"Defeat 40 bosses",
		"BossKills",
		40,
		{ Gems = 1200, Items = { TabletEpic = 2 } }
	),
	weekly("Build", "WG4", "Summon Storm", "Summon 600 dice", "Summons", 600, { Gold = 3000, Gems = 1000 }),
	weekly("Build", "WB1", "Merge Marathon", "Merge dice 250 times", "Merges", 250, { Gold = 3000, Gems = 1000 }),
	weekly("Build", "WS4", "Pip Seven Club", "Reach pip 7 on 10 dice", "Pip7", 10, { Gems = 1200, TraitCrystals = 5 }),
	weekly(
		"Story",
		"WC1",
		"Stage Sweep",
		"Clear 6 stages",
		"StageClears",
		6,
		{ Gems = 1000, TraitCrystals = 3, Items = { TabletEpic = 1 } }
	),
	weekly(
		"Story",
		"WT1",
		"Stage Conqueror",
		"Clear 15 stages",
		"StageClears",
		15,
		{ Gems = 1500, TraitCrystals = 5, Items = { TabletEpic = 2 } }
	),
	weekly(
		"Infinite",
		"WI1",
		"Wave Twenty",
		"Reach wave 20 in Infinite, 3 times",
		"InfWave20",
		3,
		{ Gems = 1200, Items = { TabletEpic = 2 } }
	),
	weekly(
		"Infinite",
		"WI2",
		"Wave Thirty",
		"Reach wave 30 in Infinite",
		"InfWave30",
		1,
		{ Gems = 1500, TraitCrystals = 5, Items = { TabletLegendary = 1 } }
	),
	weekly(
		"Infinite",
		"WI3",
		"Endless Climb",
		"Clear 200 waves in Infinite",
		"InfWaves",
		200,
		{ Gold = 4000, Gems = 1300 }
	),
	weekly("Dice", "WC2", "Level Grinder", "Level up dice 8 times", "Upgrades", 8, { Gold = 3000, Gems = 900 }),
	weekly("Dice", "WC4", "Roll Week", "Roll 25 dice", "Rolls", 25, { Gems = 1200, TraitCrystals = 5 }),
	weekly("Dice", "WK1", "Trait Week", "Reroll traits 20 times", "Rerolls", 20, { Gems = 1000, TraitCrystals = 8 }),
	weekly("Dice", "WK2", "Evolution", "Evolve a die", "Evolves", 1, { Gems = 1500, Items = { EssencePrismatic = 1 } }),
	weekly(
		"Modes",
		"WM1",
		"Ranger Week",
		"Clear 5 Ranger levels",
		"RangerClears",
		5,
		{ Gems = 1500, Items = { EssenceViolet = 15, EssencePrismatic = 1 } }
	),
	weekly(
		"Modes",
		"WM2",
		"Challenge Week",
		"Clear 6 Challenges",
		"ChallengeClears",
		6,
		{ Gems = 1500, TraitCrystals = 5, Items = { EssenceViolet = 10 } }
	),
	weekly(
		"Modes",
		"WC3",
		"Duel Week",
		"Win 5 duels against players",
		"DuelWins",
		5,
		{ Gems = 1200, TraitCrystals = 5 }
	),
	weekly("Modes", "WM3", "Co-op Week", "Play 8 Co-op runs", "CoopRuns", 8, { Gold = 3000, Gems = 1200 }),
	quest({
		Id = "WCH",
		Name = "Weekly Chest",
		Desc = "Claim any 4 of this week's quests",
		Goal = 4,
		Period = "Weekly",
		Chest = true,
		Reward = { Gems = 2000, TraitCrystals = 10, RandomDie = "Epic", Items = { TabletLegendary = 1 } },
	}),
	-- Endless quests: always open; a claim spends the Goal from Endless.C[Counter] and the quest starts again, never already finished. One quest per counter.
	-- A quest never pays back more of a currency than its own action costs (50 rolls cost 5,000 Gems, 25 rerolls 25 Trait Crystals).
	endless("EN1", "Endless Hunt", "Defeat 500 enemies", "Kills", 500, { Gold = 500, Gems = 150 }),
	endless("EN2", "Boss Breaker", "Defeat 20 bosses", "BossKills", 20, { Gems = 200, Items = { TabletRare = 1 } }),
	endless("EN3", "Always Playing", "Finish 10 runs", "Runs", 10, { Gold = 600, Gems = 200 }),
	endless("EN4", "Stage Runner", "Clear 5 stages", "StageClears", 5, { Gems = 200, Items = { TabletRare = 1 } }),
	endless(
		"EN5",
		"Ranger Duty",
		"Clear 3 Ranger levels",
		"RangerClears",
		3,
		{ Gems = 300, Items = { EssenceViolet = 6 } }
	),
	endless("EN6", "Challenge Streak", "Clear 3 Challenges", "ChallengeClears", 3, { Gems = 300, TraitCrystals = 2 }),
	endless("EN7", "Wave Collector", "Clear 100 waves in Infinite", "InfWaves", 100, { Gold = 800, Gems = 300 }),
	endless("EN8", "Summoner", "Summon 250 dice", "Summons", 250, { Gold = 400, Gems = 150 }),
	endless("EN9", "Merger", "Merge dice 100 times", "Merges", 100, { Gold = 400, Gems = 150 }),
	endless("EN10", "Pip Perfection", "Reach pip 7 on 5 dice", "Pip7", 5, { Gems = 200, TraitCrystals = 1 }),
	endless("EN11", "High Roller", "Roll 50 dice", "Rolls", 50, { Gems = 400, TraitCrystals = 3 }),
	endless("EN12", "Trait Chaser", "Reroll traits 25 times", "Rerolls", 25, { Gems = 300, TraitCrystals = 3 }),
	endless("EN13", "Dice Trainer", "Level up dice 10 times", "Upgrades", 10, { Gold = 1000, Gems = 250 }),
	endless("EN14", "Evolver", "Evolve a die", "Evolves", 1, { Gems = 500, Items = { EssenceViolet = 10 } }),
	endless("EN15", "Shard User", "Use 10 shards", "Shards", 10, { Gold = 500, Gems = 150 }),
	endless("EN16", "Better Together", "Play 5 Co-op runs", "CoopRuns", 5, { Gold = 500, Gems = 200 }),
	endless("EN17", "Duelist", "Win 3 duels against players", "DuelWins", 3, { Gems = 200, TraitCrystals = 1 }),
})

-- Claim-time surprise on top of the Reward: one roll per claim, never shown in the UI. DiePct / PotionPct are percents
-- (die checked first); DieRarity picks the random die, PotionSecs adds Roll Potion time. Guide and Dice quests have none.
local Bonus = table.freeze({
	Daily = table.freeze({ DiePct = 0.3, DieRarity = "Rare", PotionPct = 4, PotionSecs = 1800 }),
	Weekly = table.freeze({ DiePct = 1.5, DieRarity = "Epic", PotionPct = 12, PotionSecs = 3600 }),
})

-- The pools of a day / week in the order they are shown: one quest of each.
local Groups = table.freeze({
	Daily = table.freeze({ "A", "B", "C", "D", "E", "F" }),
	Weekly = table.freeze({ "Grind", "Build", "Story", "Infinite", "Dice", "Modes" }),
})

-- A quest whose feature is locked is never shown; its id stays in ById.
local FEATURE = { ChallengeClears = "Challenges", RangerClears = "Ranger", Rerolls = "TraitReroll" }

-- The counters a quest reads (Daily.C / Weekly.C / Endless.C keys): Rules/Quests and the profile cleaner whitelist them.
local Counters = {}
for _, name in
	{
		"Kills",
		"Runs",
		"BossKills",
		"CoopKills",
		"CoopRuns",
		"InfWave10", -- Infinite runs that reached the wave
		"InfWave15",
		"InfWave20",
		"InfWave30",
		"InfWaves", -- waves cleared in Infinite mode, all runs together
		"StageWaves", -- waves cleared in stages (Story, Ranger, Challenge, raids), all runs together
		"Flawless", -- Story stages cleared with every heart
		"Summons",
		"Merges",
		"Pip5",
		"Pip7",
		"StageClears", -- Story stages and Ranger levels
		"RangerClears",
		"ChallengeClears",
		"Upgrades",
		"Rolls",
		"DuelWins",
		"Rerolls",
		"Shards",
		"Evolves",
	}
do
	Counters[name] = true
end

local ById, Pools, Endless, EndlessOf, Early = {}, {}, {}, {}, {}
for period, groups in Groups do
	Pools[period] = {}
	for _, group in groups do
		Pools[period][group] = {}
	end
end
for _, q in List do
	assert(ById[q.Id] == nil, "Config/Quests: duplicate id " .. q.Id)
	assert(q.Counter == nil or Counters[q.Counter], "Config/Quests: unknown counter " .. tostring(q.Counter))
	ById[q.Id] = q
	local feature = FEATURE[q.Counter or ""]
	if q.Early then
		Early[q.Group] = q
	elseif q.Counter and not (feature and FeatureLocks.IsLocked(feature)) then
		if q.Period == "Endless" then
			assert(EndlessOf[q.Counter] == nil, "Config/Quests: two endless quests spend " .. q.Counter)
			EndlessOf[q.Counter] = q
			table.insert(Endless, q)
		else
			table.insert(Pools[q.Period][q.Group], q)
		end
	end
end
for _, byGroup in Pools do
	for _, defs in byGroup do
		table.freeze(defs)
	end
	table.freeze(byGroup)
end
table.freeze(Pools)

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
	Groups = Groups,
	Pools = Pools,
	Endless = table.freeze(Endless), -- the open Endless quests, in order
	EndlessOf = table.freeze(EndlessOf), -- [counter] = its open Endless quest
	Early = table.freeze(Early), -- [Daily group] = its Early quest
	Counters = table.freeze(Counters),
	Gate = Gate,
})
