"""Re-upload the 16 ND dice + S01 (7 tiers each = 119 Models) rebuilt with the owner emblem top faces, group-owned, Open Cloud.
Usage: python tools/upload_nd_dice_v2.py [--only C08_1]   (ROBLOX_API_KEY, ROBLOX_CREATOR_GROUP_ID from env)
Each glb sha256 must equal the 'new' hash in _ND/moderation/retop_hashes.md and its names must pass the scan_names.py banned list.
Resumable via uploads_nd_v2.json (a recorded key is never re-uploaded); stops on first failure or non-Approved asset.
Run `python tools/upload_nd_dice_v2.py --check` to verify hashes/names only (no upload, no key needed)."""
import datetime, hashlib, importlib.util, json, os, re, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import upload_nd_dice as v1  # noqa: E402  (reuses call/get/upload/state; needs the same env vars)

MOD, DICE = v1.MOD, v1.DICE
OUT, LOG = MOD / "uploads_nd_v2.json", MOD / "upload_log_v2.md"
HASHES = MOD / "retop_hashes.md"
DIRS = {k: v for k, v in v1.DIRS.items() if k != "L07"}
DIRS["S01"] = "Secret/S01_Secret"
ORDER = ["C08", "C09", "C10", "C11", "R06", "R07", "E11", "E12", "E13", "E14", "L08", "L09", "L10", "L11", "M02", "S01", "S02"]
spec = importlib.util.spec_from_file_location("scan_names", MOD / "scan_names.py")
sn = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sn)


def new_hashes():
    out, cur = {}, None
    for line in HASHES.read_text(encoding="utf-8").splitlines():
        m = re.match(r"## (\w+) ", line)
        if m:
            cur = m.group(1)
        c = [x.strip() for x in line.split("|")]
        if cur and len(c) > 4 and c[1].endswith(".glb"):
            out[(cur, c[1])] = c[3]
    return out


def name_problems(did, path):
    items = []
    sn.walk(sn.read_glb_json(str(path)), None, "", items)
    bad = [v for _k, _p, v in items if sn.BANNED_RE.search(sn.split_camel(v))]
    if did == "C09" and any("wager" in v.lower() for _k, _p, v in items):
        bad.append("Wager in C09")
    return bad


def glb(did, tier):
    sub = DIRS[did].split("/")
    return next(DICE.joinpath(sub[0], "Variants", sub[1], "exports").glob(f"*_0{tier}.glb"))


def check(did, tier, hashes):
    f = glb(did, tier)
    h = hashlib.sha256(f.read_bytes()).hexdigest()
    if hashes.get((did, f.name)) != h:
        return f, h, "hash mismatch"
    bad = name_problems(did, f)
    return f, h, ("banned names %r" % bad[:3]) if bad else None


if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else None
    dry = "--check" in sys.argv
    res = json.loads(OUT.read_text()) if OUT.exists() else {"note": "ND v2 (emblem top face) Model assets, group 33284082", "assets": {}, "detail": {}}
    hashes, failed, skipped = new_hashes(), False, []
    for did in ORDER:
        for tier in range(1, 8):
            key = f"{did}_{tier}"
            if (only and key != only) or key in res["assets"]:
                continue
            f, h, err = check(did, tier, hashes)
            if err:
                print("SKIP", key, err, flush=True)
                skipped.append((key, err))
                res["detail"][key] = {"file": str(f), "sha256": h, "error": err}
                continue
            if dry:
                continue
            opid, r = v1.upload(f"{f.stem}_{did}", f)
            aid = str(r["assetId"])
            st = (r.get("moderationResult") or {}).get("moderationState") or v1.state(aid)
            for _ in range(60):  # wait through Reviewing, up to 5 min
                if st in ("MODERATION_STATE_APPROVED", "Approved", "MODERATION_STATE_REJECTED", "Rejected"):
                    break
                time.sleep(5)
                st = v1.state(aid)
            ok = st in ("MODERATION_STATE_APPROVED", "Approved")
            res["detail"][key] = {"die": did, "tier": tier, "file": str(f), "sha256": h, "assetId": aid, "operationId": opid, "moderationState": st,
                                  "timestamp": datetime.datetime.now(datetime.timezone.utc).isoformat()}
            if ok:  # only Approved ids are wired
                res["assets"][key] = aid
            OUT.write_text(json.dumps(res, indent=1))
            print(key, aid, st, flush=True)
            if not ok:
                print("NOT APPROVED, stopping", key, st)
                failed = True
                break
            time.sleep(1)
        if failed:
            break
    if not dry:
        rows = ["# ND v2 (emblem top) upload log", "", "| die | tier | file | sha256 | assetId | operationId | moderation | timestamp |", "|---|---|---|---|---|---|---|---|"]
        rows += [f"| {d['die']} | {d['tier']} | {Path(d['file']).name} | {d['sha256'][:12]} | {d['assetId']} | {d['operationId']} | {d['moderationState']} | {d['timestamp']} |"
                 for d in res["detail"].values() if "assetId" in d]
        LOG.write_text("\n".join(rows) + "\n")
    print("done", len(res["assets"]), "recorded Approved;", len(skipped), "skipped")
    sys.exit(1 if failed or skipped else 0)
