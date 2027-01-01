"""Rebuild src/shared/DiceAssets.luau from the on-disk dice registries (deterministic, stdlib only).

    python tools/build_dice_assets.py           # write src/shared/DiceAssets.luau
    python tools/build_dice_assets.py --check   # exit 1 if the file on disk differs from what the registries give (drift)
    python tools/build_dice_assets.py --stdout  # print instead of writing

63-die roster (docs/DICE_ROSTER_V3.md): the 43 pre-roster model folders are LEGACY (listed in LEGACY_FOLDERS, still keyed by their old id); a new die
takes one of them through REUSE (new id -> old id, same rarity), and every other die has its own '<ID>_<Name>' folder (tinted rarity base,
'_v3/<ID>_<Name>/model/uploads.json' is its only id source). Rows are emitted under the NEW id. Dice missing both are simply not listed.

Sources (Assets/Models/Dice):
  ids     dice_uploads_new.json < dice_ids_rd.json (later wins; keys '<ID>_<tier>') < '<dir>/uploads.json' beside the model folder in use
  colours part-name-suffix -> hex read from the glb materials of each tier (baseColorFactor, linear -> sRGB; textured parts skipped),
          from the die's model folder: '<rarity>/<ID>_<Name>/model_v2' if it holds 7 glbs, else '.../model'; new dice live in '_v2/<ID>_<Name>/model'
  extras  dice_assets_overrides.json: Edge, EdgeById, per-die row comments, and 'previous' (dice whose rows before the v2 rebuild stay in Previous;
          their old ids come from the id files above, their old colours from '<dir>/model')
"""
import json
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
D = ROOT / "Assets" / "Models" / "Dice"
OUT = ROOT / "src" / "shared" / "DiceAssets.luau"
RARITY_DIRS = ["Common", "Rare", "Epic", "Legendary", "Mythic", "Secret", "_v2", "_v3"]
# The 43 folders of the pre-roster dice (their ids now name DIFFERENT dice, so they are keyed apart from the roster's own folders).
LEGACY_FOLDERS = frozenset("C01_Pebble C02_Needle C03_Hammer C04_Twinshot C05_Longshot C06_Chill C07_Spark C08_Anvil C09_Wager C10_Shackle C11_Blast "
    "R01_Frost R02_Arc R03_Volley R04_Venom R05_Beacon R06_Hex R07_Tithe E01_Emberstorm E02_Mirror E03_Gravity E11_Reaper E12_Tether E13_Mint E14_Surge "
    "L01_Chrono L02_Forge L03_Meridian L04_Pillar L05_Mosaic L06_Pantheon L07_Sunder L08_Overgrowth L09_Nexus L10_Prism L11_Vault "
    "M01_Astral M02_Eclipse M03_Gavel M04_Harlequin M05_Marauder S01_Wyvern S02_Doomsday".split())
# new id -> old id whose uploaded model (and colours) the die reuses; same rarity only (docs/DICE_ROSTER_V3.md section 4, 35 dice).
REUSE = {"C01": "C01", "C02": "C02", "C03": "C03", "C04": "C04", "C05": "C05", "C06": "C06", "C07": "C07", "C13": "C10", "C14": "C08", "C15": "C09",
    "C17": "C11", "E01": "E02", "E04": "E01", "E07": "E03", "E11": "E11", "E12": "E14", "L01": "L11", "L02": "L05", "L03": "L10", "L04": "L03",
    "L05": "L07", "L06": "L09", "L07": "L01", "L08": "L02", "M03": "M05", "M04": "M01", "R01": "R06", "R02": "R07", "R04": "R03",
    "R05": "R01", "R06": "R04", "R07": "R05", "S01": "S01", "S02": "S02"}
# Dice that share an uploaded tier set and only differ in part colours; the engraved top comes from DiceBodyTextures. id -> (source id, colours).
TINT = {
    "L09": ("M02", {"Body": "#3A2214", "Trim": "#C8922C", "Pips": "#FFE08A", "Gem": "#FFB02E", "GemFrame": "#8A5A14"}),
    "L10": ("M02", {"Body": "#5E1238", "Trim": "#FF7AB6", "Pips": "#FFE3F1", "Gem": "#FF9CCB", "GemFrame": "#B8326E"}),
    "L11": ("M02", {"Body": "#0F1C36", "Trim": "#35C4F2", "Pips": "#BDF2FF", "Gem": "#7FE8FF", "GemFrame": "#2A5C86"}),
    "L12": ("M02", {"Body": "#3B2016", "Trim": "#C8703A", "Pips": "#C9FFE6", "Gem": "#4FE0B0", "GemFrame": "#7A3E20"}),
    "L13": ("M02", {"Body": "#0B3F48", "Trim": "#FF7F6E", "Pips": "#CFFBF6", "Gem": "#FF8E7C", "GemFrame": "#167A80"}),
    "M05": ("M02", {"Body": "#E0359A", "Trim": "#14060F", "Pips": "#FFF1B8", "Gem": "#FFC83C", "GemFrame": "#14060F"}),
    "M06": ("M02", {"Body": "#4FD16A", "Trim": "#14662F", "Pips": "#FFF6C9", "Gem": "#FFD45A", "GemFrame": "#B8862A"}),
    "M07": ("M02", {"Body": "#0F1E19", "Trim": "#66747A", "Pips": "#6FFFC0", "Gem": "#2FD79C", "GemFrame": "#3B484C"}),
    "M08": ("M02", {"Body": "#150B33", "Trim": "#5A3FC0", "Pips": "#DCC8FF", "Gem": "#A05CFF", "GemFrame": "#33207A"}),
    "M09": ("M02", {"Body": "#26324A", "Trim": "#D9A63A", "Pips": "#FFF2B0", "Gem": "#FFB838", "GemFrame": "#8A6620"}),
    "S05": ("S02", {"Body": "#EFEAF7", "Trim": "#B9BED0", "Pips": "#A45CFF", "Gem": "#B98CFF", "GemFrame": "#E8C878", "Accent": "#D9C2FF"}),
    "S06": ("S02", {"Body": "#17100F", "Trim": "#8E1A12", "Pips": "#FF8A1E", "Gem": "#FF6A1F", "GemFrame": "#5A130C", "Accent": "#FFC24A"}),
    "S07": ("S02", {"Body": "#3A4672", "Trim": "#1B1A2E", "Pips": "#FFF4E4", "Gem": "#FF4FA3", "GemFrame": "#9A2A66", "Accent": "#FF7AC8"}),
    # Legends of Uruk (docs/EVENT_URUK.md)
    "C21": ("C16", {"Body": "#C98B5E", "Trim": "#6B3A22", "Pips": "#0A0A0A", "Accent": "#F3D2AC"}),
    "C22": ("C16", {"Body": "#8FA65A", "Trim": "#4C5A22", "Pips": "#0A0A0A", "Accent": "#6FE3DC"}),
    "R17": ("R16", {"Body": "#E0A33C", "Trim": "#7A2E12", "Pips": "#2A0E08"}),
    "R18": ("R16", {"Body": "#A8542F", "Trim": "#2E1A14", "Pips": "#DDF08A"}),
    "E13": ("E08", {"Body": "#3F7A4A", "Trim": "#5A3A20", "Pips": "#E8F2B0"}),
    "E14": ("E08", {"Body": "#5D7FB8", "Trim": "#1E2C52", "Pips": "#9CF4FF"}),
    "L14": ("M02", {"Body": "#33421F", "Trim": "#6E4A2A", "Pips": "#D6F26A", "Gem": "#B4DE28", "GemFrame": "#3B2716"}),
    "L15": ("M02", {"Body": "#D9C49A", "Trim": "#1E8F88", "Pips": "#0F5A58", "Gem": "#20CEB1", "GemFrame": "#8C7756"}),
    "M10": ("M02", {"Body": "#8E3E1C", "Trim": "#2B1410", "Pips": "#FFD27A", "Gem": "#48DDF4", "GemFrame": "#D98A2C"}),
    "M11": ("M02", {"Body": "#F2A02E", "Trim": "#8A3E0C", "Pips": "#FFFBD6", "Gem": "#FFE25A", "GemFrame": "#B8621A"}),
    "S08": ("S02", {"Body": "#8E1020", "Trim": "#F2AE24", "Pips": "#FFE9A8", "Gem": "#FF3048", "GemFrame": "#C98A1E", "Accent": "#FFD98A"}),
    "S09": ("S02", {"Body": "#F27C8D", "Trim": "#0F8A84", "Pips": "#FFF6E4", "Gem": "#FFD24A", "GemFrame": "#B24560", "Accent": "#7DF0E2"}),
    "S10": ("S02", {"Body": "#A9714B", "Trim": "#2F5A34", "Pips": "#F6EFC8", "Gem": "#7ED36A", "GemFrame": "#5E3A22", "Accent": "#E8D8B0"}),
    "S11": ("S02", {"Body": "#3A464C", "Trim": "#9FB3B8", "Pips": "#D8FBFF", "Gem": "#6FE8F2", "GemFrame": "#20282C", "Accent": "#EAF2F3"}),
    "S12": ("S02", {"Body": "#0E5C68", "Trim": "#F2B024", "Pips": "#F2FFFC", "Gem": "#9A4CF0", "GemFrame": "#C98A1E", "Accent": "#7FF0E6"}),  # Exclusive: Odyssey Pass
}
HEADER = ("-- Generated by tools/build_dice_assets.py. Uploaded Model asset ids per die tier; Colors holds the glb material colours\n"
          "-- Roblox drops on import (per die and tier, part-name suffix -> hex; textured parts are not listed).\n"
          "-- stylua: ignore\n")


def glb_json(path):
    b = path.read_bytes()
    assert b[:4] == b"glTF", path
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n])


def srgb(c):
    c = max(0.0, min(1.0, c))
    return round((c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055) * 255)


def glb_colours(path):
    out = {}
    for m in glb_json(path)["materials"]:
        p = m["pbrMetallicRoughness"]
        if "baseColorTexture" in p:
            continue
        r, g, b = p.get("baseColorFactor", [1, 1, 1, 1])[:3]
        out[m["name"].split("_", 1)[1]] = "#%02X%02X%02X" % (srgb(r), srgb(g), srgb(b))
    return out


def die_folders(legacy=False):
    """{ID: folder} for every '<ID>_<Name>' folder under the rarity dirs, _v2 and _v3; legacy=True: only the 43 old-roster folders (old ids), else only the roster's own."""
    found = {}
    for r in RARITY_DIRS:
        for f in sorted((D / r).glob("*_*")):
            if (f.name in LEGACY_FOLDERS) != legacy:
                continue
            if f.is_dir() and re.fullmatch(r"[CRELMS]\d\d", f.name.split("_")[0]) and any(len(list(m.glob("*_0[1-7].glb"))) == 7 for m in (f / "model", f / "model_v2")):
                found[f.name.split("_")[0]] = f  # later dirs win (_v2 last); folders without 7 glbs (work in progress) are skipped
    return found


def model_dir(folder, old=False):
    if not old:
        v2 = folder / "model_v2"
        if len(list(v2.glob("*_0[1-7].glb"))) == 7:
            return v2
    return folder / "model"


def tier_glbs(mdir):
    g = sorted(mdir.glob("*_0[1-7].glb"))
    assert len(g) == 7, (mdir, len(g))
    return g


def load_ids():
    ids = {}
    for f in ("dice_uploads_new.json", "dice_ids_rd.json"):
        ids.update(json.loads((D / f).read_text()))
    return ids


def rows(ids, folder_for, old_dice=(), own_ids_only=False):
    """-> (models {ID: [7 ids]}, colours {ID: [7 dicts]}, previous models/colours for old_dice)."""
    models, colours, prev_m, prev_c = {}, {}, {}, {}
    for did, folder in sorted(folder_for.items()):
        reg = {} if own_ids_only else dict(ids)  # own_ids_only: the id files hold OLD dice under the same ids
        md = model_dir(folder)
        up = md / "uploads.json"
        if up.exists():
            reg.update({k: v["assetId"] for k, v in json.loads(up.read_text()).items() if v.get("moderation") == "Approved"})
        got = [reg.get(f"{did}_{t}") for t in range(1, 8)]
        if None in got:
            continue  # incomplete die: not shipped
        models[did] = [int(x) for x in got]
        colours[did] = [glb_colours(g) for g in tier_glbs(md)]
        if did in old_dice:
            old_up = folder / "model" / "uploads.json"  # a superseded build with its own uploads.json (v2 Commons) is the Previous row; else the id files hold it
            old = {k: v["assetId"] for k, v in json.loads(old_up.read_text()).items() if v.get("moderation") == "Approved"} if old_up.exists() and md != folder / "model" else ids
            prev_m[did] = [int(old[f"{did}_{t}"]) for t in range(1, 8)]
            legacy = next((D / r / folder.name for r in RARITY_DIRS[:-1] if (D / r / folder.name / "model").is_dir()), folder)  # a v2-only build (one model folder): the pre-v2 glbs live in the rarity folder
            prev_c[did] = [glb_colours(g) for g in tier_glbs((legacy if md == folder / "model" else folder) / "model")]
    return models, colours, prev_m, prev_c


def luau_row(c):
    return "{ " + ", ".join(f'{k} = "{v}"' for k, v in sorted(c.items())) + " }"


def render(models, colours, ov, prev_m, prev_c, cm):
    L = [HEADER + "return {"]
    L.append("\tEdge = { " + ", ".join(f"{k} = {v}" for k, v in ov["edge"].items()) + " },")
    L.append("\tEdgeById = {" + ", ".join(f"{k} = {v}" for k, v in ov.get("edge_by_id", {}).items()) + "},")
    L.append("\tModels = {")
    for d in sorted(models):
        L.append(f"\t\t{d} = {{ " + ", ".join(map(str, models[d])) + " }," + (f" -- {cm[d]}" if d in cm else ""))
    L.append("\t},\n\tColors = {")
    for d in sorted(colours):
        L.append(f"\t\t{d} = {{ " + ", ".join(luau_row(c) for c in colours[d]) + " }," )
    L.append("\t},")
    if prev_m:
        L.append(f"\tPrevious = {{ -- {ov['previous']['comment']}\n\t\tModels = {{")
        for d in sorted(prev_m):
            L.append(f"\t\t{d} = {{ " + ", ".join(map(str, prev_m[d])) + " },")
        L.append("\t\t},\n\t\tColors = {")
        for d in sorted(prev_c):
            L.append(f"\t\t{d} = {{ " + ", ".join(luau_row(c) for c in prev_c[d]) + " },")
        L.append("\t\t},\n\t},")
    L.append("}")
    return "\n".join(L) + "\n"


TEMP_COMMENT = "TEMPORARY tinted rarity-base model (docs/DICE_ROSTER_V3.md section 4), replaced by the real art pass"


def build():
    ov = json.loads((D / "dice_assets_overrides.json").read_text())
    ids = load_ids()
    old_prev = set(ov.get("previous", {}).get("dice", []))
    lm, lc, lpm, lpc = rows(ids, die_folders(legacy=True), old_prev)  # the 43 old rows, by old id
    nm, nc, _, _ = rows(ids, die_folders(), (), own_ids_only=True)  # the roster's own temporary builds, by new id
    models, colours, pm, pc, cm = {}, {}, {}, {}, {}
    old_cm = ov.get("row_comment", {})  # keyed by OLD id (the comments of the pre-roster builds)
    for new, old in sorted(REUSE.items()):
        if old not in lm:
            continue  # the old die has no complete upload: not shipped
        models[new], colours[new] = lm[old], lc[old]
        if old in lpm:
            pm[new], pc[new] = lpm[old], lpc[old]
        if old in old_cm:
            cm[new] = old_cm[old]
    for new in nm:
        assert new not in models, f"{new} has its own folder and a REUSE entry"
        models[new], colours[new] = nm[new], nc[new]
        cm[new] = ov.get("row_comment_v3", {}).get(new, TEMP_COMMENT)
    for new, (src, tint) in TINT.items():
        models[new], colours[new], cm[new] = models[src], [tint] * 7, f"{src}'s tier models in its own colours"
    return render(models, colours, ov, pm, pc, cm)


if __name__ == "__main__":
    text = build()
    if "--stdout" in sys.argv:
        sys.stdout.write(text)
    elif "--check" in sys.argv:
        if OUT.read_bytes() != text.encode():
            sys.exit(f"DRIFT: {OUT} differs from the registries; run python tools/build_dice_assets.py")
        print("DiceAssets.luau matches the registries")
    else:
        OUT.write_bytes(text.encode())
        print("wrote", OUT, len(text), "bytes")
