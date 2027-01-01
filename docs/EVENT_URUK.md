# Event: LEGENDS OF URUK (next update)

An event built on the oldest story there is: the king who built the walls of Uruk, the wild man who became his friend, the star
goddess and her sister below the earth. The names of the smaller figures come from ancient myth; the four Secrets carry names of our own (King Gilga, Ashtara, Enkiru,
Ereshka). They have the feel of an anime cast, but every costume, weapon, attack, line, map and cutscene is ours.

Admin-only until launch: `FeatureLocks.EventUruk` (`Locked = true`). Every number here is *tune* and not confirmed by the owner.

## 1. What the player gets

| Part | Content |
|---|---|
| Currency | **Lapis** (`profile.Lapis`): blue stone with a copper star. Earned in the two event modes; since 2026-12-30 also sold in packs while the event is open (shop section Lapis and the event Roll menu). |
| Banner | Ashtara on the Odyssey island (`UrukRollNpc`) opens "Legends of Uruk", a Roll menu of its own: 11 new dice, paid with Lapis. The normal Roll menu has no event tab. |
| Shop | King Gilga next to her (`UrukMarketNpc`) opens the Odyssey Shop (`Config/Market.luau`, shop `Uruk`): evolution items of the event dice for Lapis (Legendary 120, Mythic 220, Secret 450), Prismatic Essence 200 (3 a day), 10 Trait Crystals 300 (1 a day), nine daily offers. |
| Entry | **ODYSSEY**, a mode of its own (owner, 2026-12-28: not a raid): own card and page in the Play menu, its own island in the lobby, and no level lock (since 2026-12-30). Players see COMING SOON until the event opens. |
| Deck | The event lends five dice at level 3 (L08, L05, L03, E11, E01; `Shared/OdysseyDeck`), so every player can play it. Only event dice the player owns and has equipped replace a lent one, with their own level, trait and evolution (`Raids.Fighter`). |
| Odyssey Pass | 50 levels with a free and a Premium row, see section 9. |
| Mode 1 | **WALLS OF URUK**: the board is a war wagon that travels to the city. Drops Enkiru. |
| Mode 2 | **THE BLACK FLOOD**: the board is a barge that sinks through seven gates. Drops Ereshka and Ashtara. |
| Secrets | One on the banner (King Gilga, the owner's choice of 2026-12-28), Enkiru in the Walls, Ereshka and Ashtara in the Flood: 0.3% each on stage 2, 1% on stage 3. |
| Cutscenes | One film for each Secret. |

## 2. Banner

| Rarity | Chance | Dice |
|---|---|---|
| Common | 45% | C21 Clay Scribe, C22 Reed Boatman |
| Rare | 32% | R17 Temple Lion, R18 Scorpion Man |
| Epic | 17% | E13 Cedar Cutter, E14 Storm Bird |
| Legendary | 5% | L14 Humbaba, L15 Lamassu |
| Mythic | 0.9% | M10 Gugalanna, M11 Shamash |
| Secret | 0.1% | S08 King Gilga |

- Price: 20 Lapis a roll, 200 for ten. Pity: a Mythic within 300 rolls, a Secret within 1,000. The odds stand in the menu like those of the normal roll.
- Event dice are never in the Standard pool. S09, S10 and S11 are drop-only.
- The Roll Potion and VIP discount work as in the normal roll. Same region rule as the normal roll.

## 3. The Secrets

| Die | Look (ours) | Kit idea |
|---|---|---|
| S08 King Gilga | Young proud king, swept-up gold hair, ruby eyes, gold plate with crimson lines and cloth, crescent battle axe | **Treasury.** Golden ripples open in the air and shoot his treasures, golden chains hold what stands still. The ultimate is a crimson blade that lets a red spiral storm loose. |
| S09 Ashtara, the Morning Star | Two long black side tails, gold star halo, white war dress, star mace | **Seven veils.** Each kill streak sheds a veil and raises her damage. With all seven gone the star falls. |
| S10 Enkiru, the Wild Clay | Slender and calm, long pale-green hair, small horns, huge cracked clay fists | **Herd.** Animals of clay run down the lane. Bond with King Gilga. |
| S11 Ereshka, Queen Below | Golden side tails, crescent crown with a cold flame, owl-feather cloak, seven keys, key staff | **Gates.** Locks enemies behind a gate and takes the strength they had. Bond with Ashtara. |

### King Gilga in red and gold (owner's order of 2026-12-28)

He was a builder with bricks and blue glaze. Now he is **the king who owns everything**: red and gold only, no blue, no brick, no wall on him. The city, its blue
walls and the mode "Walls of Uruk" stay as they are. Mood: proud, bored, far above everybody. Everything is our own design and carries our own names.

| Part | Look |
|---|---|
| Colours | crimson `#8E1020`, dark crimson `#4A0610`, gold `#FFC02E`, pale gold `#FFF4CF`, ruby `#FF3048` |
| Golden ripple | rings like on water, upright in the air, bright in the middle; the point of a weapon looks out before it shoots |
| Treasures | sword, spear, axe, glaive, trident: thick gold with crimson grips |
| Golden chains | flat links with a spear tip, shoot out of ripples and pull tight |
| Crown | flames of gold that lean to one side, crimson band, ruby (his menu icon) |
| Crimson blade | broad dark red blade, three golden rings that turn round it; it is drawn once in a fight and once in the film |
| Red storm | a spiral of red and gold bands |

| Slot (numbers as before) | Id | What happens |
|---|---|---|
| Hit | | a golden sword flies |
| Every 6th hit | `chains` | a royal sword stands in the road, golden chains hold everybody round it |
| Merge "Open Treasury" | `treasury` | ripples open over all enemies, weapons rain |
| Ultimate | `redstorm` | the crimson blade comes down point first, its rings race, the red storm breaks loose |
| Evolution 1, every 4th hit | `armory` | one ripple, one weapon for each of the front enemies |
| Evolution 2, every 9 s | `crownfall` | his crown falls, as large as a house: everybody kneels |

As a boss (ids stay `Rampart`, `CedarAxe`, `CityGate`): **Golden Chains** through a row, **Royal Armory** down a column, **Royal Vault**: a cage of planted weapons round dice as long as
his vault, one huge ripple in a golden frame, stands. Ripples hang behind him all the time: two, four, seven by phase.
Drowned in the Flood (`SunkenWall`, `TarAxe`, `SunkenGate`) he does the same in dull silver and tar: **Silver Chains**, weapons out of black ripples, **Sunken Vault**.

### The island

A bridge leads from the plaza to an island whose left half is golden Uruk and whose right half lies under the black flood, with the war wagon and the
barge parked on it. The gate in the middle opens the Odyssey page (`Lobby.watchZones`, part `Lobby_v3.Odyssey.Veil`). `Controllers/OdysseyGate` keeps
the doors shut and chained until `FeatureAccess.EventUruk`. Built by `Assets/Models/Lobby/v4/odyssey`: `plan.py` (layout, floor painting), `gold.py`,
`flood.py`, `rock.py` (pieces), `ground.py` (floor light), `odyssey.luau` (run in Studio; running it again replaces the island).

In code the two modes still run on the raid engine: groups `Walls` and `Flood` in `Config/Raids.luau` with `Mode = "Odyssey"`.

## 4. Mode 1: WALLS OF URUK (the march)

**The board travels.** It stands on a war wagon that rolls across one long land: cedar forest, river market, palm fields, city gate, temple
terrace. Every boss phase is the next stop, and every stop has other roads. The world moves under the board (`Controllers/RaidTravel`); board,
dice, camera and effects keep their place, so no die or boss effect had to change.

- **Dice guard the road beside them** (`Shared/RaidStops`). Two roads left and right: the outer columns guard their side. Roads behind and in
  front: the outer rows. The cells in the middle reach every road, but never the boss: only dice right beside him hit him.
- **The boss changes roads.** The road he goes to flashes for 2.5 s first. The good dice have to follow him, the others have to hold the rest.
- **TURN**: one button swings the whole board round by half a turn (cell i becomes 16 - i). It needs 16 s to load again. On phones it sits above the dice tiles.
- When the last boss falls the run waits 2.6 s (`RaidFight.FALL`): his fall plays, BOSS DEFEATED! shows and no card is offered any more.
- The camera keeps the bosses' heads in the picture on every screen (`CameraFit`, views 7 and 8 in `Layout`).
- **The ride**: when a phase ends everything on the roads is left behind, the wagon rolls on for 5 s and each player takes one of three cards.
- Stops: `Forest` left and right, `Market` behind and in front, `Fields` three roads, `Gate` two roads out of two city gates, `Temple` one road
  that runs all the way round the wagon.

| Stage | Bosses | Stops |
|---|---|---|
| 1 | Humbaba, Enkiru | 4 |
| 2 | Scorpion Man, Gugalanna, Enkiru | 6 |
| 3 | Enkiru, Ashtara, King Gilga | 7 (he stays at the temple) |

## 5. Mode 2: THE BLACK FLOOD (the descent)

**The board sinks.** It is a barge that drops through the gates of the world below, a step deeper at each one: 4, 5 and 7 gates by stage.
Look: tar black, pale silver, cold jade light.

- **Every gate takes something and gives something.** Three deals, one has to be taken: a heart for damage, a sealed cell for speed, the best
  die's pips for critical hits, silver, dice, time (`Shared/RaidRules.Deals`). Deals last to the end, so every run becomes another one.
- **The water climbs the barge** row by row from the front. Dice under water do not attack. **Every merge bails water out**, passing a gate
  empties the barge. Full to the top it costs a life.
- All dice reach all rivers here.
- The drowned: Ashtara and King Gilga again, taken by the black water, with moves of their own.

| Stage | Bosses | Gates |
|---|---|---|
| 1 | Drowned Boatman, Drowned Ashtara | 4 |
| 2 | Drowned Boatman, Drowned Ashtara, Ereshka | 5 |
| 3 | Drowned Gilga, Drowned Ashtara, Ereshka | 7 |

### What each boss asks for (`Rules/RaidPlay`; winning it stuns him)

| Boss | Task | What the player does |
|---|---|---|
| Humbaba | `Auras` | merges the dice his lights sit on |
| Scorpion Man | cuts | moves dice out of the marked columns |
| Gugalanna | `Charge` | puts enough pips into the column he runs down |
| Enkiru | `Herd` | empties the cell a clay animal jumps to, and catches it |
| Ashtara | `Twins` | gives the two dice under a pair of stars the same pips |
| King Gilga, Drowned Gilga | `Scales` | puts enough pips on both pans |
| Drowned Ashtara | `Flood` | puts a strong clean die on the lamp of each row before the wave comes |
| Ereshka | `Gates` | opens one gate after the other with a die of enough pips; the die is locked until the end, the last one gains a pip |

## 6. Pay (each clear, every time)

| Stage | Walls of Uruk | The Black Flood |
|---|---|---|
| 1 | 40-60 Lapis, 100 Gems | 70-90 Lapis, 100 Gems |
| 2 | 90-110 Lapis, 250 Gems, Enkiru 0.3% | 120-140 Lapis, 250 Gems, Ereshka 0.3%, Ashtara 0.3% |
| 3 | 140-160 Lapis, 600 Gems, Enkiru 1% | 170-190 Lapis, 600 Gems, Ereshka 1%, Ashtara 1% |

## 7. Cutscenes (rules of DROP_CUTSCENES.md)

**S08 "The King Stands Up"**: a bored king on a throne above a red plain, an army that comes for him, a golden cup he lets fall. Storyboard: DROP_CUTSCENES.md.

**S09 "Seven Gates"**: A stair into the dark with seven gates. Seven small stars circle her head and each gate takes
one as its toll. Behind the last gate there is no light at all. Silence. Then a single point: she is the light. The star rises back through
all seven gates and each one bursts open. It stands above the morning horizon, falls, and lands as the die.

**S10 "The Clay Wakes"** and **S11 "The Eighth Gate"**: storyboards of all four, as built, in `docs/DROP_CUTSCENES.md`.

## 8. Order of work

1. Currency, banner and dice data, with specs.
2. Both modes on the server, with specs and bot runs.
3. Dice models, props and effects.
4. Bosses and maps.
5. Films, then sound by Astra from exact orders.
6. Studio test of everything, Solo and Co-op. The owner decides when it opens.

State 2026-12-28: 1 to 5 done, except the sounds (`Assets/SFX/astra/ORDERS_URUK.csv`). Tested in Studio: Solo in full; Co-op with a stand-in
partner on one computer, not yet with two real players. The event opens with `EventUruk` in `Shared/FeatureLocks` and a publish.

## 9. The Odyssey Pass (2026-12-30)

- Numbers and rewards: `Config/Pass`; rules: `Rules/Pass`; menu: `Controllers/Pass` (laid out in code, HUD tile "Pass").
- 1,000 Pass XP a level, level 1 at once. XP for each cleared wave by mode (`Pass.WaveXp`: Story 1-2 in World 1 up to 3-5 in World 4, Ranger 3-5, Challenge 4-6, Infinite 5-8, raid 10-16, Odyssey 14-22; a raid or Odyssey boss is worth 20 waves), a clear counts as 5 waves more, never more than 60 XP per real minute, 80-120 for a claimed Daily quest, 400-600 for a Weekly one, a random amount each time. Runs that would not count for quests (too few summons or merges) give none. About half an hour of raids or Odyssey a day finishes it; Story alone does not.
- No regular dice in either row (owner, 2026-12-30). Level 50 is **Tiamat** (S12), the first Exclusive die and the only one, free for everyone. Premium's level 50 is her Shiny look and two copies.
- Robux products: Premium 499 (3756384404) and Skip 10 Levels 499 (3756384429). A second Premium or a skip past level 50 is paid back in Gems.
- XP stops on Wed 2027-01-27 17:00 UTC-6; claims stay open. A claim takes everything that is ready. A new season starts at level 1 (`Pass.Season`).
- Sounds: `Assets/SFX/astra/PASS_REPORT.md`.
