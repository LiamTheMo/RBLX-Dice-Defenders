"""STK: the Merge Streak blast (mockup Assets/UI/mockups/streak/streak_blast.png): one giant white die with violet edges, the pieces it bursts
into, the speed shapes behind it and the shock ring. The die's five is on top, where the match camera looks."""
from .kit import CIRC
from .MRG import die


def piece(poly, depth, pip):
    """A broken-off corner: white front, violet sides, half a pip on it, middle at the origin."""
    def draw(m):
        m.plate(poly, depth, "purple", 0.3, "white", u=0.62)
        x, z, r = pip
        m.plate([(x + a, z + b) for a, b in CIRC(r, 8)], 0.16, "purple", 0.1, y=-depth / 2 - 0.05, u=0.5)
    return draw


def speed(m):  # three hard shapes trailing up from the die (its way down is -Z)
    for x, y, h, w in ((-1.7, 0.2, 4.6, 0.8), (0.1, -0.3, 6.4, 1.05), (1.8, 0.3, 4.0, 0.7)):
        m.ribbon([(x, y, 0), (x, y, h * 0.35), (x, y, h)], [w * 0.7, w, 0], (0, -1, 0), 0.5, ("violet", "pink"), 0.55, 0.95)


def ring(m):
    m.hoop(4.2, 0.7, 0.35, "pink", 32, u=0.7)
    m.hoop(4.0, 0.3, 0.6, "white", 32, u=0.85)


PROPS = {
    "StkDie": lambda m: die(m, 0.62, "white", "purple", "purple", r=0.125),
    "StkShardA": piece([(-0.9, -1.2), (0.5, -1.6), (1.1, 0.2), (0.6, 1.5), (-0.7, 1.1)], 1.1, (0.2, 0.5, 0.42)),
    "StkShardB": piece([(-1.3, -0.5), (0.1, -1.1), (1.4, -0.2), (0.9, 0.8), (-0.8, 0.9)], 1.0, (-0.45, 0.2, 0.38)),
    "StkShardC": piece([(-0.6, -0.9), (0.7, -0.6), (0.3, 1.2)], 0.7, (0.1, -0.2, 0.26)),
    "StkSpeed": speed,
    "StkRing": ring,
}
