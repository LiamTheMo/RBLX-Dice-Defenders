# Epic moveset gaps

- No "target is burning" filter on `Kill` (E01 `pool` fires on every kill, not only burning ones). Nearest vocabulary: plain `Kill`.
- E13 Binding Vow: no way to pay the teammate a share from a Tap that also costs speed within the word limit (`MP mate` dropped from the capstone text). Teammate benefit only via E12 `soullink` (`Emp who = Mate`).
- E02 `rise`/`extract`: shadows are board-free (Shadow effect), not dice copies; `extract` uses `Morph` as the stand-in for "copy a neighbour's type".
- E11 souls bonus is "per soul" through `Dmg perKey` (needs a nonzero base `mul`, 5%), since a Passive cannot read a meter.
- Dice.luau descriptions of E01, E02, E03 have no numbers (piptext spec fails on them): `Config/Dice.luau` is outside this agent's files, and PipAbilities/Epic.luau must stay equal to it.
