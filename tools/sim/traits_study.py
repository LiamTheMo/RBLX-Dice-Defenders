"""Step 2: how much do dice traits change the wave maximum? Uses the best base decks from step 1 (reports/sim/<name>.json).

    python tools/sim/traits_study.py            # all six configs, writes reports/sim/traits_<name>.json and TRAITS_REPORT.md

Per config: (1) each trait on ALL of the deck's dice vs the same seeds with no traits, (2) a realistic spread: random
loadouts rolled with the real odds, (3) a greedy best loadout and a worst/low-rarity one.
"""
import json, random, statistics, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import lib
from search import Evaluator

ROOT = Path(__file__).resolve().parents[2]
SIM = ROOT / "reports" / "sim"
WEIGHTS = {"Common": 48.5, "Rare": 30, "Epic": 14.7, "Legendary": 4, "Mythic": 2.4, "Secret": 0.4}
FAMILIES = ["Sharp", "Nimble", "Siphon", "Opener", "Hunter"]
BY_RARITY = {
    "Common": [f + "1" for f in FAMILIES],
    "Rare": [f + "2" for f in FAMILIES],
    "Epic": [f + "3" for f in FAMILIES],
    "Legendary": ["Executioner", "Focus", "Pyre", "Momentum"],
    "Mythic": ["Apex", "Twin", "Echo", "Hex", "Affliction"],
    "Secret": ["Overload", "Fortune"],
}
ODDS = {"Mythic": [0.2, 0.4, 0.5, 0.6, 0.7], "Secret": [0.1, 0.3]}  # in BY_RARITY order: Apex Twin Echo Hex Affliction / Overload Fortune
RARITY_OF = {t: r for r, ts in BY_RARITY.items() for t in ts}
ALL = [t for ts in BY_RARITY.values() for t in ts]
CONFIGS = ["solo_none", "solo_mid", "solo_max", "coop_none", "coop_mid", "coop_max"]
SEEDS = list(range(200, 212))
GREEDY_SEEDS = list(range(300, 306))


def roll(rng):
    total = sum(WEIGHTS.values())
    x, rarity = rng.random() * total, "Secret"
    for r, w in WEIGHTS.items():
        x -= w
        if x < 0:
            rarity = r
            break
    odds = ODDS.get(rarity)  # Mythic / Secret: each trait has its own odds
    return rng.choices(BY_RARITY[rarity], odds)[0] if odds else rng.choice(BY_RARITY[rarity])


class Study:
    def __init__(self, name):
        data = json.loads((SIM / f"{name}.json").read_text())
        self.name, self.mode, self.frac = name, data["mode"], data["frac"]
        best = data["rows"][0]
        self.a, self.b = best["a"], best["b"]
        self.ev = Evaluator(self.mode, self.frac, SIM / f"{name}.traits.cache.json")

    def waves(self, loadouts, seeds):
        """loadouts: list of (ta dict, tb dict). Mean wave per loadout over seeds (paired seeds => same spawns/targets)."""
        jobs, keys = [], []
        for i, (ta, tb) in enumerate(loadouts):
            for s in seeds:
                k = f"{self.name}|{json.dumps(ta, sort_keys=True)}|{json.dumps(tb, sort_keys=True)}|{s}"
                keys.append((i, s, k))
                if k not in self.ev.cache and not any(j["id"] == k for j in jobs):
                    job = dict(id=k, mode=self.mode, frac=self.frac, a=self.a, seed=s)
                    if self.b:
                        job["b"] = self.b
                    if ta:
                        job["ta"] = ta
                    if tb:
                        job["tb"] = tb
                    jobs.append(job)
        if jobs:
            for k, v in lib.run_jobs(jobs).items():
                self.ev.cache[k] = v["wave"]
            self.ev.cache_path.write_text(json.dumps(self.ev.cache))
        out = {i: [] for i in range(len(loadouts))}
        for i, s, k in keys:
            out[i].append(self.ev.cache[k])
        return [out[i] for i in range(len(loadouts))]

    def everywhere(self, trait):
        ta = {d: trait for d in self.a}
        tb = {d: trait for d in self.b} if self.b else None
        return ta, tb

    def run(self):
        res = dict(name=self.name, a=self.a, b=self.b)
        base = self.waves([({}, {} if self.b else None)], SEEDS)[0]
        res["base"] = statistics.mean(base)
        loads = [self.everywhere(t) for t in ALL]
        per = self.waves(loads, SEEDS)
        res["each"] = {t: statistics.mean(w) for t, w in zip(ALL, per)}
        # realistic: 120 random loadouts, every die rolled independently with the real odds
        rng = random.Random(11)
        rolls = []
        for _ in range(120):
            ta = {d: roll(rng) for d in self.a}
            tb = {d: roll(rng) for d in self.b} if self.b else None
            rolls.append((ta, tb))
        rw = self.waves(rolls, [SEEDS[0], SEEDS[1], SEEDS[2]])
        means = [statistics.mean(w) for w in rw]
        res["realistic"] = dict(mean=statistics.mean(means), p10=sorted(means)[len(means) // 12], p90=sorted(means)[-len(means) // 12], best=max(means), worst=min(means))
        # greedy best loadout: per slot pick the trait with the best 6-seed mean, two passes
        ta, tb = {}, ({} if self.b else None)
        slots = [("a", d) for d in self.a] + ([("b", d) for d in self.b] if self.b else [])
        for _ in range(2):
            for side, d in slots:
                cands = []
                for t in ALL:
                    na, nb = dict(ta), (dict(tb) if tb is not None else None)
                    (na if side == "a" else nb)[d] = t
                    cands.append((na, nb))
                sc = self.waves(cands, GREEDY_SEEDS)
                bi = max(range(len(ALL)), key=lambda i: statistics.mean(sc[i]))
                (ta if side == "a" else tb)[d] = ALL[bi]
        res["greedy_loadout"] = dict(a=ta, b=tb)
        res["greedy"] = statistics.mean(self.waves([(ta, tb)], SEEDS)[0])
        # a poor roll: the cheapest (Common I) traits everywhere
        res["common_roll"] = statistics.mean(self.waves([self.everywhere("Sharp1")], SEEDS)[0])
        (SIM / f"traits_{self.name}.json").write_text(json.dumps(res, indent=1))
        return res


def report(results):
    L = ["# Trait effect on wave maximum", "", "Base = the best base deck for that config (step 1). Mean waves over 12 paired seeds (same spawns with and without the trait). Each trait row = that trait on ALL dice of the deck (the upper bound).", ""]
    names = [r["name"] for r in results]
    L.append("| Deck |  " + " | ".join(f"{n} A / B" for n in names) + " |")
    L.append("|---|" + "---|" * len(names))
    for r in results:
        pass
    L.append("")
    L.append("| | " + " | ".join(names) + " |")
    L.append("|---|" + "---|" * len(names))
    L.append("| Base wave | " + " | ".join(f"{r['base']:.1f}" for r in results) + " |")
    for t in ALL:
        cells = []
        for r in results:
            d = r["each"][t] - r["base"]
            cells.append(f"{r['each'][t]:.1f} ({d:+.1f})")
        L.append(f"| {t} ({RARITY_OF[t]}) | " + " | ".join(cells) + " |")
    L.append("| Realistic rolls: mean | " + " | ".join(f"{r['realistic']['mean']:.1f} ({r['realistic']['mean'] - r['base']:+.1f})" for r in results) + " |")
    L.append("| Realistic rolls: 10th-90th pct | " + " | ".join(f"{r['realistic']['p10']:.0f}-{r['realistic']['p90']:.0f}" for r in results) + " |")
    L.append("| Best-found loadout | " + " | ".join(f"{r['greedy']:.1f} ({r['greedy'] - r['base']:+.1f})" for r in results) + " |")
    L.append("| Common I everywhere | " + " | ".join(f"{r['common_roll']:.1f} ({r['common_roll'] - r['base']:+.1f})" for r in results) + " |")
    L.append("")
    for r in results:
        L.append(f"- {r['name']}: A = {' '.join(r['a'])}" + (f"; B = {' '.join(r['b'])}" if r["b"] else "") + f"; best loadout {r['greedy_loadout']}")
    (SIM / "TRAITS_REPORT.md").write_text("\n".join(L), encoding="utf-8")


if __name__ == "__main__":
    names = sys.argv[1:] or CONFIGS
    results = []
    for n in names:
        print("study", n, flush=True)
        results.append(Study(n).run())
    report(results)
    print("done")
