# Future updates

**Everything below the "Already built" list is Proposed unless its status line says otherwise.** Each update and open decision carries a status line (Implemented, Partly, Not implemented) with the evidence file, checked against branch v0.06.

The 2026-12 revamp (evolution, pip 3/5/7 abilities, the 66-dice roster) is built; its design record is [REVAMP_PLAN.md](REVAMP_PLAN.md).

 Update numbers are content milestones, not release dates, and the version names are candidates only. Version branches are permanent `vX.XX` (the current one is v0.06); `main` is the only production branch. What exists today is described in [GDD.md](GDD.md).

## Commitments for any update

- Each major update adds at least one new strategy, not only bigger numbers.
- New dice and UI follow [ART_PIPELINE.md](ART_PIPELINE.md).
- Every new Mythic or Secret die is earnable; nothing is purchase-only and Robux never buys a stat advantage.
- Each update ends with a balance review, a mobile performance check and updated docs.

## Already built (removed from this roadmap)

- 1v1 ranked Duel with Dice Rating, rank-based cross-server matchmaking, bots, surrender and rewards ([DICE_RATING.md](DICE_RATING.md)). Still open from the original PvP idea: 2v2, a pressure meter to send mobs to the opponent, and ranks above Gold.
- Two-player Co-op, the Roll and Shop menus, Quests, login calendar, achievements, mastery, redeem codes and the VIP pass.
- Twelve bosses with their own ability kits over four worlds (`Shared/BossKits.luau`) and the Random Dice enemy HP model. The Crimson Knight can drop the Secret die Sanguine.
- Stage mode, Challenges and Ranger levels (`Config/Stages`, `Config/Challenges`, `Config/Ranger`). Worlds 1 to 3 are open to everyone; World 4 and the weekly Raid are admins only (`Shared/FeatureLocks`).
- Die upgrades (copies + gold, x6 damage and account crit at the top level), Dice Traits (Trait Crystals, `Rules/Traits`), evolution, a 66-dice roster ([DICE_CATALOG.md](DICE_CATALOG.md)), the rotating Roll banner, lobby leaderboards (`Rules/Leaderboard`), admin gifts (`Config/Gifts`), the DR Restore product and a 150-step trophy road.

## Candidate order

| # | Candidate | Headline | Content | Status |
|---|---|---|---|---|
| 1 | v1.10 | Shattered Isles | A new world, special dice, new mutators | Partly: worlds 2 and 3 are open, see below |
| 2 | v1.20 | Treasure Defense | Vault-defence mode with Secure or Greed choices | Not implemented |
| 3 | v1.30 | Duel expansion | 2v2, mob sending, higher ranks, seasons | Not implemented |
| 4 | v1.40 | Guilds and Raids | Four-player raid bosses | Not implemented |
| 5 | v1.50 | Starfall Ascension | Dice mastery sidegrades, more dice | Partly: dice added since, no sidegrades |
| 6 | v1.60 | Corrupted Depths | Cavern branches, more weekly mutators | Partly: World 3 and Weekly Challenges exist |
| 7 | v1.70 | Season of Secrets | Secret dice with a quest route | Partly: four Secrets exist, see below |
| 8 | v2.00 | Grand Dice Update | Multi-world finale, accessibility and economy audit | Not implemented |

Updates 4 to 8 are flexible; check retention and fairness before locking any of them.

## Update 1: Shattered Isles

Status: **Partly.** Implemented: a second world with staged clears, a world HP modifier and reward multiplier, new bosses and an Icicle weapon drop (`Config/Stages.luau`, `Balance.World2`, `Shared/Bosses.luau`), but as **Infinite Rooms** (first Frost Peaks), not floating islands. Not implemented: the Shattered Isles theme, 100 staged waves (stages clear at waves 10-30, `Config/Stages`), the Storm Shards material (`Stages.Material` has per-stage materials DkMat / FpMat, currently not paid out: `Stages.Reward` says so), the mutators, the Tempest Leviathan, and the five special dice (no Gale, Stormcall, Swap, Anchor or Tempest in `Config/Dice.luau`). World 2 stages have x5 the HP of World 1 stages, not about 1.6.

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

Status: **Not implemented.** Today's Duel is 1v1 with three ranks (Bronze, Silver, Gold; DR keeps counting past Gold III), no seasons and no pressure meter (`Config/Rating.luau`, [DICE_RATING.md](DICE_RATING.md)).

Open ideas beyond today's Duel: 2v2 with shared team lives; a pressure meter that lets a player send a visible, capped mob packet to the opponent; ranks above Gold (Platinum, Diamond, Master, Champion); seasons with an archived reset; cosmetic-only seasonal rewards. Rules for any of these: no paid sabotage, normalised levels in ranked, anti-collusion and anti-forfeit-farming checks.

## Updates 4 to 8 in brief

Status: **4 Partly:** a two-player weekly Raid is built but admins only (`Config/Raids`); no guilds. **5 Partly:** many dice were added (roster now 66), Dice Mastery levels exist (`Progression.Mastery`) but not sidegrades. **6 Partly:** World 3 and a Weekly Challenge with a mutator exist (`Config/Challenges`); no separate leaderboards. **7 Partly:** four Secret dice exist. Abductor, Ruinshrine and Revenant share 0.01% of the Roll and Sanguine drops from the Crimson Knight; no quest route or seasonal events. **8 Not implemented.**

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
