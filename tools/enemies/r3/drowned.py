"""The black water on a figure that is already built (sheets References/R3_Uruk/*_Drowned.png): tar from the feet up to a ragged line, jade cracks that
glow in it, drops on the hems. Load it after the figure's script; it wraps finish_build. The script sets LINE = (height, raggedness), DRY = colour keys the
tar never touches, and CRACKS(m, g) / DROPS(m) = what is laid on last."""
import random

from mathutils.interpolate import poly_3d_calc

TAR = ("26232E", "16141C", "0E0D13", "08070B")
JADE = "38F0A0"
HIGH = ("Head", "Tail", "Veil", "Hand", "Fingers", "Forearm")  # bones whose faces stay dry
_dry_finish = finish_build


def keep_dry(m, faces):
    for i in faces:
        if not m.c[i].endswith("~"):
            m.c[i] += "~"


def stick(g, v0, m):
    """Points of g laid on the surface of m follow it: each takes the weights of the face it lies on."""
    tree = BVHTree.FromPolygons(m.v, m.f)
    for i in range(v0, len(g.v)):
        hit, _, f, _ = tree.find_nearest(g.v[i])
        ids, w = m.f[f], {}
        for j, k in zip(ids, poly_3d_calc([m.v[j] for j in ids], hit)):
            for b, x in m.w[j].items():
                w[b] = w.get(b, 0) + x * max(k, 0)
        best = sorted(w.items(), key=lambda t: -t[1])[:4]
        g.w[i] = {b: x / sum(q for _, q in best) for b, x in best if x > 1e-3}


def bolt(rng, a, b, n=5, amp=0.16):
    """A crack from a to b (x, height): straight stretches that change their mind."""
    a, b = V((*a, 0)), V((*b, 0))
    side = (b - a).cross(V((0, 0, 1))).normalized()
    pts = [a.lerp(b, i / n) + side * (amp * (1 if i % 2 else -1) * rng.uniform(0.5, 1) if 0 < i < n else 0) for i in range(n + 1)]
    return [(p.x, p.y) for p in pts]


def outside(m, faces, view=(0, -1, 0)):
    """What the viewer sees of these faces: a crack only breaks at their edges."""
    n = lambda f: (V(m.v[f[1]]) - V(m.v[f[0]])).cross(V(m.v[f[2]]) - V(m.v[f[0]]))
    fs = [m.f[i] for i in faces if len(m.f[i]) > 2 and abs(n(m.f[i]).normalized().dot(V(view))) > 0.15]
    edges = {tuple(sorted((f[i - 1], f[i]))) for f in fs for i in range(len(f))}
    return BVHTree.FromPolygons(m.v, fs), [(m.v[a], m.v[b]) for a, b in edges]


def crack(m, g, surf, pts, half, view=(0, -1, 0)):
    for k, (a, b) in enumerate(zip(pts, pts[1:])):
        d = (V((*b, 0)) - V((*a, 0))).normalized() * half
        w0, w1 = half * (1 - 0.6 * k / len(pts)), half * (1 - 0.6 * (k + 1) / len(pts))  # it runs out
        n = V((-d.y, d.x, 0)).normalized()
        q = [V((*a, 0)) - d * 0.5 - n * w0, V((*b, 0)) + d * 0.5 - n * w1, V((*b, 0)) + d * 0.5 + n * w1, V((*a, 0)) - d * 0.5 + n * w0]
        v0 = len(g.v)
        try:
            g.decal(surf, [(p.x, p.y) for p in q], 0.05, "jade", "Hips", view=view, sink=0.03)
        except AssertionError:  # it left the outline there: this stretch stays away
            del g.v[v0:], g.w[v0:]
            continue
        stick(g, v0, m)


def drop(m, p, w, size=1.0):
    p = V(p)
    m.limb([p + V((0, 0, 0.12)), p - V((0, 0, 0.16 * size)), p - V((0, 0, 0.34 * size)), p - V((0, 0, 0.54 * size)), p - V((0, 0, 0.64 * size))],
           [(0.15, 0.1), (0.06, 0.05), (0.1 * size, 0.09 * size), (0.09 * size, 0.08 * size), (0, 0)], "tar~", w, up=(0, 1, 0), n=5)


def soak(body):
    """The colour of every part that may get wet turns to tar under the line; the bake writes it into the texture."""
    for slot in body.material_slots:
        k, _, t = slot.material.name[2:].partition("~")
        if _ or k in DRY or k.rpartition("_")[0] in DRY:
            continue
        tone = int(k[-1]) if k[-2:-1] == "_" and k[-1].isdigit() else 1
        nt = slot.material.node_tree
        N = lambda kind: nt.nodes.new("ShaderNode" + kind)
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        pos, sep, scale, noise, line, under, mix = N("NewGeometry"), N("SeparateXYZ"), N("VectorMath"), N("TexNoise"), N("MapRange"), N("Math"), N("Mix")
        scale.operation, scale.inputs[1].default_value = "MULTIPLY", (1.5, 1.5, 0.22)
        nt.links.new(pos.outputs["Position"], scale.inputs[0])
        nt.links.new(pos.outputs["Position"], sep.inputs[0])
        nt.links.new(scale.outputs[0], noise.inputs["Vector"])
        noise.inputs["Scale"].default_value, noise.inputs["Detail"].default_value = 1.0, 0.0
        nt.links.new(noise.outputs[0], line.inputs["Value"])
        line.inputs["From Min"].default_value, line.inputs["From Max"].default_value = 0.25, 0.75
        line.inputs["To Min"].default_value, line.inputs["To Max"].default_value = LINE[0] - LINE[1], LINE[0] + LINE[1]
        under.operation = "LESS_THAN"
        nt.links.new(sep.outputs["Z"], under.inputs[0])
        nt.links.new(line.outputs[0], under.inputs[1])
        mix.data_type = "RGBA"
        nt.links.new(under.outputs[0], mix.inputs[0])
        mix.inputs[6].default_value, mix.inputs[7].default_value = b.inputs["Base Color"].default_value, hexrgb(TAR[tone])
        for key in ("Base Color", "Emission Color"):
            nt.links.new(mix.outputs[2], b.inputs[key])


def finish_build(m, g):
    keep_dry(m, [i for i, f in enumerate(m.f) if max(m.w[f[0]], key=m.w[f[0]].get).startswith(HIGH)])
    DROPS(m)
    CRACKS(m, g)
    PAL.update({"tar": TAR, "jade": JADE})
    PAL.update({k + "~": v for k, v in list(PAL.items()) if k[-1] != "~"})
    out = _dry_finish(m, g)
    soak(out[2])
    return out
