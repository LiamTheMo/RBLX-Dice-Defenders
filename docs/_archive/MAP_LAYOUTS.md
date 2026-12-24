# Map layouts (reference images for the owner's hand modelling)

Reference images, generated with ChatGPT image generation (style reference: a Rift Scarab enemy render plus, for worlds 2-4, the Rift Dungeon co-op top-down for map language). Folders: `Assets/Models/Worlds/_v2/<World>/`. Every world has Solo, Co-op (2 boards) and Duel (1v1) layouts. Board = 5 columns x 3 rows of tiles. Path lengths are relative: L = whole solo lane.

Shared rules: Co-op lanes are mirrored and equal (A each) and merge at a landmark junction, then one shared stretch B to a single exit. Duel lanes are mirrored and equal (L each) and never merge, with a central divider.

Sketch legend: `G` spawn gate, `J` junction landmark, `X` exit, `[B]` board, `~` lane.

## World 1 - Rift Dungeon (status: BUILT, Solo / Co-op / Duel)

- Built from the images in `Assets/Models/Worlds/_v2/RiftDungeon`; the maps are `ReplicatedStorage.Maps.<Mode>` in the place.
- Look: an indoor throne hall, dark stone, gold edges, warm fire and candle light, violet portal swirl.
- Path: Solo goes round the board; the Co-op lanes meet above the boards and share one middle stretch; a Duel seat is a Solo lane.

```
SOLO  (L)             CO-OP  (A + A mirrored, then B)      DUEL  (L each)
G~~~~~~~~~~~~~~~~~~+    G~~~~+      +~~~~G                G~~~+   |   +~~~G
 +~~~~~~~~~~~~~~~+ |        +~~~J~~~+                       ~~~~|   |~~~~
 | [B B B B B]   | |      [B]  |   [B]                    [B]  |   |  [B]
 +~~~~~~~~~~~~~~~~+X     +~~~~~~X~~~~~+  (B = J to X)       ~~X |   | X~~
```
- Boards sit side by side (`Layout.BOARDS`), the same in Worlds 1-3.

## World 2 - Infinite Rooms (status: BUILT, Solo / Co-op / Duel)

- Built from the images in `Assets/Models/Worlds/_v2/InfiniteRooms`; the maps are `ReplicatedStorage.Maps.World2.<Mode>` in the place.
- Look: a wooden deck hanging in an endless castle of lit paper rooms, lanterns, red maples, amber haze over the drop.
- Path: World 1's shapes on straight planks with cut corners.

## World 3 - Spiral Town (status: BUILT, Solo / Co-op / Duel)

- Built from the images in `Assets/Models/Worlds/_v2/SpiralTown`; the maps are `ReplicatedStorage.Maps.World3.<Mode>` in the place.
- Look: night town street, teal entrances, magenta exits, warm windows and lamps, spiral rings and a moon in the sky.
- Path: Solo and Co-op have the World 1 shape; a Duel board has an upside-down U (in at the bottom left, out at the bottom right).
- Rebuild (all three worlds): the shared tools are in `Assets/Models/Worlds/_v2/tools`; `world.sh` bakes the kit and floors, `pack.py` makes the FBX files, `sync.py <world folder>` hands the data to Studio through Rojo (`sync.py clean` afterwards). Asset ids are in each world's `map/studio.py` (Spiral Town: `build/sync.py`).
- Still behind the World 3 feature lock (admins only), so it is not in the public Duel pool.

## World 4 - Cursed City (status: NOT GENERATED)

- Description: night city district with school rooftops, a barrier dome, paper talismans; enemies seep out of a cursed rift at a rooftop edge.
- Palette: black, crimson, electric blue.
- Landmarks: cursed rift spawn gate on a rooftop; Co-op junction = barrier dome pylon with talisman ring; stairwell door exit.
- Props: rooftop AC unit, fence, talisman strip, barrier pylon, water tank, antenna, school door, cursed seal tile.
- Path: rooftop catwalk and street path, same relative lengths as World 1.
- Status: NOT STARTED, image quota exhausted on ChatGPT and Gemini. Resume after 9:23 PM with the same pipeline (upload creature style ref + Moonlit Solo_topdown as map-language ref).
