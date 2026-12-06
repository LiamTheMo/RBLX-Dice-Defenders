"""Point Sprites.Dice (src/client/Controllers/Sprites.luau) at the newest Approved Dice_<ID>_top_square uploads in upload_manifest.json (the icons are the square files in reference/v1.00 Release/dice top icon).
Names come from Sprites.DieArt (id -> sprite name). Usage: python tools/sync_die_icons.py"""
import json, re
from pathlib import Path
R = Path(__file__).resolve().parent.parent
S = R / "src/client/Controllers/Sprites.luau"
man = json.loads((R / "Assets/Models/Dice/reference/v1.00 Release/new/_RD/upload_manifest.json").read_text())["assets"]
src = S.read_bytes().decode()
art = dict(re.findall(r"\t\t([CREL]\d\d|[MS]0\d) = \"(\w+)\",", src))
n = 0
for did, name in art.items():
    m = man.get(f"{did}_top_square")
    if not m or m["moderation"] != "Approved":
        print("skip", did, m and m["moderation"]); continue
    src, k = re.subn(rf'(\t\t{name} = "rbxassetid://)\d+(",)', rf"\g<1>{m['assetId']}\2", src)
    n += k
S.write_bytes(src.encode())
print("updated", n, "of", len(art))
