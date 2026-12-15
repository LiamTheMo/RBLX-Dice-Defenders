# Map layouts (reference images for the owner's hand modelling)

Reference images only, generated with ChatGPT image generation (style reference: a Rift Scarab enemy render plus, for worlds 2-4, the Rift Dungeon co-op top-down for map language). Folders: `Assets/Models/Worlds/_v2/<World>/`. Every world has Solo, Co-op (2 boards) and Duel (1v1) layouts. Board = 5 columns x 3 rows of tiles. Path lengths are relative: L = whole solo lane.

Shared rules: Co-op lanes are mirrored and equal (A each) and merge at a landmark junction, then one shared stretch B to a single exit. Duel lanes are mirrored and equal (L each) and never merge, with a central divider.

Sketch legend: `G` spawn gate, `J` junction landmark, `X` exit, `[B]` board, `~` lane.

## World 1 - Rift Dungeon (status: DONE, all 8 images + props)

- Description: ancient dungeon hall, stone floor with glowing cyan cracks, a swirling cyan dimensional gate spawns enemies, stairs mark the exit.
- Palette: purple and black stone, cyan glow (#27d6ff-ish crack and crystal light), soft lilac highlights.
- Landmarks: portal gate arch; Co-op junction = large glowing cyan crystal obelisk on a round plaza; Duel = glowing cracked centre divider spire wall.
- Props: portal gate arch, broken pillar with cyan crack, crystal cluster, brazier with cyan flame, boulder, exit stairway, ruined arch wall, cracked floor tile (see Solo_props.png).

```
SOLO  (L)             CO-OP  (A + A mirrored, then B)      DUEL  (L each)
G~~~~~~~~~~~~~~~~~~+    G~~~~+      +~~~~G                G~~~+   |   +~~~G
 +~~~~~~~~~~~~~~~+ |        +~~~J~~~+                       ~~~~|   |~~~~
 | [B B B B B]   | |      [B]  |   [B]                    [B]  |   |  [B]
 +~~~~~~~~~~~~~~~~+X     +~~~~~~X~~~~~+  (B = J to X)       ~~X |   | X~~
```
- Relative lengths: Solo L = 1.0; Co-op A = 0.65 each, B = 0.35 (A + B ~ L); Duel L = 1.0 each.
- Status: Solo (overview, beauty, topdown, props), Co-op (overview, beauty, topdown) and Duel (overview, topdown) all done. Co-op and Duel are near perfectly mirrored. Solo topdown has a small hidden path gap under the board edge (cosmetic).

## World 2 - Moonlit Mountain (status: DONE, all 9 images)

- Description: bamboo forest and mountain shrine path at night under a huge pale moon, red torii gate spawns enemies, shrine staircase is the exit, stone lanterns line the board, small waterfall and maple trees.
- Palette: deep indigo and blue, crimson (torii, banners, maple), pale moon white, warm lantern orange accents.
- Landmarks: crimson torii spawn gate with crescent emblem; Co-op junction = giant torii over a stone lantern shrine on a round plaza; shrine hall with stairs as exit.
- Props: torii gate, stone lantern, bamboo cluster, maple tree, shrine hall with stairs, crescent banner, waterfall rock, stepping stone path tile.
- Path sketches and relative lengths: same shapes and numbers as World 1 (Solo L = 1.0; Co-op A = 0.65 + B = 0.35; Duel L = 1.0 each).
- Status: all 8 layout images plus Solo_props done. Co-op and Duel are near perfectly mirrored. Solo/Co-op topdown are close to the overview angle (the model kept it near orthographic). Coop_beauty shows the junction but not the exit stairs.

## World 3 - Spiral Town (status: MOSTLY DONE, props missing)

- Description: modern Japanese town street at dusk/night, road tunnel, small shrine, power lines, UFO beam and spiral energy motifs; enemies drop in at a UFO beam spot and leave through a tunnel mouth.
- Palette: teal, magenta, orange (vending machine and street lamp glow), dark asphalt grey.
- Landmarks: UFO beam spawn plaza; Co-op junction = spiral-painted crossroads with a giant spiral antenna/shrine tower; tunnel exit.
- Props: utility pole with wires, vending machine, street lamp, torii shrine mini, road barrier, spiral sign, tunnel mouth, small UFO.
- Path: street grid with S-bends around the board, same relative lengths as World 1.
- Status: all 8 layout images done (Solo, Co-op, Duel). MISSING Solo_props.png: ChatGPT image quota ran out (resets 9:23 PM local on 2026-12-15); Gemini edu was also at its image limit. Prop list above is the prompt to use. Solo/Co-op/Duel topdown are close to the overview angle.

## World 4 - Cursed City (status: NOT GENERATED)

- Description: night city district with school rooftops, a barrier dome, paper talismans; enemies seep out of a cursed rift at a rooftop edge.
- Palette: black, crimson, electric blue.
- Landmarks: cursed rift spawn gate on a rooftop; Co-op junction = barrier dome pylon with talisman ring; stairwell door exit.
- Props: rooftop AC unit, fence, talisman strip, barrier pylon, water tank, antenna, school door, cursed seal tile.
- Path: rooftop catwalk and street path, same relative lengths as World 1.
- Status: NOT STARTED, image quota exhausted on ChatGPT and Gemini. Resume after 9:23 PM with the same pipeline (upload creature style ref + Moonlit Solo_topdown as map-language ref).
