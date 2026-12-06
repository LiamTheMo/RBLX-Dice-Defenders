"""Generate src/shared/DiceAssets.luau: the uploaded Model asset id of every die tier, plus the material colours Roblox drops
from the Common/Rare glb files (colour-only materials import grey; atlas-textured dice carry their colour in the texture).
Inputs: Assets/Models/Dice/dice_uploads_new.json (Common/Rare/Secret, tools/upload_dice.py) and the roblox-assets.json of
Epic, Legendary and Mythic, plus Assets/Models/Dice/reference/v1.00 Release/new/_ND/moderation/uploads_nd.json (the 17 ND
dice, textured so they carry no Colors). Usage: python tools/build_dice_assets.py"""

import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DICE = ROOT / "Assets/Models/Dice"
OUT = ROOT / "src/shared/DiceAssets.luau"

COMMON = {"C01": "Pebble", "C02": "Needle", "C03": "Hammer", "C04": "Twinshot", "C05": "Longshot", "C06": "Chill", "C07": "Spark"}
RARE = {"R01": "Frost", "R02": "Arc", "R03": "Volley", "R04": "Venom", "R05": "Beacon"}
# type id -> (roblox-assets.json, model name prefix); names are "<prefix>_0<tier>"
UPLOADED = {
    "E01": ("Epic/Variants/roblox-assets.json", "Emberstorm"),
    "E02": ("Epic/Variants/roblox-assets.json", "Mirror"),
    "E03": ("Epic/Variants/roblox-assets.json", "Gravity"),
    "L01": ("Legendary/Variants/roblox-assets.json", "Chrono"),
    "L02": ("Legendary/Variants/roblox-assets.json", "Forge"),
    "M01": ("Mythic/Variants/roblox-assets.json", "Astral"),
}
ND_UPLOADS = DICE / "reference/v1.00 Release/new/_ND/moderation/uploads_nd.json"
# v2 re-upload (owner emblem top faces): tools/upload_nd_dice_v2.py records Approved ids here; they override the v1 ids of the same die.
# The v1 ids stay documented in uploads_nd.json (ND dice) and dice_uploads_new.json (S01).
ND_UPLOADS_V2 = DICE / "reference/v1.00 Release/new/_ND/moderation/uploads_nd_v2.json"
# ND dice, id -> asset name (keys of uploads_nd.json are "<id>_<tier>"); C09's asset name is Dicecoin, its Display name stays Wager
ND = {
    "C08": "Anvil", "C09": "Dicecoin", "C10": "Shackle", "C11": "Blast", "R06": "Hex", "R07": "Tithe",
    "E11": "Reaper", "E12": "Tether", "E13": "Mint", "E14": "Surge",
    "L07": "Sunder", "L08": "Overgrowth", "L09": "Nexus", "L10": "Prism", "L11": "Vault", "M02": "Eclipse", "S02": "Doomsday",
    "L03": "Meridian", "L04": "Pillar", "L05": "Mosaic", "L06": "Pantheon", "M03": "Gavel", "M04": "Harlequin", "M05": "Marauder",
}  # fmt: skip
EDGE = {"C": 4, "R": 4, "E": 4, "L": 4, "M": 4, "S": 4}  # authored die edge in studs: every rebuilt glb has a 4.0 cube body (scale 1)


def to_srgb(linear: float) -> int:
    c = 12.92 * linear if linear <= 0.0031308 else 1.055 * linear ** (1 / 2.4) - 0.055
    return max(0, min(255, round(c * 255)))


def glb_colours(path: Path) -> list[str]:
    """Hex colour of every material slot of every mesh, in primitive order (textured slots are '')."""
    data = path.read_bytes()
    size, _ = struct.unpack_from("<II", data, 12)
    j = json.loads(data[20 : 20 + size])
    out = []
    for mesh in j["meshes"]:
        for prim in mesh["primitives"]:
            pbr = j["materials"][prim["material"]].get("pbrMetallicRoughness", {})
            if "baseColorTexture" in pbr or "baseColorFactor" not in pbr:
                out.append("")
            else:
                r, g, b = pbr["baseColorFactor"][:3]
                out.append("#%02X%02X%02X" % (to_srgb(r), to_srgb(g), to_srgb(b)))
    return out


def glb_part_colours(path: Path) -> dict[str, str]:
    """Hex colour of every colour-only material of a rebuilt glb, keyed by its mesh node suffix ('Snake', 'Trim', ...)."""
    data = path.read_bytes()
    size, _ = struct.unpack_from("<II", data, 12)
    j = json.loads(data[20 : 20 + size])
    out = {}
    for node in j["nodes"]:
        if "mesh" not in node:
            continue
        for prim in j["meshes"][node["mesh"]]["primitives"]:
            pbr = j["materials"][prim["material"]].get("pbrMetallicRoughness", {})
            if "baseColorFactor" in pbr and "baseColorTexture" not in pbr:
                r, g, b = pbr["baseColorFactor"][:3]
                out[node["name"].rsplit("_", 1)[-1]] = "#%02X%02X%02X" % (to_srgb(r), to_srgb(g), to_srgb(b))
    return out


def main():
    new = json.loads((DICE / "dice_uploads_new.json").read_text())
    ids: dict[str, list[int]] = {}
    colours: dict[str, list[str]] = {}
    for tid, name in COMMON.items():
        ids[tid] = [int(new[f"{tid}_{t}"]) for t in range(1, 8)]
        per = [glb_colours(DICE / f"Common/Variants/{tid}_{name}/exports/{tid}_{name}_T{t}.glb") for t in range(1, 8)]
        colours[tid] = per
    for tid, name in RARE.items():
        ids[tid] = [int(new[f"{tid}_{t}"]) for t in range(1, 8)]
        colours[tid] = [glb_colours(DICE / f"Rare/Variants/{name}/exports/{name}_0{t}.glb") for t in range(1, 8)]
    ids["S01"] = [int(new[f"S01_{t}"]) for t in range(1, 8)]
    for tid, (file, prefix) in UPLOADED.items():
        models = {m["name"]: m["assetId"] for m in json.loads((DICE / file).read_text())["models"]}
        ids[tid] = [int(models[f"{prefix}_0{t}"]) for t in range(1, 8)]
    nd = json.loads(ND_UPLOADS.read_text())["assets"] if ND_UPLOADS.exists() else {}  # file is gone: dice_ids_rd.json carries every ND id
    for tid in ND:
        ids[tid] = [int(nd.get(f"{tid}_{t}", 0)) for t in range(1, 8)]  # 0: RD-only dice (L03-M05), filled by dice_ids_rd.json below
    if ND_UPLOADS_V2.exists():
        v2 = json.loads(ND_UPLOADS_V2.read_text())["assets"]
        for tid in sorted({k.split("_")[0] for k in v2}):
            if all(f"{tid}_{t}" in v2 for t in range(1, 8)):  # a die switches only when all 7 tiers are Approved
                ids[tid] = [int(v2[f"{tid}_{t}"]) for t in range(1, 8)]
    rd = DICE / "dice_ids_rd.json"  # pipeline/sync_ids.py: ids of the 2026-11-28 rebuild, override everything above
    if rd.exists():
        new_ids = json.loads(rd.read_text())
        for tid in ids:
            if all(f"{tid}_{t}" in new_ids for t in range(1, 8)):
                ids[tid] = [int(new_ids[f"{tid}_{t}"]) for t in range(1, 8)]

    # Rebuilt glbs (upload_manifest.json lists each file, relative to DICE): Roblox imports every colour-only part grey, so
    # Colors maps part-name suffix -> hex for every die, creature parts included.
    man = json.loads((DICE / "reference/v1.00 Release/new/_RD/upload_manifest.json").read_text())["assets"]
    for tid in ids:
        files = [man.get(f"{tid}_{t}", {}).get("file") for t in range(1, 8)]
        if all(files):
            colours[tid] = [glb_part_colours(DICE / f.replace("\\", "/")) for f in files]

    rows = ["-- Generated by tools/build_dice_assets.py. Uploaded Model asset ids per die tier; Colors holds the glb material colours",
            "-- Roblox drops on import (per die and tier, part-name suffix -> hex; textured parts are not listed).", "-- stylua: ignore", "return {"]
    rows.append("\tEdge = { " + ", ".join(f"{k} = {v}" for k, v in EDGE.items()) + " },")
    rows.append("\tEdgeById = {},")  # no per-id overrides: all 36 dice use the letter edge
    rows.append("\tModels = {")
    for tid in sorted(ids):
        rows.append(f"\t\t{tid} = {{ " + ", ".join(str(i) for i in ids[tid]) + " },")
    rows.append("\t},")
    rows.append("\tColors = {")
    for tid in sorted(colours):
        tiers = ", ".join("{ " + ", ".join(f'{k} = "{v}"' for k, v in t.items()) + " }" for t in colours[tid])
        rows.append(f"\t\t{tid} = {{ {tiers} }},")
    rows.append("\t},")
    rows.append("}")
    OUT.write_text("\n".join(rows) + "\n", encoding="utf-8")
    print("wrote", OUT, len(ids), "dice")


if __name__ == "__main__":
    main()
