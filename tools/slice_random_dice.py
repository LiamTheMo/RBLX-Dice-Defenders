"""Cut the 6 random-die icons out of Assets/UI/new/real items/random-dice-icons.png (already transparent, 3 x 2,
Common..Secret) into Assets/UI/new/real items/random-dice-icons/RandomDie_<Rarity>.png: each cell trimmed, then fitted
and centred on the same SIZE x SIZE transparent square. Needs Pillow."""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "Assets" / "UI" / "new" / "real items"
OUT = SRC / "random-dice-icons"
RARITIES = ["Common", "Rare", "Epic", "Legendary", "Mythic", "Secret"]
SIZE = 512
ROW_SPLIT = 460  # the empty band between the two rows of the sheet (alpha is 0 for y 451..~470)

sheet = Image.open(SRC / "random-dice-icons.png").convert("RGBA")
W, H = sheet.size
OUT.mkdir(exist_ok=True)
for i, name in enumerate(RARITIES):
    r, c = divmod(i, 3)
    cell = sheet.crop((c * W // 3, 0 if r == 0 else ROW_SPLIT, (c + 1) * W // 3, ROW_SPLIT if r == 0 else H))
    cell = cell.crop(cell.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox())
    cell.thumbnail((SIZE, SIZE), Image.LANCZOS)
    sq = Image.new("RGBA", (SIZE, SIZE))
    sq.paste(cell, ((SIZE - cell.width) // 2, (SIZE - cell.height) // 2))
    sq.save(OUT / f"RandomDie_{name}.png")
    print(name, cell.size)
