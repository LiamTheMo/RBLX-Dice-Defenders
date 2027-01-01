# Sound list: the full redesign

601 entries: 315 die moves, 117 boss moments, 169 other sounds and tracks. Written 2026-12-26 from the live move data. The full sheets (exact hit times, clip names, what plays today) and the video clips are in `Assets/SFX/astra/` (not in git), the design rules in `BRIEF.md` there. State of the work: `PROGRESS.md` in the same folder.

Every sound is layered and fits its own die, boss or map. Anything heard often gets 3 to 5 variations.

## Music (12)

| Sound | When and how | Today |
|---|---|---|
| Lobby | KEEP: the owner likes it | keep |
| W1_RiftDungeon | World 1 | redo |
| W2_InfiniteRooms | World 2 | redo |
| W3_SpiralTown | World 3 | redo |
| W4_CursedSchool | World 4 | redo |
| Boss_W1 | Boss wave World 1 | new |
| Boss_W2 | Boss wave World 2 | new |
| Boss_W3 | Boss wave World 3 | new |
| Boss_W4 | Boss wave World 4 | new |
| Raid_Shibuya | Shibuya raid | redo |
| Raid_Culling | The Culling raid | redo |
| Battle | Duel and fallback | redo |

## New moments that have no sound of their own today (27)

| Sound | When and how | Today |
|---|---|---|
| MergeSnap | Two dice click together, before the merge ability starts. Heard at every merge: needs 5 variations. Satisfying, tactile, addictive. 250 ms | new |
| MergeCall | The name of the merge ability jumps out over the die. A short bright lift under MergeSnap. 300 ms, 3 variations | new |
| DuoReady | Co-op: your friend just merged, a gold call asks you to merge too. A question that wants an answer. 600 ms (borrows RuleOffer now) | new |
| DuoMerge | DUO MERGE! Both boards strike together. The biggest co-op moment: two motifs that lock into one chord, then a hit. 1800 ms (borrows ClashWin now) | new |
| BondLink | Two dice that belong together stand on the board: a line of light joins them. Two materials that melt into one tone. 1200 ms | new |
| JokerCopy | A die is wiped and becomes a copy of its neighbour. Card riffle, rubber stretch, snap. 700 ms | new |
| DangerAlert | An enemy is close to the base: red screen edges pulse. A tense low pulse, not an alarm. Loops every 1.0 s, every 0.65 s when it gets worse (borrows CutWarn now) | new |
| CloseCall | CLOSE CALL! The enemy falls at the last step. Relief and pride. 900 ms (borrows LawKept now) | new |
| PunchSwing | Your fist flies at the boss. Holding the button repeats it about 7 times a second: 4 variations, 80 to 120 ms, light | redo |
| PunchHit | The fist lands. Meaty comic hit, 5 variations, 150 ms, must stay pleasant for 100 hits | redo |
| PunchBig | Every tenth punch lands harder. 350 ms | new |
| PopupOpen | A die is pressed in a match and its card opens. 180 ms | new |
| PopupSwitch | Another die is pressed while the card is open. A page flick. 110 ms | new |
| PopupClose | The card closes. 130 ms | new |
| CoopSearch | Co-op menu: looking for a partner. A soft loop that breathes with the picture, 4 s, seamless, never annoying | new |
| CoopFound | A partner is found: the second card fills in. 900 ms, happy | new |
| MergeStreak | MERGE STREAK! Five quick merges: a giant die falls, shatters into dice shards and a ring rolls out. A short whistle down, a heavy glassy crash, small pieces settling. 1900 ms, order `Assets/SFX/streak/ORDER.md` | done 2026-12-31 |
| StatusFreeze | An enemy freezes. 160 ms, very quiet | new |
| StatusStun | Stunned: small stars. 160 ms | new |
| StatusRoot | Roots hold it. 180 ms | new |
| StatusVulnerable | Takes more damage: a crack in armour. 150 ms | new |
| StatusWeak | Weakened: air goes out. 160 ms | new |
| StatusPoison | A bubble and a hiss. 160 ms | new |
| StatusBurn | A small flare. 160 ms | new |
| StatusSlow | Heavy, tape slows down. 180 ms | new |
| StatusPull | Dragged back. 160 ms | new |
| StatusLink | A chain clicks in. 150 ms | new |

## Menus (16)

| Sound | When and how | Today |
|---|---|---|
| UiHover | Mouse over a button | redo |
| UiClick | Any button | redo |
| UiOpen | A menu opens | redo |
| UiClose | A menu closes | redo |
| UiPop1 | A tile pops in (3 variations: UiPop1 to 3) | redo |
| UiPop2 | see UiPop1 | redo |
| UiPop3 | see UiPop1 | redo |
| UiError | Refused: not enough money, locked | redo |
| UiEquip | A die is put in the team | redo |
| MarketBuy | Something is bought in a shop | redo |
| MarketSoldOut | Sold out | redo |
| HologramTeleport | A lobby hologram sends you to a place | redo |
| FlashVanish | The player dashes: gone | redo |
| FlashArrival | The player dashes: back | redo |
| LevelUp | Player level up | redo |
| Upgrade | A die is upgraded with gold, button can be held: 3 variations, 200 ms, pitch climbs with the level (NEW) | new |

## Rewards (37)

| Sound | When and how | Today |
|---|---|---|
| RewardBurst | Currency icons fly out | redo |
| RewardScatter | Dice and items fly out | redo |
| RewardPlop | An item lands | redo |
| RewardCollectCoin1 | Gold arrives, 3 variations | redo |
| RewardCollectCoin2 | see 1 | redo |
| RewardCollectCoin3 | see 1 | redo |
| RewardCollectGem1 | Gems arrive, 3 variations | redo |
| RewardCollectGem2 | see 1 | redo |
| RewardCollectGem3 | see 1 | redo |
| RewardCollectCrystal1 | Trait Crystals arrive, 3 variations | redo |
| RewardCollectCrystal2 | see 1 | redo |
| RewardCollectCrystal3 | see 1 | redo |
| RewardCollectXp1 | XP arrives, 3 variations | redo |
| RewardCollectXp2 | see 1 | redo |
| RewardCollectXp3 | see 1 | redo |
| RewardCollectToken | Raid Tokens arrive | redo |
| RevealSlam1 | Reward cards slam in, 3 layers that rise | redo |
| RevealSlam2 | see 1 | redo |
| RevealSlam3 | see 1 | redo |
| RevealWhoosh | A card flies | redo |
| RevealTick | The number counts up: one tick | redo |
| RevealTotal | The total is reached | redo |
| RevealCoin | Material of the card: gold | redo |
| RevealGem | gems | redo |
| RevealCrystal | crystals | redo |
| RevealXp | XP | redo |
| RevealItem | item | redo |
| RevealPotion | potion | redo |
| RevealDie | a die | redo |
| RevealToken | token | redo |
| RevealStamp | The rarity is stamped on | redo |
| RevealChargeLegendary | Charge before a Legendary | redo |
| RevealChargeMythic | Charge before a Mythic | redo |
| RevealChargeSecret | Charge before a Secret | redo |
| RevealSlamLegendary | A Legendary is shown | redo |
| RevealSlamMythic | A Mythic is shown | redo |
| RevealSlamSecret | A Secret is shown: the rarest thing in the game | redo |

## Match (16)

| Sound | When and how | Today |
|---|---|---|
| WaveStart | A wave starts: heard 10 to 30 times a match | redo |
| WaveClear | The wave is cleared | redo |
| MiniBossSpawn | An elite walks in | redo |
| BossWaveWarning | The boss wave starts | redo |
| MergeDenied | These two dice do not merge | redo |
| SummonDie | SUMMON is pressed and a die drops on the board: 4 variations, 300 ms (NEW: today each die uses a material pop) | new |
| EnemyDown | A normal enemy falls: 5 variations, 120 ms, quiet, juicy (NEW) | new |
| EliteDown | An elite falls, 500 ms (NEW) | new |
| EnemyLeak | An enemy reaches the base, a life is lost | redo |
| DiceHit1 | Fallback hit, 4 variations | redo |
| DiceHit2 | see 1 | redo |
| DiceHit3 | see 1 | redo |
| DiceHit4 | see 1 | redo |
| Victory | Stage cleared: fanfare | redo |
| Defeat | Stage lost: not cruel, wants a rematch | redo |
| GameOver | Endless run is over | redo |

## Raids (29)

| Sound | When and how | Today |
|---|---|---|
| CutWarn | A line shows where he will cut | redo |
| CutHit | The cut lands | redo |
| EmperorOpen | He opens up: hit him now | redo |
| PhaseUp | The boss enters the next stage | redo |
| BossBreak | His guard breaks under your punches | redo |
| ClashStart | A clash: hammer the button | redo |
| ClashPulse | Loop during the clash | redo |
| ClashWin | Clash won | redo |
| ClashLose | Clash lost | redo |
| DieStep | A die is dragged to another place | redo |
| ScoreUp | Score goes up, 3 variations | redo |
| ScoreUp2 | see ScoreUp | redo |
| ScoreUp3 | see ScoreUp | redo |
| RoundWon | Round won | redo |
| RoundLost | Round lost | redo |
| ClockLow | The clock runs low | redo |
| LastSeconds | Last seconds | redo |
| NextChampion | The next champion enters the arena | redo |
| RuleOffer | A rule card is offered | redo |
| RulePick | A rule is picked | redo |
| TaskReels | Task: slot reels | redo |
| DrumLit | A drum lights up | redo |
| TaskLaws | Task: laws | redo |
| LawKept | A law is kept | redo |
| LawBroken | A law is broken | redo |
| TaskCircuit | Task: circuit | redo |
| CircuitLink | Two points link | redo |
| SovereignStep | Storm Sovereign steps | redo |
| ThrownBack | He throws you back | redo |

## Rolls, evolution, traits (37)

| Sound | When and how | Today |
|---|---|---|
| Roll_Common | Roll cutscene Common, full score | new |
| Roll_Rare | Rare | new |
| Roll_Epic | Epic | new |
| Roll_Legendary | Legendary | new |
| Roll_Mythic | Mythic | new |
| SecretEclipse | Secret | new |
| Evolution | A die evolves, full scene | redo |
| MythicTrait | A Mythic trait is rolled, full scene | original, keep |
| SecretTrait | A Secret trait is rolled, full scene | original, keep |
| TraitClick1 | Trait reroll tick, up to 37 a second: 3 variations, tiny | original, keep |
| TraitClick2 | see 1 | original, keep |
| TraitClick3 | see 1 | original, keep |
| EvolveAbsorb1 | Materials fly into the die, 5 steps that rise | redo |
| EvolveAbsorb2 | see 1 | redo |
| EvolveAbsorb3 | see 1 | redo |
| EvolveAbsorb4 | see 1 | redo |
| EvolveAbsorb5 | see 1 | redo |
| TraitRiser, TraitSweep, TraitScatter, TraitPop, TraitReveal, MythicSparkle | The single layers of the Mythic trait scene, if you keep it in layers | new |
| TraitBlackout, SecretCrackle1 to 3 | The single layers of the Secret trait scene, if you keep it in layers | new |
| ShrineTwinkle1 | Wish shrine in the lobby, 3 variations | redo |
| EventRollScoreCommon to EventRollScoreSecret | Ashtara's roll on the Odyssey island: one continuous track per rarity from the first to the last frame, order `Assets/SFX/roll_event/v2/ORDER.md` | done 2026-12-31 |

## Secret drop scenes (10)

| Sound | When and how | Today |
|---|---|---|
| FilmSceneS04 + FilmScoreS04 | Drop of the Secret die Agrys | new film, [DROP_CUTSCENES](DROP_CUTSCENES.md) |
| FilmSceneS05 + FilmScoreS05 | Drop of the Secret die Yotta | new film, [DROP_CUTSCENES](DROP_CUTSCENES.md) |
| FilmSceneS02 + FilmScoreS02 | The Secret die Sokuno, rolled or dropped | new film, [DROP_CUTSCENES](DROP_CUTSCENES.md) |
| FilmSceneS07 + FilmScoreS07 | Drop of the Secret die True Mohido | new film, [DROP_CUTSCENES](DROP_CUTSCENES.md) |
| FilmSceneS03 + FilmScoreS03 | The Secret die Monarch Jino, rolled | new film, [DROP_CUTSCENES](DROP_CUTSCENES.md) |
| FilmSceneS06 + FilmScoreS06 | Drop of the Secret die Jagu | new film, [DROP_CUTSCENES](DROP_CUTSCENES.md) |
| FilmSceneS08 + FilmScoreS08 | The Secret die King Gilga, rolled on the event banner | new film, [DROP_CUTSCENES](DROP_CUTSCENES.md) |
| FilmSceneS09 + FilmScoreS09 | Drop of the Secret die Ashtara | new film, [DROP_CUTSCENES](DROP_CUTSCENES.md) |
| FilmSceneS10 + FilmScoreS10 | Drop of the Secret die Enkiru | new film, [DROP_CUTSCENES](DROP_CUTSCENES.md) |
| FilmSceneS11 + FilmScoreS11 | Drop of the Secret die Ereshka | new film, [DROP_CUTSCENES](DROP_CUTSCENES.md) |

## Ambience (8)

| Sound | When and how | Today |
|---|---|---|
| RiftAmbience | World 1 | redo |
| RoomsAmbience | World 2 | redo |
| SpiralAmbience | World 3 | redo |
| SchoolAmbience + SchoolGatePortal | World 4 and its gate | redo |
| ShibuyaAmbience + MetroHum | Shibuya raid and its metro | redo |
| CullingAmbience + BarrierGate | The Culling and its gates | redo |
| MarketStall | The market stall in the lobby | redo |
| AfkChamber | The AFK chamber: calm, slowly glowing (NEW) | redo |

## Bosses (16 bosses, 117 moments)

**King Ant (World 1).** Chitin plates, dry wing buzz, thousands of small legs, an insect king with royal weight.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- WingGale: Effect on the board: Swap+Silence
- BroodSac: Effect on the board: Summon
- Chrysalis: Effect on the board: Regen
- Updraft: Effect on the board: Ward
- HiveFrenzy: Effect on the board: Dive+Haste
- Devour: Effect on the board: Consume+Shield

**Mage Orc (World 1).** Bone charms, a staff on stone, green and purple hex fire, war drums.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- GravityHymn: Effect on the board: Slow
- RaiderCall: Effect on the board: Summon
- HellfireMeteor: Effect on the board: Mark
- WarChant: Effect on the board: Ward
- HexBarrier: Effect on the board: Shield+ShieldAura

**Storm Sovereign (The Culling, stage 3).** 400 years of thunder. A staff, drum skins, real lightning, a beast of electricity.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- SkySpear: Effect on the board: Slash
- ChargeMarks: Effect on the board: Mark
- StormAnchor: Effect on the board: Slow+Silence
- ThunderBeast: Effect on the board: Slash+Slow

**Grand Magistrate (The Culling, stage 2).** A court room, a giant gavel, iron docks, golden scales. Cold law.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- GavelFall: Effect on the board: Silence
- VerdictSeal: Effect on the board: Mark
- IronDock: Effect on the board: Silence
- ScalesOfLaw: Effect on the board: Shuffle+Silence

**High Roller (The Culling, stage 1).** Pachinko, slot reels, neon, disco drums, a jackpot that hits you.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- ReelDrop: Effect on the board: Slash
- TokenRain: Effect on the board: Silence
- LuckyDoors: Effect on the board: Slash
- JackpotPunch: Effect on the board: Shuffle+Slow

**Crimson Knight (World 1).** Full plate, a great sword, a cape in the wind, a low horn. Cold, silent, professional.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- BladeRush: Effect on the board: Dive+Slash
- ShadowRanks: Effect on the board: Summon
- ParryStance: Effect on the board: Ward
- VowMark: Effect on the board: Mark
- CrimsonFury: Effect on the board: Haste+Shield

**Hex Emperor (Shibuya raid, three stages).** The king of curses. Invisible cuts, a bone shrine, a fire arrow with total silence before it. The scariest thing in the game.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- SeveringLine: Effect on the board: Slash+Slash
- WeighingCut: Effect on the board: Mark
- CinderArrow: Effect on the board: Silence
- BoneShrine: Effect on the board: Silence

**Rainbow Demon (World 2).** Golden fans, ice lotus, thin cold bells, a smile with nothing behind it.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- FrostFans: Effect on the board: Slash
- FrozenLotus: Effect on the board: Slow
- RimeNeedles: Effect on the board: Mark
- WinterMirror: Effect on the board: Ward
- PaleGarden: Effect on the board: Silence

**Scythe Demon (World 2).** Two bone scythes, blood that slices like glass, poison steam, fast circles.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- TwinReap: Effect on the board: Silence
- VenomBloom: Effect on the board: Slow
- ReapingGuard: Effect on the board: Ward+Regen
- CrimsonGyre: Effect on the board: Slash+Slow

**Fist Demon (World 2).** Bare fists, a compass of snow under his feet, drum skins, shock waves. Joyful violence.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- MeridianCompass: Effect on the board: Slow
- SkyHammer: Effect on the board: Silence
- PulseStep: Effect on the board: Haste
- FaultlineKick: Effect on the board: Swap

**Highway Hag (World 3).** Night road, tyre screech made from hair and bone, a toll booth, tunnel echo.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- HighwayDash: Effect on the board: Dive+Haste
- HairSnare: Effect on the board: Slow
- EmberToll: Effect on the board: Mark
- TunnelHowl: Effect on the board: Silence+Summon

**Crimson Acrobat (World 3).** Red silk, a circus drum roll, heels, applause that sounds like rain.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- CrimsonPirouette: Effect on the board: Slash+Swap
- TrapezeVault: Effect on the board: Dive+ShieldAura
- HatTrick: Effect on the board: Silence
- GrandFinale: Effect on the board: Slow+Haste

**Void Seer (World 3).** Reverse tones, an eye in space, deep vacuum, a voice free alien chant made of synths.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- VoidPalm: Effect on the board: Slash
- EchoStep: Effect on the board: Dive+Ward
- FateSpiral: Effect on the board: Mark
- Singularity: Effect on the board: Swap+Silence

**Seam Shifter (World 4).** Stitches, clay skin, thread through cloth, a broken music box. Same family as die S07.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- SoulTwist: Effect on the board: Swap+Shuffle
- SoulSurge: Effect on the board: Dive+Haste
- StitchedIdol: Effect on the board: Silence
- TrueForm: Effect on the board: Heal+Ward

**Abyssal Tide (World 4).** A sea monster in a school. Heavy surf, barnacles, whale depth.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- TidalSurge: Effect on the board: Slash+Haste
- ShoalStorm: Effect on the board: Summon
- PearlShell: Effect on the board: Silence
- DrownedShore: Effect on the board: Slow+Heal

**Briar Sentinel (World 4).** Wood armour, roots, thorn balls, a flower cannon. Old forest anger.

- ENTRANCE: He walks in, the camera shows him
- DEATH: He falls
- PHASES: Phase 2 at 1/3 of his health lost, phase 3 at 2/3: a short roar made of instruments
- RootLash: Effect on the board: Silence
- ThornOrbs: Effect on the board: Slash+Swap
- LeechBuds: Effect on the board: Mark
- LotusCannon: Effect on the board: Silence+ShieldAura

## Dice (77 dice, 315 moves)

### Secret

**Sarpon** (S01). An alien mothership. Deep hull hum, a beam that sings in odd intervals, gravity that lets go.

- basic attack: Beam deals 100% damage, pulls enemies back 5%.
- skill: Every 8th hit throws an enemy back 30%, +300% damage.
- merge ability (Abduction): Drags all enemies back 15%: 240% damage per pip.
- ultimate: Mothership: all enemies freeze 2.5s, 700% damage.
- evolution 1: Each hit: 2 small UFOs shoot too, 50% damage.
- evolution 2: Each hit also hits all enemies for 25%.

**Sokuno** (S02). The king of curses. A shrine bell, kitchen knife precision, countless cuts, fire that opens like a gate.

- basic attack: Cuts 3 enemies: 100%, then 40%. They bleed.
- skill: Every 4th hit cuts 8% of enemy health.
- merge ability (Fire Arrow): Explodes on the 4 toughest enemies: 900% damage per pip.
- ultimate: Shrine slashes all: 500% damage, then 80%/s for 6s.
- evolution 1: Each hit cuts 4 more enemies: 50% damage.
- evolution 2: Every 6s: slashes all enemies, 600% damage.

**Monarch Jino** (S03). The shadow monarch. A cold empty hall, an army that rises from the floor, chains, a crown of blue black fire.

- basic attack: Shadow bolts deal 100% damage.
- skill: Every 10th hit: all enemies lose 10% health.
- merge ability (Shadow Army): Shadows strike all enemies: 340% damage per pip.
- ultimate: Arise! 600% damage, fallen enemies fight for 11s.
- bond: With Agrys: +60% damage, +30% attack speed.
- evolution 1: Every 6s: 900% to the toughest, 150% to all.
- evolution 2: Every 3rd bolt bounces to 4 enemies: 180% damage.

**Agrys** (S04). The blood red commander. A noble long sword, ruby glass, a flying blade that answers, church weight.

- basic attack: Cuts 3 enemies: 100%, then 40% damage.
- skill: Every 6th hit: sword bounces to 4 enemies, 140% damage.
- merge ability (Sword Storm): Swords hit 8 random enemies: 500% damage per pip.
- ultimate: Slashes the toughest enemy: 2200% damage, +50% per kill.
- bond: With Monarch Jino: +60% damage, +30% attack speed.
- evolution 1: Every 4th hit: 4 swords strike, 110% damage each.
- evolution 2: Each slash hits again for 80% damage.

**Yotta** (S05). A sworn blade and the queen of curses. A pure bell tone and a monstrous second layer under it, pink love beam.

- basic attack: Sworn blade deals 100% damage.
- skill: Every 4th hit: Rikka claws the toughest, 300% damage.
- merge ability (Pure Love): Love beam hits all enemies: 360% damage per pip.
- ultimate: Rikka arrives: all dice +80% damage for 10s.
- bond: With Tajii: +80% damage, +40% attack speed.
- evolution 1: Every 3rd hit: 4 blades strike, 90% damage each.
- evolution 2: Every 8s: 500% to all enemies, +25% damage taken.

**Jagu** (S06). A volcano spirit. Cracking rock crust, thick lava, a pressure vent, a meteor that turns the sky.

- basic attack: Lava burns enemies: 30% damage/s for 5s.
- skill: Every 5th hit: lava pool, 70% damage/s for 4s.
- merge ability (Volcano): Erupts under all enemies: 260% damage per pip, 5s burn.
- ultimate: Giant meteor hits all enemies: 800% damage, 6s burn.
- bond: With Nonamin: all dice deal +60% damage.
- evolution 1: Every 7s: erupts on all enemies, 250% damage.
- evolution 2: Every 9s: 600% to all enemies, +25% damage taken.

**True Mohido** (S07). Idle transfiguration. Stitches, needles, cloth, flesh made of clay, a broken music box. Playful and wrong.

- basic attack: Stitched fists deal 100% damage.
- skill: Every 4th hit stuns 3 random enemies 1s, 110% damage.
- merge ability (Sew): Absorbs any other same-pip die: its powers, +25% damage.
- ultimate: Soul blast: 700% to all enemies, +25% damage taken.
- evolution 1: Holds 3 dice. Every 3rd hit: 4 needles, 90% damage.
- evolution 2: Holds 4 dice. Every 7s: 400% damage to all.

### Mythic

**Komysh** (M01). A night king and his dragon. Black iron, purple fire, wide wings, a throne room bell.

- basic attack: Fire hits 3 enemies: 100%, then 50% damage.
- skill: Every 6th hit: all enemies take +30% damage for 5s.
- merge ability (Dragon Breath): Blasts all enemies: 240% damage per pip, 4s burn.
- ultimate: Roar freezes all enemies 1.5s: 700% damage.
- evolution 1: Every 7s: scorches all enemies, 250% damage.
- evolution 2: Every 5s: bigger blast on all enemies, 350% damage.

**Tenjiru** (M02). The sun dance. A blade that rings like a bell in morning air, bright fire ribbons, breath, hope.

- basic attack: Sun slash hits 3 enemies: 100%, then 30%.
- skill: Every 8th attack slashes all enemies: 120% damage.
- merge ability (Sun Dance): Slashes 6 front enemies: 550% damage per pip.
- ultimate: Sunrise: 600% damage and 1.5s stun to all enemies.
- evolution 1: Every 4th attack also hits all enemies: 90% damage.
- evolution 2: 60% chance to hit again for 100% damage.

**Okoron** (M03). A possessed demon at full throttle. Engine, claws, chains, a heartbeat that speeds up.

- basic attack: Each hit: +5% attack speed, stacks 12 times.
- skill: Every 12th hit charges through all enemies: 150% damage.
- merge ability (Full Throttle): Rams 7 random enemies: 480% damage per pip.
- ultimate: Turbo: +80% attack speed for 8s.
- evolution 1: Each hit also claws 2 more enemies: 40% damage.
- evolution 2: Each hit strikes again for 50% damage.

**Gajou** (M04). Infinity. Blue pulls in, red pushes out, purple deletes. Extreme quiet before the hit, then more than the speakers can hold.

- basic attack: Only one on your board? 10x damage!
- skill: Every 4th hit: Hollow Purple, 250% area damage.
- merge ability (Infinity): Stops all enemies for 2s: 1200% damage per pip.
- ultimate: Infinite Void: 5000% damage to all, 2s stun.
- evolution 1: Every 8th hit opens a void: 150% damage/s for 5s.
- evolution 2: Every 2nd hit: Red deals +200% damage.

**Hasoko** (M05). A card magician. Card riffle, a stretchy gum sound, a crooked music box, a laugh made from strings.

- basic attack: Razor cards deal 100% damage.
- skill: Every 5th card deals +250% damage.
- merge ability (Joker): Drag onto a same-pip die to copy it.
- ultimate: Card storm hits all enemies: 700% damage.
- evolution 1: Each hit throws 3 more cards: 35% damage each.
- evolution 2: 50% chance to hit again for 100% damage.

**Honamy** (M06). Growing roots. Wood that creaks and grows, wet leaves, flowers that open with a glassy bloom, then a giant spike.

- basic attack: Roots deal 100% damage.
- skill: Every 30s: +1 pip, becomes a random die.
- merge ability (Flower Field): Roots stab all enemies: 300% damage per pip.
- ultimate: Giant flower blasts all enemies: 700% damage.
- evolution 1: Grows every 23s. Every 4th hit: 200% area damage.
- evolution 2: Grows every 17s. Every 8s: 350% damage to all.

**Tajii** (M07). A man with no magic, only weapons. Chain, spear, split soul blade, bare hands. Dry, close, brutally real, no magic sparkle.

- basic attack: Hits the toughest enemy, +40% damage to bosses.
- skill: Every 4th hit deals +300% damage.
- merge ability (Heaven Spear): Pierces the 3 toughest enemies: 1000% damage per pip.
- ultimate: Gigantic hit: 2600% damage to the toughest enemy.
- bond: With Yotta: +80% damage, +40% attack speed.
- evolution 1: Hits remove 4% of enemy health.
- evolution 2: Every 3rd hit cuts 3 enemies: 200% damage.

**Gatoh** (M08). Thousands of spirits. A swirling dark swarm, underwater murmur, a spiral that compresses to one point.

- basic attack: Each kill: +3% damage, stacks 20 times.
- skill: Every 5th hit: spirits bite 4 enemies, 90% damage.
- merge ability (Spirit Flood): Hits all enemies: 260% damage per pip, 40% slow.
- ultimate: Uzumaki blasts all enemies: 800% damage.
- evolution 1: Every 2nd hit: 3 more spirits bite, 80% damage.
- evolution 2: Every 6s: spirit storm, 200% damage/s, 40% slow.

**Nonamin** (M09). A salary man with a wrapped blunt blade. A wristwatch tick, 7 to 3 ratio, one exact chop, office calm and then overtime rage.

- basic attack: Blunt blade deals 100% damage.
- skill: Every 7th hit: 700% damage to the toughest enemy.
- merge ability (Overtime): All dice: +50% damage for 3s per pip.
- ultimate: Gigantic cut: 2600% damage to the toughest enemy.
- bond: With Jagu: all dice deal +60% damage.
- evolution 1: Every 7s: stuns all enemies 1s, 220% damage.
- evolution 2: Every 7th hit: 500% damage, removes 20% health.

### Legendary

**Borru** (L01). A shark beast. Rushing water, heavy tail, jaws like a steel trap.

- basic attack: Bites the toughest enemy for 100% damage.
- skill: Every 5th attack dives: +200% damage, 1s stun.
- merge ability (Feeding Frenzy): Bites 8 random enemies: 400% damage per pip.
- ultimate: Devours the toughest enemy: 2200% damage.
- evolution 1: Every 2nd hit slashes 3 more enemies: 90% damage.

**Kargolan** (L02). An orc warlord mage. War drums, bone charms, thick orange fire, meteors.

- basic attack: Fireballs: 100% damage, 35% to nearby enemies.
- skill: Every 6th hit pulls enemies in and explodes: 150% damage.
- merge ability (War Song): All dice: +40% damage for 3s per pip.
- ultimate: Meteors hit all enemies: 600% damage, 40% slow.
- evolution 1: Every 8s: burns all enemies, 60% damage/s for 5s.

**Kakushido** (L03). Moon breathing. A cold long blade, many small crescent rings, a six string instrument like a biwa, blood moon.

- basic attack: Moon slashes hit 3 enemies: 100%, then 25%.
- skill: Every 4th attack slashes 4 random enemies: 60% damage.
- merge ability (Moonfall): Slashes 6 front enemies: 500% damage per pip.
- ultimate: Blood moon slashes all enemies: 600% damage.
- evolution 1: Every 6s: all enemies bleed, 160% damage/s for 5s.

**Anmo** (L04). A dream train. Steam, rail clack, sleepy music box, a whistle that bends out of tune.

- basic attack: Dream hits deal 100% damage.
- skill: Full row? Its dice deal +40% damage.
- merge ability (Sweet Dreams): All enemies sleep for 2s: 200% damage per pip.
- ultimate: Train hits all enemies: 600% damage, pushes back 10%.
- evolution 1: Every 6s: the train hits all enemies, 200% damage.

**Vemora** (L05). A titan robot. Hydraulics, plate steel, rockets, footsteps that move the camera.

- basic attack: Stomps: 100% damage, 30% to nearby enemies.
- skill: Every 5th stomp shakes all enemies: 60% damage.
- merge ability (Mega Stomp): Flattens 5 front enemies: 500% damage per pip, 1.5s stun.
- ultimate: Smashes all enemies: 500% damage, 1.5s stun.
- evolution 1: Each hit fires 3 missiles: 60% damage each.

**Raikashi** (L06). A ghost girl outside of her body. Doubled soft hits, a phone line crackle, a sad high tone that turns into rage.

- basic attack: Every shot hits again for 40% damage.
- skill: Every 4th shot: her ghost hits for 250% damage.
- merge ability (Haunting): Ghosts hit the 5 toughest enemies: 600% damage per pip.
- ultimate: Goes wild: +100% damage, +50% speed for 8s.
- evolution 1: Each hit: ghost hits the toughest enemy, 90% damage.

**Kanjako** (L07). A sealing cube. Wooden puzzle clicks, folding panels, air sucked shut, total silence for one beat.

- basic attack: Cursed blasts deal 100% damage.
- skill: Every 10s: a barrier slows nearby enemies 60% for 4s.
- merge ability (Prison Realm): Freezes all enemies for 2.5s: 150% damage per pip.
- ultimate: Freezes all enemies 2.5s. All dice: +50% attack speed.
- evolution 1: Every 7s: freezes all enemies 1s, 220% damage.

**Mahuragu** (L08). The wheel. A heavy bronze wheel that turns one notch with a perfect clunk, then a slash that ignores the world.

- basic attack: Each hit: +1.2% damage, stacks 50 times.
- skill: Every 6th hit: the wheel turns, +400% damage.
- merge ability (Adaptation): Slashes all enemies: 280% damage per pip.
- ultimate: World-cutting slash: 2000% damage to the toughest enemy.
- evolution 1: Every 3rd hit blasts nearby enemies: 160% damage.

**Hagurama** (L09). A court that kills. Gavel, wooden benches, iron collar, a golden executioner sword.

- basic attack: Gavel hits deal 100% damage.
- skill: Every 5th hit: Guilty! 1s stun, +20% damage taken.
- merge ability (Death Sentence): 200% damage per pip, finishes enemies below 20% health.
- ultimate: Death penalty: 2000% damage to the toughest enemy.
- bond: With Tsakuma: all dice deal +40% damage.
- evolution 1: Every 6s: stuns all enemies 1s, 220% damage.

**Tsakuma** (L10). A star with mass. A bent sub tone, orbiting rocks, light that falls inward, then a dense punch.

- basic attack: Stars: 100% damage, 35% to nearby enemies.
- skill: Every 5th star smashes the toughest enemy: 250% damage.
- merge ability (Star Rage): Star bounces through 6 enemies: 400% damage per pip.
- ultimate: Black hole crushes all enemies: 600% damage.
- bond: With Hagurama: all dice deal +40% damage.
- evolution 1: Every 7s: black hole, 140% damage/s and 35% slow.

**Neoyo** (L11). Time in frames. A camera shutter, film rattle, everything stops, then the missing frames hit at once.

- basic attack: Strikes 20% faster than normal dice.
- skill: Every 6th hit freezes the enemy 0.8s, +150% damage.
- merge ability (Fast Forward): All dice: +45% attack speed for 3s per pip.
- ultimate: Time stops: all enemies freeze 2s, 500% damage.
- evolution 1: Each strike hits again for 70% damage.

**Mechumaro** (L12). A puppet robot. Wires pulled tight, servo motors, a charging palm cannon, a giant core.

- basic attack: Palm cannon deals 100% damage.
- skill: Every 8th shot: a laser hits all enemies, 120% damage.
- merge ability (Puppet Strings): All enemies: 40% slower, +30% damage taken for 5s.
- ultimate: Giant robot blasts all enemies: 600% damage, 1s stun.
- bond: With Dogan: all dice deal +40% damage.
- evolution 1: Every 3s: a spare robot hits all enemies, 90%.

**Dogan** (L13). An ocean domain. Warm beach surf, schools of fish, a deep swallow.

- basic attack: Fish bite 10% faster than normal dice.
- skill: Every 4th hit: fish bite 4 random enemies, 80% damage.
- merge ability (Big Wave): Pushes all enemies back 10%: 220% damage per pip.
- ultimate: 500% damage to all, eats enemies below 20% health.
- bond: With Mechumaro: all dice deal +40% damage.
- evolution 1: Every 7s: floods the lane, 160% damage/s, 30% slow.

### Epic

**Balion** (E01). Shadow summoner. A black liquid floor, a whisper made of wind, armour that rises out of ink.

- basic attack: Copies your highest die's pips, minus 2.
- skill: 30% chance to hit again for 100% damage.
- merge ability (Shadow Soldier): Shadow of your best die: 100% damage this wave.

**Arkitex** (E02). Stone statue god. Massive granite moves, a deep choir pad made of strings, a crush of gravity.

- basic attack: Stone bolts: +32% damage, 25% slower.
- skill: Every 6s: freezes the front enemy 1.5s, 200% damage.
- merge ability (Kneel!): Crushes all enemies: 260% damage per pip, 1s stun.

**Berukka** (E03). Ice elf archer. A frozen bow string, thin ice that sings, a wide freezing lake.

- basic attack: Ice arrows slow enemies by 20% for 1.5s.
- skill: Every 5th arrow bounces to 4 enemies: 100% damage.
- merge ability (Deep Winter): Freezes all enemies for 2s: 150% damage per pip.

**Rangoko** (E04). Flame tiger sword. A roaring furnace, a blade through fire, a tiger made of drums and flame, not voice.

- basic attack: Hits burn enemies: 9% damage/s for 3s.
- skill: Every 6s: burns explode for 100% of what's left.
- merge ability (Flame Tiger): Blasts all enemies: 240% damage per pip, 4s burn.

**Gyamai** (E05). A flail and beads. Heavy iron chain, a spiked ball that drags, temple stone, solemn.

- basic attack: Flail hits 2 enemies: 100%, then 30% damage.
- skill: Every 8s: cracked ground deals 80% damage/s for 4s.
- merge ability (Stone Crusher): Crushes the 3 front enemies: 800% damage per pip.

**Sonemo** (E06). Wind sword. Several blades of air, pressure drops, shredded leaves, a gale.

- basic attack: Slashes 3 enemies for 100% damage each.
- skill: Every 3rd attack slices the toughest enemy: 400% damage.
- merge ability (Hurricane): Slashes 9 random enemies: 700% damage per pip.

**Ayosei** (E07). Green psychic force. A bent low tone, rocks lift and tremble, a sudden slam of nothing.

- basic attack: Psychic blasts: +64% damage, 30% slower.
- skill: Every 7s, pulls 5 enemies back 12%.
- merge ability (Mind Blast): Throws all enemies back 15%: 160% damage per pip.

**Beetavin** (E08). A ghost composer. Out of tune piano strings, church organ wind, falling notes. Grand and wrong.

- basic attack: Notes deal 100% damage.
- skill: Every 6th note: ghosts hit 6 random enemies, 70% damage.
- merge ability (Symphony): All dice: +40% attack speed for 3s per pip.

**Mr. Shrumpy** (E09). A shrimp with a one inch punch. A tiny click of quiet, a cavitation snap, then a huge underwater boom.

- basic attack: Giant punches: +160% damage, 60% slower.
- skill: Every 3rd punch: 100% area damage, 1s stun.
- merge ability (One Big Punch): Hits the toughest enemy: 900% damage per pip.

**Magumo** (E10). Shadow beasts. Ink splashes, wolf paws, many bites, an owl made of thunder.

- basic attack: Each bite: +6% attack speed, stacks 5 times.
- skill: Every 8s: thunder stuns 3 enemies 1s, 250% damage.
- merge ability (Pack Hunt): Bites the 6 weakest enemies: 500% damage per pip.

**Mohido** (E11). Soul clay. Wet clay twists, stretching skin, a soft pop into a new shape. Disturbing but not gore.

- basic attack: Cursed hands deal 100% damage.
- skill: Every 4th hit removes 5% of enemy health.
- merge ability (Soul Shift): All enemies lose 5% health per pip.

**Itodory** (E12). Black Flash. Two layers a hair apart: a dull fist, then black red lightning that rips.

- basic attack: Cursed punches deal 100% damage.
- skill: 20% chance of a Black Flash: +200% damage.
- merge ability (Black Flash): Black Flash hits 4 front enemies: 700% damage per pip.

### Rare

**Go Gunho** (R01). A strict judge hunter. Gun metal and gavel in one, a seal stamp, no fun allowed.

- basic attack: Each hit: enemy takes +8% damage, stacks 3 times.
- skill: Finishes enemies below 10% health.
- merge ability (Judgement): Hits the toughest enemy: 1700% damage per pip.

**Yoo Janhu** (R02). Money. Coin purse, paper bills, a chest lid. Rich and a little smug.

- basic attack: Its kills pay +25% MP.
- skill: Pays 50% of a summon every wave.
- merge ability (Payday): Pays 100% of your next summon.

**Mini Borru** (R03). Ant queen brood. Chitin clicks, tiny legs, an egg that splits, small jaws.

- basic attack: Every 3rd bite jumps to 1 more enemy: 60% damage.
- skill: Every 8s: ants bite 6 random enemies, 140% damage.
- merge ability (Hatch): Adds 1 free ant to your board.

**GateHound** (R04). Three headed hell hound. Chain collar, blue fire breath, three jaws that snap one after the other. No voice, build the growl from metal and drums.

- basic attack: Bites 3 different enemies for 100% damage.
- skill: Every 3rd attack bleeds 3 enemies: 40% damage/s.
- merge ability (Hell Bite): Bites 3 front enemies: 800% damage per pip.

**Maichiru** (R05). Cold mist. Soft hiss, small ice crystals, everything muffled, then a clean slice.

- basic attack: 20% chance to slow enemies by 25%.
- skill: Every 6th hit freezes the enemy for 1s.
- merge ability (Mist Prison): Freezes all enemies for 2s: 100% damage per pip.

**Shanobo** (R06). Butterfly poison. Paper thin wings, sweet glass harp, an acid fizz under the beauty.

- basic attack: Hits poison: 13% damage/s, stacks 4 times.
- skill: Kills explode: 150% damage to nearby enemies.
- merge ability (Butterfly Venom): Poisons all enemies: 60% damage/s per pip for 6s.

**Tengar** (R07). Festival bombs. Taiko, firework fuse, a flashy bang with sparkle. Showman.

- basic attack: Bombs: 100% damage, 35% to nearby enemies.
- skill: Every 4th bomb: 100% area damage, 0.5s stun.
- merge ability (Flashy Finish): Blasts all enemies 3 times: 110% damage per pip.

**Nazuka** (R08). Burning blood claws. Scratches on bamboo, pink fire that flares, playful but wild.

- basic attack: Claws slow the enemy by 10% for 1.5s.
- skill: Every 4th hit burns nearby enemies: 40% damage/s for 4s.
- merge ability (Blood Fire): Burns all enemies: 60% damage/s per pip for 5s.

**Eiru** (R09). Ballet kicks in silk. Fabric whip, a light spin, a pointed heel hit. Elegant.

- basic attack: Kicks: 100% damage, 60% to a second enemy.
- skill: Every 4th attack kicks 3 more enemies: 90% damage.
- merge ability (Silk Dance): Kicks 7 random enemies: 360% damage per pip.

**Jejo** (R10). An evil eye. Stone lids grind, a thin beam that makes the ears itch, a wet blink.

- basic attack: Each hit: enemy takes +8% damage, stacks 3 times.
- skill: Every 6th hit blasts nearby enemies: 150% damage.
- merge ability (Evil Eye): Toughest enemy loses 10% health per pip.

**Ren Sawa** (R11). A bass guitar. Growling bass string slap, amp hum, a pick scrape, a speaker cone thump.

- basic attack: Notes deal 100% damage.
- skill: Every 4th note: 100% area damage, 30% slow.
- merge ability (Encore): Hits all enemies: 200% damage per pip, 50% slow.

**Zuumo** (R12). Umbrellas. Canvas pops open, wooden ribs click, a stab, light rain, a friendly ghost.

- basic attack: Umbrella hits 2 enemies: 100%, then 55% damage.
- skill: Every 4th throw skewers 3 more enemies: 100% damage.
- merge ability (Umbrella Rain): Stabs 5 front enemies: 500% damage per pip.

**Chazo** (R13). Blood arrows. A pressurised hiss, a needle thin jet, a comet tail, glassy impact.

- basic attack: Beam pierces 4 enemies: 100%, then 40% damage.
- skill: Every 8th hit fires a giant beam: +400% damage.
- merge ability (Blood Comet): All enemies bleed: 70% damage/s per pip for 5s.

**Ijachy** (R14). A black curtain. Heavy cloth falls, sound dies in the room, ink drips.

- basic attack: Every 3s, a curtain: 50% damage/s, 15% slow.
- skill: Every 10s: all enemies take +20% damage for 5s.
- merge ability (Nightfall): Giant curtain: 100% damage/s per pip, 30% slow.

**Tadoh** (R15). Clap swap. One big wet clap with a room behind it, a pop, two bodies change places.

- basic attack: Claps: 100% damage, 70% to a second enemy.
- skill: Every 6th clap hits 3 more enemies: 150% damage.
- merge ability (Boogie Woogie): Swaps places: nearby dice +50% damage, 4s per pip.

**Mei Mou** (R16). Heavy coins and an axe. Fat gold bars, a cash drawer, one clean chop. Expensive.

- basic attack: Heavy coins: +40% damage, 20% slower.
- skill: Every 8s: 2 coins hit the toughest enemy, 200% each.
- merge ability (Big Spender): All dice: +35% damage for 3s per pip.

### Common

**Jouha** (C01). Pure mana. A purple crystal that hums like a wet wine glass, then cracks. Clean, bright, young hero.

- basic attack: Mana bolts deal 100% damage.
- skill: Every 5th hit explodes: 150% area damage.
- merge ability (Mana Burst): Hits all enemies: 300% damage per pip.

**E-Rank Jino** (C02). Two cheap steel daggers and quick feet. Thin fast metal, cloth snaps, no weight, all speed.

- basic attack: Attacks 75% faster than normal dice.
- skill: Every 6th stab deals +100% damage.
- merge ability (Dagger Rush): Slashes 6 random enemies: 450% damage per pip.

**Tonkuma** (C03). A frost giant hammer. Slow swing you can feel coming, stone and packed snow breaking, a low body hit.

- basic attack: Heavy punches: +90% damage, 45% slower.
- skill: Smashes 3 front enemies: 400% damage, 1.5s stun.
- merge ability (Earthquake): Shakes all enemies: 120% damage per pip, 1.2s stun.

**Kesako** (C04). A snake. Dry scales, a rattle, fangs that click shut, wet venom that fizzes.

- basic attack: Hits 2 enemies for 100% damage each.
- skill: Second hit bleeds: 30% damage/s for 4s.
- merge ability (Venom Cloud): Poisons all enemies: 70% damage/s per pip for 5s.

**Tai-Gyo** (C05). A huge bow. Wood creaks under tension, a deep string release, one heavy arrow that flies far.

- basic attack: Shoots the toughest enemy for 100% damage.
- skill: Every 3rd arrow also pierces 3 enemies: 80% damage.
- merge ability (Giant Arrow): Hits the toughest enemy: 1600% damage per pip.

**Giryo** (C06). Flowing river water with an edge. Round swirl, a blade hidden in the splash.

- basic attack: Water hits slow enemies by 15% for 1.5s.
- skill: Every 4th hit splashes 3 more enemies: 80% damage.
- merge ability (Tidal Wave): Pushes all enemies back 10%: 150% damage per pip.

**Zanitzu** (C07). Lightning in one step. Silence, static on the skin, then a white crack and a short thunder.

- basic attack: Lightning strikes 15% faster than normal dice.
- skill: Every 4th hit chains to 2 more enemies: 70% damage.
- merge ability (Thunderclap): Chains through 5 enemies: 350% damage per pip, 1s stun.

**Inasuki** (C08). A wild boar with two chipped swords. Saw teeth on metal, stomps, rough and messy.

- basic attack: Slashes 2 different enemies for 100% damage.
- skill: Every 6th attack slashes the front enemy: 300% damage.
- merge ability (Boar Rush): Rams 4 front enemies: 600% damage per pip, 4s bleed.

**Kesugo** (C09). Crows. Dry feathers, many wings, hard beak knocks on bone. Dark and quick.

- basic attack: Pecks the front enemy for 100% damage.
- skill: Every 6s: toughest enemy takes +20% damage for 6s.
- merge ability (Crow Flock): Crows peck 5 random enemies: 450% damage per pip.

**Matsury** (C10). A ribbon sword. Long silk whip, a springy metal ribbon, a warm sweet chime when it helps the team.

- basic attack: Whips 2 enemies: 100%, then 40% damage.
- skill: Every 3rd whip hits 3 more enemies: 50% damage.
- merge ability (Love Power): All dice: +25% damage for 3s per pip.

**Turbo Gram** (C11). A sprinting ghost granny turned turbo. Slapping feet, wind doppler, a small engine that winds up.

- basic attack: Each hit: +6% attack speed, stacks 5 times.
- skill: Every 7th hit dashes through 3 enemies: 80% damage.
- merge ability (Turbo Mode): All dice: +30% attack speed for 3s per pip.

**Mamu** (C12). Telekinesis. Air pulls inward, objects rattle, then everything is thrown at once.

- basic attack: Psychic slaps deal 100% damage.
- skill: Every 5th hit pushes the enemy back 5%.
- merge ability (Psychic Throw): Throws 3 front enemies back 20%: 400% damage per pip.

**Saika** (C13). Paper charms. Crisp paper flutter and slap, a wax seal, a small temple bell.

- basic attack: Paper charms deal 100% damage.
- skill: Hit enemies take +10% damage for 3s.
- merge ability (Charm Storm): All enemies take +30% damage for 5s.

**Turbo Niko** (C14). A golden lucky cat. Ceramic clinks, a coin bell, a lazy paw tick, a turbo spirit under it.

- basic attack: Hits 45% slower, +60% damage to bosses.
- skill: 30% chance to refund 50% of a summon.
- merge ability (Lucky Paw): Gives 1 free summon.

**Kindo** (C15). A gambler. Slot reel ticks, a wooden cup of dice, a cheeky coin win.

- basic attack: Lucky hits: 40% to 260% damage.
- skill: Every 7th hit strikes 7 times: 50% damage each.
- merge ability (Copycat): Copies its strongest neighbour, +30% damage for 8s.

**Yajo** (C16). A brawler whose fists land twice. A dry knuckle hit, then a late blue shock behind it.

- basic attack: Every punch hits again for 35% damage.
- skill: Every 8th hit lands 5 extra punches: 60% each.
- merge ability (Divergent Fist): Crushes the 2 front enemies: 900% damage per pip.

**Inamaky** (C17). Words with weight, but no voice. A struck bronze bowl and a pressure wave that shakes wood.

- basic attack: Shouts: 100% damage, 25% to nearby enemies.
- skill: Every 8s: stuns the front enemy 1.5s, 150% damage.
- merge ability (Don't Move!): Stuns all enemies for 1.6s: 100% damage per pip.

**Mekki** (C18). A long spear. Bamboo shaft flex, clean thrust through air, a tight spin whirr.

- basic attack: Spears 3 enemies in a row: 100% down to 15%.
- skill: Every 8th hit spins: 140% damage to nearby enemies.
- merge ability (Spear Throw): Spear flies through 6 enemies: 450% damage per pip.

**Shakko** (C19). Healing light. Warm glass and soft breath of air, a stitch pulled closed, hopeful.

- basic attack: Hits 20% weaker, but helps other dice.
- skill: Every 8s: nearby dice +25% attack speed for 6s.
- merge ability (Healing Touch): A random die gains +1 pip. Co-op: your friend's!

**Nabaru** (C20). Straw doll, hammer, iron nails. Nails ring as they fall, a wooden hammer drives them in, a cursed low snap.

- basic attack: Nails deal 100% damage.
- skill: Every 4th hit hammers for +200% damage.
- merge ability (Nail Storm): Nails all enemies 2 times: 150% damage per pip.
