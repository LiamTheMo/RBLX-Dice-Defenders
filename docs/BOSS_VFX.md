# Boss VFX: the boss auras and the ability presentation

Look only: nothing here decides a drop, a damage number or a reward. The job record (studies, captures, reviews) lives in
`Assets/Models/Dice/reference/v1.00 Release/cutscene/` (`_job/` is the work folder).

## 1. Drop cutscenes

See [DROP_CUTSCENES.md](DROP_CUTSCENES.md) (`Play/DropFilms`). The older 9 s scenes of the retired boss Mythics were removed on 2026-12-27.

## 2. Boss abilities and standing looks (rebuilt 2026-12-23)

All 12 bosses use the dice recipe ([DICE_PROPS](DICE_PROPS.md)): modelled meshes on one shared palette, plus few particles. The server
schedules the abilities in `Shared/BossKits` and `Shared/BossAbilityLib`; `Effects/Boss/BossFxRegistry` routes every ability and object to
its module. A look can stand in for another variant per world, so go by the module, not the variant id.

| World | Boss | Module (`Effects/Boss/`) | Meshes (`tools/dice_props/`) |
|---|---|---|---|
| 1 | King Ant | KingAntFx | KAN |
| 1 | Mage Orc | MageOrcFx | MAG |
| 1 | Crimson Knight | CrimsonKnightFx | CRI |
| 2 | Scythe Demon | CrescentLordFx | SCY |
| 2 | Fist Demon | MeridianFistFx | FIS |
| 2 | Rainbow Demon | LotusOracleFx | LOT |
| 3 | Highway Hag | HighwayHagFx | HAG |
| 3 | Crimson Acrobat | CrimsonAcrobatFx | ACR |
| 3 | Void Seer | VoidSeerFx | VOI |
| 4 | Abyssal Tide | AbyssalTideFx | TID |
| 4 | Briar Sentinel | BriarSentinelFx | BRI |
| 4 | Seam Shifter | SeamShifterFx | SEA |
| Raid | Hex Emperor | HexEmperorFx | HEX |
| Raid 2 | High Roller | HighRollerFx | ROL |
| Raid 2 | Grand Magistrate | GrandMagistrateFx | JUD |
| Raid 2 | Storm Sovereign | StormSovereignFx | STO |
| Walls of Uruk | Cedar Keeper (Humbaba) | CedarKeeperFx | KEE |
| Walls of Uruk | Scorpion Guard | ScorpionGuardFx | STG |
| Walls of Uruk | Bull of Heaven | HeavenBullFx | TAU |
| The Black Flood | Black Ferryman | BlackFerrymanFx | FER |
| The Black Flood | Ereshka | EreshkigalFx | QOB, S11 (the die's own), wings from GAT |
| Walls of Uruk | King Gilga | GilgameshFx | GIL, and S08 (the die's own) |
| Walls of Uruk, The Black Flood | Ashtara | IshtarFx | MOR, and S09 (the die's own) |
| Walls of Uruk | Enkiru | EnkiduFx | CLW, and S10 (the die's own) |

- Each module says at the top of every section what the ability shows. Shared helpers: `BossFxKit.luau`.
- A boss with a second look (the drowned ones of The Black Flood) is the same module built twice: the scenes sit in `build(theme)`, and
  `DrownedLook.luau` has the colours, the names and the palette texture (`texture`, made by `tools/dice_props/drowned.py`).
- King Gilga: his armour carries a soft light of its own (`GilgameshFx`), else gold looks brown in the evening maps. His treasury (`GIL`) is
  golden ripples that open in the air (two, four, seven by phase) and shoot gold weapons and chains, point first. No blue and no brick on him.
- Mockups: `Assets/Models/Enemies/_v2/_boss_vfx_mockups/`; the bosses of Legends of Uruk: `Assets/Models/Dice/_overhaul_v3/uruk/RB5` to `RB15`.
- Clips: [BOSS_CLIPS](BOSS_CLIPS.md). `BossClipDirector` plays the entrance, phase changes, stagger and defeat.
- `BossObjectFx` is only a placeholder for an object no module claims.
- Seen in Studio 2026-12-23: every ability, phase change and defeat of all 12, on the World 1 Solo map. Not played: Co-op, 1v1, phones.
- Seen in Studio 2026-12-24: every ability, the entrances and the last phase of the three World 4 bosses and the raid boss Hex Emperor. Not seen: the defeats of Briar Sentinel and Seam Shifter, Co-op, 1v1, phones.
- Seen in Studio 2026-12-28: both Odysseys in real matches, among them the boat ride, the price cards and every step of Ereshka's gates. Not seen: two real players in Co-op, phones.
- The old effects and clips are in `Assets/Models/Enemies/_removed/BossOld_2026-12-23`. Nothing in the game uses them.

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
- New texture: generate, pass the two-reviewer moderation gate, upload to group 33284082 via Open Cloud, add a `FxTex_` key.
