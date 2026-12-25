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
AwayChest (the away chest claim) and AfkReward (each AFK chamber payment) are logged as TimedReward by `AwayService`.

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
What exists now: the Roblox onboarding funnel (`Analytics.Onboard`, step number = list position, forward only, once per
step per player per server session via `firstTime`; Roblox ignores repeats across sessions), the Guidebook funnels
(2b) and one custom event.

Custom events (1 of 100 names): `Analytics.Event.RunWaves`, value = `match.wavesCompleted` at the end of a Coop/Solo run
(`MatchService.luau:759`, once per player, even when the reward was refused), f1 `Solo`/`Coop`, f2 `match.result` (`Lost`, `Aborted`, `Error`,
`Cleared`; `Duel` runs do not reach it).

### 2b. Funnels as they exist now

- **Onboarding** (`Analytics.Onboard`, `Analytics.Onboarding`, names in `ONBOARD_NAMES`). The core loop only, all fired in `MatchService.luau`. Step numbers changed on 2026-12-21, so older dashboard history must be read separately.

| Step | Name | Condition |
|---|---|---|
| 1 | Joined | player attached to the lobby |
| 2 | Run Started | each member of a starting match |
| 3 | First Summon | first die summoned |
| 4 | First Merge | first merge |
| 5 | Run Finished | Coop/Solo run settled by a player who has merged at least once, not when a player quits mid-run; Duel does not send it |
| 6 | Stage 1 Cleared | World 1, Stage 1 run settled as `Cleared` |
| 7 | Second Run Started | a Solo or Co-op run starts with one finished run on the profile |

Steps 5 to 7 are only sent for a player who has merged: Roblox marks every step before a later one as done, so a player who never merged used to count as First Merge.

**What the dashboard says** (read 2026-12-24, by user, New and returning; only ranges inside one numbering are comparable: up to 2026-12-21, or from 2026-12-23):

| Started a run and then... | Phone | Tablet | Computer |
|---|---|---|---|
| 10-21 Dec: merged or finished | 65.9% (189 of 287) | 73.3% (44 of 60) | 81.6% (177 of 217) |
| 23 Dec: cleared Stage 1 | 81% (56 of 69) | 100% (14 of 14) | 93% (79 of 85) |
| 23 Dec: joined and started a run | 67% (69 of 103) | 74% (14 of 19) | 85% (85 of 100) |

So the first-merge drop was real and worst on touch screens. Changed for it on 2026-12-24: bigger dice on phones and tablets (`CameraFit`), merging by two taps (taken out again on 2026-12-25, never published), and the thumbstick no longer walks the character while a finger holds a die. 7-day view on the dashboard mixes both numberings: "First Merge" there is wrong until 2026-12-30. Phone performance is not the cause (60 FPS, no crashes, no out-of-memory exits in the last week).

- **FirstMatchV1** (`Analytics.FirstMatch`, `logFirstMatch` in `MatchService.luau`; added 2026-12-25): the first-match hints (client `OnboardingSteps`) by what the player did. Solo and Co-op, only until the first run is paid.

| Step | Name | Condition |
|---|---|---|
| 1 | Run Started | a first run starts |
| 2 | Summoned Twice | two dice summoned |
| 3 | Dice Matched | two dice on the board can merge |
| 4 | First Merge | one merge |
| 5 | First Cast | the player pressed a cast star (automatic casts do not count) |
| 6 | 2x Speed | the speed vote is 2x or more |

A step goes out only once every step before it is done, so nobody is counted as having merged because they pressed 2x. Hearts is not a step: it is a timed note with nothing to press. A new hint order needs a new funnel name.

- **GuidebookV4** (Chapter I) and **Guidebook2V1** (Chapter II, added 2026-12-25) (`Analytics.GuidebookStep`, sent from `handleClaimQuest` in `MatchService.luau`): guide reward claims in `QuestConfig.List` order; the chapter reward (`GuideFinal`, name "Guidebook complete") is the last number, 9 in both. Steps pay strictly in order and CLAIM ALL leaves them out, so the numbers never skip. The funnels `Guidebook`, `GuidebookV2`, `GuidebookV2Traits`, `GuidebookV3Traits` and `GuidebookV4Traits` on the dashboard are old orders. Session id = user id; once per player and step per server session.

**Guidebook I on the dashboard** (last 7 days, read 2026-12-25, 102 players): Start a Game 102, Merge 100, Daily 84, Roll 56, Equip 56, **Use a Shard 23**, Upgrade 20, Claim a Quest 20, complete 20. The shard step lost 59% because a new player has no sure source of a shard on day one (4% a wave, or the Daily of day 2). "Equip 5 Dice" now also pays 3 Common Shards. The second drop is Daily to Roll (33%).
- Roblox analytics events are server-only and do not appear from Studio playtests; dashboard verification requires a published place.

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
| Funnels | 1 onboarding + 3 named (`FirstMatchV1`, `GuidebookV4`, `Guidebook2V1`); the dashboard also keeps 12 old ones | 10 tabs in the docs, 14 seen | named in code, no registry; spec asserts `Analytics.Funnels == nil` |
| Onboarding steps | 7 | 100 | `Analytics.Onboard` / `ONBOARD_NAMES` |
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
