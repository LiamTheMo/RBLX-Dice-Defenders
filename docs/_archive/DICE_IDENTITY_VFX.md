# Dice identity VFX: per-die briefs for every Legendary, Mythic and Secret (2026-12-17)

> 2026-12-22: the effects described here were replaced by modelled props, see [DICE_PROPS.md](../DICE_PROPS.md). Kept as history.

Status: design brief only (docs). No code, profile or asset was changed. Owner request that started it: every Legendary, Mythic and Secret die today shows the same
ground-ring plus chevron idle in its own colour; the owner wants each one to have **its own visual identity matching the anime it homages and its own abilities**, and the
visuals to get **grander with rarity** (a Legendary must look clearly worse than a Mythic, a Secret must look "crazy good").

Scope: 16 dice of the 64-dice roster: Legendary L01-L08 (8), Mythic M01-M04 (4), Secret S01-S04 (4). Worlds: W1 Solo Leveling homage (L01, L02, M01, S03, S04),
W2 Demon Slayer (L03, L04, M02), W3 Dandadan (L05, L06, M03, S01), W4 Jujutsu Kaisen (L07, L08, M04, S02). Names, colours, rarities: `src/shared/Display.luau`.
Moves: `src/shared/Movesets/{Legendary,Mythic,Secret}.luau`. Kit reference (third-party, look only, never reuse their ids): `docs/VFX_KIT_ATLAS.md`.
Engine facts used here: `docs/_archive/DICE_VFX_REFERENCE_AUDIT.md`, `Effects/Dice/{Layers,IdleRegistry,UltFeel,OathBlades}.luau`, `Profiles/{L01,L02,M01,S03,S04}.luau`.

**Naming rule.** Player-facing text (names, descriptions, tooltips, popups) uses only the original names in `Display.luau`. The "Internal source" line of each die names the
anime motif so builders can research it; it must never be copied into any player-facing string. No kit texture id, mesh or sound is reused (kit = look reference).

---

## 0. The problem and the rules that fix it

Today (all 16): `idle_glyph` (KA_RuneRing, RING role) plus a diamond / chevron layer plus a glow, recoloured. Silhouette at board distance = "coloured ring on the floor",
identical for a Legendary and a Secret. The Secret S04 and Mythic M01 add a counter-turning second ring and a column, but still read as the same ring family.

New rules (apply to every die below):

1. **One signature element per die, and it is not a ground ring or a chevron.** Each die has exactly one persistent "silhouette element" (a crescent stack, a vertical wheel, a
   ghost cube, a shrine gate, a half-sun fan, ...). Moving streams (motes, wisps, embers, ribbons) decorate it; they never replace it.
2. **One persistent instance, anchored to the die.** Per the owner's idle ruling (see `IdleRegistry`): the idle is created ONCE per die, loops forever, follows the die (lobby
   follower and board), and is cancelled on any removal (merge, boss wipe, sell, round end). Steady elements use roles RING / GLOW / CORE through
   `IdleRegistry.isSteady` (one long-lived particle re-emitted every 20 s with a 4 s cross-fade); streams use SPARKS / SMOKE-DUST and respect `MAX_STEADY_OVERLAP`.
3. **Ground rings are reserved for abilities, not idle.** A ring shape may appear in a move beat (shockwave, seal closing), never as the idle silhouette. Exception: the
   Secret ground aura (section 1) is a soft light pool, not a ring decal.
4. **Per-ability silhouettes.** Each move gets its own sprite shape and motion (S04's GRAND REWORK 2026-12-17 is the template: BloodBead, SpinBlade, CK_Chevron,
   DuelBrackets, CounterX, BladeFan, BladeRose). Two moves of one die never share a silhouette; two dice never share one either (consistency table, section 4).
5. **Colour is secondary.** Recolouring a neighbour's profile must not produce a valid-looking second die: shape, motion and placement differ first.
6. **Lobby legibility.** In the lobby the die floats with a name text and icon above it. Keep the 3 studs above the die free of opaque layers (thin additive wisps allowed);
   tall Secret elements bend behind or beside the die, not through the label.
7. **Low quality / reduced motion** (`Quality.luau`): Legendary keeps its signature element only (about 8 live), Mythic keeps element plus one stream (about 14), Secret keeps
   element plus one stream plus the ground light (about 18). Reduced motion freezes spin and orbit into slow fades, never removes the silhouette element.

## 1. Grandeur ladder (measurable)

Numbers are caps, not targets to exceed. "Live" = simultaneously alive idle particles at pip 7 on Full quality. Die body is about 4 studs wide (S04 header).

| Metric | Legendary | Mythic | Secret |
|---|---|---|---|
| Idle layers (signature + streams + glow) | 3 to 4 | 5 | 6 (the engine maximum) |
| Live idle particle budget | <= 20 (aim 12 to 18) | <= 28 (aim 22 to 28) | <= 36 (aim 30 to 36) |
| Low quality | 2 layers, ~8 live | 3 layers, ~14 live | 4 layers, ~18 live |
| Silhouette element reach (tallest or widest persistent part) | 5 to 7 studs (1.3 to 1.8x die) | 8 to 10 studs (2 to 2.5x die) | 12 to 14 studs tall or wide (3 to 3.5x die) |
| Distinct motion systems running at once (spin, rise, orbit, pulse, sweep, strobe) | 2 | 3 | 4, plus the periodic flare as a fifth |
| Presence beyond the die | none: everything within 7 studs of the die centre | a soft ground glow 8 to 10 studs (2 to 2.5x footprint), one colour | ground light plus aura pool 14 to 20 studs (3.5 to 5x footprint), two colours, faint, plus a light (`light` layer, range <= 18) |
| Periodic signature flare | none | one small flare every 14 s: 1 layer, <= 0.8 s | every 8 s: 3 layers, <= 1.5 s, always the same readable shape (counted as a burst on top of the idle budget, +8 live max) |
| Nameplate-worthy | no | no | yes: the die reads as an event; it can carry a name-shimmer in the lobby (display text only, rarity-colour pulse, no gameplay) |
| Ultimate (Tap) spectacle | 2 beats, <= 4 layers per beat, <= 1.2 s total, <= 3 roles per beat, UltFeel trauma <= 0.26, punch -2 | 3 beats (cast, release, impact), <= 5 layers per beat, 1.8 to 2.2 s, <= 4 roles per beat, trauma <= 0.30, punch -2 to -3, one ground flare 2.5x footprint | 4 beats (anticipation, release, impact, aftermath), <= 6 layers per beat, 2.6 to 3.2 s, <= 5 roles per beat, trauma <= 0.35, punch <= -3, plus a 0.3 s `screen` vignette and a ground-light swell 5x footprint |
| Capstone (pip 7) idle gain | +1 stream layer | +1 layer, element grows 25% | element grows 40%, flare shortens to 6 s |
| Pip-tier escalation (idle) | pip 1-2: element only; 3-4: + stream; 5-6: + glow / second part; 7: full | pip 1-2: element + 1 stream; 3-4: + second stream; 5-6: + ground glow; 7: + flare | pip 1-2: element + stream + ground light (small); 3-4: + second stream; 5-6: + aura pool, flare every 12 s; 7: full set, flare every 8 s |

Role caps: the engine today caps beats at <= 3 roles and 6 layers (S04 header). The 4 and 5 role figures above need `DiceVfxLogic.validate` to accept 4 (Mythic) and 5
(Secret) roles per beat: flagged in the implementation order (step 0).

**Rule: the 1-second glance.** At the default board camera, half resolution (the squint test), a viewer must be able to say within 1 s:
- Legendary: "that die has its own shape": one identifiable silhouette, little motion, colour matches the die.
- Mythic: "that die is doing something": silhouette plus one obvious motion (spin, orbit, rising), a glow on the floor around it.
- Secret: "that die is an event": a big silhouette towering over the neighbours, at least two things moving in different ways, a visible ground light pooling across the
  neighbouring cells, and (every 8 s) a flare. A Secret idle placed next to a Mythic idle at board distance must win the squint test on size, motion count and light
  every time; if a reviewer cannot tell which of the two is the Secret in 1 s, it fails and the Secret gets more (not the Mythic less).

Per-die glance lines are below. Particle counts are approximate sums of `rate x lifetime` of the listed layers and must be checked with `Loop.luau` in Studio.

Layer notation: `role | sprite (existing key, or NEW) | live | motion`. Kit names are from `VFX_KIT_ATLAS.md` (copy the structure, not the asset).

---

## 2. Legendary (8): own silhouette, low motion, no presence beyond the die

### L01 Carapax (W1, gold #D6B45A, devour king)
- Internal source: the insect king who devours the fallen and grows. Fantasy: a gold chitin king that feeds on every kill and wears its meals.
- **Signature idle: "devour funnel".** A pair of gold mandible crescents hovering above and slightly in front of the die, slowly opening and closing (the one persistent
  element), with gold motes spiralling inward from 3 studs out into the die (a small inward funnel, like Tornado-01 reversed).
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | MandibleCrescent (existing), 5 studs wide, open/close 3 s | 1 |
  | SPARKS | DevourOrb motes (existing) spiral inward, speed -2, 1.2 s life | 10 |
  | GLOW | ShellScales (existing) glints on the rear shingle seam, pulse with the devour meter | 2 |
  | GLOW | SoftGlow gold behind the die | 1 |
  Total 4 layers, 14 live. Reach 6 studs. Motion systems: inward spiral + jaw open/close (2). Kit: HealAoe (the plus stream structure inverted), Tornado-01 (spiral).
- 1-second glance: "a gold jaw crown over a die being fed by a stream of gold specks."
- Pip tier: pip 1-2 jaws only; 3-4 + motes; 5-6 + seam glints; 7 jaws gain a second pair behind (wing hint) and the mote rate follows the devour meter (0 to 10).
- Abilities:
  | Move | Visual |
  |---|---|
  | dive (pip 1, every 5th attack) | the mandibles snap shut on the target: a gold-black crater with the stun spark (existing hit) |
  | gorge (pip 3, kill) | a DevourOrb flies from the corpse into the die, the jaws chomp once, +1 seam light |
  | gorgebrute (pip 3, Brute kill) | the same with a larger orb and a CK_CrackLine crack across the shell |
  | molt (pip 3, life back) | shell splits (two halves slide apart), HealAoe plus stream rises, shell re-forms gold-bright |
  | brood (pip 5, wave start free die) / brood_drop | gold egg glow on the empty cell, shell shards pop, the new die grows in |
  | feast (pip 5, passive) | seam lights brighten per devour (no beat) |
  | wingslash (pip 5, every 3rd hit) | wing ribbon streaks (WingRibbon) pierce through two enemies |
  | apex (pip 7 Tap, 3 devour) | giant jaw (10 studs, mandible crescent mesh) closes from above on the front enemy, gold shock, devour orbs stream back to the die, apex aura loop 8 s (aura as a gold flame sheath, not a ring) |
- Ultimate (Legendary rung): beat 1 jaw descends 0.5 s, beat 2 close + orbs 0.7 s; 4 layers; Feel L01apex (existing trauma 0.26, punch -2).
- Sting: summon = a shell cracks open and a gold pop (Star4 + chips); merge = shingles ripple outward, a small jaw snap.
- Sprites: existing all. NEW (optional, 1): `WingVein` (rear wing hint at pip 7; procedural: feasible).

### L02 Warchant (W1, ember brown #8A3B1C, orc shaman)
- Internal source: the high orc shaman: gravity, the army song, hellfire. Fantasy: a war-caller that bends the lane inward and sets it alight.
- **Signature idle: "war banner and gravity coal".** A tattered flame pennant (two ribbon streamers rippling) rising from the rear-right ornament staff, and a small hellfire orb
  hovering at its top with embers pulled inward into it (gravity well). Silhouette: a tall thin pennant.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | Pennant NEW, 2 streamers waving 2 s | 2 |
  | CORE | the orb: S01_FlamePuff + HardGlow, 1.5 studs, pulse | 1 |
  | SPARKS | Ember inflow (existing) toward the orb, speed -3 | 9 |
  | GLOW | WarChantRing (existing sprite) as a faint note-ring that expands off the orb every 4 s | 1 |
  Total 4 layers, 13 live. Reach 7 studs (tall). Motion: wave + inflow (2). Kit: Meteor ball (flame tongues), Gravity needles inverted.
- 1-second glance: "an orange war-flag flying from a die, with sparks falling into a coal."
- Pip tier: 1-2 orb + inflow; 3-4 + pennant; 5-6 + the note-ring; 7 pennant grows a second tier and the orb gets flame tongues.
- Abilities:
  | Move | Visual |
  |---|---|
  | blast (pip 1, hit) | ember burst, 8-stud splash, the target flares |
  | crush (pip 3, every 6th hit) | GravitySpoke lines pull the lane to one point, then a hellfire thump (inward lines first, then outward shockwave) |
  | chant (pip 5, wave start) | banner snaps taut, note-ring pulses across all dice, each die a faint orange rim |
  | pyre (pip 5, every 12 s) | a flame column stands on the front enemy (FlameStream, 9 studs wide), embers rise 5 s |
  | collapse (Tap) | the whole lane drags to the front point (inward spokes, full lane), one huge thump, slow-blue frost tint cue from the slow, cinders fall; Feel L02collapse (0.32, punch -3) |
- Ultimate: beat 1 lane pull 0.6 s, beat 2 hellfire thump + burn 0.8 s.
- Sting: summon = banner unfurls (pennant growing from the staff); merge = a drum thump ring-less (inward embers then a pop).
- Sprites: existing + NEW `Pennant` (procedural: feasible, 1).

### L03 Lunaris (W2, lavender #C9B8FF, moon crescents)
- Internal source: the moon-breathing swordsman whose crescents extend past the blade. Fantasy: reach: every cut is longer than it looks.
- **Signature idle: "waxing crescents".** A stack of three crescent blades (small, medium, large) floating in front of the die, each sliding outward and fading in a repeating
  3 s train so the cut seems to be extending; a pale moon glow behind. Silhouette: nested crescents fanning right.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | CK_Crescent (existing), three scales 2.5 / 4 / 6 studs, outward slide + fade | 3 |
  | SPARKS | ManaMote lavender motes trailing the crescents | 7 |
  | GLOW | SoftGlow lavender, breathing | 1 |
  Total 3 layers, 11 live. Reach 6 studs. Motion: outward slide + breath (2). Kit: Slash Example (crescent sweep structure), Slashes ribbon.
- 1-second glance: "a pale moon-blade getting longer in front of the die, again and again."
- Pip tier: 1-2 one crescent; 3-4 three; 5-6 + motes; 7 + a thin outer fourth crescent (the extension past the blade) at 7 studs.
- Abilities:
  | Move | Visual |
  |---|---|
  | split (pip 1, every hit) | the hit crescent splits into two thin crescents flying on through two enemies |
  | fan (pip 3, every 4th attack) | four crescents fan out like a hand, each at a random enemy |
  | reach (pip 3, crit) | one very long thin line-crescent (6 studs x 18) pierces four enemies |
  | moonmark (pip 3, every 12 s) | a small crescent brand glows on the strongest enemy (weakness mark) |
  | pale (pip 5, passive) | glow brightens (no beat) |
  | crimson (Evo 1, every 10 s) | red crescents drift across the lane, every enemy bleeds red specks |
  | eclipse (Tap) | nine crescents rain from above in a staggered rain (0.1 s apart), a dark disc covers the moon glow for a beat (eclipse), then a pale ring-less flash; Evo 1 execute marks flash red |
- Ultimate: beat 1 the die's own crescents gather up (0.5 s), beat 2 the rain (0.7 s).
- Sting: summon = one crescent sweeps left to right; merge = the crescents fuse into a larger one that fades.
- Sprites: existing. NEW (1, optional): `MoonPhase` strip (waxing 8 frames; procedural: feasible).

### L04 Dream Rail (W2, violet #7A58D6, the train demon)
- Internal source: the train that lulls passengers to sleep and feeds on their dreams. Fantasy: a ghost train rolling through a lullaby.
- **Signature idle: "ghost rails".** Two thin glowing rail lines running forward from the die along the floor 10 studs (not a ring: a long strip), and every 6 s a faint ghost
  train silhouette (lit windows) slides along them and fades; sleepy dream bubbles rise from the die.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | RailTrack NEW (two rails with sleepers) lying flat, 10 studs long | 1 |
  | CORE | GhostTrain NEW silhouette, passes every 6 s, 4 studs tall | 1 |
  | SPARKS | Bubble (existing) rising with DreamZz NEW glyphs (sparse) | 7 |
  | GLOW | SoftGlow violet | 1 |
  Total 4 layers, 10 live. Reach 10 studs long, 3 tall. Motion: slide + rise (2). Kit: Summoning Free VFX hub, Portal-01 swirl (dream tunnel), HealAoe mist as the drowse.
- 1-second glance: "a purple railway under a die with a ghost train sliding past."
- Pip tier: 1-2 rails; 3-4 + bubbles; 5-6 + the ghost train every 8 s; 7 the train every 6 s and the windows glow.
- Abilities:
  | Move | Visual |
  |---|---|
  | train (pip 3, every 8 s) | a full ghost train crosses the lane, hitting all, pulling victims back; whistle puff; windows spill violet light |
  | doze (pip 3, every 5th hit) | a bubble closes around the target, "z" glyphs, it droops (1.5 s stun) |
  | sync (pip 5, every 5th hit) | the row's rails light up in sequence, speed chevrons ride them |
  | line (pip 5, passive) | rails glow brighter when the row is full |
  | fullbeam (pip 7, every 8th hit, row full) | a double beam fires down the full row, all enemies +20% mark flashes |
- Ultimate (this die has no Tap; the pip-7 fullbeam is its peak): 2 beats, 1.0 s total.
- Sting: summon = rails draw in forward, a short chug puff; merge = train blur past.
- Sprites: NEW `RailTrack`, `GhostTrain`, `DreamZz` (procedural: RailTrack and DreamZz feasible; GhostTrain feasible as a flat silhouette with window rects).

### L05 Gigabot (W3, teal #3E8E7E, stomping mech)
- Internal source: the giant alien robot that stomps and rains missiles. Fantasy: a walking siege machine.
- **Signature idle: "radar and thump".** A rotating radar dish above the die with a sweeping scan wedge (the persistent element), two steam vents puffing in rhythm, and
  panel lights blinking on the corners. Every 4 s the die gives a tiny stomp (die squash <= 0.2 stud) with a dust puff.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | RadarSweep NEW wedge on a short mast, 6 studs, rotating 4 s | 1 |
  | SMOKE-DUST | CurlSmoke steam from two side vents, puff on the beat | 6 |
  | SPARKS | blinking panel lights (Sparkle4 teal / amber, fixed positions) | 4 |
  | SMOKE-DUST | stomp Dust puff every 4 s | 3 |
  Total 4 layers, 14 live. Reach 6 studs. Motion: sweep + steam + thump (3 distinct but the thump is a flare-sized pulse; counted 2 for the cap since steam is puffed on the same beat). Kit: Tech Sphere (hex, cyan light), Explosion-01 puff structure for steam.
- 1-second glance: "a die with a spinning radar on top, huffing steam."
- Pip tier: 1-2 radar; 3-4 + steam; 5-6 + panel lights; 7 two radars (counter-rotating) and a missile-pod hint (Evo 1: 3 small tubes).
- Abilities:
  | Move | Visual |
  |---|---|
  | stomp (pip 1, hit) | a footfall: dust blast 10 studs, teal crack lines (W2GroundCrack) |
  | tremor (pip 3, every 5th hit) | the lane shudders (all enemies bounce), knock-back chevrons |
  | roar (pip 3, boss spawn) | the radar flares red, siren sweep across the lane, slow cue |
  | aftershock (pip 3, kill) | small dust + spark pop at the corpse |
  | muster (pip 5, every 20 s) | all 15 board dice get a teal panel flash, a deep clank |
  | missiles (Evo 1, every hit) | 3 small missile streaks with smoke trails (Pip streaks) |
  | rampage (Tap) | the mech raises a fist: a big stomp (20 studs of cracks), everything stunned (spark stars), boss gets a red mark; Evo 1 a second stomp 0.3 s later |
- Ultimate: beat 1 fist rises 0.5 s, beat 2 slam + cracks 0.7 s; Feel trauma 0.26.
- Sting: summon = a drop-in thud with dust; merge = gears clank (two interlocking gear sprites snap).
- Sprites: NEW `RadarSweep` (procedural: feasible), existing CurlSmoke, W2GroundCrack, Pip streaks.

### L06 Phantom (W3, pale blue #BFE9FF, astral double)
- Internal source: leaving the body as a spirit. Fantasy: the die and its ghost, never quite in the same place.
- **Signature idle: "the slipping double".** A translucent ghost copy of the die (a soft cube outline) drifting out of sync beside the die, tethered to it by a thin glowing thread;
  every 6 s it slips fully out, darts forward and snaps back (matches the `slip` haste window). Soul wisps rise off the ghost.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | GhostCube NEW (soft-edged cube outline, 4 studs), offset 1.5 studs, lagging the die's bob | 1 |
  | beam | tether thread, 0.06 wide, die to ghost | 1 |
  | SPARKS | SoulWisp (existing) rising from the ghost | 8 |
  | GLOW | SoftGlow pale | 1 |
  Total 4 layers, 11 live. Reach 6 studs. Motion: lag drift + wisps (2). Kit: Astral Copy (disc plus shards: the ghost body idea), Sasuke aura (wisps).
- 1-second glance: "two dice, one solid and one a pale ghost, holding hands by a thread."
- Pip tier: 1-2 ghost; 3-4 + thread; 5-6 + wisps; 7 the ghost drifts wider (2.5 studs) and a second faint ghost behind it.
- Abilities:
  | Move | Visual |
  |---|---|
  | echo (pip 1, every hit) | the ghost mirrors the shot: a pale copy of the hit flicks 0.15 s later |
  | slip (pip 3, every 6 s) | the ghost darts out, the die flares pale, speed chevrons, snaps back |
  | strike (pip 3, every 6th hit) | the ghost teleports to a random enemy and cuts it (a pale slash) |
  | pact (pip 5, wave start) | thread pulses, a soft blue rim lights the die and (Evo 1) its mate |
  | twin (pip 5-7, hit) | the ghost fires a second pale bolt at the strongest enemy |
  | outofbody (Tap) | the die goes dark and hollow for 0.3 s while a bright ghost shoots out and circles the die at speed; both blaze; thread becomes a ring-less lightning arc |
- Ultimate: beat 1 hollow (0.3 s), beat 2 orbit blaze (0.9 s).
- Sting: summon = the ghost steps out of the die; merge = ghost and die overlap, flash, split again.
- Sprites: NEW `GhostCube` (procedural: feasible).

### L07 Sealcube (W4, blue #4D8FE6, the prison realm)
- Internal source: the sealed prison realm, a cube that traps a target. Fantasy: a locked box that nothing leaves.
- **Signature idle: "caged cube".** A larger wireframe cube (1.6x the die) slowly rotating around the die with four sealing tags (paper strips) orbiting its edges; one flickering
  crack-glint line on a random edge. Silhouette: a nested rotating cube.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | CubeWire NEW (iso wire cube, 6.5 studs), rotating 12 s | 1 |
  | SPARKS | SealTag NEW strips (ScrollRibbon recolour) orbiting | 4 |
  | SPARKS | CK_Lock icon flick every 5 s, CrystalShard glints | 5 |
  | GLOW | SoftGlow blue | 1 |
  Total 4 layers, 11 live. Reach 6.5 studs. Motion: spin + orbit (2). Kit: Tech Sphere (hex wire, thin rings), ForceField-01 (wire sphere).
- 1-second glance: "a blue cage cube turning around the die with paper seals riding it."
- Pip tier: 1-2 wire cube; 3-4 + tags; 5-6 + lock flick; 7 a second counter-rotating cube inside (double seal).
- Abilities:
  | Move | Visual |
  |---|---|
  | seal (pip 3, boss/enemy spawn) | a wire cube closes around the enemy (6 faces slam shut, 0.4 s), frost-blue light, tag stamps |
  | lattice (pip 3, every 8th hit) | a flat grid of light snaps on the target (1.5 s freeze) |
  | panic (pip 3, life lost) | every enemy gets a small cube shell; a red lock flash |
  | chain (pip 5, passive) | tags orbit faster |
  | realm (Tap) | the whole lane is boxed: a huge cube drops over the lane (a wire cube 40 studs, thin lines, additive), all enemies locked, dice get +speed rim; Evo 1 the cube contracts (pull-back); Evo 2 clocks reset (a spinning timer glyph) |
- Ultimate: beat 1 cube descends 0.6 s, beat 2 closes + pull 0.8 s; Feel trauma 0.26.
- Sting: summon = faces slam into place; merge = the cube spins faster for 1 s and clicks.
- Sprites: NEW `CubeWire`, `SealTag` (procedural: feasible; SealTag can reuse ScrollRibbon).

### L08 Arbiter (W4, ivory #F2F1E6, the adapting general)
- Internal source: the eight-handled divine general whose wheel turns to adapt to each attack. Fantasy: it learns the enemy and answers every kind.
- **Signature idle: "the ratchet wheel".** A vertical eight-spoke wheel standing behind the die like a halo (the persistent element), turning one notch (45 degrees) with a
  spark every 2 s (the "adaptation click"), three small gems on the rim lighting per learned kind (grunt, brute, boss meters). Silhouette: a full vertical wheel.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | SpokeWheel NEW (8 handles, 6 studs), ratchet-turn | 1 |
  | SPARKS | click sparks at the notch (Star4), 3 gems (HardGlow) | 5 |
  | SPARKS | motes in ivory/gold (ManaMote) | 6 |
  | GLOW | SoftGlow ivory | 1 |
  Total 4 layers, 13 live. Reach 6 studs. Motion: ratchet spin + pulse of gems (2). Kit: RNG-Aura-02 (winged star: halo idea), Summoning Free VFX (disc).
- 1-second glance: "a pale wheel clicking round behind a die."
- Pip tier: 1-2 wheel; 3-4 + gems; 5-6 + sparks; 7 a second wheel layer, counter-ratcheting, rim gems glow solid.
- Abilities:
  | Move | Visual |
  |---|---|
  | learn x3 (pip 1, hits by kind) | gem lights fill (grunt, brute, boss), the wheel clicks forward |
  | turn (pip 3, every 6th hit) | the wheel snaps a full turn, a heavy cut (bright slash across the target) |
  | chip (pip 3, hit) | a thin extra slash on the enemy behind |
  | prime (pip 5, boss spawn) | boss gem and wheel flash; instantly full; a gold flare |
  | reckon (pip 5, life lost) | wheel spins free, all dice get an ivory rim |
  | halo (Evo 1, every 5th) | the wheel breaks off and rolls as a halo shockwave (ring-less: arcs) |
  | verdict (Tap) | the wheel doubles in size above the strongest enemy and slams down (VerdictScale glyph stamps), all gems full |
- Ultimate: beat 1 wheel rises 0.5 s, beat 2 slam + stamp 0.7 s.
- Sting: summon = wheel clicks into place with a spark; merge = wheel spins one full turn.
- Sprites: NEW `SpokeWheel` (procedural: feasible), existing VerdictScale.

---

## 3. Mythic (4): own silhouette, one clear motion, a soft ground glow, a small periodic flare

### M01 Dreadwing (W1, flame orange #F26B1D, the dragon king)
- Internal source: the dragon king's paralysing fear and dragon breath. Fantasy: a dread monarch whose presence slows the world and whose breath burns.
- **Signature idle: "heat crown and fear fall".** A crown of five flame tongues standing on the die top (FlameCrown, 5 studs) with a heat-shimmer column above it (rising
  haze); dread smoke does not rise: it **sinks** from the crown in dark falling curtains and pools at the base (fear presses down). The DreadMark hangs above, pulsing slowly.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | FlameCrown (existing) 5 tongues, flicker | 5 |
  | SMOKE-DUST | Mist haze rising, additive thin, 8 studs tall | 5 |
  | SMOKE-DUST | dark Smoke2 sinking curtains, pooling at the base | 8 |
  | CORE | DreadMark (existing) 2.5 studs above, pulse | 1 |
  | GLOW | ground glow 9 studs orange (SoftGlow flat) | 1 |
  Total 5 layers, 20 live (Low: crown + haze, 10). Reach 9 studs tall, 9 studs ground. Motion: flicker + rise + sink (3). Periodic flare: every 14 s a short breath puff (FlameStream cone forward, 0.8 s). Kit: Meteor flame tongues, Fire-Aura-01 structure, Curse aura (wisps).
- 1-second glance: "a die wearing a flame crown with a heat column above and black smoke pooling at its feet."
- Pip tier: 1-2 crown (3 tongues); 3-4 + haze; 5-6 + sinking smoke and DreadMark; 7 five tongues, ground glow, breath flare.
- Abilities:
  | Move | Visual |
  |---|---|
  | breath (pip 1, every hit) | a flame cone on the front enemy and two behind, each stamped with a DreadMark that lingers 4 s |
  | contagion (pip 3, Dread kill) | the mark leaps from the corpse to two nearest (a spark arc + ember burst) |
  | terror (pip 3, hit) | slowed enemies get a DreadSpikeRing slow cue and drooping speed lines |
  | dominion (pip 5, passive) | the crown burns taller (no beat) |
  | wyrm / sovereign (Evo 1 / 2) | the marks grow (bigger DreadMark, extra spikes), crown gets a second tier |
  | roar (pip 7, every 8th hit) | a full-lane flame blast with an expanding cone and every enemy marked; Feel M01roar (0.3, punch -2) |
- Ultimate (Mythic rung): beat 1 the crown flares and the die inhales (haze pulled in) 0.5 s; beat 2 the lane-wide breath cone 0.8 s; beat 3 marks stamp on everyone + ground scorch 0.7 s.
- Sting: summon = flame crown ignites tongue by tongue; merge = a breath puff and the crown re-forms.
- Sprites: existing. NEW (1): `BreathCone` (procedural: feasible).

### M02 Solstice (W2, amber #FFB300, the sun and the twelve-step dance)
- Internal source: the first breathing style's sun and the twelve-form dance. Fantasy: a sun that never sets, danced in twelve steps.
- **Signature idle: "rising half-sun".** A half-sun rising from the floor behind the die (a semi-circle with a fan of long rays, 9 studs wide) that slowly swells and settles; a
  figure-8 ribbon of flame (S01_FlameStreak) dances around the die (the dance path); twelve tick lights on the sun's arc, one lit per attack step in turn.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | HalfSun NEW + RayFan NEW (rays slowly wheel), 9 studs | 2 |
  | SPARKS | S01_FlameStreak ribbon along a figure-8, 2.5 s lap | 8 |
  | CORE | TwelveTicks NEW on the sun arc (12 dots, one hot) | 1 |
  | SMOKE-DUST | embers rising (Ember) | 8 |
  | GLOW | ground glow 9 studs amber | 1 |
  Total 5 layers, 20 live. Reach 9 studs wide. Motion: swell + figure-8 orbit + ray wheel (3). Flare: every 14 s a corona flash (M02_CoronaRing2, 0.8 s). Kit: Fire-Aura-01, Slashes ribbon.
- 1-second glance: "a sun coming up behind a die, with a flame ribbon dancing round it."
- Pip tier: 1-2 half-sun; 3-4 + ribbon; 5-6 + ticks and embers; 7 the sun clears the horizon (full-disc halo), ribbon doubles.
- Abilities:
  | Move | Visual |
  |---|---|
  | slash (pip 1, hit) | a gold crescent pierces two enemies, an ember burn mark |
  | step (pip 3, every 3rd attack) | four quick front slashes in an X-quad pattern (CK_SlashSheet), the figure-8 ribbon loops once |
  | kindle (pip 3, kill) | an ember flies to the die, the tick advances, brief speed shimmer |
  | twelve (pip 5, every 12th attack) | all twelve ticks light, full dance: twelve crescents sweep all enemies in a circle sequence |
  | radiance (pip 5, passive) | sun swells slightly |
  | eight / clear (Evo 1 / 2) | a second shorter ribbon lap; the weak point is shown as a thin white cross on the target (Evo 2) |
  | dawn (Tap) | the sun climbs to full height above the lane (a 14 stud corona, rays across all enemies), stun hold, then a burn pulse; Evo 2 the weak-point crosses flash and finish |
- Ultimate: beat 1 sun climbs 0.7 s, beat 2 the corona flash + stun 0.8 s, beat 3 ember rain / burn 0.7 s; trauma 0.3.
- Sting: summon = sunrise: half-sun pops up with a ray fan; merge = ribbon spins a full lap and the ticks reset.
- Sprites: NEW `HalfSun`, `RayFan`, `TwelveTicks` (procedural: all feasible), existing S01_FlameStreak, M02_CoronaRing2, M02_Disc.

### M03 Hellrush (W3, red #FF3B30, the cursed sprint form)
- Internal source: the full cursed transformation of speed. Fantasy: speed made violent: after-images, claws, a burn of red spirit.
- **Signature idle: "afterimage sprint".** The die is perpetually "mid-sprint": three translucent afterimages of the die trail behind it, lagging and flickering; speed lines
  stream backward; red spirit flame licks up the die's top; the afterimage count follows the speed stacks (12). At 12 stacks the afterimages stretch and tear.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | 3 afterimage ghosts (FxTex_Die tinted red, 2 studs apart, flicker) | 3 |
  | SPARKS | SpeedChevron + StreakRev speed lines streaming backward | 10 |
  | CORE | red spirit flame (S01_FlameTongue, flicker) | 5 |
  | GLOW | ground glow 8 studs red (a streak-smear shape, longer behind) | 1 |
  | SPARKS | ClawMark NEW slashes flicker randomly (3 a second) | 4 |
  Total 5 layers, 23 live. Reach 8 studs (long axis backward). Motion: backward stream + flicker + heat pulse (3). Flare: every 14 s a sonic ring-less shock (a streak fan forward, 0.6 s). Kit: SasukeCurseAura (spiral streaks), Jump Trail Pack (the idea, no meshes), Slash Example.
- 1-second glance: "a red die blurring forward with ghost copies and speed lines streaming off its back."
- Pip tier: 1-2 afterimages (1); 3-4 + lines; 5-6 + flame and claw flicker; 7 3 afterimages and the ground smear.
- Abilities:
  | Move | Visual |
  |---|---|
  | rush (pip 1, every hit) | one more afterimage appears (a stack), a short speed streak; at 12 stacks all glow white-hot |
  | peak (pip 1, every 12th hit) | red crit flare, the next shot's streak is thicker |
  | lane (pip 3, every 12th hit) | a dash: the die's afterimages shoot across the lane, hitting all (a straight red streak) |
  | feed (pip 3, kill) | spirit flame leaps off the corpse into the die, a stack |
  | leash (pip 5, every few seconds) | a red thread to the teammate die, +speed lines on it |
  | fury (pip 5, passive) | flame flares taller |
  | rake / cross (Evo 1 / 2) | three claw rakes on the target (Evo 1); a cross cut (Evo 2) |
  | overdrive (Tap) | the die vanishes into a red streak and hits random enemies in a rapid blur (many thin claw slashes, 0.1 s apart), then reappears with the afterimages scattered; trauma 0.3 |
- Ultimate: beat 1 the die compresses 0.3 s (afterimages pulled in), beat 2 blur strikes 1.0 s, beat 3 scatter + flame burst 0.6 s.
- Sting: summon = the die streaks in from the side with afterimages; merge = two dice blur together into one.
- Sprites: existing SpeedChevron, StreakRev, S01_FlameTongue, PipRake. NEW (1): `ClawMark` (procedural: feasible).

### M04 Twin Void (W4, blue #2F6BFF / red #E02D3C / violet, Infinity)
- Internal source: the infinite technique's blue (pull), red (repel) and purple (fusion). Fantasy: two opposite forces orbiting one another, and what happens when they meet.
- **Signature idle: "paired orbs on an infinity path".** A blue orb and a red orb chase each other along a figure-8 (lemniscate) around the die, 2.5 studs out, at the same time
  drawing a faint infinity-loop trail; blue pulls dust inward, red pushes sparks outward. Every 6 s they cross and spark violet. A thin shell of pale hex-wire (the "nothing reaches
  me" barrier) breathes around the die.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | blue orb (HardGlow + L10_Orb3), figure-8 path | 1 |
  | CORE | red orb (same, opposite phase) | 1 |
  | SPARKS | InfinityLoop NEW trail behind the orbs (fading lemniscate) | 4 |
  | SPARKS | blue inflow streaks (Streak, inward) + red outflow sparks (Ember, outward) | 14 |
  | GLOW | void shell (KA_HexDome, 7 studs, breathing) + ground glow 9 studs blue-purple | 2 |
  Total 5 layers, 22 live. Reach 9 studs. Motion: orbit + pull-in + push-out + shell breath (3; pull and push count as one radial system). Flare: every 6 s the orbs cross: purple spark star (M04_DiamondBurst2). Kit: Tech Sphere (hex-wire sphere, two orbit rings), Gravity (needles), Pull burst.
- 1-second glance: "a blue and a red orb chasing each other round a die in a figure-8 inside a faint bubble."
- Pip tier: 1-2 orbs; 3-4 + streams; 5-6 + shell; 7 orbs leave a visible infinity trail, purple star on the cross.
- Abilities:
  | Move | Visual |
  |---|---|
  | gather / blue (pip 3, odd shots) | the blue orb fires, vacuums enemies together with inward streaks (GravitySpoke, blue) |
  | red (pip 3, even shots) | the red orb fires, a red detonation with outward shards on the target |
  | purple (pip 5, red within 2 s of blue) | blue and red orbs collide in front of the die and merge into a violet orb that bursts (violet ring-less shock + big star) |
  | focus (pip 5, passive) | orbs orbit faster |
  | rift (Evo 1, every 12th) | a dark tear opens on the strongest enemy (a black split with a violet edge, 4 s) |
  | collapse (Tap) | both orbs fuse above the die, a full-lane violet beam fires and the stacked enemies crush into a point (inward lines, then a purple scar stays on the ground, Evo 2); trauma 0.3, punch -3 |
- Ultimate: beat 1 orbs spiral together 0.6 s, beat 2 the violet beam 0.9 s, beat 3 the crush + scar 0.7 s.
- Sting: summon = the two orbs spiral out of the die; merge = they swap sides and flash violet.
- Sprites: existing HardGlow, KA_HexDome, M04_DiamondBurst2, GravitySpoke. NEW `InfinityLoop` (procedural: feasible).

---

## 3b. Secret (4): big silhouettes, four motion systems, a ground light, a flare every 8 s

### S01 Abductor (W3, mint #7CFFB2, the abduction fleet)
- Internal source: the alien abduction fleet and tractor beams. Fantasy: a small fleet that lifts the lane away.
- **Signature idle: "hovering saucer and tractor beam".** A small saucer silhouette (blinking rim lights) hovers 4 studs above the die and projects a soft translucent tractor cone
  down onto it; tiny motes lift upward inside the cone; two drone saucers orbit it on an ellipse; a scanning light disc sweeps across the ground in a 14 stud pool.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | UfoSaucer NEW (side view, 5 studs, tilt wobble) + rim lights | 2 |
  | CORE | TractorCone NEW (soft cone, 10 studs tall, flickering scan bands) | 1 |
  | SPARKS | lifted motes (Mote rising inside the cone) | 12 |
  | CORE | 2 drone saucers orbiting (DroneDot NEW) with trails | 4 |
  | RING (soft pool, not a ring) | ground scan pool: SoftGlow green, 14 studs, sweeping band | 2 |
  | GLOW | light (mint, range 16) | 1 |
  Total 6 layers, 22 live baseline, up to 34 with the flare. Reach 10 studs tall, 14 studs ground (3.5x). Motion: orbit (drones) + rise (motes) + sweep (scan band) + saucer wobble (4), flare = a beam widens to a full-board scan pulse every 8 s (0.9 s). Kit: Cero_FREE (beam mood), Portal-01 swirl (a green dish glow), Tornado-01 ribbons (inverted for the lifted motes).
- 1-second glance: "a green flying saucer hovering over a die, beaming it, with two little drones circling and a scan sweeping the floor."
- Pip tier: 1-2 saucer + cone; 3-4 + motes; 5-6 + drones and ground scan; 7 + a rim ring of lights, flare every 8 s, a fleet of five distant tiny saucers along the top edge of the screen-space cell (decoration only).
- Abilities:
  | Move | Visual |
  |---|---|
  | tug (pip 1, hit) | a thin green beam grabs the target and drags it back; a small lift spark |
  | lift (pip 1-3, every 12th hit) | the target rises in a mini cone, spins, drops (a hovering white-green lift ring-less glow) |
  | beam (pip 3, every N s) | the saucer drops a beam zone on the lane (a cylinder 10 studs, scanning bands, pulling enemies in); lasts 4 s |
  | warden (pip 5, boss spawn) | the saucer's cone widens over the boss and holds it (cage of beams) |
  | tithe (pip 5, kill) | a coin-star leaps from the corpse to the saucer, a small chime |
  | escort (pip 5-7, every few seconds) | a drone peels off and escorts a die in the row for a beat |
  | armada / descent (Evo 1 / 2) | the fleet appears: 4 saucers rim the lane; the cone becomes a full-lane curtain |
  | abduct (Tap) | the whole lane is lifted: a huge saucer shadow (a dark disc, 30 studs) swoons over the lane, beams drop on all enemies, they float 2 s, then are plucked (max HP cut) with a bright flash; trauma 0.35, punch -3, screen vignette 0.3 s, ground light swell 5x |
- Ultimate (Secret rung): beat 1 shadow falls over the lane (dim) 0.7 s, beat 2 beams drop + float 1.0 s, beat 3 pluck flash 0.6 s, beat 4 saucers leave, mint motes fall 0.6 s (total 2.9 s).
- Sting: summon = the saucer descends from above in a flash; merge = the drones dock with the saucer, flash.
- Sprites: NEW `UfoSaucer`, `TractorCone`, `DroneDot`, `SaucerShadow` (4; UfoSaucer and shadow disc procedural: feasible; TractorCone soft gradient: feasible).

### S02 Ruinshrine (W4, blood red #B01E1E, malevolent shrine)
- Internal source: the malevolent shrine: cleave and dismantle cuts, twenty fingers, a flame arrow. Fantasy: a domain of unseen cuts that unmakes everything in it.
- **Signature idle: "a gate of cuts".** A ruined shrine gate (two pillars, a lintel, a red-white sigil) standing behind the die, 8 studs tall, half-broken; thin white **slash lines**
  flicker in and out across the air in random directions around the whole board cell (the cuts you can't see until they land); ashen fingers hang from the lintel (one per wave
  clear, up to 10 visible); a dark-red ground domain scar of cracks fans out 16 studs with slow pulsing red veins.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | ShrineGate NEW (red-white gate, 8 studs), slight sway | 1 |
  | SPARKS | CutLines NEW: thin white slashes, random angle, strobe 0.12 s, 3 per s | 8 |
  | CORE | FingerTalisman NEW x up to 10, hanging, swaying | 10 |
  | RING (ground, not a ring: a crack web) | W2GroundCrack + KA_CrackNet red veins, pulse | 2 |
  | SMOKE-DUST | black ash rising (Dust, Smoke2) | 7 |
  | GLOW | light (red, range 18), ground glow 16 studs | 2 |
  Total 6 layers, 30 live baseline, up to 38 with the flare. Reach 8 studs tall, 16 wide (4x). Motion: strobe cuts + sway + vein pulse + ash rise (4), flare every 8 s: the **cut burst** (8 slashes radiate from the gate to the cell edge in one frame, with a red flash, 0.5 s). Kit: DarknessBallPart (black needles), Cero (red energy mood), Big-Crack-01, Dark Hole (black angular shards).
- 1-second glance: "a red-and-white ruined gate looming behind a die with white cut lines flashing in the air and cracks glowing red on the floor."
- Pip tier: 1-2 gate + cuts; 3-4 + ash; 5-6 + fingers and floor scar; 7 gate grows a second lintel, fingers glow, flare every 8 s.
- Abilities:
  | Move | Visual |
  |---|---|
  | volley (pip 1, every hit) | three thin white cuts through the target and two behind, red bleed specks |
  | cleave (pip 3, every Nth hit) | a big diagonal cut across the target (a long white line + red afterglow), percent chunk off |
  | sweep (pip 3, every Nth hit) | a horizontal cut sweeps the lane |
  | scar (pip 5, kill) | the corpse tears into small cuts (an 8-stud cut burst) |
  | arrow (pip 5, every few seconds) | a flame arrow (a long thin fire streak with an orange-red tail) with a burning blast; Evo 2 a second arrow |
  | finger (pip 5, wave clear) | a new finger drops onto the lintel with a dull clack and a red pulse; each finger adds a faint red light on the gate |
  | feast (pip 5, hit) | the gate glows brighter with finger count |
  | wide / ten / king (Evo 1 / 2) | wider volley lines; ten fingers lit pulses a speed ring-less shiver; king = a crown of cut lines round the gate |
  | rule (Evo 2, boss spawn) | a huge cut across the boss, the percent chunk falls off |
  | shrine (Tap) | domain expansion: the gate rises to 14 studs, the board cell goes dark-red, ten fingers burn white, 40+ thin cuts flicker across the whole lane for 2 s with a red wash, then a final cross cut; trauma 0.35, punch -3, vignette, ground swell 5x |
- Ultimate: beat 1 anticipation (the gate rises, the light drains) 0.8 s, beat 2 domain (cuts across the lane, red wash) 1.2 s, beat 3 the final cross cut 0.4 s, beat 4 ash falls and fingers cool 0.7 s (3.1 s).
- Sting: summon = the gate stamps down in a puff of ash; merge = every finger flashes, a cut burst from the gate.
- Sprites: NEW `ShrineGate`, `CutLines`, `FingerTalisman` (3: ShrineGate and fingers procedural-hard-ish but feasible as flat silhouettes; CutLines trivially procedural), existing W2GroundCrack, KA_CrackNet.

### S03 Revenant (W1, violet #7A3FE4, the shadow monarch)
- Internal source: the shadow monarch who raises the fallen as an army and rules with fear. Fantasy: the fallen kneel and rise at your word.
- **Signature idle: "the shadow court".** A tall column of shadow mist (violet-black wisps rising 12 studs and bending away from the label zone) and, around the die, kneeling shadow
  soldier silhouettes (one per shadow ally; max 3 allies, plus 3 idle ghosts, 6 total) on the ground, their eyes violet pinpoints; a domain pressure haze spreads 16 studs.
  Distinct from S04: the elements are figures and mist, not blades.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | ShadowSoldier (existing) x 6 kneeling (KneelChevron pose), violet eye flicker | 6 |
  | SMOKE-DUST | shadow mist column (Wisp2 violet-black, rising, bending) | 14 |
  | SPARKS | violet motes drifting up like souls (SoulWisp) | 8 |
  | GLOW | domain haze on the floor 16 studs (SoftGlow dark violet + Mist), a slow pulse | 2 |
  | RING (soft pool) | ground light (violet, range 18) | 2 |
  | CORE | a faint floating crown silhouette (DiamondSigil, 2 studs) above the column, dim | 1 |
  Total 6 layers, 33 live. Reach 12 tall, 16 wide (4x). Motion: rise + kneel-breath (soldiers lean) + drift + pulse (4); flare every 8 s: "arise": the soldiers stand up for 0.6 s, eyes flash violet, a dark wave pushes out 16 studs (a flat shadow pulse, ring-less). Kit: SasukeCurseAura (rising violet wisps), shadow pack smoke (black soft blob), Dark Hole shard idea (black angular shards at the feet).
- 1-second glance: "a dark violet pillar of smoke over a die with a court of kneeling shadow soldiers and a dark light across the neighbouring cells."
- Pip tier: 1-2 column; 3-4 + 3 soldiers; 5-6 + 6 soldiers, haze; 7 + crown, flare every 8 s.
- Abilities:
  | Move | Visual |
  |---|---|
  | drain (pip 1, every 15th hit) | violet soul-wisps stream from every enemy into the die (health drain), the column surges |
  | rise (pip 3, every 5th kill) | a new shadow soldier claws out of the ground at the corpse and joins the court (the court count +1) |
  | reckon (pip 3, life lost) | a violet wave from the die, every enemy shudders, wisps pulled out |
  | dominion (pip 5, passive) | all dice get a faint violet edge (rim light) |
  | cower (pip 5, boss spawn) | the boss gets a kneel chevron plate and a sealing sigil, dark pressure drops on it |
  | seize (Evo 1, every few seconds) | shadow hands (ShadowHand) grab and slam the strongest enemy |
  | chainbolt (Evo 2) | chained violet bolts between enemies |
  | muster (Tap) | the whole court charges: soldiers become shadow streaks that run down the lane; each kill sends a shadow flying; an army of silhouettes fills the lane; dark violet washes the screen edges; trauma 0.35 |
  | march (Evo 2, surge kills) | each kill leaves a shadow hand tapping the front |
- Ultimate: beat 1 the court rises and the light drains 0.8 s, beat 2 the charge down the lane (soldier streaks) 1.3 s, beat 3 the impact wave 0.5 s, beat 4 soldiers sink back 0.7 s (3.3 s).
- Sting: summon = the die rises out of a shadow pool, two soldiers kneel in; merge = the court bows and a dark wave.
- Sprites: existing ShadowSoldier, KneelChevron, SoulWisp, ShadowHand, Wisp2, DiamondSigil. NEW (1): `SoldierEyes` (tiny violet eyes sprite, procedural: feasible; optional, a violet Sparkle4 can stand in).

### S04 Sanguine (W1, crimson #8A1C2B, the blood swordsman)
- Internal source: the red knight whose oaths are blades. Fantasy: a duellist who stores every kill as a sword.
- **Signature idle: "the blade fan and the duel field".** A fan of oath blades (one per oath, up to 8) spread behind the die like a peacock tail (the existing OathBlades fan, now
  the persistent element and bigger: 8 studs), a square of four corner brackets on the ground (DuelBrackets, 14 studs: the duel field) and drifting crimson petals; every 8 s
  the blades cross in an **X flash** (CounterX) with a ring-less red pulse.
  | Layer | Detail | Live |
  |---|---|---|
  | CORE | OathBlades fan (existing mesh, per oath) + BladeFan sprite glow behind | 8 (blade parts) + 1 |
  | CORE | DuelBrackets (existing) 14 studs, flat on the floor, slow pulse | 4 |
  | SPARKS | crimson petals drifting (BloodBead + BladeRose) | 10 |
  | SMOKE-DUST | thin red haze low at the ground (a long soft strip, 14 studs) | 3 |
  | GLOW | light (crimson, range 18), ground glow 14 studs | 2 |
  | SPARKS | embers rising off the top | 8 |
  Total 6 layers, 28 particles + 8 blade parts. Reach 8 tall fan, 14 wide (3.5x). Motion: fan breathing (blades bob) + petal drift + bracket pulse + ember rise (4); flare every 8 s: the **X flash**. Kit: Slash Example, RNG-Aura-01 chain ring (for the bracket pulse), Fire-Aura-01 structure (embers).
- 1-second glance: "a crimson fan of swords spread behind a die, red petals falling, four red corner marks on the floor, and an X flash every few seconds."
- Pip tier: 1-2 fan (as many blades as oaths) + petals; 3-4 + brackets; 5-6 + embers and haze; 7 full, flare every 8 s, the blades hold a fixed crown fan.
- Abilities: unchanged from the S04 profile (already per-ability): slash (crescent sheet + 2 behind), bladeoath (blood bead into the helm), flyingblade (SpinBlade streak,
  chain 3), oathedge (helm glow), challenge (DuelBrackets close on the boss, CrossSwords sprite), retort (blade streak across the lane), bladestorm (six blades out, BladeFan),
  crimsonvow (Tap: sigil, converge, strike; oath spent, blades re-form). The change in this brief is only the idle (ring-family out, fan and brackets in).
- Ultimate: already three beats (sigil, converge, strike); to reach the Secret rung add beat 4 aftermath (blades re-form one by one, crimson petals fall) 0.7 s and the vignette.
- Sting: summon = a blade sweeps and the fan opens; merge = the blades cross in an X flash.
- Sprites: existing (BladeFan, BladeRose, DuelBrackets, CounterX, BloodBead). NEW none.

---

## 4. Consistency table: no two L / M / S dice share an idle silhouette

| Die | Rarity | Silhouette (what the eye sees) | Where | Main motion | Colour |
|---|---|---|---|---|---|
| L01 Carapax | Legendary | pair of mandibles over the die + inward funnel | above, front | jaw open/close + inward spiral | gold |
| L02 Warchant | Legendary | a tall pennant with a coal | rear-right, tall | wave + ember inflow | ember brown |
| L03 Lunaris | Legendary | nested crescents sliding out | front, flat arc | outward slide | lavender |
| L04 Dream Rail | Legendary | two long rails + a ghost train | floor, long strip | slide + rise | violet |
| L05 Gigabot | Legendary | a radar dish on a mast + steam | above | sweep + puff | teal |
| L06 Phantom | Legendary | a ghost cube tethered by a thread | beside | lag drift | pale blue |
| L07 Sealcube | Legendary | a wire cube turning around the die | around | spin + orbit | blue |
| L08 Arbiter | Legendary | a vertical eight-spoke wheel, ratchet | behind, tall | ratchet | ivory |
| M01 Dreadwing | Mythic | flame crown + a sinking black curtain | above, down | flicker + rise + sink | orange |
| M02 Solstice | Mythic | a rising half-sun with a ray fan + figure-8 ribbon | behind, wide | swell + figure-8 | amber |
| M03 Hellrush | Mythic | afterimage ghosts + backward speed lines | behind, long | streaming + flicker | red |
| M04 Twin Void | Mythic | two orbs on a figure-8 inside a hex bubble | around | orbit + pull/push | blue and red |
| S01 Abductor | Secret | saucer + tractor cone + drones | above, tall | orbit + lift + scan sweep | mint |
| S02 Ruinshrine | Secret | broken shrine gate + white cut lines + floor veins | behind, tall + floor | strobe + sway | blood red |
| S03 Revenant | Secret | tall shadow column + kneeling soldiers | above + around | rise + lean | violet |
| S04 Sanguine | Secret | a fan of swords + floor corner brackets | behind + floor | breath + drift + X flash | crimson |

Conflict checks:
- Vertical halo shapes: L08 (full wheel, behind) vs M02 (half-sun, behind, wide, with rays) vs S02 (gate with straight uprights): distinct by outline (circle, semi-disc with rays, rectangle).
- Fans: M02 ray fan vs S04 blade fan: different parts (thin rays emanating from the floor vs swords), different colours; S04's fan is hard-edged blades.
- Orbiters: L07 (cube + tags), M04 (two orbs figure-8), S01 (two drones on an ellipse): path shapes differ (cube orbit, figure-8, flat ellipse) and the orbiters differ (tags, glowing orbs, saucers).
- Floor structures: L04 rails (strip), S04 brackets (square corners), S02 cracks (web), S01 scan pool (disc), S03 haze (soft pool): different outlines.
- Red family: M03 (afterimages), S02 (gate), S04 (fan): three different silhouettes, S02 darkest, S04 crimson, M03 brightest red.
- Violet family: L04, S03, M04's purple flare: rails vs soldiers+column vs figure-8 orbs.
- Reviewer test: place each pair of same-colour dice side by side, greyscale at half res; they must still be identifiable.

## 5. Sprite inventory

Existing sprites to reuse (keys from `Effects/FxTextures.luau`): MandibleCrescent, DevourOrb, ShellScales, WingRibbon, WarChantRing, CK_Crescent, CK_SlashSheet, CK_CrackLine,
CK_Lock, CK_OathSeal, FlameCrown, DreadMark, DreadSpikeRing, S01_FlameTongue, S01_FlameStreak, S01_FlamePuff, M02_Disc, M02_CoronaRing2, SpeedChevron, StreakRev, PipRake, ShadowSoldier,
KneelChevron, ShadowHand, SoulWisp, Wisp2, DiamondSigil, HardGlow, SoftGlow, Ember, Mist, CurlSmoke1/2, Dust, Smoke2, Bubble, KA_HexDome, KA_CrackNet, W2GroundCrack, GravitySpoke, ManaMote,
L10_Orb3, M04_DiamondBurst2, ScrollRibbon, CrystalShard, DuelBrackets, BladeFan, BladeRose, CounterX, BloodBead, CrossSwords, VerdictScale, Streak, ThinStreak, Sparkle4, Star4.

New sprites (name, short description, procedural PNG feasibility; "P" = Pillow draw + blur, no hand art):
| Sprite | Used by | Description | Feasibility |
|---|---|---|---|
| Pennant | L02 | tattered flag shape, 2 streamer tails | P: polygon + noise edge |
| MoonPhase | L03 (optional) | waxing crescent strip, 8 frames | P: circle difference |
| RailTrack | L04 | two rails with sleepers, 10:1 strip | P: lines |
| GhostTrain | L04 | side silhouette with lit window rects | P: rects + rounded nose |
| DreamZz | L04 | stylised Z glyphs, soft | P: polyline + blur |
| RadarSweep | L05 | pie wedge gradient + thin arc | P: pie slice gradient |
| GhostCube | L06 | iso cube outline, soft, translucent | P: lines + blur |
| CubeWire | L07 | iso wire cube with bright corners | P: lines |
| SealTag | L07 | paper strip with a seal mark | P (or ScrollRibbon recolour) |
| SpokeWheel | L08 | eight-handled wheel | P: circle + 8 rectangles |
| BreathCone | M01 | flame cone shape | P: gradient triangle |
| HalfSun | M02 | semi-disc, bright rim | P |
| RayFan | M02 | fan of tapered rays | P |
| TwelveTicks | M02 | 12 dots on an arc | P |
| ClawMark | M03 | three-slash claw rake | P: three tapered strokes |
| InfinityLoop | M04 | lemniscate, fading tail | P: parametric curve |
| UfoSaucer | S01 | saucer side silhouette with rim lights | P: ellipses + rects |
| TractorCone | S01 | soft translucent cone with scan bands | P: gradient |
| DroneDot | S01 | tiny saucer | P |
| SaucerShadow | S01 | dark soft ellipse for the Tap | P |
| ShrineGate | S02 | torii-like broken gate with a sigil | P: rects + a hand sigil (moderate) |
| CutLines | S02 | thin white slash lines, set of 4 angles | P: lines |
| FingerTalisman | S02 | pale hanging finger shape | moderate (P with a rounded polyline) |
| WingVein | L01 (optional) | rear wing hint | P |
| SoldierEyes | S03 (optional) | tiny violet eye pair | P |

Counts: 25 listed = **22 required** + 3 optional (MoonPhase, WingVein, SoldierEyes). By rarity (required): Legendary 9 (Pennant, RailTrack, GhostTrain, DreamZz, RadarSweep, GhostCube,
CubeWire, SealTag, SpokeWheel), Mythic 6 (BreathCone, HalfSun, RayFan, TwelveTicks, ClawMark, InfinityLoop), Secret 7 (UfoSaucer, TractorCone, DroneDot, SaucerShadow, ShrineGate, CutLines,
FingerTalisman). All but ShrineGate and FingerTalisman are straight procedural; those two are moderate (flat silhouettes). No hand-painted art is required. Uploads follow the
group-owned Open Cloud route (group 33284082) through the `tools/gen_fx_textures.py` assets.json pipeline.

## 6. Implementation order (priority and effort)

0. Engine check (small): let `DiceVfxLogic.validate` accept 4 roles per beat for Mythic and 5 for Secret; add a `flare` loop (period + one-shot layers) to `IdleRegistry` or the profile
   (a `loop = false` layer re-triggered every N s by `Loop.luau`); a `light` layer cap of range 18; reduced-motion freeze rule. One agent.
1. **Secrets first (largest gap, highest impact):** S04 idle swap (cheapest: sprites exist), S03 (sprites exist), S02 (3 sprites), S01 (4 sprites). ~4 agents.
2. **Mythics:** M01 (existing profile, 1 sprite), M04, M02 (3 sprites), M03 (1 sprite). ~4 agents.
3. **Legendaries, W1 first:** L01 (all sprites exist), L02 (1 sprite); then L03, L04 (3 sprites), L07 (2 sprites), L08 (1 sprite), L05 (1), L06 (1).
4. Per-ability rework: use the S04 GRAND REWORK pattern (each move its own silhouette). Do it die by die immediately after its idle.
5. Ultimate rungs (Tap and capstone beats): Secrets get the 4-beat versions first, then Mythics (3 beats), then Legendaries (2 beats). Extend `UltFeel.RECIPES` with the new dice names (all within trauma <= 0.35, punch <= 3 deg).
6. QA per die: Studio capture at board distance, the squint test against a Mythic (Secret) or against a Legendary (Mythic), idle live count in `Loop.Stats`, Low and reduced motion
   variants, and a removal test (merge, boss wipe, sell: the idle must disappear in the same frame and `IdleRegistry.Stats().leaks` stay 0).

Estimate: 25 sprites at most (22 required), about 16 profile rewrites (the 5 W1 profiles are edits, the rest are new from the 2026-12-17 builder pattern), one small engine change.

## 7. Open points for the owner

- The brief puts Secrets' ground light 3.5 to 5x the die footprint; it will overlap the neighbouring cells. Is that wanted on the board, or only in the lobby? (Default here: lobby full, board 3x.)
- Should the lobby nameplate shimmer (Secret) be applied, or is the lobby text rarity-colour only? (Brief says optional.)
- S04 loses the two-ring idle the owner just approved ("it looks amazing now"?). Confirm the idle swap on S04 is wanted, or keep the current ring and add the fan only.
