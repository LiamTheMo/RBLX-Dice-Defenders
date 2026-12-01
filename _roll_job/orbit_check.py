"""Design check for design.md: re-runs orbit_proto clearance in the real station frame L and solves the camera framing.
Frame L: origin die centre (Roblox Y36), +Y up, +Z toward the station front (stairs). Blender (x,y,z) -> L (x, z-28, -y).
Run: python -I orbit_check.py  (asserts are the self-check)."""
import numpy as np, orbit_proto as P

D = np.radians
def blender_to_L(v): x, y, z = v; return np.array([x, z, -y], float)
def n_blender(rot): return rot @ np.array([0, 0, 1.0])
# ring normals from the as-built tilts, Blender XYZ Euler = Rz @ Rx (X applied first); must equal the deployed
# RollingStation.client.luau RINGS normals mapped Roblox-local -> L by (x,y,z) -> (-x, y, -z)
N0 = {"GoldA": blender_to_L(n_blender(P.rx(D(7)))),
      "GoldB": blender_to_L(n_blender(P.rz(D(55)) @ P.rx(D(-62)))),
      "Purple": blender_to_L(n_blender(P.rz(D(-30)) @ P.rx(D(45))))}
_CLIENT = {"GoldA": (0, 0.99255, -0.12187), "GoldB": (0.72327, 0.46947, 0.50644), "Purple": (0.35355, 0.70711, -0.61237)}
for _k, _v in _CLIENT.items():
    assert np.allclose(N0[_k], [-_v[0], _v[1], -_v[2]], atol=1e-4), _k
OUTER = {"GoldA": 17.5, "GoldB": 12.4 + 0.95, "Purple": 9.6 + 0.9}  # GoldA studs: as-built extent 35.0/2

def set_cam(phi_deg):
    c = np.array([0, np.sin(D(phi_deg)), np.cos(D(phi_deg))]); P.CAM = c
    P.E1 = np.array([1.0, 0, 0]); P.E2 = np.cross(c, P.E1)
    for k, n in N0.items(): P.RINGS[k]["n0"] = n

def ring_pts(name, nt=480, npts=180):
    p = P.RINGS[name]; per = 24.0 if name != "Purple" else 12.0
    th = np.linspace(0, 2*np.pi, npts, endpoint=False); out = []
    for t in np.linspace(0, per, nt, endpoint=False):
        c, u, v, n = P.frame(p, t)
        out.append(c + OUTER[name]*(np.cos(th)[:, None]*u + np.sin(th)[:, None]*v))
    return np.concatenate(out)

def project(pts, phi, d, ay):
    A = np.array([0, ay, 0.0]); pos = A + d*np.array([0, np.sin(D(phi)), np.cos(D(phi))])
    f = (A - pos)/np.linalg.norm(A - pos); r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f)
    rel = pts - pos; z = rel @ f
    return rel @ r / z, rel @ u / z, pos

def fit(pts, phi, ay, fov, aspect, margin):
    lo, hi = 5.0, 200.0
    for _ in range(50):
        d = (lo + hi)/2; x, y, _ = project(pts, phi, d, ay); t = np.tan(D(fov/2))*(1 - margin)
        ok = (np.abs(y) <= t).all() and (np.abs(x) <= aspect*t).all()
        lo, hi = (lo, d) if ok else (d, hi)
    return hi

def sphere(c, r, n=400):
    g = np.random.default_rng(3).normal(size=(n, 3)); return c + r*g/np.linalg.norm(g, axis=1)[:, None]

def disc_rim(y, r, n=180):
    a = np.linspace(0, 2*np.pi, n); return np.stack([r*np.cos(a), np.full(n, y), r*np.sin(a)], 1)

def luminance(h):
    c = np.array([int(h[i:i+2], 16)/255 for i in (0, 2, 4)])
    c = np.where(c <= 0.04045, c/12.92, ((c + 0.055)/1.055)**2.4); return float(c @ [0.2126, 0.7152, 0.0722])
def contrast(a, b): la, lb = sorted([luminance(a), luminance(b)]); return (lb + 0.05)/(la + 0.05)

if __name__ == "__main__":
    PHI, FOV = 10.0, 55.0
    set_cam(PHI)
    print("normals L", {k: np.round(v, 3).tolist() for k, v in N0.items()})
    r = P.run(mults=(1, 2.2, 4)); print({k: round(v["worst"], 3) for k, v in r.items()})
    assert all(v["worst"] >= P.MIN_CLEAR for v in r.values()), "clearance violated in frame L"
    rings = {k: ring_pts(k) for k in N0}; allr = np.concatenate(list(rings.values()))
    die = sphere(np.zeros(3), 7.96); rim = disc_rim(-16.3, 11.9)
    for asp in (16/9, 2.16):
        dW = fit(np.concatenate([allr, die, rim]), PHI, -4.0, FOV, asp, 0.05)
        dE = fit(np.concatenate([allr, die]), PHI, -2.0, FOV, asp, 0.02)
        dM = fit(np.concatenate([rings["GoldB"], rings["Purple"], die]), PHI, -1.0, FOV, asp, 0.04)
        print(f"aspect {asp:.2f}: wide {dW:.1f}  ease {dE:.1f}  medium {dM:.1f}")
    t = np.tan(D(FOV/2))
    for d in (40.0, 38.0):  # medium poses: share of GoldA time samples with any point off screen (aim -1)
        x, y, _ = project(rings["GoldA"], PHI, d, -1.0)
        off = ((np.abs(y) > t) | (np.abs(x) > 2.16*t)).reshape(480, -1).any(1).mean()
        print(f"medium {d}: GoldA cropped in {off:.0%} of frames")
    # push end: face-locked die, front face half 5 at depth d-5, FOV 45, widest aspect covered
    d_end, f_end = 9.0, 45.0
    a_max = 4.6/(np.tan(D(f_end/2))*(d_end - 5)); print("push end covers aspect <=", round(a_max, 2))
    assert a_max >= 2.52 and d_end > 7.96 + 0.5, "push end clips or fails to cover"
    for s, h in {"Common": "DDE1F0", "Rare": "2E74FA", "Epic": "9E4CFA", "Legendary": "FAD84E", "Mythic": "FB4FE6"}.items():
        dk, lt = contrast(h, "1E2350"), contrast(h, "F4F5FA")
        print(s, "pips", "dark" if dk >= lt else "light", round(dk, 2), round(lt, 2))
    print("OK")
