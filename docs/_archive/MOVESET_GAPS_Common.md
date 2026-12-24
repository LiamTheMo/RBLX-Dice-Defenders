# Moveset gaps and notes: Common (C01-C11)

## Needs an owner or orchestrator step (files outside the Common set)

1. **Config/Dice descriptions of C01-C06 have no number**, and a spec requires the base row (= the description) of a non-legacy die to show one. `PipAbilities/Common.luau` marks those six `legacy = true`, which only skips that check (their pip 3 / 5 / 7 rows ARE generated). Proposed descriptions, then drop the flag:
   - C01 "Hits Grunts for 5% more damage."
   - C02 "Strikes 1.75 times a second. Every 6th hit adds 75 flat damage."
   - C03 "Slow, heavy hits that deal 12% more damage to armored enemies."
   - C04 "Fires 2 shots: one at the front enemy, one at a random living enemy."
   - C05 "Always aims at the enemy with the most health, with no boss penalty."
   - C06 "Hits slow enemies by 15% for 1.5s."
2. **moveset.spec.luau** now fails for Common reasons: "pilot texts" demands at most 14 words per row (generated rows are up to 30, the rule the authoring guide gives), and "placeholder pip tiers" uses C08 as its no-entry die (C08 now has an entry; the same test breaks for every die that gains one: R02, L02 are used the same way). Fix: inject a probe entry or delete the entry temporarily inside the test. moveset2.spec "M01 and S02 have the three pip rows" iterates `move.effects` and breaks on Passive rows (not Common).
3. `moveset2.spec` / `moveset3.spec` inject probe moves into `C06` and set the entry to `nil` afterwards. That is harmless per file (each spec runs in its own process) but C06 is no longer the "die with no moveset" they describe.

## Engine vocabulary gaps (nearest existing vocabulary used)

- No "target is slowed / burning" filter: the draft C06 pip 5 "bonus damage to a slowed enemy" became a row-wide attack speed passive plus a crit freeze.
- A roll above 200% cannot be read by a move: C09 "reroll" is a 25% chance Repeat instead.
- "Until the boss dies" has no duration: C08 boss luck is a fixed 15s Emp for every die.
- Passive rows cannot depend on the enemy's state, only on the board (`when`) and enemy kind (`vs`).
- `Hit` text ignores `kinds`; C03.crack, C08.punt use a `txt` template so the row says "Hitting Brutes or Bosses".
- Link shares damage, not slows (the draft said shared slows).

## Risks

- `Seal` (C10.seal) works only on a Boss that is idle at spawn time; if a boss starts mid-cast the seal does nothing (sim shows it firing, not what it changed).
- Ground zones are capped at 6 per seat (shared by C06 whirlpool, C11 trail and wall).
- C11 is the strongest Common in the sim (zone damage about 1.5-2x its peers, +20% waves at hpMul 1.0); C08 is next (one seed reached wave 21). No die is above 2x or below half of its peers by waves reached.
- Pip 7 rows are not reachable by the sim bot at normal HP; their numbers (C03 slam 1200%, C06 whirlpool, C07 thunder 600%, C09 sevens, C10 circle, C11 inferno) are untested for balance.
