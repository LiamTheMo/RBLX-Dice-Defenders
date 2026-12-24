# Mythic gaps and risks

1. A Duel ignores evolution, so M01 `DHaste`, M02 `DSilence` and M05 `DGrunts` (all Evo effects) never run in a real Duel. Their Duel pressure at base/pip tiers: M03 (`payback` DLock), M04 (`swap` DSwap), M01-M02 none.
2. M03 Evo 1 uses `MergeA` (any merge) not `Merged`: a pip-7 die can never be merged away, so a pip-7 `Merged` row would be dead.
3. M04 `disguise` (Morph) retypes the die for 6s: its pip-7 Tap is `NotCastable` and its markers carry the borrowed type meanwhile (sim shows "C04.disguise"). Consider a Morph that keeps the moveset, or limit it.
4. M02 `veil` is a plain 15s `Cd` independent of the Eclipse hook timer, so the two can drift apart by a few seconds.
5. `tests/luau/moveset2.spec.luau` ("the move data is sound; M01 and S02 ...") still expects the pilot M01 to have a 14-word limit per tier row and effects on every move; it fails now that M01 has numbered text and a Passive row. Needs `move.effects or {}` and a 30-word tier limit (not my file).
