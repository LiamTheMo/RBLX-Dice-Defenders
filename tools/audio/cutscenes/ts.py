KEY, TITLE, TOTAL, WIRE = "SecretTrait", "A Secret trait is rolled", 4800, "whole"
STORY = """Something is locked behind a red seal in the dark. It has a heartbeat. The seal is hit from inside, cracks spread, it trembles, and then it shatters and
a black moon with a burning corona opens behind it. This is the rarest thing in the game: danger first, then awe.
Materials: old iron, thick red glass, a stone door, a very big skin drum, coal fire, dry electric arcs."""
SPACES = """- 0 to 2100: a narrow stone room, dark, short echo of 0.6 s. Everything is close.
- 2100 to the end: the room is gone. Huge open black space, a dark tail of 3 s."""
CUES = [
("Curtain of black", 0, 0, 420, "C", "wide", "The menu goes black in 150 ms.", "A stone lid slides shut over us: short, heavy, dull."),
("Dark room", 150, 200, 2080, "bed", "wide", "Black.", "Air of a cellar with a very low draught under a door."),
("Seal appears", 500, 520, 740, "C", "centre", "A red seal of runes and a spiked ring fade in and turn against each other.", "Two heavy iron rings start to turn on each other, one left round, one right round, slowly, dry."),
("Seal turns", 700, [900, 1300, 1800], 2080, "D", "centre, circles", "The rings turn on.", "Three slow iron ticks of a big lock."),
("First heartbeat", 600, [600, 760], 960, "B", "centre", "The seal pulses once.", "One double beat of a huge skin drum, 60 Hz, with a knuckle on hollow wood at 800 Hz so that a phone plays it."),
("Second heartbeat", 1000, [1000, 1150], 1380, "B", "centre, closer", "It pulses again, stronger.", "Another take, louder, and the red glass rattles after it."),
("The camera creeps in", 550, 1500, 2090, "C", "from wide to centre", "The view comes closer and tilts more and more.", "A bow is dragged slowly over a steel cable, rises a fifth in a second and a half and gets rough. Quiet at first."),
("First cut", 1445, 1450, 1590, "A", "60 L low to 60 R high", "A white slash hits the seal, 22 sparks fall, the picture shakes.", "A steel edge at full force on thick iron glass: 6 ms bite, a hard body at 180 Hz, sparks on stone."),
("Second cut", 1595, 1600, 1740, "A", "60 R to 60 L, lower", "From the other side.", "Another real take: lower, longer edge, a piece of glass breaks out."),
("Third cut", 1745, 1750, 2000, "A", "centre, from top to bottom", "Straight down, nearly vertical.", "The hardest of the three: edge, crack through the whole seal, a deep knock behind it as if a door is hit."),
("Orange cracks", 1450, [1480, 1630, 1790, 1950], 2090, "C", "from the centre out", "A web of orange cracks grows from every cut.", "Thick glass cracks under tension, four times, each longer than the last."),
("Red cracks", 1600, [1700, 1850, 1960, 2030, 2075], 2095, "C", "all round", "A second, red web spreads.", "Dry ticks in ice, the gaps get shorter."),
("The seal trembles", 1750, 2050, 2096, "C", "centre", "It shakes harder and harder.", "Iron rings rattle against stone, faster, then stop 4 ms before the break."),
("Break: crack", 2100, 2100, 2180, "A", "centre", "White-orange flash. The seal bursts.", "A cast iron plate splits, 5 ms, bone dry, the hardest hit of all."),
("Break: body", 2100, 2105, 2600, "A", "wide", "44 red shards, 60 sparks, 18 clouds of smoke.", "The stone door falls: 70 to 160 Hz, 400 ms, chest."),
("Break: deep", 2100, 2108, 2450, "A", "mono", "The picture shakes hard, the camera is thrown back.", "A clean fall from 58 to 42 Hz, 280 ms."),
("Red glass flies", 2105, [2140, 2260, 2400, 2580, 2800], 3100, "B", "centre to both sides", "The shards tumble outward.", "Thick red glass, big pieces first, five waves, the last ones ring in D minor."),
("Two shock waves", 2110, [2120, 2260], 2750, "C", "from the centre out", "Two waves run out, 600 ms.", "Two walls of dark air roll over us, the second is lower."),
("The black moon opens", 2120, 2450, 4550, "A", "centre, wide", "A black disc opens in 350 ms, with a burning corona and a turning spiked ring.", "A real big tam-tam, struck softly in the middle, it grows by itself, dark and wide. Under it four real low trombones or horns hold ONE open fifth, D and A, from 2130, strong, then slowly quieter. No choir, no voice."),
("The icon slams in", 2180, 2350, 2700, "B", "centre", "The trait icon comes from 2.4 times its size.", "A big iron stamp on leather and stone."),
("SECRET", 2400, 2680, 2950, "B", "centre", "The word lands at 2680.", "The iron stamp, hot, with a hiss."),
("Name of the trait", 2500, 2780, 3300, "B", "centre", "The name lands at 2780.", "The same stamp an octave deeper, one low bell in D."),
("Eighteen flames", 2150, 2400, 4550, "bed", "circle round the head", "Eighteen tongues of flame flicker round the disc.", "Real coal fire, slow and low, it moves in a circle."),
("Bolts on the rim", 2200, [2340, 2840, 3240, 3740, 4140], 4500, "D", "random places on the rim", "Bolts jump along the rim all the time.", "The game already plays its own SecretCrackle at 2300, 2800, 3200, 3700, 4100 and 4500. Leave room: only a soft fizz 40 ms after each of the first five."),
("Embers rise", 2500, [2900, 3500, 4100], 4550, "D", "wide", "Embers float up.", "Three soft sprays of embers."),
("The moon looks at us", 3300, 3400, 4500, "D", "centre", "Nothing new. It just hangs there.", "The heartbeat comes once more, very far and very slow, under the fifth."),
("Fade", 4520, 4550, 4800, "mix", "wide", "The picture fades.", "Everything sinks to digital zero at 4800."),
]
