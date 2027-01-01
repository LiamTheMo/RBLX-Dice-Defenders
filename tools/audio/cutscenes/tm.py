KEY, TITLE, TOTAL, WIRE = "MythicTrait", "A Mythic trait is rolled", 3700, "whole"
STORY = """Night sky. A falling star comes down in an arc, lands, and a flower of crystal opens petal by petal around a dark silhouette. Then the silhouette
flashes pink and white and the trait stands there. The player just got something very rare: this must feel like a gift that opens, tender first and proud after.
Materials: crystal, thin glass, a real celesta, a harp, silk, star dust (fine salt on glass)."""
SPACES = """- 0 to 1000: open night, nearly dry, high and thin.
- 1000 to 1700: the inside of a big glass flower, close, short bright echo.
- 1700 to the end: wide and high, soft tail of 2 s."""
CUES = [
("Curtain of black", 0, 0, 420, "C", "wide", "The menu goes black in 150 ms.", "A silk cloth is pulled over a lamp: soft, quick, the room goes away."),
("Night", 150, 200, 1000, "bed", "wide", "Black, then a night sky.", "Very thin cold air. No pad."),
("The star falls", 550, [560, 780, 980], 1000, "B", "70 R high to centre low", "A star falls in an arc from the upper right, faster and faster, with a pink and violet trail of sparkles.", "A glass rod is stroked along a crystal bowl and slides DOWN a sixth while it gets faster and closer, and fine salt runs over a glass plate as the trail. No whistle, no synth sweep."),
("It lands", 995, 1000, 1500, "A", "centre", "It touches the ground: 26 sparkles, a small shake.", "A crystal glass is set on stone with a felt mallet under it: a clear ping near 1.2 kHz, a soft round thud at 110 Hz, then 26 tiny grains jump away."),
("Pink ring", 1000, 1010, 1700, "C", "from the centre out", "A pink ring opens until 1750.", "A wet finger goes once round a big wine glass, from the middle to both sides."),
("Violet wave", 1080, 1090, 1700, "C", "from the centre out, low", "A violet wave follows.", "The same with a bigger, darker bowl, a fifth lower."),
("Halo opens", 1000, 1200, 1650, "D", "centre", "A halo and a star-shaped sign open, swing past their size and settle by 1600.", "A fan of thin glass strips opens and stops."),
("Sixteen petals", 1000, [1000, 1020, 1040, 1060, 1080, 1100, 1120, 1140, 1160, 1180, 1200, 1220, 1240, 1260, 1280, 1300], 1700, "B", "in a circle round the head", "Sixteen crystal petals open one after another, one every 20 ms, each needs half a second.", "SIXTEEN different real crystal notes, a run up through two octaves in E flat major, played on glass or celesta, each with its own small crack of ice at the start. It must sparkle like one long upward gesture, but every note is there."),
("Motes rise", 1100, [1200, 1450], 1700, "D", "wide", "Light rises from the ground.", "Two breaths of star dust."),
("Light slides down the silhouette", 1050, 1350, 1690, "C", "centre, high to low", "A band of light glides over the dark shape while the camera comes closer.", "A thin blade of glass is drawn slowly over silk, falls in pitch, very close."),
("Held breath", 1640, 1660, 1698, "mix", "centre", "Everything is ready.", "All tails duck for 40 ms."),
("Reveal: flash", 1700, 1700, 1790, "A", "centre", "Pink-white flash.", "A thin sheet of ice breaks: 5 ms, clean and bright, not harsh."),
("Reveal: body", 1700, 1706, 2100, "A", "centre", "The trait icon slams in from one and a half times its size.", "A soft big felt drum at 90 to 150 Hz, 260 ms, with a low harp string plucked at the same time."),
("Reveal: chord", 1702, 1715, 3400, "A", "opens from the centre to both sides", "The flower shines.", "Harp and celesta together, one E flat major chord with an added ninth, rolled upward within 90 ms, rings out."),
("Shards and sparkles fly", 1705, [1740, 1850, 2000, 2200, 2500], 3000, "C", "slowly outward, both sides", "Sixty sparkles and twenty-six crystal shards float out slowly.", "Five handfuls of tiny crystal pieces, each lighter than the one before."),
("Second ring", 1860, 1870, 2400, "D", "from the centre out", "Another ring runs out.", "Finger round a glass, one third higher."),
("MYTHIC", 1850, 2130, 2450, "B", "centre", "The word MYTHIC slams in and lands at 2130.", "A silver stamp on thick silk with one bright bell in B flat."),
("Name of the trait", 1950, 2230, 2650, "B", "centre", "The name lands at 2230.", "The same stamp, deeper, bell in E flat, warm."),
("The flower drifts apart", 1800, [2300, 2800, 3200], 3500, "D", "wide, slow circle", "The petals float outward and turn.", "Three single crystal notes, far apart, each softer."),
("Icon breathes", 2400, 2600, 3500, "D", "centre", "The icon gently grows and shrinks.", "Two notes of a glass harp, E flat and B flat, very quiet."),
("Fade", 3420, 3450, 3700, "mix", "wide", "The picture fades.", "Everything sinks to digital zero at 3700."),
]
