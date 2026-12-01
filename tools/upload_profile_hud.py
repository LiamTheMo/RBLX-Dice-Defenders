"""Upload the profile HUD sprites (export/HUD_*.png from slice_profile_hud.py) as group-owned Image assets via Open Cloud.
Usage: python tools/upload_profile_hud.py  (ROBLOX_API_KEY, ROBLOX_CREATOR_GROUP_ID from env; group must be 33284082).
Writes export/uploads.json: { name: { assetId, moderationState } }. Resumable: names already in the file are skipped."""

import json
import os
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

KEY, GROUP = os.environ["ROBLOX_API_KEY"], os.environ["ROBLOX_CREATOR_GROUP_ID"]
assert GROUP == "33284082"
BASE = "https://apis.roblox.com/assets/v1"
OUT_DIR = Path("Assets/UI/new/lobby hud/profile/export")
OUT = OUT_DIR / "uploads.json"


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
    meta = {
        "assetType": "Image",
        "displayName": name,
        "description": "Dice Defenders profile HUD",
        "creationContext": {"creator": {"groupId": GROUP}},
    }
    body = b"".join(
        [
            f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'.encode(),
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{path.name}"\r\nContent-Type: image/png\r\n\r\n'.encode(),
            path.read_bytes(),
            f"\r\n--{b}--\r\n".encode(),
        ]
    )
    op = call(
        urllib.request.Request(
            f"{BASE}/assets",
            data=body,
            method="POST",
            headers={"x-api-key": KEY, "Content-Type": f"multipart/form-data; boundary={b}"},
        )
    )
    opid = op["path"].split("/")[-1]
    for _ in range(90):
        time.sleep(2)
        d = get(f"{BASE}/operations/{opid}")
        if d.get("done"):
            if "response" not in d:
                raise RuntimeError(f"op failed {d}")
            return d["response"]["assetId"]
    raise TimeoutError(name)


def state(aid):
    for _ in range(60):
        st = get(f"{BASE}/assets/{aid}?readMask=moderationResult").get("moderationResult", {}).get("moderationState", "unknown")
        if st not in ("Reviewing", "MODERATION_STATE_REVIEWING"):
            return st
        time.sleep(5)
    return "Reviewing"


if __name__ == "__main__":
    res = json.loads(OUT.read_text()) if OUT.exists() else {}
    for f in sorted(OUT_DIR.glob("HUD_*.png")):
        name = f.stem[len("HUD_") :]
        if name in res:
            continue
        aid = upload(f"HUD {name}", f)
        res[name] = {"assetId": str(aid), "moderationState": state(aid)}
        OUT.write_text(json.dumps(res, indent=1))
        print(name, aid, res[name]["moderationState"], flush=True)
    print("done", len(res))
