"""Bots through the event raids: python tools/sim/raids.py [seeds=3] [raids=7,8,9,10,11,12]"""
import collections, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import lib  # noqa: E402

DECKS = {  # name: (dice, share of the top level, evolution, share of the time the bot does the task when it could)
    "level5": (["C08", "R04", "R12", "E06", "E09"], 0.15, 0, 0.7),
    "epics": (["R04", "E01", "E06", "E09", "E11"], 0.4, 0, 0.8),
    "legends": (["E01", "E11", "L03", "L05", "L08"], 0.5, 0, 0.85),
    "mythics": (["E11", "L07", "M02", "M03", "M06"], 0.75, 1, 0.9),
    "secrets": (["S03", "S04", "M06", "L07", "S02"], 1, 2, 0.95),
}
seeds = int(sys.argv[1]) if len(sys.argv) > 1 else 3
raids = [int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else [7, 8, 9, 10, 11, 12]
jobs = [(r, n, p, s) for r in raids for n in DECKS for p in (1, 2) for s in range(1, seeds + 1)]
bundle = lib.specrun.build_bundle(Path(__file__).with_name("raids.spec.luau"))


def go(part):
    i, rows = part
    lua = "{" + ",".join('{raid=%d,name="%s",players=%d,seed=%d,frac=%g,evo=%d,skill=%g,deck={%s}}' % (
        r, n, p, s, *DECKS[n][1:], ",".join(f'"{d}"' for d in DECKS[n][0])) for r, n, p, s in rows) + "}"
    f = Path(tempfile.gettempdir()) / f"dd_raids_{i}.luau"
    f.write_text(bundle.replace("local JOBS = nil --[[JOBS]]", f"local JOBS = {lua}"), encoding="utf-8")
    r = subprocess.run(["luau", "-O2", str(f)], capture_output=True, text=True)
    return r.stdout + r.stderr


N = 6
out = collections.defaultdict(list)
with ThreadPoolExecutor(N) as ex:
    for text in ex.map(go, [(i, jobs[i::N]) for i in range(N)]):
        got = [l.split("\t") for l in text.splitlines() if l.startswith("R\t")]
        if not got:
            print(text[-1500:])
        for p in got:
            out[(int(p[1]), list(DECKS).index(p[2]), p[2], int(p[3]))].append(p[5:])
for (raid, _, deck, players), rows in sorted(out.items()):
    won = sum(1 for r in rows if "Won" in r[0] or "Clear" in r[0])
    left = sorted(float(r[2]) for r in rows)[len(rows) // 2]
    secs = sorted(int(r[1]) for r in rows)[len(rows) // 2]
    print(f"raid {raid:2} {deck:8} x{players}  won {won}/{len(rows)}  {secs:4}s  health left {left:4.0%}  lives {rows[0][3]}  {rows[0][0]:16} {rows[0][4]}")
