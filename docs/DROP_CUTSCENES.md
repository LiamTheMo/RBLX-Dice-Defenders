# Secret drop cutscenes, version 3 (storyboards)

The four Secret dice that only bosses and raids drop have a film of their own. The other dice drop without one.

| Die | Film | Length | Set | State 2026-12-27 |
|---|---|---|---|---|
| S06 Jagu | "The Fire Arrow" | 28.6 s | ruined street, `CTY` and `FLM` props | done, with sound |
| S04 Agrys | "The Oath" | 30.4 s | throne room, `OAT` | done, with sound |
| S05 Yotta | "All In" | 32.4 s | Culling arena at night, `YOT` | done, with sound |
| S07 True Mohido | "Front Row" | 33 s | old cinema, `MOH` | done, with sound |

## How it is made

- `Play/DropFilms/<die id>.luau` is one film: `Total`, `Land` (a tap before that jumps to the die) and its shots. Everything is posed from the film's own clock.
- `DropFilms/Kit.luau` has the tools (meshes, actors, light, camera paths, words); `DropFilms/Meshes.luau` the mesh ids, written by `python tools/film/meshes.py <ids file>`; the props are `tools/dice_props/<SET>.py`; the acting is `tools/enemies/anim/<Boss>.py`, clips named `Film…`.
- `DropFilms/Ready.luau` lists the films players see. The admin panel plays each one (TEST, "Watch an animation").
- Sound: one effects track and one music track, both as long as the film (`FilmScene<id>`, `FilmScore<id>` in `GameFeedbackAudioAssets`). The orders are `Assets/SFX/films/<id>/ORDER.md`, with the time of every hit. If a shot moves, its sounds have to be made again.
- `tests/luau/drop_films.spec.luau` plays every film at every quality.

The storyboards below are the plan. Where a film turned out different, the note under its table says so.

## Why version 2 feels awkward and rushed

- It is played at 1.3 to 1.4 times its own speed, clips included.
- 9 to 11 hard cuts in 9 to 15 seconds: most shots last 1 to 1.5 seconds.
- Every camera move starts fast and brakes (`1 - (1 - u)^4`), so each cut jerks and then stands still.
- The boss stands in one spot and plays fight moves at the camera. Nothing happens because of anything else.
- The die has nothing to do with it: the same white burst ends all four.

## Rules for version 3

1. One story per scene, one idea per shot. The die comes out of what just happened.
2. Eight shots in 25 to 33 seconds. No shot under 1.5 seconds, except one impact frame.
3. Before each big hit: stillness and silence. The hit gets the loud part of the scene to itself.
4. The camera has a reason to move: it follows a person or a thing, or it holds still.
5. New acting for every boss (walk, kneel, hand sign, turn of the head), not fight clips.
6. Real places: the ruined street, the throne room, the Culling arena, an old cinema. They break for good.
7. One tap still jumps to the die, the next one ends it.
8. No empty picture: every shot has something in front, in the middle and far behind, and something that moves in the air.
9. No blood or gore. Shapes, names, pictures and sounds are our own; the anime is the mood, not the source file.

## S06 Jagu: "The Fire Arrow" (28 s)

| # | Time | What we see | Camera | Sound |
|---|---|---|---|---|
| 1 | 0.0 to 4.0 | The ruined street at night, wet road, one traffic light blinks amber. Sandals step into a puddle. He strolls down the middle of the road. | On the ground behind his heels, rises slowly to his shoulder | Far fire, a drip, wooden sandals, the traffic light ticks |
| 2 | 4.0 to 7.5 | He lifts one hand and flicks two fingers. For a full second nothing happens. Then thin lines show, and lamps, a storefront and a whole office block slide apart. | Creeps closer through that second, stands still from the cut on | **Cleave:** a paper-thin "shing", one second of nothing, then a dry double cut and tons of stone sliding |
| 3 | 7.5 to 10.5 | His hands close into a sign. His yellow eyes and the marks on his face glow. All colour drains until only red and black are left. | Slow push into the hands, then the eyes | The street noise is sucked away, one deep temple bell |
| 4 | 10.5 to 14.5 | **Domain expansion:** a shrine of horns, ribs and skulls rises out of black water behind him, ten times his size. One breath, then a storm of cuts turns every building around it to dust. | Cranes back and up until he is tiny | Water, groaning bone, a low choir, silence, then hundreds of small cuts that become one roar |
| 5 | 14.5 to 18.0 | Dust hangs in the air. Fire runs along his arm, a bow opens, the arrow grows. The flame burns in his eye. | Close from the side, almost still | Everything quiet except the flame, which climbs in pitch; the bow creaks |
| 6 | 18.0 to 21.0 | **The arrow flies.** Windows burst and lamps bend as it passes, a tail of fire licks both sides of the street. | One unbroken tracking shot: beside the arrow, falls behind it, catches up again | **Fire arrow:** release like a cannon, then a howling jet with every window going past left and right |
| 7 | 21.0 to 23.5 | From far away: a small light goes into the tallest tower. Half a second of nothing. It glows floor by floor and blows apart. | Wide and still, shakes only when the shockwave gets there | The light comes first, the bang half a second later, then glass rain |
| 8 | 23.5 to 28.0 | Ash falls. A black cube with glowing cracks drops out of the smoke, bounces twice, rolls up to us and stops. It catches fire. He walks away into the smoke behind it. | Lies on the road, focuses on the die | Two heavy stone bounces, a roll, a gas "whoomp", then the name |

## S04 Agrys: "The Oath" (27 s)

| # | Time | What we see | Camera | Sound |
|---|---|---|---|---|
| 1 | 0.0 to 5.0 | A huge dark throne room, one moonbeam, dust in the light. The knight kneels in front of the empty throne, his sword in the floor. | One very slow push down the carpet | Wind in a big hall, one low cello note |
| 2 | 5.0 to 8.0 | A single red petal lands on his gauntlet. Two eyes light up behind the visor. | Close, still | The petal is audible. A slow breath in the helmet |
| 3 | 8.0 to 11.5 | He rises, the cape lifts off the floor, he draws the sword out of the stone. The moon stands behind his head. | From the floor, tilts up with him | Plates, leather, one long scrape of steel that rings out |
| 4 | 11.5 to 15.0 | The candles go out pair by pair, toward us. Only the red eyes and the edge of the blade are left. | Still | Each pair: a soft breath of air. Then nothing |
| 5 | 15.0 to 16.5 | **One cut.** A single red line across the black screen, his shape beyond it. | Still; the only impact frame | Total silence, then one clean high ring |
| 6 | 16.5 to 20.5 | He stands with his back to the hall and slides the sword home. At the click, every pillar, banner and window behind him slides apart. Moonlight floods in. | Slow half circle round him | The click of the sheath. Then the hall comes down, slow and deep |
| 7 | 20.5 to 23.5 | He walks up to us, kneels and holds out his sword on both hands. From the feet up he turns to petals. | At the height of a person he kneels to | Knee on stone, choir opens up, petals like silk |
| 8 | 23.5 to 27.0 | The petals settle. Where the sword was, the die stands in the moonbeam, the crown sinks onto it. | Slow push to the die | A warm chord, a small gold "ting" when the crown lands, then the name |

As built: 30.4 s. Shots begin at 0, 5, 8, 11.5, 14.8, 16.3, 21.1 and 26.3 s.

## S05 Yotta: "All In" (28 s)

| # | Time | What we see | Camera | Sound |
|---|---|---|---|---|
| 1 | 0.0 to 3.5 | The arena at night from high above. Three small lights, green, gold and blue, walk toward the middle. | Sinks slowly from the sky | Wind, a sleeping crowd, three different steps |
| 2 | 3.5 to 7.0 | High Roller flips a coin. It turns in slow motion, reels spin in his glasses. He catches it and grins: coins pour from the sky. | Follows the coin up and down | The ping of the coin, reels ticking slower and slower, jackpot |
| 3 | 7.0 to 10.5 | Black. One spotlight. The Grand Magistrate lifts his hammer, waits, and lets it fall. A gold seal races over the floor. | From below, still, drops with the hammer | Silence of a courtroom, one enormous wooden knock |
| 4 | 10.5 to 14.0 | Storm Sovereign alone on a broken pillar, hair standing up. Lightning strikes into him. He opens his eyes and laughs. | Slow circle round the pillar | Static on skin, one strike that is all crack and no rumble, then the rumble |
| 5 | 14.0 to 17.5 | All three run at each other. Green, gold and blue streaks. They leap. | Tracking shot beside them, low and fast | Taiko, three runners, all of it rising |
| 6 | 17.5 to 19.0 | **The clash.** A frozen black and white picture, three colours in the middle. | Still | One hit, cut off dead |
| 7 | 19.0 to 23.5 | In the silence two huge pale hands come out of the dark behind them and close gently round the light. A silver ring rolls out across the floor. | Follows the ring until it tips over | A music box, a woman's hum far away, the ring rolling and settling |
| 8 | 23.5 to 28.0 | The hands open. The die floats inside, the ring lifts and circles it. A giant spirit smiles behind it. | Slow push in | The hum becomes a choir, soft and huge, then the name |

As built: 32.4 s. No slot machine: the coin falls through an arch of light and dice. The run is seen from the side.

## S07 True Mohido: "Front Row" (27 s)

| # | Time | What we see | Camera | Sound |
|---|---|---|---|---|
| 1 | 0.0 to 4.0 | An old empty cinema. The projector flickers over rows of seats. One person sits in the middle with his feet up. | From the last row, slow walk down the aisle | Projector rattle, an old waltz with a warp in it |
| 2 | 4.0 to 7.5 | We come up behind him. His head turns to us, too far, all the way round. He smiles. | Stops when he moves | The film stops. Thread pulled tight, one small giggle |
| 3 | 7.5 to 11.0 | Flicker: his seat is empty. The lights go out row by row toward us. A stitched hand slides into the picture beside the lens and waves. | Looks round nervously, left, right | Each lamp clunks. Breath right behind the left ear |
| 4 | 11.0 to 14.5 | He touches the wall. The whole cinema goes soft: walls and seats twist like cloth, giant sewn hands grow out of the floor and lock their fingers over us. | Sinks back as the hands close | Wood that turns into rubber, huge fabric stretching, ten thousand stitches |
| 5 | 14.5 to 18.0 | **True form.** In front of the white screen, only as a shadow: he pulls himself apart and sews himself up again, taller and stranger. | Still, like a shadow play | Three heartbeats, seams ripping, one long zip of thread, snap |
| 6 | 18.0 to 21.5 | Close on his hands: he kneads a small glowing soul like clay. It squeaks. It gets corners. It is a cube. | Close, still | Wet clay, a tiny squeak on every squeeze, he hums the waltz |
| 7 | 21.5 to 23.5 | He holds it out to us, tilts his head and lets it fall. It bounces down the aisle steps. | Follows the cube down | One hollow bounce per step, slower and slower |
| 8 | 23.5 to 27.0 | It stops in the light of the projector. The seams pull shut, the buttons open like eyes. Behind it the screen shows his smile. The lamp burns out. | On the floor, pushes in | Zip, zip, snap. Projector dies. One giggle in the dark, then the name |

As built: 33 s. He takes the light away first and is then right beside us; the shadow play counts down behind him.

## What has to be built

- **Player:** camera paths with their own easing, a camera that follows a thing (arrow, coin, ring, cube), several places in one scene, slow motion, no more `Pace`.
- **Acting:** new clips for the six bosses, made like all the others (`tools/enemies/anim`).
- **Models:** the big shrine, a street that comes apart in pieces, a tower that breaks floor by floor, the cinema, the spirit's hands. The rest exists (raid street, throne room, arena, dice props).
- **Sound:** made after the pictures are final, one signature sound per scene first (cleave, sheath and cut, coin, stitches), by Astra from exact orders. Fewer sounds, each one with room.
- **Order:** S06 first, complete with sound. The other three after the owner has seen it.
