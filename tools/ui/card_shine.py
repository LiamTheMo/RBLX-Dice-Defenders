"""Draws Assets/UI/icons/status/CardShine.png: white light rays, a soft glow and halftone dots (alpha only), laid over a menu card's colour."""
import math
from PIL import Image

N, SS = 512, 2
W = N * SS
cx, cy = W * 0.5, W * 0.42
img = Image.new("RGBA", (W, W))
px = img.load()
STEP = 15 * SS
for y in range(W):
    for x in range(W):
        dx, dy = x - cx, y - cy
        r = math.hypot(dx, dy) / W
        a = 0.42 * max(0.0, 1 - r / 0.42) ** 1.7
        ray = 0.5 + 0.5 * math.cos(math.atan2(dy, dx) * 14)
        a += 0.13 * max(0.0, (ray - 0.55) / 0.45) * min(1.0, r / 0.12) * max(0.0, 1 - r / 0.75)
        row = y // STEP
        gx = (x + (row % 2) * STEP / 2) % STEP - STEP / 2
        gy = y % STEP - STEP / 2
        t = max(0.0, (y / W - 0.5) / 0.5)  # the dots grow towards the bottom edge
        if math.hypot(gx, gy) < STEP * 0.34 * t:
            a += 0.12
        px[x, y] = (255, 255, 255, int(255 * min(1.0, a)))
img.resize((N, N), Image.LANCZOS).save("Assets/UI/icons/status/CardShine.png")
