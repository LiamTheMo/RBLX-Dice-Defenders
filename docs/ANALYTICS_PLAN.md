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
constants (`Analytics.Currency`, `.Reason`, `.Funnels`, `.Steps`, `.Onboard`, `.Event`); a typo is a nil index in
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

One-time onboarding (`Analytics.Onboard`, step number = list position; forward only, once per step per session):

| Step | Name | Fires in | Condition |
|---|---|---|---|
| 1 | Joined | ProfileService, once the profile is attached | `profile.Tutorial ~= nil and Stage ~= "Done"` (new or mid-tutorial players only) |
| 2 | FirstRoll | TutorialService.handle, action `Roll` ok | `#profile.Tutorial.Rolls == 1` (or the Roll stage's first draw) |
| 3 | StarterDiceDone | TutorialService.handle, `Roll` ok | `profile.Tutorial.Stage == "Play"` now (all 5 starters drawn) |
| 4 | FirstMatchStarted | MatchService.startMatch success | `Tutorial.Stage == "Play"` |
| 5 | Wave5 | MatchService.tick (next to `Tutorial.ReachWave`) | Stage `Play` and `match.wavesCompleted >= 5` |
| 6 | Wave10 | MatchService tick, where `Tutorial.ReachWave` returned true | Stage became `Choose` |
| 7 | RewardReady | MatchService tick and TutorialService.handle `End`/`Continue` ok (`Analytics.TutorialRewardReady`) | `Tutorial.Finish` true: the gameplay is done, the First Steps reward is unclaimed |
| 8 | TutorialFinished | MatchService.handleClaimQuest where `Tutorial.Claimed` is true (also sent right after step 7 when the reward was already claimed) | Stage became `Done`: the tutorial ends at the claim |

No spawn, countdown or teleport steps (engine lifecycle, drop-off ~0).

Recurring funnels (`Analytics.Funnels.X`, `Analytics.Steps.X.Name`). Step 1 always opens a new traversal; later steps join
the open one (or open one); each step once per traversal; the last step closes it.

| Funnel | Step | Name | Fires in | Notes |
|---|---|---|---|---|
| Shop | 1 | Opened | gateway: client Shop opens | new traversal per open |
| Shop | 2 | Prompted | gateway: client calls PromptProductPurchase (Shop.luau, Results.luau restore) (the server `handleBuy` no longer fires it: the offer id was client-chosen before validation) | nothing (the product id is client data and is not sent) |
| Shop | 3 | Purchased | handleBuy ok, or processReceipt granted | f1 offer id, f2 `"Robux"`/`"Gems"`/`"Gold"` |
| Match | 1 | Started | startMatch success, per participant | f1 `"Solo"`/`"Coop"` |
| Match | 2-5 | Wave5, Wave10, Wave20, Wave50 | MatchService.tick, per participant | keep a local reported-set per run; dedupe makes repeats free but they count as drops |
| Match | 6 | Ended | settle, per participant | f1 result (`Lost`/`Aborted`), f2 `"Solo"`/`"Coop"` |
| Waves | 1-4 | Wave10, Wave30, Wave50, Wave70 | MatchService.tick, per participant, only after the tutorial is Done (the one world) | |
| Duel | 1 | Searching | handleQueueDuel `on == true` ok | |
| Duel | 2 | Started | beginDuel, per human | f1 `"Bot"`/`"Human"` |
| Duel | 3 | Ended | settle Duel branch | f1 Outcome, f2 Why (`Forfeit`, `Surrender`, `EarlyForfeit`...) |
| Roll | 1 | Opened | gateway: Roll menu opens | |
| Roll | 2 | Bought | handleRoll ok | f1 pool id |
| Roll | 3 | EpicPlus | handleRoll ok when a result rarity is Epic or higher | once per traversal |
| Roll | 4 | LegendaryPlus | same, Legendary or higher | |
| Login | 1 | Offered | ProfileService after attach, if `Claims.View(profile, now).Login.ClaimedToday == false` | f1 streak |
| Login | 2 | Claimed | handleClaimQuest with `Claims.Kind(id) == "Login"` | f1 streak day |

Custom event (1 of 100 names): `Analytics.Event.RunWaves`, value = `match.wavesCompleted` at the end of a Coop/Solo run
(settle, once per player), f1 `Solo`/`Coop`, f2 `Lost`/`Aborted`. It carries the wave distribution the funnel cannot.

Funnel count: 6 recurring + onboarding = 7 of 10. Match is a Funnel step list, not an event per wave.

### Gateway remote (only where the server cannot see the moment)

Opening the shop and the Roll menu are pure client UI. Add ONE `Telemetry` remote:
- `src/shared/Net/Remotes.luau`: `Telemetry = "Function", -- (seq, key): a client funnel moment (Analytics.ClientKeys)`.
- `RemoteGuard.Specs.Telemetry = table.freeze({ argc = 2, check = Analytics.IsClientKey })` (require
  `Infrastructure.Analytics` in RemoteGuard).
- New `src/server/Services/TelemetryService.luau`: `Init`: `Net.Handle("Telemetry", function(player, key) Analytics.Client(player, key) return true end)`.
  The Loader picks it up with the other services. The client can only send a key from the allowlist
  (`ShopOpened`, `ShopPrompted`, `RollOpened`); it cannot name a funnel, step, amount or currency. RemoteGuard's token bucket
  already throttles and kicks abusers, and Analytics adds its own per-player bucket.
- Client: `NetClient.Request("Telemetry", "ShopOpened")` inside `task.spawn`, fire-and-forget, in
  `Controllers/Shop/Shop.luau` (Open and the Prompt branch) and `Controllers/Roll/Roll.luau` (menu open), and
  `Controllers/Results/Results.luau` (onRestore prompt -> `ShopPrompted`). Never per frame, never awaited by UI logic.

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
  Tutorial.ReachWave and Tutorial.Finish do not move currencies. A duel `skipPlayer` or missing profile logs nothing.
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
| Recurring funnels | 5 (+ onboarding) | 10 | `FUNNELS`, spec asserts <= 9 |
| Steps per funnel | max 6 | 100 | |
| Onboarding steps | 8 | 100 | |
| Custom event names | 1 | 100 | name registry caps at 100 |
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
