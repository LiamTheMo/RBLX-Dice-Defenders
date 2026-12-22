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

## 2. Boss auras and encounters

The server schedules the 50 assigned abilities in `Shared/BossKits` and `Shared/BossAbilityLib`. The client routes lifecycle events by look ID and attacks by ability ID through `Effects/Boss/BossFxRegistry`. The boss variant ID can refer to different looks in different worlds.

| World | Boss | Model in play | Signature and effect |
|---|---|---|---|
| 1 | King Ant | KingAnt | Wing Gale, wing vortices and silk from the claws |
| 1 | Mage Orc | MageOrc | Gravity Hymn, violet runes |
| 1 | Crimson Knight | CrimsonKnight | Blade Rush, red blade arcs |
| 2 | Scythe Demon | CrescentLord | Twin Reap, red sickles and green venom |
| 2 | Fist Demon | DrumbeatFiend | Meridian Compass, cyan and pink pressure rings |
| 2 | Rainbow Demon | MountainSerpent | Frost Fans, lotus petals and ice shards |
| 3 | Highway Hag | HighwayHag | Dash wake, hair snare, ember toll lantern, tunnel howl (HighwayHagFx) |
| 3 | Mothership Core | CursedKing fallback | Abduction Beam, turquoise orbiting scanner pods |
| 3 | Spiral Idol | CourtJester fallback | Eye Bloom, pink spiral and floating eye |
| 4 | Flower Curse | FlowerCurse | Cursed Mend, violet flowers and pink stitching |
| 4 | Four-Hand Sovereign | BlizzardShaman fallback | Magma Vent, molten fists and fissures |
| 4 | Hollow Cocoon Colossus | IceDragon fallback | Root Bind, green tendrils and leaf tips |

Five slots use older rigs because their dedicated models are absent from `EnemyAssets`. `BossOrnaments` attaches pooled meshes only while those fallback rigs are in use. When installing replacement rigs, register their walks and joint names, update `BossStageClips`, and verify the attack poses against the imported skeletons.

The [effects concept sheet](concepts/BossEffectsW2-W4.png) shows Worlds 2, 3 and 4 by row. Individual World 2 ability art in [the World 2 brief](WORLD2_BOSS_REWORK.md) sets the original ability colours. The Fist Demon retains its cyan and pink compass.

`BossClipDirector` plays the entrance, phase changes, stagger and defeat. `BossAbilityPlayer` starts attacks with the remaining lead in real seconds. For the later worlds, `BossStageClips` sets key times from the ability data, placing the third pose at impact. `WorldBossFx` cancels its windup effects when a channel breaks, the boss leaves or the cast resolves. A breakable object can persist beyond its boss when the server allows it.

### Boss roster visual and audio review

The [Rift Dungeon and Infinite Rooms review](BOSS_VFX_W1_W2_AUDIT.md) covers the 29 first- and second-world abilities. The [Spiral Town and Cursed City review](W3_W4_BOSS_VISUAL_AUDIT.md) covers 21 abilities and six new concept sheets. Both use the active reference place's layered beams, mesh effects and timed bursts as a guide.

- **Completed / Passed.** In the active Studio session, all 50 assigned ability animation clips had a bound rig and a timed cast marker. All 12 lifecycle presentations and 58 cases comprising 270 authentic server records, including eight interrupted casts, completed without recorded errors. Representative releases were visually inspected on a populated board. The 198 boss sound checks, 304 focused tests and targeted source lint passed. A normal solo Stage 1 playthrough cleared all ten waves and 162 enemies without client errors.
- **Requires Manual Validation.** Final aesthetic comparison across all device qualities and camera views remains subjective. The current review used the Studio client and the authored concept sheets.
- **Incomplete / Needs Work.** Five World 3 and 4 bosses use the existing fallback rigs pending their dedicated models. Recheck limb positions and visual fit on those five when their model assets arrive.

Run `tests/luau/bossstage.spec.luau` through the project test harness to check the routes, texture keys, clip timing and joint fallback. Verify motion and contrast at both room speeds in Studio.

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
- New texture: generate, pass the two-reviewer moderation gate, upload to group 33284082 via Open Cloud, add a `FxTex_` key.
- Audio: briefs, cue sheets (`M0x_cue_sheet.csv`), `audio_cues.json`, `audio_v2/` and `_job/verify_audio_pack.py` are in the cutscene folder;
  the cues are generated into `DropCutsceneAudioIds.luau` and played by `DropCutsceneAudio` (see the code map). `tools/make_cutscene_sfx.py` is in the repo.
