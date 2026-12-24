# World 1 boss SFX timing sheet

> The bosses were re-animated on 2026-12-23. Warning, cast and hit times still hold (they come from the ability data); body beats in between (steps, swings, landings) are from the old clips.

For the sound designer adding effects to the three World 1 bosses: **King Ant**, **Mage Orc**, **Crimson Knight**.
Numbers come from the code as of **2026-12-16** (branch v0.06, working tree). Anything the code does not settle is marked **unverified**.
Machine-readable copy, one row per cue: `Assets/Models/Enemies/_v2/References/W1_RiftDungeon/sfx_timing.csv` (columns `boss,ability_or_moment,variant,cue,offset_s,duration_s,source`).

## How to use with the stage

The Test Place has a button panel (`tools/studio/boss_sfx_loop.luau`) that plays **one ability per press**. The press time is **t = 0**. Beats print as `[SFXLOOP] +<s since press> ... WINDUP/CAST/IMPACT/OBJ_SPAWN/OBJ_HIT/OBJ_BREAK/OBJ_EXPIRE/STRIKE/END`.

- **Cadence**: windup at **+0.5 s** (**+1.2 s** for Updraft and Devour, which first place 3 minions); cast + impact at **+pre + CastAt**; object hits from **cast + 1.2 s** then every **0.5 s** (Hellfire Meteor: from **cast + 0.4 s** every **0.3 s**); break **0.5 s** after the last hit; expire at **cast + Object.Seconds**.
- **Two clocks**: the timing tables below use t = 0 at the WINDUP start. The layered tables (end of this file) give `press_ms` (from the button press = pre + t + layer offset) and `rel_ms` (offset from the beat). For Entrance / Phase / Stagger / Hold / Death moments the trigger is t = 0 and `press_ms` is trigger-relative (no press delay). The CSV `offset_s` stays on the windup-start clock.
- The layered plan (per boss, per ability, per beat, five layers) and the global mix rules are at the end of this file; the layered rows are also in the CSV (cue text starts with `L1`..`L5`).
- Tip: author each layer as its own file, mute all but one, and loop the press while watching the `[SFXLOOP]` lines.

## Conventions

- **All times are seconds from the ability's WINDUP start (t = 0)** unless a section says otherwise (non-ability moments use their own trigger as t = 0).
- **Cast / impact = `CastAt`** (the server cast record, `BossAbilityLib`). The `Cast` and `Impact` VFX hooks fire together on that record (`BossAbilityPlayer.luau:171-173`), so any "impact" label in the VFX data that says 1.1 s still fires at the cast (flagged where it matters).
- **Clip**: starts on the windup record. Every World 1 clip's `impact` event equals the library `CastAt` and every clip `Duration` equals `ClipSeconds`, so the **speed fit is 1.0x everywhere** (`BossClips.OnPhase`, `BossClips.luau:198-214`). After a clip ends it blends back to the walk over 0.25 s. No clip event carries a `feel=` field, so **all camera Feel comes from the Fx modules**, none from clip events.
- **Object** (harness): spawns at the cast; hit records at cast+1.2 s then every 0.5 s (`Hits-1` records); a break record 0.5 s after the last hit (= cast + 1.2 + 0.5 x (Hits-1)); the `expire` variant expires at cast + `Object.Seconds`. Rows are tagged `var = break` or `expire`; rows with `var = all` apply to both.
- **Feel units**: HitStop is in 60 fps frames (seconds = frames/60, capped 0.3 s). Shake is trauma 0-1, decaying 1.2/s by default (the audible/visible tail is roughly trauma/decay, shorter in practice because offset scales with trauma squared). Punch/Flash/Vignette are in ms. Slow-mo scales the shared effect clock, **which also drives the boss clips**, so a slow-mo moment makes later clip events land later in real time (estimated where it matters). Presets are scaled by the boss size (King Ant size/52, Mage Orc height/34, Crimson Knight explicit x0.9/1.0/1.1), and every Feel call is skipped or reduced when the player's Screen Shake / Reduced Motion settings say so (`FeelLogic.Gate`).
- Preset values (SlamLight, SlamHeavy, PhaseChange, ParryFreeze, RushImpact, MeteorImpact, BossDeath, Roar) are tabulated at the end (`FeelLogic.luau:260-316`).
- `[SFX]` rows are suggestions; every other tag (`[clip] [feel] [vfx] [state] [object] [hold] [trigger] [note]`) is read from code.
- The Generic placeholder VFX (`BossFx.luau` Generic set) is **not** used by any World 1 boss ability; `BossFxRegistry` routes all 16 abilities to the three boss modules.

## Source legend (paths under `src/client/Controllers/` unless noted)

`LIB` = `src/shared/BossAbilityLib.luau` | `KITS` = `src/shared/BossKits.luau` | `BP` = `src/server/Rules/BossPrims.luau` | `KAC/MOC/CKC` = `BossClipData/{KingAnt,MageOrc,CrimsonKnight}.luau` | `DIR` = `BossClipDirector.luau` | `CLG` = `BossClipLogic.luau` | `BCL` = `BossClips.luau` | `PLY` = `BossAbilityPlayer.luau` | `KAFX/MOFX/CKFX` = `Effects/Boss/{KingAnt,MageOrc,CrimsonKnight}Fx.luau` | `KAD/MOD/CKD` = same names with `FxData.luau` | `FL` = `Effects/FeelLogic.luau` | `FM` = `Effects/Feel.luau` | `EV` = `EnemyView.luau` | `BC` = `docs/BOSS_CLIPS.md`. Lines are `file:line` or `file:from-to`.


## King Ant (look W1B1 / variant GoblinKing, kit HiveSovereign)

**Cycle** (`BossKits.luau:52-56`, kit `HiveSovereign`): first cast 3 s into the fight, then every 12 s (10 s in phase 3). Phase 1 (0-34% HP lost): WingGale, BroodSac. Phase 2 (34%+): Chrysalis, Updraft, BroodSac. Phase 3 (67%+, interval 10 s): HiveFrenzy, BroodSac, Devour, Updraft, Chrysalis. Each phase cycles its list in order ("cast n in that phase", `KITS:168-180`). Whether "first cast" means the windup start or the cast moment is unverified. No kit overrides are set for World 1.

| Ability | CastAt | ClipSeconds | Clip (Duration) | Object / state |
|---|---|---|---|---|
| WingGale | 1.0 | 1.8 | KingAnt_WingGale (1.8) | Swap 2 pairs + Silence 2 dice 4 s |
| BroodSac | 1.2 | 2.0 | KingAnt_BroodSac (2.0) | EggSac: 4 hits, 9 s, hatches 2 Runners on expiry |
| Chrysalis | 1.5 | 2.3 | KingAnt_Chrysalis (2.3) | Chrysalis: 6 hits, 10 s, regen 2%/s |
| Updraft | 1.0 | 1.8 | KingAnt_Updraft (1.8) | lane enemies airborne 2 s, then x1.5 speed 3 s |
| Devour | 1.0 | 1.8 | KingAnt_Devour (1.8) | eats up to 6 ants, +shield |
| HiveFrenzy | 1.0 | 1.8 | KingAnt_HiveFrenzy (1.8) | dive 15% route + haste x1.4 6 s |


### WingGale

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.8 | all | [clip] KingAnt_WingGale starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 1.8 s = ClipSeconds 1.8 s) | KAC:468; BCL:198-214 |
| 1 | - | all | [clip] event 'impact' | KAC:474 |
| 1.8 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | KAC:471; PLY:29-30 |
| 0 | 1 | all | [SFX] windup charge swell (rises into the cast) | LIB:278 (CastAt) |
| 1 | - | all | [SFX] cast / impact hit | LIB:278; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 0.083 | all | [feel] telegraph Shake 0.1 (tail ~0.08 s) | KAFX:543; KAD:105 |
| 0 | 1 | all | [vfx] 3 pale-blue crescents converge on the lane + inhale particles; cell outlines fade in over the last 0.5 s | KAFX:538-575; KAD:101-111 |
| 1 | 0.17 | all | [feel] Shake 0.2 #1 (wings snap down) | KAD:116; KAFX:580 |
| 1.12 | 0.17 | all | [feel] Shake 0.2 #2 | KAD:116 (delay 0.12); KAFX:92-93 |
| 1.24 | 0.17 | all | [feel] Shake 0.2 #3 | KAD:116 (delay 0.24) |
| 1 | 0.9 | all | [vfx] Dust ring (radius 18, 900 ms) + gale ring layers at the feet | KAFX:581-583 |
| 1 | 1.1 | all | [vfx] 4 crescent gust rings leave the boss down the lane, 0.1 s apart, each 0.8 s of travel | KAFX:587-614 |
| 1 | 0.2 | all | [feel] Vignette 'Gale' alpha 0.08 (in 40 / hold 80 / out 80 ms). Fired by the Impact hook = on the cast record; KAD:118 labels the beat At=1.1 (0.1 s gap unverified) | KAD:121; KAFX:625 |
| 1 | 0.8 | all | [vfx] swap pairs trade places along arcs with ghost trails (0.8 s run, ghosts 0.26 s flight) | KAFX:647-703 |
| 1 | 4 | all | [state] Swap 2 pairs (instant) + Silence 2 dice for 4 s (countdown ring, 1 Hz pulse) | LIB:281; KAFX:704-746 |
| 5 | - | all | [vfx] silence lifts: 6 shards + pop (SilenceShatter) | KAFX:747-749 (end of the 4 s ring) |
| 1 | 0.24 | all | [SFX] 3 wing-beat gust whooshes matching the three shakes | KAD:116 |
| 1 | 0.8 | all | [SFX] dice swap whoosh per pair | KAFX:647 |
| 1 | - | all | [SFX] silence lock stinger per die; release shatter 4 s later | KAFX:707, 748 |

### BroodSac

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 2 | all | [clip] KingAnt_BroodSac starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 2 s = ClipSeconds 2 s) | KAC:6; BCL:198-214 |
| 1.2 | - | all | [clip] event 'impact' | KAC:12 |
| 2 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | KAC:9; PLY:29-30 |
| 0 | 1.2 | all | [SFX] windup charge swell (rises into the cast) | LIB:283 (CastAt) |
| 1.2 | - | all | [SFX] cast / impact hit | LIB:283; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1.2 | all | [vfx] sand-yellow ball gathers in the mouth; target circle on the route 4.5 studs ahead of the boss | KAFX:757-801; KAD:132-138 |
| 1.2 | 0.12 | all | [vfx] goo glob arcs mouth -> marker (arc finishes ~1.32) | KAFX:810-832; KAD:139 |
| 1.4 | - | all | [vfx] goo lands: GooLand + splat, fired at the end of the 0.2 s run | KAFX:810, 833-835 |
| 1.4 | 0.033 | all | [feel] Shake 0.25 + HitStop 2 frames (0.033 s) + Crack 8 (400 ms) + Debris 5 (with the landing) | KAD:143; KAFX:836; FM:343-349 (hit stop = frames/60) |
| 1.2 | - | all | [state] Summon 1 Runner (HpMul 2.4) at the cast; spawn offset after the cast unverified | LIB:288 |
| 1.2 | 0.2 | all | [object] EggSac pops 0.8 -> 1.1 -> 1.0 over 0.2 s; wobble speeds up 1.2 -> 6 Hz toward the hatch | KAD:957-958, 1015; KAFX:1704-1709 |
| 1.2 | 9 | all | [object] spawns at the cast record | LIB:283 (Object.Mode Persist, Seconds 9) |
| 2.4 | - | break | [object] hit record 1/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 2.9 | - | break | [object] hit record 2/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.4 | - | break | [object] hit record 3/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.9 | - | break | [object] BREAK record (Hits 4; 0.5 s after the last hit record) | LIB:283; harness convention |
| 10.2 | - | expire | [object] EXPIRE record (cast + Seconds 9) | LIB:283 |
| 2.4 | 0.14 | break | [feel] per hit: Shake 0.05 (flash 0.05 s, shudder 0.14 s) | KAD:964; KAFX:1869-1876 |
| 3.9 | 0.9 | break | [feel] BREAK: HitStop 5 frames (0.083 s) + Shake 0.3; SacBreak layers, 4 goo blobs (0.55 s), 7 chips (0.9 s) | KAD:965; KAFX:1656-1682 |
| 3.9 | - | break | [state] OnBreak: boss -3% HP, +15 SP; Stagger clip plays | LIB:295; DIR:90-96 |
| 10.2 | 0.9 | expire | [feel] HATCH (unbroken egg): SacHatch layers + Shake 0.3 + Debris 6 + chips; server summons 2 Runners (HpMul 2.6, gap 0.3) | KAD:966; KAFX:1683-1687; LIB:296 |
| 1.2 | 0.35 | all | [SFX] goo spit, splat, egg settle thud | KAFX:810-835 |
| 1.4 | 7.8 | all | [SFX] egg wobble loop, accelerating, until break or hatch | KAD:958, 1015 |
| 2.4 | - | all | [SFX] egg hit / egg shatter / egg hatch burst (see object rows) | object rows |

### Chrysalis

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 2.3 | all | [clip] KingAnt_Chrysalis starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 2.3 s = ClipSeconds 2.3 s) | KAC:48; BCL:198-214 |
| 1.5 | - | all | [clip] event 'impact' | KAC:54 |
| 2.3 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | KAC:51; PLY:29-30 |
| 0 | 1.5 | all | [SFX] windup charge swell (rises into the cast) | LIB:299 (CastAt) |
| 1.5 | - | all | [SFX] cast / impact hit | LIB:299; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1.5 | all | [vfx] purple marker circle on the route + silk spiral winding in (boss crouches then rises from 0.3) | KAFX:844-863; KAD:154-163 |
| 1.5 | 0.35 | all | [vfx] silk lines whip from both claws to the marker | KAFX:865-897; KAD:164 |
| 1.85 | 0.45 | all | [vfx] cocoon snaps closed: purple crystal crown (0.45 s) + CocoonClose layers (end of the 0.35 s run) | KAFX:898-908 |
| 1.85 | 0.4 | all | [feel] Place: Shake 0.3 + HitStop 4 frames (0.067 s) + Vignette green 0.15 (60/120/220 ms) | KAD:986; KAFX:909-910 |
| 1.5 | 0.25 | all | [object] Chrysalis pops 0 -> 1.05 -> 1.0 over 0.25 s from the spawn record (earlier than the closing effects) | KAD:979; KAFX:1800-1858 |
| 1.5 | 10 | all | [state] Regen 2% max HP per second for 10 s while the cocoon stands | LIB:304 |
| 2 | - | all | [vfx] regen aura + HealTick motes once per second, first tick 0.5 s after the snapshot reports the regen (start time = snapshot latency, unverified) | KAFX:1927-1929, 1133-1137 |
| 1.5 | 10 | all | [vfx] 1 Hz green pulse on the cocoon | KAD:980 |
| 1.5 | 10 | all | [object] spawns at the cast record | LIB:299 (Object.Mode Persist, Seconds 10) |
| 2.7 | - | break | [object] hit record 1/5 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.2 | - | break | [object] hit record 2/5 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.7 | - | break | [object] hit record 3/5 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 4.2 | - | break | [object] hit record 4/5 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 4.7 | - | break | [object] hit record 5/5 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 5.2 | - | break | [object] BREAK record (Hits 6; 0.5 s after the last hit record) | LIB:299; harness convention |
| 11.5 | - | expire | [object] EXPIRE record (cast + Seconds 10) | LIB:299 |
| 2.7 | 0.14 | break | [feel] per hit: Shake 0.05 + star/spike flash 0.14 s | KAD:984; KAFX:1874-1886 |
| 5.2 | 0.9 | break | [feel] BREAK: HitStop 5 (0.083 s) + Shake 0.4; CocoonBreak layers + 8 spike shards (0.9 s) | KAD:985; KAFX:1656-1682 |
| 5.2 | - | break | [state] OnBreak: boss -3% HP, +15 SP; regen stops; Stagger clip | LIB:312; DIR:90-96 |
| 11.5 | - | expire | [vfx] unbroken cocoon crumbles quietly (CocoonBreak at 0.7 scale, no Feel) | KAFX:1688-1690 |
| 1.5 | 0.7 | all | [SFX] silk whip, cocoon wrap, cocoon-close thud | KAFX:870-910 |
| 1.5 | 10 | all | [SFX] 1 Hz heartbeat pulse loop + heal chime each second | KAD:980; KAFX:1134 |
| 2.7 | - | all | [SFX] cocoon crack per hit / burst on break / soft crumble on expire (see object rows) | object rows |

### Updraft

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.8 | all | [clip] KingAnt_Updraft starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 1.8 s = ClipSeconds 1.8 s) | KAC:426; BCL:198-214 |
| 1 | - | all | [clip] event 'impact' | KAC:432 |
| 1.8 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | KAC:429; PLY:29-30 |
| 0 | 1 | all | [SFX] windup charge swell (rises into the cast) | LIB:315 (CastAt) |
| 1 | - | all | [SFX] cast / impact hit | LIB:315; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1 | all | [vfx] pale-blue up-arrow rings under every lane enemy pulse 2 -> 4 Hz; wind lines rise along the lane | KAFX:921-956; KAD:1098 |
| 1 | 0.17 | all | [feel] Shake 0.2 (one wing beat) | KAD:189; KAFX:973 |
| 1 | 0.55 | all | [vfx] upward ripple ring travels boss -> board (0.55 s) | KAFX:977-986 |
| 1 | 0.25 | all | [vfx] lane enemies rise 1.5 studs in a bubble (0.25 s back-out rise), then hover with a small bob | KAFX:959-969, 1083; KAD:1074 |
| 1 | 2 | all | [state] Ward Mul 0: lane enemies take no damage (airborne) for 2 s | LIB:318 |
| 3.12 | 0.4 | all | [vfx] bubbles pop and enemies slam down in the last 0.12 s: LandShock + 4 spikes (0.4 s) + Shake 0.15 (ward_end record, +0.12 s) | KAFX:996-1046, 1903-1912 |
| 3 | 3 | all | [state] landing sprint: Burst Mul 1.5 speed for 3 s (speed trail emitter, 3 s by comment) | LIB:318; KAD:674 |
| 1 | 2 | all | [SFX] upward gust whoosh at cast; hover wind loop under the enemies | KAFX:971-994 |
| 3.12 | - | all | [SFX] landing slam + dust per enemy | KAFX:1005-1040 |

### Devour

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.8 | all | [clip] KingAnt_Devour starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 1.8 s = ClipSeconds 1.8 s) | KAC:174; BCL:198-214 |
| 1 | - | all | [clip] event 'impact' | KAC:180 |
| 1.8 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | KAC:177; PLY:29-30 |
| 0 | 1 | all | [SFX] windup charge swell (rises into the cast) | LIB:320 (CastAt) |
| 1 | - | all | [SFX] cast / impact hit | LIB:320; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1 | all | [vfx] dark-red inhale at the jaws + red ring at the feet | KAFX:1171-1208; KAD:206-215 |
| 1 | 0.05 | all | [feel] Shake 0.15 + HitStop 3 frames (0.05 s), fired at the cast (KAD labels the beat At=1.1) | KAD:224; KAFX:1273 |
| 1 | 0.3 | all | [vfx] every eaten ant is yanked to the mouth in a streak (0.3 s, quadratic ease-in) | KAFX:1210-1256 |
| 1.3 | - | all | [vfx] AntPop per victim + DevourBite at the mouth (end of the 0.3 s run) | KAFX:1257-1262 |
| 1 | 1.2 | all | [vfx] lilac shield dome on the boss for 1.2 s, fades to a floor rim | KAFX:1264-1272 |
| 1 | - | all | [state] Consume up to 6 summoned ants (4% max HP back each) + Shield +6% (cap 30%) | LIB:324-325 |
| 1 | 0.5 | all | [SFX] jaw snap at cast; squelch/pop per ant (up to 6) at +0.3 s; heal chime + shield shimmer | KAFX:1257-1272 |

### HiveFrenzy

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.8 | all | [clip] KingAnt_HiveFrenzy starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 1.8 s = ClipSeconds 1.8 s) | KAC:258; BCL:198-214 |
| 1 | - | all | [clip] event 'impact' | KAC:264 |
| 1.8 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | KAC:261; PLY:29-30 |
| 0 | 1 | all | [SFX] windup charge swell (rises into the cast) | LIB:328 (CastAt) |
| 1 | - | all | [SFX] cast / impact hit | LIB:328; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 0.083 | all | [feel] telegraph Shake 0.1 (rumble) | KAFX:1287; KAD:239 |
| 0 | 1 | all | [vfx] sprinter crouch, wings snapped open, red chevron strip boss -> dive end, red ring on lane enemies | KAFX:1282-1378; KAD:235-245 |
| 1 | 0.25 | all | [feel] Shake 0.3 at the dash start | KAFX:1389; KAD:250 |
| 1.06 | 0.3 | all | [vfx] up to 5 purple afterimage clones (2 on Low), one every 0.06 s | KAFX:1329-1333; KAD:89-90 |
| 1 | 0.18 | all | [vfx] floor scuffs Crack 10 (1800 ms) at 1.0, 1.06, 1.12, 1.18 | KAFX:1392-1397 |
| 1 | 0.6 | all | [vfx] speed lines (0.6 s) + boulders flung off the old spot | KAFX:1399-1420 |
| 1.3 | 0.3 | all | [vfx] brake slide: FrenzyBrake dust cone + FrenzyShock ring + 4 gouges (4 s run) | KAFX:1422-1442 |
| 1.3 | 0.2 | all | [feel] RushImpact preset (trauma 0.5, hit 4 frames = 0.067 s, punch -2/150, dust 6) + extra Punch -2/150 + Vignette 'Frenzy' 0.15 (40/40/120) + Crack 30 (1800 ms) | KAD:255; FL:292; KAFX:1425-1426 |
| 1 | 6 | all | [state] Dive 15% of the route + Haste x1.4 for 6 s on lane enemies (red aura + streaks) | LIB:332-333; KAFX:1444-1462 |
| 1 | 6 | all | [SFX] dash whoosh 1.0-1.3, skid/brake crash at 1.3, haste aura loop 6 s | KAFX:1380-1462 |

### Entrance

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.5 | all | [clip] KingAnt_Entrance plays at spawn (only if within 3 s of the server spawn); Duration 1.5 s | KAC:216-222; DIR:14, 51-59 |
| 0 | - | all | [clip] event 'land' | KAC:222 |
| 0.767 | - | all | [clip] event 'roar' | KAC:222 (t=0.7667) |
| 0 | 0.9 | all | [feel] Shake 0.15 + Crack 22 (900 ms) at the pit | KAD:270; KAFX:2084-2085 |
| 0.8 | - | all | [vfx] ground bursts in two rings: slabs thrown + Debris 12 (Burst beat) | KAD:271; KAFX:2081-2090 |
| 1 | 0.58 | all | [feel] SlamHeavy (scale = boss size/52): trauma 0.7, hit 6 f = 0.1 s, punch -3/150, flash 0.25/80, dust, 12 debris, crack 9/2500 (Land beat) | KAD:270-271; FL:262-271; KAFX:2091-2093 |
| 1.15 | 0.9 | all | [vfx] wing downdraft: Dust ring 40 (900 ms) | KAD:271; KAFX:2094-2096 |
| 1.6 | - | all | [vfx] roar ring burst (VFX beat 1.6; the clip's own 'roar' event is 0.767, unverified which the roar SFX should follow) | KAD:271; KAFX:2097-2101 |
| 0.77 | - | all | [SFX] landing crash (clip land 0 vs VFX land 1.0) and roar (clip 0.77 vs VFX 1.6) | rows above |

### Phase2

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | - | all | [trigger] HP lost reaches 34% (Hp event) | CLG:137-141; DIR:62-72 |
| 0.533 | 1.6 | all | [clip] KingAnt_Phase2 Duration 1.6 s; event 'roar' at 0.533 | KAC:300-306 |
| 0 | 1 | all | [feel] PhaseChange (scale size/52) at t=0: trauma 0.8 decay 0.8 (tail ~1.0 s), hit 15 f = 0.25 s, punch -6/500, flash 0.35/100, vignette 0.4 (120/200/500), SLOW-MO 0.3x for 500 ms | KAD:273; FL:272-284; KAFX:2120 |
| 0.25 | 0.7 | all | [vfx] wing blur + chips; roar ring burst 0.25 s later (0.7 s, green tint) | KAFX:2121-2133; KAD:273 |
| 0.95 | - | all | [note] slow-mo + freeze run on Feel's clock, which also drives the clips: the clip 'roar' lands later in real time (~0.9-1.0 s after the trigger by estimate from FeelLogic.Step) | FL:126-141 (unverified estimate) |

### Phase3

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | - | all | [trigger] HP lost reaches 67% | CLG:137-141 |
| 0.667 | 2 | all | [clip] KingAnt_Phase3 Duration 2.0 s; events 'stomp' 0.667, 'roar' 0.833 | KAC:342-348 |
| 0 | 1 | all | [feel] PhaseChange (as Phase2) + Crack 60 (1400 ms) | KAD:274-278; KAFX:2120 |
| 0.25 | 0.7 | all | [vfx] rage ring burst (red) 0.25 s after the trigger; cracked-red chest glow stays | KAFX:2129-2134 |

### Stagger

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | - | all | [trigger] any boss object break (EggSac / Chrysalis) | DIR:90-96 |
| 0.1 | 1.2 | all | [clip] KingAnt_Stagger Duration 1.2 s; event 'hit' at 0.1 | KAC:384-390 |
| 0.1 | - | all | [SFX] stagger grunt / recoil on top of the object-break sound | KAC:390 |

### Hold:ChrysalisHold

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 2.3 | 10 | all | [hold] ChrysalisHold loop starts once the Chrysalis cast clip has ended (~2.3 s after the windup); loop 1.0 s, event 'breath' at 0.5 s of each loop | DIR:87-90, 136-146; KAC:90-96 |
| - | 12 | all | [hold] stops on object break / expire; gives up after 12 s | DIR:90-99; CLG:145 |

### Death

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | - | all | [trigger] kill record (BossFxRegistry.Killed + BossClipDirector.Killed) | EV:475-476 |
| 0.9 | 2 | all | [clip] KingAnt_Death Duration 2.0 s, no blend-out, last frame held; event 'collapse' | KAC:132-138; DIR:121-133 |
| 0 | 1.4 | all | [feel] BossDeath (scale size/52) at t=0: trauma 1.0 decay 0.7 (tail ~1.4 s), hit 12 f = 0.2 s, punch -6/600, flash 0.5/250, vignette 0.45 (150/250/700), SLOW-MO 0.3x 800 ms | KAD:279; FL:302-314; KAFX:2148 |
| 0 | 3.9 | all | [vfx] DeathBurst: green spikes (0.6 s) + thorn ring (0.9 s) at 0; lilac dust ring at 1.0 (1.2 s); scorch ring at 1.9 (2 s) | KAD:929-934; KAFX:2153 |
| 0 | 1.4 | all | [vfx] body dissolves to motes; plate shards flung 1.4 s; cocoon dissolves; regen stops | KAFX:2154-2201 |
| 1.8 | 3.2 | all | [vfx] gold coin pile appears at 1.8 s for 3.2 s (outlives the model) | KAFX:2203-2216 |
| 2.5 | - | all | [state] model stays clip length + 0.5 s = 2.5 s, then is removed | DIR:15, 132 |
| 0.9 | - | all | [SFX] death impact at 0 (slow-mo); collapse thud on the clip's 'collapse' event (0.9 clip s, later in real time because of the 0.8 s slow-mo, estimate ~1.5 s) | FL:126-141 (unverified estimate) |

## Mage Orc (look W1B2 / variant CursedKing, kit HexWarlord)

**Cycle** (`BossKits.luau:60-64`, kit `HexWarlord`): first cast at 3 s, then every 12 s (10 s in phase 3). Phase 1: GravityHymn, RaiderCall. Phase 2 (34%+): HellfireMeteor, WarChant, RaiderCall. Phase 3 (67%+, interval 10 s): WarChant, HellfireMeteor, HexBarrier, GravityHymn.

| Ability | CastAt | ClipSeconds | Clip (Duration) | Object / state |
|---|---|---|---|---|
| GravityHymn | 1.2 | 2.0 | MageOrc_GravityHymn (2.0) | Slow 4 dice x0.5 for 8 s; GravityRune: 3 hits, 8 s |
| RaiderCall | 1.0 | 1.8 | MageOrc_RaiderCall (1.8) | summons Grunt + Runner |
| HellfireMeteor | 1.5 | 2.3 | MageOrc_HellfireMeteor (2.3) | 4 marks, 1 pip each at +2.5 s; MeteorCore: 5 hits, 2.5 s |
| WarChant | 1.5 | 2.3 | MageOrc_WarChant (2.3) | lane ward x0.6 dmg, x1.3 speed, 8 s; RitualTotem: 4 hits, 8 s |
| HexBarrier | 1.0 | 1.8 | MageOrc_HexBarrier (1.8) | shield +14% + aura; dome lasts until shield is gone |


### GravityHymn

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 2 | all | [clip] MageOrc_GravityHymn starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 2 s = ClipSeconds 2 s) | MOC:158; BCL:198-214 |
| 1.2 | - | all | [clip] event 'impact' | MOC:164 |
| 2 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | MOC:161; PLY:29-30 |
| 0 | 1.2 | all | [SFX] windup charge swell (rises into the cast) | LIB:338 (CastAt) |
| 1.2 | - | all | [SFX] cast / impact hit | LIB:338; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 0.083 | all | [feel] Hum Shake 0.1 | MOFX:1354; MOD:250 |
| 0 | 2.6 | all | [vfx] violet thorn ring at the feet, tilted orbit ring with 8 diamonds, 8 pebbles; sigils on the 4 cells; lingers through the cast (life = windup + 0.1 + 1.3) | MOFX:1203-1230, 1353 |
| 1.2 | 0.48 | all | [feel] Shake 0.35 + HitStop 4 frames (0.067 s) + Punch -2 (260 ms) + Vignette violet 0.15 (60/120/300 ms) | MOFX:1363-1366; MOD:250 |
| 1.2 | 0.7 | all | [vfx] Dust ring 700 ms + star flash + violet motes (the clap) | MOFX:1367-1369 |
| 1.2 | 0.5 | all | [vfx] pebbles arc boss -> the 4 cells (0.3 s flight, 0.12 s apart) | MOFX:1386; hymnPebbles 1313-1348 |
| 1.2 | 3 | all | [vfx] per cell: dark hole pops in 0.15 s with thorn rim, crack 6 (3000 ms), 4 debris; hole fades 2.3-3.0 s after the cast | MOFX:1371-1385; hymnWell 1271-1312 |
| 1.2 | 8 | all | [state] Slow: 4 dice attack speed x0.5 for 8 s (sealed by the rune); a hole + thorn rim stays on each slowed die | LIB:343; MOFX:1000-1043 |
| 1.2 | 8 | all | [object] spawns at the cast record | LIB:338 (Object.Mode Persist, Seconds 8) |
| 2.4 | - | break | [object] hit record 1/2 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 2.9 | - | break | [object] hit record 2/2 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.4 | - | break | [object] BREAK record (Hits 3; 0.5 s after the last hit record) | LIB:338; harness convention |
| 9.2 | - | expire | [object] EXPIRE record (cast + Seconds 8) | LIB:338 |
| 1.2 | 0.3 | all | [object] GravityRune rises: double thorn ring back-out over 0.3 s, floating pebbles | MOFX:1802-1840 |
| 2.4 | 0.2 | break | [feel] per hit: Shake 0.1 + crack 4 (1500 ms) + 4 shards | MOFX:1843-1847 |
| 3.4 | 0.9 | break | [feel] BREAK: Shake 0.4 + HitStop 4 frames (0.067 s); ring burst + 12 shards + Debris 10 + crack + dust 500 ms | MOFX:1848-1857; MOD:264 |
| 3.4 | - | break | [state] OnBreak: Cleanse (slow lifts, HymnShatter on each die) + boss -3% HP; Stagger clip | LIB:350; MOFX:683-697, 1040-1043 |
| 9.2 | 3 | expire | [state] OnExpire: slow ends (HymnShatter + shards on each die), Haste x1.25 for 3 s on lane enemies; the rune just fades 0.3 s (only 'break' has burst VFX) | LIB:351; MOFX:1848, 1040-1043 |
| 1.2 | 0.6 | all | [SFX] low choir hum in the windup / clap boom at the cast / 4 gravity-well thuds staggered ~0.12 s | MOFX:1386 |
| 1.2 | 8 | all | [SFX] gravity-slow loop on slowed dice (8 s) + shatter on release | LIB:343 |

### RaiderCall

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.8 | all | [clip] MageOrc_RaiderCall starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 1.8 s = ClipSeconds 1.8 s) | MOC:348; BCL:198-214 |
| 1 | - | all | [clip] event 'impact' | MOC:354 |
| 1.8 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | MOC:351; PLY:29-30 |
| 0 | 1 | all | [SFX] windup charge swell (rises into the cast) | LIB:354 (CastAt) |
| 1 | - | all | [SFX] cast / impact hit | LIB:354; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1.1 | all | [vfx] two small green rings each with a floating cube in front of the boss (min 0.9 s) | MOFX:1399-1447 |
| 1 | 0.3 | all | [feel] SlamLight (trauma 0.35, tail ~0.3 s, hit 3 frames = 0.05 s, dust 5, 6 debris) + Dust ring 700 ms + Debris 6 | MOFX:1456-1461; FL:261 |
| 1 | 1.8 | all | [vfx] thorn-edged green disc (back-out 0.18 s), 12 spikes 0.15 s, 7 bulbs 0.5 s; dims from +1.0 s after the cast, gone by +1.8 s | MOFX:1462-1518 |
| 1 | - | all | [state] Summon Grunt + Runner (HpMul 2.6, gap 0.4 s); spawn offset after the cast unverified | LIB:357 |
| 1 | 0.4 | all | [SFX] fist slam at the cast, spike eruption, two raider calls ~0.4 s apart (unverified) | LIB:357 |

### HellfireMeteor

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 2.3 | all | [clip] MageOrc_HellfireMeteor starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 2.3 s = ClipSeconds 2.3 s) | MOC:196; BCL:198-214 |
| 1.5 | - | all | [clip] event 'impact' | MOC:202 |
| 2.3 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | MOC:199; PLY:29-30 |
| 0 | 1.5 | all | [SFX] windup charge swell (rises into the cast) | LIB:374 (CastAt) |
| 1.5 | - | all | [SFX] cast / impact hit | LIB:374; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 0.125 | all | [feel] Rumble Shake 0.15 | MOFX:1572; MOD:253 |
| 0 | 1.8 | all | [vfx] crimson sky band over the top 15% fades in 0.5 s; orange floor ring + violet blades + rising embers (run = max(windup,1.2) + 0.3) | MOFX:1524-1571; MOD:152 |
| 1.5 | 0.5 | all | [feel] Core Shake 0.3 from the cast hook + Shake 0.3 again when the MeteorCore object spawns (0.6 total at the cast) | MOFX:1579, 1871; MOD:254 |
| 1.5 | 2.5 | all | [vfx] marker rings on the 4 marked cells with a 2.5 s countdown; ember sparks | MOFX:1580-1590; MOD:236 |
| 1.5 | 2.5 | all | [state] Mark: 4 dice each lose 1 pip when the meteor lands (Delay 2.5 s) | LIB:379 |
| 1.5 | 2.5 | all | [object] MeteorCore falls over its life: 22 -> 8 studs high, shadow disc grows | MOFX:1863-1890 |
| 1.5 | 2.5 | all | [object] spawns at the cast record | LIB:374 (Object.Mode Persist, Seconds 2.5) |
| 2.7 | - | break | [object] hit record 1/4 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.2 | - | break | [object] hit record 2/4 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.7 | - | break | [object] hit record 3/4 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 4.2 | - | break | [object] hit record 4/4 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 4.7 | - | break | [object] BREAK record (Hits 5; 0.5 s after the last hit record) | LIB:374; harness convention |
| 4 | - | expire | [object] EXPIRE record (cast + Seconds 2.5) | LIB:374 |
| 2.7 | 0.15 | break | [feel] per hit: Shake 0.1 + star flash + 6 shards | MOFX:1892-1897 |
| 4.7 | - | break | [note] AMBIGUOUS: Hits 5 needs 4 hit records (2.7, 3.2, 3.7, 4.2) + break (4.7) but the core expires at cast+2.5 = 4.0; the harness cadence reaches only 3 hits before expiry, so a 'break' recording is not reachable as specified (unverified) | LIB:384-385; harness convention |
| 4.7 | 0.4 | break | [feel] BREAK (if reached): Shake 0.4 + HitStop 5 frames (0.083 s) + white-hot flash 0.25/70 ms + 10 shards; cancels the strike (markers cleared with a pip pop) | MOFX:1898-1909, 1166-1175; MOD:265 |
| 4 | - | expire | [state] STRIKE: one state record per marked die, same tick, at cast + 2.5; each die loses 1 pip | BP:704-724; MOFX:1151-1165 |
| 4 | 0.7 | expire | [feel] FIRST impact: MeteorImpact (trauma 0.8, hit 5 f = 0.083 s, punch -5/200, flash 0.35/200, dust 8, debris 12, crack 8/3000) + white flash 0.35/70 ms + HitStop 5 | MOFX:1062-1067; FL:293-301 |
| 4.125 | 0.2 | expire | [feel] impact #2 (staggered by 0.125 s): Shake 0.25 (volley trauma capped at 0.9) | MOFX:1068-1071, 1164; MOD:745-747 |
| 4.25 | 0.2 | expire | [feel] impact #3 (staggered by 0.125 s): Shake 0.25 (volley trauma capped at 0.9) | MOFX:1068-1071, 1164; MOD:745-747 |
| 4.375 | 0.2 | expire | [feel] impact #4 (staggered by 0.125 s): Shake 0.25 (volley trauma capped at 0.9) | MOFX:1068-1071, 1164; MOD:745-747 |
| 4 | 2.8 | expire | [vfx] each impact: star flash, orange + violet shock rings, flung rocks, fireball 0.45 s, crater with cracks 2.8 s, Dust 8 (600 ms), crack 7 (3000 ms) | MOFX:1072-1120 |
| 1.5 | 2.9 | all | [SFX] meteor incoming whistle (2.5 s descent), 4 impact booms at 4.0 / 4.125 / 4.25 / 4.375, crater crackle tail | MOFX:1863, 1164 |

### WarChant

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 2.3 | all | [clip] MageOrc_WarChant starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 2.3 s = ClipSeconds 2.3 s) | MOC:424; BCL:198-214 |
| 1.5 | - | all | [clip] event 'impact' | MOC:430 |
| 2.3 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | MOC:427; PLY:29-30 |
| 0 | 1.5 | all | [SFX] windup charge swell (rises into the cast) | LIB:359 (CastAt) |
| 1.5 | - | all | [SFX] cast / impact hit | LIB:359; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1.9 | all | [vfx] thin cyan ring with studs; second ring from ~35% and 8 cyan spikes rise at ~45-70% of the windup | MOFX:1598-1630 (run = windup + 0.1 + 0.3) |
| 1.5 | 0.3 | all | [feel] cast: Vignette cyan 0.15 (40/60/200 ms); Dust ring 600 ms; ring burst 0.5 s (no shake) | MOFX:1637-1640; MOD:246-247 |
| 1.5 | 8 | all | [state] Ward on lane enemies: Mul 0.6 (40% less damage), Rush x1.3 speed for 8 s, bound to the totem; shell flash on the enemies | LIB:364; MOFX:1033-1037 |
| 1.5 | 0.6 | all | [object] RitualTotem erupts: rises back-out 0.3 s, glyphs light bottom to top over 0.5 s, tether zig fades in 0.6 s | MOFX:1974; MOD:750-752; MOFX:2105 |
| 1.5 | 0.4 | all | [feel] ERUPT: Shake 0.4 + HitStop 4 frames (0.067 s) + Vignette cyan 0.15 (40/60/200) + crack 9 (4000 ms) + Dust 9 (700 ms) + 8 debris | MOFX:1966-1972; MOD:242-247 |
| 1.5 | 8 | all | [object] spawns at the cast record | LIB:359 (Object.Mode Persist, Seconds 8) |
| 2.7 | - | break | [object] hit record 1/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.2 | - | break | [object] hit record 2/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.7 | - | break | [object] hit record 3/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 4.2 | - | break | [object] BREAK record (Hits 4; 0.5 s after the last hit record) | LIB:359; harness convention |
| 9.5 | - | expire | [object] EXPIRE record (cast + Seconds 8) | LIB:359 |
| 2.7 | 0.15 | break | [feel] per hit: Shake 0.12 + white star; top glyph goes dark per hit | MOFX:2117-2120; MOD:755-761 |
| 4.2 | 0.9 | break | [feel] BREAK: Shake 0.5 + HitStop 6 frames (0.1 s) + Vignette cyan 0.15 (40/40/200); 10 cyan shards + violet arcs + wood/bone debris + ring burst 0.4 s | MOFX:2121-2138; MOD:244-245 |
| 4.2 | 2 | break | [state] OnBreak: boss stunned 2 s + 15 SP; Stagger clip; ChantHold stops; ward ends with the totem (speed boost lost) | LIB:371; DIR:90-96; BP:646-669 |
| 9.5 | 0.5 | expire | [vfx] expire: totem sinks over 0.5 s (no burst) | MOFX:1977-1978, 2121 |
| 1.5 | 8 | all | [SFX] chant vocal swell / fist slam; totem eruption + 5 glyph light-up tones over 0.5 s; chant loop 8 s | MOD:750 |

### HexBarrier

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.8 | all | [clip] MageOrc_HexBarrier starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 1.8 s = ClipSeconds 1.8 s) | MOC:234; BCL:198-214 |
| 1 | - | all | [clip] event 'impact' | MOC:240 |
| 1.8 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | MOC:237; PLY:29-30 |
| 0 | 1 | all | [SFX] windup charge swell (rises into the cast) | LIB:389 (CastAt) |
| 1 | - | all | [SFX] cast / impact hit | LIB:389; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1.3 | all | [vfx] thick violet rune ring grows under the boss (run = max(windup,0.9) + 0.3) | MOFX:1671-1686 |
| 1 | 0.2 | all | [feel] Cast Shake 0.15 + HitStop 3 frames (0.05 s); Dust ring 600 ms; lane-shield flash on up to 6 enemies (2.5 s); ring burst 0.45 s | MOFX:1714-1718; MOD:263 |
| 1 | - | all | [vfx] faceted violet dome grows 0.2 -> 1 with a back-out; persists until the shield fraction reaches 0; hits ripple the base. Duration is damage-driven, no timer (unverified) | MOFX:1696-1713, 1132-1141 |
| 1 | - | all | [state] Shield +14% max HP (cap 30%) + ShieldAura 40% radius 14 on lane enemies | LIB:392 |
| - | 0.6 | all | [feel] shatter when shield <= 0 (time damage-driven): Shake 0.3 + HitStop 5 frames (0.083 s) + 12 triangular shards + ring burst 0.6 s | MOFX:715-731, 1132-1141; MOD:263 |
| 1 | - | all | [SFX] dome raise / hum loop while it stands / ripple per hit / glass shatter | MOFX:1696-1731 |

### Entrance

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.5 | all | [clip] MageOrc_Entrance plays at spawn (within 3 s of the server spawn); Duration 1.5 s; events land 0, roar 0.767 | MOC:120-126; DIR:14, 51-59 |
| 0 | 0.75 | all | [feel] Roar preset (scale height/34): trauma 0.45 decay 0.6, FOV punch +2/400 ms, dust 12 + Dust ring 800 ms | MOFX:2523-2524; FL:315 |
| 0 | 3 | all | [vfx] rune circle draws in 0-0.8 s; violet light column rises 0.8-1.1 and falls 1.9-2.4; rock cubes thrown from 1.0 | MOFX:2248-2342 |
| 1.7 | 0.6 | all | [vfx] landing ring + cyan shards + 10 debris at t>1.7 | MOFX:2313-2339 |
| 2 | 0.5 | all | [vfx] two violet roar blades sweep 2.0-2.5 s | MOFX:2320-2330 |
| - | - | all | [note] VFX landing at 1.7 s vs clip 'land' 0 / 'roar' 0.767 (clip ends 1.5): not aligned, unverified which to follow | MOC:126; MOFX:2331 |

### Phase2

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | - | all | [trigger] HP lost reaches 34% | MOD:763-767; DIR:62-72 |
| 0.567 | 1.6 | all | [clip] MageOrc_Phase2 Duration 1.6 s; event 'roar' at 0.567 | MOC:272-278 |
| 0 | 1.4 | all | [feel] PhaseChange (scale height/34): trauma 0.8 decay 0.8, hit 15 f = 0.25 s, punch -6/500, flash 0.35/100, vignette 0.4 (120/200/500), slow-mo 0.3x 500 ms; + violet flash 0.2/90 ms + vignette 0.3 (120/900/500) + 10 debris | MOFX:2534-2545; FL:272-284 |
| 0 | 1.6 | all | [vfx] two thorn roar rings (0.6 / 0.7 s), glyph squares, 4 floor spikes (1.6 s), starburst, embers | MOFX:2348-2374 |

### Phase3

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | - | all | [trigger] HP lost reaches 67% | MOD:766 |
| 0.667 | 2 | all | [clip] MageOrc_Phase3 Duration 2.0 s; events 'stomp' 0.667, 'roar' 0.867 | MOC:310-316 |
| 0 | 1.4 | all | [feel] PhaseChange + violet flash + dark-red vignette 0.3 (120/900/500) + 10 debris | MOFX:2534-2545 |
| 0 | 3.2 | all | [vfx] violet inner + orange outer rings (0.6 / 0.8 s), lava-crack network 3.2 s, 16 drifting diamonds 2.6 s | MOFX:2376-2424 |

### Stagger

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | - | all | [trigger] any boss object break (GravityRune / MeteorCore / RitualTotem) | DIR:90-96 |
| 0.1 | 1.2 | all | [clip] MageOrc_Stagger Duration 1.2 s; event 'hit' at 0.1 | MOC:386-392 |

### Hold:ChantHold

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 2.3 | 8 | all | [hold] ChantHold loop starts once the WarChant clip has ended (~2.3 s after the windup); loop 1.0 s, event 'sway' at 0.5 s | DIR:87-90, 136-146; MOC:44-50 |
| - | 10 | all | [hold] stops on break / expire; gives up after 10 s | CLG:146 |

### Hold:BarrierHold

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 1.8 | - | all | [hold] BarrierHold starts at the HexBarrier cast record but plays once the HexBarrier clip has ended (~1.8 s after the windup); loop 1.0 s, event 'breath' at 0.5 s | DIR:75-79, 136-146; MOC:6-12 |
| - | 25 | all | [hold] stops when the shield-state record reports Shield <= 0; hard cap 25 s | DIR:114-115; CLG:149 |

### Death

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0.933 | 1.6 | all | [clip] MageOrc_Death Duration 1.6 s, last frame held; event 'collapse' at 0.933 | MOC:82-88; DIR:121-133 |
| 0 | 1.4 | all | [feel] BossDeath (scale height/34): trauma 1.0 decay 0.7, hit 12 f = 0.2 s, punch -6/600, flash 0.5/250, vignette 0.45 (150/250/700), slow-mo 0.3x 800 ms | MOFX:2550; FL:302-314 |
| 0 | 4.2 | all | [vfx] violet shards at 0; cyan leak + motes at 0.2; body bursts into diamonds/cubes/bone + shock ring at 0.45; ribbon 0.45-1.5; scorch rune ring stays to ~4 s | MOFX:2433-2484 |
| 2.1 | - | all | [state] model stays clip length + 0.5 s = 2.1 s, then is removed | DIR:15, 132 |
| 0.933 | - | all | [SFX] death boom at 0; collapse at clip 0.933 (real time later because of the 0.8 s slow-mo, estimate ~1.5 s) | FL:126-141 (unverified estimate) |

## Crimson Knight (look W1B3 / variant CourtJester, kit CrimsonKnight)

**Cycle** (`BossKits.luau:44-48`, kit `CrimsonKnight`): first cast at 3 s, then every 12 s (10 s in phase 3). Phase 1: BladeRush, ShadowRanks. Phase 2 (34%+): ParryStance, BladeRush, ShadowRanks. Phase 3 (67%+, interval 10 s): VowMark, ParryStance, BladeRush, CrimsonFury. The phase-change VFX/Feel are tied to the first ParryStance / VowMark windup, the phase clips to HP (see the Phase rows).

| Ability | CastAt | ClipSeconds | Clip (Duration) | Object / state |
|---|---|---|---|---|
| BladeRush | 1.0 | 1.8 | CrimsonKnight_BladeRush (1.8) | dive 12% route + row silenced 4 s |
| ShadowRanks | 1.0 | 1.8 | CrimsonKnight_ShadowRanks (1.8) | summons 1 Brute |
| ParryStance | 1.0 | 1.8 | CrimsonKnight_ParryStance (1.8) | boss takes x0.25 for 6 s, reflect silences up to 4 dice; ParrySword: 4 hits, 6 s |
| VowMark | 1.2 | 2.0 | CrimsonKnight_VowMark (2.0) | mark: die -2 pips after 7 s; OathSeal: 4 hits, 7 s |
| CrimsonFury | 1.0 | 1.8 | CrimsonKnight_CrimsonFury (1.8) | haste x1.4 6 s + shield |


### BladeRush

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.8 | all | [clip] CrimsonKnight_BladeRush starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 1.8 s = ClipSeconds 1.8 s) | CKC:6; BCL:198-214 |
| 1 | - | all | [clip] event 'impact' | CKC:12 |
| 1.8 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | CKC:9; PLY:29-30 |
| 0 | 1 | all | [SFX] windup charge swell (rises into the cast) | LIB:216 (CastAt) |
| 1 | - | all | [SFX] cast / impact hit | LIB:216; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1.8 | all | [clip] authored timeline: anticipation 0-0.47, hold 0.47-0.57, cleave 0.57-1.03, impact 1.0, overshoot to 1.2, recovery ~0.5 s | BC:66-71 |
| 0 | 1 | all | [vfx] 4 red chevrons pulsing 2 Hz down the lane, outline on the target row, 3 crescent swooshes, rim glow ramps with the windup | CKFX:790-847; CKD:855 |
| 1 | 0.4 | all | [feel] BR_Dash: Shake 0.45 (along the row) + HitStop 3 frames (0.05 s) + Punch -3/170 ms, once per cast | CKD:216; CKFX:930 |
| 1 | 0.6 | all | [vfx] red ribbon follows the baked sword-tip path (tip times -0.233..+0.233 s around the impact, segments fade 0.35 s); plant ring 0.4 s, floor crack 1.0 s, chips | CKFX:852-913; CKD:172-193 |
| 1 | 0.5 | all | [vfx] dash 0.25 s: launch dust at 1.0, 6 afterimages every 45 ms (1.0..1.225) each fading 0.25 s; trail emits at +0.05/+0.12/+0.2; speed lines | CKFX:932-993; CKD:168-170 |
| 1.25 | 0.5 | all | [feel] BR_Brake at the dash end: RushImpact x0.5 (trauma 0.25, hit 4 frames = 0.067 s, punch -1/150, dust 3) + ring 0.5 s + burst 0.3 s + crack 1.2 s | CKFX:994-1017; CKD:217; FL:292 |
| 1 | 0.2 | all | [vfx] ROW CUT: one 8-cell red line sweeps the row in 0.2 s from the impact; end bursts at 1.0 and 1.2; white flash on each die as it passes | CKFX:1043-1095; CKD:171 |
| 1.2 | 0.1 | all | [feel] BR_Row when the line arrives: Shake 0.15 + Vignette crimson 0.15 (30/40/30 ms) | CKFX:1085-1088; CKD:218 |
| 1 | 4 | all | [state] Slash: every die of one row silenced for 4 s; Dive advance 12% of the route | LIB:220-221 |
| 2 | 4.2 | all | [vfx] steel padlocks + crossed chains + red arc pop on each of the 5 dice (0.18 s pop) from cast+1.0; held for the Slash Seconds (4); last 0.4 s fades | CKFX:1066, 1096-1111, 1043 |
| 6.2 | - | all | [note] padlocks stay until ~6.2 s but the silence ends at 5.0 s (Slash Seconds 4 from the cast); VFX length = 1.2 + Seconds from the record. Unverified whether the server counts Seconds from the cast | CKFX:1038, 1043; LIB:221 |
| 1 | - | all | [SFX] great-sword draw/creak in the windup; whoosh through the cleave 0.8-1.0; slash impact 1.0; dash whoosh 1.0-1.25; skid 1.25; row-cut zing 1.0-1.2; padlock clicks 2.0 | rows above |

### ShadowRanks

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.8 | all | [clip] CrimsonKnight_ShadowRanks starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 1.8 s = ClipSeconds 1.8 s) | CKC:356; BCL:198-214 |
| 1 | - | all | [clip] event 'impact' | CKC:362 |
| 1.8 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | CKC:359; PLY:29-30 |
| 0 | 1 | all | [SFX] windup charge swell (rises into the cast) | LIB:224 (CastAt) |
| 1 | - | all | [SFX] cast / impact hit | LIB:224; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1 | all | [vfx] dark disc + red target ring with 4 studs under the boss, dark motes | CKFX:1126-1146; CKD:864 |
| 1 | 0.3 | all | [feel] SR_Plant: Shake 0.3 + HitStop 4 frames (0.067 s) + Crack 3 (2500 ms) | CKD:219; CKFX:1149-1150 |
| 1 | 1.6 | all | [vfx] sword-plant ring, 12 red spikes, crack web, chips (fade ~1.2 s); dark 40% silhouette fades in 0.15 s, out by 1.5 s | CKFX:1151-1183 |
| 1 | 1.8 | all | [vfx] shadow knight clone walks out of two crescent ribbons (1.8 s run) | CKFX:1187-1219 |
| 1 | - | all | [state] Summon 1 Brute (HpMul 2.0); spawn offset after the cast unverified | LIB:227 |
| 1 | 1.8 | all | [SFX] sword plant thud at 1.0; shadow rise / ghostly step 1.0-2.8 | CKFX:1187-1219 |

### ParryStance

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.8 | all | [clip] CrimsonKnight_ParryStance starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 1.8 s = ClipSeconds 1.8 s) | CKC:251; BCL:198-214 |
| 1 | - | all | [clip] event 'impact' | CKC:257 |
| 1.8 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | CKC:254; PLY:29-30 |
| 0 | 1 | all | [SFX] windup charge swell (rises into the cast) | LIB:229 (CastAt) |
| 1 | - | all | [SFX] cast / impact hit | LIB:229; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1 | all | [feel] PHASE 2 moment, only the FIRST ParryStance of the boss, fired at its WINDUP: PhaseChange x0.9 + Crack 6 (4000 ms) + screen wash 0.45 for 6 s + roar rings | CKD:208, 235; CKFX:2315-2330, 2551-2556 |
| 0 | 1 | all | [vfx] gold target ring (studs) at the feet, gold sparks gather, gold outline on the boss | CKFX:1227-1243; CKD:873 |
| 1 | 0.5 | all | [feel] PS_Plant: Shake 0.3 + HitStop 4 frames (0.067 s) + Crack 3 (2000 ms); gold shock ring 0.5 s + 8-point star 0.35 s | CKD:220; CKFX:1312-1327 |
| 1 | 6 | all | [vfx] guard dome (gold, 0.95 boss wide) grows over 0.18 s, 1 Hz pulse, lives GuardSeconds 6 (+1.5 s run) | CKFX:1247-1297, 1331-1333; CKD:201 |
| 1 | 6 | all | [state] Ward Self: boss takes 25% damage for 6 s; every 3% max HP absorbed silences 1 die for 4 s (max 4) | LIB:234-241 |
| 1 | 6 | all | [object] ParrySword planted (gold greatsword 8.25 studs, floor ring, PS_Hold emitter) from the cast | CKFX:1887-1913; CKD:934-941; LIB:243-251 |
| - | 0.4 | all | [REFLECT] damage-driven, up to 4x, times unverified: PS_Parry = ParryFreeze (trauma 0.5, hit 9 frames = 0.15 s, punch -2/120, flash 0.3/100, vignette 0.35 (40/60/100)); gated >= 0.4 s apart; band + 8 spikes 0.3 s; clip ParryRecoil 0.4 s (hit at 0.067) | BP:646-665; CKFX:1337-1388; CKD:200, 221; FL:285-291; DIR:108-111; CKC:216-222 |
| - | 0.28 | all | [REFLECT] gold crescent flies to each silenced die (0.28 s, 0.06 s apart, max 3), then PS_Counter Shake 0.2 + gold flash 0.4 s | CKFX:1389-1419; CKD:222 |
| 1 | 6 | all | [object] spawns at the cast record | LIB:229 (Object.Mode Persist, Seconds 6) |
| 2.2 | - | break | [object] hit record 1/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 2.7 | - | break | [object] hit record 2/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.2 | - | break | [object] hit record 3/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.7 | - | break | [object] BREAK record (Hits 4; 0.5 s after the last hit record) | LIB:229; harness convention |
| 7 | - | expire | [object] EXPIRE record (cast + Seconds 6) | LIB:229 |
| 2.2 | 0.16 | break | [feel] per hit: white star + gold burst 0.3/0.35 s, shudder 0.16 s, blade crack | CKFX:1896-1915 |
| 3.7 | 2 | break | [feel] BREAK: PS_Break = Shake 0.4 + HitStop 6 frames (0.1 s); fired twice in the same frame (sword finish + guard break); dome shatters (1.2 s), 8-10 gold shards, 3 stun stars 2.0 s | CKD:223; CKFX:1444-1470, 1927-1968 |
| 3.7 | 2 | break | [clip] ParryBreak clip on the sword break: Duration 2.0 s, event 'hit' at 0.133 | DIR:95; CKC:146-152 |
| 3.7 | 2 | break | [state] OnBreak: boss stunned 2 s + 15 SP; ParryHold stops | LIB:250; DIR:92 |
| 7 | 0.3 | expire | [state] ward_end / sword expire at cast+6: dome fades 0.3 s, ParryHold stops, no Feel | LIB:236, 248; CKFX:2239-2241; DIR:111-112 |
| 1.8 | - | all | [hold] ParryHold loop (1.0 s, event 'sway' 0.5) starts once the cast clip has ended (~1.8 s), is replaced by ParryRecoil on each reflect, then resumes; cap 8 s | DIR:87-90, 136-146; CKC:181-187; CLG:147 |
| 1 | 6 | all | [SFX] steel stance + sword plant at 1.0; guard hum loop (1 Hz pulse); parry clang per reflect; sword crack per hit; guard-break shatter | rows above |

### VowMark

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 2 | all | [clip] CrimsonKnight_VowMark starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 2 s = ClipSeconds 2 s) | CKC:426; BCL:198-214 |
| 1.2 | - | all | [clip] event 'impact' | CKC:432 |
| 2 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | CKC:429; PLY:29-30 |
| 0 | 1.2 | all | [SFX] windup charge swell (rises into the cast) | LIB:253 (CastAt) |
| 1.2 | - | all | [SFX] cast / impact hit | LIB:253; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1 | all | [feel] PHASE 3 moment, only the FIRST VowMark of the boss, fired at its WINDUP: PhaseChange x1.1 + Crack 6 (4000 ms) + wash 0.65 for 9 s + crack network | CKD:208, 236; CKFX:2315-2330 |
| 0 | 1.2 | all | [vfx] small red ring at the blade tip, red diamonds gather, thin outline on the boss | CKFX:1483-1500; CKD:882 |
| 1.2 | 0.3 | all | [feel] VM_Plant: Shake 0.3 + HitStop 4 frames (0.067 s) | CKD:224; CKFX:1511 |
| 1.2 | 0.25 | all | [vfx] 7 red threads (middle thicker) blade tip -> die travel 0.25 s, diamonds on them; target ring pops 0.18 s | CKFX:1512-1557 |
| 1.45 | 0.9 | all | [feel] STAMP: VM_Stamp Shake 0.25 + HitStop 4 frames (0.067 s) + 12-point burst 0.3 s; crossed chains fade 0.9 s | CKD:225; CKFX:1558-1578 |
| 1.2 | 3.5 | all | [vfx] scorched sigil (dark disc) fades over 3.5 s | CKFX:1584-1597 |
| 1.2 | 7 | all | [state] Mark on the strongest die: loses 2 pips after Delay 7 s unless the seal is broken | LIB:258 |
| 1.2 | 7 | all | [object] OathSeal on the die: pop 0 -> 1.15 -> 1.0 in 0.18 s, turns and pulses 1 Hz, blade glint grows over the last 2 s before the strike | CKFX:2028-2160; CKD:953-961, 990-993; LIB:259-267 |
| 1.2 | 7 | all | [object] spawns at the cast record | LIB:253 (Object.Mode Persist, Seconds 7) |
| 2.4 | - | break | [object] hit record 1/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 2.9 | - | break | [object] hit record 2/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.4 | - | break | [object] hit record 3/3 (harness: cast+1.2, then every 0.5 s) | harness convention from the brief |
| 3.9 | - | break | [object] BREAK record (Hits 4; 0.5 s after the last hit record) | LIB:253; harness convention |
| 8.2 | - | expire | [object] EXPIRE record (cast + Seconds 7) | LIB:253 |
| 3.9 | 1.2 | break | [feel] BREAK: VM_Break HitStop 5 frames (0.083 s); links snap, red petals, 14 shards; mark cleared (no strike); Stagger clip | CKD:227; CKFX:2078-2095 |
| 3.9 | - | break | [state] OnBreak: boss -3% HP + 10 SP | LIB:265 |
| 8.2 | 0.3 | expire | [state] STRIKE record at the end of the delay (die -2 pips); seal stays whole 0.3 s more (the object expire record arrives at the same time) | BP:704-724; CKFX:2247-2256; CKD:204 |
| 8.6 | 0.5 | expire | [feel] strike: crystal blade falls 0.1 s and lands at strike+0.4: VM_Strike Shake 0.5 + HitStop 5 frames (0.083 s) + Vignette crimson 0.15 (20/40/40) + 12-point bursts + 2 cubes | CKD:203, 226; CKFX:1601-1650 |
| 1.2 | 7 | all | [SFX] thread whoosh 1.2-1.45; stamp clank 1.45; seal hum loop 7 s with a rising glint tone in the last 2 s; blade fall + impact 8.6; chain-snap on break | rows above |

### CrimsonFury

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.8 | all | [clip] CrimsonKnight_CrimsonFury starts at the windup record (speed 1.0x: impact event = CastAt; clip Duration 1.8 s = ClipSeconds 1.8 s) | CKC:41; BCL:198-214 |
| 1 | - | all | [clip] event 'impact' | CKC:47 |
| 1.8 | 0.25 | all | [clip] clip ends (then 0.25 s blend back to the walk) | CKC:44; PLY:29-30 |
| 0 | 1 | all | [SFX] windup charge swell (rises into the cast) | LIB:268 (CastAt) |
| 1 | - | all | [SFX] cast / impact hit | LIB:268; PLY:171-173 (Cast and Impact hooks fire together on the cast record) |
| 0 | 1 | all | [vfx] thick red ring with studs round the boss, polygonal flame tongues ramp, red outline on lane enemies | CKFX:1687-1720; CKD:891 |
| 1 | 0.75 | all | [feel] CF_Slam: Shake 0.5 (decay 0.67, tail ~0.75 s) + HitStop 5 frames (0.083 s) + Punch -3/150 + Vignette crimson 0.15 (20/40/40) + Crack 3 (2500 ms) | CKD:228-234; CKFX:1723-1724 |
| 1 | 1.4 | all | [vfx] slam: raised ring, 8-point floor burst, red spikes, hex crack web, 3 nested crescents (0.6 s), shield outline (0.4 s); run 1.4 s | CKFX:1725-1761 |
| 1 | 6.3 | all | [vfx] flame aura on the boss + red outline and speed trail on up to 8 lane enemies (4 Low) for 6 s | CKFX:1766-1810; CKD:893 |
| 1 | 6 | all | [state] Haste x1.4 on lane enemies for 6 s; Shield +8% (cap 30%) on the boss | LIB:272-273 |
| 1 | 6 | all | [SFX] sword slam at 1.0; fire-aura loop 6 s; haste whoosh on enemies | CKFX:1721-1810 |

### Entrance

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | 1.5 | all | [clip] CrimsonKnight_Entrance plays at spawn (within 3 s of the server spawn); Duration 1.5 s; events land 0, roar 0.767 | CKC:111-117; DIR:14, 51-59 |
| 0 | 0.13 | all | [feel] spawn Shake 0.15 | CKFX:2386 |
| 0 | 0.75 | all | [vfx] red target ring + faceted light pillar (rises 0-0.4 s, gone by 0.75 s) | CKFX:2387-2425 |
| 0.7 | 0.5 | all | [feel] LAND (t>=0.7): Entrance = Shake 0.6 + HitStop 5 frames (0.083 s) + Punch -2/150; ring burst 0.6 s + 5 spikes + chips + crack star | CKD:238; CKFX:2426-2436 |
| 1.5 | - | all | [vfx] idle floor ring (long run, a puff every 4 s) | CKFX:2438-2466 |

### Phase2

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | - | all | [trigger] CLIP: HP lost >= 34%. VFX/Feel fire instead at the WINDUP of the first ParryStance (phase opener); the two are not tied together | DIR:62-72; CKD:208; CKFX:2553-2556 |
| 0.567 | 1.6 | all | [clip] CrimsonKnight_Phase2 Duration 1.6 s; event 'roar' at 0.567 | CKC:286-292 |
| 0 | 5 | all | [feel] (at the opener windup) PhaseChange x0.9, Crack 6 (4000 ms), wash 0.45 / 6 s; double ring, zig-zag crack, moment run 5 s | CKD:235; CKFX:2315-2375 |

### Phase3

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | - | all | [trigger] CLIP: HP lost >= 67%. VFX/Feel fire at the WINDUP of the first VowMark | CKD:208; CKFX:2553 |
| 0.667 | 2 | all | [clip] CrimsonKnight_Phase3 Duration 2.0 s; events 'stomp' 0.667, 'roar' 0.867 | CKC:321-327 |
| 0 | 7 | all | [feel] (at the opener windup) PhaseChange x1.1, Crack 6 (4000 ms), wash 0.65 / 9 s; branching crack network, 4 crescent ripples, moment run 7 s | CKD:236; CKFX:2315-2375 |

### Stagger

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0 | - | all | [trigger] OathSeal break only (a ParrySword break plays ParryBreak instead) | DIR:95 |
| 0.1 | 1.2 | all | [clip] CrimsonKnight_Stagger Duration 1.2 s; event 'hit' at 0.1 | CKC:391-397 |

### ParryBreak

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0.133 | 2 | all | [clip] CrimsonKnight_ParryBreak Duration 2.0 s; event 'hit' at 0.133 (ParrySword break record) | CKC:146-152; DIR:95 |

### ParryRecoil

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0.067 | 0.4 | all | [clip] CrimsonKnight_ParryRecoil Duration 0.4 s; event 'hit' at 0.067; plays on each ParryStance reflect state record (not when dead) | CKC:216-222; DIR:108-111 |

### Death

| t (s) | dur (s) | var | cue | source |
|---|---|---|---|---|
| 0.933 | 1.6 | all | [clip] CrimsonKnight_Death Duration 1.6 s, last frame held; event 'collapse' at 0.933 | CKC:76-82; DIR:121-133 |
| 0 | 1.4 | all | [feel] BossDeath x1.0 at t=0: trauma 1.0 decay 0.7, hit 12 f = 0.2 s, punch -6/600, flash 0.5/250, vignette 0.45 (150/250/700), slow-mo 0.3x 800 ms | CKD:237; CKFX:2486; FL:302-314 |
| 0 | 3.4 | all | [vfx] red 12-point burst 0.5 s + gold slivers 0.4 s + gold dashed ring (1.6 s) + 18 diamond shards + rocks + crack star; planted greatsword fades in 0.5-0.8 s, out 2.6-3.0 s; petals; run 3.4 s | CKFX:2487-2511; CKD:915-920 |
| 2.1 | - | all | [state] model stays clip length + 0.5 s = 2.1 s, then is removed | DIR:15, 132 |
| 0.933 | - | all | [SFX] death boom at 0; collapse at clip 0.933 (real time later because of the 0.8 s slow-mo, estimate ~1.5 s) | FL:126-141 (unverified estimate) |

## Feel preset reference (`FeelLogic.luau:260-316`, played through `Feel.Play`, `Feel.luau:518-558`)

HitStop seconds = frames / 60. Shake tail = trauma / decay (default decay 1.2/s). Preset values are multiplied by the call's scale (trauma, radii, counts); hit stop is not scaled.

| Preset | trauma / decay | hit stop | punch (FOV deg / ms) | flash (alpha / ms) | vignette (alpha: in/hold/out ms) | slow-mo |
|---|---|---|---|---|---|---|
| SlamLight | 0.35 / 1.2 (~0.29 s) | 3 f = 0.05 s | - | - | - | - |
| SlamHeavy | 0.7 / 1.2 (~0.58 s) | 6 f = 0.10 s | -3 / 150 | 0.25 / 80 | - | - |
| PhaseChange | 0.8 / 0.8 (~1.0 s), roll | 15 f = 0.25 s | -6 / 500 | 0.35 / 100 | 0.4: 120/200/500 | 0.3x for 500 ms |
| ParryFreeze | 0.5 / 1.2 (~0.42 s) | 9 f = 0.15 s | -2 / 120 | 0.3 / 100 | 0.35: 40/60/100 | - |
| RushImpact | 0.5 / 1.2 (~0.42 s) | 4 f = 0.067 s | -2 / 150 | - | - | - |
| MeteorImpact | 0.8 / 1.2 (~0.67 s) | 5 f = 0.083 s | -5 / 200 | 0.35 / 200 | - | - |
| BossDeath | 1.0 / 0.7 (~1.4 s), roll | 12 f = 0.20 s | -6 / 600 | 0.5 / 250 | 0.45: 150/250/700 | 0.3x for 800 ms |
| Roar | 0.45 / 0.6 (~0.75 s), roll | - | +2 / 400 | - | - | - |

Ground extras (when a world point is given): dust ring 1100 ms, debris pop, crack (SlamHeavy 9 / 2500 ms, MeteorImpact 8 / 3000 ms).

## Where the Feel fires for boss moments (summary)

- **Clip events**: none carry `feel=` (checked in all three `BossClipData` files), so nothing fires from `BossClips.luau:107`.
- **Hook beats**: Windup / Cast / Impact hooks of `KingAntFx`, `MageOrcFx`, `CrimsonKnightFx` (rows above); there is no Feel in the generic `BossFx`.
- **Object records**: spawn / hit / break in each module's `Object` handler; the Stagger / ParryBreak / hold clips are chosen by `BossClipDirector.Object` (`DIR:82-100`).
- **Boss moments**: `BossFxRegistry.Spawned / Hp / Killed` (`EnemyView.luau:271, 431, 475`) call the module's entrance / phase / death; King Ant and Mage Orc key phases to HP, Crimson Knight keys them to the first ParryStance / VowMark windup.

## Open ambiguities / unverified

1. **King Ant / Mage Orc / Crimson Knight Entrance**: the clip's `land` (0) / `roar` (0.767) do not line up with the VFX beats (King Ant land 1.0, roar 1.6; Mage Orc landing 1.7; Crimson Knight land 0.7 is close to the clip roar). The clip plays only if the boss spawns within 3 s of the server spawn; a late join gets VFX but may get no clip.
2. **Slow-mo shifts clip time**: phase moments (0.3x for 500 ms after a 0.25 s freeze) and death (0.3x for 800 ms after 0.2 s) delay the clip events in real time; the offsets given for those are estimates.
3. **HellfireMeteor break**: Hits 5 in a 2.5 s object life cannot be reached by the harness cadence (break would land at cast + 3.2, after the cast + 2.5 expiry); no `break` recording is realistically possible.
4. **BladeRush padlocks vs silence**: padlocks stay up to cast + 5.2 (record Seconds 4 + 1.2) while the silence is 4 s long; unverified whether the server counts the silence from the cast.
5. **Wing Gale / Devour impact label 1.1** in the VFX data vs the code firing at 1.0.
6. **Spawn timing of summoned enemies** (Runner/Grunt/Brute, `Gap` seconds) is a server matter not read here.
7. **ParryStance reflects**, **HexBarrier dome life** and **Chrysalis regen start** depend on damage dealt / snapshot arrival; no fixed times.
8. **PS_Break fires twice** in the same frame on a ParrySword break (sword finish + guard break); Feel merges them (shake adds, hit stop takes the longest).
9. **King Ant first-cast timing** (`First = 3`): windup start vs cast moment unverified.

# Layered sound plan

Everything in this part is **suggested** (sound character, sound lengths, priorities, ducking); beat times come from the tables above. Layers: **L1** low sub/impact thump, **L2** mid body / material crack or whoosh, **L3** high transient / sparkle / air, **L4** tail / reverb / ambience, **L5** foley / creature voice / movement. Event id = `Boss.Ability.Beat.L<n>`. Columns: `press_ms` = ms from the button press (trigger for moments), `rel_ms` = offset vs the beat (negative = starts before), `dur_ms` = sound length (loops: body length), `prio` 1-5 (5 wins voice stealing), `loop` = one-shot or loop in/out, `ducking` = what it ducks or is ducked by. `-` in press_ms = damage-driven time (unverified). Beat `[break]/[expire]` = the variant the beat belongs to. The first row of each beat carries its note.

Defaults by beat type (same for every ability): **Windup** = swell over the CastAt span, prio 2-3; **Impact/Cast** L1 600 ms prio 5, L2 450, L3 250, L4 1400, L5 500 (starts 50 ms early); **Hit** L1 250 ms prio 3 (3 round-robin variants, 0.5 s apart); **Break** L1 700 ms prio 5, L4 1500; **Expire** quiet (prio 1-2); loops have in/out fades and are ducked by any boss L1. A `@<ms>` in the design brief means the length was set per sound.

## Layered plan: King Ant

### KingAnt.WingGale

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.WingGale.Windup.L1` | Windup (0) | L1 low sub | wing-air pressure rumble, rising | 500 | 0 | 1000 | 2 | one-shot | ambience -3 dB over the swell |
| `KingAnt.WingGale.Windup.L2` | Windup (0) | L2 mid body | papery chitin wing unfurl creak | 500 | 0 | 1000 | 2 | one-shot | none |
| `KingAnt.WingGale.Windup.L3` | Windup (0) | L3 high transient | thin air-inhale hiss | 500 | 0 | 1000 | 1 | one-shot | none |
| `KingAnt.WingGale.Windup.L4` | Windup (0) | L4 tail | faint rising wind bed | 500 | 0 | 1000 | 1 | one-shot | none |
| `KingAnt.WingGale.Windup.L5` | Windup (0) | L5 foley | click-chitter + mandible rattle | 500 | 0 | 1000 | 3 | one-shot | ducks own L2 -2 dB |
| `KingAnt.WingGale.Impact.L1` | Impact (1) | L1 low sub | 3 sub downbeats at 0/120/240 ms | 1500 | 0 | 900 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.WingGale.Impact.L2` | Impact (1) | L2 mid body | chitin wing slap + gust whoosh x3 | 1500 | 0 | 900 | 4 | one-shot | -2 dB while any boss L1 plays |
| `KingAnt.WingGale.Impact.L3` | Impact (1) | L3 high transient | air crack + dust sparkle | 1500 | 0 | 250 | 3 | one-shot | none |
| `KingAnt.WingGale.Impact.L4` | Impact (1) | L4 tail | gale tail rolling down the lane | 1500 | 0 | 1100 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `KingAnt.WingGale.Impact.L5` | Impact (1) | L5 foley | boss hiss-shriek | 1450 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.WingGale.Swap.L2` | Swap (1): 2 pairs, run 0.8 s | L2 mid body | dice swap whoosh per pair (2 pairs) | 1500 | 0 | 800 | 3 | one-shot | none |
| `KingAnt.WingGale.Swap.L3` | Swap (1) | L3 high transient | glassy ping per die | 1500 | 0 | 500 | 2 | one-shot | none |
| `KingAnt.WingGale.Swap.L4` | Swap (1) | L4 tail | soft ghost-trail air | 1500 | 0 | 800 | 1 | one-shot | steal first |
| `KingAnt.WingGale.SilenceLock.L2` | SilenceLock (1) | L2 mid body | low lock hum + 1 Hz tick | 1500 | 0 | 4000 | 2 | loop in 100 ms / out 300 ms, 4 s | as L1 |
| `KingAnt.WingGale.SilenceLock.L3` | SilenceLock (1) | L3 high transient | faint electric tick 1 Hz | 1500 | 0 | 4000 | 1 | loop in 100 ms / out 300 ms, 4 s | as L1 |
| `KingAnt.WingGale.SilenceRelease.L2` | SilenceRelease (5) | L2 mid body | glass shatter of the lock ring | 5500 | 0 | 400 | 3 | one-shot | none |
| `KingAnt.WingGale.SilenceRelease.L3` | SilenceRelease (5) | L3 high transient | 6 shards sparkle | 5500 | 0 | 350 | 2 | one-shot | none |
| `KingAnt.WingGale.SilenceRelease.L4` | SilenceRelease (5) | L4 tail | small pop tail | 5500 | 0 | 600 | 1 | one-shot | steal first |

### KingAnt.BroodSac

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.BroodSac.Windup.L1` | Windup (0) | L1 low sub | wet gathering rumble in the throat | 500 | 0 | 1200 | 2 | one-shot | ambience -3 dB over the swell |
| `KingAnt.BroodSac.Windup.L2` | Windup (0) | L2 mid body | gurgling goo ball swell | 500 | 0 | 1200 | 2 | one-shot | none |
| `KingAnt.BroodSac.Windup.L3` | Windup (0) | L3 high transient | rising wet hiss | 500 | 0 | 1200 | 1 | one-shot | none |
| `KingAnt.BroodSac.Windup.L5` | Windup (0) | L5 foley | choking mandible clicks | 500 | 0 | 1200 | 3 | one-shot | ducks own L2 -2 dB |
| `KingAnt.BroodSac.Impact.L1` | Impact (1.2): goo arc ~0.2 s, lands 1.4 | L1 low sub | dull wet thump of the spit | 1700 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.BroodSac.Impact.L2` | Impact (1.2) | L2 mid body | goo glob arc whoosh | 1700 | 0 | 350 | 4 | one-shot | -2 dB while any boss L1 plays |
| `KingAnt.BroodSac.Impact.L3` | Impact (1.2) | L3 high transient | sticky snap at release | 1700 | 0 | 250 | 3 | one-shot | none |
| `KingAnt.BroodSac.Impact.L4` | Impact (1.2) | L4 tail | damp tail | 1700 | 0 | 900 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `KingAnt.BroodSac.Impact.L5` | Impact (1.2) | L5 foley | boss retch / spit grunt | 1650 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.BroodSac.Land.L1` | Land (1.4): Shake 0.25 + HitStop 2 f | L1 low sub | egg settle thud | 1900 | 0 | 350 | 3 | one-shot | ambience -2 dB 150 ms |
| `KingAnt.BroodSac.Land.L2` | Land (1.4) | L2 mid body | goo splat (wet slap) | 1900 | 0 | 300 | 3 | one-shot | none |
| `KingAnt.BroodSac.Land.L3` | Land (1.4) | L3 high transient | droplet tick | 1900 | 0 | 200 | 2 | one-shot | none |
| `KingAnt.BroodSac.Land.L4` | Land (1.4) | L4 tail | squelch tail | 1900 | 0 | 700 | 1 | one-shot | steal first |
| `KingAnt.BroodSac.WobbleLoop.L2` | WobbleLoop (1.4) | L2 mid body | egg wobble pulse (accelerates 1.2 -> 6 Hz, pitch+rate automation) | 1900 | 0 | 8800 | 2 | loop in 60 ms / out 200 ms; accelerating; ends at break 3.9 s or hatch 10.2 s | as L1 |
| `KingAnt.BroodSac.WobbleLoop.L3` | WobbleLoop (1.4) | L3 high transient | membrane creak | 1900 | 0 | 8800 | 1 | loop in 60 ms / out 200 ms; accelerating; ends at break 3.9 s or hatch 10.2 s | as L1 |
| `KingAnt.BroodSac.Hit.L1` | Hit (2.4) [break]: x3 at 2.4/2.9/3.4 s | L1 low sub | dull egg thump | 2900 | 0 | 250 | 3 | one-shot | ambience -3 dB 200 ms |
| `KingAnt.BroodSac.Hit.L2` | Hit (2.4) [break] | L2 mid body | rubbery membrane smack | 2900 | 0 | 200 | 3 | one-shot | none |
| `KingAnt.BroodSac.Hit.L3` | Hit (2.4) [break] | L3 high transient | small splat tick | 2900 | 0 | 150 | 2 | one-shot | none |
| `KingAnt.BroodSac.Hit.L4` | Hit (2.4) [break] | L4 tail | wet jiggle | 2900 | 0 | 500 | 1 | one-shot | first voice stolen; round-robin 3 variants |
| `KingAnt.BroodSac.Break.L1` | Break (3.9) [break] | L1 low sub | heavy squelchy burst thump | 4400 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.BroodSac.Break.L2` | Break (3.9) [break] | L2 mid body | egg shell crack + goo blobs | 4400 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `KingAnt.BroodSac.Break.L3` | Break (3.9) [break] | L3 high transient | 7 chips tinkle | 4400 | 0 | 350 | 3 | one-shot | none |
| `KingAnt.BroodSac.Break.L4` | Break (3.9) [break] | L4 tail | wet drip tail | 4400 | 0 | 1500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `KingAnt.BroodSac.Break.L5` | Break (3.9) [break] | L5 foley | ant stagger grunt (Stagger clip) | 4400 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.BroodSac.Hatch.L1` | Hatch (10.2) [expire]: server summons 2 Runners | L1 low sub | soft burst thump | 10700 | 0 | 300 | 2 | one-shot | ambience -2 dB 200 ms |
| `KingAnt.BroodSac.Hatch.L2` | Hatch (10.2) [expire] | L2 mid body | membrane rip + hatch burst | 10700 | 0 | 600 | 2 | one-shot | none |
| `KingAnt.BroodSac.Hatch.L3` | Hatch (10.2) [expire] | L3 high transient | chip tinkle | 10700 | 0 | 200 | 1 | one-shot | none |
| `KingAnt.BroodSac.Hatch.L4` | Hatch (10.2) [expire] | L4 tail | slimy tail | 10700 | 0 | 900 | 1 | one-shot | quiet; steal first |
| `KingAnt.BroodSac.Hatch.L5` | Hatch (10.2) [expire] | L5 foley | 2 Runner chitter squeals | 10700 | 0 | 400 | 2 | one-shot | none |

### KingAnt.Chrysalis

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.Chrysalis.Windup.L1` | Windup (0) | L1 low sub | low silk-winding hum | 500 | 0 | 1500 | 2 | one-shot | ambience -3 dB over the swell |
| `KingAnt.Chrysalis.Windup.L2` | Windup (0) | L2 mid body | silk thread spin + crouch creak | 500 | 0 | 1500 | 2 | one-shot | none |
| `KingAnt.Chrysalis.Windup.L3` | Windup (0) | L3 high transient | rising string whine | 500 | 0 | 1500 | 1 | one-shot | none |
| `KingAnt.Chrysalis.Windup.L5` | Windup (0) | L5 foley | ant exertion breath | 500 | 0 | 1500 | 3 | one-shot | ducks own L2 -2 dB |
| `KingAnt.Chrysalis.Impact.L1` | Impact (1.5): whips 0.35 s | L1 low sub | silk whip crack sub | 2000 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Chrysalis.Impact.L2` | Impact (1.5) | L2 mid body | two silk whips from claws | 2000 | 0 | 350 | 4 | one-shot | -2 dB while any boss L1 plays |
| `KingAnt.Chrysalis.Impact.L3` | Impact (1.5) | L3 high transient | thread zing | 2000 | 0 | 250 | 3 | one-shot | none |
| `KingAnt.Chrysalis.Impact.L4` | Impact (1.5) | L4 tail | whip tail | 2000 | 0 | 800 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `KingAnt.Chrysalis.Impact.L5` | Impact (1.5) | L5 foley | boss throw grunt | 1950 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.Chrysalis.CocoonClose.L1` | CocoonClose (1.85): Shake 0.3 + HitStop 4 f | L1 low sub | cocoon-close thud | 2350 | 0 | 500 | 4 | one-shot | ambience -3 dB 200 ms |
| `KingAnt.Chrysalis.CocoonClose.L2` | CocoonClose (1.85) | L2 mid body | silk snap shut + crystal crown shimmer | 2350 | 0 | 450 | 3 | one-shot | none |
| `KingAnt.Chrysalis.CocoonClose.L3` | CocoonClose (1.85) | L3 high transient | crystal ting | 2350 | 0 | 200 | 2 | one-shot | none |
| `KingAnt.Chrysalis.CocoonClose.L4` | CocoonClose (1.85) | L4 tail | dull wrap tail | 2350 | 0 | 1000 | 1 | one-shot | steal first |
| `KingAnt.Chrysalis.HoldLoop.L1` | HoldLoop (1.5) | L1 low sub | slow 1 Hz heartbeat thump | 2000 | 0 | 10000 | 2 | loop in 200 ms / out 400 ms, 1 s cycle; stops on break/expire | loop bus -6 dB under any boss L1 one-shot, recovers 500 ms |
| `KingAnt.Chrysalis.HoldLoop.L2` | HoldLoop (1.5) | L2 mid body | cocoon silk creak | 2000 | 0 | 10000 | 2 | loop in 200 ms / out 400 ms, 1 s cycle; stops on break/expire | as L1 |
| `KingAnt.Chrysalis.HoldLoop.L3` | HoldLoop (1.5) | L3 high transient | heal chime on each second | 2000 | 0 | 10000 | 1 | loop in 200 ms / out 400 ms, 1 s cycle; stops on break/expire | as L1 |
| `KingAnt.Chrysalis.Hit.L1` | Hit (2.7) [break]: x5 at 2.7/3.2/3.7/4.2/4.7 s | L1 low sub | dull cocoon thump | 3200 | 0 | 250 | 3 | one-shot | ambience -3 dB 200 ms |
| `KingAnt.Chrysalis.Hit.L2` | Hit (2.7) [break] | L2 mid body | crack of crystal silk | 3200 | 0 | 200 | 3 | one-shot | none |
| `KingAnt.Chrysalis.Hit.L3` | Hit (2.7) [break] | L3 high transient | spike flash tick | 3200 | 0 | 150 | 2 | one-shot | none |
| `KingAnt.Chrysalis.Break.L1` | Break (5.2) [break] | L1 low sub | heavy cocoon burst thump | 5700 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Chrysalis.Break.L2` | Break (5.2) [break] | L2 mid body | crystal + silk shatter, spike shards | 5700 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `KingAnt.Chrysalis.Break.L3` | Break (5.2) [break] | L3 high transient | shard sparkle | 5700 | 0 | 350 | 3 | one-shot | none |
| `KingAnt.Chrysalis.Break.L4` | Break (5.2) [break] | L4 tail | cracking tail | 5700 | 0 | 1800 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `KingAnt.Chrysalis.Break.L5` | Break (5.2) [break] | L5 foley | ant stagger grunt | 5700 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.Chrysalis.Expire.L2` | Expire (11.5) [expire]: no Feel | L2 mid body | quiet crystal crumble | 12000 | 0 | 600 | 2 | one-shot | none |
| `KingAnt.Chrysalis.Expire.L3` | Expire (11.5) [expire] | L3 high transient | soft dust | 12000 | 0 | 200 | 1 | one-shot | none |
| `KingAnt.Chrysalis.Expire.L4` | Expire (11.5) [expire] | L4 tail | silk settle tail | 12000 | 0 | 900 | 1 | one-shot | quiet; steal first |

### KingAnt.Updraft

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.Updraft.Windup.L1` | Windup (0) | L1 low sub | low rising air pressure | 1200 | 0 | 1000 | 2 | one-shot | ambience -3 dB over the swell |
| `KingAnt.Updraft.Windup.L2` | Windup (0) | L2 mid body | wing flutter build | 1200 | 0 | 1000 | 2 | one-shot | none |
| `KingAnt.Updraft.Windup.L3` | Windup (0) | L3 high transient | thin wind lines | 1200 | 0 | 1000 | 1 | one-shot | none |
| `KingAnt.Updraft.Windup.L4` | Windup (0) | L4 tail | wind bed swell | 1200 | 0 | 1000 | 1 | one-shot | none |
| `KingAnt.Updraft.Windup.L5` | Windup (0) | L5 foley | click-chitter | 1200 | 0 | 1000 | 3 | one-shot | ducks own L2 -2 dB |
| `KingAnt.Updraft.Impact.L1` | Impact (1) | L1 low sub | single wing-beat sub downbeat | 2200 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Updraft.Impact.L2` | Impact (1) | L2 mid body | upward gust whoosh | 2200 | 0 | 700 | 4 | one-shot | -2 dB while any boss L1 plays |
| `KingAnt.Updraft.Impact.L3` | Impact (1) | L3 high transient | bubble pop-in airy sparkle | 2200 | 0 | 400 | 3 | one-shot | none |
| `KingAnt.Updraft.Impact.L4` | Impact (1) | L4 tail | updraft air tail | 2200 | 0 | 1200 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `KingAnt.Updraft.Impact.L5` | Impact (1) | L5 foley | boss wing-beat flap | 2150 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.Updraft.HoverLoop.L2` | HoverLoop (1) | L2 mid body | steady upward wind loop under the enemies | 2200 | 0 | 2000 | 2 | loop in 150 ms / out 120 ms, 2 s hover | as L1 |
| `KingAnt.Updraft.HoverLoop.L3` | HoverLoop (1) | L3 high transient | bubble shimmer + bob | 2200 | 0 | 2000 | 1 | loop in 150 ms / out 120 ms, 2 s hover | as L1 |
| `KingAnt.Updraft.Landing.L1` | Landing (3.12): ward_end +0.12 s, Shake 0.15; vary per enemy | L1 low sub | landing slam sub per enemy | 4320 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Updraft.Landing.L2` | Landing (3.12) | L2 mid body | ground slam + 4 spike crunch | 4320 | 0 | 400 | 4 | one-shot | -2 dB under L1 |
| `KingAnt.Updraft.Landing.L3` | Landing (3.12) | L3 high transient | bubble pop snap | 4320 | 0 | 200 | 3 | one-shot | none |
| `KingAnt.Updraft.Landing.L4` | Landing (3.12) | L4 tail | dust cloud tail | 4320 | 0 | 900 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `KingAnt.Updraft.SprintLoop.L2` | SprintLoop (3) | L2 mid body | fast wind-streak loop (speed trail x1.5) | 4200 | 0 | 3000 | 2 | loop in 100 ms / out 300 ms, 3 s | as L1 |

### KingAnt.Devour

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.Devour.Windup.L1` | Windup (0) | L1 low sub | deep inhale rumble | 1200 | 0 | 1000 | 2 | one-shot | ambience -3 dB over the swell |
| `KingAnt.Devour.Windup.L2` | Windup (0) | L2 mid body | jaw creak open, drool | 1200 | 0 | 1000 | 2 | one-shot | none |
| `KingAnt.Devour.Windup.L3` | Windup (0) | L3 high transient | rising air suck | 1200 | 0 | 1000 | 1 | one-shot | none |
| `KingAnt.Devour.Windup.L5` | Windup (0) | L5 foley | hungry mandible clicks | 1200 | 0 | 1000 | 3 | one-shot | ducks own L2 -2 dB |
| `KingAnt.Devour.Impact.L1` | Impact (1): Shake 0.15 + HitStop 3 f | L1 low sub | jaw snap sub thump | 2200 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Devour.Impact.L2` | Impact (1) | L2 mid body | chitin jaw slam | 2200 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `KingAnt.Devour.Impact.L3` | Impact (1) | L3 high transient | crisp tooth click | 2200 | 0 | 250 | 3 | one-shot | none |
| `KingAnt.Devour.Impact.L4` | Impact (1) | L4 tail | short bite tail | 2200 | 0 | 700 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `KingAnt.Devour.Impact.L5` | Impact (1) | L5 foley | boss chomp growl | 2150 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.Devour.Yank.L2` | Yank (1): 0.3 s ease-in | L2 mid body | yank whoosh streaks to the mouth | 2200 | 0 | 300 | 3 | one-shot | none |
| `KingAnt.Devour.Yank.L3` | Yank (1) | L3 high transient | high zip | 2200 | 0 | 300 | 2 | one-shot | none |
| `KingAnt.Devour.AntPop.L2` | AntPop (1.3): up to 6 pops; cap 4 simultaneous | L2 mid body | squelch + pop per ant (up to 6, 40-60 ms apart) | 2500 | 0 | 300 | 3 | one-shot | none |
| `KingAnt.Devour.AntPop.L3` | AntPop (1.3) | L3 high transient | tiny crunch tick | 2500 | 0 | 200 | 2 | one-shot | none |
| `KingAnt.Devour.AntPop.L4` | AntPop (1.3) | L4 tail | wet tail | 2500 | 0 | 600 | 1 | one-shot | steal first |
| `KingAnt.Devour.AntPop.L5` | AntPop (1.3) | L5 foley | chitin squeak per ant | 2500 | 0 | 400 | 2 | one-shot | none |
| `KingAnt.Devour.Shield.L2` | Shield (1): shield dome 1.2 s | L2 mid body | lilac shimmer swell + heal chime | 2200 | 0 | 1200 | 3 | one-shot | none |
| `KingAnt.Devour.Shield.L3` | Shield (1) | L3 high transient | sparkle ting | 2200 | 0 | 200 | 2 | one-shot | none |

### KingAnt.HiveFrenzy

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.HiveFrenzy.Windup.L1` | Windup (0) | L1 low sub | frenzy tremor rumble | 500 | 0 | 1000 | 2 | one-shot | ambience -3 dB over the swell |
| `KingAnt.HiveFrenzy.Windup.L2` | Windup (0) | L2 mid body | wings snapping open, chevron buzz | 500 | 0 | 1000 | 2 | one-shot | none |
| `KingAnt.HiveFrenzy.Windup.L3` | Windup (0) | L3 high transient | rising insect swarm hiss | 500 | 0 | 1000 | 1 | one-shot | none |
| `KingAnt.HiveFrenzy.Windup.L5` | Windup (0) | L5 foley | rapid chitter, rattle | 500 | 0 | 1000 | 3 | one-shot | ducks own L2 -2 dB |
| `KingAnt.HiveFrenzy.Dash.L1` | Dash (1): whoosh 1.0-1.3 | L1 low sub | dash launch sub burst | 1500 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.HiveFrenzy.Dash.L2` | Dash (1) | L2 mid body | dash whoosh @300 + floor scuff | 1500 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `KingAnt.HiveFrenzy.Dash.L3` | Dash (1) | L3 high transient | speed-line zing | 1500 | 0 | 250 | 3 | one-shot | none |
| `KingAnt.HiveFrenzy.Dash.L4` | Dash (1) | L4 tail | dust tail | 1500 | 0 | 600 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `KingAnt.HiveFrenzy.Dash.L5` | Dash (1) | L5 foley | boss battle screech | 1450 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.HiveFrenzy.Brake.L1` | Brake (1.3): RushImpact; HitStop 4 f | L1 low sub | skid crash sub | 1800 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.HiveFrenzy.Brake.L2` | Brake (1.3) | L2 mid body | skid scrape + shock ring crash | 1800 | 0 | 500 | 4 | one-shot | -2 dB under L1 |
| `KingAnt.HiveFrenzy.Brake.L3` | Brake (1.3) | L3 high transient | gouge crackle | 1800 | 0 | 350 | 3 | one-shot | none |
| `KingAnt.HiveFrenzy.Brake.L4` | Brake (1.3) | L4 tail | dust cone tail | 1800 | 0 | 1200 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `KingAnt.HiveFrenzy.Brake.L5` | Brake (1.3) | L5 foley | boss brake grunt | 1800 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.HiveFrenzy.HasteLoop.L2` | HasteLoop (1) | L2 mid body | red haste aura buzz loop | 1500 | 0 | 6000 | 2 | loop in 200 ms / out 400 ms, 6 s | as L1 |
| `KingAnt.HiveFrenzy.HasteLoop.L3` | HasteLoop (1) | L3 high transient | streak whooshes | 1500 | 0 | 6000 | 1 | loop in 200 ms / out 400 ms, 6 s | as L1 |

### KingAnt.Entrance

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.Entrance.Land.L1` | Land (0): clip land 0; Shake 0.15 + Crack 22 | L1 low sub | pit slam sub | 0 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Entrance.Land.L2` | Land (0) | L2 mid body | ground crack + stone burst | 0 | 0 | 900 | 4 | one-shot | -2 dB while any boss L1 plays |
| `KingAnt.Entrance.Land.L3` | Land (0) | L3 high transient | rock chip sparkle | 0 | 0 | 250 | 3 | one-shot | none |
| `KingAnt.Entrance.Land.L4` | Land (0) | L4 tail | pit reverb tail | 0 | 0 | 1600 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `KingAnt.Entrance.Land.L5` | Land (0) | L5 foley | boss landing grunt | -50 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.Entrance.Roar.L1` | Roar (0.767): clip roar event; VFX roar ring at 1.6 s (unverified which to follow) | L1 low sub | chest roar sub | 767 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Entrance.Roar.L2` | Roar (0.767) | L2 mid body | ant roar, raspy chitin throat | 767 | 0 | 1100 | 4 | one-shot | -2 dB while any boss L1 plays |
| `KingAnt.Entrance.Roar.L3` | Roar (0.767) | L3 high transient | high shriek layer | 767 | 0 | 250 | 3 | one-shot | none |
| `KingAnt.Entrance.Roar.L4` | Roar (0.767) | L4 tail | roar tail | 767 | 0 | 1500 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `KingAnt.Entrance.SlamHeavy.L1` | SlamHeavy (1): VFX Land beat; HitStop 6 f | L1 low sub | SlamHeavy sub thump | 1000 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Entrance.SlamHeavy.L2` | SlamHeavy (1) | L2 mid body | stone slab impacts + 12 debris | 1000 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `KingAnt.Entrance.SlamHeavy.L3` | SlamHeavy (1) | L3 high transient | rock sparkle | 1000 | 0 | 350 | 3 | one-shot | none |
| `KingAnt.Entrance.SlamHeavy.L4` | SlamHeavy (1) | L4 tail | dust tail | 1000 | 0 | 1500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `KingAnt.Entrance.SlamHeavy.L5` | SlamHeavy (1) | L5 foley | wing downdraft flap | 1000 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.Entrance.RoarRing.L1` | RoarRing (1.6): roar ring burst | L1 low sub | roar-ring sub swell | 1600 | 0 | 600 | 4 | one-shot | ambience -3 dB 200 ms |
| `KingAnt.Entrance.RoarRing.L2` | RoarRing (1.6) | L2 mid body | ring shock whoosh | 1600 | 0 | 350 | 3 | one-shot | none |
| `KingAnt.Entrance.RoarRing.L3` | RoarRing (1.6) | L3 high transient | air ring sparkle | 1600 | 0 | 200 | 2 | one-shot | none |
| `KingAnt.Entrance.RoarRing.L4` | RoarRing (1.6) | L4 tail | tail | 1600 | 0 | 1200 | 1 | one-shot | steal first |

### KingAnt.Phase2

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.Phase2.Trigger.L1` | Trigger (0): 0.25 s freeze then 0.3x 500 ms; real time stretched | L1 low sub | PhaseChange sub boom + freeze drop | 0 | 0 | 900 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Phase2.Trigger.L2` | Trigger (0) | L2 mid body | green shockwave crack | 0 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `KingAnt.Phase2.Trigger.L3` | Trigger (0) | L3 high transient | wing blur air | 0 | 0 | 350 | 3 | one-shot | none |
| `KingAnt.Phase2.Trigger.L4` | Trigger (0) | L4 tail | slow-mo low-pass tail | 0 | 0 | 1500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `KingAnt.Phase2.Riser.L1` | Riser (0): peaks at the clip roar (0.533 s clip = ~0.9-1.0 s real, unverified) | L1 low sub | sub riser to the roar | 0 | 0 | 950 | 2 | one-shot | ambience -3 dB over the swell |
| `KingAnt.Phase2.Riser.L2` | Riser (0) | L2 mid body | wing flutter rise | 0 | 0 | 950 | 2 | one-shot | none |
| `KingAnt.Phase2.Riser.L3` | Riser (0) | L3 high transient | high shimmer riser | 0 | 0 | 950 | 1 | one-shot | none |
| `KingAnt.Phase2.Roar.L1` | Roar (0.95): ~0.9-1.0 s real, estimate | L1 low sub | chest roar sub | 950 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Phase2.Roar.L2` | Roar (0.95) | L2 mid body | phase-2 roar (angrier) | 950 | 0 | 1200 | 4 | one-shot | -2 dB while any boss L1 plays |
| `KingAnt.Phase2.Roar.L3` | Roar (0.95) | L3 high transient | shriek | 950 | 0 | 250 | 3 | one-shot | none |
| `KingAnt.Phase2.Roar.L4` | Roar (0.95) | L4 tail | roar tail | 950 | 0 | 1800 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |

### KingAnt.Phase3

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.Phase3.Trigger.L1` | Trigger (0): as Phase2 + Crack 60 | L1 low sub | PhaseChange sub boom + crack 60 | 0 | 0 | 900 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Phase3.Trigger.L2` | Trigger (0) | L2 mid body | red rage shockwave | 0 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `KingAnt.Phase3.Trigger.L3` | Trigger (0) | L3 high transient | cracking glass shimmer | 0 | 0 | 350 | 3 | one-shot | none |
| `KingAnt.Phase3.Trigger.L4` | Trigger (0) | L4 tail | rumbling tail | 0 | 0 | 1600 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `KingAnt.Phase3.Stomp.L1` | Stomp (0.667): clip stomp 0.667 (real time later: slow-mo, estimate) | L1 low sub | heavy stomp sub | 667 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Phase3.Stomp.L2` | Stomp (0.667) | L2 mid body | stomp stone crack | 667 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `KingAnt.Phase3.Stomp.L3` | Stomp (0.667) | L3 high transient | dust tick | 667 | 0 | 250 | 3 | one-shot | none |
| `KingAnt.Phase3.Stomp.L4` | Stomp (0.667) | L4 tail | short tail | 667 | 0 | 1400 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `KingAnt.Phase3.Stomp.L5` | Stomp (0.667) | L5 foley | boss stomp grunt | 617 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.Phase3.Roar.L1` | Roar (0.833): clip roar 0.833; red ring at 0.25 | L1 low sub | rage roar sub | 833 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Phase3.Roar.L2` | Roar (0.833) | L2 mid body | rage roar, distorted | 833 | 0 | 1500 | 4 | one-shot | -2 dB while any boss L1 plays |
| `KingAnt.Phase3.Roar.L3` | Roar (0.833) | L3 high transient | high scream | 833 | 0 | 250 | 3 | one-shot | none |
| `KingAnt.Phase3.Roar.L4` | Roar (0.833) | L4 tail | long roar tail | 833 | 0 | 2000 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |

### KingAnt.Stagger

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.Stagger.Hit.L2` | Hit (0.1): on top of the object-break sound | L2 mid body | stagger recoil body hit | 100 | 0 | 200 | 3 | one-shot | none |
| `KingAnt.Stagger.Hit.L5` | Hit (0.1) | L5 foley | ant grunt of pain | 100 | 0 | 300 | 3 | one-shot | none |

### KingAnt.HoldChrysalis

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.HoldChrysalis.Loop.L2` | Loop (2.3) | L2 mid body | boss breath hold (breath event at 0.5 s of each 1 s loop) | 2300 | 0 | 10000 | 2 | loop 1.0 s, breath at 500 ms; gives up after 12 s; stops on break/expire | as L1 |

### KingAnt.Death

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `KingAnt.Death.Impact.L1` | Impact (0) | L1 low sub | BossDeath sub boom (slow-mo dips) | 0 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Death.Impact.L2` | Impact (0) | L2 mid body | shatter of chitin plates | 0 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `KingAnt.Death.Impact.L3` | Impact (0) | L3 high transient | plate shard sparkle | 0 | 0 | 350 | 3 | one-shot | none |
| `KingAnt.Death.Impact.L4` | Impact (0) | L4 tail | low-pass slow-mo tail | 0 | 0 | 2000 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `KingAnt.Death.Impact.L5` | Impact (0) | L5 foley | death scream | 0 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.Death.Collapse.L1` | Collapse (0.9) | L1 low sub | collapse thud (real time ~1.5 s after slow-mo, estimate) | 900 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `KingAnt.Death.Collapse.L2` | Collapse (0.9) | L2 mid body | heavy body fall + rubble | 900 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `KingAnt.Death.Collapse.L3` | Collapse (0.9) | L3 high transient | dust ting | 900 | 0 | 350 | 3 | one-shot | none |
| `KingAnt.Death.Collapse.L4` | Collapse (0.9) | L4 tail | dust-settle tail | 900 | 0 | 2500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `KingAnt.Death.Collapse.L5` | Collapse (0.9) | L5 foley | body-falling creak | 900 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `KingAnt.Death.Coins.L2` | Coins (1.8): pile 3.2 s; coin stinger | L2 mid body | gold coin pile cascade | 1800 | 0 | 1500 | 3 | one-shot | none |
| `KingAnt.Death.Coins.L3` | Coins (1.8) | L3 high transient | coin tinkle sparkle | 1800 | 0 | 1200 | 2 | one-shot | none |

## Layered plan: Mage Orc

### MageOrc.GravityHymn

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.GravityHymn.Windup.L1` | Windup (0) | L1 low sub | low choir hum swell | 500 | 0 | 1200 | 2 | one-shot | ambience -3 dB over the swell |
| `MageOrc.GravityHymn.Windup.L2` | Windup (0) | L2 mid body | violet orbit-ring hum | 500 | 0 | 1200 | 2 | one-shot | none |
| `MageOrc.GravityHymn.Windup.L3` | Windup (0) | L3 high transient | diamond chimes | 500 | 0 | 1200 | 1 | one-shot | none |
| `MageOrc.GravityHymn.Windup.L4` | Windup (0) | L4 tail | dark pad bed | 500 | 0 | 1200 | 1 | one-shot | none |
| `MageOrc.GravityHymn.Windup.L5` | Windup (0) | L5 foley | orc chant, low vocal | 500 | 0 | 1200 | 3 | one-shot | ducks own L2 -2 dB |
| `MageOrc.GravityHymn.Impact.L1` | Impact (1.2): Shake 0.35 + HitStop 4 f | L1 low sub | clap boom sub | 1700 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.GravityHymn.Impact.L2` | Impact (1.2) | L2 mid body | hand clap crack | 1700 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `MageOrc.GravityHymn.Impact.L3` | Impact (1.2) | L3 high transient | violet mote sparkle | 1700 | 0 | 250 | 3 | one-shot | none |
| `MageOrc.GravityHymn.Impact.L4` | Impact (1.2) | L4 tail | clap reverb tail | 1700 | 0 | 1600 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `MageOrc.GravityHymn.Impact.L5` | Impact (1.2) | L5 foley | orc cast shout | 1650 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `MageOrc.GravityHymn.Wells.L1` | Wells (1.2): well thuds at 1.2/1.32/1.44/1.56; pebble flight 0.3 s | L1 low sub | 4 gravity-well thuds 0.12 s apart | 1700 | 0 | 700 | 3 | one-shot | ambience -2 dB 150 ms |
| `MageOrc.GravityHymn.Wells.L2` | Wells (1.2) | L2 mid body | dark hole pop + pebble landing | 1700 | 0 | 300 | 3 | one-shot | none |
| `MageOrc.GravityHymn.Wells.L3` | Wells (1.2) | L3 high transient | crack tick x4 | 1700 | 0 | 200 | 2 | one-shot | none |
| `MageOrc.GravityHymn.Wells.L4` | Wells (1.2) | L4 tail | thorn rim crackle tail | 1700 | 0 | 900 | 1 | one-shot | steal first |
| `MageOrc.GravityHymn.SlowLoop.L2` | SlowLoop (1.2) | L2 mid body | gravity-slow drone on slowed dice | 1700 | 0 | 8000 | 2 | loop in 250 ms / out 400 ms, 8 s; ends on break (cleanse) or expire | as L1 |
| `MageOrc.GravityHymn.SlowLoop.L3` | SlowLoop (1.2) | L3 high transient | thorn-rim crackle | 1700 | 0 | 8000 | 1 | loop in 250 ms / out 400 ms, 8 s; ends on break (cleanse) or expire | as L1 |
| `MageOrc.GravityHymn.Hit.L1` | Hit (2.4) [break]: x2 at 2.4/2.9 s | L1 low sub | dull rune thump | 2900 | 0 | 250 | 3 | one-shot | ambience -3 dB 200 ms |
| `MageOrc.GravityHymn.Hit.L2` | Hit (2.4) [break] | L2 mid body | stone-shard crack | 2900 | 0 | 200 | 3 | one-shot | none |
| `MageOrc.GravityHymn.Hit.L3` | Hit (2.4) [break] | L3 high transient | small shard tick | 2900 | 0 | 150 | 2 | one-shot | none |
| `MageOrc.GravityHymn.Break.L1` | Break (3.4) [break] | L1 low sub | rune ring burst thump | 3900 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.GravityHymn.Break.L2` | Break (3.4) [break] | L2 mid body | 12 shards + Debris 10 crack | 3900 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `MageOrc.GravityHymn.Break.L3` | Break (3.4) [break] | L3 high transient | shatter sparkle (HymnShatter on each die) | 3900 | 0 | 350 | 3 | one-shot | none |
| `MageOrc.GravityHymn.Break.L4` | Break (3.4) [break] | L4 tail | crack tail | 3900 | 0 | 1500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `MageOrc.GravityHymn.Break.L5` | Break (3.4) [break] | L5 foley | orc stagger grunt | 3900 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `MageOrc.GravityHymn.Expire.L2` | Expire (9.2) [expire]: Haste x1.25 3 s on enemies | L2 mid body | slow release shatter on each die | 9700 | 0 | 500 | 2 | one-shot | none |
| `MageOrc.GravityHymn.Expire.L3` | Expire (9.2) [expire] | L3 high transient | shard tick | 9700 | 0 | 200 | 1 | one-shot | none |
| `MageOrc.GravityHymn.Expire.L4` | Expire (9.2) [expire] | L4 tail | fade tail | 9700 | 0 | 900 | 1 | one-shot | quiet; steal first |

### MageOrc.RaiderCall

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.RaiderCall.Windup.L1` | Windup (0) | L1 low sub | low war-drum swell | 500 | 0 | 1000 | 2 | one-shot | ambience -3 dB over the swell |
| `MageOrc.RaiderCall.Windup.L2` | Windup (0) | L2 mid body | green ring hum | 500 | 0 | 1000 | 2 | one-shot | none |
| `MageOrc.RaiderCall.Windup.L3` | Windup (0) | L3 high transient | cube float hum | 500 | 0 | 1000 | 1 | one-shot | none |
| `MageOrc.RaiderCall.Windup.L5` | Windup (0) | L5 foley | orc raspy inhale | 500 | 0 | 1000 | 3 | one-shot | ducks own L2 -2 dB |
| `MageOrc.RaiderCall.Impact.L1` | Impact (1): SlamLight | L1 low sub | fist slam sub | 1500 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.RaiderCall.Impact.L2` | Impact (1) | L2 mid body | ground slam + spike eruption crunch | 1500 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `MageOrc.RaiderCall.Impact.L3` | Impact (1) | L3 high transient | bulb pop tick | 1500 | 0 | 250 | 3 | one-shot | none |
| `MageOrc.RaiderCall.Impact.L4` | Impact (1) | L4 tail | dust tail | 1500 | 0 | 900 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `MageOrc.RaiderCall.Impact.L5` | Impact (1) | L5 foley | fist-slam grunt | 1450 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `MageOrc.RaiderCall.Summon.L2` | Summon (1): spawn offset unverified; calls suggested | L2 mid body | two raider calls ~0.4 s apart | 1500 | 0 | 600 | 3 | one-shot | none |
| `MageOrc.RaiderCall.Summon.L3` | Summon (1) | L3 high transient | horn ping | 1500 | 0 | 200 | 2 | one-shot | none |
| `MageOrc.RaiderCall.Summon.L5` | Summon (1) | L5 foley | orc war shouts at +0 and +400 ms | 1500 | 0 | 400 | 2 | one-shot | none |

### MageOrc.HellfireMeteor

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.HellfireMeteor.Windup.L1` | Windup (0): Rumble Shake 0.15 | L1 low sub | rising infernal rumble | 500 | 0 | 1500 | 2 | one-shot | ambience -3 dB over the swell |
| `MageOrc.HellfireMeteor.Windup.L2` | Windup (0) | L2 mid body | ember crackle + violet blades | 500 | 0 | 1500 | 2 | one-shot | none |
| `MageOrc.HellfireMeteor.Windup.L3` | Windup (0) | L3 high transient | sky-band wind swell | 500 | 0 | 1500 | 1 | one-shot | none |
| `MageOrc.HellfireMeteor.Windup.L4` | Windup (0) | L4 tail | sky-rumble bed | 500 | 0 | 1500 | 1 | one-shot | none |
| `MageOrc.HellfireMeteor.Windup.L5` | Windup (0) | L5 foley | orc arcane chant, hands raised | 500 | 0 | 1500 | 3 | one-shot | ducks own L2 -2 dB |
| `MageOrc.HellfireMeteor.Impact.L1` | Impact (1.5): MeteorCore spawn | L1 low sub | cast blast sub (0.6 total Shake) | 2000 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.HellfireMeteor.Impact.L2` | Impact (1.5) | L2 mid body | marker spawn crackle + core ignition | 2000 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `MageOrc.HellfireMeteor.Impact.L3` | Impact (1.5) | L3 high transient | ember sparks | 2000 | 0 | 250 | 3 | one-shot | none |
| `MageOrc.HellfireMeteor.Impact.L4` | Impact (1.5) | L4 tail | ember tail | 2000 | 0 | 1400 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `MageOrc.HellfireMeteor.Impact.L5` | Impact (1.5) | L5 foley | orc cast roar | 1950 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `MageOrc.HellfireMeteor.Whistle.L2` | Whistle (1.5): descent 2.5 s; one-shot | L2 mid body | meteor incoming whistle, pitch rising over 2.5 s | 2000 | 0 | 2500 | 3 | one-shot | none |
| `MageOrc.HellfireMeteor.Whistle.L3` | Whistle (1.5) | L3 high transient | rising air shriek | 2000 | 0 | 2500 | 2 | one-shot | none |
| `MageOrc.HellfireMeteor.Strike.L1` | Strike (4): STRIKE; MeteorImpact + 3 staggered Shake 0.25; each marked die loses 1 pip | L1 low sub | 4 impact booms at 0/125/250/375 ms | 4500 | 0 | 1200 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.HellfireMeteor.Strike.L2` | Strike (4) | L2 mid body | rock shock + fireball (volley) | 4500 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `MageOrc.HellfireMeteor.Strike.L3` | Strike (4) | L3 high transient | crater crack star | 4500 | 0 | 350 | 3 | one-shot | none |
| `MageOrc.HellfireMeteor.Strike.L4` | Strike (4) | L4 tail | crater crackle + lava tail | 4500 | 0 | 2800 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `MageOrc.HellfireMeteor.Hit.L1` | Hit (2.7) [break]: unverified reachable: only 3 hits before expiry (ambiguity 3); harness cadence for this ability differs | L1 low sub | dull core thump | 3200 | 0 | 250 | 3 | one-shot | ambience -3 dB 200 ms |
| `MageOrc.HellfireMeteor.Hit.L2` | Hit (2.7) [break] | L2 mid body | shard burst | 3200 | 0 | 200 | 3 | one-shot | none |
| `MageOrc.HellfireMeteor.Hit.L3` | Hit (2.7) [break] | L3 high transient | star tick | 3200 | 0 | 150 | 2 | one-shot | none |
| `MageOrc.HellfireMeteor.Break.L1` | Break (4.7) [break]: unreachable (expire at 4.0); suggested only | L1 low sub | white-hot core burst thump | 5200 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.HellfireMeteor.Break.L2` | Break (4.7) [break] | L2 mid body | core shatter, 10 shards | 5200 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `MageOrc.HellfireMeteor.Break.L3` | Break (4.7) [break] | L3 high transient | flash zing | 5200 | 0 | 350 | 3 | one-shot | none |
| `MageOrc.HellfireMeteor.Break.L4` | Break (4.7) [break] | L4 tail | tail | 5200 | 0 | 1500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |

### MageOrc.WarChant

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.WarChant.Windup.L1` | Windup (0) | L1 low sub | deep chant vocal swell | 500 | 0 | 1500 | 2 | one-shot | ambience -3 dB over the swell |
| `MageOrc.WarChant.Windup.L2` | Windup (0) | L2 mid body | cyan ring hum | 500 | 0 | 1500 | 2 | one-shot | none |
| `MageOrc.WarChant.Windup.L3` | Windup (0) | L3 high transient | rising spike chimes | 500 | 0 | 1500 | 1 | one-shot | none |
| `MageOrc.WarChant.Windup.L5` | Windup (0) | L5 foley | orc war-chant, low voices | 500 | 0 | 1500 | 3 | one-shot | ducks own L2 -2 dB |
| `MageOrc.WarChant.Impact.L1` | Impact (1.5): ERUPT Shake 0.4 + HitStop 4 f | L1 low sub | totem eruption sub slam | 2000 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.WarChant.Impact.L2` | Impact (1.5) | L2 mid body | stone totem rise + crack | 2000 | 0 | 700 | 4 | one-shot | -2 dB while any boss L1 plays |
| `MageOrc.WarChant.Impact.L3` | Impact (1.5) | L3 high transient | dust ring tick | 2000 | 0 | 250 | 3 | one-shot | none |
| `MageOrc.WarChant.Impact.L4` | Impact (1.5) | L4 tail | eruption tail | 2000 | 0 | 1400 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `MageOrc.WarChant.Impact.L5` | Impact (1.5) | L5 foley | orc fist-slam grunt | 1950 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `MageOrc.WarChant.Glyphs.L2` | Glyphs (1.5): glyph rise 0.5 s | L2 mid body | 5 glyph light-up tones, bottom to top over 0.5 s | 2000 | 0 | 500 | 3 | one-shot | none |
| `MageOrc.WarChant.Glyphs.L3` | Glyphs (1.5) | L3 high transient | rising chimes | 2000 | 0 | 500 | 2 | one-shot | none |
| `MageOrc.WarChant.ChantLoop.L2` | ChantLoop (1.5) | L2 mid body | chant vocal loop under the ward | 2000 | 0 | 8000 | 2 | loop in 300 ms / out 500 ms, 1 s chant (sway at 0.5 s); stops on break/expire | as L1 |
| `MageOrc.WarChant.ChantLoop.L3` | ChantLoop (1.5) | L3 high transient | cyan tether zing | 2000 | 0 | 8000 | 1 | loop in 300 ms / out 500 ms, 1 s chant (sway at 0.5 s); stops on break/expire | as L1 |
| `MageOrc.WarChant.Hit.L1` | Hit (2.7) [break]: x3 at 2.7/3.2/3.7 s | L1 low sub | dull totem thump | 3200 | 0 | 250 | 3 | one-shot | ambience -3 dB 200 ms |
| `MageOrc.WarChant.Hit.L2` | Hit (2.7) [break] | L2 mid body | wood-bone crack, top glyph goes dark | 3200 | 0 | 200 | 3 | one-shot | none |
| `MageOrc.WarChant.Hit.L3` | Hit (2.7) [break] | L3 high transient | white star tick | 3200 | 0 | 150 | 2 | one-shot | none |
| `MageOrc.WarChant.Break.L1` | Break (4.2) [break] | L1 low sub | heavy totem burst thump | 4700 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.WarChant.Break.L2` | Break (4.2) [break] | L2 mid body | 10 cyan shards + bone debris | 4700 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `MageOrc.WarChant.Break.L3` | Break (4.2) [break] | L3 high transient | violet arc zing | 4700 | 0 | 350 | 3 | one-shot | none |
| `MageOrc.WarChant.Break.L4` | Break (4.2) [break] | L4 tail | crack tail | 4700 | 0 | 1800 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `MageOrc.WarChant.Break.L5` | Break (4.2) [break] | L5 foley | orc stun groan (2 s stun) | 4700 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `MageOrc.WarChant.Expire.L2` | Expire (9.5) [expire] | L2 mid body | totem sinks into ground | 10000 | 0 | 500 | 2 | one-shot | none |
| `MageOrc.WarChant.Expire.L4` | Expire (9.5) [expire] | L4 tail | quiet sink tail | 10000 | 0 | 900 | 1 | one-shot | quiet; steal first |

### MageOrc.HexBarrier

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.HexBarrier.Windup.L1` | Windup (0) | L1 low sub | low violet rune hum | 500 | 0 | 1000 | 2 | one-shot | ambience -3 dB over the swell |
| `MageOrc.HexBarrier.Windup.L2` | Windup (0) | L2 mid body | rune ring grow | 500 | 0 | 1000 | 2 | one-shot | none |
| `MageOrc.HexBarrier.Windup.L3` | Windup (0) | L3 high transient | rising glass chimes | 500 | 0 | 1000 | 1 | one-shot | none |
| `MageOrc.HexBarrier.Windup.L5` | Windup (0) | L5 foley | orc incantation whisper | 500 | 0 | 1000 | 3 | one-shot | ducks own L2 -2 dB |
| `MageOrc.HexBarrier.Impact.L1` | Impact (1): Shake 0.15 + HitStop 3 f | L1 low sub | dome raise sub thump | 1500 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.HexBarrier.Impact.L2` | Impact (1) | L2 mid body | faceted dome rise + HitStop crunch | 1500 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `MageOrc.HexBarrier.Impact.L3` | Impact (1) | L3 high transient | glass sparkle | 1500 | 0 | 250 | 3 | one-shot | none |
| `MageOrc.HexBarrier.Impact.L4` | Impact (1) | L4 tail | dome reverb tail | 1500 | 0 | 1400 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `MageOrc.HexBarrier.Impact.L5` | Impact (1) | L5 foley | orc cast shout | 1450 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `MageOrc.HexBarrier.DomeLoop.L2` | DomeLoop (1) | L2 mid body | dome hum loop while the shield stands | 1500 | 0 | 25000 | 2 | loop in 200 ms / out 400 ms; ends when Shield <= 0 (damage-driven, hard cap 25 s) | as L1 |
| `MageOrc.HexBarrier.DomeLoop.L3` | DomeLoop (1) | L3 high transient | faint glass shimmer | 1500 | 0 | 25000 | 1 | loop in 200 ms / out 400 ms; ends when Shield <= 0 (damage-driven, hard cap 25 s) | as L1 |
| `MageOrc.HexBarrier.Shatter.L1` | Shatter (-): time damage-driven, unverified; Shake 0.3 + HitStop 5 f; ripple per hit = Hit-type tick | L1 low sub | dome shatter sub | - | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.HexBarrier.Shatter.L2` | Shatter (-) | L2 mid body | glass shatter, 12 triangle shards | - | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `MageOrc.HexBarrier.Shatter.L3` | Shatter (-) | L3 high transient | glass sparkle | - | 0 | 350 | 3 | one-shot | none |
| `MageOrc.HexBarrier.Shatter.L4` | Shatter (-) | L4 tail | glass fall tail | - | 0 | 1500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |

### MageOrc.Entrance

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.Entrance.RuneDraw.L2` | RuneDraw (0): rune draws 0-0.8 s | L2 mid body | rune circle draw whoosh | 0 | 0 | 800 | 3 | one-shot | none |
| `MageOrc.Entrance.RuneDraw.L3` | RuneDraw (0) | L3 high transient | arcane tick | 0 | 0 | 200 | 2 | one-shot | none |
| `MageOrc.Entrance.RuneDraw.L4` | RuneDraw (0) | L4 tail | dark reverb | 0 | 0 | 800 | 1 | one-shot | steal first |
| `MageOrc.Entrance.Roar.L1` | Roar (0.767): clip roar; Roar preset | L1 low sub | orc roar sub | 767 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.Entrance.Roar.L2` | Roar (0.767) | L2 mid body | orc roar, throaty | 767 | 0 | 1200 | 4 | one-shot | -2 dB while any boss L1 plays |
| `MageOrc.Entrance.Roar.L3` | Roar (0.767) | L3 high transient | high growl layer | 767 | 0 | 250 | 3 | one-shot | none |
| `MageOrc.Entrance.Roar.L4` | Roar (0.767) | L4 tail | roar tail | 767 | 0 | 1600 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `MageOrc.Entrance.Landing.L1` | Landing (1.7): VFX landing 1.7 vs clip land 0 (unverified which to follow) | L1 low sub | landing sub boom | 1700 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.Entrance.Landing.L2` | Landing (1.7) | L2 mid body | ring burst + 10 debris crack | 1700 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `MageOrc.Entrance.Landing.L3` | Landing (1.7) | L3 high transient | cyan shard sparkle | 1700 | 0 | 350 | 3 | one-shot | none |
| `MageOrc.Entrance.Landing.L4` | Landing (1.7) | L4 tail | landing tail | 1700 | 0 | 1800 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `MageOrc.Entrance.Blades.L2` | Blades (2): 2.0-2.5 s | L2 mid body | two violet roar blades sweep | 2000 | 0 | 500 | 3 | one-shot | none |
| `MageOrc.Entrance.Blades.L3` | Blades (2) | L3 high transient | air zing | 2000 | 0 | 200 | 2 | one-shot | none |

### MageOrc.Phase2

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.Phase2.Trigger.L1` | Trigger (0): slow-mo 0.3x 500 ms | L1 low sub | PhaseChange sub boom + freeze drop | 0 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.Phase2.Trigger.L2` | Trigger (0) | L2 mid body | violet thorn ring shock | 0 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `MageOrc.Phase2.Trigger.L3` | Trigger (0) | L3 high transient | glyph shimmer | 0 | 0 | 350 | 3 | one-shot | none |
| `MageOrc.Phase2.Trigger.L4` | Trigger (0) | L4 tail | slow-mo low-pass tail | 0 | 0 | 1500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `MageOrc.Phase2.Roar.L1` | Roar (0.95): clip roar 0.567 (~0.9-1.0 s real, estimate) | L1 low sub | chest roar sub | 950 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.Phase2.Roar.L2` | Roar (0.95) | L2 mid body | phase-2 orc roar | 950 | 0 | 1200 | 4 | one-shot | -2 dB while any boss L1 plays |
| `MageOrc.Phase2.Roar.L3` | Roar (0.95) | L3 high transient | scream layer | 950 | 0 | 250 | 3 | one-shot | none |
| `MageOrc.Phase2.Roar.L4` | Roar (0.95) | L4 tail | roar tail | 950 | 0 | 1800 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |

### MageOrc.Phase3

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.Phase3.Trigger.L1` | Trigger (0) | L1 low sub | PhaseChange sub boom + lava crack | 0 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.Phase3.Trigger.L2` | Trigger (0) | L2 mid body | violet+orange ring crack | 0 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `MageOrc.Phase3.Trigger.L3` | Trigger (0) | L3 high transient | diamond sparkle | 0 | 0 | 350 | 3 | one-shot | none |
| `MageOrc.Phase3.Trigger.L4` | Trigger (0) | L4 tail | lava crackle tail | 0 | 0 | 2000 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `MageOrc.Phase3.Stomp.L1` | Stomp (0.667) | L1 low sub | heavy stomp sub | 667 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.Phase3.Stomp.L2` | Stomp (0.667) | L2 mid body | stone stomp crack | 667 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `MageOrc.Phase3.Stomp.L3` | Stomp (0.667) | L3 high transient | dust tick | 667 | 0 | 250 | 3 | one-shot | none |
| `MageOrc.Phase3.Stomp.L4` | Stomp (0.667) | L4 tail | short tail | 667 | 0 | 1400 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `MageOrc.Phase3.Stomp.L5` | Stomp (0.667) | L5 foley | orc stomp grunt | 617 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `MageOrc.Phase3.Roar.L1` | Roar (0.867): clip roar 0.867 | L1 low sub | rage roar sub | 867 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.Phase3.Roar.L2` | Roar (0.867) | L2 mid body | rage roar | 867 | 0 | 1500 | 4 | one-shot | -2 dB while any boss L1 plays |
| `MageOrc.Phase3.Roar.L3` | Roar (0.867) | L3 high transient | scream | 867 | 0 | 250 | 3 | one-shot | none |
| `MageOrc.Phase3.Roar.L4` | Roar (0.867) | L4 tail | long tail | 867 | 0 | 2000 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |

### MageOrc.Stagger

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.Stagger.Hit.L2` | Hit (0.1) | L2 mid body | stagger recoil body hit | 100 | 0 | 200 | 3 | one-shot | none |
| `MageOrc.Stagger.Hit.L5` | Hit (0.1) | L5 foley | orc grunt of pain | 100 | 0 | 300 | 3 | one-shot | none |

### MageOrc.HoldChant

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.HoldChant.Loop.L2` | Loop (2.3) | L2 mid body | chant-hold sway breathing (sway at 0.5 s) | 2300 | 0 | 8000 | 2 | loop 1.0 s; gives up at 10 s; stops on break/expire | as L1 |

### MageOrc.HoldBarrier

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.HoldBarrier.Loop.L2` | Loop (1.8) | L2 mid body | barrier-hold breath (breath at 0.5 s) | 1800 | 0 | 23200 | 2 | loop 1.0 s; starts after the HexBarrier clip (~1.8 s); stops on Shield <= 0; cap 25 s | as L1 |

### MageOrc.Death

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `MageOrc.Death.Impact.L1` | Impact (0) | L1 low sub | BossDeath sub boom | 0 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.Death.Impact.L2` | Impact (0) | L2 mid body | violet shard shatter | 0 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `MageOrc.Death.Impact.L3` | Impact (0) | L3 high transient | cyan leak sparkle | 0 | 0 | 350 | 3 | one-shot | none |
| `MageOrc.Death.Impact.L4` | Impact (0) | L4 tail | low-pass tail | 0 | 0 | 2000 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `MageOrc.Death.Impact.L5` | Impact (0) | L5 foley | orc death cry | 0 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `MageOrc.Death.Burst.L2` | Burst (0.45): shock ring 0.45 | L2 mid body | body burst into diamonds/cubes/bone | 450 | 0 | 700 | 3 | one-shot | none |
| `MageOrc.Death.Burst.L3` | Burst (0.45) | L3 high transient | shock-ring zing | 450 | 0 | 200 | 2 | one-shot | none |
| `MageOrc.Death.Burst.L4` | Burst (0.45) | L4 tail | scorch rune tail | 450 | 0 | 2500 | 1 | one-shot | steal first |
| `MageOrc.Death.Collapse.L1` | Collapse (0.933) | L1 low sub | collapse thud (real ~1.5 s, estimate) | 933 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `MageOrc.Death.Collapse.L2` | Collapse (0.933) | L2 mid body | heavy body fall + bone rattle | 933 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `MageOrc.Death.Collapse.L3` | Collapse (0.933) | L3 high transient | dust ting | 933 | 0 | 350 | 3 | one-shot | none |
| `MageOrc.Death.Collapse.L4` | Collapse (0.933) | L4 tail | dust tail | 933 | 0 | 2500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |

## Layered plan: Crimson Knight

### CrimsonKnight.BladeRush

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.BladeRush.Windup.L1` | Windup (0) | L1 low sub | low blade-hum swell | 500 | 0 | 1000 | 2 | one-shot | ambience -3 dB over the swell |
| `CrimsonKnight.BladeRush.Windup.L2` | Windup (0) | L2 mid body | great-sword draw + armour creak | 500 | 0 | 1000 | 2 | one-shot | none |
| `CrimsonKnight.BladeRush.Windup.L3` | Windup (0) | L3 high transient | rising steel whine | 500 | 0 | 1000 | 1 | one-shot | none |
| `CrimsonKnight.BladeRush.Windup.L5` | Windup (0) | L5 foley | knight inhale, gauntlet grip | 500 | 0 | 1000 | 3 | one-shot | ducks own L2 -2 dB |
| `CrimsonKnight.BladeRush.Cleave.L2` | Cleave (0.57): cleave 0.57-1.03 | L2 mid body | sword cleave whoosh 0.57-1.03 s | 1070 | 0 | 460 | 3 | one-shot | none |
| `CrimsonKnight.BladeRush.Cleave.L3` | Cleave (0.57) | L3 high transient | air slice zing | 1070 | 0 | 200 | 2 | one-shot | none |
| `CrimsonKnight.BladeRush.Impact.L1` | Impact (1): Shake 0.45 + HitStop 3 f; sword tip path 0.6 s | L1 low sub | slash impact sub thump | 1500 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.BladeRush.Impact.L2` | Impact (1) | L2 mid body | steel strike + floor crack | 1500 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `CrimsonKnight.BladeRush.Impact.L3` | Impact (1) | L3 high transient | metal ring zing | 1500 | 0 | 250 | 3 | one-shot | none |
| `CrimsonKnight.BladeRush.Impact.L4` | Impact (1) | L4 tail | slash tail | 1500 | 0 | 900 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `CrimsonKnight.BladeRush.Impact.L5` | Impact (1) | L5 foley | knight lunge grunt | 1450 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `CrimsonKnight.BladeRush.Dash.L2` | Dash (1): dash 0.25 s, 6 afterimages 45 ms apart | L2 mid body | dash whoosh 1.0-1.25 s | 1500 | 0 | 250 | 3 | one-shot | none |
| `CrimsonKnight.BladeRush.Dash.L3` | Dash (1) | L3 high transient | speed lines air | 1500 | 0 | 200 | 2 | one-shot | none |
| `CrimsonKnight.BladeRush.Dash.L4` | Dash (1) | L4 tail | afterimage ghost whispers | 1500 | 0 | 300 | 1 | one-shot | steal first |
| `CrimsonKnight.BladeRush.Brake.L1` | Brake (1.25): BR_Brake RushImpact x0.5 | L1 low sub | skid thump | 1750 | 0 | 350 | 3 | one-shot | ambience -2 dB 150 ms |
| `CrimsonKnight.BladeRush.Brake.L2` | Brake (1.25) | L2 mid body | boot skid scrape + ring crack | 1750 | 0 | 500 | 3 | one-shot | none |
| `CrimsonKnight.BladeRush.Brake.L3` | Brake (1.25) | L3 high transient | dust puff | 1750 | 0 | 200 | 2 | one-shot | none |
| `CrimsonKnight.BladeRush.Brake.L4` | Brake (1.25) | L4 tail | crack tail | 1750 | 0 | 700 | 1 | one-shot | steal first |
| `CrimsonKnight.BladeRush.RowCut.L2` | RowCut (1): end bursts 1.0 and 1.2 | L2 mid body | row-cut zing line sweep 1.0-1.2 s | 1500 | 0 | 250 | 3 | one-shot | none |
| `CrimsonKnight.BladeRush.RowCut.L3` | RowCut (1) | L3 high transient | bright white flash zings per die | 1500 | 0 | 200 | 2 | one-shot | none |
| `CrimsonKnight.BladeRush.Padlocks.L1` | Padlocks (2): pop 0.18 s from cast+1.0 | L1 low sub | padlock thunk x5 | 2500 | 0 | 350 | 3 | one-shot | ambience -2 dB 150 ms |
| `CrimsonKnight.BladeRush.Padlocks.L2` | Padlocks (2) | L2 mid body | padlock + chain clanks on 5 dice | 2500 | 0 | 500 | 3 | one-shot | none |
| `CrimsonKnight.BladeRush.Padlocks.L3` | Padlocks (2) | L3 high transient | chain rattle tick | 2500 | 0 | 200 | 2 | one-shot | none |
| `CrimsonKnight.BladeRush.Padlocks.L4` | Padlocks (2) | L4 tail | chain tail | 2500 | 0 | 800 | 1 | one-shot | steal first |
| `CrimsonKnight.BladeRush.Release.L2` | Release (5) [expire]: silence ends 5.0; VFX lasts to 6.2 (unverified, ambiguity 4) | L2 mid body | padlock release click-clank | 5500 | 0 | 500 | 2 | one-shot | none |
| `CrimsonKnight.BladeRush.Release.L3` | Release (5) [expire] | L3 high transient | chain fall tick | 5500 | 0 | 200 | 1 | one-shot | none |

### CrimsonKnight.ShadowRanks

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.ShadowRanks.Windup.L1` | Windup (0) | L1 low sub | dark sub swell | 500 | 0 | 1000 | 2 | one-shot | ambience -3 dB over the swell |
| `CrimsonKnight.ShadowRanks.Windup.L2` | Windup (0) | L2 mid body | shadow whisper rise + sword creak | 500 | 0 | 1000 | 2 | one-shot | none |
| `CrimsonKnight.ShadowRanks.Windup.L3` | Windup (0) | L3 high transient | ghost whisper hiss | 500 | 0 | 1000 | 1 | one-shot | none |
| `CrimsonKnight.ShadowRanks.Windup.L4` | Windup (0) | L4 tail | dark ambience bed | 500 | 0 | 1000 | 1 | one-shot | none |
| `CrimsonKnight.ShadowRanks.Windup.L5` | Windup (0) | L5 foley | knight breath, low incantation | 500 | 0 | 1000 | 3 | one-shot | ducks own L2 -2 dB |
| `CrimsonKnight.ShadowRanks.Impact.L1` | Impact (1): SR_Plant Shake 0.3 + HitStop 4 f | L1 low sub | sword-plant thud | 1500 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.ShadowRanks.Impact.L2` | Impact (1) | L2 mid body | sword plant steel ring + 12 spikes | 1500 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `CrimsonKnight.ShadowRanks.Impact.L3` | Impact (1) | L3 high transient | crack web tick | 1500 | 0 | 250 | 3 | one-shot | none |
| `CrimsonKnight.ShadowRanks.Impact.L4` | Impact (1) | L4 tail | dark tail | 1500 | 0 | 1500 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `CrimsonKnight.ShadowRanks.Impact.L5` | Impact (1) | L5 foley | knight plant grunt | 1450 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `CrimsonKnight.ShadowRanks.ShadowRise.L2` | ShadowRise (1): clone walks out 1.8 s | L2 mid body | shadow knight rise, ghostly steps | 1500 | 0 | 1800 | 3 | one-shot | none |
| `CrimsonKnight.ShadowRanks.ShadowRise.L3` | ShadowRise (1) | L3 high transient | ribbon whoosh | 1500 | 0 | 800 | 2 | one-shot | none |
| `CrimsonKnight.ShadowRanks.ShadowRise.L4` | ShadowRise (1) | L4 tail | dark ambient swell | 1500 | 0 | 1800 | 1 | one-shot | steal first |

### CrimsonKnight.ParryStance

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.ParryStance.Windup.L1` | Windup (0): first ParryStance also carries the Phase 2 moment (see Phase2) | L1 low sub | low gold hum swell | 500 | 0 | 1000 | 2 | one-shot | ambience -3 dB over the swell |
| `CrimsonKnight.ParryStance.Windup.L2` | Windup (0) | L2 mid body | armour settle + sword raise | 500 | 0 | 1000 | 2 | one-shot | none |
| `CrimsonKnight.ParryStance.Windup.L3` | Windup (0) | L3 high transient | rising gold chime | 500 | 0 | 1000 | 1 | one-shot | none |
| `CrimsonKnight.ParryStance.Windup.L5` | Windup (0) | L5 foley | knight stance exhale | 500 | 0 | 1000 | 3 | one-shot | ducks own L2 -2 dB |
| `CrimsonKnight.ParryStance.Impact.L1` | Impact (1): PS_Plant Shake 0.3 + HitStop 4 f | L1 low sub | sword plant thud | 1500 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.ParryStance.Impact.L2` | Impact (1) | L2 mid body | steel stance + gold shock ring | 1500 | 0 | 600 | 4 | one-shot | -2 dB while any boss L1 plays |
| `CrimsonKnight.ParryStance.Impact.L3` | Impact (1) | L3 high transient | 8-point star chime | 1500 | 0 | 250 | 3 | one-shot | none |
| `CrimsonKnight.ParryStance.Impact.L4` | Impact (1) | L4 tail | plant tail | 1500 | 0 | 1200 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `CrimsonKnight.ParryStance.Impact.L5` | Impact (1) | L5 foley | knight guard shout | 1450 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `CrimsonKnight.ParryStance.GuardLoop.L2` | GuardLoop (1) | L2 mid body | gold guard hum, 1 Hz pulse | 1500 | 0 | 6000 | 2 | loop in 150 ms / out 300 ms, 1 s pulse; ParryHold idle; cap 8 s | as L1 |
| `CrimsonKnight.ParryStance.GuardLoop.L3` | GuardLoop (1) | L3 high transient | faint gold shimmer | 1500 | 0 | 6000 | 1 | loop in 150 ms / out 300 ms, 1 s pulse; ParryHold idle; cap 8 s | as L1 |
| `CrimsonKnight.ParryStance.Parry.L1` | Parry (-): damage-driven, up to 4x, >= 0.4 s apart; ParryRecoil clip 0.4 s; times unverified | L1 low sub | parry clang sub (ParryFreeze) | - | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.ParryStance.Parry.L2` | Parry (-) | L2 mid body | steel parry clang + band spikes | - | 0 | 400 | 4 | one-shot | -2 dB under L1 |
| `CrimsonKnight.ParryStance.Parry.L3` | Parry (-) | L3 high transient | bright clang zing | - | 0 | 350 | 3 | one-shot | none |
| `CrimsonKnight.ParryStance.Parry.L4` | Parry (-) | L4 tail | clang ring tail | - | 0 | 1200 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `CrimsonKnight.ParryStance.Parry.L5` | Parry (-) | L5 foley | knight parry grunt | - | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `CrimsonKnight.ParryStance.Counter.L2` | Counter (-): after each parry; PS_Counter Shake 0.2 | L2 mid body | gold crescents fly to each silenced die (0.28 s, 0.06 s apart, max 3) | - | 0 | 400 | 3 | one-shot | none |
| `CrimsonKnight.ParryStance.Counter.L3` | Counter (-) | L3 high transient | gold ting per hit | - | 0 | 200 | 2 | one-shot | none |
| `CrimsonKnight.ParryStance.Hit.L1` | Hit (2.2) [break]: x3 at 2.2/2.7/3.2 s | L1 low sub | dull sword thump | 2700 | 0 | 250 | 3 | one-shot | ambience -3 dB 200 ms |
| `CrimsonKnight.ParryStance.Hit.L2` | Hit (2.2) [break] | L2 mid body | blade crack tick | 2700 | 0 | 200 | 3 | one-shot | none |
| `CrimsonKnight.ParryStance.Hit.L3` | Hit (2.2) [break] | L3 high transient | white star + gold burst tick | 2700 | 0 | 150 | 2 | one-shot | none |
| `CrimsonKnight.ParryStance.Break.L1` | Break (3.7) [break] | L1 low sub | guard-break sub thump x2 (PS_Break fires twice) | 4200 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.ParryStance.Break.L2` | Break (3.7) [break] | L2 mid body | dome shatter + sword finish crack | 4200 | 0 | 900 | 4 | one-shot | -2 dB under L1 |
| `CrimsonKnight.ParryStance.Break.L3` | Break (3.7) [break] | L3 high transient | gold shard sparkle + 3 stun star twinkles | 4200 | 0 | 1500 | 3 | one-shot | none |
| `CrimsonKnight.ParryStance.Break.L4` | Break (3.7) [break] | L4 tail | shatter tail | 4200 | 0 | 1800 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `CrimsonKnight.ParryStance.Break.L5` | Break (3.7) [break] | L5 foley | knight stun groan (2 s) | 4200 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `CrimsonKnight.ParryStance.Expire.L2` | Expire (7) [expire]: no Feel | L2 mid body | dome fade, sword plant hum out | 7500 | 0 | 300 | 2 | one-shot | none |
| `CrimsonKnight.ParryStance.Expire.L4` | Expire (7) [expire] | L4 tail | quiet fade | 7500 | 0 | 900 | 1 | one-shot | quiet; steal first |

### CrimsonKnight.VowMark

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.VowMark.Windup.L1` | Windup (0): first VowMark also carries the Phase 3 moment (see Phase3) | L1 low sub | ominous low drone swell | 500 | 0 | 1200 | 2 | one-shot | ambience -3 dB over the swell |
| `CrimsonKnight.VowMark.Windup.L2` | Windup (0) | L2 mid body | blade-tip ring hum | 500 | 0 | 1200 | 2 | one-shot | none |
| `CrimsonKnight.VowMark.Windup.L3` | Windup (0) | L3 high transient | red diamond gather chime | 500 | 0 | 1200 | 1 | one-shot | none |
| `CrimsonKnight.VowMark.Windup.L5` | Windup (0) | L5 foley | knight vow whisper | 500 | 0 | 1200 | 3 | one-shot | ducks own L2 -2 dB |
| `CrimsonKnight.VowMark.Impact.L1` | Impact (1.2): VM_Plant Shake 0.3 + HitStop 4 f | L1 low sub | sword plant thud | 1700 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.VowMark.Impact.L2` | Impact (1.2) | L2 mid body | blade plant steel ring | 1700 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `CrimsonKnight.VowMark.Impact.L3` | Impact (1.2) | L3 high transient | thread release zing | 1700 | 0 | 250 | 3 | one-shot | none |
| `CrimsonKnight.VowMark.Impact.L4` | Impact (1.2) | L4 tail | plant tail | 1700 | 0 | 1200 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `CrimsonKnight.VowMark.Impact.L5` | Impact (1.2) | L5 foley | knight vow shout | 1650 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `CrimsonKnight.VowMark.Threads.L2` | Threads (1.2): threads travel 0.25 s | L2 mid body | 7 red threads whoosh blade tip -> die | 1700 | 0 | 250 | 3 | one-shot | none |
| `CrimsonKnight.VowMark.Threads.L3` | Threads (1.2) | L3 high transient | thread zing | 1700 | 0 | 250 | 2 | one-shot | none |
| `CrimsonKnight.VowMark.Stamp.L1` | Stamp (1.45): VM_Stamp Shake 0.25 + HitStop 4 f | L1 low sub | stamp clank thump | 1950 | 0 | 350 | 3 | one-shot | ambience -2 dB 150 ms |
| `CrimsonKnight.VowMark.Stamp.L2` | Stamp (1.45) | L2 mid body | crossed-chain stamp clank | 1950 | 0 | 300 | 3 | one-shot | none |
| `CrimsonKnight.VowMark.Stamp.L3` | Stamp (1.45) | L3 high transient | 12-point burst tick | 1950 | 0 | 200 | 2 | one-shot | none |
| `CrimsonKnight.VowMark.Stamp.L4` | Stamp (1.45) | L4 tail | chain fade tail | 1950 | 0 | 900 | 1 | one-shot | steal first |
| `CrimsonKnight.VowMark.SealLoop.L2` | SealLoop (1.2) | L2 mid body | seal hum, 1 Hz pulse; rising glint tone in last 2 s (6.2-8.2) | 1700 | 0 | 7000 | 2 | loop in 150 ms / out 300 ms; glint rise automated from 6.2 s; ends at break or strike | as L1 |
| `CrimsonKnight.VowMark.SealLoop.L3` | SealLoop (1.2) | L3 high transient | rising glint (last 2 s) | 1700 | 0 | 7000 | 1 | loop in 150 ms / out 300 ms; glint rise automated from 6.2 s; ends at break or strike | as L1 |
| `CrimsonKnight.VowMark.Hit.L1` | Hit (2.4) [break]: x3 at 2.4/2.9/3.4 s | L1 low sub | dull seal thump | 2900 | 0 | 250 | 3 | one-shot | ambience -3 dB 200 ms |
| `CrimsonKnight.VowMark.Hit.L2` | Hit (2.4) [break] | L2 mid body | crystal seal crack | 2900 | 0 | 200 | 3 | one-shot | none |
| `CrimsonKnight.VowMark.Hit.L3` | Hit (2.4) [break] | L3 high transient | link tick | 2900 | 0 | 150 | 2 | one-shot | none |
| `CrimsonKnight.VowMark.Break.L1` | Break (3.9) [break] | L1 low sub | seal break thump | 4400 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.VowMark.Break.L2` | Break (3.9) [break] | L2 mid body | chain snap + 14 shards | 4400 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `CrimsonKnight.VowMark.Break.L3` | Break (3.9) [break] | L3 high transient | red petal sparkle | 4400 | 0 | 350 | 3 | one-shot | none |
| `CrimsonKnight.VowMark.Break.L4` | Break (3.9) [break] | L4 tail | break tail | 4400 | 0 | 1400 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `CrimsonKnight.VowMark.Break.L5` | Break (3.9) [break] | L5 foley | knight stagger grunt (Stagger clip) | 4400 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `CrimsonKnight.VowMark.BladeFall.L2` | BladeFall (8.2) [expire]: strike record 8.2 (blade falls 0.1, lands at +0.4) | L2 mid body | crystal blade fall whoosh | 8700 | 0 | 400 | 3 | one-shot | none |
| `CrimsonKnight.VowMark.BladeFall.L3` | BladeFall (8.2) [expire] | L3 high transient | rising whistle | 8700 | 0 | 400 | 2 | one-shot | none |
| `CrimsonKnight.VowMark.Strike.L1` | Strike (8.6) [expire]: die loses 2 pips; Shake 0.5 + HitStop 5 f | L1 low sub | strike impact sub (VM_Strike) | 9100 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.VowMark.Strike.L2` | Strike (8.6) [expire] | L2 mid body | crystal blade crash + 2 cubes | 9100 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `CrimsonKnight.VowMark.Strike.L3` | Strike (8.6) [expire] | L3 high transient | 12-point burst zing | 9100 | 0 | 350 | 3 | one-shot | none |
| `CrimsonKnight.VowMark.Strike.L4` | Strike (8.6) [expire] | L4 tail | crimson tail | 9100 | 0 | 1500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |

### CrimsonKnight.CrimsonFury

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.CrimsonFury.Windup.L1` | Windup (0) | L1 low sub | fire-gathering low roar | 500 | 0 | 1000 | 2 | one-shot | ambience -3 dB over the swell |
| `CrimsonKnight.CrimsonFury.Windup.L2` | Windup (0) | L2 mid body | flame tongues ramp | 500 | 0 | 1000 | 2 | one-shot | none |
| `CrimsonKnight.CrimsonFury.Windup.L3` | Windup (0) | L3 high transient | rising ember hiss | 500 | 0 | 1000 | 1 | one-shot | none |
| `CrimsonKnight.CrimsonFury.Windup.L5` | Windup (0) | L5 foley | knight battle cry build | 500 | 0 | 1000 | 3 | one-shot | ducks own L2 -2 dB |
| `CrimsonKnight.CrimsonFury.Impact.L1` | Impact (1): CF_Slam Shake 0.5 + HitStop 5 f | L1 low sub | sword slam sub thump | 1500 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.CrimsonFury.Impact.L2` | Impact (1) | L2 mid body | slam crack, hex crack web + 3 crescents | 1500 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `CrimsonKnight.CrimsonFury.Impact.L3` | Impact (1) | L3 high transient | flame burst tick | 1500 | 0 | 250 | 3 | one-shot | none |
| `CrimsonKnight.CrimsonFury.Impact.L4` | Impact (1) | L4 tail | slam tail | 1500 | 0 | 1400 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `CrimsonKnight.CrimsonFury.Impact.L5` | Impact (1) | L5 foley | knight fury roar | 1450 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |
| `CrimsonKnight.CrimsonFury.AuraLoop.L2` | AuraLoop (1) | L2 mid body | fire-aura loop on the boss | 1500 | 0 | 6000 | 2 | loop in 200 ms / out 400 ms, 6 s | as L1 |
| `CrimsonKnight.CrimsonFury.AuraLoop.L3` | AuraLoop (1) | L3 high transient | haste whoosh on enemies (up to 8) | 1500 | 0 | 6000 | 1 | loop in 200 ms / out 400 ms, 6 s | as L1 |

### CrimsonKnight.Entrance

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.Entrance.Spawn.L1` | Spawn (0): Shake 0.15; pillar 0-0.75 s | L1 low sub | spawn sub pulse | 0 | 0 | 400 | 4 | one-shot | ambience -3 dB 200 ms |
| `CrimsonKnight.Entrance.Spawn.L2` | Spawn (0) | L2 mid body | light pillar rise whoosh | 0 | 0 | 750 | 3 | one-shot | none |
| `CrimsonKnight.Entrance.Spawn.L3` | Spawn (0) | L3 high transient | ring zing | 0 | 0 | 200 | 2 | one-shot | none |
| `CrimsonKnight.Entrance.Land.L1` | Land (0.7): Shake 0.6 + HitStop 5 f; clip roar 0.767 | L1 low sub | Entrance sub thump | 700 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.Entrance.Land.L2` | Land (0.7) | L2 mid body | plate landing + ring burst + 5 spikes | 700 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `CrimsonKnight.Entrance.Land.L3` | Land (0.7) | L3 high transient | crack star tick | 700 | 0 | 350 | 3 | one-shot | none |
| `CrimsonKnight.Entrance.Land.L4` | Land (0.7) | L4 tail | landing tail | 700 | 0 | 1600 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `CrimsonKnight.Entrance.Land.L5` | Land (0.7) | L5 foley | knight landing grunt | 700 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |

### CrimsonKnight.Phase2

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.Phase2.Trigger.L1` | Trigger (0): fires at the first ParryStance windup; clip Phase2 roar 0.567 is separate | L1 low sub | PhaseChange sub boom (at ParryStance windup) | 0 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.Phase2.Trigger.L2` | Trigger (0) | L2 mid body | double ring + zig-zag crack | 0 | 0 | 1000 | 4 | one-shot | -2 dB under L1 |
| `CrimsonKnight.Phase2.Trigger.L3` | Trigger (0) | L3 high transient | gold sparkle | 0 | 0 | 350 | 3 | one-shot | none |
| `CrimsonKnight.Phase2.Trigger.L4` | Trigger (0) | L4 tail | wash tail @2000 (6 s wash) | 0 | 0 | 1500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `CrimsonKnight.Phase2.Trigger.L5` | Trigger (0) | L5 foley | knight roar | 0 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `CrimsonKnight.Phase2.Riser.L2` | Riser (0): clip roar at 0.567 | L2 mid body | gold shimmer riser | 0 | 0 | 500 | 2 | one-shot | none |
| `CrimsonKnight.Phase2.Riser.L3` | Riser (0) | L3 high transient | high riser | 0 | 0 | 567 | 1 | one-shot | none |

### CrimsonKnight.Phase3

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.Phase3.Trigger.L1` | Trigger (0): fires at the first VowMark windup; clip Phase3 stomp 0.667 / roar 0.867 | L1 low sub | PhaseChange sub boom (at VowMark windup) | 0 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.Phase3.Trigger.L2` | Trigger (0) | L2 mid body | branching crack network + 4 crescent ripples | 0 | 0 | 1500 | 4 | one-shot | -2 dB under L1 |
| `CrimsonKnight.Phase3.Trigger.L3` | Trigger (0) | L3 high transient | crimson sparkle | 0 | 0 | 350 | 3 | one-shot | none |
| `CrimsonKnight.Phase3.Trigger.L4` | Trigger (0) | L4 tail | 9 s wash tail | 0 | 0 | 3000 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `CrimsonKnight.Phase3.Trigger.L5` | Trigger (0) | L5 foley | knight rage roar | 0 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `CrimsonKnight.Phase3.Stomp.L1` | Stomp (0.667): clip stomp | L1 low sub | heavy stomp sub | 667 | 0 | 600 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.Phase3.Stomp.L2` | Stomp (0.667) | L2 mid body | plate stomp crack | 667 | 0 | 450 | 4 | one-shot | -2 dB while any boss L1 plays |
| `CrimsonKnight.Phase3.Stomp.L3` | Stomp (0.667) | L3 high transient | dust tick | 667 | 0 | 250 | 3 | one-shot | none |
| `CrimsonKnight.Phase3.Stomp.L4` | Stomp (0.667) | L4 tail | short tail | 667 | 0 | 1400 | 2 | one-shot | sidechain -3 dB under own L1 for 150 ms |
| `CrimsonKnight.Phase3.Stomp.L5` | Stomp (0.667) | L5 foley | knight stomp grunt | 617 | -50 | 500 | 3 | one-shot | ducks own L4 -3 dB |

### CrimsonKnight.Stagger

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.Stagger.Hit.L2` | Hit (0.1): OathSeal break only | L2 mid body | stagger recoil body hit | 100 | 0 | 200 | 3 | one-shot | none |
| `CrimsonKnight.Stagger.Hit.L5` | Hit (0.1) | L5 foley | knight grunt of pain | 100 | 0 | 300 | 3 | one-shot | none |

### CrimsonKnight.ParryBreak

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.ParryBreak.Hit.L1` | Hit (0.133): ParrySword break; clip 2.0 s | L1 low sub | guard-break recoil thump | 133 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.ParryBreak.Hit.L2` | Hit (0.133) | L2 mid body | metal sword break clank | 133 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `CrimsonKnight.ParryBreak.Hit.L3` | Hit (0.133) | L3 high transient | spark tick | 133 | 0 | 350 | 3 | one-shot | none |
| `CrimsonKnight.ParryBreak.Hit.L4` | Hit (0.133) | L4 tail | tail | 133 | 0 | 1500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `CrimsonKnight.ParryBreak.Hit.L5` | Hit (0.133) | L5 foley | knight groan (2 s clip) | 133 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |

### CrimsonKnight.ParryRecoil

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.ParryRecoil.Hit.L2` | Hit (0.067): clip 0.4 s; one per reflect | L2 mid body | armour recoil clank | 67 | 0 | 200 | 3 | one-shot | none |
| `CrimsonKnight.ParryRecoil.Hit.L5` | Hit (0.067) | L5 foley | knight grunt | 67 | 0 | 300 | 3 | one-shot | none |

### CrimsonKnight.HoldParry

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.HoldParry.Loop.L2` | Loop (1.8) | L2 mid body | ParryHold sword sway (sway at 0.5 s) | 1800 | 0 | 6200 | 2 | loop 1.0 s; replaced by ParryRecoil on each reflect, then resumes; cap 8 s | as L1 |

### CrimsonKnight.Death

| id | beat (t s) | layer | character (suggested) | press_ms | rel_ms | dur_ms | prio | loop | ducking |
|---|---|---|---|---|---|---|---|---|---|
| `CrimsonKnight.Death.Impact.L1` | Impact (0) | L1 low sub | BossDeath sub boom | 0 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.Death.Impact.L2` | Impact (0) | L2 mid body | red 12-point burst + shard shatter | 0 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `CrimsonKnight.Death.Impact.L3` | Impact (0) | L3 high transient | gold sliver sparkle | 0 | 0 | 350 | 3 | one-shot | none |
| `CrimsonKnight.Death.Impact.L4` | Impact (0) | L4 tail | low-pass tail | 0 | 0 | 2000 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `CrimsonKnight.Death.Impact.L5` | Impact (0) | L5 foley | knight death cry | 0 | 0 | 600 | 3 | one-shot | ducks own L4 -3 dB |
| `CrimsonKnight.Death.Collapse.L1` | Collapse (0.933) | L1 low sub | collapse thud (real ~1.5 s, estimate) | 933 | 0 | 700 | 5 | one-shot | music+ambience -6 dB (atk 80 ms, rel 700 ms); other boss L1/L2 -4 dB for 150 ms |
| `CrimsonKnight.Death.Collapse.L2` | Collapse (0.933) | L2 mid body | armour clatter + body fall | 933 | 0 | 600 | 4 | one-shot | -2 dB under L1 |
| `CrimsonKnight.Death.Collapse.L3` | Collapse (0.933) | L3 high transient | dust ting | 933 | 0 | 350 | 3 | one-shot | none |
| `CrimsonKnight.Death.Collapse.L4` | Collapse (0.933) | L4 tail | tail | 933 | 0 | 2500 | 2 | one-shot | sidechain -3 dB under L1 150 ms |
| `CrimsonKnight.Death.Sword.L2` | Sword (0.5): sword fades in 0.5-0.8 s, out 2.6-3.0 s | L2 mid body | planted greatsword rings in | 500 | 0 | 700 | 3 | one-shot | none |
| `CrimsonKnight.Death.Sword.L3` | Sword (0.5) | L3 high transient | gold shimmer | 500 | 0 | 1200 | 2 | one-shot | none |
| `CrimsonKnight.Death.Sword.L4` | Sword (0.5) | L4 tail | fade tail | 500 | 0 | 1600 | 1 | one-shot | steal first |


# Global sound plan

All values are **suggested** unless marked from code.

## Boss voice and roar set (per boss)

Clip event times are from code (`BossClipData`); sounds and lengths are suggested. Three variants of hurt and roar per boss to avoid repetition.

| id | moment | boss | trigger / clip time (s) | character (suggested) | dur_ms | prio |
|---|---|---|---|---|---|---|
| `KingAnt.Voice.Hurt` | Stagger clip `hit` | King Ant | 0.1 (clip 1.2 s) | short raspy chitin hiss-yelp | 500 | 3 |
| `KingAnt.Voice.Entrance` | Entrance land | King Ant | 0 (clip 1.5 s) | landing grunt + wing downdraft | 900 | 4 |
| `KingAnt.Voice.Roar` | Entrance roar | King Ant | 0.767 (VFX ring 1.6) | huge insect-throat roar + wing buzz | 1400 | 4 |
| `KingAnt.Voice.Phase2Riser` / `Phase2Roar` | Phase2 | King Ant | roar 0.533 (clip 1.6 s) | rising swarm riser into an angrier roar | 1000 / 1500 | 4 |
| `KingAnt.Voice.Phase3Riser` / `Phase3Roar` | Phase3 | King Ant | stomp 0.667, roar 0.833 (clip 2.0 s) | deep rage roar, distorted | 1200 / 2000 | 4 |
| `KingAnt.Voice.Death` | Death | King Ant | collapse 0.9 (clip 2.0 s) | wailing shriek fading to a gurgle | 2000 | 4 |
| `MageOrc.Voice.Hurt` | Stagger clip `hit` | Mage Orc | 0.1 (clip 1.2 s) | gruff pained grunt | 500 | 3 |
| `MageOrc.Voice.Entrance` | Entrance | Mage Orc | 0 and 1.7 (VFX landing) | incantation whisper, landing grunt | 1000 | 4 |
| `MageOrc.Voice.Roar` | Entrance roar | Mage Orc | 0.767 (clip 1.5 s) | throaty orc roar + arcane echo | 1400 | 4 |
| `MageOrc.Voice.Phase2Riser` / `Phase2Roar` | Phase2 | Mage Orc | roar 0.567 (clip 1.6 s) | rising chant riser into a roar | 1000 / 1500 | 4 |
| `MageOrc.Voice.Phase3Riser` / `Phase3Roar` | Phase3 | Mage Orc | stomp 0.667, roar 0.867 (clip 2.0 s) | deep rage roar with lava crackle | 1200 / 2000 | 4 |
| `MageOrc.Voice.Death` | Death | Mage Orc | collapse 0.933 (clip 1.6 s) | broken cry fading to a wheeze | 1600 | 4 |
| `CrimsonKnight.Voice.Hurt` | Stagger 0.1 / ParryRecoil 0.067 / ParryBreak 0.133 | Crimson Knight | 0.1 / 0.067 / 0.133 | armoured grunt through a helm | 400 | 3 |
| `CrimsonKnight.Voice.Entrance` | Entrance land | Crimson Knight | 0.7 (VFX land) | plate landing + battle shout | 900 | 4 |
| `CrimsonKnight.Voice.Roar` | Entrance roar | Crimson Knight | 0.767 (clip 1.5 s) | helmeted knightly shout | 1200 | 4 |
| `CrimsonKnight.Voice.Phase2Riser` / `Phase2Roar` | Phase2 clip | Crimson Knight | roar 0.567 (clip 1.6 s; Feel at ParryStance windup) | stance exhale riser into a roar | 800 / 1400 | 4 |
| `CrimsonKnight.Voice.Phase3Riser` / `Phase3Roar` | Phase3 clip | Crimson Knight | stomp 0.667, roar 0.867 (clip 2.0 s) | rage shout, distorted | 1200 / 2000 | 4 |
| `CrimsonKnight.Voice.Death` | Death | Crimson Knight | collapse 0.933 (clip 1.6 s) | dying shout, armour clatter | 1600 | 4 |

## Footsteps

| item | value | status |
|---|---|---|
| stride | 3.001 studs of path per walk cycle for King Ant, Mage Orc and Crimson Knight (`BossWalkData/*.luau` `Stride`), scaled by the arena factor (`BossWalk.Stride`) | from code |
| cycle length | King Ant 40 frames, Mage Orc 44, Crimson Knight 36 (`Frames`); frame rate and walk speed not read | frames from code, seconds unverified |
| step cadence | two steps per cycle (Foot_L / Foot_R joints): one footstep every ~1.5 studs of travel; step interval = 1.5 / boss speed in studs/s | derived, speed unverified |
| contact frames | frame where each foot is lowest: not analysed | unverified |
| surfaces | rift dungeon stone and dirt; one set per boss, no surface switching | suggested |
| layers per step | L1 heavy thud (prio 3, 250 ms), L2 stone/dust scuff (prio 2, 200 ms), L5 material foley (prio 2, 150 ms): King Ant chitin leg click, Mage Orc robe + boot, Crimson Knight plate clank; alternate L/R, 3 round-robin variants | suggested |
| ids | `KingAnt.Foot.Step.L1` / `.L2` / `.L5` (same for `MageOrc`, `CrimsonKnight`) | suggested |
| mix | -18 dBFS peak, never louder than an ability L1, -3 dB while any boss L1 plays | suggested |

## Entrance and death stingers

| id | when | character | dur_ms | prio |
|---|---|---|---|---|
| `Boss.Stinger.Entrance.L1` | boss spawn (Entrance t = 0) | deep sub drop + low brass hit | 1800 | 5 |
| `Boss.Stinger.Entrance.L3` | at the roar event (0.767 s) | rising choir/string stab, one key per boss | 1500 | 3 |
| `Boss.Stinger.Death.L1` | kill record t = 0 (slow-mo 0.3x for 800 ms) | low-passed boom dropping in pitch | 2500 | 5 |
| `Boss.Stinger.Death.L4` | from 0.9 s | fading chord + gold/coin shimmer | 4000 | 2 |

Death note: the model stays clip length + 0.5 s (King Ant 2.5 s, Mage Orc and Crimson Knight 2.1 s), then is removed. The King Ant gold pile lasts to 5.0 s (1.8 + 3.2). The 0.2 s freeze and 0.3x slow-mo delay the clip `collapse` event in real time (estimate ~1.5 s, unverified).

## Phase-change risers

`Boss.Phase2.Riser.L1..L3` and `Boss.Phase3.Riser.L1..L3`: sub swell (L1), rising noise/strings (L2), high shimmer (L3). Length from the phase clip: Phase2 clip 1.6 s gives a 1000 ms riser, Phase3 clip 2.0 s gives 1200 ms, each peaking at the clip roar (Phase2 0.533 / 0.567 s, Phase3 0.833 / 0.867 s), then a 1500-2000 ms tail. The trigger runs a 0.25 s freeze and 0.3x slow-mo (500 ms), so the roar lands about 0.9-1.0 s after the trigger in real time (estimate, unverified): start the riser at the trigger. Crimson Knight's phase Feel fires at the first ParryStance / VowMark windup, not at the clip, so start its riser there. Priority 4; ducks music -6 dB through the tail.

## UI-safe mix rules

| rule | value (suggested) |
|---|---|
| UI sounds | peak -9 dBFS (reference) |
| boss L1 impact peak | -12 dBFS (3 dB under UI); L2 -14, L3 -16, L4 -20, L5 voice -13 |
| boss loops (aura, ward, hold) | -22 dBFS peak, never above -18 dBFS short-term |
| boss one-shots vs UI | never louder than UI: the `Boss` bus has a -12 dBFS ceiling limiter |
| music + ambience under boss L1 | duck -6 dB, 80 ms attack, 700 ms release (-3 dB for Hit-type events) |
| max voices per boss | 10 total, max 3 loops, max 2 L1 at once; steal by priority, then oldest |
| global cap | 24 boss voices across all bosses; UI voices are never stolen by boss voices |
| rate limit, same event id | min gap 80 ms (object Hit events are 0.5 s apart by design) |
| rate limit, any boss L1 | min gap 40 ms per boss |
| 3 bosses at once | in any 100 ms window the 2 highest-priority L1 play at full level; a third plays -4 dB and drops its L3; all share the `Boss` bus limiter (-3 dBTP) |
| loops | one loop per (boss, ability); a new cast of the same ability crossfades 150 ms |
| Reduced Motion / Screen Shake off | shorten L1 and L4 by 30% and cut sub below 40 Hz (matches the Feel gate) |

## File naming and folder layout

- File: `boss_<boss>_<ability>_<beat>_l<layer>_v<variant>.ogg`, lowercase, e.g. `boss_kingant_winggale_impact_l1_v01.ogg`. 48 kHz; mono for 3D one-shots, stereo for L4 tails and ambience. Variants v01..v03 for Hit, Impact and footsteps.
- Folders: `Assets/Audio/Bosses/<Boss>/<Ability>/` per ability, `Assets/Audio/Bosses/<Boss>/Voice/` (hurt, roar, phase, death), `Assets/Audio/Bosses/<Boss>/Foot/`, `Assets/Audio/Bosses/_Shared/` (stingers, risers).
- Event ids: abilities `Boss.Ability.Beat.L<n>`; moments `Boss.Entrance|Phase2|Phase3|Stagger|Death|ParryBreak|ParryRecoil.Beat.L<n>`; holds `Boss.Hold<Name>.Loop.L<n>`; voice `Boss.Voice.Hurt|Roar|Entrance|Phase2Riser|Phase2Roar|Phase3Riser|Phase3Roar|Death`; footsteps `Boss.Foot.Step.L<n>`.
- Loops list their in/out times in the `loop` column; export the loop body seamless, with the fade-out as a separate one-shot if the engine cannot fade.

## Wiring note

These ids can later map to `Sound` instances (one `SoundGroup` per layer under a `Boss` group). Suggested hooks: the Windup / Cast / Impact / Object hooks of `KingAntFx`, `MageOrcFx`, `CrimsonKnightFx`, and the entrance / phase / death handlers called through `BossFxRegistry` (`EnemyView.luau`). `Feel.Play` presets (SlamHeavy, PhaseChange, ParryFreeze, RushImpact, MeteorImpact, BossDeath, Roar) already carry the shake and hit-stop timing that L1 should line up with. Play all layers of one beat from one call so they start together, honouring the `rel_ms` offsets. No audio code exists yet: this is a plan. The press offsets only apply to the test harness; in the game the cast moment is the cast record time.
