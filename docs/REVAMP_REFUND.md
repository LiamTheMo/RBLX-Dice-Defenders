# Revamp refund

Owner rule (2026-12-15): players who join after the revamp get back, in Gems and Gold ("coins"), the **expected cost to statistically win back what they owned, rarity by rarity**. Five Legendaries refund enough Gems to roll five Legendaries again on average. Implemented by `src/server/Rules/Refund.luau` and `src/server/Services/RefundService.luau`; the claim popup is `src/client/Controllers/Refund/` (`Refund.luau` window, `RefundLogic.luau` pure chips); specs in `tests/luau/refund.spec.luau` and `tests/luau/refund_popup.spec.luau`. Context: `docs/REVAMP_PLAN.md` section 12.

## Switches

`Balance.RevampRefund` in `src/server/Config/Balance.luau`:

| Key | Default | Meaning |
|---|---|---|
| `Enabled` | `false` | Off = nothing changes, nothing is recorded, so enabling later still refunds everyone |
| `ResetInventory` | `false` | Only acts while `Enabled`: resets dice to the starter set at the moment the refund is computed |
| `Pool` | `"Standard"` | The `Config/Roll` pool whose odds, price and pity price the dice |
| `MaxGems` / `MaxCoins` | 10,000,000 / 100,000,000 | Per-profile caps (10x the first draft, see open question 3) |

Flip `Enabled` and `ResetInventory` together at publish. Refund without reset would pay for dice the player still owns.

## Formula

For every owned die (all in `Rules/Refund.Compute`, reading `Config/Roll` and `Config/Progression`, nothing copied):

```
copies(die) = 1 (the unlock copy; 0 for the 5 starters C01-C05)
            + Copies (spare)
            + sum over levels l < Level of Progression.CopiesFor(rarity, l)   -- copies spent on level-ups
coins(die)  = sum over l < Level of Progression.GoldCost(rarity, l)           -- Gold spent, refunded 1:1
```

Per rarity r, with p_r = basis points / 10,000 from the pool and price = 100 Gems per roll (the single-roll price, no VIP discount):

```
rolls_r = 1 / p_r                                   (every rarity but Mythic)
rolls_Mythic = (1 - (1 - p)^1500) / p               (pity: roll 1500 without a Mythic is forced)
Gems_r  = ceil( sum of copies in r  x  rolls_r  x  100 )
Gems    = min( sum Gems_r , MaxGems )      Coins = min( sum coins , MaxCoins )   (all rounded up, never negative or NaN)
```

Which die within a rarity does not matter: the roll draws uniformly among the rarity's dice, so a copy of any die of rarity r costs the same. Boss-only Mythics (M03-M05) are not in the pool and are priced as a rolled Mythic. Secret has no pity.

| Rarity | p per roll | Rolls per copy | Gems per copy |
|---|---|---|---|
| Common | 58.89% | 1.70 | 170 |
| Rare | 30% | 3.33 | 334 |
| Epic | 10% | 10 | 1,000 |
| Legendary | 1% | 100 | 10,000 |
| Mythic | 0.1% | 777 (pity-capped; 1,000 without) | 77,704 |
| Secret | 0.01% | 10,000 | 1,000,000 |

## Worked examples

- 5 Legendaries (any dice): 5 x 10,000 = **50,000 Gems**.
- A starter C01 at level 3 with 2 spare copies: copies = 2 + 1 + 2 = 5, Gems = ceil(5 / 0.5889 x 100) = 850, Gold = 5 + 10 = 15.
- A Legendary at level 4 with 1 spare: 1 + 1 + (1 + 1 + 1) = 5 copies = 50,000 Gems; Gold from the level-ups of a Legendary class (curve starts at class 7).

| Profile | Owns | Refund |
|---|---|---|
| New / starters only | C01-C05, level 1, no copies | 0 Gems, 0 Gold (no record paid) |
| Mid | Legendary lv 4 (+1), Epic lv 5 (+3), C02 lv 6 (+10) | 64,416 Gems, 4,390 Gold |
| Whale | Mythic lv 4 (+2), Legendary lv 9 (+3), a Secret | capped: 1,000,000 Gems, 72,200 Gold (uncapped total is above the cap) |

## What is and is not reset

Reset (only when `ResetInventory`): `Dice` to the 5 starters at level 1, `Deck` to the starter deck, `Teams` emptied. Dice traits go with the dice. Kept: current Gems and Gold balances, Trait Crystals, Items and shards, cosmetics, weapons, game passes, mastery, stats, ratings, pity counter.

## Delivery and safety

`RefundService` hooks `ProfileService.Loaded`. `Refund.OnJoin` runs in one synchronous step: if `Profile.Refund` is absent it computes from the OLD inventory, stores `Refund = { Claimed = false, Gems, Coins, Version, Breakdown }` and resets the dice (a profile owed nothing is stored already claimed, so it never sees a popup). **Nothing is paid on join.** The record rides in `Meta.Refund` (`{ Gems, Coins, Breakdown }`, only while unclaimed) and the lobby opens the claim popup once per join: a Gem cell and a Gold cell, then one cell per rarity (that rarity's Gems with its copy count), all the same square size, and one CLAIM button. CLAIM sends `ClaimRefund` (seq only, no amounts): `Refund.Claim` pays the stored `{Gems, Gold}` with `Claimed = true` in the same synchronous step and the service saves at once. It is idempotent: a repeat answers `AlreadyClaimed` and pays nothing; a failed grant (`Overflow`) leaves the record pending and retryable; amounts are fixed at decision time, so a retry never recomputes from a reset inventory. Analytics: an economy event with reason `RevampRefund` at claim time. Closing the popup without claiming keeps the record: it opens again next join.

Schema: `ProfileSchema.VERSION` 18 to 19. Old saves migrate with `Refund` absent (= undecided); `Default()` (new profiles) carries a claimed zero record, so new profiles never receive anything. A profile saved while the flag was off stays undecided and is refunded the first join after the flag flips. Copies spent on die masteries (`Dice[id].Mas`, `docs/REVAMP_PLAN.md` section 8) count as level-up copies in the formula.

## Open questions for the owner (recommended default)

1. Gems vs Gold split: as built, Gems pay the roll cost of copies and Gold pays the level-up Gold exactly. (Default: keep.)
2. Rounding: always up, per rarity. (Default: keep.)
3. Caps (resolved 2026-12-15): raised to 10,000,000 Gems and 100,000,000 Gold per profile, 10x the first draft, so one Secret (1,000,000 Gems) no longer hits the cap alone (the whale example is now paid in full) while a corrupt or absurd profile still cannot mint billions (`Validate.MAX_INT` is 1,000,000,000). Not removed: a cap is the only guard against a corrupt record. (Default: keep.)
4. Copies that did not come from rolls (shards, drops, boss Mythics) are all priced as roll copies. (Default: keep; it is the generous direction.)
5. Trait Crystals (resolved 2026-12-16): spent crystals are not tracked, but the traits the dice carry are refunded as the expected crystals to roll them again, see `docs/REFUND_TRAIT_CRYSTALS.md`. Owned crystals are kept.
6. Robux purchases (resolved): passes, cosmetics, weapons and bought Gems or Gold are kept, so nothing is refunded for them (R$ purchases kept).
7. Claim UI (resolved): built as described under Delivery; untested in Studio (layout, phone, the lobby auto-open order against the Update Log and Daily, which it closes).
8. VIP roll discount and the Roll Potion are ignored in the price (base 100 Gems per roll).
