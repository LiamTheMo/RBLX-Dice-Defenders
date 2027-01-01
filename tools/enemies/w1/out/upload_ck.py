"""Upload Crimson Knight sprites as assetType Image (Decal ids do not load in ImageLabel/SurfaceGui). Run from tools/enemies/w1 with ROBLOX_API_KEY set."""
import os, json, time, subprocess, glob
key = os.environ['ROBLOX_API_KEY']
res = {}
files = sorted(glob.glob('out/ck_vfx/FxTex_CK_*.png')) + ['out/FxTex_CK_SlashSheet.png']
for f in files:
    name = os.path.basename(f)[:-4]
    req = json.dumps({"assetType": "Image", "displayName": name, "description": "Crimson Knight VFX sprite", "creationContext": {"creator": {"groupId": "33284082"}}})
    r = subprocess.run(['curl', '-s', '-X', 'POST', 'https://apis.roblox.com/assets/v1/assets', '-H', 'x-api-key: ' + key, '-F', 'request=' + req, '-F', 'fileContent=@' + f + ';type=image/png'], capture_output=True, text=True)
    try: op = json.loads(r.stdout)
    except Exception: print(name, 'ERR', r.stdout[:200]); continue
    path = op.get('path')
    if not path: print(name, 'ERR', r.stdout[:300]); continue
    o = {}
    for _ in range(40):
        time.sleep(2)
        try: o = json.loads(subprocess.run(['curl', '-s', 'https://apis.roblox.com/assets/v1/' + path, '-H', 'x-api-key: ' + key], capture_output=True, text=True).stdout)
        except Exception: continue
        if o.get('done'): break
    aid = o.get('response', {}).get('assetId')
    res[name] = aid
    print(name, aid, o.get('response', {}).get('moderationResult'), flush=True)
json.dump(res, open('out/ck_vfx/ids.json', 'w'), indent=1)
