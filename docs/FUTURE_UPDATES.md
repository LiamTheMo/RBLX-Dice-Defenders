# Future updates

**Everything below the "Already built" list is Proposed unless its status line says otherwise.** Each update and open decision carries a status line (Implemented, Partly, Not implemented) with the evidence file, checked against branch v0.06.

The planned revamp (evolution system with materials from game modes, fixed pip-3/5/7 ability procs, VFX-only Legendary/Mythic/Secret dice, a new duplicates system) is written up in [REVAMP_PLAN.md](REVAMP_PLAN.md). It is a plan, not implemented.

 Update numbers are content milestones, not release dates, and the version names are candidates only. Version branches are permanent `vX.XX` (the current one is v0.06); `main` is the only production branch. What exists today is described in [GDD.md](GDD.md).

## Commitments for any update

- Each major update adds at least one new strategy, not only bigger numbers.
- New dice and UI follow [ART_PIPELINE.md](ART_PIPELINE.md).
- Every new Mythic or Secret die is earnable; nothing is purchase-only and Robux never buys a stat advantage.
- Each update ends with a balance review, a mobile performance check and updated docs.

## Already built (removed from this roadmap)

- 1v1 ranked Duel with Dice Rating, rank-based cross-server matchmaking, bots, surrender and rewards ([DICE_RATING.md](DICE_RATING.md)). Still open from the original PvP idea: 2v2, a pressure meter to send mobs to the opponent, and ranks above Gold.
- Two-player Co-op, the Roll and Shop menus, Quests, login calendar, milestones, achievements, mastery, redeem codes and the VIP pass.
- Bosses with abilities: World 1 Goblin King, Cursed King, Court Jester; World 2 Avalanche King, Blizzard Shaman, Ice Dragon (`Shared/Bosses.luau`), and the Random Dice enemy HP model. The Cursed King, Court Jester and Goblin King also drop the boss Mythics Gavel, Harlequin and Marauder.
- Stage mode: six stages per world with clear waves 10-25, then Infinite once all are cleared (`Config/Stages.luau`); World 2 (Frost Peaks) is open to everyone (`FeatureLocks.World2.Locked = false`) with enemy HP x10 and rewards x2 (`Balance.World2`).
- Die upgrades (copies + gold, x6 damage and account crit at the top level), Dice Traits (Trait Crystals, `Rules/Traits`), a 43-die roster ([DICE_CATALOG.md](DICE_CATALOG.md)), the rotating Roll banner, lobby leaderboards (`Rules/Leaderboard`), admin gifts (`Config/Gifts`), the DR Restore product and a 150-step trophy road.

## Candidate order

| # | Candidate | Headline | Content | Status |
|---|---|---|---|---|
| 1 | v1.10 | Shattered Isles | World 2, special dice, new mutators | Partly: World 2 exists as Frost Peaks, see below |
| 2 | v1.20 | Treasure Defense | Vault-defence mode with Secure or Greed choices | Not implemented |
| 3 | v1.30 | Duel expansion | 2v2, mob sending, higher ranks, seasons | Not implemented |
| 4 | v1.40 | Guilds and Raids | Four-player raid bosses | Not implemented |
| 5 | v1.50 | Starfall Ascension | Dice mastery sidegrades, more dice | Partly: dice added since, no sidegrades |
| 6 | v1.60 | Corrupted Depths | World 3, weekly challenge mutators | Not implemented |
| 7 | v1.70 | Season of Secrets | A first obtainable Secret die beyond Wyvern's roll odds | Partly: a second Secret exists, see below |
| 8 | v2.00 | Grand Dice Update | Multi-world finale, accessibility and economy audit | Not implemented |

Updates 4 to 8 are flexible; check retention and fairness before locking any of them.

## Update 1: Shattered Isles

Status: **Partly.** Implemented: a second world with staged clears, a world HP modifier and reward multiplier, new bosses and an Icicle weapon drop (`Config/Stages.luau`, `Balance.World2`, `Shared/Bosses.luau`), but as **Frost Peaks** (ice theme), not floating islands. Not implemented: the Shattered Isles theme, 100 staged waves (stages clear at waves 10-25, `Stages.ClearWaves`), the Storm Shards material (`Stages.Material` has per-stage materials DkMat / FpMat, currently not paid out: `Stages.Reward` says so), the mutators, the Tempest Leviathan, and the five special dice (no Gale, Stormcall, Swap, Anchor or Tempest in `Config/Dice.luau`). The world HP modifier is x10, not about 1.6.

World 2 (floating islands, storm bridges), unlocked by clearing World 1. It needs a staged win condition first, because World 1 is endless today. Ideas: 100 staged waves with a boss every 10, a Storm Shards material, mutators (Gust speed bursts, Static arcs, Fractured Lanes with branch paths), a world HP modifier of about 1.6, and a Tempest Leviathan final boss.

Special dice (a mechanic tag, not a rarity): Gale (Rare), Stormcall (Epic, column lightning), Swap (Epic, swaps low-pip dice on merge), Anchor (Legendary, boss-displacement counter), Tempest (Legendary, a 7-pip storm zone). Deliverables: map, mobs and boss references, five dice with art and breakdown sheets, material tables, tutorials. Acceptance: World 2 clearable without the new Legendary, all procs work solo and duo, no paywall.

## Update 2: Treasure Defense

Status: **Not implemented** (no Vault Treasure, Greed or Treasure Defense code under `src`).

A 30-wave solo or duo mode with the normal 5 x 3 boards. A shared vault holds 1000 Vault Treasure (match-only, never wallet currency). Escaping enemies steal treasure instead of costing lives; zero treasure is defeat, clearing wave 30 with treasure left is a win. Bosses at waves 10, 20, 30.

- Enemies and theft per breach: Thief 15, Treasure Goblin 25 (killing it restores a little treasure once), Armored Bandit 60, Mimic 40 total (splits into two pieces that steal 20 each), Vaultbreaker boss 150.
- Vault Greed: after waves 5, 10, 15, 20 and 25 players pick Secure or Greed for the next five waves. Greed adds 20% enemy threat budget for that block and raises the reward factor by 0.15, with `G = min(1 + 0.15 x blocks, 1.75)`. In duo a 10 s vote decides and Secure wins ties.
- Rewards: `Gold = floor(BaseGold x (0.25 + 0.75 x waves/30) x (0.2 + 0.8 x vault/1000) x G)`, granted by one server-validated reward transaction, with partial-run caps against early-fail farming.
- Leaderboards: weekly solo and duo, ranked by wave 30 clear, then vault left, then Greed blocks, then time.

Production scope: one vault map, 30 wave definitions, five theft enemies, three boss variants, Secure/Greed voting, a reward ledger, weekly leaderboards and a tutorial.

## Update 3: Duel expansion

Status: **Not implemented.** Today's Duel is 1v1 with three ranks (Bronze, Silver, Gold; DR keeps counting past Gold III), no seasons and no pressure meter (`Config/Rating.luau`, [DICE_RATING.md](DICE_RATING.md)). The Marauder die sends Grunts into the opponent's lane when two are merged, which is a die effect, not the proposed meter.

Open ideas beyond today's Duel: 2v2 with shared team lives; a pressure meter that lets a player send a visible, capped mob packet to the opponent; ranks above Gold (Platinum, Diamond, Master, Champion); seasons with an archived reset; cosmetic-only seasonal rewards. Rules for any of these: no paid sabotage, normalised levels in ranked, anti-collusion and anti-forfeit-farming checks.

## Updates 4 to 8 in brief

Status: **4 Not implemented** (no guild or raid code; the lobby leaderboards are a separate wave board). **5 Partly:** many dice were added (roster now 43), Dice Mastery levels exist (`Progression.Mastery`) but not sidegrades. **6 Not implemented** (weekly quest counters exist in `Config/Quests`, not challenge mutators). **7 Partly:** two Secret dice exist, Wyvern (S01) and Doomsday (S02), both from the Roll at 0.01% before pity; no quest route or seasonal events. **8 Not implemented.**

- **4 Guilds and Raids:** four-player raid boss with role-based phases, guild projects for non-combat rewards, a weekly clean-clear leaderboard.
- **5 Starfall Ascension:** Dice Mastery sidegrades (alternate versions of a die, not flat buffs), three to five more dice, new 7-pip visual effects.
- **6 Corrupted Depths:** World 3, cavern branches, weekly challenge mutators (No Slows, Limited Merges, Shield Flood, Unstable Board) with their own leaderboards.
- **7 Season of Secrets:** more Secret dice with a quest route and a free alternative, seasonal collection events.
- **8 Grand Dice Update:** a multi-world boss gauntlet, accessibility and performance passes, a full economy and ranking audit.

## Open decisions

- Whether World 2 launches with five special dice or three plus two from events. (World 2 is already open as Frost Peaks without special dice; this applies to a future Shattered Isles.)
- Whether Treasure Defense unlocks at wave 30 of World 1 or after a first clear.
- How seasons reset rank without punishing inactive players.
- Whether four-player raids hold frame rate on low-end phones.
- ~~Whether die levels should add a damage bonus~~ **Resolved in code:** levels add damage up to x6 and account crit damage (`Progression.DamageMul`).
- How stronger decks get past about wave 25: **Partly resolved** by die levels, abilities and the Legendary / Mythic dice; the current reach is not measured in this repo, revisit with the next balance pass.
- ~~Rare, Epic and Legendary ability designs and a replacement perk for Longshot~~ **Implemented** (see [DICE_CATALOG.md](DICE_CATALOG.md), Longshot's Strongest targeting).

## Release checklist for each update

1. Update the GDD, dice config, balance config and any mode spec before building.
2. Produce every required art asset and dice breakdown sheet; verify completeness.
3. Audit server authority, ledgers, data migrations, roll odds, ranked integrity and performance.
4. Run the headless specs (`python tests/luau/run.py`) and the balance tools (`tools/sim`); playtest solo and two-player.
5. Check client UX on desktop and small landscape phones, and low-end performance.
6. Check current Roblox rules for paid random items before changing any paid roll.
7. Build on the next `vX.XX` branch; finished changes merge into `main`, the only production branch.
