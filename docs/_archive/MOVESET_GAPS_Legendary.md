# Engine gaps hit while writing the Legendary movesets

1. **Cd moves run with no gate.** `Moveset.Tick` fires a `Cd` move on its timer and ignores `when`, `cooldown`, `chance`, `kinds`. L03 / L05 / L06 capstones ("while the row / board is full", "domain") use `Nth` + `when` + `cooldown` instead; Cd-with-condition would let them be timer-based.
2. **Tap ignores `when`.** `Moveset.Cast` runs the move without `gate`, so a Tap cannot be limited to "row full" or "5 different types".
3. **One Tap per die** (`tapMove` returns the first). Capstones are therefore one Tap or one automatic move, never both.
4. **Slow on the opponent's lane does not exist** (only `DHaste`, which speeds enemies up). L01 Evo 2 uses `DSilence` + `Reset` instead of the framework's "Duel: slow the opponent's lane".
5. **Co-op lane effects.** `Freeze`, `Dmg All`, `Zone` reach only the caster's own lane. L01 Time Stop and L03 / L06 "cross into the teammate's lane" are not possible; Evo 1 rows use `Boon` / `Emp who = Mate` (teammate dice) instead.
6. **No pick UI**: every Legendary Tap is written without `pick`, so it casts by hand with the existing button (a pick would fail with `BadPick` until the client sends one). L02's rotate acts on the die's own row, L07's collapse on the toughest enemy.
7. **MP-income / discount stay in `Config/NewDice`** (L11 core). L11 Evo 1 "discount also for the teammate" is replaced by a shared `bank` (`Ally` + `PU`).
8. **Lane-trigger moves only fire for the furthest un-fired crosser per step**, and `Lane` + `Zone` anchors at the crossing enemy (L08 grove, L04 pillar): several crossers in the same step are served one per cooldown.
9. **Config/Dice.luau** (not editable by this agent): L01's description has no number, so `piptext.spec` ("every pip row shows a number") fails for `L01.base`. Suggested text for BOTH `Config/Dice.luau` L01.description and `PipAbilities/Legendary.luau` L01: "Every 10s a Time Rift slows nearby enemies 60% for 4s (bosses 30%); every 3rd rift also rewinds them 15%." The spec also lists E01, R03, R04, R05, E03, E02 with the same problem (other groups).
