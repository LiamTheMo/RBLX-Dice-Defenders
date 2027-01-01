"""Triangle / texture audit of the repo's GLB models (reads only the glTF headers, no Blender): python tools/audit_model_budget.py [dice|worlds|lobby]
Prints markdown tables used by docs/MODEL_BUDGET_AUDIT.md."""
import json, struct, sys, pathlib, collections
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import build_dice_assets as B

ROOT = pathlib.Path(__file__).resolve().parents[1] / "Assets" / "Models"


def glb_info(p):
    """(tris, verts, [(w,h)] texture sizes, file bytes) from the header + PNG headers only."""
    with open(p, "rb") as f:
        head = f.read(20)
        n = struct.unpack("<I", head[12:16])[0]
        j = json.loads(f.read(n))
        f.seek(20 + n + 8)  # start of BIN data
        base = f.tell()
        tris = verts = 0
        for m in j.get("meshes", []):
            for pr in m["primitives"]:
                verts += j["accessors"][pr["attributes"]["POSITION"]]["count"]
                tris += (j["accessors"][pr["indices"]]["count"] if "indices" in pr else j["accessors"][pr["attributes"]["POSITION"]]["count"]) // 3
        sizes = []
        for im in j.get("images", []):
            if "bufferView" in im:
                bv = j["bufferViews"][im["bufferView"]]
                f.seek(base + bv.get("byteOffset", 0)); h = f.read(24)
                if h[:8] == b"\x89PNG\r\n\x1a\n":
                    sizes.append(struct.unpack(">II", h[16:24]))
        return tris, verts, sizes, p.stat().st_size


def dice():
    rows = []
    for did, folder in sorted(B.die_folders().items()):
        md = B.model_dir(folder)
        for t, g in enumerate(B.tier_glbs(md), 1):
            tr, vt, sz, by = glb_info(g)
            rows.append((did, t, tr, vt, max([max(s) for s in sz], default=0), len(sz), by))
    return rows


def folder_glbs(sub):
    out = []
    for g in sorted((ROOT / sub).rglob("*.glb")):
        tr, vt, sz, by = glb_info(g)
        out.append((str(g.relative_to(ROOT)), tr, vt, max([max(s) for s in sz], default=0), by))
    return out


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "dice"
    if what == "dice":
        rows = dice()
        print("dice models", len(rows), "dice", len({r[0] for r in rows}))
        print("| tier | models | tris min | mean | max | tex px max | MB mean |"); print("|---|---|---|---|---|---|---|")
        for t in range(1, 8):
            r = [x for x in rows if x[1] == t]
            print(f"| {t} | {len(r)} | {min(x[2] for x in r)} | {sum(x[2] for x in r)//len(r)} | {max(x[2] for x in r)} | {max(x[4] for x in r)} | {sum(x[6] for x in r)/len(r)/1e6:.2f} |")
        print("total tris", sum(r[2] for r in rows), "total MB", round(sum(r[6] for r in rows) / 1e6))
        top = sorted(rows, key=lambda x: -x[2])[:15]
        print("top 15 by tris:", [(r[0], r[1], r[2], r[4]) for r in top])
        tex = collections.Counter(r[4] for r in rows); print("texture max-side histogram:", dict(tex))
        per = collections.defaultdict(list)
        for r in rows: per[r[0]].append(r[2])
        print("per die max tris (top 12):", sorted(((max(v), k) for k, v in per.items()), reverse=True)[:12])
    else:
        r = folder_glbs("Worlds" if what == "worlds" else "Lobby")
        print(what, "glbs", len(r), "tris total", sum(x[1] for x in r), "MB", round(sum(x[4] for x in r) / 1e6, 1))
        print("tex px max histogram:", dict(collections.Counter(x[3] for x in r)))
        for x in sorted(r, key=lambda x: -x[1])[:15]: print(x)
