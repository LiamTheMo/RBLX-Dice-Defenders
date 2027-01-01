# Analytics plan (Roblox AnalyticsService)

Status (verified against the code 2026-12-14): the module `src/server/Infrastructure/Analytics.luau` (spec
`tests/luau/analytics.spec.luau`) and its call sites are implemented; each row below says Implemented or Not implemented
with the file and line. The old forced tutorial, `TutorialService` and the client `Telemetry` gateway no longer exist.
Events send only from a published place on the server; Studio playtests and LocalScripts are silent no-ops, so nothing
here can be checked in Studio.

## 0. Design in one paragraph

`Infrastructure/Analytics.luau` is the only file that touches AnalyticsService. Rules stay pure; the SERVICE layer fires
events after a rule succeeded. Economy uses a snapshot diff: `Snap(profile)` before the rule, `Settle(player, profile,
before, reason, opts)` after. Settle compares Gold, Gems, Xp, DR, DiceCopies and every Item, sends one Source or Sink
per moved balance, and takes the ending balance from the profile itself, so mixed actions (Roll: Gems down, dice up;
Shop Gems pack: Gems down, Tablets up) need two lines at the call site and cannot drift from Rewards.Apply. Names are
constants (`Analytics.Currency`, `.Reason`, `.Onboard`, `.Event`); a typo is a nil index in
review, not a new dashboard row.

Not instrumented (already on Roblox dashboards): joins, sessions, retention, Robux revenue per product, crashes. The
IAP economy event is kept because it says what was granted (sku, ending balance), which Monetization does not.
Admin test grants (AdminService, MatchService.AdminMP/AdminReset) are NOT logged (not player economy). Exception: the admin
GlobalGift (E11) is logged because it reaches every player's profile.
AfkReward (each AFK chamber payment) is logged as TimedReward by `AwayService`; AwayChest stopped with the away chest (2026-12-30).

## 1. Economy event inventory

Currencies (max 10, uses 7): `Gold`, `Gems`, `Xp`, `DR`, `Tablets` (every item id starting `Tablet`; CustomField03 = item id), `Consumables`
(every other item, e.g. GoldPouch, XpTome; CustomField03 = item id), `DiceCopies` (sum of 1 + Copies over owned dice). `amount` is always positive;
flow is Source for a rise, Sink for a fall. itemSku = the Reason (or offerId for Shop/IAP). Field 1/2/3 are
CustomField01..03 (detail, only what is listed). Columns are stable on every row of an event: callers supply at most
2 fields (CustomField01/02); CustomField03 is reserved for the item id of Tablets/Consumables rows (empty on currency
rows). Admin grants and Studio grants are excluded by design.

| # | Status and where it fires (service layer) | Rule it follows | Reason (sku) | Tx type | Currencies moved | Fields |
|---|---|---|---|---|---|---|
| E1 | Implemented: `MatchService.luau:746` (settle, Coop/Solo branch, after `Quests.SettleRun` ok, per player; Snap at 725) | Quests.SettleRun | RunPayout | Gameplay | Gold, Gems, Xp Source; Tablets Source (random drops) | f1 `match.mode` (`Coop`/`Solo`), f3 shard id (auto) |
| E2 | Implemented: `MatchService.luau:701` (Duel branch, after `DuelSettle.Run`, per human profile; Snap at 672) | DuelSettle.Run | DuelPayout | Gameplay | DR Source or Sink (delta), Gold, Xp, Gems Source | f1 Outcome (Win/Loss/Draw), f2 `"Bot"` or `"Human"` |
| E3 | Implemented: `MatchService.luau:1369` (handleClaimQuest, after `Claims.Claim` ok; Snap at 1351) | Claims.Claim | `CLAIM_REASON` (line 242) by `Claims.Kind(id)`: Quest/Achievement/Mastery -> QuestClaim, Milestone/RankReward -> MilestoneClaim, Login -> LoginClaim; other kinds log nothing | Gameplay; LoginClaim = TimedReward | any bundle part (CLAIM ALL logs one row with claim id `ALL`) | f1 claim id, f2 login streak day for Login |
| E4 | Implemented: `RedeemService.luau:37` (code redeem, after `Redeem.Attempt` ok) | Redeem.Attempt | CodeRedeem | Gameplay | Gold, Gems Source | f1 the code's stable `Codes` Id (never the typed text) |
| E4b | Implemented: `RedeemService.luau:70` (community reward, `Redeem.ClaimId`) | Redeem.ClaimId | CodeRedeem | Gameplay | per bundle | f1 `"community"` |
| E5 | Implemented: `MatchService.luau:1440` (handleRoll, after `Roll.Buy` ok) | Roll.Buy | RollBuy | Shop | Gems Sink, DiceCopies Source | f1 pool id, f2 count |
| E6 | Implemented: `MatchService.luau:1302` (handleUpgradeDie, after `Upgrade.Die` ok) | Upgrade.Die | DieUpgrade | Gameplay | Gold Sink, DiceCopies Sink | f1 die id |
| E6b | Implemented: `MatchService.luau` handleTraitReroll (reason DieUpgrade, f1 die id, f2 new trait). The reroll spends `TraitCrystals`, now a tracked currency, so one Sink event goes out | Traits.Reroll | DieUpgrade | Gameplay | TraitCrystals | - |
| E7 | Implemented: `MatchService.luau:1412` (handleBagAction, after `Bag.Act` ok, by `action`) | Bag.Act | Sell -> BagSell (Gold Source, item Sink); Use -> BagUse; Tablet -> BagTablet (shard Sink, DiceCopies Source); Equip/Unequip log nothing | Shop / Gameplay | per action | f1 qty, f3 item id (auto) |
| E8 | Implemented: `MatchService.luau:1502` (handleBuy, after `Shop.Buy` ok) | Shop.Buy (pay) | ShopBuy, sku = `offerId` | Shop | Gems or Gold Sink, grant Source (Tablets, Gold...) | none |
| E9 | Implemented: `ShopService.luau:103` (processReceipt, `Analytics.Purchase` inside the `Shop.ProcessProduct` io.changed callback; Snap at 93; see dedupe, section 3) | Shop.pay via Shop.Process | ShopIAP, sku = offerId | IAP | Gems / Gold / Tablets / DiceCopies / DR (DrRestore) Source | f2 Robux price (`offer.Price`) |
| E10 | Not instrumented on purpose: `ShopService.StudioGrant` (Studio only, never publishes) | same as E9 | - | - | - | - |
| E11 | Implemented: `GiftService.luau:36` (a per-player gift claim) and `:67` (server-wide gift to everyone online) | Gift.Claim / Rewards.Apply | GlobalGift | TimedReward | any bundle part | f1 gift id, or `"server"` |
| E12 | Implemented: `LeaderboardService.luau:117` (season board reward claim) | Rewards.Apply | CodeRedeem | Gameplay | any bundle part | f1 `board_s<season>` |

Not events (no currency moves, so nothing to log): Roll/Shard potion timers and Starter bundle flags (their grant
parts are in E9), Teams, EquipDeck, SaveSettings, Daily quest progress, Rating.Restore without a DR change.
`TraitCrystals` is the 8th tracked currency (`Analytics.Currency`, `Snap`, `Settle`). Any action that already calls `Settle` now logs crystal income and spending too; an income path that does not call `Settle` is still not logged.

Notes:
- `Snap` must be taken in the same handler, before the rule. Handlers do not yield between Snap and Settle (the rules
  are no-yield), so the diff cannot include another action's change.
- DR is also moved by Rating.Restore (E9 DrRestore): Settle sees it as a DR Source with sku `DrRestore`.
- A Duel against a bot still pays DR/Gold/Xp/Gems; f2 `"Bot"` lets the dashboard split it.

## 2. Funnels

All funnel and custom events are server-side and derived from server state. The forced tutorial and its 15-step funnel
were removed on 2026-12-10 (`TutorialService`, `Rules/Tutorial` and `Analytics.Event.TutorialSkipped` no longer exist);
the recurring funnels (Shop, Duel, Roll, Login, Waves) and the client `Telemetry` gateway were removed on 2026-12-08.
What exists now: four new-player funnels and the two Guidebook funnels (2b), and one custom event.

Custom events (1 of 100 names): `Analytics.Event.RunWaves`, value = `match.wavesCompleted` at the end of a Coop/Solo run
(`MatchService.luau:759`, once per player, even when the reward was refused), f1 `Solo`/`Coop`, f2 `match.result` (`Lost`, `Aborted`, `Error`,
`Cleared`; `Duel` runs do not reach it), f3 which run of the player it was (`Run 1`, `Run 2`, `Run 3-5`, `Run 6+`): filter f3 = `Run 1` to see
the wave where new players stop.

### 2b. Funnels as they exist now

**All funnels started fresh with the update after version 3505 (owner, 2026-12-31).** Nothing is sent to an older name any more, Roblox's own "Onboarding" tab included; old data cannot be deleted and stays there as history.
All four are in `Analytics.Steps`, sent by `Analytics.Progress`. Only profiles made after that update are in them (`profile.Funnels`; nil for older saves), over any number of sessions. A step goes out once every step before it is done, so nobody is counted for something they skipped. A Duel never counts as a run. Roblox shows ten funnels.

| Funnel | Steps | Question |
|---|---|---|
| **OnboardingV2** (read this one first) | Joined, Game Loaded, First Run Started, First Summon, First Merge, First Boss Reached (wave 5), Second Boss Reached (wave 10), Stage 1 Cleared, Second Run Started, Stage 2 Cleared, Stage 3 Cleared, World 1 Cleared | where new players leave |
| FirstRollV1 | Game Loaded, Rolled Before Playing, First Run Started | does the Roll menu that opens by itself help or lose players |
| FirstBossV1 | First Boss Reached, Star Pressed, First Boss Beaten | do they press the star on the dark screen |
| ComeBackV1 | Die Borrowed, Day 1 Claimed, Day 2 Claimed | does the borrowed die bring them back |
| GuidebookV6, Guidebook2V2 | the guide quests in `QuestConfig.List` order, the chapter reward last (`Analytics.GuidebookStep`) | how far the Guidebook carries them; new players only |

New steps go at the end only; another order needs a new funnel name and a new profile field.

History (older funnels, for the numbers below): Onboarding steps were Joined, Run Started, First Summon, First Merge, Run Finished, Stage 1 Cleared, Second Run Started; NewPlayerV1 was the path in 16 steps, live on 2026-12-31 only.

**What the dashboard says** (read 2026-12-24, by user, New and returning; only ranges inside one numbering are comparable: up to 2026-12-21, or from 2026-12-23):

| Started a run and then... | Phone | Tablet | Computer |
|---|---|---|---|
| 10-21 Dec: merged or finished | 65.9% (189 of 287) | 73.3% (44 of 60) | 81.6% (177 of 217) |
| 23 Dec: cleared Stage 1 | 81% (56 of 69) | 100% (14 of 14) | 93% (79 of 85) |
| 23 Dec: joined and started a run | 67% (69 of 103) | 74% (14 of 19) | 85% (85 of 100) |

So the first-merge drop was real and worst on touch screens. Changed for it on 2026-12-24: bigger dice on phones and tablets (`CameraFit`), merging by two taps (taken out again on 2026-12-25, never published), and the thumbstick no longer walks the character while a finger holds a die. 7-day view on the dashboard mixes both numberings: "First Merge" there is wrong until 2026-12-30. Phone performance is not the cause (60 FPS, no crashes, no out-of-memory exits in the last week).


**Guidebook I on the dashboard** (last 7 days, read 2026-12-25, 102 players): Start a Game 102, Merge 100, Daily 84, Roll 56, Equip 56, **Use a Shard 23**, Upgrade 20, Claim a Quest 20, complete 20. The shard step lost 59% because a new player has no sure source of a shard on day one (4% a wave, or the Daily of day 2). "Equip 5 Dice" now also pays 3 Common Shards. The second drop is Daily to Roll (33%).

**Ads, pictures and Home** (read 2026-12-30; plays can lag 48 h):

| Ad picture (test of 28 Dec, 3,264 impressions, 6.3% clicks, $0.145 a play) | Impressions | Clicks |
|---|---|---|
| Noob + row of growing fire dice | 383 | **7.8%** |
| Noob fails / noob wins, cross and check mark | 334 | **7.5%** |
| Noob between an ice and a fire die | 1,206 | **7.4%** |
| Die + die = big die | 162 | 6.8% |
| Red-haired boss + shrine die | 159 | 5.7% |
| Shocked noob + sword die | 525 | 5.5% |
| "150 DMG / 21,000 DMG" (old winner) | 86 | 3.5% |
| Pictures without a face (board, small to huge, army, red boss) | 409 | 2.0 to 2.9% |

- A noob with a big face, a comparison or a row of growth gets two to three times the clicks of a dark scene without a face. The set in `Assets/UI/icon thumbnails/ads_v3` (2026-12-30) builds on that: five with one to four words, five without.
- Ad price: 10 Dec about $0.30 for 1,000 impressions, 2.6% clicks, $0.041 a play. Since 22 Dec about $3 to 5 for 1,000, 3 to 8% clicks, $0.13 to 0.16 a play; the "Roblox Kids and Select" goal $0.25 to 0.32. So each click is better, but it costs four times as much: small, narrow groups in the holiday weeks. The limit for players under 16 is gone since 29 Dec (all checks on Manage audience are green), so an "All plays" campaign started after that day is the fair test. Not proven yet.
- Home, 23 to 30 Dec: 21,558 impressions, 150 qualified plays, 0.70%, 13.8 min a session. Play-through was 1.6 to 2.2% on 19 to 23 Dec and 0.4 to 0.7% since 26 Dec (comparable games 0.9 to 3.1%). Best picture: noob between two dice, 0.88% (5 plays, too few to be sure).
- First play from Home: 14% leave in the first minute, 15.5% between minute 1 and 3; the middle of the comparable games.
- Sessions 12.0 min (new 10.8, returning 18.1; comparable 14 to 26). D1 3.7% (comparable 10 to 16%), D7 0.3%. The long sessions are real, but they come from few players: the leak is the return on day 2, not the length.
- Error report after the publish of 30 Dec 03:35: no script errors.

**26 to 28 Dec 2026** (read 2026-12-28, 253 new players, all funnels after the 25 Dec publish):

| Step | Players | Of joined |
|---|---|---|
| Joined | 253 | 100% |
| Run Started | 232 | 92% |
| First Merge | 224 | 89% |
| Run Finished | 182 | 72% |
| Stage 1 Cleared | 180 | 71% |
| **Second Run Started** | **122** | **48%** (phones 48%, computers 60%; phones on 23 Dec: 14%, on 25 Dec: 34%) |

First match: 23% press a cast star themselves. Guidebook I (158 players): Daily 144, Roll and Equip 115, **Use a Shard 54**, complete 39: giving shards did not close that gap, so it was the place of the step, not the shards. First session: 44% still play after 5 minutes, about 27% are gone by 1:40. D1 is 1.8 to 5.4% a day (28 days: 3.7%, comparable games 10 to 16%), D7 0.3%. New players from Home stay about 15 minutes, from ads about 7, and since 25 Dec most came from ads: split by source before judging a change.

Playing the first run as a new phone player showed why the second run was lost: NEXT STAGE played about 30 s of reward, level-up and unlock shows, behind a "YOU ROLLED" popup that waited for a press, and CONTINUE stood beside it, equally large and greener. Changed on 2026-12-28 (published that evening: compare from 2026-12-29 on):

- NEXT STAGE and TRY AGAIN are the one big green button; the other one is a small grey LOBBY. After NEXT STAGE only the free die's roll plays (6 s to the run); level-ups and unlocks wait for the lobby (`playNext` in `Lobby.luau`, `quick` in `PurchaseFlow.luau`).
- PLAY before the first run starts World 1, Stage 1 at once (one press instead of three).
- Guidebook I: "Clear Stage 2" (`G19`) after Equip 5 Dice; it pays the 3 Common Shards the next step needs.
- First-match hints: only the first SUMMON darkens the screen, and on phones the text no longer covers the board.
- Roblox analytics events are server-only and do not appear from Studio playtests; dashboard verification requires a published place.

**29 Dec 2026** (one day after that publish, 87 new players; small numbers, and a new ad campaign started the same day):

| Step | 26-28 Dec (253) | 29 Dec (87) |
|---|---|---|
| Run Started | 92% of joined | 86% |
| First Merge | 97% of starters | **84%** |
| Stage 1 Cleared, then Second Run | 68% | **81%** (NEXT STAGE fix) |
| Second Run, of joined | 48% | 44% |

- First match: 73 summoned twice, 67 had two dice that match (92%, was 99.6%), 63 merged, 28 cast. The loss between the second summon and a pair is unlikely to be chance (Fisher p = 0.001), but its cause is open: it is as large on computers, where the 28 Dec hint change moved little, so traffic from the new ads is as likely.
- Player count: the average is about 0.7 to 1 player online (16.75 h of play on 28 Dec; 76 h on 23 Dec = 3.2). Spikes of 4 to 6 are 3 to 5 people who arrive together and leave within minutes. 82 daily players on 28 Dec, 72 of them new.
- First session: 50% still play after 5 minutes, steepest loss from 2:30 to 3:45. D1 3.1% (7-day average, strategy games 8.6%), D7 0% (1.3%).
- Home clicks per person shown: 1.5 to 2.2% on 19 to 24 Dec, 0 to 0.7% on 25 to 28 Dec, in every age group. Icon, name and thumbnails all changed on 24 and 25 Dec, and Home had already stopped showing the game on 24 Dec, so no single change can be blamed.
- Changed after this reading (29 Dec, not published yet): until a player's first run is paid, their second die repeats their first (`firstPair` in `Rules/Match.luau`). Before, five different starter dice and MP for exactly four summons left about 1 in 5 new players without a pair. Read FirstMatchV1 step 3 after the publish.
- Bots with the starter dice (World 1, 20 to 24 seeds): someone who presses every 2 s has nothing to press for 58% of Stage 1 (up to 14 s at a time) and 45% of Stage 2; someone who presses every 4 s never waits. Every Stage 1 run ends with all 3 hearts. Double MP from kills brings the waiting to 23% and 13% and changes neither the results nor the slow player's run; more enemy HP on top makes slow players lose Stage 1. Without the free Epic die Stage 2 is always lost; the game equips that die by itself.
- The audience limit ended on 29 Dec (100 highly engaged players): Home can now show the game to under-16s. Do not compare Home numbers across that date.

**31 Dec 2026** (read 12:20 PM; data up to about 10 AM; 219 new players, 170 on phones, 33 on tablets, 7 on computers):

| Step (Onboarding) | 26-28 Dec (253) | 30 Dec (60) | 31 Dec (219) | 31 Dec phones (170) |
|---|---|---|---|---|
| Run Started | 92% of joined | 72% | 67% | 63% |
| First Merge | 97% of starters | 79% | 73% | 67% |
| Run Finished | 81% of mergers | 71% | 53% | 42% |
| Stage 1 Cleared | 71% of joined | 33% | 17% | 11% |

NewPlayerV1, first 42 players (version 3500, 8:31 to about 10 AM; the last ones were still playing): Joined 42, **Game Loaded 29**, Run Started 26, First Summon 26, Second Summon 25, **First Merge 20**, Wave 1 20, Wave 3 18, **Wave 5 12, Wave 10 5**. Phones: 34 joined, 22 loaded (35% gone in the loading screen).

- Who: a new "All plays" campaign since 30 Dec, 12:20 PM (219 plays at $0.051, earlier ones $0.13 to 0.16). 132 of 152 first runs on 31 Dec were by players "Not age checked" (29 Dec: 12 of 66). So the crowd changed too: part of the drop is the ads, not the game.
- First runs on 31 Dec: 81 left (after 2.3 waves on average), 36 cleared, 35 **lost** (after 3 waves). On 29 Dec: 18, 43 and 5.
- Loading screen: `Preload` waits for 56 sound files (1,208 s of audio, most of it Secret cutscenes), 225 pictures and 333 lobby files, at most 30 s. The error report has 299 "Unable to download sound data" and 113 meshes that could not be fetched in one day: slow connections.
- `tools/sim/newbie.py` (20 seeds each): a player who does what the hints say (2 summons, 1 merge) and then stops loses after 78 s with 2 waves done. One press every 15 s never clears Stage 1, every 10 s 6 of 20, every 6 s always. After the first merge no hint says to keep summoning.
- **Fixed in version 3505 (31 Dec, 1:02 PM):** besides those 56, three more preloaders started all 169 sound files (100 minutes) at join. Now no sound loads before the screen is gone, then one file at a time (own dice first), and the screen waits for the lobby and main-screen art for 8 s at most (`Preload.SCREEN`; the player's data can still hold it up to 30 s). New hints: "Summon and merge again!" after the first merge, "Keep pressing SUMMON!" after 5 s without a summon (first two runs). Compare NewPlayerV1 Joined to Game Loaded and First Merge to Wave 5 from then on; servers started earlier still run the old version.
- Technical trouble otherwise: no crashes to speak of (0.19%), no out-of-memory exits, 44 FPS for the slowest tenth.

**Full reading, 31 Dec 2026, 5:40 PM** (28 days unless said otherwise; Roblox's ranking rules: create.roblox.com/docs/discovery):

- Home (people who saw it / played, UTC days): 22 Dec 6,480 / 178, 23 Dec 5,490 / 145, 24 Dec 3,970 / 106, 25 Dec 22 / 0, 26 Dec 787 / 3, 27 Dec 2,560 / 25, 28 Dec 3,220 / 17, 29 Dec 3,320 / 22, 30 Dec 1,810 / 14. Play-through 1.3 to 2.2% on 18 to 24 Dec, 0.3 to 0.65% since; similar games 0.9 to 3%.
- The loss is at the picture, not the game page: clicks per person shown 9.8% (28 days) against 5.8% (last 7), page to play 20% against 19%. "Anime" came into the name on 25 Dec 3:07 PM, icon and pictures changed on 24 and 25 Dec, name, icon and pictures again on 30 Dec.
- Home players, first day: 15.4 min (similar games 11 to 19), 14% leave within 60 s (0 to 17%). Fine. **Days 2 to 7: 0.06 play days (similar games 0.2 to 0.6), 1.6 min (2.7 to 17).** This is the weakest ranking signal.
- D1 by source: Home 4.1%, ads 3.1%, all 3.7% (strategy median 8.4%); D7 Home 0.16%, ads 0.09%. Of 98 daily players 8 are returning ones.
- New players: 1,492 from ads, 820 from Home, 73 through friends, 9 from search. Money: 1,045 Robux at 261 per paying player and day; ads cost $225.
- New ad (30 Dec): $13.67, 12,213 views, 4.9% clicks, 251 plays, $0.054 a play. Others since 22 Dec $0.13 to 0.26; 10 Dec $0.041. Its playtime is not reported yet.
- Players from ads never count for Home ranking, not even when they come back later (Roblox's Discovery FAQ).
- NewPlayerV1 up to 4 PM (83 joined, before and after version 3505 mixed): loaded 60, run 47, first merge 31, wave 5 18, wave 10 8.

## 3. Dedupe and ordering

- One event per player action: the service logs, never the rule, never both Rewards.Apply and the service. Rules/Shop.pay
  and Rules/Roll.Buy do not touch Analytics, so there is nothing to suppress; the rule is the only thing the handler
  calls between Snap and Settle.
- Receipt dedupe: Roblox retries `ProcessReceipt` until PurchaseGranted. `Shop.Process` applies the grant only the first
  time (PurchaseId in `profile.Receipts`) and a retry only re-saves. In `processReceipt`: take `Snap` before, check
  `table.find(profile.Receipts, receipt.PurchaseId) == nil`, call `ProcessProduct`, and if the id is now present AND it
  was absent before, call `Analytics.Purchase(player, profile, before, offer.Id, receipt.PurchaseId, offer.Price)`.
  Log at apply time even when the save failed (the grant happened); `Purchase` also dedupes on PurchaseId, so a later retry
  cannot log twice. A receipt whose grant failed with Overflow (id absent) logs nothing.
- Ordering inside MatchService.settle: take Snap before `Quests.SettleRun` / `DuelSettle.Run`, Settle after the call.
  A duel `skipPlayer` or missing profile logs nothing.
- Same trigger, one primary event: purchases are Economy only (no custom "BundlePurchased"); matches are Funnel only plus
  the one RunWaves value event.
- Onboarding steps go forward only and once per server session. Do not backfill steps for returning players; Roblox
  ignores repeats across sessions.
- Funnel steps once per player and step per server session (module-enforced by `firstTime`); there is no restart.

## 4. Limit budget

Roblox caps: `120 + 20 * CCU` requests per minute per place (all event types; enforced by a server-wide bucket in `send`, refill (120 + 20 * players) / 60 per second), 10 currencies, 10 funnels, 100 steps per
funnel, 100 custom event names, 3 custom fields per event, 8,000 field-value combinations, itemSku top 100 shown, transaction
types top 20 shown, excess dropped silently.

| Resource | Used | Cap | Source of the number |
|---|---|---|---|
| Currencies | 8 (Gold, Gems, Xp, DR, Tablets, Consumables, DiceCopies, TraitCrystals) | 10 | `Analytics.Currency`, spec asserts <= 10 |
| Transaction types | 4 in use (IAP, TimedReward, Shop, Gameplay) | 20 | `Analytics.Tx` |
| Economy itemSku | 14 reasons + ~20 offer ids | 100 | `REASONS`, Config/Shop ids; item ids go in a field |
| Funnels | 6 named (2b); the dashboard also keeps the old ones | 10 tabs in the docs, 14 seen | `Analytics.Steps`, `GUIDEBOOKS`; spec asserts at most 10 |
| Steps of OnboardingV2 | 12 | 100 | `Analytics.Steps` |
| Custom event names | 1 (RunWaves) | 100 | name registry caps at 100 |
| Custom fields per event | max 3 (strings, cut to 50 chars) | 3 | `fieldsOf` |
| Field combos | Tablets id (6) x reason (~10) + small enums (<50 each) | 8,000 | far under |

Per player per minute (expected / worst burst): a run end sends 1 funnel step + <= 6 economy events + 1 custom; a roll
sends 2 economy events + <= 3 funnel steps; a shop buy 2 to 4. Normal play: 5 to 10 events per minute per player.

Hard limits in the module (token buckets per player, never shared): economy burst 30 refill 0.5/s (30 per minute);
funnel, onboarding and custom burst 20 refill 0.25/s (15 per minute). Sustained worst case 45 per minute per player, which
is above the `20 * CCU` allowance, but only a scripted client could sustain it and every economy event needs a server
success first. If a server's CCU grows past ~40 and the dashboard drops events, lower `BUCKETS` in one place. Also: five
consecutive backend errors pause sending for 60 s (never throws).

## 5. Work split for phase 2 (disjoint files)

(Historical, phase 2 is finished. `TutorialService`, `TelemetryService`, the `Telemetry` remote and the client calls named below no longer exist; the recurring-funnel hooks were removed on 2026-12-08. Do not use this section as a map of today's call sites: section 1 and 2b are.)

GROUP ECONOMY owns every file that mutates a currency, PLUS MatchService in full (see rationale). Edit only:
- `src/server/Services/MatchService.luau`: E1, E2, E3, E5, E6, E7, E8 AND all of its funnel/onboarding/custom hooks:
  Match 1-6, Duel 1-3, Roll 2-4, Shop 2-3 (handleBuy), Login 2, Onboarding 4, 5, 6, 8, `RunWaves`. One group edits the file
  so the two kinds never conflict. Call `Analytics.Forget(player)` in `onRemoving`.
- `src/server/Services/ShopService.luau`: E9 (processReceipt) and the Shop 3 step after a granted receipt.
- `src/server/Services/RedeemService.luau`: E4.
- `tests/luau/` specs only if a service becomes headless-testable (none today; do not touch Rules).

GROUP FUNNELS owns every other funnel file. Edit only:
- `src/server/Services/TutorialService.luau`: Onboarding 2, 3, 7.
- `src/server/Services/ProfileService.luau`: Onboarding 1, Login 1 (Offered), after the profile is attached; no economy.
- `src/server/Services/TelemetryService.luau` (new): the gateway handler.
- `src/shared/Net/Remotes.luau`, `src/server/Infrastructure/RemoteGuard.luau`: the `Telemetry` remote and spec.
- `src/client/Controllers/Shop/Shop.luau`, `src/client/Controllers/Roll/Roll.luau`, `src/client/Controllers/Results/Results.luau`:
  the `NetClient.Request("Telemetry", key)` calls (Results.luau and Shop.luau are modified in the working tree by other
  work; edit minimal lines only).
- `tests/luau/remote_guard*.spec.luau` if a spec enumerates `Remotes.Kinds` against `RemoteGuard.Specs` (check with
  `grep -n Specs tests/luau/*.spec.luau`).

Overlap check: no file appears in both lists. `Analytics.luau` and `analytics.spec.luau` belong to nobody in phase 2
(API is final; changes only through the coordinator). Neither group edits `src/server/Rules/*` or `Config/*`.
Shared dependency: both groups `require(script.Parent.Parent.Infrastructure.Analytics)` from Services.

Rationale for MatchService going to ECONOMY: it holds 7 of the 10 economy sites and the settle ordering (Snap before
SettleRun/DuelSettle.Run) is the riskiest part; the funnel hooks beside them are one-liners at the same spots.

## 6. Open questions for the owner

1. Is `DR` a currency for the Economy dashboard? It is a rating, not a spendable; it is included because the brief asked
   for it. Dropping it is one line (`Currency.DR`).
2. (Obsolete: the tutorial and its starter Rolls were removed 2026-12-10.)
3. Admin test grants: confirmed excluded (the admin GlobalGift, E11, is logged); should Admin test accounts also be excluded from all analytics (e.g. by UserId)?
4. Per-die roll results (which die was pulled) are not logged (only totals) to keep cardinality low. Want a `RollPull`
   custom event with f1 rarity?
5. The Starter / Mythic Bundle: one IAP event per granted currency with sku = offer id. OK, or one event with a fixed
   bundle currency?
6. (Obsolete: it concerned the removed `Telemetry` gateway and its Prompted key.)
7. Place cap sharing: the limit is per place across all servers. The buckets are per player per server; is 45 per minute
   per player an acceptable ceiling, or should economy events be allowed to drop first?
8. Trait Crystals: added as the 8th currency (resolved).
