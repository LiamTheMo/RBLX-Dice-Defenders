"""Upload the 17 moderation-PASS ND dice (7 tiers each) as group-owned Models via Open Cloud.
Usage: python tools/upload_nd_dice.py [--only C08_1]   (ROBLOX_API_KEY, ROBLOX_CREATOR_GROUP_ID from env)
Each glb sha256 must equal _ND/moderation/<ID>/hashes.txt. Resumable via uploads_nd.json; stops on first failure (assets cannot be deleted)."""
import hashlib, json, os, sys, time, urllib.error, urllib.request, uuid, datetime
from pathlib import Path

KEY, GROUP = os.environ["ROBLOX_API_KEY"], os.environ["ROBLOX_CREATOR_GROUP_ID"]
assert GROUP == "33284082"
BASE = "https://apis.roblox.com/assets/v1"
DICE = Path("Assets/Models/Dice")
MOD = DICE / "reference/v1.00 Release/new/_ND/moderation"
OUT, LOG = MOD / "uploads_nd.json", MOD / "upload_log.md"
DIRS = {"C08": "Common/C08_Anvil", "C09": "Common/C09_Dicecoin", "C10": "Common/C10_Shackle", "C11": "Common/C11_Blast",
        "R06": "Rare/R06_Hex", "R07": "Rare/R07_Tithe", "E11": "Epic/E11_Reaper", "E12": "Epic/E12_Tether", "E13": "Epic/E13_Mint",
        "E14": "Epic/E14_Surge", "L07": "Legendary/L07_Sunder", "L08": "Legendary/L08_Overgrowth", "L09": "Legendary/L09_Nexus",
        "L10": "Legendary/L10_Prism", "L11": "Legendary/L11_Vault", "M02": "Mythic/M02_Eclipse", "S02": "Secret/S02_Doomsday"}


def call(req, tries=6):
    for i in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return json.loads(r.read())
        except urllib.error.HTTPError as e:
            if e.code != 429 or i == tries - 1:
                raise RuntimeError(f"HTTP {e.code} {e.read()[:200]!r}")
            time.sleep(10 * (i + 1))


def get(path):
    return call(urllib.request.Request(path, headers={"x-api-key": KEY}))


def upload(name, path):
    b = uuid.uuid4().hex
    meta = {"assetType": "Model", "displayName": name, "description": "Dice Defenders die", "creationContext": {"creator": {"groupId": GROUP}}}
    body = b"".join([f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'.encode(),
                     f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{path.name}"\r\nContent-Type: model/gltf-binary\r\n\r\n'.encode(),
                     path.read_bytes(), f"\r\n--{b}--\r\n".encode()])
    op = call(urllib.request.Request(f"{BASE}/assets", data=body, method="POST", headers={"x-api-key": KEY, "Content-Type": f"multipart/form-data; boundary={b}"}), tries=1)
    opid = op["path"].split("/")[-1]
    for _ in range(90):
        time.sleep(2)
        d = get(f"{BASE}/operations/{opid}")
        if d.get("done"):
            if "response" not in d:
                raise RuntimeError(f"op failed {d}")
            return opid, d["response"]
    raise TimeoutError(name)


def state(aid):
    try:
        a = get(f"{BASE}/assets/{aid}?readMask=moderationResult")
        return a.get("moderationResult", {}).get("moderationState", "unknown")
    except Exception as e:  # noqa: BLE001
        return f"readerr:{e}"[:80]


if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else None
    res = json.loads(OUT.read_text()) if OUT.exists() else {"note": "ND dice Model assets, group 33284082", "assets": {}, "detail": {}}
    for did, sub in DIRS.items():
        hashes = {l.split()[1]: l.split()[0] for l in (MOD / did / "hashes.txt").read_text().splitlines() if l.strip()}
        for tier in range(1, 8):
            key = f"{did}_{tier}"
            if (only and key != only) or key in res["assets"]:
                continue
            f = next(DICE.joinpath(sub.split("/")[0], "Variants", sub.split("/")[1], "exports").glob(f"*_0{tier}.glb"))
            h = hashlib.sha256(f.read_bytes()).hexdigest()
            if hashes.get(f.name) != h:
                print("HASH MISMATCH skip", key, f.name, flush=True)
                res["detail"][key] = {"file": str(f), "sha256": h, "error": "hash mismatch"}
                continue
            opid, r = upload(f"{f.stem}_{did}", f)
            aid = str(r["assetId"])
            st = (r.get("moderationResult") or {}).get("moderationState") or state(aid)
            res["assets"][key] = aid
            res["detail"][key] = {"die": did, "tier": tier, "file": str(f), "sha256": h, "assetId": aid, "operationId": opid, "moderationState": st,
                                  "timestamp": datetime.datetime.now(datetime.timezone.utc).isoformat()}
            OUT.write_text(json.dumps(res, indent=1))
            print(key, aid, st, flush=True)
            if st != "MODERATION_STATE_APPROVED" and st != "Approved":
                print("NOT APPROVED, stopping", key, st); sys.exit(1)
            time.sleep(1)
    rows = ["# ND dice upload log", "", "| die | tier | file | sha256 | assetId | operationId | moderation | timestamp |", "|---|---|---|---|---|---|---|---|"]
    rows += [f"| {d['die']} | {d['tier']} | {Path(d['file']).name} | {d['sha256'][:12]} | {d['assetId']} | {d['operationId']} | {d['moderationState']} | {d['timestamp']} |"
             for d in res["detail"].values() if "assetId" in d]
    LOG.write_text("\n".join(rows) + "\n")
