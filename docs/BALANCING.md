# Balance and economy

The source of truth is `src/server/Config/` (mainly `Balance.luau`, `Progression.luau`, `Roll.luau`, `Shop.luau`) and `src/server/Rules/Formulas.luau`. Values marked *tune* are placeholders, not playtested. Anything under **Proposed** is not built.

## 1. Enemies and waves

Enemy HP follows the Random Dice model (`Config/CoopWaves`); the full rules, schedule and checkpoints are in [WAVE_SCALING.md](WAVE_SCALING.md). Speeds are Grunt 6, Runner 9, Brute 16/3, Boss 3 studs/s, x1.2 (Boss x1.6) outside Duels (`Balance.PveSpeed`), multiplied by `min(1.6, 1 + 0.006 x (wave - 1))`. Stage runs multiply enemy HP by 1.15 / 2.4 / 3 / 3.6 / 4.2 / 5 per stage times the world's factor (`Balance.WorldHpMul`: x0.5, x2, x7.5, x27); Infinite is x5, x20, x50, x120, and Worlds 2 to 4 pay more per wave (section 4). Since 2026-12-25 a Solo or Co-op wave has 10 regular enemies (a Duel 20) with about three times the HP and more each wave (`CoopWaves.Floor`, `Tough`, `ToughPerWave`, `BigShare`). At most 90 enemies are alive (`Balance.MaxAlive`). Lives: 3; a Grunt or Runner breach costs 1, a Brute or Boss 2.

**Who should clear what** (owner, 2026-12-30): World 1 with Commons and Rares, World 2 with Rares and Epics, World 3 with Legendaries, World 4 with Legendaries and Mythics. Bots, share of runs won (a press every 2 s / every 4 s where two numbers stand):

| Mode | Deck | Won |
|---|---|---|
| World 1, stages 2 to 6 | Commons and Rares, one Epic | 100% down to 75% |
| World 2 | Rares and Epics | stages 1 to 3 100%, stage 5 58 / 42%, stage 6 25 / 33% |
| World 3 | one Legendary among Epics | 67 to 100% |
| World 4 | Legendaries | stage 2 67%, stage 3 33% |
| World 4 | Mythics | 100% |
| Shibuya stage 1 / 2 | one Legendary / Mythics | 100 / 17%, 83 / 0% |
| The Culling stage 1 / 2 | Epics / Mythics | 83 / 50%, 100 / 50% |

Not measured: Infinite, Duel and Co-op. All of it is *tune*.

Older simulated reach, from before the 66-dice roster and with Power Ups (scripts in `tools/sim`): starter Commons at level 1 about wave 15, Rares at top level about 50-58, an Epic + Rare mix about 77, a Legendary/Mythic mix about 90-95. Re-check by playtest after changing any balance number.

**Hold limit** (`Balance.HoldStep`, `HoldLimit`, `BossHoldLimit`): freezes, stuns and pulls can delay an enemy but never keep it for good. One that needs more than 20 s (a boss 30 s) to gain the next tenth of the route is immune to them until it has gained it; slows still work. Each time that happens, its next stretch is twice as long.

## 2. Dice damage

- Attacks per second = `rate x pip`; no pip term in damage. Hit damage = `max(1, floor(base x perk x tier multiplier))` plus a flat proc.
- There is no in-match Power Up (removed 2026-12-16): MP only pays Summons, and dice hit at their level, trait, mastery and evolution numbers. The endless-wave targets (`docs/WAVE_SCALING.md`) were tuned with it; re-run the sims (`tools/sim`) if waves fall short.
- Attack-speed auras on one die are capped at +30% in total (`Balance.AuraCap`).
- Per-pip DPS at level 1 is about 150 Common / 580 Rare / 3100 Epic / 17000 Legendary / 26000 Mythic / 42000 Secret (`Config/Dice.luau` header; Mythic and Secret raised 2026-12-23). The base damage of every Mythic is above every Legendary, and of every Secret above every Mythic (`roster_v3.spec`), with the abilities in [DICE_CATALOG.md](DICE_CATALOG.md); derivation and targets in [DICE_REBALANCE_PROPOSAL.md](DICE_REBALANCE_PROPOSAL.md).
- Die levels raise hit damage evenly to x6 at the top level (`Progression.DieLevel.DamageBonus = 5.0`, one constant for every rarity; per-rarity table is an open owner decision) and each step adds account crit damage. Base crit is 3% for x2 (`Balance.Crit`).

## 3. Match MP

- Start 100 MP; summon `10 + 10 x summons` (10, 20, 30, 40 ...).
- Kill MP by wave band: 10 (1-5), 20 (6-10), 30 (11-15), 40 (16-20), 50 (21+). Brute x5, Boss x10. No wave stipend.
- Duel uses its own SP rule (see [DICE_RATING.md](DICE_RATING.md)).

## 4. Run rewards (paid once per run id, `Rules/Quests.SettleRun`)

Per wave cleared: Gems, Gold, 10 account XP (`Balance.Reward.xpPerWave`) and shard drops. Gold per wave = the wave's Gems x 1.5 (`Balance.GoldPerGem`, `Formulas.WaveGold`). Gems per wave are the Random Dice co-op card schedule x10 (`Balance.WaveGems`, `Formulas.WaveGems`):

| Waves | Plain wave | Brute wave | Boss wave |
|---|---:|---:|---:|
| 1-35 | 10 | 20 (wave % 5 == 3) | 30 (wave % 5 == 0) |
| 36 on | 0 | 20 (even waves) | 60 (odd waves) |

Gems (and so Gold) are multiplied by the Challenge Tier: x1 up to wave 111, x2 from 112, x3 from 500, x4 from 1001, x5 from 1501. Tier HP, speed and boss cooldown factors are 1.0 and unused until the owner gives numbers. A run may report at most 5000 waves.

Infinite runs then pay Gold x2.2, Gems x2.2 and XP x1.7 (`Balance.InfiniteMul`). Extra Gems, rounded up and additive: +15% Co-op with a Roblox friend, +10% VIP pass, +10% Roblox Premium.

Pay per world (`Balance.WorldPay`, `Formulas.WorldMul`), before the Infinite multiplier. Brute and boss waves, stage repeats, Challenges and Ranger runs scale by the same ratio to World 1:

| World | Gold, plain wave | Gems, plain wave | Trait Crystal chance per cleared Infinite wave (1-2 crystals) |
|---|---:|---:|---:|
| 1 | 15 | 10 | none |
| 2 | 20 | 15 | 0.5% |
| 3 | 25 | 20 | 0.75% |
| 4 (event) | 30 | 25 | 0.75% |

Worlds 2 to 4 also double XP and shard chances (`Balance.World2.RewardMul`).

Shard drops: every cleared wave rolls each shard once. Chance in percent = start at its first wave + step per wave after it, capped (`Balance.TabletDrops`): Common from wave 1 (4%, +0.2, cap 30), Rare from 5 (1, +0.1, 12), Epic from 10 (0.4, +0.05, 6), Legendary from 20 (0.15, +0.005, 3), Mythic from 50 (0.03, +0.0014, 2), Secret from 100 (0.01, +0.0005, 1). A Shard Potion multiplies them by 1.5.

Boss dice: on a cleared Infinite wave a killed Crimson Knight (World 1) can drop Agrys (S04) and a killed Seam Shifter (World 4) True Mohido (S07), both Secret: 0.025% at wave 1, +0.025% per wave after, cap 1% (`Balance.BossDieDrop`, `Balance.BossDice`).

Raid stages (`Config/Raids` `Levels`): three per raid, each opened by a clear of the one before. Health is 0.8%, 6% and 100% of the numbers in `Fight` for Shibuya and 3.5%, 20% and 100% for The Culling, which also asks 30%, 75% and 100% of the points; the first two stages of Shibuya give 2 s and 1 s more warning. Stage 1 of Shibuya has no visiting World 4 bosses. Every clear pays the same (no first-clear bonus), as Raid Tokens / Trait Crystals / Gems:

| Stage | Shibuya | The Culling |
| --- | --- | --- |
| 1 | 4 / 1 / 150 | 8 / 1 / 300 |
| 2 | 7 / 1 / 400 | 14 / 2 / 800 |
| 3 | 10 / 2 / 1,000 | 20 / 4 / 2,000 |

Gems follow the stage's health on purpose: a full World 4 stage pays 1,200, and stage 1 stays low because a strong deck beats it in under half a minute.

Chance per clear for each die. Raid dice come only from here (besides one Mythic in each raid bundle, see Shop), and their evolution items from the Raid Shop (25 / 45 / 90 Raid Tokens by rarity, no daily limit). Their evolutions also ask for the raid's own material, Hex Ember or Colony Seal (Legendary 5, Mythic 10 / 15, Secret 15 / 25; five for 10 tokens, no daily limit): about 10 / 50 / 80 tokens more for a die taken all the way:

| Stage | Shibuya | The Culling |
| --- | --- | --- |
| 1 | Mechumaro, Dogan 3% each | Hagurama, Tsakuma 4.5% each |
| 2 | Nonamin 1.2%; the Legendaries 4.5% | Tajii 2%; the Legendaries 6.5% |
| 3 | Jagu 1%; Nonamin 2.5%; the Legendaries 6% | Yotta 1.5%; Tajii 4%; the Legendaries 9% |

Stage mode (`Config/Stages`) pays per completed wave instead of the above: 0.75 x the normal Gold, Gems and XP of those waves (no Infinite multiplier, no HP term), raised by the world's own pay on repeats (table above; XP x2 in Worlds 2 to 4). The first clear pays 3 x the World 1 amount plus 3 Trait Crystals, still counted for the longer stages of before (`Stages.FirstWaves`). Clear waves: World 1 10, then 15; Worlds 2 to 4 all 20. Stage runs drop no shards, dice or crystals (other than the first-clear 3).

Stage stars (`Config/Stages.Stars`, [STAGE_STARS](STAGE_STARS.md)): 25 Gems for the clear, 25 for all hearts, 100 for the stage's challenge, one random Legendary die for all 18 of a world, each once. *tune*

Challenges (`Config/Challenges`, enemy HP over `Stages.HardHpMul` of the map): Half-hourly x6, 500 Gems and 1 Crystal; Daily x8, 2,500 Gems and 5 Crystals; Weekly x10, 10,000 Gems and 25 Crystals; each also drops essence stones. Ranger levels 1 to 3 (`Config/Ranger`): HP x4 / 5 / 6, stage pay x1.5 / 2 / 2.5, 3 / 4 / 5 Crystals on the first clear, and a relic roll.

A Duel pays a random amount per player (`Balance.DuelReward`): a win 25-45 XP, 100-250 Gems, 300-600 Gold; a loss 8-18 XP, 20-50 Gems, 50-150 Gold; a bot match halves XP and Gems (Gold by `Matchmaking.BotGoldFactor` 0.5). Fewer than 3 cleared waves (`Balance.Duel.MinWavesForRewards`) pays nothing. See DICE_RATING.md.

## 5. Currencies and resources

| Resource | Earned from | Used for |
|---|---|---|
| Gold | Run rewards, login calendar, quests, codes, Duel rewards and streaks, DR road, leaderboards, Shop | Die level-ups, evolution, the Gold Shop in the lobby Market (`Config/Market`) |
| Gems | Run rewards, Challenges, quests, login calendar, codes, Duel, DR road, Shop | Rolls |
| Trait Crystals | Stage and Ranger first clears, Challenges, waves in Worlds 2 to 4, login calendar, quests, codes, leaderboards, Shop | Trait rerolls (1 each) |
| Shards | Wave drops, quests, login, DR road, Shop | One shard = one spare copy of a die of its rarity |
| Gold Pouch | Items | Use for 200 Gold |
| Stage materials | Defined (`DkMat1-5`, `FpMat1-5`, `W3Mat1-5`, `W4Mat1-5`), not paid | Nothing |
| Essence stones, relics | Challenges, Ranger | Evolution ([EVO_MATERIALS.md](EVO_MATERIALS.md)) |
| Dice copies | Rolls, login, quests, Starter Pack, shards | Level-ups |
| MP | Kills | Match only |

Nothing in `Config/Inventory` has a sell price, so nothing converts into Gold.

Time away (`Shared/AwayRewards`; the away chest was removed on 2026-12-30): a player idle for 15 minutes in the lobby goes to an AFK chamber (a reserved server of their own, `Services/AwayService`) and earns 5 Gems and 50 Gold every 5 minutes, +20% each for VIP and for Roblox Plus or Premium.

Account level: 1 to 50, `100 x level` XP per step (`Progression.Account`). Rewards never change a profile unless the whole bundle fits (counters cap at 1,000,000,000) and never come from the client.

## 6. Die levels

Levels follow a class: `class = level + offset` (`Progression.DieLevel`), every die tops out at class 15, so the top level is Common 15, Rare 13, Epic 11, Legendary 9, Mythic 7, Secret 5 (offsets 0 / 2 / 4 / 6 / 8 / 10). Each step costs spare copies of that die and Gold; a rarer die starts further up the same Gold and crit curves.

- Copies per step: Common 1, 2, 9, 12, 18, 27, 39, 54, 75, 105, 150, 210, 285, 375; Rare 1, 1, 6, 9, 12, 18, 24, 36, 48, 66, 90, 120; Epic 1, 1, 6, 6, 9, 12, 18, 24, 33, 45; Legendary 1, 1, 2, 4, 4, 6, 8, 10; Mythic 1, 1, 2, 2, 2, 2; Secret 1, 1, 2, 2.
- Gold per class step: 5, 10, 25, 50, 100, 200, 400, 800, 1500, 3000, 6000, 10000, 15000, 25000.
- Account crit damage per class step (percent): 1, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5.
- Hit damage x6 at the top level, spread evenly.


Traits: each owned die has one trait, rerolled for 1 Trait Crystal (`TraitDefs`). Rarity odds Common 48.2%, Rare 30%, Epic 15%, Legendary 4%, Mythic 2.5%, Secret 0.3%.

## 7. Roll and Shop

Roll, Standard pool: 1 roll 100 Gems, 10 rolls 1000 Gems, at most 50 rolls at once. Odds per roll: Common 58.89%, Rare 30%, Epic 10%, Legendary 1%, Mythic 0.1%, Secret 0.01%. The featured dice of a rarity share half of its chance (`Roll.FeaturedShare` = 0.5), its other dice share the rest evenly; a rarity without a featured die is drawn evenly. The boss die Agrys is never in the pool. Pity: the 1500th roll in a row without a Mythic is one; the 15,000th without a Secret is one (event banner: 300 and 1,000). A Roll Potion (30 min) multiplies the Legendary, Mythic and Secret odds by 1.5. VIP game pass (299 Robux): every roll 10% cheaper and +10% run Gems. Auto Roll pass (99 Robux): a switch in the Roll menu: while it is on, a roll press repeats itself; it plays the roll animation unless the Skip Roll Animation setting is on. Display All pass (89 Robux): five lobby follower dice instead of three. 3x Speed pass (99 Robux): the match speed vote may be 3x. The Featured banner (two Legendary, one Mythic) rotates every 30 minutes: right now a featured Mythic is 0.05% and each other Mythic 0.0083%, a featured Legendary 0.25% and each other one 0.0714%. The ODDS button in the Roll menu lists every die. Rolls are blocked for players whose Roblox policy restricts paid random items. The client sends only (pool, count); odds, prices, pity and the RNG stay on the server.

Shop (`Config/Shop`): every offer is Robux (a developer product id each; one without an id shows "Not available yet"). Featured: Starter Pack 99 R$ (once: 10,000 Gems, 15,000 Gold, 25 Trait Crystals, 3 Legendary Shards, a random Legendary, a 30 min Roll Potion), Shibuya Bundle and Culling Bundle 579 R$ each (up to 3 per account: the raid's Mythic, Nonamin or Tajii, 50,000 Gems, 75 Trait Crystals, 100 Raid Tokens, 10 of the raid's material, 4 of the die's relic; three purchases hold what both of its evolutions ask of the raid), Mythic Bundle 499 R$ (up to 3 per account: 25,000 Gems, 40,000 Gold, 25 Trait Crystals, 3 Mythic Shards, a random Mythic). A bundle card shows the purchases left and leaves the shop once they are used. Gems: 500 / 1k / 2.5k / 5k / 25k for 49 / 65 / 119 / 195 / 599 R$. Gold: 5k / 20k / 60k for 49 / 179 / 499 R$. Shards: 10 Common 25, 10 Rare 49, 5 Epic 79, Legendary 99, Mythic 499, Secret 4999 R$ (they also set what a shard and a die count for in the bundles' value tags). Boosts: Roll Potion 49 R$ (Shard Potions were removed 2026-12-30); Super Roll Potion 99 R$ (x2 luck for 30 min; it runs instead of the normal potion, which pauses). Every potion (bought, daily or quest bonus) goes to the Bag's Consumables; USE adds 30 min to its timer. Crystals: 10 / 50 / 100 / 200 / 500 for 599 / 1999 / 2999 / 4799 / 7499 R$. Lapis, only while the event is open: 200 / 500 / 1.2k / 3k for 99 / 199 / 399 / 799 R$. Sold from the results screen: DR Restore (25 R$, gives back the DR of the last Duel loss, else 200 Gems) and Double Rewards (49 R$, grants the last run's Gold, Gems, XP, Crystals and shards again, else 490 Gems).

Login week (`Config/Daily`, 7 days, then again from Day 1; one claim every 20 hours): Gold 1,500 to 2,750 and Gems 1,000 to 1,500 on Days 1 to 6; a random Legendary die on Days 2, 3 and 4, a Legendary Shard on Day 5, a Mythic Shard on Day 6; 1 to 5 Trait Crystals on Days 2 to 6. Day 7: 3,000 Gems, 50 Trait Crystals, two Roll Potions (30 min each) and a random Mythic die. A week pays 10,500 Gems, 12,750 Gold and 65 Trait Crystals.

Quests (`docs/QUESTS_V2.md`): Guidebook chapter I (G3, G18, G2, S1, G11, G5, G6, G9, plus the GF completion reward) and chapter II (G12-G17, G8, G10, plus GF2); 6 rotating daily quests (pool of 34, one per group, never the same pick two days running; 120 to 350 Gems each) with a Daily Chest (any 4 of 6: 400 Gems, 1,000 Gold, 3 Trait Crystals, an Epic Shard); 6 rotating weekly quests (pool of 20, 900 to 1,500 Gems each) with a Weekly Chest (any 4 of 6: 2,000 Gems, 10 Trait Crystals, a Legendary Shard, a random Epic die); 17 Endless quests that start again after every claim (150 to 500 Gems a round); about 21,000 Gems a week for every daily and weekly; 208 one-time Dice Quests (3 per die, 4 for Mythic and Secret; `Shared/DiceQuestDefs`). The old Story quests (S2, S4-S7) and fixed D1-D5 / W1-W5 are retired; the v23 migration paid any finished unclaimed Story reward once. A run counts for quests only at wave 5+ with 8+ summons and 1+ merge (12 counted runs a day, bot duels never). A daily or weekly claim has a hidden bonus roll (daily: 0.3% a Rare die, 4% a 30 min potion; weekly: 1.5% an Epic die, 12% a 60 min potion; `Quests.Bonus`). The 28-day login calendar (`Config/Daily`) pays Gold, Gems, Trait Crystals, shards or a potion on ordinary days and a milestone every 7th day: Day 7 2,000 Gems + 50 Trait Crystals + a random Mythic, Day 14 2,500 + 60 + a Mythic, Day 21 3,000 + 75 + a Mythic + 2 Legendaries, Day 28 5,000 + 100 + 2 Mythics, all with Roll Potions. A missed day never sends a player back. The first clear of World 1 Stage 1 pays one random Epic die (`Stages.FirstWin`). The wave milestones (P10 to P100, F10 to F100) are retired; achievements A1-A5 are in `Config/Achievements`; the 1v1 DR road pays every 100 DR (`Config/RankRewards`). Wave board seasons pay placement rewards (1st: 20,000 Gems, 30,000 Gold, 100 Trait Crystals, 3 Legendary Shards; tiers to rank 100; `Rules/Leaderboard`). Redeem codes are in `Config/Codes`. Daily resets at 00:00 UTC; weeks start Monday 00:00 UTC; a skewed clock never reopens a claimed period.

## 8. Rate limits

Every remote has a token bucket per player (`Balance.Remotes`) and a kick threshold of 20 hard violations. Redeem codes lock a player for 15 s after 5 failed guesses, doubling up to 600 s, with a kick at 50.

## Proposed (not built)

- Enemy classes Swarm, Shield, Regenerator and Elite with their own HP multipliers; kill-responsive "Infinite" pressure; 20 team lives with Boss breach -5.
- Multiplayer scaling beyond two players; per-player kill MP shares for 3 to 4 players.
- Chests with disclosed odds and pity, a Universal Dust and crafting economy, a rotating shop, permanent profile upgrade tracks (Global Damage, Starting MP, Gold, XP, MP per kill).
- A leaderboard score beyond the highest completed wave (then kills, then time); the Wave boards rank by best wave only.
- Telemetry targets: clear rates by party size, damage share per die, merges per wave, 7-pip conversion, phone FPS.

## First game and boss moments (2026-12-31, my numbers until the owner confirms)

- Stage 1 of World 1 has `Stages.FirstHpMul` 0.33 of the health (was 0.575). Bots that press every 2 to 10 seconds clear a new player's first game 16 of 16 times.
- A new player's first game lends Mahuragu (`Balance.LentDie`); the first Daily that draws a Legendary (Day 2) gives that die for good.
- In Stage 1 alone a boss keeps half of its health until its first ability has played (`Balance.ShowBossAt`); the first boss also waits for the star (`Balance.CastLesson`, at most 12 s).
- Pressing a star alone stops the match for `Balance.CastMoment` 1.2 s.
- Before each wave boss his banner shows for `Balance.BossIntro` 2 s (real seconds): alone the match stands still, in Co-op only the boss waits. Setting "Boss Announcements" turns it off. Raids, Odyssey and 1v1 show the banner without a stop.
- SKIP WAVE? stays hidden until Stage 1 is cleared (since 2026-12-31: never in Story).
- Pass XP goes by mode and never above 60 per real minute (`Config/Pass`).
