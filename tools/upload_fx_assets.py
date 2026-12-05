"""Open Cloud upload of used, PASS-signed shared VFX assets (group 33284082). Key from env, never printed.
Resumable via upload_results.json in the scratchpad. Steps: upload -> operation poll -> moderation read-back."""
import datetime, hashlib, json, os, re, sys, time, urllib.error, urllib.request, uuid
from pathlib import Path

REPO = Path(r"C:\Users\asus\Projects\Roblox\RBLX-Dice-Defenders")
D = REPO / "Assets" / "Models" / "Dice"
W = D / "_work_vfx"
S = Path(r"C:\Users\asus\AppData\Local\Temp\claude\s\636609180193\scratchpad")
RES = REPO / "Assets" / "Models" / "Dice" / "pipeline" / "vfx" / "upload_results.json"
GROUP, BASE = "33284082", "https://apis.roblox.com/assets/v1"
KEY = os.environ.get("ROBLOX_API_KEY", "")
TODAY = "2026-12-04"
TEX = ["FxTex_BadgePlate", "FxTex_Crack", "FxTex_Dust", "FxTex_Ember", "FxTex_Flare", "FxTex_HardGlow", "FxTex_RingThick",
       "FxTex_RingThin", "FxTex_Smoke1", "FxTex_Smoke2", "FxTex_SoftGlow", "FxTex_Star4", "FxTex_Star8", "FxTex_Streak"]
MESH = ["FxShared_ChainLink", "FxShared_Coin", "FxShared_Disc", "FxShared_Orb", "FxShared_RingThick", "FxShared_RingThin",
        "FxShared_RockChipA", "FxShared_RockChipB", "FxShared_Shard", "FxShared_Spike", "FxShared_Star8"]
LOG_ROWS = [l.split("|") for l in (W / "moderation/log.md").read_text(encoding="utf-8").splitlines() if "|" in l]


def log_ok(key, h):
    for p in LOG_ROWS:
        p = [x.strip() for x in p]
        if len(p) >= 5 and p[0] in (key, key + ".fbx") and "PASS" in p[4] and h.startswith(p[1].rstrip(".")):
            return True
    return False


def call(req, tries=6):
    for i in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return json.loads(r.read())
        except urllib.error.HTTPError as e:
            if e.code != 429 or i == tries - 1:
                raise RuntimeError(f"HTTP {e.code}")
            time.sleep(10 * (i + 1))


def get(url):
    return call(urllib.request.Request(url, headers={"x-api-key": KEY}))


def upload(meta, path, ctype):
    b = uuid.uuid4().hex
    body = b"".join([f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'.encode(),
                     f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{path.name}"\r\nContent-Type: {ctype}\r\n\r\n'.encode(),
                     path.read_bytes(), f"\r\n--{b}--\r\n".encode()])
    op = call(urllib.request.Request(f"{BASE}/assets", data=body, method="POST",
                                     headers={"x-api-key": KEY, "Content-Type": f"multipart/form-data; boundary={b}"}), tries=1)
    opid = op["path"].split("/")[-1]
    for _ in range(90):
        time.sleep(2)
        d = get(f"{BASE}/operations/{opid}")
        if d.get("done"):
            if "response" not in d:
                raise RuntimeError(f"operation failed: {str(d.get('error', {}).get('message', ''))[:160]}")
            return opid, d["response"]
    raise TimeoutError(meta["displayName"])


def norm(st):
    if st in ("MODERATION_STATE_APPROVED", "Approved"):
        return "Approved"
    if st in ("MODERATION_STATE_REJECTED", "Rejected"):
        return "Rejected"
    if "REVIEW" in st.upper():
        return "Reviewing"
    return st


def merge_results(path, res):
    # per-key merge: entries from other runs and fields absent from this record survive
    cur = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    for k, v in res.items():
        cur[k] = {**cur.get(k, {}), **v}
    path.write_text(json.dumps(cur, indent=1), encoding="utf-8")


def save(res):
    merge_results(RES, res)


def merge_mesh_records(path, res, done):
    # touch only this run's uploaded meshes; other rows and fields are kept
    keys = [k for k in res if k in done and res[k].get("kind") == "mesh"]
    if not keys:
        return  # a run that uploaded no kit mesh never writes the shared file
    cur = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {"schema": 1, "assets": []}
    assets = cur.setdefault("assets", [])
    idx = {a.get("key"): a for a in assets}
    for k in keys:
        if k not in idx:
            idx[k] = {"key": k}
            assets.append(idx[k])
        v = res[k]
        new = dict(file="fbx/" + v["file"], sha256=v["sha256"], assetId=v["assetId"], meshId=v["meshId"],
                   revision=1, moderation=v["moderation"])
        idx[k].update({f: x for f, x in new.items() if x is not None})  # never null an existing id
    atomic_write(path, json.dumps(cur, indent=2) + "\n")


def atomic_write(path, text):
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_text(text, encoding="utf-8")
    os.replace(tmp, path)


def selftest():
    import tempfile
    with tempfile.TemporaryDirectory() as td:
        t = Path(td)
        r = t / "results.json"
        r.write_text(json.dumps({"OldTex": {"kind": "tex", "assetId": "1", "moderation": "Approved"}}), encoding="utf-8")
        merge_results(r, {"FxShared_Coin": {"kind": "mesh", "file": "FxShared_Coin.fbx", "sha256": "aa", "assetId": "2", "meshId": "3", "moderation": "Reviewing"}})
        cur = json.loads(r.read_text(encoding="utf-8"))
        assert cur["OldTex"] == {"kind": "tex", "assetId": "1", "moderation": "Approved"}, cur
        assert cur["FxShared_Coin"]["assetId"] == "2", cur
        m = t / "assets.json"
        m.write_text(json.dumps({"schema": 1, "assets": [
            {"key": "FxShared_Orb", "assetId": "9", "meshId": "8", "sha256": "cc", "moderationState": "Approved"},
            {"key": "FxShared_Disc", "assetId": "7", "meshId": "6", "sha256": "dd", "moderationState": "Approved", "extra": "keep"}]}),
            encoding="utf-8")
        res = {"FxShared_Disc": {"kind": "mesh", "file": "FxShared_Disc.fbx", "sha256": "ee", "assetId": "10", "meshId": "11", "moderation": "Reviewing"},
               "FxShared_Coin": {"kind": "mesh", "file": "FxShared_Coin.fbx", "sha256": "aa", "assetId": "2", "meshId": "3", "moderation": "Reviewing"}}
        merge_mesh_records(m, res, {"FxShared_Disc", "FxShared_Coin"})
        cur = json.loads(m.read_text(encoding="utf-8"))
        rows = {a["key"]: a for a in cur["assets"]}
        assert cur["schema"] == 1
        assert rows["FxShared_Orb"]["assetId"] == "9" and rows["FxShared_Orb"]["moderationState"] == "Approved", rows
        assert rows["FxShared_Disc"]["assetId"] == "10" and rows["FxShared_Disc"]["moderationState"] == "Approved", rows
        assert rows["FxShared_Disc"]["extra"] == "keep" and rows["FxShared_Coin"]["assetId"] == "2", rows
        assert len(cur["assets"]) == 3, cur
        before = m.read_bytes()
        merge_mesh_records(m, {"DieMesh": {"kind": "mesh", "file": "d.fbx", "sha256": "x", "assetId": "1", "meshId": "2", "moderation": "Reviewing"}}, set())
        merge_mesh_records(m, {"DieTex": {"kind": "tex"}}, {"DieTex"})
        assert m.read_bytes() == before, "die-only run touched kit file"
        merge_mesh_records(m, {"FxShared_Disc": {"kind": "mesh", "file": "FxShared_Disc.fbx", "sha256": "ff", "assetId": "12", "meshId": None, "moderation": "Reviewing"}}, {"FxShared_Disc"})
        rows = {a["key"]: a for a in json.loads(m.read_text(encoding="utf-8"))["assets"]}
        assert rows["FxShared_Disc"]["meshId"] == "11" and rows["FxShared_Disc"]["assetId"] == "12", rows
        assert rows["FxShared_Orb"]["meshId"] == "8" and rows["FxShared_Coin"]["meshId"] == "3", rows
        assert not list(t.glob("*.tmp")), "temp file left"
    print("selftest ok")


def main():
    assert KEY, "ROBLOX_API_KEY not set"
    assert os.environ.get("ROBLOX_CREATOR_GROUP_ID", GROUP) == GROUP
    done = set()
    res = json.loads(RES.read_text(encoding="utf-8")) if RES.exists() else {}
    items = [("tex", k, D / "pipeline/vfx/textures/out" / f"{k}.png", "Image", "image/png", "Dice Defenders VFX particle texture") for k in TEX]
    items += [("mesh", k, D / "pipeline/vfx/meshes/fbx" / f"{k}.fbx", "Model", "model/fbx", "Dice Defenders VFX mesh") for k in MESH]
    for kind, key, f, atype, ctype, desc in items:
        if res.get(key, {}).get("assetId"):
            continue
        h = hashlib.sha256(f.read_bytes()).hexdigest()
        if not log_ok(key, h):
            res[key] = {"kind": kind, "error": "sha256 does not match a PASS row in log.md; not uploaded", "sha256": h}
            save(res); print("SKIP", key, "sha mismatch", flush=True); continue
        meta = {"assetType": atype, "displayName": key, "description": desc, "creationContext": {"creator": {"groupId": GROUP}}}
        try:
            opid, r = upload(meta, f, ctype)
        except Exception as e:  # noqa: BLE001
            res[key] = {"kind": kind, "error": str(e)[:200], "sha256": h}
            save(res); print("ERR", key, str(e)[:200], flush=True); continue
        mr = r.get("moderationResult") or {}
        res[key] = {"kind": kind, "file": f.name, "sha256": h, "assetId": str(r["assetId"]),
                    "meshId": str(r["meshId"]) if r.get("meshId") else None, "operationId": opid,
                    "moderation": norm(mr.get("moderationState", "")) if mr.get("moderationState") else "Reviewing",
                    "responseKeys": sorted(r.keys())}
        done.add(key)
        save(res); print("UP", key, res[key]["assetId"], res[key]["moderation"], res[key]["responseKeys"], flush=True)
    # moderation read-back; Reviewing re-polled ~every 60 s, 3 rounds (about 2 min)
    for rnd in range(3):
        waiting = False
        for key, v in res.items():
            if not v.get("assetId") or v.get("moderation") in ("Approved", "Rejected"):
                continue
            st = get(f"{BASE}/assets/{v['assetId']}?readMask=moderationResult").get("moderationResult", {}).get("moderationState", "unknown")
            v["rawState"] = st; v["moderation"] = norm(st)
            waiting |= v["moderation"] == "Reviewing"
        save(res)
        print("round", rnd, {k: v.get("moderation") for k, v in res.items() if v.get("assetId")}, flush=True)
        if not waiting:
            break
        time.sleep(60)
    # records
    tex_path = D / "pipeline/vfx/textures/assets.json"
    tj = json.loads(tex_path.read_text(encoding="utf-8"))
    touched = False
    for a in tj["assets"]:
        v = res.get(a["key"])
        if a["key"] in done and v and v.get("assetId") and v.get("kind") == "tex":
            a.update(assetId=v["assetId"], revision=1, moderation=v["moderation"])
            touched = True
    if touched:
        atomic_write(tex_path, json.dumps(tj, indent=2) + "\n")
    merge_mesh_records(D / "pipeline/vfx/meshes/assets.json", res, done)
    trows = [f"{k} | {v['assetId']} | {v['moderation']} | {TODAY}" for k, v in res.items() if v.get("kind") == "tex" and v.get("assetId")]
    mlog = [f"{k} | {v['assetId']} | {v['moderation']} | {TODAY}" for k, v in res.items() if v.get("kind") == "mesh" and v.get("assetId")]
    with open(W / "moderation/log.md", "a", encoding="utf-8", newline="\n") as fh:
        fh.write(f"\n## Open Cloud upload, revision 1 ({TODAY})\n" + "\n".join(trows + mlog) + "\n")
    errs = [k for k, v in res.items() if v.get("error")]
    print("uploaded", sum(1 for v in res.values() if v.get("assetId")), "errors", errs, flush=True)


if __name__ == "__main__":
    selftest() if "--selftest" in sys.argv else main()
