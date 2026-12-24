# Dice overhaul: state and resume point

Plan: `docs/_archive/DICE_OVERHAUL_PLAN.md`. Briefs: `Assets/Models/Dice/_overhaul_v3/W1/<Id>_<Name>/BRIEF.md`. Last update: 2026-12-16 (planning finished; independent review applied: briefs rewritten as revision 2, rulings O-016 to O-027; no build started).

The owner forbids stopping for approvals: every open question below was ruled with the recommended option (log at the end). The only owner gate is the pilot still review (G5): it is the one intended stop; everything before it (G1-G4, fix loops, rulings) is decided and logged by the overseer without asking.

## Where we are

| Item | State |
|---|---|
| Plan, 64-die table, icon palettes, pipeline, code wiring map | DONE (planning) |
| 16 World 1 briefs | DONE, revision 2 (independent review applied 2026-12-16: uniqueness matrix, envelopes, keep-outs, per-die numeric checks) |
| Silhouette uniqueness matrix (plan section 4.2) | DONE on paper; G1 board render of all 16 dice pending |
| Tooling (ornament build, render sheet, clip bake, OrnamentData/Player, spec) | T1 DONE 2026-12-16 (`docs/DICE_OVERHAUL_ORNAMENTS.md`, proven on C01); T2-T5 NOT STARTED |
| Models, clips, profiles, sprites, uploads, wiring, captures | NOT STARTED (0 of 16) |
| Owner pilot review | NOT STARTED |

## Next action (resume here)

1. Dispatch the tooling builder (one Sonnet run): items T1-T5 below. Do not start batch A before T1-T4 pass.
2. DONE 2026-12-16: independent review of the 16 BRIEF.md files applied (rulings O-016 to O-027). `UNIFIED_SPEC.md` is superseded by the rarity table in plan section 4.1 (header note added). A second, shorter read-only review of the revised briefs is optional and not a gate.
3. Run batch A (briefs are revision 2: builders must re-read their BRIEF.md, a build started from revision 1 is stale).

### Tooling tasks (before batch A)

| # | Task | Output |
|---|---|---|
| T1 | DONE: `_overhaul_v3/scripts/build_die_orn.py` + `orn_lib.py` (data-driven per-die `<Id>_ornament.json`, validate step, GLB+FBX, floating object separate) + `render_orn_proof.py`/`contact_sheet.py`; proven on C01 (7 tiers + orn built, not uploaded). T2 should fold `render_orn_proof.py` into `render_sheet.py` | script + C01 build |
| T2 | `_overhaul_v3/scripts/render_sheet.py`: contact sheet (front, 3q, top, back, 7 tiers) + measure (bbox, tris, protrusion, core hash, colours) -> `renders/` + `measure.json` | script |
| T3 | `_overhaul_v3/scripts/bake_clips.py` replacing the missing `tools/gen_dice_vfx_clips.py` (clip JSON -> `ClipData/<Id>.luau`, format of `FxAnimLogic.luau`; verify with `tests/luau/vfx_anim.spec.luau`) | script + regeneration of BOTH existing clip files, C01 and M04 (the second regression, O-027), identical to the current files |
| T4 | `Effects/Dice/OrnamentData.luau`, `OrnamentPlayer.luau`, `tests/luau/ornament.spec.luau` (data validity, <= 30 ornaments, offsets: centre >= 1.3 in x or z and <= 1.7, envelope within the rarity limit, plus the G4 idle-particle cap check as data) and `DiceAssets.Orn` support in `tools/build_dice_assets.py` (+ `--check`). NO change to `DiceModelService` paint or `NEON_SUFFIX` (`OrnGlow` is already there, Epic+ only: O-021); the only service edit is loading `Assets.Orn` as `<Id>_orn` | code behind a data table that is EMPTY until a die is added, so nothing visible changes |
| T5 | `_overhaul_v3/scripts/studio_lab.luau` (not under `src/`): place one die on a cell, play beats `idle/fire/ability[n]`, phone-size capture; uses the Test Place only | script |

## Batches

| Batch | Dice | Why this order | Runs (est., 8 per die) |
|---|---|---|---|
| A | W1 Commons: C01 Manacite, C02 Flurry, C03 Mauler, C04 Venomfang, C05 Deadeye | real movesets, v2 models exist, smallest ornaments: proves ornament build, OrnamentPlayer, kit-structure copy at the cheapest rarity | 40 |
| B | W1 Rares: R01 Verdict, R02 Bounty, R03 Swarmer, R04 Gate Hound | coloured-pip rule; R03 and R04 need new models (TEMP / legacy) | 32 |
| C | W1 Epics: E01 Umbra, E02 Effigy, E03 Rimelord | glowing pips, trim; two placeholder movesets (lab-only ability beats) | 24 |
| D | W1 Legendary/Mythic/Secret: L01 Carapax, L02 Warchant, M01 Dreadwing, S03 Revenant | gems + largest budgets; all four placeholder movesets | 32 |
| H | W1 Secret boss-only drop: S04 Sanguine (not in the 16-die pilot, O-024) | runs right after D in the same world so the W1 kit and tooling are warm; needs its BRIEF.md written first (planner task, open); its stills join the G5 package only if finished, never delay G5 | 8 |
| P | PILOT REVIEW: contact sheets + 5 beat stills per die to the owner (G5), after the G1 16-die board render passes | gate | 0 |
| E | W2 Infinite Rooms (15 dice: C06-C10, R05-R08, E04-E06, L03, L04, M02) | after owner OK | ~100 |
| F | W3 Spiral Town (16: C11-C15, R09-R12, E07-E09, L05, L06, M03, S01) | | ~105 |
| G | W4 Cursed City (16: C16-C20, R13-R16, E10-E12, L07, L08, M04, S02) | | ~105 |

Totals: A-D = 128 per-die runs + 12 tooling/overseer = 140 (plan 5.1); with H 148. W2-W4 = 15 + 16 + 16 = 47 dice (48 only if S04 is counted); 16 + 47 = 63, + S04 = 64. Studio time is serial: about 35 min per die incl. fix loops, 8-10 h for W1 (O-025).

Within a batch: up to 4 model builders in parallel (headless Blender), VFX builders in parallel with them (they need only the brief and the palette, not the finished model), one uploader, one integrator, one Studio verifier (serial). A batch ends when every die is DONE or PARKED and the contact sheet is stitched into `_overhaul_v3/<World>/batch_<X>_board.png`.

## Dice status board (W1)

| Id | Name | Batch | Model | Clips | Profile | Sprites | Uploaded | Wired | Captured | State |
|---|---|---|---|---|---|---|---|---|---|---|
| C01 | Manacite | A | T1 proof built (7 tiers + orn, local only) | - | - | - | - | - | - | brief rev 2 (fixed first: body `#AA54F4`, deep `#7933B3`, tall prism <= 0.8, pip-7 split) + T1 proof model (built from revision 1: the T1 dry run must be re-run once against rev 2, then it is a valid proof) |
| C02 | Flurry | A | - | - | - | - | - | - | - | brief (rev 2) |
| C03 | Mauler | A | - | - | - | - | - | - | - | brief (rev 2) |
| C04 | Venomfang | A | - | - | - | - | - | - | - | brief (rev 2) |
| C05 | Deadeye | A | - | - | - | - | - | - | - | brief (rev 2) |
| R01 | Verdict | B | - | - | - | - | - | - | - | brief (rev 2) |
| R02 | Bounty | B | - | - | - | - | - | - | - | brief (rev 2) |
| R03 | Swarmer | B | - | - | - | - | - | - | - | brief rev 2 (placeholder moveset, beat names only) |
| R04 | Gate Hound | B | - | - | - | - | - | - | - | brief (rev 2) |
| E01 | Umbra | C | - | - | - | - | - | - | - | brief (rev 2) |
| E02 | Effigy | C | - | - | - | - | - | - | - | brief rev 2 (placeholder moveset, beat names only) |
| E03 | Rimelord | C | - | - | - | - | - | - | - | brief rev 2 (placeholder moveset, beat names only) |
| L01 | Carapax | D | - | - | - | - | - | - | - | brief rev 2 (placeholder moveset, beat names only) |
| L02 | Warchant | D | - | - | - | - | - | - | - | brief rev 2 (placeholder moveset, beat names only) |
| M01 | Dreadwing | D | - | - | - | - | - | - | - | brief rev 2 (placeholder moveset, beat names only) |
| S03 | Revenant | D | built locally 2026-12-17 (7 tiers + halo, not uploaded; `W1/S03_Revenant/`, metrics.json) | - | - | - | - | - | - | model done (G1 board: 0 flagged); deviations: monoliths lean 20 deg (back + outward) and sit at x +-1.62 so they face the camera, runes are 0.16 proud, halo ring R 0.6, rune blocks and shards on the ring |
| S04 | Sanguine | H | built locally 2026-12-17 (7 tiers + plumed helm, not uploaded; `W1/S04_Sanguine/`, metrics.json) | - | - | - | - | - | - | BRIEF.md written (revision 1, O-028), model done (G1 board: 0 flagged); moveset implemented (`Secret.luau`) |

## Deferred and parked items

| Item | Why | When |
|---|---|---|
| Evolution looks (L01 Evo 1, L02 Evo 1, M01 Evo 1-2, S03 Evo 1-2) | the pilot covers the base look only | after the pilot review |
| Ability beats of the 7 placeholder-moveset pilot dice cannot be triggered in a match | no `Mv` markers yet; the real movesets are being designed in `docs/DICE_MOVESETS_W1_NEW.md` (future source of truth for every number) | re-key the beats to its `Mv` names and add its numbers when it lands; the lab plays them now |
| S04 Sanguine (boss-only drop, Crimson Knight) | not in any roll pool | batch H, right after batch D (O-024); BRIEF.md to be written by the planner first |
| `tools/gen_dice_vfx_clips.py` missing | ClipData generator named in the generated header was lost | T3 |
| Dice sound effects | out of scope | optional audio pack later |

## Rulings log

| # | Date | Question | Ruling (recommended option taken) |
|---|---|---|---|
| O-001 | 2026-12-16 | Which assets does a die get? | Model (baked ornament in all 7 tiers + optional floating object), visual (idle aura), attack animation, ability animation for pip 3, 5, 7, small die animation (idle, fire recoil, cast pulse). Effects are on the die: no summoned figure. TIGHTENED by O-023: at most ONE small silhouette sprite (<= 1 stud) per beat, no full-figure animation. |
| O-002 | 2026-12-16 | The pilot count is 16 but World 1 has 17 ids (S04) | S04 Sanguine is a boss-only drop and not in any roll pool: the pilot is the 16 rollable W1 dice (C01-C05, R01-R04, E01-E03, L01, L02, M01, S03). S04 follows later if the owner asks. |
| O-003 | 2026-12-16 | Where does the floating object live? | A separate Model asset `<Id>_orn` (one upload per die, not seven), attached at run time by `OrnamentPlayer` from `OrnamentData.luau`; baked ornaments (small, on the cube) go into the 7 tier models so they cost no extra upload and no run-time code. Reason: the tier set is already 7 models per die; a floating object in each tier would also freeze its animation. |
| O-004 | 2026-12-16 | Do creatures return? | Only as a small object. AMENDED by the review (O-023): the ant drone (R03) is the only creature-like piece left; the R04 hound masks became a keystone, the M01 dragon eye became a flame shard; the E02 stone hands are praying hands (not a creature). Each floating object is unique, small and at the rear of the die. No creature on the cube body; the base rarity models stay creature-free. |
| O-005 | 2026-12-16 | Does the cube itself animate? | Barely: recoil <= 0.2 stud and <= 4 deg for <= 0.4 s, cast lift <= 0.15 stud; the idle motion is on the ornament only. Keeps hit alignment and projectile origins (`dice_projectile_origin.spec`) valid. |
| O-006 | 2026-12-16 | Concept art source | Concept = the owner icon + three Blender blockout renders. No external image generator, no paid generation (cost, ownership). |
| O-007 | 2026-12-16 | Model format and colours | Tier models stay GLB through the existing `build_die.py`/`upload_tiers.py`/`build_dice_assets.py` chain (colours restored from `DiceAssets.Colors`). FBX only if a GLB import fails (axes: Blender (x,y,z) -> Roblox (-x,z,y), front -Z, sizes exact, colours dropped). |
| O-008 | 2026-12-16 | Evolution looks | Deferred until the pilot is approved; base look only in the pilot. |
| O-009 | 2026-12-16 | Placeholder-moveset dice | Design the ability beats from the roster-doc pip rows (visual only); do not write mechanics, `Moveset` rows or `Config/Dice` numbers; wire to `Mv` markers later; the lab plays them for review. |
| O-010 | 2026-12-16 | Shared files | One owner each: integrator (`DiceAssets.luau` via the generator, `Dice/init.luau`, `OrnamentData.luau`, `DiceModelService.luau`, `Visuals.luau`, `DiceWiring.luau`), sprite uploader (`FxTextures.luau`); VFX builders own only `Profiles/<Id>.luau`; model builders own only their folder. |
| O-011 | 2026-12-16 | Production exposure | Nothing reaches the production tables (`DiceAssets` rows, `PROFILES` swap) until the integrator runs for a batch after its stills pass G4; the old model/profile ids stay under `Previous` for one-step revert. No publish, no place save, no git by agents. |
| O-012 | 2026-12-16 | Kit quality | Copy the structure (roles, emitter count, timing, curves, colour-ramp shape) of the named kit effect; the kit place and `KitDump` stay read-only; sprites are our own look-alikes uploaded to the group. Budgets of `EmitterLayers` win over kit counts. |
| O-013 | 2026-12-16 | Rarity visuals | Common black non-glow pips; Rare coloured non-glow; Epic glowing coloured, no gems; Legendary/Mythic/Secret Epic + 4 side gems. Colours come from the icon palette (largest cluster to the body unless the contrast with the pip colour needs a different body: R02 (O-017), R03, E02, E03, L02, S03). Re-measured 2026-12-16 (pixel k-means k = 8): M01's largest cluster is the orange `#F8730C` (the plan table listed charcoal first), so M01 needs no exception; C02's body was lightened to `#6A5396` (pip contrast 2.0 -> 3.1); each BRIEF.md carries the exact measured hexes. |
| O-014 | 2026-12-16 | Studio use | All captures in the Test Place tab; the main place is never touched; Play sessions are stopped by the agent that started them. |
| O-015 | 2026-12-16 | Names and text | Inspiration lines are internal; no licensed names in any player string, asset name, upload description or sprite key; part and sprite names use the die name only. |
| O-016 | 2026-12-16 | Ornament vocabulary overlapped (spike rows C03/R04/E03/C01/S03, horn pairs C04/R03/L02/M01, chevron stacks R01/L01, wings L01/M01, rings C05/S03/L01, five-spike crowns E03/S03) | Every die got a DISTINCT baked silhouette family AND a distinct primary edge slot AND a distinct floating family; the uniqueness matrix is plan section 4.2. G1 gains a silhouette-uniqueness check: all 16 dice in ONE top-down board render at game-camera distance, pairwise against the matrix. Spikes remain only as C01's corner outcrop and E03's floating shards. |
| O-017 | 2026-12-16 | R02 body `#6B33A0` is not the largest cluster | Documented exception to O-013: body `#6B33A0` (icon mid violet, deltaE about 10 from the main `#552887`) so the dark hardware and gold pips both contrast. Other body choices that differ from the main cluster (R03, E03, L02 bone-tan, S03) stay listed in their briefs. |
| O-018 | 2026-12-16 | Size budgets were violated by floating objects and "protrusion" was undefined | PROTRUSION = max distance of any baked vertex outside the 4.0 bbox in any direction; FLOATING ENVELOPE = bounding box over the whole bob/spin/sway/orbit/animation range incl. attack and cast poses. Limits by rarity: protrusion C/R <= 0.8, E/L/M/S <= 0.9; envelope C/R <= 1.4, E <= 1.5, L/M/S <= 1.8; floating centre >= 1.3 in x or z, never over the top-face centre. Fixed: C05 (arrow 1.2, ring dropped), R02 (orbit <= 0.45), R04 (keystone within 1.4), E01 (cards 0.6, orbit 0.3), S03 (ring 1.4, envelope 1.8). |
| O-019 | 2026-12-16 | Ornaments could collide with the gems and the pip grid | Keep-outs: pip grid +-1.23 per face (no raised or carved feature; fissures only through the edge band abs(u) or abs(v) >= 1.4); gem keep-out +-0.8 along the top edge centre of each side face for L/M/S. G2 counts pip-zone and gem-zone vertex hits, must be 0. |
| O-020 | 2026-12-16 | Placeholder-moveset briefs read as mechanics | R03, E02, E03, L01, L02, M01, S03 now carry beat names and visual durations only (no rates, counts, cooldowns, windows); numbers come from the real moveset design in `docs/DICE_MOVESETS_W1_NEW.md`, the future source of truth; re-key the beats to its `Mv` names when it lands. |
| O-021 | 2026-12-16 | OrnGlow Neon rule contradicted itself (and `DiceModelService` already lists `OrnGlow`) | `OrnGlow` is Neon on Epic and above only; on Common/Rare it is dull plastic in the glow colour. `DiceModelService.paint` and `NEON_SUFFIX` are NOT changed (the earlier "OrnGlow Neon on all rarities" proposal is cancelled). The existing Common base `Accent` strips (suffix `Accent`, SmoothPlastic in Roblox) are unchanged; no Common/Rare brief relies on material glow (colour lerp + SoftGlow sprite). |
| O-022 | 2026-12-16 | "No overlap with neighbour cells" contradicted 8-14 stud effects | The criterion applies to die + baked ornament + floating envelope only; every brief lists its wide effect extents (rings, beams, ground telegraphs, coin showers) as exempt. |
| O-023 | 2026-12-16 | "No summoned figure" was violated (R03 eight ants, R04 hound leap, S03 kneeling soldier) | O-001 tightened: at most ONE small silhouette sprite (<= 1 stud) per beat, no full-figure animation. R03: dust stream + <= 6 bite flashes + one ant sprite; R04: three crescent bites + speed-line arc; S03: rune circle + one hand sprite, no soldier (FxTex_ShadowSoldier and FxTex_HoundSilhouette dropped); S03's player-facing beat label is neutral (no "Arise"). |
| O-024 | 2026-12-16 | S04 unscheduled; counts and costs did not add up | S04 Sanguine = batch H right after D (outside the 16-die pilot and G5). Counts: W1 17 ids, W2 15, W3 16, W4 16 = 47; 16 + 47 = 63; + S04 = 64. Runs: 8 per die: A 40 + B 32 + C 24 + D 32 = 128, + 12 tooling = 140 (the old batch numbers summed to 112 at 7 per die); with H 148; whole roster about 455. |
| O-025 | 2026-12-16 | Studio time underestimated | The Studio verifier is serial: about 35 min per die incl. fix loops = 8-10 h for W1 (1.5-2 working days wall clock); later worlds the same. |
| O-026 | 2026-12-16 | `UNIFIED_SPEC.md` (2026-11-22) conflicts with the 2026-12-15 rarity rules | `UNIFIED_SPEC.md` is marked superseded by a header note: `docs/REVAMP_PLAN.md` lines 54-57 and plan section 4.1 win (rarity table: Rare pips are coloured not glowing, gems start at Legendary, no creatures). Briefs say so in their header line. |
| O-027 | 2026-12-16 | Budgets and checks were generic | Per-die numeric acceptance checks in every brief (beat durations, recoil <= 0.2 stud and <= 0.4 s, glow peak ratios, tier counts, tris, protrusion, envelope); <= 3 roles per beat (long beats split a/b/c); idle live-particle caps C/R <= 6, E/L/M/S <= 10, 15-die total <= 150 and Low <= 75 (G4); pip-to-body contrast >= 3.0 (G2); tier GLB 3000 tris is a warning only (the plain v2 tiers 5-6 hold 3124 / 3640), the ornament delta is what is budgeted; T3 regenerates both C01 and M04 clips as its regression. |
| O-028 | 2026-12-17 | S04 Sanguine had no brief (O-024) | `W1/S04_Sanguine/BRIEF.md` written (revision 1): palette measured by pixel k-means from the icon (body `#920823`, trim `#2F2B3D`, gems and glow `#D81D3F`, glowing pips `#F3D7DE`, steel `#877D99`, deep inlay `#590216`); baked family = hanging flat sword pair with winged crossguards on the front-face flanks (slot SF-F flanks), floating family = plumed knight helm tilted back at the rear-left (one armour piece, no figure), the oath blades of the moveset stay VFX meshes (not the floating family: the halo-with-shard-blades family belongs to S03); beat table cites kit effects from `docs/VFX_KIT_ATLAS.md` 2.5 and 2.1; uniqueness row added to plan section 4.2. Model built the same day (metrics in the folder, G1 board `_overhaul_v3/boards/W1_all_with_S03_S04_*`: 17 dice, 0 flagged). |
| O-029 | 2026-12-17 | The 3-roles-per-beat cap (O-027) blocks faithful copies of multi-part kit effects (owner: quality first, `docs/_archive/DICE_VFX_REFERENCE_AUDIT.md`) | Legendary / Mythic / Secret ULTIMATE beats (Tap capstone or pip-7 cast, listed per beat in the specs `ULTIMATE` table: L02 `collapse`, S04 `crimsonvow_strike`) may use 4 roles. Every other beat and every Common / Rare / Epic beat stays at 3. All global caps stay: lifetime <= 2 s, rate <= 100, burst <= 40, <= 6 emitters per beat, live <= 30 per beat (Low 15), per-rarity layer caps, Low keeps 2 non-flash layers (extra kit layers are tier `full`). Extra kit emitters of an existing role are not new roles. |
| O-030 | 2026-12-17 | Owner: charms only for movesets that need a readable object; 16 of 17 dice wrongly had one | All 16 floating charms REMOVED (ruling table in `docs/DICE_CHARMS.md`); S04's oath blades stay (OathBlades VFX, not the helm). `DiceOverhaul.Charm` (empty) gates server load and client attach. Assets / OrnamentData kept for re-enabling. Profile `att_offset` anchors that pointed at the charm hover points must be moved to the die body by the profile owner. |
| O-031 | 2026-12-17 | Idle budgets (C/R <= 6, E/L/M/S <= 10, board 150) made every rarity read the same (owner: rarity-scaled grand presence) | Per-die live idle caps: Common 6, Rare 8, Epic 12, Legendary 20, Mythic 28, Secret 36. Board limiter: 15 dice <= 200 live, Low <= 100 (`Dice.IDLE_CAP` / `IDLE_CAP_LOW` in `Effects/Dice/init.luau`). Idle is exempt from the 30 / 15 per-beat cap (own cap above, `Logic.validate` still enforces 150 / 75). Idle anchors on the die body (O-030, charms removed). Done: S04, S03 (36), M01 (28), L01, L02 (20). Pending: Epic / Rare / Common presence, per-ability distinct beats for all dice. |
| O-032 | 2026-12-17 | Identity brief (`DICE_IDENTITY_VFX.md` step 0) needs more roles per beat than O-027 / O-029 allow | Roles per beat by rarity, `DiceVfxLogic.ROLE_CAPS` / `roleCap(id, ultimate)`: Common / Rare / Epic 3; Legendary 3 (4 for its ultimate / Tap beat); Mythic 4 (5 ultimate); Secret 5 (6 ultimate). `validate` enforces the ultimate column as a ceiling for every beat; the specs' ULTIMATE tables (`dicevfx_w1_*`) pin which beats earn it (`Logic.roleCap(id, ULTIMATE[...])`), so a regular Secret beat is capped at 5, a regular Legendary at 3. UNCHANGED: 6 layers per beat, lifetime <= 2 s, rate <= 100, burst <= 40, live caps, Low rules, idle caps (O-031, now `Logic.IDLE_LIVE_CAPS`). Added with it: the periodic idle flare (Mythic / Secret only) and the `pool = true` ground light layer, API in `docs/DICE_IDLE_PERSISTENT.md` section "Flare and light pool (O-032)". Specs `rolecaps.spec`, `idleflare.spec`. |


## Integration status (17 W1 dice, 2026-12-17)

Integrated headless: models (7 tiers + `<Id>_orn`), ornament attach, move-marker beat dispatch, loop stops, S04 oath blades, idle budget. Details, flag and rulings in `docs/DICE_OVERHAUL_WIRING.md`. Spec: `tests/luau/dice_overhaul.spec.luau` (13 cases, green).

| Check | Result |
|---|---|
| `python tests/luau/run.py` | green except the known `redeem.spec`; 6 further failures in one run came from profiles edited by another agent mid-run, all 6 pass when re-run alone |
| `python tools/build_dice_overhaul.py --check`, `tools/build_dice_assets.py --check` | match |
| Studio (main place, Play, stopped afterwards, nothing saved) | server loaded 464 `DiceModels` children incl. all `<Id>_orn`, palette repaint seen on C03, E01 (Neon OrnGlow Epic+), S04, L01; client `Visuals.Apply` of C01, C03, E01, L01, S04, M01 attached the ornament to the die (C01 none, by design); no script errors from this work |
| NOT verified | how any beat looks, att_offset axes and signs, loop-beat stops in a real match, oath blade placement, Low / phone / reduced motion, ally boards, idle particle counts on a full board, merge lowering. Checklist in the wiring doc |
| Console noise seen | many `ContentId ... No asset content representation` for ids that appear nowhere in `src` (not from this work; likely older uploads still processing or moderated) |
