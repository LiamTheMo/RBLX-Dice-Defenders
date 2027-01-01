# Trait Crystal refund

Extends the revamp refund (`docs/REVAMP_REFUND.md`, `src/server/Rules/Refund.luau`). Players who own dice with good traits get back the **expected Trait Crystals it takes to roll a trait of that tier again**, the same idea as the Gem refund. Pure maths: `Refund.ExpectedRerolls` and `Refund.TraitCrystals`; odds and cost are read from `TraitDefs.Weights`, `TraitDefs.Rarities` and `TraitDefs.Cost`, nothing is copied.

## Formula

```
p(tier)        = (sum of TraitDefs.Weights of the tier and every better tier) / (sum of all weights)
rerolls(tier)  = 1 / p(tier)                  (geometric mean; Traits.Reroll has no pity)
crystals(trait) = ceil( rerolls(tier) x TraitDefs.Cost )        Common = 0
refund = min( sum over every owned die of crystals(Trait) + crystals(StoredTrait) , Balance.RevampRefund.MaxCrystals )
```

"Tier or better" because a player holding a Legendary trait would be content with a Legendary or a Mythic. Both the active `Trait` and the `StoredTrait` slot count. Dice that are unknown, corrupt or have no trait add 0. Each trait is capped at the Secret figure (the dearest tier; it only guards a bad table) and the profile at `MaxCrystals` = 1,000,000 (corrupt data only; `Validate.MAX_INT` is 1e9).

| Tier | P(tier or better) | Rerolls | Crystals (Cost = 1) |
|---|---|---|---|
| Common | 100% | 1 | 0 (by rule) |
| Rare | 51.8% | 1.93 | 2 |
| Epic | 21.8% | 4.59 | 5 |
| Legendary | 6.8% | 14.7 | 15 |
| Mythic | 2.8% | 35.7 | 36 |
| Secret | 0.3% | 333.3 | 334 |

Worked example: a die with Legendary Trait and Epic StoredTrait, plus one Mythic die = 15 + 5 + 36 = **56 Crystals**. Gems are unaffected: traits are priced only here, so nothing counts twice.

## Flags and delivery

The crystals ride in the existing `Profile.Refund` record with their own once-flag, so they are independent of the gem decision:

| Field | Meaning |
|---|---|
| `Crystals` | `nil` = crystal refund not decided yet; a number = decided (amount fixed at decision time) |
| `CrystalsClaimed` | `false` while owed; `true` once paid or when nothing is owed |

`Refund.OnJoin` (gated by `Balance.RevampRefund.Enabled`, unchanged):

- `Refund` absent: decides gems and crystals together, reading traits BEFORE `resetDice` wipes them.
- `Refund` present with no `Crystals` (decided and maybe claimed on an older build): decides only the crystals from the dice as they are now. Runs once because `Crystals` is then set.
- New profiles (`ProfileSchema.Default`) carry `Crystals = 0, CrystalsClaimed = true`: nothing.

`Refund.Claim` (ClaimRefund remote) pays whichever of the two parts is still owed, each flag flips in the same synchronous step as the credit, and a repeat answers `AlreadyClaimed`. The claim popup (`RefundLogic.chips`) shows an extra Trait Crystals cell; a profile owed only crystals still sees the popup. `ProfileSchema` keeps the two fields (`cleanRefund`), no version bump (absent = undecided).

## Limits and risks

- If `ResetInventory` already ran for a player on an earlier build, their traits are gone and only what the dice still carry is refunded.
- Traits on dice retired by the v21 to v22 migration are not refunded (their entries are dropped before this pass).
- Spent crystals are not tracked, so only held traits are priced; crystal inflation is bounded by the table above (a Secret is 334 at most).
- Tier-or-better pricing is cheaper than pricing the exact trait (Overload alone is 1,000 rerolls); change `ExpectedRerolls` if the owner wants exact.
