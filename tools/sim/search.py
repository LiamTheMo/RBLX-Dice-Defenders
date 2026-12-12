"""Best-deck search by multi-start steepest ascent on mean wave reached.

    python tools/sim/search.py solo 0.5 --starts 16 --out out_solo_mid.json

frac: 0 = no die upgrades, 0.5 = mid, 1 = max (account crit comes from all dice at that level).
coop optimises both players' decks together (each can differ). Evaluations are cached in a json file next to --out.
"""
import argparse, json, random, statistics, sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import lib

META = [
    "S01 S02 M02 L07 E11", "M01 M02 L11 E14 L05", "L05 L03 L04 L06 L02", "M03 M02 S01 L10 L06", "E11 L07 S02 R04 L09",
    "E13 L11 R07 L08 M05", "L08 L01 E03 R01 L09", "E01 E12 E14 E03 E02", "R05 R06 R04 R02 R03", "C01 C02 C03 C04 C05",
]


def canon(deck):
    return tuple(sorted(deck))


class Evaluator:
    def __init__(self, mode, frac, cache_path, extra=None):
        self.mode, self.frac, self.extra = mode, frac, extra or {}
        self.cache_path = Path(cache_path)
        self.cache = json.loads(self.cache_path.read_text()) if self.cache_path.exists() else {}

    def key(self, a, b, seed):
        return f"{self.mode}|{self.frac}|{','.join(a)}|{','.join(b) if b else ''}|{seed}|{json.dumps(self.extra, sort_keys=True)}"

    def waves(self, entries, seeds):
        """entries: list of (a, b). Returns {entry index: [wave per seed]}."""
        jobs, want = [], {}
        for i, (a, b) in enumerate(entries):
            for s in seeds:
                k = self.key(a, b, s)
                want[(i, s)] = k
                if k not in self.cache and not any(j["id"] == k for j in jobs):
                    job = dict(id=k, mode=self.mode, frac=self.frac, a=list(a), seed=s, **self.extra)
                    if b:
                        job["b"] = list(b)
                    jobs.append(job)
        if jobs:
            res = lib.run_jobs(jobs)
            for k, v in res.items():
                self.cache[k] = v["wave"]
            self.cache_path.write_text(json.dumps(self.cache))
        return {i: [self.cache[want[(i, s)]] for s in seeds] for i in range(len(entries))}


def neighbours(state, pool):
    """state: (a, b|None). Every single-die replacement (from `pool`) in either deck."""
    out = []
    for side in (0, 1):
        deck = state[side]
        if deck is None:
            continue
        for slot in range(len(deck)):
            for d in pool:
                if d in deck:
                    continue
                new = list(deck)
                new[slot] = d
                new = canon(new)
                out.append((new, state[1]) if side == 0 else (state[0], new))
    return out


def screen(ev, ids, coop, rng, per_die=8):
    """Rank every die by the mean wave of random decks that contain it (1 seed each)."""
    entries, owner = [], []
    for d in ids:
        rest = [x for x in ids if x != d]
        for _ in range(per_die):
            a = canon([d] + rng.sample(rest, 4))
            entries.append((a, canon(rng.sample(ids, 5)) if coop else None))
            owner.append(d)
    res = ev.waves(entries, [1])
    score = {d: [] for d in ids}
    for idx, d in enumerate(owner):
        score[d].append(res[idx][0])
    return sorted(ids, key=lambda d: -statistics.mean(score[d])), {d: statistics.mean(v) for d, v in score.items()}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("mode")
    ap.add_argument("frac", type=float)
    ap.add_argument("--starts", type=int, default=8)
    ap.add_argument("--pool", type=int, default=24)
    ap.add_argument("--rounds", type=int, default=99, help="hill-climb rounds; 0 = just compare the starting decks")
    ap.add_argument("--finals", type=int, default=8)
    ap.add_argument("--seeds", type=int, default=3)
    ap.add_argument("--verify", type=int, default=10)
    ap.add_argument("--out", required=True)
    ap.add_argument("--extra", default="{}", help="json merged into every job (e.g. trait maps ta/tb)")
    args = ap.parse_args()
    dice, _ = lib.dice_list()
    ids = sorted(d for d in dice if dice[d] in ("Legendary", "Mythic", "Secret"))  # Common-Epic never reach the best decks
    out = Path(args.out)
    ev = Evaluator(args.mode, args.frac, out.with_suffix(".cache.json"), json.loads(args.extra))
    seeds = list(range(1, args.seeds + 1))
    rng = random.Random(7)
    coop = args.mode == "coop"
    t0 = time.time()
    ranked, dscore = screen(ev, ids, coop, rng)
    pool = ranked[: args.pool]
    print("screen top:", " ".join(f"{d}:{dscore[d]:.0f}" for d in ranked[:args.pool]), f"{time.time() - t0:.0f}s", flush=True)
    states = []
    for k in range(args.starts):  # starts: the top pool dice, then random mixes of the pool
        if k == 0:
            a, b = canon(pool[:5]), canon(pool[5:10]) if coop else None
        else:
            a, b = canon(rng.sample(pool, 5)), canon(rng.sample(pool, 5)) if coop else None
        states.append((a, b))
    sc = ev.waves(states, seeds)
    cur = [statistics.mean(sc[i]) for i in range(len(states))]
    active = list(range(len(states)))
    rnd = 0
    while active and rnd < args.rounds:
        rnd += 1
        entries, owner = [], []
        for i in active:
            for n in neighbours(states[i], pool):
                entries.append(n)
                owner.append(i)
        quick = ev.waves(entries, [1])  # one seed screens every neighbour
        per = {}
        for idx, i in enumerate(owner):
            per.setdefault(i, []).append((quick[idx][0], idx))
        cand, cand_owner = [], []
        for i, lst in per.items():
            lst.sort(reverse=True)
            for _, idx in lst[:6]:  # the best six neighbours get the full seed set
                cand.append(entries[idx])
                cand_owner.append(i)
        full = ev.waves(cand, seeds)
        best = {}
        for idx, i in enumerate(cand_owner):
            m = statistics.mean(full[idx])
            if m > cur[i] + 1e-9 and (i not in best or m > best[i][0]):
                best[i] = (m, cand[idx])
        for i in list(active):
            if i in best:
                cur[i], states[i] = best[i]
            else:
                active.remove(i)
        print(f"round {rnd}: {len(entries)} neighbours, {len(active)} climbing, best {max(cur):.1f}, {time.time() - t0:.0f}s", flush=True)
    order = sorted(range(len(states)), key=lambda i: -cur[i])
    seen, finalists = set(), []
    for i in order:
        key = (states[i][0], states[i][1])
        if key not in seen:
            seen.add(key)
            finalists.append(states[i])
        if len(finalists) >= args.finals:
            break
    vseeds = list(range(100, 100 + args.verify))
    vres = ev.waves(finalists, vseeds)
    rows = []
    for i, st in enumerate(finalists):
        w = vres[i]
        rows.append(dict(a=list(st[0]), b=list(st[1]) if st[1] else None, mean=statistics.mean(w), median=statistics.median(w), min=min(w), max=max(w)))
    rows.sort(key=lambda r: -r["mean"])
    out.write_text(json.dumps(dict(mode=args.mode, frac=args.frac, rows=rows, pool=pool), indent=1))
    for r in rows:
        print(f"{r['mean']:.1f} (med {r['median']}, {r['min']}-{r['max']}) A={' '.join(r['a'])}" + (f"  B={' '.join(r['b'])}" if r["b"] else ""))
    print(f"done {time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
