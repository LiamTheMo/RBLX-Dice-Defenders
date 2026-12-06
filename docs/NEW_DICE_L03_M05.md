# New dice L03-L06 and M03-M05, boss drops, wave-500 decks

Rules are written and tested (`src/server/Rules/NewDice/Ascended.luau`, `tests/luau/ascended.spec.luau`). The dice are in
`Config/Dice.Pending`, so nothing can roll, drop or be granted yet. They have no art, Display / DiceAssets rows, icons or VFX.
To release one: build its art (brief below), then add its id to `RELEASED` in `Config/Dice`. The `-- @release` header in
`ascended.spec.luau` releases them for that spec only.

## Legendaries (board fill)

The board is 5 columns x 3 rows. Bonuses are read at shot time; one source never stacks with itself, different sources multiply.

| Id | Name | Base | Ability |
|----|------|------|---------|
| L03 | Meridian | 16000 | While its whole row (5 cells) is full, every die in that row deals +40% damage. |
| L04 | Pillar | 16000 | While its whole column (3 cells) is full, every die in that column deals +100% to Brutes and Bosses. |
| L05 | Mosaic | 15000 | While all 15 cells are full, every die you own deals +60% damage. |
| L06 | Pantheon | 15000 | Every die you own deals +10% for each different die type on the board (max 5). |

Fill bonuses also add attack speed: Meridian +15% (row full), Pillar +15% (column full), Mosaic +25% (board full), Pantheon +4% per type.

Past wave 70 each of those bonuses also grows every wave cleared, uncapped (`from` / `perWave` in `Config/Dice`): Meridian
+1.8%, Pillar +3.1%, Mosaic +3.1%, Pantheon +0.07% per type. They multiply, so together they grow about as w^3 like the enemy HP.
Class ramps (Legendary class 7..15) are in `Config/DiceClasses`.

## Boss Mythics (effect fires when two of that die are merged together)

| Id | Name | Boss | Duel (hits the opponent) | Solo / Co-op (boon) |
|----|------|------|--------------------------|---------------------|
| M03 | Gavel | Cursed King | Locks 2 random opponent dice for 5 s | All your dice deal double damage and attack 60% faster for 8 s |
| M04 | Harlequin | Court Jester | Knocks the opponent's 2 highest-pip dice down to a lower pip | Lifts your 2 lowest-pip dice by 2 pips |
| M05 | Marauder | Goblin King | Sends 6 Grunts into the opponent's lane | Pays MP worth 2 Summons |

Drop: clearing a boss wave past wave 50 drops that boss's Mythic, 0.1% on wave 51, +0.01% per wave, capped at 1%
(`Balance.BossDieDrop`, `Balance.BossDice`, `Quests.BossDieDrop`). They are never in the Roll pool, never featured and never
a shop / milestone random die. The drop shows in the loot feed; the die is paid with the run reward.

## Wave 500 (`tools/balance_sim.luau` through the `tests/luau/run.py` bundle with the seven dice released, all dice top level, 12 seeds, "full" bot)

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
