"""Used by RB13 Ereshka in match studs (boss 12 tall, die 4): wings of ash and slate."""
from .kit import MIRROR
from .uruk import wing


def ash_wing(m):  # right wing (root at the origin, 13 wide)
    wing(m, 11.0, ("ash", "slate"), 9, "lilac", 0.62, 3)


def slate(m):  # chunk of gate stone (centre at the origin)
    m.box((0, 0, 0), (1.9, 1.2, 1.3), "slate", 0.5, chamfer=0.22)


PROPS = {"GatWingR": ash_wing, "GatWingL": lambda m: m.place(MIRROR, ash_wing), "GatSlate": slate}
