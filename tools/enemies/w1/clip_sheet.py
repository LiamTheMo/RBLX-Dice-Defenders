"""Join the PNGs clip_author.render_frames wrote into one labelled contact sheet (system Python, needs PIL).
usage: python clip_sheet.py out.png cols label1 label2 ... -- dir   (tiles dir/0.png, dir/1.png ... in label order)"""
import sys
from PIL import Image, ImageDraw

out, cols = sys.argv[1], int(sys.argv[2])
i = sys.argv.index("--")
labels, d = sys.argv[3:i], sys.argv[i + 1]
tiles = [Image.open(f"{d}/{k}.png").convert("RGB") for k in range(len(labels))]
w, h = tiles[0].size
rows = -(-len(tiles) // cols)
sheet = Image.new("RGB", (w * cols, h * rows))
for k, (im, lab) in enumerate(zip(tiles, labels)):
    ImageDraw.Draw(im).text((6, 4), lab, fill=(255, 255, 0))
    sheet.paste(im, ((k % cols) * w, (k // cols) * h))
sheet.save(out)
