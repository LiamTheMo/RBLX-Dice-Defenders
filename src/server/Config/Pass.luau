-- The Odyssey Pass, the battle pass of Legends of Uruk (docs/EVENT_URUK.md). Every number is *tune*. Server-only: clients see the Catalog
-- projection. A level is XpPerLevel pass XP and level 1 is there from the start. Free is every player's row, Paid the Premium one.
-- Rewards are fixed on purpose: a random die in a row that is sold for Robux would be a paid random item. The only die is
-- Tiamat (owner, 2026-12-30: no regular dice in the pass); every fifth level is a bigger prize of something else.
local Rewards = require(script.Parent.Parent.Rules.Rewards)

local Pass = {}

Pass.Season = "Uruk" -- a save of another season starts again at level 1 (Rules/Pass.Clean)
Pass.Lock = "EventUruk" -- Shared/FeatureLocks
Pass.EndsAt = 1801090800 -- 28 days after the event opens: Wed 2027-01-27 17:00 UTC-6. XP stops here, claims do not
Pass.XpPerLevel = 1000
-- { least, most }: a random amount each time (owner, 2026-12-30: about half of what it was; the level price stays, so nobody loses a level).
-- Each cleared wave of a counted run (Rules/Quests.RunCounts), by mode (State.RunKind, plus Odyssey) and for Story by world; one roll for the
-- whole run. Owner, 2026-12-31: the longer a mode takes, the more it gives; a Story stage a strong deck clears in seconds gives next to nothing.
-- A raid or Odyssey boss counts as Stages.FightWaves waves. Every number is mine and *tune*.
Pass.WaveXp = {
	Story = { { 1, 2 }, { 2, 3 }, { 2, 4 }, { 3, 5 } },
	Ranger = { 3, 5 },
	Challenge = { 4, 6 },
	Infinite = { 5, 8 },
	Raid = { 10, 16 },
	Odyssey = { 14, 22 },
}
Pass.WinWaves = 5 -- a clear counts as that many waves more
Pass.MaxPerMinute = 60 -- of real play: no run gives more, however fast it was beaten
Pass.QuestXp = { Daily = { 80, 120 }, Weekly = { 400, 600 } } -- a claimed quest of that period
Pass.SkipLevels = 10 -- what one "Skip 10 levels" adds
-- The charge is made good when there is nothing left to give (two prompts, a second device).
Pass.OwnedGems = 20000 -- Premium bought twice
Pass.SpareGems = 2000 -- each skipped level past the last one

local function lapis(n: number)
	return { Lapis = n }
end
local function gems(n: number)
	return { Gems = n }
end
local function gold(n: number)
	return { Gold = n }
end
local function crystals(n: number)
	return { TraitCrystals = n }
end
local function item(id: string, n: number)
	return { Items = { [id] = n } }
end

-- { Free, Paid } per level.
Pass.Levels = {
	{ lapis(40), lapis(300) }, -- Premium starts with fifteen rolls on the event banner
	{ gems(250), lapis(100) },
	{ gold(1000), gems(500) },
	{ crystals(3), item("PotionRoll", 1) },
	{ lapis(80), crystals(10) },
	{ lapis(40), gold(3000) },
	{ item("PotionRoll", 1), lapis(100) },
	{ item("TabletEpic", 3), item("TabletLegendary", 2) },
	{ gems(300), gems(750) },
	{ item("PotionSuper", 1), item("TabletMythic", 2) },
	{ lapis(60), lapis(120) },
	{ gold(2000), gold(5000) },
	{ gems(400), gems(1000) },
	{ crystals(5), item("PotionRoll", 2) },
	{ lapis(100), item("PotionSuper", 2) },
	{ lapis(60), lapis(120) },
	{ item("PotionRoll", 1), crystals(15) },
	{ item("TabletLegendary", 2), item("TabletMythic", 1) },
	{ gems(500), gems(1250) },
	{ item("TabletMythic", 1), lapis(400) },
	{ lapis(80), lapis(150) },
	{ gold(3000), gold(7500) },
	{ gems(600), gems(1500) },
	{ crystals(5), item("PotionSuper", 1) },
	{ lapis(150), item("TabletSecret", 1) },
	{ lapis(80), lapis(150) },
	{ item("PotionRoll", 1), crystals(20) },
	{ item("TabletLegendary", 3), item("TabletMythic", 2) },
	{ gems(700), gems(1750) },
	{ crystals(10), lapis(400) },
	{ lapis(100), lapis(200) },
	{ gold(4000), gold(10000) },
	{ gems(800), gems(2000) },
	{ crystals(8), item("PotionSuper", 1) },
	{ lapis(150), item("TabletMythic", 3) },
	{ lapis(100), lapis(200) },
	{ item("PotionSuper", 1), crystals(25) },
	{ item("TabletMythic", 1), item("TabletMythic", 3) },
	{ gems(900), gems(2250) },
	{ item("PotionSuper", 2), lapis(500) },
	{ lapis(120), lapis(250) },
	{ gold(5000), gold(15000) },
	{ gems(1000), gems(2500) },
	{ crystals(10), item("RelicS12", 2) },
	{ lapis(200), item("TabletSecret", 1) },
	{ lapis(150), lapis(300) },
	{ item("PotionSuper", 1), crystals(30) },
	{ item("TabletMythic", 2), item("RelicS12", 4) },
	{ gems(1500), gems(3000) },
	{ { Dice = { S12 = 1 } }, { Dice = { S12 = 2 }, Shiny = { S12 = true } } }, -- Tiamat; Premium: her Shiny look and two copies
}

for level, row in Pass.Levels do
	for _, bundle in row do
		assert(Rewards.Valid(bundle), "Pass: bad reward at level " .. level)
	end
	table.freeze(row)
end
table.freeze(Pass.Levels)

return table.freeze(Pass)
