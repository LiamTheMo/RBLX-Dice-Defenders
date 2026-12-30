"""AST: what Ashtara's roll adds to the Odyssey island (Roll/Cutscene/EventRoll; mockup Assets/UI/mockups/roll_v2/event_roll_film.png), Neon, tinted by the
rarity. The star in the sky comes in two halves of facets, one lighter than the other; the lines lie on the mosaic of the island's floor, measured from it."""
from .kit import V, math

LONG, SHORT, VALLEY, DEEP = 10, 5.6, 2.1, 1.7  # the star, from its middle
TIP, DIP = 10.6, 5.19  # a point of the mosaic star; where two of them meet


def at(r, a):
    return r * math.cos(math.radians(a)), r * math.sin(math.radians(a))


def facets(side):
    def f(m):
        front, back = V((0, -DEEP, 0)), V((0, DEEP, 0))
        for i in range(8):
            x, z = at(SHORT if i % 2 else LONG, 45 * i)
            p, q = at(VALLEY, 45 * i + 22.5 * side)
            tip, dip = V((x, 0, z)), V((p, 0, q))
            mid = (tip + dip) / 4
            for t in ((front, tip, dip), (back, tip, dip), (front, back, tip), (front, back, dip)):
                m.lit(t, "white", sum(t, V()) / 3 - mid)
    return f


def point(m):
    tip = V((TIP, 0, 0.06))
    for s in (-1, 1):
        x, y = at(DIP, 22.5 * s)
        d = (tip - V((x, y, 0.06))).normalized()
        n = V((-d.y, d.x, 0)) * 0.15
        a, b = V((x, y, 0.06)) - d * 0.1, tip + d * 0.2
        m.slab([a - n, b - n, b + n, a + n], 0.12, "white")


PROPS = {"AstStarA": facets(1), "AstStarB": facets(-1), "AstPoint": point, "AstRing": lambda m: m.hoop(11.55, 0.3, 0.12, "white", 48, z=0.06)}
