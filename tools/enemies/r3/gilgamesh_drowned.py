"""RB14 King Gilga taken by the black water (sheet References/R3_Uruk/RB10_Gilgamesh_Drowned.png): the same man, silver for gold, ash-white hair, a wine
red cloth that runs out in tar. Same skeleton, walk and clips as RB10."""
exec(open(os.path.join(HERE, "..", "r3", "gilgamesh.py"), encoding="utf8").read())
exec(open(os.path.join(HERE, "..", "r3", "drowned.py"), encoding="utf8").read())

KIN, NAME, ID = "Gilgamesh", "GilgameshDrowned", "RB14"
SILVER = ("E2E2E8", "C2C3CC", "8B8C97", "595A65")
PAL = {**PAL, "skin": ("C6D4C4", "A9BCAA", "7B8F7F", "51625A"), "hair": ("FBFBFF", "E6E7EE", "B0B2C0", "7C7E8E"), "gold": SILVER, "blue": ("8E3048", "6C2036", "4A1424", "2E0C17"), "suit": ("3A3646", "2A2734", "1D1B25", "131119"),
       "sash": ("9A4460", "7C3049", "552032", "381521"), "hem": ("B87A8C", "965C70", "6A3E4E", "482A36"), "white": "E8FFF4", "iris": "1FD68A", "lip": "5E7365", "amber": "E4E8F2"}
LINE, DRY = (3.3, 0.85), {"hem"}
_skirt, _cloth, _legs = skirt, cloth, legs


def skirt(m):
    """The plates over the hips stay clean."""
    f0 = len(m.f)
    _skirt(m)
    keep_dry(m, [i for i in range(f0, len(m.f)) if m.c[i] in ("gold", "blue")])


def cloth(m):
    v0, f0 = len(m.v), len(m.f)
    _cloth(m)
    for i in range(f0, len(m.f)):  # the line of the wall on the hem still shows through
        m.c[i] = "hem" if m.c[i] == "gold" else m.c[i]
    m.cloak, m.cloth = (v0, len(m.v)), (f0, len(m.f))


def legs(m):
    m.legs = len(m.f)
    _legs(m)


def DROPS(m):
    seen = []
    for i in sorted(range(*m.cloak), key=lambda i: m.v[i].z):
        p = m.v[i]
        if p.z < 2.4 and all((p - q).length > 0.62 for q in seen) and m.w[i]:
            seen.append(p.copy())
            drop(m, p, m.w[i], 0.8 + 0.5 * (len(seen) % 3) / 2)


def CRACKS(m, g):
    rng, front = random.Random(5), outside(m, [i for i in range(m.legs, len(m.f)) if max(m.w[m.f[i][0]], key=m.w[m.f[i][0]].get)[:4] in ("Thig", "Shin", "Foot")])
    for s in (1, -1):
        X = lambda *q: [(s * x, z) for x, z in q]
        main = bolt(rng, *X((1.28, 0.45), (1.02, 4.1)), n=9, amp=0.18)
        crack(m, g, front, main, 0.075)
        crack(m, g, front, bolt(rng, main[3], (main[3][0] + 0.38 * s, main[3][1] + 0.75), 3, 0.1), 0.055)
        crack(m, g, front, bolt(rng, main[5], (main[5][0] - 0.36 * s, main[5][1] + 0.8), 3, 0.1), 0.055)
        crack(m, g, front, bolt(rng, main[2], (main[2][0] - 0.34 * s, main[2][1] - 0.5), 2, 0.08), 0.05)
    cloth_ = [i for i in range(*m.cloth) if m.c[i] == "sash"]
    for view, rows in (((0, 1, 0), ((0.45, 2.05, 0.6, 3.9), (-0.5, 1.95, -0.35, 3.7), (1.4, 2.3, 1.2, 3.8), (-1.45, 2.2, -1.25, 3.9))), ((0, -1, 0), ((0.05, 2.1, -0.08, 3.4),))):
        surf = outside(m, cloth_, view)
        for x0, z0, x1, z1 in rows:
            main = bolt(rng, (x0, z0), (x1, z1), 6, 0.16)
            crack(m, g, surf, main, 0.075, view=view)
            crack(m, g, surf, bolt(rng, main[2], (main[2][0] - 0.3, main[2][1] + 0.55), 3, 0.09), 0.055, view=view)
