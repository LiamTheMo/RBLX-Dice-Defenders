"""RB15 Ashtara taken by the black water (sheet References/R3_Uruk/RB11_Ishtar_Drowned.png): ash-white tails, a grey dress in tatters over tar legs, the
star in her mace gone green. Same skeleton, walk and clips as RB11."""
exec(open(os.path.join(HERE, "..", "r3", "ishtar.py"), encoding="utf8").read())
exec(open(os.path.join(HERE, "..", "r3", "drowned.py"), encoding="utf8").read())

KIN, NAME, ID = "Ishtar", "IshtarDrowned", "RB15"
SILVER = ("E4E4EA", "C4C5CE", "8C8D99", "585966")
PAL = {**PAL, "skin": ("B4C8B2", "95AE96", "6C856F", "475A4B"), "hair": ("F6F6FA", "DCDDE4", "ABACB8", "777884"), "rose": ("C4567A", "A43E60", "772A45", "4D1A2C"), "teal": ("4CB8AC", "349488", "226A62", "144540"), "gold": SILVER,
       "silk": ("A4A4AE", "83838E", "5E5E6A", "3E3E49"), "silkD": ("5C5C68", "464651", "31313B", "202028"), "navy": ("3E3E4C", "2A2A36", "1C1C26", "121219"), "wood": ("56505C", "3F3A45", "2B2730", "1B181F"),
       "white": "EFFFF8", "iris": "22DC92", "irisD": "0E7C50", "lip": "5E7365", "star": JADE}
LINE, DRY = (3.0, 0.55), {"hair", "rose", "teal", "skin"}
_gown, _limbs = gown, limbs


def gown(m):
    """The dress ends in tatters."""
    v0 = len(m.v)
    _gown(m)
    for i in range(v0, len(m.v)):
        p = m.v[i]
        if p.z < 3.4:
            k = round((math.atan2(p.x, -p.y) % math.tau) / math.tau * 26)
            p.z += (0.0, 0.5, 0.12, 0.62, 0.25, 0.0, 0.55)[k % 7] * min(1, (3.4 - p.z) / 0.8)
    m.gown = (v0, len(m.v))


def limbs(m):
    f0 = len(m.f)
    _limbs(m)
    m.legs = f0


def DROPS(m):
    seen = []
    for i in sorted(range(*m.gown), key=lambda i: m.v[i].z):
        p = m.v[i]
        if p.z < 3.25 and len(seen) < 16 and all((V((p.x, p.y, 0)) - V((q.x, q.y, 0))).length > 0.55 for q in seen):
            seen.append(p.copy())
            drop(m, p, m.w[i], 0.7 + 0.4 * (len(seen) % 3) / 2)


def CRACKS(m, g):
    rng, front = random.Random(3), outside(m, [i for i in range(m.legs, len(m.f)) if max(m.w[m.f[i][0]], key=m.w[m.f[i][0]].get)[:4] in ("Thig", "Shin", "Foot")])
    for view, turn in (((0, -1, 0), 1), ((0, 1, 0), -1)):
        for s in (1, -1):
            X = lambda *q: [(s * x * turn, z) for x, z in q]
            main = bolt(rng, *X((1.22, 0.55), (0.98, 2.75)), n=7, amp=0.16)
            crack(m, g, front, main, 0.065, view)
            crack(m, g, front, bolt(rng, main[3], (main[3][0] + 0.32 * s * turn, main[3][1] + 0.6), 3, 0.08), 0.048, view)
            crack(m, g, front, bolt(rng, main[4], (main[4][0] - 0.3 * s * turn, main[4][1] + 0.65), 3, 0.08), 0.048, view)
