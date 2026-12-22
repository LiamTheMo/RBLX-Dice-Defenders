# Quests V2: design (2026-12-16)

Status: IMPLEMENTED (2026-12-16, profile v23; not yet seen in Studio). Deviations from this design: the Daily / Weekly pick is a hashed walk per slot (never repeats the previous period, no Random); Pip5 / Pip7 count merge events that reach pip 5 / 7; CoopKills uses the lane kills of a Co-op run; the 12 counted runs a day cap applies to every quest counter; Dice Quest crystals total 188 and copies 192 (not 180 / 295 below); no per-die Titles are set yet (the Title hook is inert without `Titles.Granted`); the Event tab is empty until `Config/QuestEvents` gets entries and View is extended; no new remotes (ClaimQuest takes the `DQ_<die>_<slot>` ids). Original design text follows. The owner delegated every decision ("decide, record rulings, do not ask"). Numbers marked *tune* are first guesses to be checked in the sim. Player text is original, "shards" never "tablets", no anime names in any player string (the roster's anime column stays internal).

## 0. What exists today (read end to end)

| Piece | Where | Facts |
|---|---|---|
| Catalog | `src/server/Config/Quests.luau` | 24 quests: 9 Guide steps (G2 S1 G11 G3 G5 G6 G8 G9 G10) + GF completion; 5 Story (S2 wave 5, S4 wave 15, S5 wave 30, S6 wave 50, S7 25 runs); 5 Daily (D1-D3 kills 300/800/1500, D4 wave 30 x3, D5 wave 50 x5); 5 Weekly (W1 5000 kills, W2 wave 50 x10, W3 15000 kills, W4 wave 80 x10, W5 wave 100 x5). Daily and Weekly are fixed lists, not rotating. |
| Rules | `src/server/Rules/Quests.luau` | Progress is derived, never stored: one-time quests read profile stats (`Derived` table), Daily reads `profile.Daily.{Kills,Runs,Wave30,Wave50}`, Weekly reads `profile.Weekly.*`. `SettleRun` is the only place counters move and periods roll (effective day = max(Day(now), Daily.Day), so a backwards clock never reopens a day). `Claim` pays one `Rewards.Apply` bundle then writes the flag. Daily/Weekly claims roll a hidden bonus (`Config.Bonus`: 0.3% Rare die, 4% potion daily; 1.5% Epic die, 12% potion weekly). |
| Client | `src/client/Controllers/QuestLog/` (`QuestLog.luau`, `QuestLogic.luau`, `Tabs/Quests.luau`, `Detail.luau`, `Toolbar.luau`) | Tabs: All / Daily / **Infinite (always empty, "coming soon")** / Story / Event (actually shows Weekly). List left (~40%), detail right (~58%), claim button per card, red badge per tab, LazyFill cards, reset timers. Rows come from `Meta.Quests` (full list pushed on every Meta). Guidebook is a separate menu (`Guide/Guide.luau`) fed by `Section = "Guide"` rows. |
| Profile | `ProfileSchema.luau` (VERSION 22) | `Claimed` (one-time flags), `Daily` {Day, Kills, Runs, Wave30, Wave50, Claimed}, `Weekly` {Week, Kills, Runs, Wave50, Wave80, Wave100, Claimed}, `Stats` {Kills, Wins, Rolls, Tablets, Rerolls}, `RunsPlayed`, `BestWave`, `StagesCleared`, `Mastery[id].Xp` (waves fielded per die), `Dice[id]` {Level, Copies, Trait, Evo 0..2, Mas}, `Titles` {Equipped}, `Login.Streak`, `Rating.Wins/Losses`. |
| Reward types | `Rules/Rewards` bundle | Gold, Gems, TraitCrystals, Xp, Items (shards, materials), Dice (copies), Cosmetics, plus Quests-only `RandomDie = rarity`. No title field yet. |
| Titles | `Shared/TitleDefs.luau`, `Rules/Titles.luau` | 25 titles, all DERIVED from stats; only `Equipped` is stored. A concurrent agent is building the Titles menu; `docs/TITLES.md` does not exist yet. |
| Dice | `docs/DICE_ROSTER_V3.md` | 64 dice (20C 16R 12E 8L 4M 4S), 4 worlds. Evolution: Legendary 1 stage; Mythic and Secret 2 stages (`PipTiers.SecondEvo`); needs top level + world materials (`Rules/Evolution`). Pip 7 = `Board.MAX_PIP`; pip abilities at 3/5/7. Die mastery needs max level + copies (`DieMastery`). |
| Match | `Rules/Match.luau`, `Services/MatchService.luau` | In memory per seat: `summons`, `merges`, `kills`, `deck`. Kill attribution exists (`target.lastHit = {seat, cell, ab}`). Not persisted: summons, merges, peak pip, boss kills, per-die kills. Duels return before `SettleRun` (no run quests from duels). |

### Problems found

1. Story quests are wave milestones that duplicate `BestWave`, Titles (T11-T15), Milestones and Achievements. Starter Commons end around wave 15, so S5 (30) and S6 (50) are far off while S2 (wave 5) is a trivial free 100 gems.
2. Dailies D4 and D5 and weeklies W2, W4, W5 ask for waves 30 to 100, 3 to 10 times. Almost no player can do that: those cards are dead weight and teach nothing (day-7 retention is 0.57%).
3. Dailies and weeklies are fixed, so they never feel new. Nominal max is about 1,000 gems/day plus 10,000 gems/week, of which most is unreachable.
4. No quest touches the dice, the game's centre: nothing for merging, pips, evolving, masteries, boss kills, stages or duels.
5. The "Infinite" tab is an empty placeholder and the "Event" tab secretly shows Weekly.

## 1. Verdict on Story quests

**REMOVE the Story section and the Story tab. Replace it with a Dice Quests tab.** Reasons: (a) wave milestones already live in Titles, Milestones and Achievements; (b) they reward by account clock, not by the player's collection, so they never push the player toward a die they own; (c) the owner's idea (quests that unlock as you obtain dice) is the stronger retention loop: every roll or boss drop creates a new goal, so a player with 3 dice has 9 quests and a player with 40 has 120. "Reach wave 10" is not a quest anywhere; wave depth survives only as a Weekly band target and as Titles.

Rulings:

| # | Ruling |
|---|---|
| Q-R1 | S2, S4, S5, S6, S7 are retired. Their ids stay reserved forever (saved flags). |
| Q-R2 | The Guidebook stays the onboarding path (`Guide=true` mechanism untouched) and gets a Chapter II of 6 steps. |
| Q-R3 | Daily and Weekly become ROTATING sets chosen server-side from pools (same set for everyone that day or week). |
| Q-R4 | Every Daily is doable by a starter player (starter Commons, wave ~15) in two or three runs. Veterans get depth from Weekly and Dice quests, not bigger dailies. |
| Q-R5 | Dice quests are one-time per die (a ladder of 3 or 4), parameterised by a template, with 8 hand-written showcase dice. |
| Q-R6 | Event tab stays as a hook (empty config, JJK world 4 later). |
| Q-R7 | Rewards of Dice quests are mostly the die's own resources (copies, Trait Crystals, a Title hook) plus modest gems. No quest ever pays a whole new die except the Guide final. |
| Q-R8 | Quest progress is server-authoritative and counted only at run settle, from runs that pass the Active rule (section 6). |

## 2. New structure (fits the existing 5-tab strip)

The tab strip (`Tabs/Quests.luau` `TABS`) keeps five slots, so the UI change is small: Infinite becomes Dice, Story becomes Weekly, Event becomes the real Event hook.

| Tab | Content | Resets | Cards | Source |
|---|---|---|---|---|
| All | Everything claimable first, then open | n/a | n/a | derived |
| Daily | 4 quests (one per slot: Fight, Build, Explore, Care) + the Daily Chest (claim all 4) | 00:00 UTC | 5 | pools in section 4.1 |
| Weekly | 3 quests (one per band: Grind, Skill, Collect) + the Weekly Chest (claim all 3) | Monday 00:00 UTC | 4 | pools in section 4.2 |
| Dice | One card per OWNED die (icon, 3 or 4 progress pips, total), unowned dice shown as greyed "?" cards at the bottom. Tap a die: the detail panel lists its quests with a claim each | never | up to 64 | section 5 |
| Event | Empty today ("No event right now"); hook: `Config/QuestEvents.luau` list of `{Id, From, To, World, Quests}` | event window | 0 | section 4.5 |
| Guidebook (separate menu) | Chapter I (9 steps, unchanged) + Chapter II (6 steps) | never | 15 + 2 finals | section 4.3 |

Counts: Daily pool 20 (4 shown), Weekly pool 12 (3 shown), Guide 15 steps + 2 finals, Dice quests 200 (64 dice), Chests 2. Total definitions about 250, but only about 50 are hand-written (pools + guide); the 200 dice quests come from one template and the table in section 5.

### Quest card (icon-led, same on phone and desktop)

Card = left: big icon (die icon, enemy/wave icon, currency icon; never a text label as the main cue); middle: name (one line, `Kit.fit`), progress bar with "n / goal" text; right: reward pills (gem, coin, crystal, shard icons with amounts, the existing `rewardPill`) and the claim button (states Claim / Claimed / Incomplete, existing). Dice tab card: die icon with rarity rim, 3 or 4 round pips under it (grey, filled, gold when claimed) and one red dot when anything is claimable. Locked die: dimmed icon, lock glyph, no text except the name. Keep the 58 px top bar clearance and the existing 130 px row height. The Daily and Weekly tabs show a countdown timer pill (existing `SetResetText`). Chest row: a chest icon, 4 (or 3) small ticks, claimable when all done.

### Claim flow

Unchanged transport: the client sends `ClaimQuest(id)`, server `Claims.Claim` routes by id, `Quests.Claim` validates (id known, period current, progress >= goal, not claimed, die owned for DQ ids, Guide order for guide steps), builds one `Rewards.Apply` bundle, writes the flag in the same non-yielding step, rolls the hidden bonus (daily and weekly only), returns, and the next Meta push repaints. Add "Claim all" to the detail panel (already has `ClaimAllCount`).

## 3. Triggers: what exists vs what is new

| Event / counter | Exists? | Where it is read or must be written |
|---|---|---|
| Kills (run, day, week) | Exists | `SettleRun` `kills` -> `Daily.Kills`, `Weekly.Kills`, `Stats.Kills` |
| Runs played | Exists | `Daily.Runs`, `Weekly.Runs`, `RunsPlayed` |
| Waves reached (BestWave, runs reaching N) | Exists (Wave30/50/80/100 counters) | stays only for Weekly Skill band, thresholds moved to 12/20/30 |
| Rolls | Exists total (`Stats.Rolls`), no daily | `Rules/Roll` end: add to Daily/Weekly counters |
| Shard used | Exists total (`Stats.Tablets`) | `Rules/Bag` L106: add daily/weekly |
| Trait reroll | Exists total (`Stats.Rerolls`) | `Rules/Traits` L64: add daily/weekly |
| Login claimed | Exists (`Login.Streak`) | Guide only |
| Dice owned, level, Evo, Mas, copies | Exists (derived from `profile.Dice`) | no tracking needed: Q3 and Q4 of every die are derived |
| Duel wins | Exists total (`Rating.Wins`) | needs a per-day counter, human opponents only (`DuelSettle`, `vsBot == false`) |
| Stage clear | Partly: `StagesCleared` is first-clear flags only | every clear must bump a counter (`SettleRun`, `stage` param) |
| Summons (per run) | In memory only (`seat.summons`) | persist: pass through to `SettleRun` |
| Merges (per run) | In memory only (`seat.merges`) | persist: same |
| Peak pip per die type in a run | **New** | `Match.TryMerge` and summon: `seat.peak[type] = max(...)` |
| Kills with die type X | **New** | kill path (Match L1949, uses `enemy.lastHit.cell` -> board type): `seat.killsBy[type] += 1` |
| Boss last hits with die type X | **New** | same path, `enemy.kind == "Boss"`: `seat.bossBy[type] += 1`; also `seat.bossKills` |
| Upgrades (level ups) | **New** counter (state exists as derived) | `handleUpgrade`: daily/weekly counter |
| Evolve / mastery raise events | **New** daily counter (state is derived) | `handleEvolveDie`, mastery remote |
| Co-op run played | **New** | `match.mode == "Coop"` at settle |
| World of the run | Exists (`match.world`) | event hook and "clear in world N" |

New persistent per-run values passed into `SettleRun` as one table `runStats = { Summons, Merges, BossKills, Peak = {[type]=pip}, KillsBy = {[type]=n}, BossBy = {[type]=n}, Coop = bool, Stage = bool }`. No client-supplied number is ever used.

## 4. Quest lists

All ids below are final and never reused. Rewards: G = gems, Au = gold, C = Trait Crystals, S = shard id. *tune*.

### 4.1 Daily pool (20 defs, 4 shown: one per slot, UTC day seed)

Selection: `Quests.DailySet(day)` = for each slot, `Random.new(day * 7919 + slotIndex)` picks one def, rerolling once if it equals yesterday's pick (computed the same way). Pure and testable; no storage.

| Id | Slot | Text | Counter | Goal | Reward |
|---|---|---|---|---|---|
| DA1 | A Fight | Defeat 300 enemies | Kills | 300 | 60 G, 250 Au |
| DA2 | A Fight | Defeat 600 enemies | Kills | 600 | 80 G, 350 Au |
| DA3 | A Fight | Defeat 5 bosses | BossKills | 5 | 80 G, 1 Common shard |
| DA4 | A Fight | Defeat 150 enemies in Co-op | CoopKills | 150 | 70 G, 300 Au |
| DA5 | A Fight | Win 3 runs reaching wave 10 | Wave10 | 3 | 90 G, 1 Rare shard |
| DB1 | B Build | Summon 60 dice | Summons | 60 | 60 G, 250 Au |
| DB2 | B Build | Merge dice 25 times | Merges | 25 | 70 G, 300 Au |
| DB3 | B Build | Reach pip 5 on any die | Pip5 | 1 | 70 G, 1 Common shard |
| DB4 | B Build | Reach pip 7 on any die | Pip7 | 1 | 110 G, 1 Rare shard |
| DB5 | B Build | Summon 120 dice | Summons | 120 | 90 G, 400 Au |
| DC1 | C Explore | Finish 3 runs | Runs | 3 | 70 G, 300 Au |
| DC2 | C Explore | Clear any stage | StageClears | 1 | 90 G, 1 Rare shard |
| DC3 | C Explore | Clear 2 stages | StageClears | 2 | 120 G, 1 Epic shard |
| DC4 | C Explore | Play 1 Co-op run | CoopRuns | 1 | 70 G, 300 Au |
| DC5 | C Explore | Reach wave 12 in a run | Wave12 | 1 | 80 G, 1 Common shard |
| DD1 | D Care | Level up a die | Upgrades | 1 | 70 G, 300 Au |
| DD2 | D Care | Roll 3 dice | Rolls | 3 | 80 G, 1 C |
| DD3 | D Care | Win a duel against a player | DuelWins | 1 | 90 G, 1 C |
| DD4 | D Care | Reroll a trait | Rerolls | 1 | 60 G, 1 C |
| DD5 | D Care | Use 2 shards | Shards | 2 | 60 G, 300 Au |

Daily Chest (id `DCH`, claimable when all 4 shown dailies are claimed): 100 G, 2 C, 1 Rare shard, plus the existing hidden bonus roll. Per-quest total about 70 to 90 G, so a full day = about 300 G + 100 G chest = about 400 G, 8 C and a few shards.

### 4.2 Weekly pool (12 defs, 3 shown: one per band, week seed)

| Id | Band | Text | Counter | Goal | Reward |
|---|---|---|---|---|---|
| WG1 | Grind | Defeat 3,000 enemies | Kills | 3000 | 450 G, 1,500 Au, 3 Rare shards |
| WG2 | Grind | Defeat 8,000 enemies | Kills | 8000 | 650 G, 2,500 Au, 2 Epic shards |
| WG3 | Grind | Finish 20 runs | Runs | 20 | 500 G, 2,000 Au |
| WG4 | Grind | Summon 600 dice | Summons | 600 | 500 G, 2,000 Au |
| WS1 | Skill | Reach wave 20, 3 times | Wave20 | 3 | 600 G, 2 Epic shards |
| WS2 | Skill | Reach wave 30 once | Wave30 | 1 | 700 G, 3 C, 1 Legendary shard |
| WS3 | Skill | Defeat 40 bosses | BossKills | 40 | 600 G, 2 Epic shards |
| WS4 | Skill | Reach pip 7 on 10 dice (total) | Pip7 | 10 | 600 G, 3 C |
| WC1 | Collect | Clear 6 stages | StageClears | 6 | 600 G, 3 C, 1 Epic shard |
| WC2 | Collect | Level up dice 8 times | Upgrades | 8 | 500 G, 3 C |
| WC3 | Collect | Win 5 duels against players | DuelWins | 5 | 600 G, 5 C |
| WC4 | Collect | Roll 25 dice | Rolls | 25 | 700 G, 5 C (a gem refund of the cost shape: net positive but small) |

Weekly Chest (`WCH`, all 3): 500 G, 5 C, 1 Legendary shard, plus the hidden bonus roll. A full week = about 1,500 G + 500 G chest = about 2,000 G.

### 4.3 Guide (Guidebook menu)

Chapter I is unchanged (ids, order, rewards, `GF`). `GF`'s Goal stays 9 and counts only steps with `Chapter = 1` (missing Chapter = 1). Chapter II appends after GF, paid in order like Chapter I, with its own final `GF2` (row Section `GuideFinal`; the client already finds one final row, so it must now find one per chapter).

| Id | Step | Counter | Goal | Reward |
|---|---|---|---|---|
| G12 | Summon 20 dice in runs | Stats.Summons | 20 | 300 Au, 100 G |
| G13 | Merge 10 pairs | Stats.Merges | 10 | 400 Au, 100 G |
| G14 | Reach pip 5 with a die | Stats.PeakPip | 5 | 500 Au, 150 G |
| G15 | Clear Rift Dungeon, Stage 1 | StagesCleared count | 1 | 600 Au, 200 G |
| G16 | Level a die to 3 | derived (max Level) | 3 | 600 Au, 150 G, 2 C |
| G17 | Claim a Dice quest | DiceQuestClaims | 1 | 800 Au, 250 G |
| GF2 | Guidebook II complete | GuideClaimed (Chapter 2) | 6 | 3,000 Au, 600 G, 5 C, 1 random Epic die |

Reasoning: Chapter I teaches menus (roll, equip, play, shard, upgrade, reroll, claim, code). Chapter II teaches the loop (summon, merge, pip, stage, level) and ends by pushing the player into the Dice tab. Evolve is deliberately not a guide step (Legendary and up, far away); it is the Q3 of the Legendary dice quests.

### 4.4 Quest log `Tabs/Quests` mapping

`Section` values emitted by `Quests.View`: `Daily`, `Weekly`, `Dice` (compact, see 6), `Guide`, `GuideFinal`, `Event`. `Story` is gone.

### 4.5 Event hook

`Config/QuestEvents.luau` returns an empty frozen list now. Entry shape: `{ Id = "EV_W4", From = unix, To = unix, World = 4, Quests = { {Id = "EV_W4_1", Text, Counter, Goal, Reward} } }`. Counters are the same run counters filtered by `match.world`; ids `EV_<event>_<n>`; progress in `profile.Event = { Id, Counters, Claimed }`, wiped when a different event id starts. Not built in this phase; the tab just shows its empty message until the list has an active entry.

## 5. Dice quests

Template (every die, ladder of 3, or 4 for Mythic and Secret):

| Slot | Name pattern | Condition | Tracking | Unlocks when |
|---|---|---|---|---|
| Q1 Field Test | per die (table) | Common to Legendary: defeat K enemies with the die (last hit by it). Mythic and Secret: land the last hit on B bosses with it | `KillsBy[id]` or `BossBy[id]`, cumulative, persisted | die owned |
| Q2 Peak Form | per die | merge it to pip P in one run (stage or Infinite) | `Peak[id]` best pip ever, persisted (run value maxed in) | Q1 not required (all open at once) |
| Q3 | per die | Common, Rare, Epic: raise it to Level N. Legendary, Mythic, Secret: Evolve to stage 1 | derived from `profile.Dice[id].Level / .Evo` | die owned |
| Q4 (Mythic, Secret only) | per die | Evolve to stage 2 | derived from `.Evo >= 2` | die owned |

Numbers by rarity (*tune*, check in the sim):

| Rarity | Dice | Q1 | Pip (Q2) | Q3 | Quests/die | Gems per quest | Crystals per quest | Copies per quest | Gems/die |
|---|---|---|---|---|---|---|---|---|---|
| Common | 20 | 250 kills | 4 | Level 6 | 3 | 40 / 60 / 100 | 0 / 0 / 0 | 1 / 1 / 2 | 200 |
| Rare | 16 | 300 kills | 5 | Level 6 | 3 | 60 / 90 / 150 | 0 / 0 / 0 | 1 / 1 / 1 | 300 |
| Epic | 12 | 400 kills | 5 | Level 5 | 3 | 100 / 150 / 250 | 0 / 0 / 1 | 1 / 0 / 1 | 500 |
| Legendary | 8 | 500 kills | 6 | Evolve I | 3 | 150 / 250 / 500 | 0 / 2 / 3 | 0 / 1 / 1 | 900 |
| Mythic | 4 | 3 boss last hits | 6 | Evolve I, II | 4 | 250 / 350 / 500 / 500 | 2 / 3 / 5 / 5 | 0 / 1 / 1 / 1 | 1,600 |
| Secret | 4 | 2 boss last hits | 7 | Evolve I, II | 4 | 350 / 450 / 700 / 700 | 3 / 4 / 6 / 6 | 0 / 1 / 1 / 1 | 2,200 |

Gold = 1.5 x gems on every quest (`Balance.GoldPerGem`). The LAST quest of every Mythic and Secret die also carries `Title = "DQT_<id>"` (hook, section 7). The last quest of every other die carries no title. Total: 200 quests, 37,200 gems, 188 crystals, 192 copies (as built), one time, across the whole roster (a full-roster player is months in; compare 4,800 gems per week from login alone).

Level targets sanity: copies to Level 6 are 16 (Common), 11 (Rare); Level 5 is 6 (Epic) from `Progression.DieLevel.CopiesBy`. Evolve costs world materials and needs the top level (`Rules/Evolution`).

Anti-grind: Q1 counts kills across ALL modes that reach `SettleRun`, cumulative; Q2 keeps only the best pip, so a one-off pays; Q3 and Q4 are state, so they cannot be farmed or lost.

### Per-die table (all 64)

Names are the quest titles (original; internal anime links are not used). Numbers follow the rarity table.

| Id | Name | Rarity | Q1 Field Test | Q2 Peak Form | Q3 | Q4 | Names (Q1 / Q2 / Q3 / Q4) | Gems |
|---|---|---|---|---|---|---|---|---|
| C01 | Manacite | Common | 250 kills | Pip 4 | Level 6 | - | Shard Spark / Gem Glow / Brimming Core | 200 |
| C02 | Flurry | Common | 250 kills | Pip 4 | Level 6 | - | Quick Hands / Blur of Blades / Razor Rush | 200 |
| C03 | Mauler | Common | 250 kills | Pip 4 | Level 6 | - | First Maul / Bear Down / Brute Force | 200 |
| C04 | Venomfang | Common | 250 kills | Pip 4 | Level 6 | - | First Sting / Toxic Peak / Deep Venom | 200 |
| C05 | Deadeye | Common | 250 kills | Pip 4 | Level 6 | - | Dead Aim / Long Shot / Steady Hand | 200 |
| C06 | Ripple | Common | 250 kills | Pip 4 | Level 6 | - | First Ripple / Rising Tide / Deep Water | 200 |
| C07 | Voltnap | Common | 250 kills | Pip 4 | Level 6 | - | Light Sleeper / Thunder Nap / Storm Dream | 200 |
| C08 | Feral | Common | 250 kills | Pip 4 | Level 6 | - | Wild Start / Fang and Claw / Unleashed | 200 |
| C09 | Corvid | Common | 250 kills | Pip 4 | Level 6 | - | Scout Ahead / Murder Flight / Dark Wings | 200 |
| C10 | Ribbonlash | Common | 250 kills | Pip 4 | Level 6 | - | First Lash / Whip Dance / Silk Storm | 200 |
| C11 | Hustle | Common | 250 kills | Pip 4 | Level 6 | - | Fast Start / Full Sprint / Second Wind | 200 |
| C12 | Telekin | Common | 250 kills | Pip 4 | Level 6 | - | Mind Over / Force Palm / Open Mind | 200 |
| C13 | Paper Tag | Common | 250 kills | Pip 4 | Level 6 | - | First Seal / Tag Chain / Sealed Fate | 200 |
| C14 | Lucky Cat | Common | 250 kills | Pip 4 | Level 6 | - | Lucky Start / Nine Lives / Fortune Paws | 200 |
| C15 | Shapeling | Common | 250 kills | Pip 4 | Level 6 | - | Take Shape / Shifting Form / Second Skin | 200 |
| C16 | Echo Fist | Common | 250 kills | Pip 4 | Level 6 | - | First Echo / Double Strike / Ringing Blow | 200 |
| C17 | Hushword | Common | 250 kills | Pip 4 | Level 6 | - | Quiet Start / Spoken Doom / Voice Lost | 200 |
| C18 | Glaive | Common | 250 kills | Pip 4 | Level 6 | - | Spear Point / Reach Out / Sharpened Edge | 200 |
| C19 | Mender | Common | 250 kills | Pip 4 | Level 6 | - | First Mend / Patch Work / Whole Again | 200 |
| C20 | Poppet | Common | 250 kills | Pip 4 | Level 6 | - | Pin Prick / Doll Chorus / Stitched Soul | 200 |
| R01 | Verdict | Rare | 300 kills | Pip 5 | Level 6 | - | Rank Check / Final Grade / Seal of Merit | 300 |
| R02 | Bounty | Rare | 300 kills | Pip 5 | Level 6 | - | First Bounty / Big Game / Payday | 300 |
| R03 | Swarmer | Rare | 300 kills | Pip 5 | Level 6 | - | Hive Start / Thick Swarm / Queen's Call | 300 |
| R04 | Gate Hound | Rare | 300 kills | Pip 5 | Level 6 | - | Fetch / Three Heads / Gatekeeper | 300 |
| R05 | Haze | Rare | 300 kills | Pip 5 | Level 6 | - | Into the Haze / Fog of War / Clear Skies | 300 |
| R06 | Papilio | Rare | 300 kills | Pip 5 | Level 6 | - | First Flutter / Wing Storm / Chrysalis | 300 |
| R07 | Taiko | Rare | 300 kills | Pip 5 | Level 6 | - | First Beat / Drum Roll / Thunder Drums | 300 |
| R08 | Bamboo | Rare | 300 kills | Pip 5 | Level 6 | - | Green Shoot / Tall Grove / Bamboo Forest | 300 |
| R09 | Silkflip | Rare | 300 kills | Pip 5 | Level 6 | - | First Flip / Twist and Turn / Silk Thread | 300 |
| R10 | Maleye | Rare | 300 kills | Pip 5 | Level 6 | - | Evil Glance / Hex Sight / Lingering Gaze | 300 |
| R11 | Bassline | Rare | 300 kills | Pip 5 | Level 6 | - | Sound Check / Drop the Bass / Full Mix | 300 |
| R12 | Brolly | Rare | 300 kills | Pip 5 | Level 6 | - | Light Rain / Open Umbrella / Storm Cover | 300 |
| R13 | Hemobow | Rare | 300 kills | Pip 5 | Level 6 | - | First Draw / Crimson Arc / Bloodlet | 300 |
| R14 | Duskveil | Rare | 300 kills | Pip 5 | Level 6 | - | Evening Fall / Dusk Curtain / Night Shroud | 300 |
| R15 | Clapswap | Rare | 300 kills | Pip 5 | Level 6 | - | First Clap / Swap Meet / Switcheroo | 300 |
| R16 | Vowcoin | Rare | 300 kills | Pip 5 | Level 6 | - | Coin Toss / Sworn Oath / Heavy Purse | 300 |
| E01 | Umbra | Epic | 400 kills | Pip 5 | Level 5 | - | Cast a Shadow / Deep Umbra / Shade Lord | 500 |
| E02 | Effigy | Epic | 400 kills | Pip 5 | Level 5 | - | Raise an Effigy / Living Statue / Idol Worship | 500 |
| E03 | Rimelord | Epic | 400 kills | Pip 5 | Level 5 | - | First Frost / Rime Court / Winter's Law | 500 |
| E04 | Ardent | Epic | 400 kills | Pip 5 | Level 5 | - | First Ember / Burning Zeal / Ardent Heart | 500 |
| E05 | Penance | Epic | 400 kills | Pip 5 | Level 5 | - | Atonement / Heavy Chains / Penance Paid | 500 |
| E06 | Scargale | Epic | 400 kills | Pip 5 | Level 5 | - | Wind Cut / Scar Storm / Gale Force | 500 |
| E07 | Grasp | Epic | 400 kills | Pip 5 | Level 5 | - | Reaching Hand / Iron Grasp / Held Fast | 500 |
| E08 | Dissonance | Epic | 400 kills | Pip 5 | Level 5 | - | Off Key / Clashing Chords / Pure Discord | 500 |
| E09 | Snapfist | Epic | 400 kills | Pip 5 | Level 5 | - | Quick Snap / Fist Frenzy / Knuckle Law | 500 |
| E10 | Shadowpack | Epic | 400 kills | Pip 5 | Level 5 | - | Pack Call / Hunting Pack / Alpha Shadow | 500 |
| E11 | Soulmold | Epic | 400 kills | Pip 5 | Level 5 | - | Soft Clay / Shaped Spirit / Soul Sculptor | 500 |
| E12 | Black Spark | Epic | 400 kills | Pip 5 | Level 5 | - | First Spark / Flash Point / Black Lightning | 500 |
| L01 | Carapax | Legendary | 500 kills | Pip 6 | Evolve I | - | Hard Shell / Tight Armor / Moulting | 900 |
| L02 | Warchant | Legendary | 500 kills | Pip 6 | Evolve I | - | Rally Cry / War Song / Banner Raised | 900 |
| L03 | Lunaris | Legendary | 500 kills | Pip 6 | Evolve I | - | Moonrise / Silver Tide / Lunar Crown | 900 |
| L04 | Dream Rail | Legendary | 500 kills | Pip 6 | Evolve I | - | All Aboard / Express Line / Last Station | 900 |
| L05 | Gigabot | Legendary | 500 kills | Pip 6 | Evolve I | - | Power On / Mecha March / Overclock | 900 |
| L06 | Phantom | Legendary | 500 kills | Pip 6 | Evolve I | - | Haunt / Linked Souls / Phantom Rite | 900 |
| L07 | Sealcube | Legendary | 500 kills | Pip 6 | Evolve I | - | Seal Placed / Locked Cube / Broken Seal | 900 |
| L08 | Arbiter | Legendary | 500 kills | Pip 6 | Evolve I | - | Judge's Gavel / Fair Verdict / Final Ruling | 900 |
| M01 | Dreadwing | Mythic | 3 boss last hits | Pip 6 | Evolve I | Evolve II | Wing Beat / Dread Peak / Dragon Descent / Skyfall | 1600 |
| M02 | Solstice | Mythic | 3 boss last hits | Pip 6 | Evolve I | Evolve II | Dawn Strike / Sun Peak / Eclipse / High Noon | 1600 |
| M03 | Hellrush | Mythic | 3 boss last hits | Pip 6 | Evolve I | Evolve II | Hell Gate / Rush Hour / Inferno Form / Hellbent | 1600 |
| M04 | Twin Void | Mythic | 3 boss last hits | Pip 6 | Evolve I | Evolve II | Void Walker / Twin Peak / Two Become One / Void Eternal | 1600 |
| S01 | Abductor | Secret | 2 boss last hits | Pip 7 | Evolve I | Evolve II | Tractor Beam / Mothership Peak / Abduction / Total Takeover | 2200 |
| S02 | Ruinshrine | Secret | 2 boss last hits | Pip 7 | Evolve I | Evolve II | Shrine Awakens / Ruin Peak / Desecration / Shrine of Ruin | 2200 |
| S03 | Revenant | Secret | 2 boss last hits | Pip 7 | Evolve I | Evolve II | Shadow Roll / Sovereign Peak / Arise / Monarch Reborn | 2200 |
| S04 | Sanguine | Secret | 2 boss last hits | Pip 7 | Evolve I | Evolve II | First Blood / Crimson Peak / Red Ascension / Blood Eternal | 2200 |

Total one-time gems: 37200


### Showcase dice (hand-written flavour on top of the template)

Same conditions, richer text and an extra reward line. The implementer stores them as optional `Desc` overrides in `DiceQuestDefs`.

| Die | Q1 | Q2 | Q3 / Q4 | Extra |
|---|---|---|---|---|
| M04 Twin Void | "Void Walker: finish 3 bosses with the final blow from Twin Void." | "Twin Peak: merge Twin Void to pip 6." | "Two Become One: awaken Twin Void." / "Void Eternal: awaken it a second time." | Title "Voidbound" |
| S03 Revenant | "Shadow Roll: take the last hit on 2 bosses with the Revenant." | "Sovereign Peak: bring the Revenant to pip 7." | "Arise: awaken it." / "Monarch Reborn: awaken it again." | Title "Risen" |
| S04 Sanguine | "First Blood: land the last hit on 2 bosses with Sanguine." | "Crimson Peak: pip 7." | "Red Ascension" / "Blood Eternal" | Title "Crimson Court" |
| M01 Dreadwing | "Wing Beat: 3 boss last hits." | "Dread Peak: pip 6." | "Dragon Descent" / "Skyfall" | Title "Skyfallen" |
| S01 Abductor | "Tractor Beam: 2 boss last hits." | "Mothership Peak: pip 7." | "Abduction" / "Total Takeover" | Title "Beyond the Veil" |
| S02 Ruinshrine | "Shrine Awakens: 2 boss last hits." | "Ruin Peak: pip 7." | "Desecration" / "Shrine of Ruin" | Title "Shrinebreaker" |
| M02 Solstice | "Dawn Strike: 3 boss last hits." | "Sun Peak: pip 6." | "Eclipse" / "High Noon" | Title "Sunwarden" |
| M03 Hellrush | "Hell Gate: 3 boss last hits." | "Rush Hour: pip 6." | "Inferno Form" / "Hellbent" | Title "Hellbent" |

Titles are the hook names only: the Titles agent owns real names, colours and ids.

## 6. Data model, migration and anti-exploit

### 6.1 Profile additions (ProfileSchema v22 -> v23)

| Field | Shape | Notes |
|---|---|---|
| `DiceQuests` | `{ [dieId] = { Kills = n, Boss = n, Pip = 0..7, Claimed = { ["1"]=true, ... } } }` | cleaned against `Dice.Types`; `Claimed` keyed by slot as a string (numeric keys drop in DataStores, same as `Mastery.Claimed`); entry created lazily when the die first scores; `count()` clamped to `Economy.MAX` |
| `Daily` | `{ Day, C = { [counter]=n }, Claimed = { [id]=true } }` | `C` keys whitelisted from `Config.Counters`; replaces the four fixed fields |
| `Weekly` | `{ Week, C = {...}, Claimed = {...} }` | same; chest flags `DCH` and `WCH` live in `Claimed` |
| `Stats` | add `Summons, Merges, PeakPip, Evolves, DiceQuestClaims, StageClears` | all `count()`-cleaned, default 0 |
| `Titles.Granted` | `{ [titleId]=true }` | hook only; `Rules/Titles.Earned` ORs it with the derived ones |
| `Event` | `{ Id = "", C = {}, Claimed = {} }` | hook, empty |

### 6.2 Migration (a v22 -> v23 step in `MIGRATIONS`; data is a deep copy)

1. Retire: `Config/Quests` gains `Retired = { S2, S4, S5, S6, S7, D1..D5, W1..W5 }`. These ids stay in `ById` marked `Retired = true` (so `Derived.QuestsClaimed`, which does `Config.ById[id].Guide`, never indexes nil), and `cleanFlags` keeps them in `Claimed`.
2. No lost rewards: for each retired Story quest not yet claimed whose old condition is met (BestWave or RunsPlayed from the profile), the step adds its Gold and Gems straight into the copied profile and sets `Claimed[id] = true`. The flag and the payment are written together in the one migration, so a second load (version already 23) pays nothing: no double pay. Daily/Weekly retired claims are per period and simply expire; a player who already claimed old D/W quests today can claim new ones: accepted, one time, at most about 1,000 gems.
3. Convert counters: old `Daily.Kills/Runs/Wave30/Wave50` and `Weekly.Kills/Runs/Wave50/...` are folded into `C` (`Kills`, `Runs`, wave counters as `Wave30` etc.), `Claimed` of retired ids cleared.
4. `DiceQuests = {}`: no back-fill needed for Q3 and Q4 (derived), so a player who already evolved Twin Void sees it complete immediately. Q1 and Q2 start at 0: stated, fair (lifetime kills with a die were never recorded). `Stats.Summons/Merges/PeakPip` start at 0 (Chapter II steps are cheap).
5. Version flag: `ProfileSchema.VERSION = 23` is the only gate. `Stats.QuestsV2` is not needed.
6. Guide: unchanged ids and flags; a player who claimed `GF` is unaffected; Chapter II is simply new rows below it.

### 6.3 Anti-exploit

| Rule | How |
|---|---|
| Server only | All counters are written inside `SettleRun` from `runStats` produced by the match, never from a remote argument. `ClaimQuest` only carries an id. |
| Active run | A run counts for quests only if `waves >= 5` AND `runStats.Summons >= 8` AND the seat merged at least once. A solo AFK that sits at wave 8 with no summons earns nothing. |
| Bots | Duels are not settled by `SettleRun`; Duel quests count only when `vsBot == false`. Co-op: each seat's own `Summons/Merges` apply the Active rule, so a seat riding a partner scores nothing; the lane kill total is split by `owner.kills` (existing per-seat counter) for the CoopKills def. |
| Per-day caps | Each daily counter increment is capped per run (`Kills` 20,000, `Runs` +1, `StageClears` +1, `BossKills` 60) and `Economy.MAX`; at most 12 runs/day count for quests. |
| Stage clears | Count only on a real `stage.Flag` clear (existing path), once per run id (`LastRewardRunId` already blocks replays). |
| Dice ownership | `DQ_*` claims fail with `NotOwned` if the die is not in `profile.Dice`; counters are only credited to dice in the seat's deck. |
| Clock | Reuse effective-day/week rule (never reopens a claimed day or week). |
| Idempotent claims | Flag set in the same non-yielding step as `Rewards.Apply`; a rejected bundle changes nothing. |
| Bonus roll | Chest and quest bonus rolls keep their tiny odds; no hidden die from one-time dice quests. |

## 7. Titles hook

Add optional `Reward.Title = "<TitleDefs id>"` (string). `Quests.Claim`, after a successful `Rewards.Apply`, sets `profile.Titles.Granted[id] = true`. `Rules/Titles.Earned` must OR `Granted` with the derived rule; `cleanTitles` keeps `Granted` entries that exist in `TitleDefs`. Until the Titles agent defines `DQT_*` ids, the implementer leaves `Title` unset on all defs (the field is read but nil) and records the pending names in the table above; no quest breaks while the title ids are absent.

## 8. Economy impact

Reference income (from the code): a run to wave 15 pays about 530 gems (240 base x `InfiniteMul.Gems` 2.2); login 7-day cycle = 5,000 gems per week; a roll costs 100 gems; old nominal quest income was up to about 1,000 gems/day + 10,000 gems/week.

| Source | New gems/day (max) | Notes |
|---|---|---|
| Dailies (4 + chest) | about 400 | plus about 8 crystals and shards |
| Weeklies (3 + chest) | about 2,000 per week = about 285/day | |
| Recurring total | about 690/day | about equal to login (714/day) and about 1.3 starter runs; old nominal was about 2,400/day but unreachable (wave 30 to 100 asks) |
| Dice quests (one time) | 37,200 total, about 200 to 2,200 per die | released slowly: they pay as the player owns, upgrades and evolves |
| Guide Chapter II | 1,550 + GF2 600 + an Epic die | one time, first day |

Net: realistic payout rises (every card is reachable), nominal ceiling falls about 70%. Risk to watch: copies from dice quests (295 total) are a small extra roll currency; the sim (3 bots) should confirm they do not move the "starter Commons end about wave 15" target.

## 9. Implementation plan (for the implementer agent)

Order: data and rules first (headless, with specs), then Match tracking, then migration, then UI.

1. `src/shared/DiceQuestDefs.luau` (new, pure): the rarity table, per-die names (section 5), showcase overrides, `Quests(id)` returning the 3 or 4 defs, `Goal(id, slot)`, `Reward(id, slot)`. Used by server and client so Meta does not ship 200 rows.
2. `src/server/Config/Quests.luau`: delete S2-S7, D1-D5, W1-W5 defs, add `Retired`, `Daily.Pool` (20), `Weekly.Pool` (12), Chapter II steps, `GF2`, chests, `Counters` whitelist, empty `QuestEvents`.
3. `src/server/Rules/Quests.luau`: `DailySet`, `WeeklySet`, generic counter progress (`C[counter]`), `status` for `DQ_<die>_<n>` ids (derived Q3/Q4, stored Q1/Q2), chest ids, `Title` grant, `View` emits `Daily`, `Weekly`, compact `Dice` (`{Id, Kills, Boss, Pip, Claimed}` per owned die) and `Guide`; `SettleRun` takes `runStats` and applies the Active rule and caps. Keep `Claim`, `rollBonus` untouched in shape.
4. `src/server/Rules/Match.luau` (+ `MatchService`): seat fields `peak`, `killsBy`, `bossBy`, `bossKills`; set in `TryMerge`, the summon path, and the kill path (L1949, via `enemy.lastHit`). Pass them to `SettleRun`.
5. Small hooks: `Rules/Roll` (Rolls), `Rules/Bag` (Shards), `Rules/Traits` (Rerolls), `handleUpgrade` (Upgrades), `handleEvolveDie` (Evolves), `DuelSettle` (DuelWins, humans only): each bumps `Daily.C` and `Weekly.C` through one `Quests.Bump(profile, counter, n, now)` helper that rolls the period.
6. `ProfileSchema.luau`: v23, new fields, `cleanDaily/cleanWeekly/cleanDiceQuests`, migration (section 6.2), `Titles.Granted`.
7. `Claims.luau`: `Claims.Kind` must route `DQ_*`, `DCH`, `WCH`, `G12+`, `GF2` ids to Quests (disjoint id spaces; update `claims.spec`). Check `RemoteGuard` / `Validate` limits on id string length (longest id is `DQ_C01_1`, 8 characters).
8. Client: `Tabs/Quests.luau` `TABS` (All / Daily / Weekly / Dice / Event), `QuestLog.luau` `OPTIONS` and headers, `QuestLogic` (`Section` list, Dice rows built from `DiceQuestDefs` + Meta), die cards and a die detail (list of quests with claims) in `Detail.luau`, Chest row, `Guide.luau` icons for G12-G17 and a second final row, `Sprites`/`QuestSprites` chest icon. Update the Update Log and `docs/GDD.md`.
9. Specs (`*.spec`): DailySet determinism and no-repeat, retired-id flags survive `cleanFlags`, migration pays once, Active rule rejects AFK, DQ claim not-owned, Title hook inert when unset, Guide order with two chapters.

Risks: (a) `Derived.QuestsClaimed` and `GuideClaimed` index `Config.ById[id]`; retired ids must stay in `ById`. (b) The client expects one `GuideFinal` row; Chapter II needs two. (c) Meta payload: do not push 200 dice rows; push only owned dice entries (compact) and compute names and goals client-side. (d) The Titles agent is editing `TitleDefs` and `Rules/Titles` concurrently: coordinate the `Granted` field before step 7 of the Titles work lands. (e) Kill attribution (`lastHit`) must be checked for dice whose effects kill via traps or DoT: the credit rule is "last hit's seat and cell", so a die that dies or merges before the kill gets none; accepted and mentioned in the tooltip ("last hit"). (f) Per-die numbers are guesses: run the 3-bot sim before release.

## 10. Summary for the report

Verdict: remove Story, replace with Dice tab; rotate Daily (4 of 20 + chest) and Weekly (3 of 12 + chest); Guide gains Chapter II (6 steps + final); 200 dice quests generated from one template; Event hook only. New events needed: summons, merges, peak pip, kills and boss last hits per die, stage clears, co-op runs, duel wins (humans), plus daily counters for rolls, upgrades, evolves, rerolls, shards. Migration: v23 retires old ids (kept reserved), pays unclaimed completed Story rewards once at migration, folds counters; risks listed above.
