"""python tools/dice_props/ids.py "Name=123 ..." : records the mesh ids of an uploaded pack (any number of dice) and rewrites PropMeshes.luau.
`python tools/dice_props/ids.py palette 123` records the palette image."""
import glob, json, os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = os.path.join(ROOT, "Assets/Models/Dice/_props/ids.json")
ids = json.load(open(P)) if os.path.exists(P) else {}
if sys.argv[1] == "palette":
    ids["palette"] = int(sys.argv[2])
else:
    new = {k: int(v) for k, v in re.findall(r"(\w+)=(\d+)", sys.argv[1])}
    for f in glob.glob(os.path.join(os.path.dirname(P), "???.json")):
        names = set(json.load(open(f)))
        if names & set(new):
            assert names <= set(new), names - set(new)
            ids[os.path.basename(f)[:3]] = {k: new.pop(k) for k in sorted(names)}
    assert not new, new
json.dump(ids, open(P, "w"), indent=1)
subprocess.check_call([sys.executable, os.path.join(ROOT, "tools/gen_dice_props.py")])
