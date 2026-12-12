"""Quick trait tuning: each trait on ALL dice of a config's best deck vs no traits (paired seeds). Prints the wave gain.

    python tools/sim/tune.py solo_mid [seeds=6] [Trait ...]
"""
import json, statistics, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import lib

SIM = Path(__file__).resolve().parents[2] / "reports" / "sim"
FAM = ["Sharp", "Nimble", "Siphon", "Opener", "Hunter"]
ALL = [f"{f}{n}" for n in "123" for f in FAM] + ["Executioner", "Focus", "Pyre", "Momentum", "Overload", "Echo", "Hex", "Affliction", "Twin", "Fortune"]


def main():
    name, n = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 6
    only = sys.argv[3:] or ALL
    data = json.loads((SIM / f"{name}.json").read_text())
    best = data["rows"][0]
    a, b = best["a"], best["b"]
    seeds = list(range(200, 200 + n))
    jobs = []
    for t in [None] + only:
        for s in seeds:
            j = dict(id=f"{t}|{s}", mode=data["mode"], frac=data["frac"], a=a, seed=s)
            if b:
                j["b"] = b
            if t:
                j["ta"] = {d: t for d in a}
                if b:
                    j["tb"] = {d: t for d in b}
            jobs.append(j)
    res = lib.run_jobs(jobs)
    mean = lambda t: statistics.mean(res[f"{t}|{s}"]["wave"] for s in seeds)
    base = mean(None)
    print(f"{name} base {base:.0f} (deck {' '.join(a)}{' / ' + ' '.join(b) if b else ''})")
    for t in only:
        print(f"{t:12s} {mean(t):6.0f}  {mean(t) - base:+5.0f}")


main()
