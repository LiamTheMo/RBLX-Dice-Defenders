"""S01 Abductor: gold saucer with mint dome, drones, beam cone, gold rings, crop circle, claw prongs, mint shards."""
from .kit import MOVE, ROT, V, math


def saucer(m):
    m.lathe([(0, 1.75, "mint"), (0.75, 1.6, "mint"), (1.2, 1.15, "mint"), (1.35, 0.62, "gold"), (1.6, 0.55, "gold"), (2.2, 0.36, "navy"), (2.95, 0.12, "gold"), (3.4, -0.06, "brass"), (3.45, -0.2, "navy"), (2.65, -0.62, "gold"), (2.5, -0.78, "gold"),
             (1.75, -0.9, "mint"), (1.5, -1.05, "white"), (0, -1.05, "white")], 20, u=0.32)
    m.around(12, lambda i: m.orb((2.6, 0, 0.26), 0.25, "yellow", 0, u=0.7), a0=9)


def drone(m):
    m.lathe([(0, 0.62, "mint"), (0.36, 0.5, "mint"), (0.5, 0.2, "gold"), (0.72, 0.13, "navy"), (0.95, 0.03, "gold"), (1.15, -0.05, "brass"), (1.1, -0.2, "navy"), (0.6, -0.42, "gold"), (0.42, -0.5, "mint"), (0, -1.25, "mint")], 12, u=0.32)
    m.around(6, lambda i: m.orb((0.84, 0, 0.1), 0.12, "yellow", 0, u=0.8))


def cone(m):  # foot on the floor, mouth 6 studs up
    m.cone(6, 0.85, 2.7, "mint", 11, 0.4)
    m.hoop(2.85, 0.3, 0.16, "mint", 24, u=0.4)
    m.cone(5.4, 0.35, 1.3, "white", 6, 0.3)


def rings(m):
    for i, (r, z) in enumerate(((2.9, -1.5), (2.45, 0.3), (2.0, 2.0))):
        m.hoop(r, 0.26, 0.2, "gold", 22, 20 + i * 70, 340 + i * 70, z, u=0.3)


def crop(m):
    m.hoop(1.3, 0.3, 0.14, "mint", 18, u=0.45)
    for i in range(4):
        m.hoop(2.5, 0.45, 0.16, "mint", 6, 90 * i + 8, 90 * i + 82, u=0.4)
        m.hoop(3.7, 0.5, 0.2, "mint", 7, 90 * i + 50, 90 * i + 122, u=0.35)
        m.hoop(3.05, 0.16, 0.12, "teal", 5, 90 * i + 25, 90 * i + 65, u=0.8)
    m.around(8, lambda i: m.box((1.75, 0, 0.08), (0.7, 0.16, 0.14), "mint", 0.8), a0=22)


def claws(m):  # two bracket prongs that hold an enemy
    for s in (0, 180):
        m.at(ROT(s, "Z"))
        for i, (a, b) in enumerate((((1.0, 2.6), (1.9, 1.6)), ((1.9, 1.6), (2.05, 0.0)), ((2.05, 0.0), (1.9, -1.2)), ((1.9, -1.2), (1.1, -2.0)))):
            (x0, z0), (x1, z1) = a, b
            n = V((-(z1 - z0), 0, x1 - x0)).normalized() * 0.34
            p, q = V((x0, 0, z0)), V((x1, 0, z1))
            m.slab([p - n, q - n, q + n, p + n], 0.75, "mint", "teal", 0.62, 0.5)
    m.at(ROT(0, "Z"))


def shards(m):  # broken cells rising in the beam
    for i in range(16):
        a, z = i * 2.4, i * 0.42
        m.at(MOVE(math.cos(a) * (1.5 - z * 0.14), math.sin(a) * (1.5 - z * 0.14), z) @ ROT(37 * i, "X") @ ROT(53 * i, "Y"))
        k = 0.62 - 0.025 * i
        m.box((0, 0, 0), (k, k, k), "mint" if i % 3 else "gold", 0.6, 0.5, 0.12)
    m.at(ROT(0, "Z"))


PROPS = {"AbdSaucer": saucer, "AbdDrone": drone, "AbdCone": cone, "AbdRings": rings, "AbdCrop": crop, "AbdClaws": claws, "AbdShards": shards}
