# Analytics plan (Roblox AnalyticsService)

Status: phase 1 done (this plan and `src/server/Infrastructure/Analytics.luau`, spec `tests/luau/analytics.spec.luau`).
Phase 2: two agents wire call sites, split by file (section 5). Events send only from a published place on the
server; Studio playtests and LocalScripts are silent no-ops, so nothing here can be checked in Studio.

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
Admin grants (AdminService, MatchService.AdminMP/AdminReset) are NOT logged (not player economy).

## 1. Economy event inventory

Currencies (max 10, uses 7): `Gold`, `Gems`, `Xp`, `DR`, `Tablets` (all TabletX, field 1 = item id), `Consumables`
(GoldPouch, XpTome, field 1 = item id), `DiceCopies` (sum of 1 + Copies over owned dice). `amount` is always positive;
flow is Source for a rise, Sink for a fall. itemSku = the Reason (or offerId for Shop/IAP). Field 1/2/3 are
CustomField01..03 (detail, only what is listed). Columns are stable on every row of an event: callers supply at most
2 fields (CustomField01/02); CustomField03 is reserved for the item id of Tablets/Consumables rows (empty on currency
rows). Admin grants and Studio grants are excluded by design.

| # | Where it fires (service layer) | Rule it follows | Reason (sku) | Tx type | Currencies moved | Fields |
|---|---|---|---|---|---|---|
| E1 | MatchService.settle, coop/solo branch, after `Quests.SettleRun` ok, per player | Quests.SettleRun | RunPayout | Gameplay | Gold, Gems, Xp Source; Tablets Source (random drops) | f1 tablet id (auto), f2 `"Coop"` or `"Solo"` |
| E2 | MatchService.settle, Duel branch, after `DuelSettle.Run`, per human profile (Snap before the Run call) | DuelSettle.Run | DuelPayout | Gameplay | DR Source or Sink (delta), Gold, Xp, Gems Source | f1 Outcome (Win/Loss/Draw), f2 `"Bot"` or `"Human"` |
| E3 | MatchService.handleClaimQuest, after `Claims.Claim` ok | Claims.Claim | by `Claims.Kind(id)`: Quest/Achievement/Mastery -> QuestClaim, Milestone -> MilestoneClaim, Login -> LoginClaim | Gameplay; LoginClaim = TimedReward; if `Tutorial.Claimed` returned true use reason TutorialGift, tx Onboarding | any bundle part | f1 claim id (quest id, `P10`, `LOGIN`...), f2 login streak day for LOGIN |
| E4 | RedeemService.handleRedeem, after `Redeem.Attempt` ok | Redeem.Attempt | CodeRedeem | Gameplay | Gold, Gems Source | f1 normalised code (`Redeem.Normalize(text)`, a short public id) |
| E5 | MatchService.handleRoll, after `Roll.Buy` ok | Roll.Buy | RollBuy | Shop | Gems Sink, DiceCopies Source | f1 pool id (`poolId`), f2 count |
| E6 | MatchService.handleUpgradeDie, after `Upgrade.Die` ok | Upgrade.Die | DieUpgrade | Gameplay | Gold Sink, DiceCopies Sink | f1 die id |
| E7 | MatchService.handleBagAction, after `Bag.Act` ok, by `action` | Bag.Act | Sell -> BagSell (Gold Source, item Sink); Use -> BagUse; Tablet -> BagTablet (tablet Sink, DiceCopies Source); Equip/Unequip log nothing (Snap shows no change, Settle sends 0) | Shop / Gameplay | per action | f1 item id (auto), f2 qty |
| E8 | MatchService.handleBuy, after `Shop.Buy` ok | Shop.Buy (pay) | ShopBuy, sku = `offerId` | Shop | Gems or Gold Sink, grant Source (Tablets, Gold...) | f1 offer id is the sku; f2 nothing |
| E9 | ShopService.processReceipt, after `Shop.ProcessProduct` (see dedupe, section 3) | Shop.pay via Shop.Process | ShopIAP, sku = offerId | IAP | Gems / Gold / Tablets / DiceCopies / DR (DrRestore) Source | f2 Robux price (`ShopConfig.ById[id].Price`) via `Analytics.Purchase` |
| E10 | ShopService.StudioGrant | same as E9 | do not instrument | - | Studio only, never publishes | - |

Not events (no currency moves, so nothing to log): Tutorial.Roll (starter dice are tutorial credit, see open
question Q2), Roll/Tablet potion timers and Starter bundle flags (their grant parts are in E9), Teams, EquipDeck,
SaveSettings, Daily quest progress, Rating.Restore without a DR change.

Notes:
- `Snap` must be taken in the same handler, before the rule. Handlers do not yield between Snap and Settle (the rules
  are no-yield), so the diff cannot include another action's change.
- DR is also moved by Rating.Restore (E9 DrRestore): Settle sees it as a DR Source with sku `DrRestore`.
- A Duel against a bot still pays DR/Gold/Xp/Gems; f2 `"Bot"` lets the dashboard split it.

## 2. Funnels

There is exactly one funnel: Roblox's onboarding funnel (`Analytics.Onboard`, step number = list position; forward only,
once per step per server session; Roblox ignores repeats across sessions). All recurring funnels (Shop, Duel, Roll,
Login, Waves) and the client `Telemetry` gateway were removed on 2026-12-08. Every step is derived from server state;
none comes from the client, and none is an engine lifecycle moment (no spawn, countdown or teleport steps).

One step per beat of the guide (Rules/Tutorial stages Roll > Run > Quest > Spend > Bag > Upgrade > Again):

| Step | Name | Stage | Fires in | Condition |
|---|---|---|---|---|
| 1 | Joined | - | ProfileService.trackJoin | profile attached, `Tutorial ~= nil and Stage ~= "Done"` |
| 2 | RolledDice | Roll | TutorialService.handle | ROLL MAX drew the last starter die (stage left Roll) |
| 3 | RunStarted | Run | MatchService.startMatch | scripted first run began (Solo pressed) |
| 4 | FirstSummon | Run | MatchService.handleSummon | first die summoned |
| 5 | SummonGoal | Run | MatchService.handleSummon | `Balance.Tutorial.Summons` dice summoned |
| 6 | FirstMerge | Run | MatchService.handleMerge | first merge, which starts the held first wave |
| 7 | FirstWaveCleared | Run | MatchService.tickRoom | tutorial match `wavesCompleted >= 1` |
| 8 | RunEnded | Run | MatchService.settle | guided run over (`Balance.Tutorial.EndWave` waves), stage moves to Quest |
| 9 | QuestClaimed | Quest | MatchService.handleClaimQuest | First Steps claimed |
| 10 | Spent | Spend | MatchService.handleRoll | the quest Gems went into a real roll |
| 11 | BagOpened | Bag | TutorialService.handle `Looked` | a die was looked at in the Bag (the upgrade kit is handed over) |
| 12 | Upgraded | Upgrade | MatchService.handleUpgradeDie | a die was levelled up |
| 13 | AgainStarted | Again | MatchService.startMatch | second run (normal Solo, goal wave) began |
| 14 | AgainHalfway | Again | MatchService.tickRoom | `wavesCompleted >= TutorialAgain.Wave // 2` |
| 15 | Finished | Again | MatchService.tickRoom | goal wave reached: bonus chest paid, tutorial over |

Numbers are stable history on the dashboard: append new steps, never reorder or reuse a number. The 2026-12-08 rebuild
renumbered the old 13-step list and the 2026-12-09 reorder (quest and roll before the Bag, plus the Upgrade step) moved
steps 9-14 again; dashboard data from before those days does not line up.

Custom events (2 of 100 names): `Analytics.Event.RunWaves`, value = `match.wavesCompleted` at the end of a Coop/Solo run
(settle, once per player), f1 `Solo`/`Coop`, f2 `Lost`/`Aborted`. `Analytics.Event.TutorialSkipped`, value 1, f1 = the
stage the player left (TutorialService, SKIP): it explains the onboarding drop-off that is not a quit.

Funnel count: 1 of 10 (onboarding only).

### 2b. Funnels added 2026-12-10 (after the tutorial was removed)

- **Onboarding** (`Analytics.Onboarding`): 1 Joined, 2 Daily Reward Claimed, 3 First Roll, 4 Five Dice Equipped, 5 Run Started, 6 First Summon, 7 First Merge, 8 Run Finished. The Roblox onboarding funnel cannot be versioned: numbers 2–8 changed, so historical dashboard data under those numbers must be interpreted separately from the new journey.
- **GuidebookV2** (`Analytics.Funnel`): guide reward claims in catalog order, omitting the unavailable trait step; completion is the next number. The historical `Guidebook` funnel is untouched. If trait rerolls become available to everyone, `GuidebookV2Traits` includes the trait step under its own stable numbering. Funnel session ids are user ids.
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
  The tutorial stage moves in Rules/Tutorial do not move currencies themselves (the quest claim and the goal-wave chest settle through Analytics.Settle). A duel `skipPlayer` or missing profile logs nothing.
- Same trigger, one primary event: purchases are Economy only (no custom "BundlePurchased"); matches are Funnel only plus
  the one RunWaves value event; tutorial milestones are Onboarding steps (the P10 gift currency is E3, a different fact).
- Onboarding steps go forward only and once per server session. Do not backfill steps for returning players; Roblox
  ignores repeats across sessions.
- Funnel steps once per traversal (module-enforced); step 1 restarts a traversal.

## 4. Limit budget

Roblox caps: `120 + 20 * CCU` requests per minute per place (all event types; enforced by a server-wide bucket in `send`, refill (120 + 20 * players) / 60 per second), 10 currencies, 10 funnels, 100 steps per
funnel, 100 custom event names, 3 custom fields per event, 8,000 field-value combinations, itemSku top 100 shown, transaction
types top 20 shown, excess dropped silently.

| Resource | Used | Cap | Source of the number |
|---|---|---|---|
| Currencies | 7 (Gold, Gems, Xp, DR, Tablets, Consumables, DiceCopies) | 10 | `Analytics.Currency`, spec asserts <= 10 |
| Transaction types | 5 (IAP, TimedReward, Onboarding, Shop, Gameplay) | 20 | `Analytics.Tx` |
| Economy itemSku | 14 reasons + ~20 offer ids | 100 | Config/Shop ids; item ids go in a field |
| Funnels | 1 (onboarding only) | 10 | none recurring; spec asserts `Analytics.Funnels == nil` |
| Onboarding steps | 14 | 100 | `ONBOARDING` |
| Custom event names | 2 | 100 | name registry caps at 100 |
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

(Historical: the recurring-funnel hooks, the Telemetry gateway and its client calls named below were removed on 2026-12-08.)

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
2. Starter tutorial Rolls (Tutorial.Roll) grant dice for tutorial credit: log them as `DiceCopies` Source with
   `Onboarding`, or leave to the onboarding funnel (current plan: leave)?
3. Admin grants: confirmed excluded; should Admin test accounts also be excluded from all analytics (e.g. by UserId)?
4. Per-die roll results (which die was pulled) are not logged (only totals) to keep cardinality low. Want a `RollPull`
   custom event with f1 rarity?
5. The Starter / Mythic Bundle: one IAP event per granted currency with sku = offer id. OK, or one event with a fixed
   bundle currency?
6. Does the client `PromptProductPurchase` also raise `MarketplaceService.PromptProductPurchaseFinished` on the server?
   Unverified. If yes, a server hook would replace the Prompted gateway key for Robux offers; the plan uses the gateway.
7. Place cap sharing: the limit is per place across all servers. The buckets are per player per server; is 45 per minute
   per player an acceptable ceiling, or should economy events be allowed to drop first?
