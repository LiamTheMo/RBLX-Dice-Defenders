"""Upload the moderation-PASS ND die icons as group-owned Image assets via Open Cloud.
Usage: python tools/upload_nd_icons.py [C08]   (ROBLOX_API_KEY, ROBLOX_CREATOR_GROUP_ID from env)
C08 goes first and must read back Approved before the rest. Resumable via uploads_icons.json; stops on first failure."""
import datetime, hashlib, json, os, sys, time, urllib.error, urllib.request, uuid
from pathlib import Path

KEY, GROUP = os.environ["ROBLOX_API_KEY"], os.environ["ROBLOX_CREATOR_GROUP_ID"]
assert GROUP == "33284082"
BASE = "https://apis.roblox.com/assets/v1"
ICONS = Path("Assets/Models/Dice/reference/v1.00 Release/new/_ND/moderation/icons")
OUT, LOG = ICONS / "uploads_icons.json", ICONS / "upload_log.md"
IDS = ["C08", "C09", "E12", "L08", "R07", "S01"]  # reviewer A and B both PASS
WAIVED = ["C10", "C11", "E11", "E13", "E14", "L09", "L10", "L11", "M02", "R06", "S02"]  # reviewer FAIL/UNSURE; owner waived in chat 2026-11-28; only with --waived
if "--waived" in sys.argv:
    IDS = IDS + WAIVED
    sys.argv.remove("--waived")
OK = ("MODERATION_STATE_APPROVED", "Approved")


def call(req):
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return json.loads(r.read())
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"HTTP {e.code} {e.read()[:200]!r}")


def get(url):
    return call(urllib.request.Request(url, headers={"x-api-key": KEY}))


def upload(name, path):
    b = uuid.uuid4().hex
    meta = {"assetType": "Image", "displayName": name, "description": "Dice Defenders icon", "creationContext": {"creator": {"groupId": GROUP}}}
    body = b"".join([f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'.encode(),
                     f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{path.name}"\r\nContent-Type: image/png\r\n\r\n'.encode(),
                     path.read_bytes(), f"\r\n--{b}--\r\n".encode()])
    op = call(urllib.request.Request(f"{BASE}/assets", data=body, method="POST", headers={"x-api-key": KEY, "Content-Type": f"multipart/form-data; boundary={b}"}))
    opid = op["path"].split("/")[-1]
    for _ in range(90):
        time.sleep(2)
        d = get(f"{BASE}/operations/{opid}")
        if d.get("done"):
            if "response" not in d:
                raise RuntimeError(f"op failed {d}")
            return opid, d["response"]
    raise TimeoutError(name)


def state(aid, wait=300):
    # Reviewing is transient: poll up to `wait` s
    t0 = time.time()
    while True:
        st = get(f"{BASE}/assets/{aid}?readMask=moderationResult").get("moderationResult", {}).get("moderationState", "unknown")
        if st not in ("Reviewing", "MODERATION_STATE_REVIEWING") or time.time() - t0 > wait:
            return st
        time.sleep(5)


if __name__ == "__main__":
    hashes = {l.split()[1]: l.split()[0] for l in (ICONS / "hashes.txt").read_text().splitlines() if l.strip()}
    res = json.loads(OUT.read_text()) if OUT.exists() else {"note": "ND die icons, Image, group 33284082", "assets": {}, "detail": {}}
    for did, d in res["detail"].items():  # re-read state of already uploaded ones
        if d["moderationState"] not in OK:
            d["moderationState"] = state(d["assetId"])
    OUT.write_text(json.dumps(res, indent=1))
    for did in [i for i in IDS if not sys.argv[1:] or i in sys.argv[1:]]:  # optional ids, e.g. C08 first
        if did in res["assets"]:
            continue
        f = ICONS / did / "icon.png"
        h = hashlib.sha256(f.read_bytes()).hexdigest()
        if hashes.get(f"{did}/icon.png") != h:
            print("HASH MISMATCH skip", did, flush=True)
            continue
        opid, r = upload(f"DiceIcon {did}", f)
        aid = str(r["assetId"])
        op_state = (r.get("moderationResult") or {}).get("moderationState", "none")
        st = state(aid)  # authoritative read-back
        res["assets"][did] = aid
        res["detail"][did] = {"file": str(f), "sha256": h, "assetId": aid, "operationId": opid, "opState": op_state, "moderationState": st,
                              "timestamp": datetime.datetime.now(datetime.timezone.utc).isoformat()}
        OUT.write_text(json.dumps(res, indent=1))
        print(did, aid, op_state, st, flush=True)
        if st not in OK:
            print("NOT APPROVED, stopping", did, st)
            break
        time.sleep(1)
    rows = ["# ND icon upload log", "", "| id | file | sha256 | assetId | operationId | moderation | timestamp |", "|---|---|---|---|---|---|---|"]
    rows += [f"| {k} | {Path(d['file']).name} | {d['sha256'][:12]} | {d['assetId']} | {d['operationId']} | {d['moderationState']} | {d['timestamp']} |" for k, d in res["detail"].items()]
    LOG.write_text("\n".join(rows) + "\n")
