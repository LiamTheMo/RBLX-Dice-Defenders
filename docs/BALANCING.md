# Balance and economy

The source of truth is `src/server/Config/` (mainly `Balance.luau`, `Progression.luau`, `Roll.luau`, `Shop.luau`) and `src/server/Rules/Formulas.luau`. Values marked *tune* are placeholders, not playtested. Anything under **Proposed** is not built.

## 1. Enemies and waves

Enemy HP follows the Random Dice model (`Config/CoopWaves`); the full rules, schedule and checkpoints are in [WAVE_SCALING.md](WAVE_SCALING.md). Speeds are Grunt 6, Runner 9, Brute 16/3, Boss 3 studs/s, multiplied by `min(1.6, 1 + 0.006 x (wave - 1))`. Stage runs multiply enemy HP by 1 / 1.5 / 2 / 3 / 4 / 5 per stage and Infinite by 5 (`Config/Stages`); Frost Peaks multiplies HP by a further 10 and rewards by 2 (`Balance.World2`). Grunts and Runners come at `CoopWaves.NormalFastCountMul` (2) times the count (20 per wave, spawned twice as fast, half the per-slot HP step; Brutes and Bosses unchanged). At most 90 enemies are alive (`Balance.MaxAlive`). Lives: 3; a Grunt or Runner breach costs 1, a Brute or Boss 2.

Simulated reach quoted in the `Config/Dice.luau` header (simulation scripts are in `tools/sim`): starter Commons at level 1 about wave 15, Rares at top level about 50-58, an Epic + Rare mix about 77, a Legendary/Mythic mix about 90-95. Re-check by playtest after changing any balance number.

## 2. Dice damage

- Attacks per second = `rate x pip`; no pip term in damage. Hit damage = `max(1, floor(base x perk x tier multiplier))` plus a flat proc.
- In-match Power Up (MP tiers per die type): REMOVED 2026-12-16. MP only pays Summons now; dice hit at their level / trait / mastery numbers. The old curve gave +10% damage per tier (up to +40%) for 1,400 MP; the endless-wave targets (starter Commons end near wave 15, `docs/WAVE_SCALING.md`) were tuned with it, so re-run the sims (`tools/sim`) and retune enemy HP if waves now fall short.
- Aura: per-die total attack-speed bonus capped at 30% (`Balance.AuraCap`).
- Per-pip DPS at level 1 is about 150 Common / 580 Rare / 3100 Epic / 19000 Legendary (`Config/Dice.luau` header), with the abilities in [DICE_CATALOG.md](DICE_CATALOG.md); derivation and targets in [DICE_REBALANCE_PROPOSAL.md](DICE_REBALANCE_PROPOSAL.md).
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

Infinite runs then pay Gold x2.2, Gems x2.2 and XP x1.7 (`Balance.InfiniteMul`). Extra Gems, rounded up and additive: +15% Co-op with a Roblox friend, +10% VIP pass, +10% Roblox Premium. Frost Peaks multiplies Gold, Gems and XP by 2 and rolls 0.5% per wave for 1-2 Trait Crystals and 1% per wave for the Icicle weapon (once).

Shard drops: every cleared wave rolls each shard once. Chance in percent = start at its first wave + step per wave after it, capped (`Balance.TabletDrops`): Common from wave 1 (4%, +0.2, cap 30), Rare from 5 (1, +0.1, 12), Epic from 10 (0.4, +0.05, 6), Legendary from 20 (0.15, +0.005, 3), Mythic from 50 (0.03, +0.0014, 2), Secret from 100 (0.01, +0.0005, 1). A Shard Potion multiplies them by 1.5.

Boss dice: a killed boss on a cleared wave can drop its Mythic (Gavel, Harlequin or Marauder): 0.1% up to wave 51, +0.01% per wave after, cap 1% (`Balance.BossDieDrop`).

Stage mode (`Config/Stages`) pays a flat bundle instead of the above: a repeat clear pays 0.75 x sqrt(stage HP multiplier) x the Gold, Gems and XP of an Infinite-length run to the clear wave (no x2.2); the first clear pays 3 x that plus 3 Trait Crystals. Clear waves 10 / 15 / 20 / 25 / 25 / 25. Stage runs drop no shards, dice or crystals (other than the first-clear 3).

A Duel pays a random amount per player (`Balance.DuelReward`): a win 25-45 XP, 100-250 Gems, 300-600 Gold; a loss 8-18 XP, 20-50 Gems, 50-150 Gold; a bot match halves XP and Gems (Gold by `Matchmaking.BotGoldFactor` 0.5). Fewer than 3 cleared waves (`Balance.Duel.MinWavesForRewards`) pays nothing. See DICE_RATING.md.

## 5. Currencies and resources

| Resource | Earned from | Used for |
|---|---|---|
| Gold | Run rewards, login calendar, quests, milestones, codes, Duel rewards and streaks, DR road, leaderboards, Shop | Die level-ups |
| Gems | Run rewards, quests, achievements, milestones, mastery, login calendar, codes, Duel, DR road, Shop | Rolls |
| Trait Crystals | Stage first clears, Frost Peaks waves, login calendar, quests, codes, leaderboards, Shop | Trait rerolls (1 each) |
| Shards | Wave drops, quests, login, milestones, DR road, Shop | One shard = one spare copy of a die of its rarity |
| Gold Pouch | Items | Use for 200 Gold |
| Stage materials | Defined (`DkMat1-5`, `FpMat1-5`), not paid yet | Reserved for evolving |
| Dice copies | Rolls, milestones, login, Starter Pack, shards | Level-ups |
| MP | Kills | Match only |

Nothing in `Config/Inventory` has a sell price, so nothing converts into Gold.

Account level: 1 to 50, `100 x level` XP per step (`Progression.Account`). Rewards never change a profile unless the whole bundle fits (counters cap at 1,000,000,000) and never come from the client.

## 6. Die levels

Levels follow a class: `class = level + offset` (`Progression.DieLevel`), every die tops out at class 15, so the top level is Common 15, Rare 13, Epic 11, Legendary 9, Mythic 7, Secret 5 (offsets 0 / 2 / 4 / 6 / 8 / 10). Each step costs spare copies of that die and Gold; a rarer die starts further up the same Gold and crit curves.

- Copies per step: Common 1, 2, 3, 4, 6, 9, 13, 18, 25, 35, 50, 70, 95, 125; Rare 1, 1, 2, 3, 4, 6, 8, 12, 16, 22, 30, 40; Epic 1, 1, 2, 2, 3, 4, 6, 8, 11, 15; Legendary 1, 1, 1, 2, 2, 3, 4, 5; Mythic six steps of 1; Secret four steps of 1.
- Gold per class step: 5, 10, 25, 50, 100, 200, 400, 800, 1500, 3000, 6000, 10000, 15000, 25000.
- Account crit damage per class step (percent): 1, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5.
- Hit damage x6 at the top level, spread evenly.

Mastery: Mastery XP per owned deck die = waves completed; need `5 x level` per step, max level 20; levels 5 / 10 / 15 / 20 pay 20 Gems / 30 Gems + 3 Common Shards / 50 Gems / 100 Gems once per die.

Traits: each owned die has one trait, rerolled for 1 Trait Crystal (`TraitDefs`). Rarity odds Common 48.2%, Rare 30%, Epic 15%, Legendary 4%, Mythic 2.5%, Secret 0.3%.

## 7. Roll and Shop

Roll, Standard pool: 1 roll 100 Gems, 10 rolls 1000 Gems, at most 50 rolls at once. Odds per roll: Common 58.89%, Rare 30%, Epic 10%, Legendary 1%, Mythic 0.1%, Secret 0.01%. A rarity's dice are drawn uniformly; the three boss Mythics are never in the pool. Pity: the 1500th roll in a row without a Mythic is one. A Roll Potion (30 min) multiplies the Legendary, Mythic and Secret odds by 1.5. VIP game pass (299 Robux): every roll 10% cheaper and +10% run Gems. Auto Roll pass (199 Robux): the Roll menu's AUTO toggle. The Featured banner (two Legendary, one Mythic) rotates every 30 minutes and changes no odds. Rolls are blocked for players whose Roblox policy restricts paid random items. The client sends only (pool, count); odds, prices, pity and the RNG stay on the server.

Shop (`Config/Shop`): every offer is Robux (a developer product id each; one without an id shows "Not available yet"). Featured: Starter Pack 99 R$ (once: 10,000 Gems, 15,000 Gold, 25 Trait Crystals, 3 Legendary Shards, a random Legendary, a 30 min Roll Potion), Mythic Bundle 499 R$ (once: 25,000 Gems, 40,000 Gold, 25 Trait Crystals, 3 Mythic Shards, a random Mythic). Gems: 500 / 1k / 2.5k / 5k / 25k for 200 / 267 / 500 / 800 / 2500 R$. Gold: 5k / 20k / 60k for 49 / 179 / 499 R$. Shards: 10 Common 49, 10 Rare 99, 5 Epic 149, Legendary 299, Mythic 2999, Secret 24999 R$. Boosts: Shard Potion and Roll Potion, 30 min for 49 R$ or five (150 min) for 199 R$. Crystals: 10 / 50 / 100 / 200 / 500 for 900 / 3000 / 4500 / 7200 / 11250 R$. Sold from the results screen: DR Restore (25 R$, gives back the DR of the last Duel loss, else 200 Gems) and Double Rewards (49 R$, grants the last run's Gold, Gems, XP, Crystals and shards again, else 490 Gems).

Quests (`docs/QUESTS_V2.md`): Guidebook chapter I (G2, S1, G11, G3, G5, G6, G8, G9, G10, plus the GF completion reward) and chapter II (G12-G17, plus GF2); 4 rotating daily quests (pool of 20, one per slot, never the same pick two days running) with a Daily Chest; 3 rotating weekly quests (pool of 12) with a Weekly Chest; 200 one-time Dice Quests (3 per die, 4 for Mythic and Secret; 37,200 gems in all, 188 Trait Crystals, 192 copies). The old Story quests (S2, S4-S7) and fixed D1-D5 / W1-W5 are retired; the v23 migration paid any finished unclaimed Story reward once. A run counts for quests only at wave 5+ with 8+ summons and 1+ merge (12 counted runs a day, bot duels never). A daily or weekly claim has a hidden bonus roll (daily: 0.3% a Rare die, 4% a 30 min potion; weekly: 1.5% an Epic die, 12% a 60 min potion; `Quests.Bonus`). The login calendar pays Day 1 to 6 Gold 500 to 3000, Gems 200 to 1000, Trait Crystals and shards, and Day 7 2000 Gems, 10 Trait Crystals, Roll and Shard Potions (30 min each) and a random Mythic. Play milestones P10 to P100 (Dice Kingdom, by best wave), F10 to F100 (Frost Peaks) and achievements A1-A5 are listed in `Config/Quests`, `Daily`, `Milestones` and `Achievements`; the 1v1 DR road pays every 100 DR (`Config/RankRewards`). Wave board seasons pay placement rewards (1st: 20,000 Gems, 30,000 Gold, 100 Trait Crystals, 3 Legendary Shards; tiers to rank 100; `Rules/Leaderboard`). Redeem codes are in `Config/Codes`. Daily resets at 00:00 UTC; weeks start Monday 00:00 UTC; a skewed clock never reopens a claimed period.

## 8. Rate limits

Every remote has a token bucket per player (`Balance.Remotes`) and a kick threshold of 20 hard violations. Redeem codes lock a player for 15 s after 5 failed guesses, doubling up to 600 s, with a kick at 50.

## Proposed (not built)

- Enemy classes Swarm, Shield, Regenerator and Elite with their own HP multipliers; kill-responsive "Infinite" pressure; 20 team lives with Boss breach -5.
- Multiplayer scaling beyond two players; per-player kill MP shares for 3 to 4 players.
- Chests with disclosed odds and pity, a Universal Dust and crafting economy, a rotating shop, permanent profile upgrade tracks (Global Damage, Starting MP, Gold, XP, MP per kill).
- A leaderboard score beyond the highest completed wave (then kills, then time); the Wave boards rank by best wave only.
- Telemetry targets: clear rates by party size, damage share per die, merges per wave, 7-pip conversion, phone FPS.
