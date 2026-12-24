# Gaps hit while writing S01 / S02

- No "target is burning" filter: the framework's S01 pip-3 "hit on a burning enemy" became `kindle` (every 4th hit chain + burn).
- Evolution does not exist in a Duel (framework section 8): S02 Evo 2 `DGrunts` never runs in a real Duel. S01 has no Duel pressure for the same reason.
- `Life` (S01 Evo 1) works in Solo/Co-op only by design.
- `Haste` needs `stacks` (the engine does `math.min(e.stacks, ...)`); Validate does not flag a missing one.
- `tests/luau/moveset2.spec.luau` ("the move data is sound...") iterates `move.effects` unguarded (crashes on any Passive row, e.g. M01) and expects every pilot tier row at 14 words or fewer; both conflict with the generated tiers (30 words) and Passive rows.
- `Config/Dice.luau` S01 description had no number; rewritten (one-line edit, outside my file list) because the base row must show numbers.
