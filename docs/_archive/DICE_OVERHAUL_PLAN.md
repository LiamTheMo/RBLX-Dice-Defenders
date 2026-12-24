# Dice overhaul plan (models, visuals, attack and ability animations for every die)

Status: PLAN ONLY, 2026-12-16, revision 2 (after the independent review: rulings O-016 to O-027, all 16 briefs rewritten). Nothing is built, uploaded, wired or committed. Where `Assets/Models/Dice/UNIFIED_SPEC.md` disagrees with this plan, THIS PLAN wins (the spec is superseded by the 2026-12-15 rarity rules, `docs/REVAMP_PLAN.md` lines 54-57; section 4 below is the rarity table builders follow). Resume point and rulings: `docs/_archive/DICE_OVERHAUL_STATE.md`. Pilot briefs: `Assets/Models/Dice/_overhaul_v3/W1/<Id>_<Name>/BRIEF.md` (16 dice).

Owner brief (intent): every die gets a new model, a visual, ability animations and attack animations; the anime relation and the icon colours drive the design. Owner answers: MODEL = base cube per rarity + themed ornaments + an optional small floating/attached themed object (mostly higher rarities, lower ones when the theme asks); ANIMATION = effects ON the die (attack effect, pip 3/5/7 ability effect, small die animation), no summoned figure (tightened by O-001: at most ONE small silhouette sprite of <= 1 stud per beat, no full-figure animation); QUALITY = copy the structure of the "A Ton Of VFX" kit effects (recoloured, our look-alike sprites). Rollout: pilot World 1 (16 dice), owner reviews stills, then Worlds 2-4.

---

## 1. Audit of the current state

### 1.1 Where models live

| What | Path | Notes |
|---|---|---|
| Rarity base models (never overwrite) | `Assets/Models/Dice/_base_v2/{Common,Rare,Epic,Legendary,Mythic,Secret}.blend` + `.fbx`, `scripts/{build,build_die,render,board,check,upload_tiers}.py`, `README.md` | Common/Rare/Epic parts: Body+Pips(+Trim); L/M/S: + GemFrame + Gem (4 side gems). Blends are in normalized space (cube 2.5), exported x1.6 = 4.0 studs. Core hash of Body+Pips is identical across rarities. |
| Per-die v2 builds (25 dice) | `Assets/Models/Dice/_v2/<Id>_<Name>/{palette.json,model/*.glb,model_v2/}` and old per-rarity folders `Common/ Rare/ Epic/ Legendary/ Mythic/ Secret/<Id>_<Name>/` | `model_v2` (7 GLBs) wins over `model/`. Old folders still hold the pre-v3 ids (e.g. `Common/C01_Pebble`). |
| TEMP tinted bases (30 dice) | `Assets/Models/Dice/_v3/<Id>_<Name>/{palette.json,model/}` | Plain rarity base tinted by palette; no top engraving, no ornament. `_v3/_superseded`, `_v3/_boards`. |
| Dice VFX work files | `Assets/Models/Dice/_work_vfx/` (CONVENTIONS, EMITTER_FIRST, RECIPES, per-die `dice/<Id>/study.json`) and `Assets/Models/Dice/_vfx/` (portal kit, research), `pipeline/vfx/` (kit.py, builders, FxShared meshes, FxTex PNGs) | Emitter-first rules W-155; baked clips: `<Die>/vfx/anim/*.json` -> `ClipData`. |
| Icons | `Assets/UI/icons/dice/_v2/<Id>_<Name>.png` (1024x1024 RGBA, all 64, owner art), upload ids in `docs/DICE_ICONS_V3_UPLOAD.md` | Local sources exist for all 64: no download was needed for the palette measurement. |
| Upload registries | `Assets/Models/Dice/uploads.json`, `dice_uploads_new.json`, `dice_ids_rd.json`, `_v3_assets_done.txt`, per-folder `uploads.json` -> `tools/build_dice_assets.py` -> `src/shared/DiceAssets.luau` (generated) | Models[<Id>] = 7 asset ids (tier 1..7 = pips 1..6, 7 = star); Colors[<Id>][tier][suffix] = hex (Roblox drops GLB colours). |

### 1.2 How the game draws a die

1. Server `src/server/Services/DiceModelService.luau` loads every id in `DiceAssets.Models` with `InsertService:LoadAsset` into `ReplicatedStorage.DiceModels` as `<Id>_<tier>`, restores colours from `DiceAssets.Colors` by part-name suffix (`Body`, `Trim`, `Pips`, `Gem` ...), sets Neon for suffixes in `NEON_SUFFIX` (`Gem Eye Pips Stars Core Glow ...`) **only for non-Common/Rare ids**.
2. Client `src/client/Controllers/Dice/Visuals.luau`: `Visuals.Apply(anchor, typeId, tier)` clones every MeshPart of `<Id>_<tier>` onto the anchor part (`Visuals.Size` = 4 studs; scale = anchor size / `DiceAssets.Edge`). Called from `BoardView.luau` (line ~202) for each cell; `Visuals.Warm` preloads. A die without a model is invisible. Cell pitch is `Layout.CELL_SIZE = 6` studs (die 4 + 2 gap).
3. Per-rarity style tables (`Dice/*ModelData.luau`, `NewCommon/Rare/EpicModelData`) only supply the variant model name; no geometry.
4. There is NO ornament or floating-object system and no die idle animation in `Visuals.luau` today: everything cloned is static and anchored.

### 1.3 How effects are played today

- `src/client/Controllers/Effects/Dice/init.luau`: registry `PROFILES[<Id>] = require(Profiles.<Id>)` for all 64 ids; `Dice.Play(id, phase, ctx) -> handled, cancel` (falls back to the OLD systems `RarityStyles`/`NewDiceStyles` when a profile is missing). Phases: `pre launch impact proc status merge travel` + schema-2 beats `idle fire flight summon merge hit{normal,heavy,boss} ability[n] status{start,loop,stop}`.
- Profile = pure data (`ProfileSchema.luau` schema 2, validated by `DiceVfxLogic.validate`, `Layers.luau`, `Loop.luau`, `Quality.luau` Full/Low/Reduced). Layer kinds: emitter, mesh, trail, beam, decal, light, badge, text, screen; roles FLASH CORE GLOW TRAIL SPARKS SMOKE-DUST RING DECAL BADGE LIGHT SCREEN; limits <= 6 emitters + <= 6 simple layers per phase. Die motion clips: `Effects/Dice/ClipData/<Id>.luau` (generated; only C01 and M04 exist) sampled by `FxAnimLogic/FxAnimPlayer`; layer `anchor = die|ground|enemy|projectile`.
- `src/client/Controllers/Effects/DiceWiring.luau` (2777 lines) is the glue: per-die hooks keyed on server shot/proc records (`rec.Mv = "<DieId>.<moveId>"` marker contract in `docs/MOVESET_FRAMEWORK.md` section 12), calls `Dice.Play(id, "ability", {abilityIndex = n, ...})`, holds `idle`. Old per-die logic exists for ids that still carry old mechanics.
- Old systems still present: `RarityStyles.luau`, `NewDiceStyles/NewDice/*Fx.luau`, `Projectiles.luau`, `ProjectileStyles.luau`, `RarityEffects.luau`.
- Boss VFX (the quality reference, data-driven): `Effects/Boss/{KingAnt,MageOrc,CrimsonKnight}{Fx,FxData}.luau`, `Boss/KitDump/*.luau` (43 raw kit dumps), `BossFxRegistry.luau`, `EmitterLayers.luau` (limits: lifetime <= 2 s, rate <= 100, burst <= 40, 6 layers, ~150 live), `FxCore/FxLib/FxTextures/FxMeshes`.

### 1.4 What exists vs what is new

| Piece | Exists today | New for the overhaul |
|---|---|---|
| Cube base per rarity, 7 tier models, pips/top engraving | yes (`_base_v2`, `build_die.py`) | unchanged; reused as-is |
| Themed ornament baked into all 7 tiers | no | `ornaments` support in the build (new parts `<Name>_Orn`, `_OrnTrim`, `_OrnGlow`), per-die `<Id>.blend` |
| Floating / attached object | no | separate model asset `<Id>_orn` + `Effects/Dice/OrnamentData.luau` + `OrnamentPlayer.luau` (bob/spin/sway, glow, event kicks) |
| `OrnGlow` Neon | already present: `DiceModelService.NEON_SUFFIX` carries `OrnGlow` (line ~22) and `IsNeon` excludes Common/Rare | NO code change. Ruling O-021: `OrnGlow` is Neon on Epic and above only; on Common/Rare it is dull plastic painted in the glow colour, consistent with O-013 and with the existing Common `Accent` strips (suffix `Accent`, not in NEON_SUFFIX, SmoothPlastic: their Blender emission never reaches Roblox) |
| Die idle / recoil / cast animation | only C01, M04 clips | clips `<Id>_idle/_fire/_cast` (tracks `die`, `orn`) baked headless; Luau fallback tween in `OrnamentPlayer` |
| Attack + ability VFX profile per die | 64 profiles, 41 are TEMP copies of old dice; 5 W1 Commons + R01/R02/R04/E01 have own look | rewrite `Profiles/<Id>.luau` for the 16 W1 dice (same module shape, same beat order for carried dice) |
| Kit-quality structure | boss modules only | dice profiles copy kit layer structure (naming the kit effect per beat) |
| Sprites | `FxTextures.luau` (~200 keys, 230 kit ids reference only) | ~30 new W1 sprites (listed per brief), procedural PIL + upload |
| Wiring of ability beats | hand-coded in `DiceWiring.luau` | per-die hook added by ONE owner; placeholder-moveset dice are previewed through the Studio lab harness until their marker names exist |

---

## 2. The 64-die table

Anime ref is internal only. Palette = 3 dominant colours of the owner icon (k-means, k = 6 on opaque pixels, black outline and near-white removed; the first is the largest cluster; % is its share). Model now: `v2 base+engraving` (25) = Rift Dungeon v2 bases with engraving, `TEMP tinted base` (30), `legacy model` (9, older pre-v2 builds). VFX profile now: `own` or `TEMP copy` (header says so). Moveset: `real` = `src/shared/Movesets/<Rarity>.luau` has the die; `PLACEHOLDER` = generic pip rows only (visuals must not invent mechanics; beats are named after the roster doc rows).

| Id | Name | Rarity | W | Anime ref (internal) | Icon palette (k-means, %main) | Model now | VFX profile now | Moveset |
|---|---|---|---|---|---|---|---|---|
| C01 | Manacite | Common | 1 | mana stones from gates | #AA54F4 #531F81 #7933B3 (31%) | v2 base+engraving | own | real |
| C02 | Flurry | Common | 1 | hero's dagger flurries, sprint | #4C3B71 #A090C5 #2F243F (22%) | v2 base+engraving | own | real |
| C03 | Mauler | Common | 1 | ice bear shadow brute | #84B2DF #455673 #C0D2E9 (36%) | v2 base+engraving | own | real |
| C04 | Venomfang | Common | 1 | poison-fang dagger | #689616 #ABD920 #456218 (25%) | v2 base+engraving | own | real |
| C05 | Deadeye | Common | 1 | long-range hunter | #76CBAD #B7ECCE #2B6150 (27%) | v2 base+engraving | own | real |
| C06 | Ripple | Common | 2 | Water Breathing | #2B82DA #9BD4F6 #174076 (35%) | legacy model | own | real |
| C07 | Voltnap | Common | 2 | Thunder Breathing, sleeping swordsman | #2B2152 #F8C00C #F9EFBC (47%) | legacy model | own | real |
| C08 | Feral | Common | 2 | Beast Breathing, twin jagged blades | #597A90 #395368 #46282C (33%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| C09 | Corvid | Common | 2 | messenger crows | #2C283A #9C7ED7 #EAD5CA (35%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| C10 | Ribbonlash | Common | 2 | Love Breathing whip-blade | #F0729B #3A1122 #792B4B (32%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| C11 | Hustle | Common | 3 | speed-granting yokai | #272752 #F1BF26 #F7529D (45%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| C12 | Telekin | Common | 3 | psychokinetic palm | #271437 #F56EC1 #6A387F (29%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| C13 | Paper Tag | Common | 3 | exorcism talismans | #E7DBC0 #24353C #B13022 (43%) | v2 base+engraving | TEMP copy | PLACEHOLDER |
| C14 | Lucky Cat | Common | 3 | maneki-neko doll | #F7BA14 #3E1F01 #82390A (27%) | v2 base+engraving | own | real |
| C15 | Shapeling | Common | 3 | thought-shaping suit | #36D9BD #8A53EF #08827C (30%) | v2 base+engraving | own | real |
| C16 | Echo Fist | Common | 4 | delayed double-impact punch | #DACDC1 #362E3C #BCA892 (33%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| C17 | Hushword | Common | 4 | cursed speech, throat cost | #8443CB #241232 #C4A2D2 (22%) | legacy model | TEMP copy | PLACEHOLDER |
| C18 | Glaive | Common | 4 | cursed tools, plain weapon | #6C7179 #323F3D #ABADB3 (26%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| C19 | Mender | Common | 4 | reverse healing technique | #5FD3A2 #226E54 #CEF7E6 (54%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| C20 | Poppet | Common | 4 | straw doll resonance | #883631 #3A1A0F #C58048 (28%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| R01 | Verdict | Rare | 1 | hunter rank grading | #5D2791 #3C1D46 #ECAD23 (36%) | v2 base+engraving | own | real |
| R02 | Bounty | Rare | 1 | system quests and rewards | #38195B #F6BA21 #6B33A0 (27%) | v2 base+engraving | own | real |
| R03 | Swarmer | Rare | 1 | ant soldiers swarming | #E54D51 #5A1E2C #AA3B40 (29%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| R04 | Gate Hound | Rare | 1 | three-headed gate guard | #3F65A3 #74A9E7 #213B6B (25%) | legacy model | own | real |
| R05 | Haze | Rare | 2 | Mist Breathing | #8DBCD3 #142B38 #456980 (35%) | legacy model | own | real |
| R06 | Papilio | Rare | 2 | Insect Breathing, wisteria poison | #3B1C50 #DEB6F6 #9C5BC8 (21%) | legacy model | own | real |
| R07 | Taiko | Rare | 2 | Sound Breathing | #682115 #C67F16 #F5B830 (26%) | legacy model | TEMP copy | PLACEHOLDER |
| R08 | Bamboo | Rare | 2 | the bamboo-muzzled sibling | #486929 #A4CB63 #CF4176 (42%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| R09 | Silkflip | Rare | 3 | acrobat yokai, prehensile hair | #320B38 #BC3DAB #F672CB (29%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| R10 | Maleye | Rare | 3 | evil-eye yokai | #7B1B98 #471055 #FAD633 (31%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| R11 | Bassline | Rare | 3 | gravity song | #8C96F8 #1A1336 #584BAC (38%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| R12 | Brolly | Rare | 3 | spirit umbrella | #2A684B #ADB385 #F4E7BC (33%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| R13 | Hemobow | Rare | 4 | blood manipulation | #810A18 #E41629 #B17B7A (26%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| R14 | Duskveil | Rare | 4 | veil technique | #2B1843 #D99A0E #713EBF (43%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| R15 | Clapswap | Rare | 4 | clap-swap technique | #F5C111 #D75933 #89381B (34%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| R16 | Vowcoin | Rare | 4 | binding vows | #C18E32 #EFBE58 #56161A (30%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| E01 | Umbra | Epic | 1 | shadow exchange, mimic | #CAA1F5 #32154E #7833C8 (22%) | v2 base+engraving | own | real |
| E02 | Effigy | Epic | 1 | the living stone statues that force everyone to kneel | #8B879F #5A5160 #342B3A (28%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| E03 | Rimelord | Epic | 1 | ice elf commander | #072135 #7FD6F8 #1A5885 (30%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| E04 | Ardent | Epic | 2 | Flame Breathing, protecting passengers | #F9D858 #F66B0F #360D01 (34%) | legacy model | own | real |
| E05 | Penance | Epic | 2 | Stone Breathing, flail and axe | #7B7679 #A69D98 #D7C8B9 (27%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| E06 | Scargale | Epic | 2 | Wind Breathing | #49D0AE #09342D #227566 (38%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| E07 | Grasp | Epic | 3 | psychic hand awakened | #F64CB0 #CC2692 #241235 (33%) | v2 base+engraving | own | real |
| E08 | Dissonance | Epic | 3 | music-room portraits | #472A21 #E3C895 #CC8D36 (35%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| E09 | Snapfist | Epic | 3 | tiny mantis-shrimp mercenary | #361006 #F7F1C6 #22BCB4 (31%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| E10 | Shadowpack | Epic | 4 | ten-shadows summons | #8C42E1 #623BA9 #D6CAF4 (22%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| E11 | Soulmold | Epic | 4 | idle transfiguration, soul reshaping | #3C463B #697F60 #9DB690 (35%) | v2 base+engraving | own | real |
| E12 | Black Spark | Epic | 4 | perfectly timed black impact | #F32841 #A91429 #540F19 (37%) | v2 base+engraving | TEMP copy | PLACEHOLDER |
| L01 | Carapax | Legendary | 1 | ant king, devour, regeneration | #BC7E1B #803832 #EAB339 (25%) | v2 base+engraving | TEMP copy | PLACEHOLDER |
| L02 | Warchant | Legendary | 1 | high orc shaman, gravity, army song | #E8CFA2 #F36E02 #3C310F (26%) | v2 base+engraving | TEMP copy | PLACEHOLDER |
| L03 | Lunaris | Legendary | 2 | Moon Breathing, extending crescents | #1D1135 #C5B3F8 #413364 (23%) | v2 base+engraving | TEMP copy | PLACEHOLDER |
| L04 | Dream Rail | Legendary | 2 | the train demon, dream sleep | #E0CAF8 #8651CD #40236B (26%) | v2 base+engraving | own | real |
| L05 | Gigabot | Legendary | 3 | stomping alien mech | #1E434C #45999D #445A7E (30%) | v2 base+engraving | TEMP copy | PLACEHOLDER |
| L06 | Phantom | Legendary | 3 | astral projection, ghost double | #1E1C45 #90D6F9 #BDA8F2 (29%) | v2 base+engraving | TEMP copy | PLACEHOLDER |
| L07 | Sealcube | Legendary | 4 | sealed prison realm | #102A52 #0866E4 #ABC6F1 (25%) | v2 base+engraving | own | real |
| L08 | Arbiter | Legendary | 4 | eight-handled adapting general | #F1BC3B #B27A18 #452F13 (25%) | v2 base+engraving | TEMP copy | PLACEHOLDER |
| M01 | Dreadwing | Mythic | 1 | the dragon king's paralysing fear, dragon breath | #41363D #F76305 #F7E4AF (26%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| M02 | Solstice | Mythic | 2 | Sun Breathing, twelve-step dance | #F8A406 #520801 #F8EAA8 (40%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| M03 | Hellrush | Mythic | 3 | full cursed sprint form | #F6332A #361F2F #AD1918 (34%) | v2 base+engraving | TEMP copy | PLACEHOLDER |
| M04 | Twin Void | Mythic | 4 | infinity, blue and red, purple | #047CF6 #E3193A #0838A0 (28%) | v2 base+engraving | own | real |
| S01 | Abductor | Secret | 3 | alien abduction fleet | #5D2B98 #93F4AE #9D4AE4 (25%) | legacy model | TEMP copy | PLACEHOLDER |
| S02 | Ruinshrine | Secret | 4 | malevolent shrine, fingers | #A41316 #EDD7C3 #43181E (30%) | v2 base+engraving | TEMP copy | PLACEHOLDER |
| S03 | Revenant | Secret | 1 | shadow army, domain, fear aura | #8A39E9 #2A1242 #4C217A (25%) | TEMP tinted base | TEMP copy | PLACEHOLDER |
| S04 | Sanguine | Secret | 1 | blood-red swordsman, floating blades | #850720 #504A61 #CB193A (29%) | TEMP tinted base | TEMP copy | PLACEHOLDER |

Palette note: the hexes in each BRIEF.md were re-measured with pixel k-means (k = 8) on the icon PNG and are the exact values; where a brief differs from the table above, the brief wins (flagged dice: C01, C02, R01, R02, R03, R04, E01, E02, E03, L01, L02, M01, S03). Pilot (World 1, 16 dice, S04 Sanguine excluded from the G5 pilot: boss-only drop, scheduled as batch H, see O-002 and O-024): C01-C05, R01-R04, E01-E03, L01, L02, M01, S03. Placeholder movesets among them: R03, E02, E03, L01, L02, M01, S03 (7 of 16). Pilot dice still on TEMP models: R03, E02, E03, M01, S03; on v2 models: C01-C05, R01, R02, E01, L01, L02; legacy: R04. Pilot dice with a TEMP VFX profile: R03, E02, E03, L01, L02, M01, S03.

Full-roster counts: model TEMP 30, v2 25, legacy 9; VFX TEMP copy 43, own 21; moveset PLACEHOLDER 43 (including every Secret), real 21. World counts: W1 17 ids (16 rollable + S04), W2 15, W3 16, W4 16 = 47 for W2-W4; 16 + 47 = 63, plus S04 = 64.

The real W1 movesets are being designed in `docs/DICE_MOVESETS_W1_NEW.md`: it is the future source of truth for every rate, count, cooldown and window of the 7 placeholder-moveset pilot dice (R03, E02, E03, L01, L02, M01, S03); their briefs carry beat names and visual durations only (O-020).

---

## 3. Per-die pipeline (concrete)

### 3.1 Folder and file conventions

```
Assets/Models/Dice/_overhaul_v3/<World>/<Id>_<Name>/       (World = W1..W4; Name = alphanumeric, no spaces)
  BRIEF.md            written by the planner (this phase); builders only append a "Status log" section
  concepts/           ref.png (icon copy), blockout_{front,3q,top}.png (Blender blockout renders), notes
  <Id>.blend          cube base appended from _base_v2/<Rarity>.blend + ornament parts + (separate collection) floating object
  palette.json        schema of docs/DICE_PIPELINE.md plus new key "ornaments": {"baked": ["<Name>_Orn","<Name>_OrnTrim","<Name>_OrnGlow"], "float": "<Id>_orn.glb"}
  model/              <Name>_01..07.glb (7 tiers), tiers.info.json
  orn/                <Id>_orn.glb (floating object), orn.json (offset, scale, bob, spin, sway, glow parts, event kicks)
  anim/               <Id>_idle.json, <Id>_fire.json, <Id>_cast.json (baked clips, Blender headless)
  renders/            contact_sheet.png (6 views + 7 tiers), tiers.png, icon_vs_model.png
  vfx/                layers.json (draft), sprites/*.png (new FxTex), vfx_notes.md (kit effect copied per beat)
  captures/           Studio Test Place stills: idle, attack, pip3, pip5, pip7
  uploads.json        model ids per tier + orn id + sprite ids (moderation state)
```

Part naming (extends the existing rule "one mesh per part named `<Name>_<Part>`, one material"): baked ornament parts `<Name>_Orn` (main colour), `<Name>_OrnTrim` (dark/secondary colour), `<Name>_OrnGlow` (Neon on Epic and above, dull on Common/Rare: O-021). `DiceAssets.Colors` restores colours by the part-name suffix, so every new part needs its suffix present in the generated colour table (the generator reads the GLB material colours).

### 3.2 Roles, models, parallelism

| Role | Model | Does | Parallel limit |
|---|---|---|---|
| Planner / overseer (this agent) | Sonnet | plan, briefs, state, batch dispatch, rulings | 1 |
| Tooling builder | Sonnet | (once, before batch A) extends `build_die.py` for `ornaments`, adds `render_sheet.py`, `bake_clips.py` (recreate the missing `tools/gen_dice_vfx_clips.py`; regression: regenerate BOTH existing clip files, C01 and M04, byte-identical), `OrnamentData/Player` skeleton | 1 |
| Model builder | Sonnet | `<Id>.blend` (cube + ornament + floating object), 7 tier GLBs + orn GLB, contact sheet, measures | 4 at once, headless `blender -b` (the live Blender MCP is single-instance: never from a parallel agent); one owner per die folder |
| Clip baker | Haiku (keys from the brief) | die/orn idle, fire, cast clips (headless), `bake_clips.py` -> ClipData text | 4 at once |
| VFX builder | Sonnet | `Profiles/<Id>.luau` rewrite (+ `vfx/layers.json`), sprites by PIL scripts, kit-structure copy per beat | 4 at once; each owns only its `Profiles/<Id>.luau` and its folder |
| Sprite uploader | Haiku | Open Cloud Image upload group 33284082, registers keys in `FxTextures.luau` (single owner of that file), moderation wait | 1 (rate limit) |
| Model uploader | Haiku | `upload_tiers.py` + orn upload, `uploads.json` | 1 at a time |
| Integrator | Sonnet | the ONLY editor of `DiceAssets.luau` (regenerated by `tools/build_dice_assets.py`), `Dice/init.luau` PROFILES table, `OrnamentData.luau`, `DiceModelService.paint` suffix list, `DiceWiring.luau` hooks | 1 |
| Studio verifier | Sonnet | Test Place captures (idle/attack/pip3/5/7), console, spec run; serial, so it is the wall-clock bottleneck (about 35 min per die including fix loops, section 5.1) | 1 Studio instance (MCP single), serial |
| Independent reviewer | Sonnet (`visual-reviewer`, read-only) | compares renders/captures against BRIEF + icon + kit atlas, lists defects | 2 |

Rules: no Opus/Fable; Ponytail rules in every prompt; builders never touch git, never edit another die's folder, never edit shared files (only the integrator does); nobody modifies `_base_v2/*.blend` or the kit place; the Studio verifier works only in the Test Place tab and never saves a place; no AI attribution text in any file or git artifact.

### 3.3 Steps per die (one builder chain)

1. **Read**: BRIEF.md, icon, `_base_v2/README.md`, `UNIFIED_SPEC.md`, the die's current profile, its moveset text.
2. **Blockout**: `<Id>.blend` (append base parts; add ornament blockout and floating object blockout); three renders -> `concepts/`. Gate G1 (reviewer): silhouette matches brief, protrusion/placement limits met.
3. **Model**: modelling by script (bpy primitives, bevel, array; faceted, flat-colour, boss-model house style); ornament parts named per 3.1; apply transforms; origin at cube centre, Z up, front -Y; floating object in its own file `orn/<Id>_orn.glb` with origin at its attach point.
4. **Tiers**: `build_die.py <palette.json>` creates the 7 tier GLBs; the ornament parts must be vertex-identical across tiers. Measure: base cube bbox, triangles, protrusion, core hash (equals the rarity base).
5. **Render**: `render_sheet.py` -> `renders/contact_sheet.png`; Gate G2: colours measured (deltaE <= 12), pip rule, icon recognisable (side by side with the icon).
6. **Clips**: `anim/*.json` (die + orn tracks), `bake_clips.py` -> `ClipData/<Id>.luau` text (generated, not hand edited).
7. **VFX profile**: copy the structure of the kit effect(s) named in the brief for each beat; write `Profiles/<Id>.luau` schema 2; keep the beat order and `abilityIndex` meaning of the die's current profile (carried dice); sprites by PIL, upload, register. Gate G3: `dicevfxprofiles`, `vfx_budget`, `vfx_layers` specs pass (headless Luau runner).
8. **Moderation / upload**: tier GLBs and the orn GLB as Model assets, sprites as Images, all via Open Cloud with `creationContext.creator.groupId = 33284082`, each polled to `Approved` (resumable script; connection resets are common). Never `Patch` old ids: always new assets.
9. **Integrate** (integrator): `python tools/build_dice_assets.py` (+ `--check`), `OrnamentData.luau` row, PROFILES line, `DiceWiring` hook if the die has `Mv` markers, `paint()` suffix list. Rojo sync in the TEST PLACE only.
10. **Studio capture** (verifier): Test Place: spawn die on a board cell via the lab harness (`tools/vfx_lab.luau` pattern, never shipped), capture idle, attack, pip 3, pip 5, pip 7, plus a phone-size capture (844 x 390) at Low quality; console must be clean. Gate G4 (reviewer): stills vs BRIEF acceptance criteria 1-7.
11. **Fix loop**: min 2, max 5 rounds on G1-G4 defects, then the die is marked DONE in `DICE_OVERHAUL_STATE.md` or PARKED with the defect list.

### 3.4 How model and effects are wired in code (tables to extend)

| Table / file | Change | Owner |
|---|---|---|
| `src/shared/DiceAssets.luau` (generated) | `Models[<Id>]` 7 new ids, `Colors[<Id>]` incl. `Orn*`, new `Orn[<Id>] = <assetId>` (add to generator + `--check`); `Previous` keeps the old ids so a die can be reverted | integrator via `tools/build_dice_assets.py` |
| `src/server/Services/DiceModelService.luau` | NO paint change: `OrnGlow` is already in `NEON_SUFFIX` and the Epic+ rule (`IsNeon` excludes C/R) stays (O-021). Only addition: load `Assets.Orn` into `DiceModels` as `<Id>_orn` (the floating object is painted with the same `paint`, so Epic+ ornaments glow and Common/Rare ornaments stay dull) | integrator |
| `src/client/Controllers/Dice/Visuals.luau` | after `applyModel`, call `OrnamentPlayer.Attach(anchor, typeId)` (clone `<Id>_orn`, weld offset from `OrnamentData`, register for the shared bob/spin heartbeat) | integrator |
| `src/client/Controllers/Effects/Dice/OrnamentData.luau` (NEW, pattern of `Boss/*FxData.luau`) | `[id] = { model = true, offset = Vector3 (die-local), scale, bob = {amp, period}, spin, sway = {deg, period}, glow = {parts}, kicks = {fire = clip, cast = clip, hit = ...} }` for every die that has a floating object | integrator |
| `src/client/Controllers/Effects/Dice/OrnamentPlayer.luau` (NEW, ~150 lines) | one Heartbeat loop for all live ornaments (<= 30), skips dice off-screen, no per-ornament connections; plays `{id}_idle` clip when present else the data driven bob | tooling builder |
| `src/client/Controllers/Effects/Dice/Profiles/<Id>.luau` + `init.luau` PROFILES | the per-die effect data (this IS the data-driven DiceFxData table: every profile is pure data validated at load); new beat ids `idle`, `fire`, `flight`, `hit`, `ability[n]` as now | VFX builder (own file) / integrator (init.luau) |
| `src/client/Controllers/Effects/FxTextures.luau` | new `FxTex_*` keys with Approved ids | sprite uploader (single owner) |
| `src/client/Controllers/Effects/DiceWiring.luau` | hook per die for `rec.Mv = "<Id>.<move>"` ability beats; placeholder dice stay unwired (beats exist, played only by the lab) | integrator |
| Specs | `tests/luau/dicevfxprofiles.spec.luau`, `vfx_budget`, `vfx_layers`, `dice_models.spec`, new `ornament.spec.luau` (data validity, <= 30 ornaments, offsets inside limits) | tooling builder |

Why not a new `DiceFxData.luau`: the schema-2 profiles already ARE the data tables (pure data, validated). The only new data is the ornament table.

### 3.5 Verification gates (summary)

| Gate | Check | Tool |
|---|---|---|
| G1 blockout | silhouette, placement limits, no covered pips, gem keep-out, SILHOUETTE UNIQUENESS: after the last batch-D blockout, all 16 dice (cube + baked ornament + floating object at rest) are rendered together in ONE top-down board view at the game camera distance (cell pitch 6) and the reviewer checks every pair against the section 4.2 uniqueness matrix: no two dice share a baked family, a floating family, or a primary edge slot; any pair a reviewer cannot tell apart at that size is a defect | reviewer on `concepts/` + the 16-die board render |
| G2 model | base bbox 4.0, ornament protrusion, tris budget, core hash, 7 tiers identical ornaments, colour deltaE <= 12, pip rule, icon match | scripts + reviewer |
| G3 data | profile validate, budgets (<= 6 emitters, lifetime <= 2 s, rate <= 100, burst <= 40, live per rarity), headless specs, StyLua formatted (stored 2.6.0 exe) | `tests/luau`, stylua |
| G4 Studio | five stills + phone capture in the Test Place, console clean, no neighbour-cell overlap for die + baked ornament + floating envelope (wide effect extents are listed per brief and exempt), FPS sample with 15 dice on screen, IDLE PARTICLE BUDGET: per-die idle live cap C/R <= 6, E/L/M/S <= 10, and a 15-dice board totals <= 150 live idle particles (Low tier <= 75, i.e. the Low cut halves every idle emitter); measured in the lab with 15 idling dice | verifier + reviewer |
| G5 owner | pilot stills review (16 dice contact sheet + 5 beat stills each). G5 is the ONLY intended stop in the whole pilot: every other question is ruled by the overseer and logged (owner rule: no stopping for approvals); the batch overseer continues through G1-G4 and fix loops on its own and halts only at G5 | owner |

### 3.6 Moderation and uploads

Open Cloud, group 33284082, assetType Model (GLB) / Image (PNG), `creationContext.creator.groupId`, poll the operation until Approved; never user-owned (MCP `upload_image` makes user-owned images that fail). Uploading needs no go-ahead (owner rule); publishing the place does. The Open Cloud grant lapses: if a 403 appears, stop that upload job and record it in the state file (do not wait for approval to continue the rest).

---

## 4. Colour and rarity rules applied (all 64)

### 4.1 Rarity table (this table wins over `UNIFIED_SPEC.md`)

| Rarity | Pips | Glow (Neon in Roblox) | Gems | Trim | Ornament budget (baked / floating), protrusion, floating envelope |
|---|---|---|---|---|---|
| Common | black #0A0A0A | no Neon anywhere; `OrnGlow` and `Accent` are dull plastic | none | dark steel + accent strips in the icon highlight | 450 tris / <= 300 tris; protrusion <= 0.8; envelope <= 1.4; only if the theme asks |
| Rare | icon accent colour | none; `OrnGlow` dull | none | none | 600 / 500; <= 0.8; <= 1.4; theme |
| Epic | icon accent colour, glowing | Neon pips and `OrnGlow` | none | icon darkest | 700 / 600; <= 0.9; <= 1.5; mostly yes |
| Legendary | glowing, gold-leaning icon highlight | Neon | 4 side gems, icon accent | yes | 800 / 800; <= 0.9; <= 1.8; always |
| Mythic | glowing | Neon | 4 side gems | yes | 800 / 800; <= 0.9; <= 1.8; always |
| Secret | glowing | Neon | 4 side gems | yes | 800 / 800; <= 0.9; <= 1.8; always |

Neon rule (O-021): `OrnGlow` ornament parts are Neon on Epic and above only (`DiceModelService.IsNeon`, unchanged). On Common and Rare a "glow pulse" is a colour lerp toward the glint colour plus a SoftGlow sprite, never material glow; the only ornament accent strips that may exist on a Common base are the base's own `Accent` strips, whose behaviour is unchanged by the overhaul (the OrnGlow edit that an earlier draft proposed is cancelled, so the existing Common/Rare look cannot change). Pip-to-body luminance contrast ratio must be >= 3.0 (G2) unless the brief names an exception.

### 4.2 Shared placement rules and the silhouette uniqueness matrix

Definitions (O-018): PROTRUSION = the maximum distance of any baked-ornament vertex outside the 4.0 cube bounding box, in any direction (up, sideways or down); FLOATING ENVELOPE = the bounding box of the floating object over its whole bob, spin, sway, orbit and animation-kick range (the widest attack and cast pose included); its centre is >= 1.3 from the cube centre in at least one of x/z (never over the top-face centre), <= 1.7 in x/z, 0.8-2.2 above the top face; centre + half envelope <= 2.6 from the die centre so it never enters a neighbour cell (half pitch 3.0).

Keep-outs (O-019): (1) PIP GRID: no raised or carved feature in the +-1.23 square of any face (pips +-0.88 plus radius 0.352) and nothing in the top face's central 2.6 x 2.6; fissures, grooves and seams route only through the edge bands (|u| or |v| >= 1.4) and chamfers. (2) GEM: for Legendary, Mythic and Secret no ornament vertex within +-0.8 along the top edge of the centre of each side face (the gems sit there, folded onto the top chamfer).

Overlap criterion (O-022): "no overlap with neighbour cells" applies to die + baked ornament + floating-object envelope only; wide effect extents (blast rings, lane beams, ground telegraphs, coin showers) cross cells by design and are listed per brief under "Wide effect extents".

Edge slots used below: T-F / T-R / T-L / T-Rt = front / rear / left / right TOP edge; C-xx = cube top corner; TC-xx = top-face rim pad at (+-1.5, +-1.5); TB-xx = run of the top-face rim band; V-xx = vertical edge; B-xx = bottom corner; SF-x = side face band outside the pip grid (F front, R rear, L left, Rt right).

| Id | Baked family (unique) | Primary edge slot (unique) | Floating family (unique) | Floating slot / envelope |
|---|---|---|---|---|
| C01 Manacite | hex-prism crystal outcrop | C-RR | none | - |
| C02 Flurry | raked flat blade fins | V-RL | spectral dagger | rear-left, 1.35 |
| C03 Mauler | blunt rounded lump ridge | T-L | blocky hammer charm | rear-right, 1.4 |
| C04 Venomfang | straight hanging fangs + drip beads | T-Rt | teardrop cluster | rear-centre, 1.0 |
| C05 Deadeye | iron-sight posts + aperture ring | T-R | single slim arrow | left-rear, 1.4 |
| R01 Verdict | chevron relief stack | T-F | tilted hex seal disc | right, 1.4 |
| R02 Bounty | chest hardware (keyhole, straps, L brackets) | SF-F lower + B-RL/B-RR | spinning coin + 2 orbiting coins | rear-left, 1.3 |
| R03 Swarmer | flat horizontal serrated pincers | C-FL + C-FR | ant drone | rear-left, 1.4 |
| R04 Gate Hound | half-round gate pillars with caps | V-FL + V-FR | wedge keystone with 3 hanging teeth | rear-right, 1.4 |
| E01 Umbra | interlocked diamond relief plates | SF-L upper band | orbiting diamond card pair | rear-centre, 1.44 |
| E02 Effigy | negative-relief fissure + notches (+ flat gold belt) | SF-Rt edge band | praying stone hands | rear-right, 1.5 |
| E03 Rimelord | rounded scalloped frost-lace ridge | TB-RL | fan of three crown shards | rear-right, 1.5 |
| L01 Carapax | overlapping shingle plates + two crest fins | SF-R lower + TC-RR | insect wing pair | rear-centre, 1.8 (widest spread) |
| L02 Warchant | curved bone tusks from the bottom corners + paint bands | B-FL + B-FR | staff with flame orb | rear-right, 1.8 |
| M01 Dreadwing | S-curved flame-tongue fin spine | V-RR | single curled flame shard | rear-centre, 1.5 |
| S03 Revenant | leaning rune monolith pair | TC-FL + TC-FR | halo ring + 3 orbiting shard blades | rear (behind), 1.8 |
| S04 Sanguine (batch H, brief 2026-12-17) | hanging flat sword pair with winged crossguards (front-face flank reliefs) | SF-F flanks (front-face side bands + brow of guards) | plumed knight helm, tilted back, plume broadside to the camera | rear-left of centre (x -1.0), 1.77 incl. yaw sway |

Collisions resolved by the review (O-016 to O-018): the rear-top spike rows of C03 / R04 / E03 / C01 / S03 are gone (spikes survive only as C01's corner outcrop and E03's floating shards); the curved horn pairs of C04 / R03 / L02 / M01 became hanging straight fangs, flat horizontal pincers, rising bottom-corner tusks and a flame-fin spine; the chevron stacks of R01 / L01 are R01 only; the wings of L01 / M01 are L01 only (M01 has a flame shard); the rings of C05 / S03 / L01 are S03 only (C05 has posts, L01 a scale-pattern ground decal); the five-spike crowns of E03 / S03 are gone (scallops and monoliths). Flat trim bands (E02's belt, R01/L01 seams) are not silhouettes and are exempt. Floating objects: no two share a silhouette; a small creature is allowed only if unique, small and out of the way (R03's ant drone is the only one).

Rules shared by all: no mesh in an effect beat above 25% of the read; no summoned figure (at most ONE small silhouette sprite <= 1 stud per beat, no full-figure animation, O-001/O-023); pips on every face unchanged (diameter 0.704, grid +-0.88); per-beat <= 3 roles (longer beats are split into sub-beats a/b/c); idle particles per die C/R <= 6, E/L/M/S <= 10 (15-die total <= 150, G4).

---

## 5. Cost, time, risks, owner decisions

### 5.1 Estimate (agent runs; a run = one Sonnet/Haiku task of about 30-60 tool calls)

| Block | Per die | Dice | Runs |
|---|---|---|---|
| Model builder (blockout + model + tiers + fix) | 2 | 16 | 32 |
| Clip baker | 0.5 | 16 | 8 |
| VFX builder (profile + sprites, 1.5 with fix) | 1.5 | 16 | 24 |
| Uploaders (models + sprites) | 0.5 | 16 | 8 |
| Studio verifier | 1 | 16 | 16 |
| Independent reviewer (G1, G2, G4) | 1.5 | 16 | 24 |
| Fix loop surplus | 1 | 16 | 16 |
| Per-die subtotal (8 runs x 16) | 8 | 16 | 128 |
| Tooling + integrator + batch overseers | | | 12 |
| **Pilot W1 total (16 dice)** | | | **140** |
| S04 Sanguine, batch H (8 runs) | 8 | 1 | 8 |
| W1 including S04 | | 17 | **148** |
| Worlds 2-4 (47 dice, tooling reused, about 6.5 runs each) | | 47 | about 306 |
| **Whole roster (64 dice)** | | 64 | **about 455** |

Reconciliation (O-024): the batch table in the state file now uses the same 8 runs per die (A 40 + B 32 + C 24 + D 32 = 128), plus 12 tooling = 140; the earlier 35 + 28 + 21 + 28 = 112 used 7 per die and was wrong. Worlds 2-4 are 15 + 16 + 16 = 47 dice (the old text said 48, which is only true with S04).

Wall clock (O-025): model/VFX builders run 4 in parallel, but the Studio verifier is SERIAL (one Studio instance): about 15 min of capture per die plus about 20 min of fix-loop recaptures averaged = 35 min x 16 = about 9 h, so W1 is 8-10 h of Studio time, 1.5-2 working days of wall clock with overnight moderation waits; each later world is about the same. Roblox upload moderation adds hours of waiting overlapped with the next batch.

### 5.2 Risks

| # | Risk | Mitigation |
|---|---|---|
| 1 | `DiceWiring.luau` is 2777 lines of per-die logic keyed on server records; changing beat order breaks carried dice | carried dice keep beat order and `abilityIndex` meaning; one integrator owns the file; run `dice_wiring*.spec` after every hook |
| 2 | 7 of 16 pilot dice have placeholder movesets: no server `Mv` markers, so ability beats cannot be triggered in a match | build and review them in the lab; wire when the moveset lands (record in state file); do not invent mechanics |
| 3 | `tools/gen_dice_vfx_clips.py` (ClipData generator named in the ClipData header) is missing from the repo | tooling builder recreates `bake_clips.py` first; fall back to Luau tweens in `OrnamentPlayer` |
| 4 | Common/Rare parts never get Neon in `DiceModelService.paint` (also the existing Common `Accent` strips), so `OrnGlow` ornaments are dull on C/R | decided (O-021): keep it; the briefs do not rely on material glow for C/R (colour lerp + SoftGlow sprite), `paint` is not changed, the Common `Accent` strips are untouched |
| 5 | GLB colours are dropped by the Roblox importer; wrong suffix = grey part | suffix check in G2 reads `DiceAssets.Colors` after generation |
| 6 | Ornament protrusion or floating object overlaps neighbour cells or hides the top-face numerals | hard limits + G1/G2 measurement + capture with a full 15-cell board |
| 7 | VFX quality vs engine limits (<= 6 layers, lifetime <= 2 s, ~150 live): kit effects use more layers | copy the STRUCTURE (roles, timing, curves), merge same-role emitters, spread over beats; phone tier halves counts |
| 8 | 9 legacy/old models (e.g. R04 is the old R03 Volley build) and uncommitted worktree churn | builders touch only their folders; integrator checks `git status` paths before editing shared files |
| 9 | Concept art: no external image generator is in the loop | concept = icon + Blender blockout renders (ruling O-006) |
| 10 | Moderation rejects a GLB or sprite | resumable upload script, fix and re-upload as NEW asset; die keeps its TEMP model until Approved |
| 11 | Evolution looks (L01, L02, M01, S03 evo stages) not covered | deferred, listed in the state file (O-008) |
| 12 | Ornament silhouettes converging (two dice read the same at board distance) | section 4.2 matrix + G1 board render of all 16 dice (O-016) |
| 13 | Placeholder-moveset briefs inventing mechanics | beat names and visual durations only; real numbers come from `docs/DICE_MOVESETS_W1_NEW.md` (O-020) |
| 14 | Gems or pips hidden by an ornament | pip-grid and gem keep-outs (section 4.2), G2 pip-zone and gem-zone hit counts must be 0 |

### 5.3 Owner decisions (already ruled, change freely)

See rulings O-001 to O-027 in `docs/_archive/DICE_OVERHAUL_STATE.md`. The ones with most visual impact: floating objects are separate small assets attached at run time (O-003), the pilot is 16 dice without S04 (O-002), the dice idle animation is limited to the ornament (the cube never moves more than 0.2 stud) (O-005), evolution visuals wait for the pilot review (O-008), the silhouette uniqueness matrix (O-016).
