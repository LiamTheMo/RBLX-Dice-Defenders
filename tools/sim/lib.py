"""Headless balance search helpers: run Match sims in parallel `luau` processes (see search.spec.luau)."""
import itertools, subprocess, sys, tempfile, os, json
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tests" / "luau"))
import run as specrun  # noqa: E402

WORK = Path(os.environ.get("SIM_WORK", tempfile.gettempdir())) / "dd_sim"
WORK.mkdir(parents=True, exist_ok=True)
MARK = "local JOBS = nil --[[JOBS]]"
_base = None


def base_bundle() -> str:
    global _base
    if _base is None:
        _base = specrun.build_bundle(Path(__file__).with_name("search.spec.luau"))
        assert MARK in _base
    return _base


def lua(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if isinstance(v, str):
        return json.dumps(v)
    if isinstance(v, dict):
        return "{" + ",".join(f"[{json.dumps(str(k))}]={lua(x)}" for k, x in v.items()) + "}"
    return "{" + ",".join(lua(x) for x in v) + "}"


def run_chunk(jobs, _retry=2):
    text = base_bundle().replace(MARK, "local JOBS = " + lua(jobs))
    f = WORK / f"b_{os.getpid()}_{id(jobs)}.luau"
    f.write_text(text, encoding="utf-8")
    try:
        r = subprocess.run(["luau", "-O2", str(f)], capture_output=True, text=True, creationflags=0x4000)  # BELOW_NORMAL priority: keep the PC responsive
    finally:
        f.unlink(missing_ok=True)
    out, moves_by_job = {}, {}
    for line in r.stdout.splitlines():
        p = line.split("\t")
        if p[0] == "M":  # moveset counter of the next R line: job id, "C01.fill", times fired, damage dealt (both seats summed)
            moves = moves_by_job.setdefault(p[1], {})
            n, d = moves.get(p[2], (0, 0.0))
            moves[p[2]] = (n + int(p[3]), d + float(p[4]))
        elif p[0] == "R":
            out[p[1]] = dict(wave=int(p[2]), cleared=int(p[3]), status=p[4], time=float(p[5]), dmg=float(p[6]), moves=moves_by_job.get(p[1], {}))
    if len(out) != len(jobs):
        print("WARN: chunk lost jobs", len(out), len(jobs), r.returncode, r.stderr[-400:], file=sys.stderr, flush=True)
        if _retry:  # a crashed process (memory, sleep) loses its whole chunk: run the missing ones again, one by one
            for job in jobs:
                if job["id"] not in out:
                    out.update(run_chunk([job], _retry - 1))
    return out


def run_jobs(jobs, workers=6, chunk=None):
    """jobs: list of dicts with unique id. Returns {id: result}. Longest-first is unknown, so small chunks keep cores busy."""
    chunk = chunk or max(1, -(-len(jobs) // (workers * 6)))  # each luau start compiles a 6 MB bundle: keep few, big chunks
    chunks = [jobs[i:i + chunk] for i in range(0, len(jobs), chunk)]
    res = {}
    with ThreadPoolExecutor(workers) as ex:
        for part in ex.map(run_chunk, chunks):
            res.update(part)
    return res


def dice_list():
    text = base_bundle().replace(MARK, "local JOBS = nil")
    f = WORK / "list.luau"
    f.write_text(text, encoding="utf-8")
    r = subprocess.run(["luau", "-O2", str(f)], capture_output=True, text=True)
    dice, crit = {}, None
    for line in r.stdout.splitlines():
        p = line.split("\t")
        if p[0] == "D":
            dice[p[1]] = p[2]
        elif p[0] == "C":
            crit = [float(x) for x in p[1:]]
    return dice, crit
