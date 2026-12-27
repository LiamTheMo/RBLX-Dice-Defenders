KEY, TITLE, TOTAL, WIRE = "Evolution", "A die evolves", 5800, "whole"
STORY = """The player's die floats in the dark. Up to five collected materials appear, spiral in and are swallowed. The die lifts, spins faster, burns white and bursts
into its new form, with one more star than before. The player worked for this for days: anticipation, strain, joy.
Materials: ivory and polished stone (the die), light as thin metal, a real wind-up mechanism, a triangle, small real brass, a harp."""
SPACES = """- 0 to 3100: a small round temple of stone, warm echo of 1 s.
- 3100 to the end: the roof is open: wide, bright, tail of 2.5 s."""
CUES = [
("Curtain of black", 0, 0, 350, "C", "wide", "The menu goes black.", "A soft leather book closes."),
("Light wakes up", 350, 420, 800, "C", "centre, from above", "Light starts to fall on the die, 350 to 800.", "A big wooden shutter opens slowly, a warm metal tone, bowed, comes through the gap."),
("Temple", 350, 500, 3080, "bed", "wide", "The die floats, thin mist.", "Air in a stone room, nearly nothing."),
("Materials appear", 550, [550, 580, 610, 640, 670], 760, "C", "in a circle round the head", "Up to five materials pop in round the die.", "Five little objects are set down on glass: a stone, a crystal, a bone, a coin, a feather. Every one different."),
("They spiral in", 600, 1300, 2000, "C", "circles, closer and faster", "They circle and come closer.", "Something light is swung on a string, slow then fast, with a soft hum."),
("Swallowed, five times", 1310, [1320, 1490, 1660, 1830, 2000], 2150, "D", "centre", "They are swallowed one after the other, 170 ms apart, the last at 2000.", "The game plays EvolveAbsorb1 to 5 here itself. Leave room: only a soft suck of air 30 ms before each."),
("The die wakes", 2000, 2010, 2300, "B", "centre", "A pulse of light, the die lifts off.", "An ivory cube is knocked from inside, a deep warm answer at 100 Hz."),
("Pillar of light", 2020, 2300, 3095, "C", "centre, low to high", "A pillar of light opens, 500 ms.", "Real strings, four players, start on one note and slowly climb two octaves, played near the bridge."),
("The die spins faster", 2000, [2100, 2320, 2500, 2640, 2750, 2840, 2910, 2965, 3010, 3045, 3075], 3095, "B", "centre, turns", "The die turns faster and faster.", "Its edges cut the air: eleven beats, slower at first, then a blur. A wooden wheel with a leather flap, real, not a pitched loop."),
("Three rings close in", 2050, [2150, 2480, 2760], 3050, "C", "from both sides to the centre", "Rings close in on the die, again and again.", "Three bowed cymbals played backwards, each shorter and higher."),
("Ribbons tighten", 2200, 2800, 3090, "D", "circles", "Bands of light wind tighter.", "Silk ribbons pulled through a ring."),
("It trembles", 2500, 2950, 3090, "C", "centre", "It shakes and burns white.", "A stone cube rattles on a glass table, harder and harder. A triangle rolls, very soft."),
("Held breath", 3088, 3090, 3100, "mix", "centre", "For a blink nothing moves.", "All of it stops 10 ms before the burst."),
("Burst: crack", 3100, 3100, 3180, "A", "centre", "White flash of 450 ms.", "The old shell of the die breaks: ivory and stone, 5 ms, dry and bright."),
("Burst: body", 3100, 3105, 3550, "A", "wide", "Three waves, 70 gold sparks, 30 shards.", "A concert bass drum and a floor tom at once, 80 to 160 Hz, 340 ms, springy, happy."),
("Burst: deep", 3100, 3107, 3420, "A", "mono", "The camera is thrown back.", "A clean fall from 62 to 46 Hz, 260 ms."),
("Three waves", 3100, [3110, 3170, 3230], 3800, "C", "from the centre out", "Three waves run out, 60 ms apart.", "Three rubbed drum skins, wider each time."),
("Fanfare", 3104, [3115, 3205], 4600, "A", "wide", "Rays, halo and sign open.", "Real brass, two trumpets, two horns, one trombone: a short pick-up and one bright D major chord, loud, warm, not longer than 900 ms, with a harp that runs up through it."),
("Shell pieces fly", 3105, [3180, 3320, 3480, 3700], 4000, "C", "centre to both sides", "Pieces of the old shell fly out.", "Ivory chips and gold leaf fall on stone, four different waves."),
("The die comes down", 3150, 3500, 3850, "C", "centre", "It sinks, still spinning, and slows down.", "The cube turns on stone, heavy, slower, the last three edges can be counted, it settles with a soft knock at 3830."),
("EVOLVED!", 3300, 3580, 3850, "B", "centre", "The word lands at 3580.", "A golden stamp on leather with a short cymbal."),
("Stars and name", 3500, [3500, 3560, 3620], 3740, "D", "L to R", "The old stars and the name appear.", "Three little metal clicks, up a scale."),
("The new star", 3750, 3970, 4500, "A", "centre", "The new star slams into its place at 3970: gold flash, shake, 24 sparks.", "The reward moment, snappy and satisfying: a bright steel anvil tap, a wooden knock under it at 150 Hz, and a glockenspiel in D that rings. It must feel as good as opening a reward."),
("Star sparks", 3975, [3990, 4080, 4200], 4450, "D", "centre to both sides", "24 gold sparks.", "Three sprinkles of gold on glass."),
("News lines", 4040, [4050, 4150], 4260, "C", "centre", "Two lines with what is better now slide in, at 4050 and 4150.", "Two cards are put on felt, quick, each with a small rising bell."),
("Gold rain", 3400, [4400, 4800, 5250], 5550, "D", "from high, wide", "Gold keeps falling to the end.", "Thin gold leaf and small bells, three soft waves."),
("Warm end", 4400, 4600, 5550, "D", "centre", "The new die turns slowly in the light.", "The harp rolls the D major chord once, softly, then one low cello note."),
("Fade", 5520, 5550, 5800, "mix", "wide", "The picture fades.", "Everything sinks to digital zero at 5800."),
]
