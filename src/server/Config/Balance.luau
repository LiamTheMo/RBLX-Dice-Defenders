-- All tunable numbers (docs/GDD.md). Server-only; clients never see this module.
local Balance = {}

Balance.BoardCells = 15 -- 5 x 3, row-major
Balance.MaxPlots = 10 -- matches one server runs at once (20 players: a Solo takes 1, a Co-op or Duel 2); more go to a fresh server
Balance.StartMP = 100 -- exactly four summons: 10 + 20 + 30 + 40
Balance.StartLives = 3
Balance.TrialWave = 10 -- clearing this wave counts as a Trial clear (the run itself is endless)
Balance.MaxAlive = 90
Balance.FirstWaveDelay = 4 -- seconds after Start
Balance.WaveGap = 4 -- seconds after a wave is cleared
Balance.FirstMergeWait = 30 -- *tune*: a new player's first wave waits this long for the first merge (Match.HoldFirstWave)
Balance.LentDie = "L08" -- a new player's first game (Stage 1, alone) is played with this die in the last slot; Daily Day 2 gives it to them for good
Balance.ShowBossAt = 0.5 -- in Stage 1 (alone) a boss keeps this share of its health until its first ability has played (bots: it died in 2 s, unseen)
Balance.CastLesson = { After = 1.2, Wait = 12, BossAt = 0.9 } -- its star: this long after the first boss appears the match stands still for the
-- press (at most Wait seconds, then it casts by itself); until then the boss keeps BossAt of its health, so the ability is what hurts him
Balance.CastMoment = 1.2 -- *tune*: real seconds the whole match stands still when a player alone presses a star, so the ability is seen
Balance.BossIntro = 2 -- *tune*: real seconds before a wave boss walks in, for his banner (the players' setting bossIntro)
Balance.SendWaveMp = 20 -- MP each player gets for sending the next wave early (Match.TrySend): what one early mob pays (*tune*)
-- Attacks one die may fire per Match.Step. A Step covers at most MaxStep s, so this must be at least
-- MaxStep x the fastest die (highest rate x 7 pips x (1 + AuraCap)); Needle 1.75 x 7 x 1.3 x 0.25 s = 4.0. Spec-checked.
Balance.MaxAttacksPerTick = 8
Balance.MaxStep = 0.25 -- largest dt Match.Step simulates at once
Balance.TickHz = 10

-- Attacks per second = Dice rate x PipRate[pip] (each pip is its own shooter); per-hit damage has no pip term (*tune*).
Balance.PipRate = table.freeze({ 1, 2, 3, 4, 5, 6, 7 })
-- Damage per hit by pip (Solo, Co-op, raids; a Duel has none). With PipRate every merge at least doubles a die's damage, so one merged
-- die beats the two it was made of: pip x this = 1, 2.2, 4.8, 10, 20, 40.2, 80.5 (*tune*, kits.spec holds the rule).
Balance.PipDamage = table.freeze({ 1, 1.1, 1.6, 2.5, 4, 6.7, 11.5 })
-- Enemy walking speed outside Duels, x Config/Enemies (*tune*). Owner, 2026-12-26: twice what it was, 1x should feel like 2x did.
Balance.PveSpeed = table.freeze({ Grunt = 1.2, Runner = 1.2, Brute = 1.2, Boss = 1.6 })
-- Most attack-speed bonus (fraction) one die receives from adjacent aura dice combined (Dice `aura`) (*tune*).
Balance.AuraCap = 0.30
-- Account-wide crit (every die, every player): Chance is a percent per shot; Damage the starter multiplier (a crit hits for
-- 2x) before the crit damage earned from die levels (Upgrade.CritBonus). Astral's Singularity keeps its own, higher chance.
Balance.Crit = table.freeze({ Chance = 3, Damage = 2 })
-- Seconds a new enemy cannot be hit: just its pop-in (EnemyView EXPAND_TIME 0.25), so the player sees it and the dice fire at once
-- (owner, 2026-12-28: as short as it can be; *tune*).
Balance.SpawnGrace = 0.3
-- No enemy can be held for good: one that needs more than HoldLimit seconds to get HoldStep further along the route than it has ever
-- been cannot be frozen, stunned or pulled back until it got there (slows still work). Each time, its next stretch is twice as long (*tune*).
Balance.HoldStep = 12.4 -- balance studs, a tenth of the route
Balance.HoldLimit = 20
Balance.BossHoldLimit = 30 -- bosses walk at half speed and stand still while they cast

Balance.DuelMinLevel = 1 -- account level that unlocks 1v1 (FIND MATCH); 1 = open from the start (was 3: a drop-off at the Guidebook's 1v1 step)

Balance.SummonCost = table.freeze({ base = 10, step = 10 }) -- MP: base + step * summons so far
-- Run reward (*tune*): per wave cleared.
-- Gold per wave follows the gem schedule (Formulas.WaveGold = WaveGems x GoldPerGem, so mini-boss and boss waves pay more).
Balance.Reward = table.freeze({ xpPerWave = 10 })
-- Infinite runs pay the per-wave formula x this (*tune*): Infinite enemies have Stages.InfiniteHpMul x HP, so a run reaches fewer waves.
Balance.InfiniteMul = table.freeze({ Gold = 2.2, Gems = 2.2, Xp = 1.7 })
Balance.GoldPerGem = 1.5 -- gold per gem of a wave: slightly more than the gems
-- Shard drops (*tune*): every cleared wave rolls each shard once. Chance in percent = StartPct at wave From, plus PerWavePct
-- for each wave after it, capped at MaxPct; 0 before From. Mythic is ~0.1% a wave at wave 100.
local function drop(item, from, startPct, perWavePct, maxPct)
	return table.freeze({ Item = item, From = from, StartPct = startPct, PerWavePct = perWavePct, MaxPct = maxPct })
end
-- Boss dice (docs/DICE_ROSTER_V3.md S04): the Secret Sanguine drops from World 1's Crimson Knight boss only (its ability variant is "CourtJester";
-- World 1 normal runs only: Hard worlds and stages roll no boss dice, Match.rollSeatDrop). Killing that boss on a cleared wave can drop its die (rolled per
-- seat at spawn), from the first boss on, with this chance in percent: StartPct up to wave From, then plus PerWavePct per wave after it, capped at
-- MaxPct (a secret rate: at most 1%). Only released dice drop (Quests.BossDieDrop). Never in a roll pool or banner (Config/Roll, Rules/Shop).
Balance.BossDieDrop = table.freeze({ From = 1, StartPct = 0.025, PerWavePct = 0.025, MaxPct = 1 })
-- { [bossVariant] = dieId }: it drops only in the die's own world (Config/Dice `world`), as World 4 reuses World 2's variant ids.
Balance.BossDice = table.freeze({ CourtJester = "S04", IceDragon = "S07" })
-- Dice no roll, banner, bundle or random reward ever gives: the boss drops above and the raid drops (Config/Raids names their chances).
Balance.RaidDice = table.freeze({ "L09", "L10", "L12", "L13", "M07", "M09", "S05", "S06" })
-- Legends of Uruk (docs/EVENT_URUK.md): Banner = only in the event pool of Config/Roll, Drops = only from its two modes, Pass = only from the Odyssey Pass.
Balance.EventDice = table.freeze({
	Banner = table.freeze({ "C21", "C22", "R17", "R18", "E13", "E14", "L14", "L15", "M10", "M11", "S08" }),
	Drops = table.freeze({ "S09", "S10", "S11" }),
	Pass = table.freeze({ "S12" }),
})
Balance.DropOnly = {} -- [dieId] = true
local EVENT_DICE = Balance.EventDice
for _, list in { Balance.BossDice, Balance.RaidDice, EVENT_DICE.Banner, EVENT_DICE.Drops, EVENT_DICE.Pass } :: { any } do
	for _, id in list do
		Balance.DropOnly[id] = true
	end
end
table.freeze(Balance.DropOnly)
-- What a plain wave pays in each world (owner numbers): Gold and Gems; brute and boss waves, stages, Challenges and Ranger scale by the
-- same ratio to World 1 (Formulas.WorldMul). CrystalPct = percent chance of Trait Crystals per cleared Infinite wave.
Balance.WorldPay = table.freeze({
	table.freeze({ Gold = 15, Gems = 10, CrystalPct = 0 }), -- the base: equals WaveGems[1].wave and x GoldPerGem (spec-checked)
	table.freeze({ Gold = 20, Gems = 15, CrystalPct = 0.5 }),
	table.freeze({ Gold = 25, Gems = 20, CrystalPct = 0.75 }),
	table.freeze({ Gold = 30, Gems = 25, CrystalPct = 0.75 }), -- the event world
})
-- Enemy HP of each world's Story (*tune*): Config/Stages multiplies it by the stage's own 1 to 5. The step between worlds shrinks (x4, x3.75, x3.6)
-- and a world's stage 1 is easier than the last stage of the world before it. Bots (2026-12-30), 20 waves: one Legendary and Epics finish World 3,
-- Legendaries get to stage 2 or 3 of World 4 and Mythics finish it.
Balance.WorldHpMul = table.freeze({ 0.5, 2, 7.5, 27 })
-- Infinite, Ranger and Challenges keep a ladder of their own: enemy HP of each world over World 1's.
Balance.HardWorldMul = table.freeze({ 1, 4, 10, 24 })
-- Worlds 2-4: harder and richer. Enemy HP: WorldHpMul, Xp and shard drop chances x RewardMul (Gold and Gems: WorldPay);
-- no boss dice; a crystal drop is CrystalMin..CrystalMax Trait Crystals. Closed to players for now:
-- only admins can pick it while the World2 feature lock is enabled. World 2 waves never raise BestWave. *tune*
Balance.World2 = table.freeze({
	RewardMul = 2.0,
	CrystalMin = 1,
	CrystalMax = 2,
})
Balance.Tap = require(game:GetService("ReplicatedStorage").Shared.TapConfig)
Balance.IcicleGems = 2500 -- weapons are gone: what an owned Icicle pays, once (ProfileSchema v24)
Balance.TabletDrops = table.freeze({
	drop("TabletCommon", 1, 4, 0.2, 30),
	drop("TabletRare", 5, 1, 0.1, 12),
	drop("TabletEpic", 10, 0.4, 0.05, 6),
	drop("TabletLegendary", 20, 0.15, 0.005, 3),
	drop("TabletMythic", 50, 0.03, 0.0014, 2),
	drop("TabletSecret", 100, 0.01, 0.0005, 1),
})
-- Exclusive Shards (owner, 2026-12-30): only event modes drop them, this chance on every clear, so each new event lets players level the Exclusive
-- dice of the older ones.
Balance.ExclusiveShardChance = 0.05
-- Gems per wave cleared: Random Dice co-op's card schedule x10 (a gem is worth a tenth of a card). By wave number:
-- up to 35 a plain wave pays 1 card, a mini-boss wave (w % 5 == 3) 2, a boss wave (w % 5 == 0) 3; from 36 there are no plain
-- waves: even = mini-boss, odd = boss (2 / 6 cards). The first band whose maxWave >= w; `brute` = mini-boss wave.
-- Formulas.WaveGems then multiplies by the Challenge Tier's GemMul (owner: the cards become gems, 10 gems per card).
Balance.GemsPerCard = 10
Balance.WaveGems = table.freeze({
	table.freeze({ maxWave = 35, wave = 10, brute = 20, boss = 30 }),
	table.freeze({ maxWave = math.huge, wave = 0, brute = 20, boss = 60 }),
})
-- Challenge Tiers: `from` is the first wave of the tier. GemMul is the owner's (1, 2, 3, 4, 5). The owner gave no numbers for
-- the monster HP / movement speed jump or the shorter boss skill cooldowns, so those factors are neutral 1.0: TODO-owner.
-- Nothing reads HpMul / SpeedMul / CooldownMul yet.
Balance.ChallengeTiers = table.freeze({
	table.freeze({ from = 1, GemMul = 1, HpMul = 1.0, SpeedMul = 1.0, CooldownMul = 1.0 }),
	table.freeze({ from = 112, GemMul = 2, HpMul = 1.0, SpeedMul = 1.0, CooldownMul = 1.0 }), -- Tier 1 (112-499)
	table.freeze({ from = 500, GemMul = 3, HpMul = 1.0, SpeedMul = 1.0, CooldownMul = 1.0 }), -- Tier 2 (500-1000)
	table.freeze({ from = 1001, GemMul = 4, HpMul = 1.0, SpeedMul = 1.0, CooldownMul = 1.0 }), -- Tier 3 (1001-1500)
	table.freeze({ from = 1501, GemMul = 5, HpMul = 1.0, SpeedMul = 1.0, CooldownMul = 1.0 }), -- Max tier (1501+)
})
-- Duo Merge (Co-op): both players merge within Window seconds and every enemy loses this share of its full health. *tune*
Balance.DuoMerge = table.freeze({ Window = 8, Cooldown = 10, Mob = 0.12, Brute = 0.06, Boss = 0.03, RaidBoss = 0.004 })
-- Merge Streak (every mode but the 1v1): Goal merges, each within Window seconds of the last, set off one blast that takes this share of every
-- enemy's full health. The next streak starts empty; Cooldown = the shortest time between two blasts of one player. *tune*
Balance.MergeStreak = table.freeze({
	Goal = 5,
	Window = 4,
	Cooldown = 10,
	Mob = 0.15,
	Brute = 0.08,
	Boss = 0.04,
	RaidBoss = 0.005,
})
Balance.TaintMul = 0.5 -- damage of a die the black water touched, until it is merged (Rules/RaidPlay Flood). *tune*
Balance.CoopFriendGemBonus = 0.15 -- extra run gems when the two Co-op players are Roblox friends
Balance.VipGemBonus = 0.10 -- extra run gems for a VIP pass holder; additive with the friend bonus (together +25%)
Balance.PremiumGemBonus = 0.10 -- extra run gems for a Roblox Premium member (player.MembershipType); additive with the others
Balance.MaxRunWaves = 5000 -- anti-abuse cap on the waves a run may report (Quests.SettleRun)

-- Kill MP (*tune*): the first band whose maxWave >= w; Brute pays x5, Boss x10.
Balance.KillMp = table.freeze({
	table.freeze({ maxWave = 5, mp = 10 }),
	table.freeze({ maxWave = 10, mp = 20 }),
	table.freeze({ maxWave = 15, mp = 30 }),
	table.freeze({ maxWave = 20, mp = 40 }),
	table.freeze({ maxWave = math.huge, mp = 50 }),
})
Balance.PveMobMpMul = 2 -- Solo / Co-op waves have half the mobs of the model's doubled ones (CoopWaves.CountMul): each pays double
Balance.BruteMpMul = 5
Balance.BossMpMul = 10

-- 1v1 Duel (docs/DICE_RATING.md sections 4 and 9): no wave cap and no draws; it ends at 0 lives or a surrender/forfeit.
-- Scaling from Random Dice PvP (docs/DICE_RATING.md): a boss ends every wave with HP BossPerRound x wave + AbsorbShare x the
-- lane's remaining mob HP (the boss absorbs them); from DeathWave mobs get tougher and faster; from BerserkWave a kill pays a
-- fixed BerserkMp and the boss is faster. (25000 x round was the owner's Random Dice spec; 40000 in docs/DICE_REBALANCE_PROPOSAL.md; now 20000; the 40 s floor is the spec).
Balance.Duel = table.freeze({
	MinWavesForRewards = 3,
	BossPerRound = 20000,
	AbsorbShare = 0.5,
	-- A new player's first dice cannot hurt a full-size boss: waves 1 to 8 scale the boss HP by this (wave 1 = 1600 HP, wave 2 = 6400,
	-- wave 3 = 18000 ...); from wave 9 it is the full BossPerRound curve. (*tune*)
	BossEarlyMul = table.freeze({ 0.04, 0.08, 0.15, 0.25, 0.4, 0.55, 0.7, 0.85 }),
	-- Deck power scaling (Formulas.DuelPower): a duel's HP is multiplied by (mean deck power of both seats / PowerRef) ^ PowerExp,
	-- held to PowerCap, so a Legendary mirror lasts about as long as a Common one. Power = base x shots x rate per pip (Dice.luau).
	PowerRef = 150, -- the starter Commons and below read as x1 (*tune*)
	PowerExp = 0.75, -- boss HP exponent (*tune*)
	MobExp = 1.0, -- regular mob HP exponent (*tune*)
	MobHpMul = 2.5, -- flat extra on every regular mob at Common power; mobs then scale linearly with deck power (*tune*)
	PowerCap = 200, -- *tune*
	BossRampWave = 4, -- past this wave each wave adds BossRampPerWave to the boss HP multiplier (*tune*: keeps early bosses fair, ends long games)
	BossGrowth = 1.12, -- past BossRampWave the boss HP is multiplied by this each wave (exponential, so strong decks cannot stall forever)
	-- Round timer: 90 s, 10 s shorter each wave, floor 40 s (*tune*). The boss comes when the timer runs out, once the mobs have
	-- spawned; mobs still alive then are absorbed into it.
	RoundStart = 90,
	RoundStep = 10,
	RoundMin = 40,
	DeathWave = 7,
	DeathHpGrowth = 1.08, -- from DeathWave mob HP is multiplied by this each wave (exponential)
	DeathSpeedPerWave = 0.03,
	BerserkWave = 11,
	KillMpPerWave = 10, -- kill SP = min(BerserkMp, this x wave) (owner spec)
	BerserkMp = 110, -- the SP cap
	BossKillMul = 2, -- a boss pays this x the wave's regular-kill SP (max 220); Co-op keeps Balance.BossMpMul
	BerserkBossSpeed = 1.25,
}) -- a forfeit or surrender before this many cleared waves pays the winner nothing (win-trading guard, *tune*)

-- Duel rewards (same Rewards path as Solo/Co-op): each player rolls Xp, Gems and Gold in the winner's or loser's range {min, max}
-- (seeded by the match, so a run always pays the same). The Gold is added to Rating's streak Gold. A bot match multiplies Xp and
-- Gems by BotFactor (Gold by the goldFactor of DuelSettle.Run). An early forfeit pays none of the three. *tune*
local function range(lo: number, hi: number)
	return table.freeze({ lo, hi })
end
Balance.DuelReward = table.freeze({
	Win = table.freeze({ Xp = range(25, 45), Gems = range(100, 250), Gold = range(300, 600) }),
	Loss = table.freeze({ Xp = range(8, 18), Gems = range(20, 50), Gold = range(50, 150) }),
	BotFactor = 0.5,
})

-- Net: token buckets per player and remote, and the hard-violation kick.
Balance.Remotes = table.freeze({
	Start = table.freeze({ rate = 1, burst = 2 }),
	PartyAction = table.freeze({ rate = 2, burst = 6 }), -- *tune* (Join / Search can cost MemoryStore calls)
	QueueDuel = table.freeze({ rate = 1, burst = 3 }), -- *tune* (each call can cost a MemoryStore write)
	SetSpeed = table.freeze({ rate = 1, burst = 3 }), -- *tune*
	Tap = table.freeze({ rate = 12, burst = 15 }), -- *tune* (the cooldown itself is in Match.Tap)
	Surrender = table.freeze({ rate = 1, burst = 2 }), -- *tune*
	LeaveDuel = table.freeze({ rate = 1, burst = 2 }), -- *tune*
	PickRule = table.freeze({ rate = 2, burst = 4 }), -- *tune*
	SendWave = table.freeze({ rate = 2, burst = 4 }), -- *tune*
	TurnBoard = table.freeze({ rate = 2, burst = 4 }), -- *tune* (the reload itself is in RaidTravel.Turn)
	Summon = table.freeze({ rate = 10, burst = 12 }),
	Merge = table.freeze({ rate = 10, burst = 12 }),
	EquipDeck = table.freeze({ rate = 10, burst = 12 }),
	TeamAction = table.freeze({ rate = 10, burst = 12 }),
	ClaimQuest = table.freeze({ rate = 10, burst = 12 }),
	ClaimQuests = table.freeze({ rate = 1, burst = 3 }),
	RedeemCode = table.freeze({ rate = 1, burst = 3 }),
	ClaimBoardRewards = table.freeze({ rate = 1, burst = 3 }),
	ClaimCommunity = table.freeze({ rate = 1, burst = 3 }),
	Afk = table.freeze({ rate = 0.2, burst = 3 }), -- each one can reserve a server
	SetWorld = table.freeze({ rate = 2, burst = 4 }),
	StartChallenge = table.freeze({ rate = 1, burst = 3 }),
	StartRaid = table.freeze({ rate = 1, burst = 3 }),
	StartRanger = table.freeze({ rate = 1, burst = 3 }),
	ViewPlayer = table.freeze({ rate = 2, burst = 4 }),
	SaveSettings = table.freeze({ rate = 0.5, burst = 3 }), -- *tune*
	BagAction = table.freeze({ rate = 10, burst = 12 }), -- *tune*
	Roll = table.freeze({ rate = 10, burst = 12 }), -- *tune*
	Buy = table.freeze({ rate = 10, burst = 12 }), -- *tune*
	LoadingDone = table.freeze({ rate = 1, burst = 3 }),
	UpgradeDie = table.freeze({ rate = 10, burst = 12 }), -- *tune*
	TraitSwap = table.freeze({ rate = 10, burst = 12 }),
	TraitReroll = table.freeze({ rate = 10, burst = 12 }), -- *tune*
	Cast = table.freeze({ rate = 2, burst = 4 }), -- *tune* (Config/Movesets.CastGap is the real gap between two taps)
	EvolveDie = table.freeze({ rate = 2, burst = 4 }), -- *tune*
	BuyMarket = table.freeze({ rate = 4, burst = 6 }), -- *tune*
	TradeAction = table.freeze({ rate = 8, burst = 12 }), -- *tune*
	RaiseMastery = table.freeze({ rate = 4, burst = 6 }), -- *tune*
	EquipTitle = table.freeze({ rate = 4, burst = 6 }), -- *tune*
	ClaimRefund = table.freeze({ rate = 1, burst = 3 }),
	FinishOnboarding = table.freeze({ rate = 1, burst = 3 }),
	AdminAction = table.freeze({ rate = 1, burst = 2 }),
	AdminRoll = table.freeze({ rate = 1, burst = 3 }),
	AdminBoss = table.freeze({ rate = 1, burst = 3 }),
	Spectate = table.freeze({ rate = 2, burst = 4 }),
	AdminAnnounce = table.freeze({ rate = 0.2, burst = 2 }),
	AdminGift = table.freeze({ rate = 0.2, burst = 2 }), -- *tune*; the real gate is Config/Gifts.CooldownSeconds
})
Balance.KickThreshold = 20
Balance.LogInterval = 5 -- seconds between violation log lines per player

-- Redeem guessing limiter (Rules/Redeem): failures beyond `freeFailures` lock the
-- player for lockSeconds, doubling per further failure up to maxLockSeconds; the
-- kickFailures-th failure of a session kicks.
Balance.CommunityGroupId = 33284082 -- the experience group: the Rewards NPC pays its members once
Balance.Redeem = table.freeze({ freeFailures = 5, lockSeconds = 15, maxLockSeconds = 600, kickFailures = 50 })

-- Dice evolution (Rules/Evolution, docs/MOVESET_FRAMEWORK.md "Evolution implementation"). Enabled = false: the EvolveDie remote
-- answers "ComingSoon" and spends nothing (an already evolved die keeps its rows). It spends World materials, so it changes the
-- progression economy: on for every player since 2026-12-22. Any die level may evolve. What each stage costs (essence, gold, the
-- die's relic) lives in Config/EvoMats. *tune*
Balance.Evolution = table.freeze({
	Enabled = true,
})

-- Die masteries (Rules/Mastery, Shared/DieMastery): copies past a die's top level buy small permanent perks. Enabled = false: the
-- RaiseMastery remote answers "ComingSoon" and no perk applies in a match. It turns spare copies into power, so flip it on at publish.
Balance.Masteries = table.freeze({ Enabled = false })

-- Revamp refund (Rules/Refund, docs/REVAMP_REFUND.md): on a profile's first join the expected cost of re-obtaining its dice is
-- paid as Gems and Gold. Enabled = false changes nothing at all. ResetInventory = true (only acts while Enabled) also resets the dice
-- to the starter set at the same moment the refund is computed, so the two can never get out of step. Flip both together at publish.
Balance.RevampRefund = table.freeze({
	Enabled = true,
	ResetInventory = true,
	Pool = "Standard", -- the Config/Roll pool whose odds, price and pity price the dice
	MaxGems = 10_000_000, -- per-profile caps, 10x the first draft so one Secret (1M Gems) no longer eats the whole cap *tune*
	MaxCoins = 100_000_000,
	MaxCrystals = 1_000_000, -- per-profile cap on the Trait Crystal refund (docs/REFUND_TRAIT_CRYSTALS.md); only guards corrupt data
})

return table.freeze(Balance)
