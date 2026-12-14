"""Starter-deck stage clear rates: python tools/sim/stages.py [seeds=20]"""
import subprocess, sys, tempfile, collections
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import lib  # noqa: E402

seeds = int(sys.argv[1]) if len(sys.argv) > 1 else 20
text = lib.specrun.build_bundle(Path(__file__).with_name("stages.spec.luau")).replace("local SEEDS = nil --[[SEEDS]]", f"local SEEDS = {seeds}")
f = Path(tempfile.gettempdir()) / "dd_stages.luau"
f.write_text(text, encoding="utf-8")
r = subprocess.run(["luau", "-O2", str(f)], capture_output=True, text=True)
rows = collections.defaultdict(list)
for line in r.stdout.splitlines():
    p = line.split("\t")
    if p[0] == "R":
        rows[(p[1], p[2])].append((p[4], int(p[5])))
if not rows:
    print(r.stdout[-800:], r.stderr[-1500:])
def share(waves, n):  # runs that finished wave n: the death wave is past it
    return sum(1 for w in waves if w > n) / len(waves)

print("rows: story stage 1-6 as shipped, then Infinite-path HP multiplier scan (m<mul>). % of runs that FINISH wave 10 / 15 / 20 / 25")
for (stage, bot), res in sorted(rows.items(), key=lambda kv: (kv[0][0][0] == 'm', kv[0][0] if kv[0][0][0] != 'm' else -float(kv[0][0][1:]), kv[0][1])):
    waves = [w + 1 if k == "Cleared" else w for k, w in res]
    print(f"{stage if stage[0]=='m' else 'stage '+stage:>8} {bot:5} median died on wave {sorted(waves)[len(waves)//2]:2}   finish 10: {share(waves,10):4.0%}  15: {share(waves,15):4.0%}  20: {share(waves,20):4.0%}  25: {share(waves,25):4.0%}")
