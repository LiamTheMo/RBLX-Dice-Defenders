# Secret drop cutscenes, version 3 (storyboards)

Every Secret die has, or gets, a film of its own, and the one who acts in it is the character the die is named after (owner, 2026-12-28). It plays when the die drops and when it is rolled. A new film starts with ChatGPT pictures of that character (`Assets/Models/Enemies/_v2/_heroes/ORDER.md`), and its figure is built as a complete boss, so later updates can fight with it. S01 Sarpon has none yet.

| Die | Film | Length | Set | State 2026-12-28 |
|---|---|---|---|---|
| S02 Sokuno | "The Fire Arrow" | 28.6 s | ruined street, `CTY` and `FLM` props | done, with sound (was Jagu's until 2026-12-28) |
| S03 Monarch Jino | "The Kneeling Army" | 43.4 s | battlefield at night, `KNL`; soldiers and the cut giant: `tools/film/shades.py` | done, with sound, in `Ready` |
| S06 Jagu | "The Mountain Wakes" | 40.6 s | volcano valley, `VLC` | done, with sound, in `Ready` |
| S04 Agrys | "The Oath" | 30.4 s | throne room, `OAT` | done, with sound |
| S05 Yotta | "The Promise" | 42 s | rainy street at night, `VOW` | done, with sound, in `Ready` |
| S07 True Mohido | "Front Row" | 33 s | old cinema, `MOH` | done, with sound |
| S08 King Gilga | "The King Stands Up" | 42 s | throne above a red plain, `THR`, his treasury `GIL` and `S08` | pictures done (red and gold remake of 2026-12-28), sound ordered: not in `Ready` until it is there |
| S09 Ashtara | "Seven Gates" | 35.4 s | the way down and the meadow above it, `GTE` | done, with sound |
| S10 Enkiru | "The Clay Wakes" | 37.2 s | clay plain, meadow and city gate, `CLY` (his arm: `tools/film/limb.py`), `URK`, `GIL` | done, with sound |
| S11 Ereshka | "The Eighth Gate" | 38.6 s | the cave under the world, black water, seven gates in a ring, `KUR` | done, with sound |

## How it is made

- `Play/DropFilms/<die id>.luau` is one film: `Total`, `Land` (a tap before that jumps to the die) and its shots. Everything is posed from the film's own clock.
- `DropFilms/Kit.luau` has the tools (meshes, actors, light, camera paths, words); `DropFilms/Meshes.luau` the mesh ids, written by `python tools/film/meshes.py <ids file>`; the props are `tools/dice_props/<SET>.py`; the acting is `tools/enemies/anim/<Boss>.py`, clips named `Film…`.
- `Film.Cast` names the figures of a film. `Kit.Load(film, seconds)` fetches its meshes and figures and keeps them on screen as tiny, nearly
  invisible dots until the engine can draw them, so the first shot is complete; without that the first seconds were empty. The raid summary
  starts loading while it is read (`RaidDropShow.Warm`), and a black curtain covers the wait between the roll and the film.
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
3. Before each big hit: stillness, and the sound sinks but never stops (owner, 2026-12-30: silences made it choppy; `python tools/audio/smooth.py film <id>` checks it). The hit gets the loud part of the scene to itself.
4. The camera has a reason to move: it follows a person or a thing, or it holds still.
5. New acting for every boss (walk, kneel, hand sign, turn of the head), not fight clips.
6. Real places: the ruined street, the throne room, the Culling arena, an old cinema. They break for good.
7. One tap still jumps to the die, the next one ends it.
8. No empty picture: every shot has something in front, in the middle and far behind, and something that moves in the air.
9. No blood or gore. Shapes, names, pictures and sounds are our own; the anime is the mood, not the source file.

## S02 Sokuno: "The Fire Arrow" (28 s)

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

## S03 Monarch Jino: "The Kneeling Army" (43.4 s)

Pictures: `Assets/Models/Enemies/_v2/_heroes/Jino_film.png`. Night blue all the way, violet is only what belongs to him; the giant's red eyes are the one other colour.

| # | Time | What we see | What is heard at |
|---|---|---|---|
| 1 | 0.0 to 5.8 | A battlefield long after the battle: a fallen helmet, torn crown banners, the moon. He strolls towards us, hands in his pockets, over wet ground. | slow steps, one every 0.7 s from 0.0 (then 6.3, 7.0, 7.7, 8.4, 9.1, 9.8) |
| 2 | 5.8 to 10.0 | His boots, his long shadow. The shadow opens two violet eyes. | eyes 7.7 |
| 3 | 10.0 to 14.9 | From behind him: an iron giant with antlers stands in the mist and lifts a mace. | red eyes 10.9, he stops 12.0, it winds back 14.2, the blow falls 14.85 |
| 4 | 14.9 to 19.8 | He already stands behind it with his back to it. Two lines of light, the giant slides apart, hangs, and goes down in smoke. | first line 15.45, second 15.7, slides 15.9, falls 18.0, on the ground 18.9 |
| 5 | 19.8 to 24.4 | From below: his hand comes up over the field, closes and pulls. | hand is out 21.2, fingers close 22.4, pulls 22.8 |
| 6 | 24.4 to 29.6 | Out of the black ground they rise, rank after rank, to the horizon. | begins 24.55, a new rank about every 0.35 s until 28.5 |
| 7 | 29.6 to 35.8 | The giant, now violet, goes on one knee before him. Then all of them. Light falls from above. | giant's knee 31.45, theirs 32.0 to 32.7 |
| 8 | 35.8 to 43.4 | Violet smoke winds up over his open hand and closes into the die. He looks at us and nearly smiles. | smoke 37.1, die 37.75 to 38.55, it lands 39.0, the name 39.8 |

## S05 Yotta: "The Promise" (42 s)

Pictures: `_heroes/Yotta_film.png`. Rikka is `RB19`, a figure of her own.

| Shot | From | What is heard at |
|---|---|---|
| Rain at the foot of a long stair. He sits under a lamp, his sword wrapped in cloth, and turns a ring in his fingers | 0.0 | |
| Through the ring: a white hand comes down on his shoulder, very lightly | 5.6 | 7.3 |
| The dark on the stair opens hundreds of eyes, two great ones last | 10.0 | first eyes 11.2, the great eyes 13.0 |
| The cloth comes off the sword | 14.6 | swings 16.0, points 16.22 |
| She rises behind him, as tall as the night, and closes her hands round him without touching him | 19.4 | rises 19.6, hands close 22.4 to 23.2 |
| One cut: the rain stands still, halved, then falls again | 25.0 | cut 25.55, rain falls 28.55 |
| The two of them pour a light up the stair, no eye is left | 29.4 | fires 30.22, calms 33.4 to 34.0, white 34.28 |
| It only rains. Her hands open like a nest, the die lies in them, he smiles up at her | 34.4 | open 36.1 to 37.1, it lands 37.9 |

## S06 Jagu: "The Mountain Wakes" (40.6 s)

Pictures: `_heroes/Jagu_film.png`.

| Shot | From | What is heard at |
|---|---|---|
| A snowy valley at night, a thread of smoke over a hill | 0.0 | |
| A snowflake comes down on a warm stone and melts; the stone opens an eye | 5.2 | flake 6.7, eye 7.32 |
| He breaks out of the snow and shakes it off | 9.6 | breaks 10.5, shakes 11.32 |
| Both hands on the ground, his fire runs through the whole land | 14.4 | 15.26 |
| He gets up and four mountains get up with him | 19.2 | cones 19.7, 19.82, 20.15, 20.3, eruption 21.8 |
| He holds one hand to the sky and pulls it down | 23.8 | pulls 28.3 |
| Far away, without a sound, a new sun stands up behind the valley | 29.2 | the gust reaches us 31.9 |
| A ball of black glass; his hand comes off it and there is the die. He is very pleased with himself | 33.4 | splits 34.9, it lands 36.2 |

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

## S08 King Gilga: "The King Stands Up" (42 s, planned at 39.6)

He owns everything and nothing is worth getting up for. An army comes, he does not even put his head up. Then one thing does not fall over, and he stands.
Red and gold all the way. The golden cup opens the film and closes it: he lets it fall into the air, and gets it back out of the air.

| # | Time | What we see | Camera | Sound |
|---|---|---|---|---|
| 1 | 0.0 to 4.8 | Low red sun. A golden cup hangs in golden fingers over the arm of a throne. Behind it, slowly, the king: cheek on his fist, legs crossed out, bored to death. Far below something dark crawls over the plain. | Very close on the cup, backs away and round | Wind, cloth, far drums |
| 2 | 4.8 to 8.6 | Past his shoulder: the plain is black with soldiers to the horizon, red eyes, banners. The ground trembles, small stones hop on the steps. He sighs and opens his hand. | From behind the throne, rises over the back of it | Ten thousand feet |
| 3 | 8.6 to 12.0 | The cup falls, slowly. Before it reaches the steps the air opens like water: a golden ripple. The cup goes in without a sound. The rings run out. Stillness. A second ripple opens behind it. | Falls with the cup, stops | Everything goes quiet, one drop in deep water |
| 4 | 12.0 to 16.4 | From below: he sits small and bored in the middle, and the whole red sky behind him fills with golden ripples. In each one shows the point of a weapon. The army stands still. He lifts one finger. | Low before the steps, backs away until the sky is full | One warm gold tone after the other, more and more, then nothing |
| 5 | 16.4 to 21.0 | The finger falls. A sword leaves its ripple and we fly behind it, down over the steps, over the first ranks: then all of them come down. Black figures burst into ash, gold stands in the ground. | Rides behind the first sword, lets it go, sees the rain from the side | A breath, then a thunderstorm of gold |
| 6 | 21.0 to 25.4 | Dust. Something as tall as a tower gets up in it, one red eye. Its fist comes down on the throne. Golden chains shoot out of the air from all sides and stop it an arm's length above his hair. The wind lifts his cloth. One link cracks. | At his feet, up along him to the fist | Steps, a rush, forty chains pull tight at once, creaking |
| 7 | 25.4 to 30.4 | For the first time he stands up. He reaches to his side into a ripple and draws a blade that is not gold: dark crimson, three golden rings round it that begin to turn. Ash and dust start to circle. | Round him, half a turn, up with the blade | One heavy step, a deep hum that climbs, wind |
| 8 | 30.4 to 34.2 | One breath with no sound. Then he swings: a red spiral bores through the giant, through the plain, through the clouds, and leaves an open sky with stars behind it. | Far to the side and still; shakes when it is over | Silence, then the loudest hit of the film |
| 9 | 34.2 to 39.6 | Ash falls. He sits as he sat before, holds out his open hand, the cup drops out of a ripple into it. He looks at us. One more ripple opens before our eyes, and what falls out of it is not a weapon: a red and gold die lands on the top step. | From the steps up to him, down to the die | The cup rings softly, the die lands twice, his chord |

As built: 42 s in eleven shots. The falling hand is a shot of its own (15.4 to 16.9), so the numbers behind it move by one: cup 8.0, sky 11.6, hand 15.4,
rain 16.9 (first sword 18.6), giant 20.9, fist 23.5 (stopped 24.1), he stands up 26.9 (blade out 29.65, up 31.15), the swing 31.9 (hit 32.98), the gift 35.8,
die 38.8. From 8.95 on the cup is alone in the picture, in the dark. The swing is a storm of broad red ribbons that winds round the giant and up into the clouds, not a
drill, and the sky tears open above it; the plain stays whole. The blade comes out of the ripple by its scale: `drawn(t)` is how much of it is out. The sun stands on one wall of the sky per shot (`Dry` = no
mirrored one below it).

## S09 Ashtara: "Seven Gates" (35.4 s)

She drops in The Black Flood ("SECRET DROP!"). Seven small stars circle her head; every gate takes one as its toll.

| # | Time | What we see | Camera |
|---|---|---|---|
| 1 | 0.0 to 4.8 | She stands in the evening light at the top of a long stair, then walks down between glazed walls. Two stone owls watch. | From the foot of the stair, looks up |
| 2 | 4.8 to 8.8 | The first gate. A star leaves her hand (6.55), sits down in the lock of the door (7.35), gold runs over it, the leaves part (7.9 to 8.85). | Three quarters, close, slow push |
| 3 | 8.8 to 16.0 | Gates two to six in one move. At each one a star flies into the lock and the door swings (9.1, 10.64, 12.18, 13.71, 15.25). Behind her the lights on the wall go cold, the picture gets darker. | From the side like a frieze, walks with her; the door posts wipe the picture |
| 4 | 16.0 to 19.4 | A black hall, the seventh gate is far bigger than she is. She lets the last star go (17.25), it goes out in the lock (18.15), the doors open on nothing, she walks in. | From behind, sinks back |
| 5 | 19.4 to 23.2 | No light. Owl eyes open one after another. Her head is bowed. A point of light at her heart (21.3); she looks up (22.3) and opens her arms. | From above, comes down to her face |
| 6 | 23.2 to 26.2 | White. Seen from below: all gates in one line, she shoots up through them as a star and every one bursts open. | Flies behind her |
| 7 | 26.2 to 30.0 | The star leaves the hill into the night. High up it becomes her (27.8): big star behind her, ribbons, all seven stars back. The sky turns to morning. | Follows the star up, then rests |
| 8 | 30.0 to 35.4 | A star falls out of hers into the meadow and lands as the die (31.9). Flowers open round it in a ring. | Low over the path, still |

## S10 Enkiru: "The Clay Wakes" (37.2 s)

A drop of the Walls ("SECRET DROP!"). Clay gets up, makes friends with everything that lives, and then with the one man who is as strong.

| # | Time | What we see | Camera |
|---|---|---|---|
| 1 | 0.0 to 4.4 | Night and rain on a dry plain, the city lights far off. A mound of clay plates; something green breathes in the cracks. Lightning (2.35, 3.5). | Low, slowly closer |
| 2 | 4.4 to 7.8 | A fist breaks out of the top (5.7) and stays. A flower opens on it (6.6). | Rises with the arm |
| 3 | 7.8 to 12.2 | The plates fall away (8.05 to 8.95), he pushes himself up, the rain stops (9.7), he turns his face to the stars. | From the ground up to his face |
| 4 | 12.2 to 17.0 | He kneels and lays both hands on the earth (13.6). It answers (14.3): green runs outwards, clods stand up as gazelles and an ox. Dawn. | Close on the hands, then back and up over the ring |
| 5 | 17.0 to 20.8 | He runs with the herd, the meadow keeps up with his feet. | Beside them, gets ahead and looks back at his face |
| 6 | 20.8 to 24.4 | Over his shoulder: King Gilga before the city gate, not moving. Enkiru draws his fist back. | From behind him round to the side, both in the picture |
| 7 | 24.4 to 28.8 | He leaps (24.75), hangs, strikes; the king takes the fist in his palm (25.9). Behind the one a mountain with horns gets up, behind the other the golden gates open (26.25). Neither gives way. | Beside them, then far back |
| 8 | 28.8 to 31.5 | Between fist and palm a flower opens (29.15). Enkiru looks at it, then at the king, and smiles. A lump of clay falls off his fist (30.7). | Close, round to the king's shoulder |
| 9 | 31.5 to 37.2 | The lump rolls to our feet (33.1) and gets corners: the die, with a sprout on it (34). The two walk to the city together. | On the grass, then a little up |

## S11 Ereshka: "The Eighth Gate" (38.6 s)

A drop of the Flood ("SECRET DROP!"). She locks seven gates every night and thinks nobody comes. Then a petal falls from above.

| # | Time | What we see | Camera |
|---|---|---|---|
| 1 | 0.0 to 4.6 | A cave as big as a night sky, black water, small blue flames. She walks out to her island, an owl glides ahead of her. | Behind her, slowly after her |
| 2 | 4.6 to 9.0 | She knocks with her staff (5.45). Seven gates shut one after another round her (from 5.95, every 0.33 s). | High above the ring |
| 3 | 9.0 to 13.5 | A pink petal falls out of the dark, she looks up and catches it (12.0). | Close, on her face |
| 4 | 13.5 to 17.0 | She hears it first. The flames go out row by row; behind them stands a black wave with red cracks. | On her face, then up over the gates |
| 5 | 17.0 to 20.5 | She sets the staff down (18.6). Her cloak opens into wings, the owls start past her, the gates slide together into a wall. | From low in front, back as the owls come |
| 6 | 20.5 to 24.9 | The wave breaks over the wall (21.0) and leans on it. Seven keys fly from her belt into the locks (from 22.45) and turn (23.7): the wave is ash. | Behind her, the whole wall in the picture |
| 7 | 24.9 to 28.3 | Quiet. Ash falls like snow. She opens her hand, the petal is still there; it lifts off (26.25) and flies on. | Close, on her face |
| 8 | 28.3 to 32.8 | A white gate with flowers that she never counted. The petal touches the lock (29.45), it falls, the gate opens (30.05): morning, and Ashtara in it. | Over her shoulder, slowly closer |
| 9 | 32.8 to 38.6 | The sisters face each other in the light. An owl drops the open lock (34.25), it becomes the die (35.4), the owl sits down beside it. | Low over the stones, then down to the die |
