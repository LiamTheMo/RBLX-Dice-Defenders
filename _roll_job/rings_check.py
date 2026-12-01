"""Ring revolve model check (D_rings.md). Each ring is centred on the die centre and its plane rotates about a fixed
axis through that centre (frame L), angle = 2*pi*rpm/60 * s (ring clock s, ds/dt = ramp multiplier m).
Checks: clearance (analytic: every ring point stays at its reach from the centre, the die fits its circumsphere),
numeric clearance over ring angle x die orientation, axis vs plane, coplanar runs, front/behind crossings,
and the wide-shot framing of ring A at FOV 55 in world studs (station meshes are imported at 1.1x).
Usage: python rings_check.py"""
import numpy as np

SCALE = 1.1  # station MeshPart Size / MeshSize (measured in Studio)
HALF, BEVEL = 5.0, 0.95  # design units
CIRCUM = (np.sqrt(3) * (HALF - BEVEL) + BEVEL)
MIN_CLEAR = 0.6
RINGS = {  # design units; axis / n0 in L
    "GoldA": dict(R=15.2, tube=1.15, n0=[0, 0.99255, 0.12187], axis=[1, 0.25, 0], rpm=12),
    "GoldB": dict(R=12.4, tube=0.95, n0=[-0.72327, 0.46947, -0.50644], axis=[0.3, 1, 0.5], rpm=15),
    "Purple": dict(R=9.6, tube=0.90, n0=[-0.35355, 0.70711, 0.61237], axis=[0.7, -0.15, 0.7], rpm=20),
}
# world studs, measured from the mesh vertices about each ring's centre (Studio, EditableMesh)
REACH = {"GoldA": (14.18, 19.25), "GoldB": (11.77, 15.51), "Purple": (9.578, 11.55)}
DIE_RMAX_WORLD = 8.761
M_AIM = -1.0  # aimY of poses M / M39 / M38 (Data.Camera.poses)


def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


def rot(k, a):
    k = unit(k)
    K = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    return np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K


def sdf(q):  # rounded box, design units, q (N,3)
    b = HALF - BEVEL
    d = np.abs(q) - b
    return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(axis=1), 0) - BEVEL


def ring_pts(name, theta, n=720):
    r = RINGS[name]
    n0 = unit(r["n0"])
    u = unit(np.cross(n0, [0, 1, 0]))
    v = np.cross(n0, u)
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    P = r["R"] * (np.outer(np.cos(a), u) + np.outer(np.sin(a), v))
    return P @ rot(r["axis"], theta).T


def main():
    rng = np.random.default_rng(7)
    print(f"die circumradius design {CIRCUM:.4f}, world {CIRCUM * SCALE:.4f} (measured {DIE_RMAX_WORLD})")
    # random die orientations (uniform quaternions)
    q = rng.normal(size=(400, 4))
    q /= np.linalg.norm(q, axis=1, keepdims=True)
    dies = []
    for w, x, y, z in q:
        dies.append(np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                              [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                              [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]))
    for name, r in RINGS.items():
        n0, ax = unit(r["n0"]), unit(r["axis"])
        analytic = r["R"] - r["tube"] - CIRCUM
        worst = np.inf
        for th in np.linspace(0, 2 * np.pi, 96, endpoint=False):
            P = ring_pts(name, th, 360)
            for Rd in dies[::4]:
                worst = min(worst, sdf(P @ Rd).min() - r["tube"])
        tilt = np.degrees(np.arcsin(abs(n0 @ ax)))
        world = REACH[name][0] - DIE_RMAX_WORLD
        print(f"{name}: axis {np.round(ax, 3)} out of plane {tilt:.1f} deg; clearance design analytic {analytic:.3f} "
              f"numeric {worst:.3f} (x1.1 = {worst * SCALE:.3f} world); mesh-measured world {world:.3f}")
        assert worst >= analytic - 1e-6 and analytic * SCALE >= MIN_CLEAR and world >= MIN_CLEAR
    # coplanar runs and front/behind crossings at m = 1 over 600 s
    dt, T = 0.01, 600
    s = np.arange(0, T, dt)
    N = {}
    for name, r in RINGS.items():
        w = 2 * np.pi * r["rpm"] / 60
        n0, ax = unit(r["n0"]), unit(r["axis"])
        # Rodrigues on n0 for every s
        c, sn = np.cos(w * s)[:, None], np.sin(w * s)[:, None]
        N[name] = n0 * c + np.cross(ax, n0) * sn + np.outer(1 - c[:, 0], ax) * (ax @ n0)
    names = list(RINGS)
    for i in range(3):
        for j in range(i + 1, 3):
            d = np.abs(np.sum(N[names[i]] * N[names[j]], axis=1))
            near = d > np.cos(np.radians(20))
            runs, cur = [], 0
            for f in near:
                cur = cur + 1 if f else (runs.append(cur) or 0) if cur else 0
            longest = max(runs + [cur]) * dt
            print(f"{names[i]}/{names[j]}: within 20 deg of coplanar {near.mean() * 100:.1f}% of time, longest {longest:.2f} s at m1")
    depth = unit([0, 0.1736, 0.9848])
    for name, r in RINGS.items():
        ax, n0 = unit(r["axis"]), unit(r["n0"])
        tip0 = unit(np.cross(n0, ax))
        w = 2 * np.pi * r["rpm"] / 60
        c, sn = np.cos(w * s), np.sin(w * s)
        tip = np.outer(c, tip0) + np.outer(sn, np.cross(ax, tip0))
        dd = tip @ depth
        ups = np.sum((dd[:-1] < 0) & (dd[1:] >= 0))
        print(f"{name}: tip depth amplitude {np.abs(dd).max():.2f} R, upward crossings {ups / T * 60:.1f}/min at m1")
    # framing: ring A sweeps (almost) its whole reach sphere; tangent cone of that sphere vs vertical half FOV 27.5
    phi = np.radians(10)
    poses = (("W", 51.2, -4), ("E", 45.9, -2), ("M", 40, M_AIM), ("M39", 39, M_AIM), ("M38", 38, M_AIM), ("MS", 40, 1.5))
    for pose, d, aimY in poses:
        cam = np.array([0, aimY + np.sin(phi) * d, np.cos(phi) * d])
        dist = np.linalg.norm(cam)
        centre = np.degrees(np.arctan2(-cam[1], cam[2])) + 10  # die centre above the frame centre (deg)
        for label, reach in (("torus", (RINGS["GoldA"]["R"] + RINGS["GoldA"]["tube"]) * SCALE), ("mesh", REACH["GoldA"][1])):
            half = np.degrees(np.arcsin(reach / dist))
            print(f"  {pose} aimY {aimY}: {label} reach {reach:.2f}: top {centre + half:+.1f} bottom {centre - half:+.1f} (limit +-27.5)")


if __name__ == "__main__":
    main()
