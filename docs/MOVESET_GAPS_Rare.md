# Moveset gaps found while writing Rare (R01-R07)

1. **Engine bug: `Curse` with `to = "victims"` loops forever.** `FX.Curse` (Rules/MovesetFx) iterates `ctx.victims` and appends to it, so a Curse that follows a `Dmg` never ends and exhausts memory (cost a spec run). R06 `pass` uses `Weak` to victims instead. Fix: iterate a copy, or do not append when the enemy is already a victim.
2. **Base descriptions without numbers (Config/Dice.luau, not a Rare-agent file).** `piptext.spec` requires every die with an entry to show a number in its base row, and PipAbilities base must equal the description. R03, R04, R05 fail until Dice.luau and PipAbilities/Rare.luau use (both must match):
   - R03: "Fires 3 bolts per attack, each at a different enemy when possible."
   - R04: "Hits stack poison (up to 4 stacks, 4s). A poisoned enemy that dies passes it on."
   - R05: "Boosts the attack speed of the dice next to it by 6%, up and down and side to side."
3. **No condition on enemy state** (frozen, marked stacks, poisoned). R01 shatter and R06 rank-up use `streak` (the 3rd hit in a row) as the stand-in.
4. **No immunity window on `Pull`** (R03 shove); a 30% chance and a 4% rewind keep it from stalling a lane.
5. **R06 class scaling:** `Rares.Amount` reads `Dice.Types.R06.mark` instead of the class view, so only the stack cap can scale (added to DiceClasses: 4 stacks from class 11). R06 and R07 had no entry because they were added after the owner's class table (2026-11-27); R07 killMp now ramps 25% to 39% over classes 3-15 (tune guess).
6. **Capstone scale does not scale MP `cost` or `Free n`**, so R07's capstone is mostly its signature moves plus cooldown scale.
7. **PipText wording:** `Weak` always reads "enemies take", even for a single target (R06 `exam`); `Free` reads "the next 1 summon is free".
