"""Scan every PNG under Assets/UI/vfx for sprites that render as a solid card (a white flash when sized up).
FAIL: fraction of alpha > 0.9 above OPAQUE_MAX, or more than EDGE_COVER of the border above alpha 0.5. WARN (exit 0): any border alpha > 0.04
(shape touches the frame: a hard clipped edge, fine for streaks / fans). Exit 1 on FAIL."""
import sys, pathlib
from PIL import Image
EDGE_MAX, OPAQUE_MAX, EDGE_COVER = 0.04, 0.60, 0.5
root = pathlib.Path(__file__).resolve().parent.parent / "Assets" / "UI" / "vfx"
bad = 0
for p in sorted(root.rglob("*.png")):
    im = Image.open(p).convert("RGBA")
    w, h = im.size
    a = im.getchannel("A")
    px = a.load()
    edge = [px[x, 0] for x in range(w)] + [px[x, h - 1] for x in range(w)] + [px[0, y] for y in range(h)] + [px[w - 1, y] for y in range(h)]
    edge_a = max(edge) / 255
    hist = a.histogram()
    opaque = sum(hist[230:]) / (w * h)
    lum = im.convert("L")
    lp = list(lum.get_flattened_data()) if hasattr(lum, 'get_flattened_data') else list(lum.getdata()); ap = list(a.get_flattened_data()) if hasattr(a, 'get_flattened_data') else list(a.getdata())
    tot = sum(ap) or 1
    mean_lum = sum(l * x for l, x in zip(lp, ap)) / tot / 255
    cover = sum(1 for e in edge if e > 127) / len(edge)
    rel = p.relative_to(root.parent.parent.parent)
    if opaque > OPAQUE_MAX or cover > EDGE_COVER:
        bad += 1
        print(f"FAIL {rel} {w}x{h} lum={mean_lum:.2f} opaque={opaque:.2f} edgeCover={cover:.2f}")
    elif edge_a > EDGE_MAX:
        print(f"warn {rel} borderAlpha={edge_a:.2f} edgeCover={cover:.2f}")
print(f"scanned; flagged {bad}")
sys.exit(1 if bad else 0)
