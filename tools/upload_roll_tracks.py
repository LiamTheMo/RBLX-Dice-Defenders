"""Upload the six Roll_<Rarity>.ogg cutscene scores as group-owned Audio assets via Open Cloud.
Usage: python tools/upload_roll_tracks.py  (ROBLOX_API_KEY, ROBLOX_CREATOR_GROUP_ID from env; group must be 33284082).
Writes _roll_job/moderation/audio_tracks.json: { name: { assetId, moderationState } }. Resumable: names already in the file are skipped."""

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
OUT_DIR = Path("Assets/SFX/game/rolling anim")
OUT = Path("_roll_job/moderation/audio_tracks.json")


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
        "assetType": "Audio",
        "displayName": name,
        "description": "Dice Defenders roll cutscene score",
        "creationContext": {"creator": {"groupId": GROUP}},
    }
    body = b"".join(
        [
            f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'.encode(),
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{path.name}"\r\nContent-Type: audio/ogg\r\n\r\n'.encode(),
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
    for r in ["Common", "Rare", "Epic", "Legendary", "Mythic", "Secret"]:
        if r in res:
            continue
        aid = upload(f"Roll {r} score", OUT_DIR / f"Roll_{r}.ogg")
        res[r] = {"assetId": str(aid), "moderationState": "unknown"}
        OUT.write_text(json.dumps(res, indent=1))  # saved before polling so a crash never re-uploads
        res[r]["moderationState"] = state(aid)
        OUT.write_text(json.dumps(res, indent=1))
        print(r, aid, res[r]["moderationState"], flush=True)
    print("done", len(res))
