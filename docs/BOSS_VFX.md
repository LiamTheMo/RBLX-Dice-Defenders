# Boss VFX: the 9 s drop cutscene, the boss auras and the ability presentation

Look only: nothing here decides a drop, a damage number or a reward. The job record (studies, captures, reviews) lives in
`Assets/Models/Dice/reference/v1.00 Release/cutscene/` (`_job/` is the work folder).

## 1. Drop cutscene (M03 Cursed King, M04 Court Jester, M05 Goblin King)

Plays when a boss wave's drop is one of the three boss Mythics (`Shared/DropCutscene.IDS`). Total 9.0 s (it used to be 5.0 s).

### Timeline (single source: `src/shared/DropCutscene.luau` EVENTS, ms on the cutscene clock; copy in `_job/timeline.json`)
black 0-0.6 | gather 0.6-2.0 | boss_fade_in 2.0-2.35 | boss_hold to 3.5 | die_rise_turn120 3.5-4.8 (+0.8 stud, 120 deg turn) |
thin_near_silence 4.8-5.3 | reveal 5.3 | m04_second_burst 5.55 (M04 only) | boss_dissolve 5.9-6.4 | hold_die_turn20 6.4-8.2 |
stop_emitting 8.2 | fade_out 8.2-8.6 | restore 8.6-9.0.
Derived: `FADE_IN 0.15`, `SHOW_START 0.6`, `SHOW 8.0` (t 0.6-8.6), `FADE_OUT 0.4`, `TOTAL 9.0`. Emitter events use SHOW seconds
(clock minus 0.6). Rule: nothing may emit after `SHOW - END_BLACK + 0.2 = 7.8`; layer lifetimes are at most 2 s.
The server's Solo pause (`Match.Pause`) takes its length from `TOTAL`, so Solo pauses 9 s per cutscene; Co-op and Duel never pause.

### Code map (`src/client/Controllers/Play/DropCutscene/`)
- `DropCutscene.luau`: the director. Builds a clones-only stage 4000 studs above the arena while the screen is black, cuts to it at
  0.6, plays the SHOW, restores the world (lighting, GUIs, controls) at 8.6. API: `Start`, `Abort`, `IsActive`, `Play(id, opts)`,
  `Scrub`, `State` (the last three are lab hooks). `BUILD_WAIT` 1.5 s: a die model that never arrives plays as VFX only.
- `DropCutsceneLogic.luau`: pure curves (black, die height/yaw/pulse, ghost levels, flash, camera, key light, event schedule
  `Due`, `LastParticleTime`). Unit tested.
- `DropCutsceneData.luau`: `Data.Cutscenes` (requires the three Boss modules), `Data.Tune` (per-boss director levers),
  `Data.Stage` (geometry, camera defaults, ghost alphas), `Data.UNIT 3.2`, `Data.ANCHORS`, `CUT_LIFT`, `END_BLACK`,
  `REDUCED_HOLD 2.0`, `BUILD_WAIT`.
- `DropCutsceneAudio.luau` + `DropCutsceneAudioIds.luau`: the cutscene sound is wired. The Ids file is generated (header: `_job/gen_audio_ids.py` from `audio_v2/manifest.json`, do not edit) with per-boss cue lists (`id`, `name`, `asset`, `start`, `dur`, `volume`, `bus` `CutsceneSfx`/`CutsceneScore`, `loop`, `reduced`); 91 cues carry an asset id, none is nil, 6 are flagged `reduced`. The director calls `Audio.Start(id, reduced)` (returns a handle kept as `r.audio`) and drives it each frame and at the end (the file header lists `Update(clock)` and `Stop()`; their exact placement was not checked); it plays through the per-player `UiAudio` device and ducks the roll music (`RollMusicDuck`).
- `BossM03/M04/M05.luau`: content only. Palette, `events` / `reducedEvents` (EmitterLayers specs: <= 6 layers and <= 150 live per
  event, no white colour stop, rate layers steady, burst at window start), `camera` keys, `ghostKeys`, `dieSil`, `bossPose`,
  light/rim options. `anchor` is `home`, `floor`, `apex` or `boss`.

### Data.Tune keys (override Data.Stage per boss; all optional)
`ghostSeen`, `ghostHold`, `ghostReveal`, `ghostGrow`, `ghostUp` (boss ghost level in suspense / hold / reveal, growth, lift),
`frameLift`, `keyMul`, `rimMul`, `dieMul` (die size), `silDrop` (silhouette lowered), `flashMul`, `haloMul`, `tintMul`,
`ambMul`, `lightMul`, `bodyDim`, `handScale`, `bossVal`, `bossSat` (boss material value / saturation grade).
Current intent: M03 big, fairly solid King; M04 no boss ghost; M05 visible boss in suspense, 28% in hold.

### Look pieces
- Silhouette (suspense 3.5-5.3): the die model is flattened to black and rim-lit (Highlight + rim lights) with glowing pips;
  `dieSil` sets its span and size, `Logic.SilProgress` grows it. Hidden before 3.5.
- Boss ghost: a clone of the EnemyModels boss, faded in 2.0-2.35, dimmed in suspense, near 0.1 at the reveal, a faint level in the
  hold, gone by 6.4 (`GhostLevel`, `ghostKeys`). Model files are never touched.
- Claws pose: the arms of the CLONE are posed by script (`reachArms`, Motor6D/CFrame) forward toward the camera, hands scaled
  by `handScale`; the scepter / wand is hidden on the clone.
- Flash: reveal 5.3 = flash + halo bloom + hero pose (`heroYaw` / `heroPitch`), scaled by `flashMul` / `haloMul`.
- Hold: the die sways 10 degrees, orbit swirl, sparse drift; fade_out starts 8.2 over `END_BLACK` 0.4.
- Smoke: soft dark non-additive clouds around the frame edges (`addSmoke`).
- Tiers: Reduced motion = still stage for `REDUCED_HOLD` (2.0 s) with one halo and a few sparks; Low halves counts and drops
  `low = skip` layers.

### Special-drop roll (spawn time)
`Match.spawn` rolls the boss die drop per seat at spawn (`Quests.BossDieDrop`: flat 0.1% up to wave 51, rising after), stores it in
`state.bossDropByWave[wave][seat]`, and `rollLoot` pays that stored result to that seat's player only. `Quests.BossDieDrop(wave, variant)` uses `Balance.BossDieDrop` (`StartPct` 0.1, rising `PerWavePct` 0.01 per wave after `From` 51, capped at `MaxPct` 1) and `Balance.BossDice` (CursedKing M03, CourtJester M04, GoblinKing M05). World 2 and stage runs never roll a boss die (`Match.luau:536`). The seat's spawn record
carries `Special = true` when its drop will come, so that boss spawns with its special aura. A boss that breaches clears its seat's
drop. Duel never rolls.

### Lab capture method
`tools/vfx_lab.luau` (Studio only) and `_job/lab_README.md`: start Play, run the REAL cutscene from t=0 at slow-mo (0.25),
pause the emitters at the wanted clock and use Studio `screen_capture`. Frozen-frame jumps are invalid (emitters keep real time).
Use the Test Place, Studio window in front.

## 2. Boss auras (special Cursed King, Court Jester, Goblin King)

- Only the SPECIAL boss (the one that drops the die) has an aura, so only the three World 1 bosses ever get one (`BossAuraData` has exactly GoblinKing, CursedKing, CourtJester; World 2 bosses drop no dice); `EnemyView` attaches only when `e.special`, after the pop-in. Normal bosses get none.
- Data: `src/client/Controllers/Effects/BossAura/BossAuraData.luau`, key = `Bosses.List` id. Per boss: `layers` (feet haze rings, smoke streams, coins, sparkles/motes,
  velocity-aligned streaks; `role`, `tex`, `rate`, `lifetime`, `size`, `colors` {c0,c1,c2}, `speed`, `transparency`, optional `feet`, `lock`, `near`, `host`), and
  ribbon settings (5 ribbons; each = a thin bright CORE Trail + a wider GLOW Trail). CK/CJ ribbons use `crescent` paths, GK the plain arc path.
- Runtime: `BossAura.luau` (`Attach(e, variant)`, `Step`, `Release`, `ClearAll`, `Stats`), hooked from `EnemyView`. Ribbon heads are driven every frame in `Step`
  (`Logic.RibbonPose` arcs / `Logic.CrescentPose` tilted crescents, `Logic.CoversBody` hides a head in front of the body, `Logic.CloseShrink` caps sprite size near the camera). Ramp 0 / 0.5 / 1.5 s.
- Ribbon lesson (r29): a Trail's Attachment1 offset sets its height. An 8-stud offset made 8-stud curtains that read as beams; keep core+glow offsets about 1 stud and the head turning >= 90 degrees per Lifetime (spec r29).
- Budgets (`BossAuraLogic`, enforced by `bossaura.spec`): <= 150 live in Full, <= 75 in Low, <= 8 emitters per boss, 10 Trails Full (5 ribbons x 2) / 6 Low (3 ribbons).
  Special bosses are rare, so the raised budget is deliberate (measured 16.8 ms frame, about 59.5 fps with a special on screen).
- Cull: emitters disabled beyond 80 studs (8 stud hysteresis); `Step` must run after the camera is positioned.
- Death: `Release` clears and destroys everything by about 0.8-1.0 s (aura residue is nil by +2.3 s).
- Tiers: Low (phone or `effectsQuality = Low`) halves rate and uses 3 ribbons; Reduced (`reducedMotion`) halves rate and speed. `SettingsLogic.get("reducedMotion")` is read here and in other controllers. It is not a stored setting: it is true when Effects Quality is Low (`SettingsLogic.get`), so the Reduced tier and the cutscene's reduced tier are reached by choosing Low.
- Look status at hand-off (independent reviewers, still frames only): Goblin King passes 3.5 on every still score; Court Jester and Cursed King are at about 3.0-3.5 (CK weakest: ribbons read banded, haze brownish on the tan floor). Motion was never verified (no strips: the lab renders blank in Studio).

### Boss ability presentation (not part of the cutscene or auras)

**2026-12-15: abilities are now data** (`Shared/BossAbilityLib` + `Shared/BossKits`, see `BOSS_ABILITIES_V2.md` and `BOSS_ABILITY_AUTHORING.md`). A boss casts several abilities by phase; the table below lists each variant's signature (phase 1) ability. The client picks the hook set by the ability's `Fx` (legacy hand-made sets, else `BossFx.Generic`), and breakable objects draw through `Effects/BossObjectFx`.
Server rules are in `Rules/BossAbilities` with tuning in `Bosses.Ability`; the client plays them with `BossAbilityPlayer.luau` (baked clips in `BossAbilityData/<Variant>.luau`, blended over `BossWalk` data in `BossWalkData/`) and `Effects/BossFx.luau` (+ `BossFxData`, `PortalFx`, `LockFx`). Bosses and abilities in code:

| World | Boss (Bosses id) | Ability id | Interval |
|---|---|---|---|
| 1 | Goblin King (GoblinKing) | PortalSummon | 14 s |
| 1 | Cursed King (CursedKing) | HammerLock | 16 s |
| 1 | Court Jester (CourtJester) | DiceShuffle | 12 s |
| 2 | Avalanche King (AvalancheKing) | GlacialArmor | 16 s |
| 2 | Blizzard Shaman (BlizzardShaman) | WhiteoutPillars | 16 s |
| 2 | Ice Dragon (IceDragon) | WhiteoutDive | 16 s |

All have `First = 3`, `CastAt` 1 s, `ClipSeconds` 1.8. World 2 effects live in `Effects/GlacialArmor`, `WhiteoutPillars`, `WhiteoutDive`, `Frost*` and `PillarSockets`. `BossWalkData` also has FrostBandit, GlacierGuard and SnowSlime. The generator scripts named in those data headers (`tools/gen_boss_ability.py`, `_tools/gen_boss_ability.py`) are not in the repo's `tools/` folder. Cutscene and aura content exist only for the three World 1 bosses.

## 3. Texture keys (`src/client/Controllers/Effects/FxTextures.luau`)
Reused shared keys: `FxTex_SoftGlow`, `FxTex_Smoke2`, `FxTex_Mist`, `FxTex_Spiral`, `FxTex_Sparkle4`, plus rays and dots.
New group-owned uploads, moderation log signed 2026-12-08 (`_job/moderation/log.md`):
- `FxTex_CrystalShard` 78387537948297 (faceted spear, M03 shards)
- `FxTex_SwirlArrow` 79396859716349 (curved arrow with a head, gather and orbit arrows)
- `FxTex_M04_SuitDiamond` 114410242408223 and `FxTex_M04_SuitSpade` 95479305461469 (M04 card-suit confetti)

Rule: never emit SwirlArrow as evenly rotated copies around one centre (pinwheel); use converging streams with unequal angles.
Generator: `_job/gen_fx_textures.py`.

## 4. Budgets
Cutscene: <= 6 layers and <= 150 live per event, <= 8 emitters alive together, about 60-100 live particles at the peak, nothing past
SHOW 7.8, no white colour stop, 3-colour ramps ending invisible, a dark non-additive base under bright glows. Aura: see section 2.

## 5. How to extend
- New cutscene boss: add its id to `Shared/DropCutscene.IDS`, a `BossXNN.luau` (copy the BossM03 shape), a `Data.Cutscenes` entry and a
  `Data.Tune` entry; run `dropcutscene.spec`.
- Retime: edit EVENTS in `Shared/DropCutscene.luau` only (the Solo pause follows) and keep `_job/timeline.json` in step.
- New aura or look: edit `BossAuraData`, run `bossaura.spec`, then check budget and cull in Studio.
- New texture: generate, pass the two-reviewer moderation gate, upload to group 33284082 via Open Cloud, add a `FxTex_` key.
- Audio: briefs, cue sheets (`M0x_cue_sheet.csv`), `audio_cues.json`, `audio_v2/` and `_job/verify_audio_pack.py` are in the cutscene folder;
  the cues are generated into `DropCutsceneAudioIds.luau` and played by `DropCutsceneAudio` (see the code map). `tools/make_cutscene_sfx.py` is in the repo.
