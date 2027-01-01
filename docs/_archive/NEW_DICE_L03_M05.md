# New dice L03-L06 and M03-M05, boss drops, wave-500 decks

Status: **Implemented** (verified against code on branch v0.06). The seven dice are released: their ids are in `RELEASED` in `Config/Dice.luau` (`Dice.Pending` is empty), the rules are in `src/server/Rules/NewDice/Ascended.luau` (tests: `tests/luau/ascended.spec.luau`), and Display, DiceAssets, model data and VFX profile rows exist (`Shared/Display.luau`, `Shared/DiceAssets.luau`, `Client/Controllers/Dice/*ModelData.luau`, `Client/Controllers/Effects/Dice/Profiles/L03.luau` to `M05.luau`). The earlier text that said they were pending, unrollable and without art was stale. Status per section is marked below. Roll: L03-L06 are in the Roll pool like any Legendary (a Legendary is 1 in 11); M03-M05 are never in the pool (`Config/Roll.luau` excludes `Balance.BossDice`).

## Legendaries (board fill)

Status: **Implemented** (`Config/Dice.luau`, `Rules/NewDice/Ascended.boardMul`). The board is 5 columns x 3 rows. Bonuses are read off the board at shot time; one source never stacks with itself (the best copy counts), and the damage bonuses of different sources **add** to each other (code: "every Ascended bonus adds to the others; none multiplies"); attack-speed bonuses also add.

| Id | Name | Base | Ability |
|----|------|------|---------|
| L03 | Meridian | 16000 | While its whole row (5 cells) is full, every die in that row deals +40% damage. |
| L04 | Pillar | 16000 | While its whole column (3 cells) is full, every die in that column deals +100% to Brutes and Bosses. |
| L05 | Mosaic | 15000 | While all 15 cells are full, every die you own deals +60% damage. |
| L06 | Pantheon | 15000 | Every die you own deals +10% for each different die type on the board (max 5). |

Fill bonuses also add attack speed: Meridian +15% (row full), Pillar +15% (column full), Mosaic +25% (board full), Pantheon +4% per type.

Past wave 70 (`from = 70`) each of those bonuses also grows every wave cleared, uncapped (`perWave` in `Config/Dice`): Meridian
+1.8%, Pillar +3.1%, Mosaic +3.1%, Pantheon +0.07% per type (`grown()` in `Ascended.luau`). The original note that they multiply and grow about as w^3 like the enemy HP is **not what the code does**: the bonuses add, so growth is linear in the wave per source. Class ramps (Legendary class 7..15: Meridian +2%, Pillar +5%, Mosaic +3%, Pantheon +0.5% per type per class) are in `Config/DiceClasses` and are marked tune guesses there.

## Boss Mythics (effect fires when two of that die are merged together)

Status: **Implemented** (`Ascended.Merge`, `Config/Dice.luau`). Rows that differed from the original proposal are corrected below.

| Id | Name | Boss | Duel (hits the opponent) | Solo / Co-op (boon) |
|----|------|------|--------------------------|---------------------|
| M03 | Gavel | Cursed King | Locks 2 random opponent dice for 5 s | Every Gavel merge gives ALL dice, the teammate's too, +15% damage and +7.5% attack speed for the rest of the match, up to 100 merges (`gavel.coopBonus`, `coopSpeed`, `cap`) |
| M04 | Harlequin | Court Jester | Knocks the opponent's 2 highest-pip dice down to a random lower pip | Co-op: 2 random dice on the teammate's board gain 1-2 pips; Solo: on your own board (not the die just made) |
| M05 | Marauder | Goblin King | Sends 6 Grunts into the opponent's lane | Pays MP worth 2 Summons (at your current Summon cost) |

Class steps (class 12 and 15: more locks, longer locks, more dice, more Grunts, more MP) are in `Config/DiceClasses`.

Drop (**Implemented**): a boss killed on a cleared wave can drop its Mythic at any boss wave, a flat 0.1% up to wave 51, then +0.01% per wave, capped at 1%
(`Balance.BossDieDrop`, `Balance.BossDice`, `Quests.BossDieDrop`). They are never in the Roll pool, never featured and never
a shop / milestone random die. The drop shows in the loot feed; the die is paid with the run reward.

## Wave 500 (retired balance simulator, with the seven dice released, all dice top level, 12 seeds, "full" bot)

Status: **Historical**, not re-run and not verifiable here (the simulator that produced it is gone; `tools/sim/` holds later tools). It assumed the bonuses multiply, which the code does not do (they add), so treat the figures as unreliable for the current build. The deck claims below are **not verified**.

| Deck | Lost wave min / median / max (cap 800) |
|------|------------------------------------------|
| L03 L04 L05 L06 + L08 Overgrowth | 516 / 686 / 800+ |
| L03 L04 L05 L06 + M04 Harlequin | 408 / 569 / 800+ |
| L03 L04 L05 L06 + M02 Eclipse | 266 / 517 / 773 |
| L03 L04 L05 L06 + a Common | 238 / 379 / 800+ |
| existing best (M01 L02 L01 E03 R01) | 99 / 101 / 105 (unchanged) |

So the wave-500 deck is the four fill dice with Overgrowth; Harlequin or Eclipse in the fifth slot is the Mythic alternative.
Other decks are unchanged. Past wave ~400 one boss wave is the usual cliff, hence the spread.

## Icon descriptions (one per die)

Status: **Art brief** (not code). DiceAssets and model rows exist for all seven; whether the icons match these descriptions was not checked.

Common to all: the die seen from the front at a 3/4 angle (top face + front face + right face), the rarity creature sitting on
the top face (Legendary = snake base, Mythic = wolf base, recoloured only), 7 pips showing at pip 1 on the top face, rarity
glow behind it (Legendary gold, Mythic red-pink), square 1:1, transparent background, flat faceted low-poly look like the bosses.

- **L03 Meridian** - Warm white-gold die. A thick glowing gold band runs left to right across the front and right faces like a
  horizon line, with small diamond studs at both ends. The snake coils flat along the top face, head raised, a thin
  gold line of light running along its spine and continuing off both sides of the die. Pips are gold. Faint horizontal light
  streaks behind the die.
- **L04 Pillar** - Cool stone-white die with pale blue shading. A tall vertical carved pillar groove runs top to bottom on the
  front face, glowing icy white where it meets the top. The snake stands upright, wrapped around a short stone column on
  the top face, head at the top. Pips are pale blue. Faint vertical light beams behind the die.
- **L05 Mosaic** - Teal, magenta, gold and indigo tile-patterned die: every face is a 3 x 3 grid of small bevelled tiles in
  those colours. The snake is a ring around the top face, tail in its mouth, scales tinted like the tiles. A soft rainbow
  ripple radiates from behind the die. Pips are white.
- **L06 Pantheon** - Deep midnight-blue die with gold trim. Five gems (red, blue, green, yellow, purple) set in an arc across
  the front face above a small gold crown. The snake rears up with a small halo ring above its head. Pips are gold.
  A faint five-point star glows behind the die.
- **M03 Gavel (Cursed King)** - Dark iron die with a purple curse glow in the cracks. A big black war hammer with a
  purple-lit head lies across the top face; the wolf stands behind it with a small spiked crown, one paw on the handle.
  Pips are purple. Small padlock chips orbit the die. Background glow: violet.
- **M04 Harlequin (Court Jester)** - Diamond harlequin pattern, alternating magenta and teal, with gold bells at two top
  corners. A jester hat with two floppy tips sits on the wolf, which grins and has a playing card tucked under one paw. Two
  pips are drawn slightly offset, as if flickering. Background glow: pink-teal.
- **M05 Marauder (Goblin King)** - Mossy green die with rusted brass corner caps. A swirling green portal opens on the front
  face with small goblin hands reaching out. The wolf wears a crude iron crown and carries a stolen sack, ears torn. Pips are
  lime. Background glow: toxic green.

## Art brief for the art session

Status: **Art brief** (not code); VFX profiles exist for all seven under `Controllers/Effects/Dice/Profiles`. Match against them was not checked.

Follow `UNIFIED_SPEC.md` and the owner's dice rules: build from the rarity base model (Legendary snake, Mythic wolf), copy the
creature, recolour only, 4-stud die, 7 tiers, ParticleEmitter VFX. Suggested looks:

- L03 Meridian: horizontal gold band glowing across the die, light runs along a row when it is full.
- L04 Pillar: vertical stone-white pillar line, glows when its column is full.
- L05 Mosaic: tile mosaic pattern on the top face; a ripple over the whole board when full.
- L06 Pantheon: five coloured gems, one per type colour.
- M03 Gavel: Cursed King's dark iron hammer motif, purple curse glow; lock plates fly to the opponent's dice.
- M04 Harlequin: Court Jester's diamond harlequin pattern, pips that flicker; a card-flip effect on the changed dice.
- M05 Marauder: Goblin King's green portal swirl; a portal opens in the enemy lane.
Marker records for the client are documented at the top of `Ascended.luau` (`Gv`, `Hq`, `Mr`, and `Bm` on boosted shots).
