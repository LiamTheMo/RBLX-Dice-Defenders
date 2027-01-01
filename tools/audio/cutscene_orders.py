"""Sound orders for the trait, evolution and dice drop cutscenes (owner, 2026-12-26: "describe every little detail").

    python tools/audio/cutscene_orders.py write          # tools/audio/cutscenes/*.py -> Assets/SFX/astra/cutscenes/*.md + cues.csv
    python tools/audio/cutscene_orders.py check S04      # is every ordered cue really there, on time, loud enough and audible in the mix?
"""
import csv, hashlib, sys
from importlib import import_module
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / 'cutscenes'))
OUT = HERE.parents[1] / 'Assets/SFX/astra/cutscenes'
SCENES = ['tm', 'ts', 's04', 's05', 's06', 's07', 'ev']
PEAK = {'A': -5, 'B': -9, 'C': -14, 'D': -19}  # dBFS of the cue alone in the mix; beds are -28 RMS
RATE = 44100


def scene(name):
    m = import_module(name.lower())
    rows = []
    clock = lambda c: (c[1], c[2][0] if isinstance(c[2], list) else c[2])
    for i, (title, start, hits, end, level, place, see, make) in enumerate(sorted(m.CUES, key=clock), 1):  # numbers follow the clock
        hits = hits if isinstance(hits, list) else [hits]
        assert start <= hits[0] and hits[-1] <= end <= m.TOTAL and hits == sorted(hits), (name, title)
        assert level in PEAK or level in ('bed', 'silence', 'mix'), (name, title, level)
        rows.append(dict(id=f'{name.upper()}-{i:03}', title=title, start=start, hits=hits, end=end, level=level, place=place, see=see, make=make))
    return m, rows


def write():
    total = parts = 0
    with open(OUT / 'cues.csv', 'w', newline='', encoding='utf8') as f:
        w = csv.writer(f)
        w.writerow('id scene start_ms hits_ms end_ms level place title you_see make'.split())
        for name in SCENES:
            m, rows = scene(name)
            total += len(rows)
            parts += sum(len(r['hits']) for r in rows)
            for r in rows:
                w.writerow([r['id'], m.KEY, r['start'], ' '.join(map(str, r['hits'])), r['end'], r['level'], r['place'], r['title'], r['see'], r['make']])
            s = [f'# {m.TITLE}', '', f'Game key `{m.KEY}` · {m.TOTAL} ms ({m.TOTAL / 1000:.3f} s) · {len(rows)} cues · folder `{name.upper()}/`', '']
            s += ['Read `00_RULES.md` first. All times are ms from the first frame of the scene.', '',
                  'The file holds **effects only**: the music is a second file that already exists and stays.' if m.WIRE == 'effects'
                  else 'The file holds **the whole sound of this scene**, effects and the few musical notes asked for here. There is no second file.', '']
            s += ['## The scene', '', ' '.join(m.STORY.split('\n')), '', '## The places', '', m.SPACES, '', '## Every sound, in order', '']
            for r in rows:
                hit = ', '.join(map(str, r['hits']))
                s += [f"### {r['id']} {r['title']}",
                      f"**{r['start']} to {r['end']} ms** · hit at **{hit}** · level **{r['level']}** · {r['place'] or 'everywhere'}", '',
                      f"*You see:* {r['see']}  ", f"*Make:* {r['make']}", '']
            (OUT / f'{name.upper()}.md').write_text('\n'.join(s), encoding='utf8')
    print(total, 'cues', parts, 'hits')


def check(name):
    import numpy as np, soundfile as sf
    from scipy.signal import butter, sosfiltfilt
    m, rows = scene(name)
    folder = OUT / name.upper()
    mix, sr = sf.read(folder / 'mix.wav', always_2d=True)
    assert sr == RATE, sr
    db = lambda x: 20 * np.log10(max(float(x), 1e-7))
    at = lambda ms: int(ms * sr / 1000)
    bad = []
    if len(mix) != round(m.TOTAL * sr / 1000):
        bad.append(f'length {len(mix) / sr:.4f} s, ordered {m.TOTAL / 1000} s')
    win = at(50)
    mono = mix.mean(1)
    rms = np.sort([db(np.sqrt(np.mean(mix[i:i + win] ** 2))) for i in range(0, len(mix) - win, win)])
    median, p90, peak = rms[len(rms) // 2], rms[int(len(rms) * .9)], db(np.abs(mix).max())
    goal = -25 if m.WIRE == 'effects' else -21.5
    if median < goal: bad.append(f'too quiet: median {median:.1f} dBFS, ordered {goal} or more')
    if p90 < goal + 6: bad.append(f'too quiet: loudest tenth {p90:.1f} dBFS, ordered {goal + 6} or more')
    if not -4.5 < peak < -1: bad.append(f'peak {peak:.1f} dBFS, ordered about -3')
    edges = np.geomspace(60, 14000, 19)
    bands = [butter(2, (a, b), 'band', fs=sr, output='sos') for a, b in zip(edges, edges[1:])]
    heard = np.array([sosfiltfilt(b, mono) for b in bands])
    placed, seen = {}, {}
    with open(folder / 'placement.csv', encoding='utf8') as f:
        for p in csv.DictReader(f):
            placed.setdefault(p['cue'], []).append(p)
    for r in rows:
        if r['level'] == 'silence':
            if np.abs(mix[at(r['start'] + 3):at(r['end'] - 2)]).max() > 1e-3: bad.append(f"{r['id']} must be silent")
            continue
        if r['level'] == 'mix': continue  # a move of the faders, no sound of its own
        own = placed.get(r['id'], [])
        if not own:
            bad.append(f"{r['id']} {r['title']}: missing")
            continue
        for p in own:
            y, _ = sf.read(folder / 'cues' / p['file'], always_2d=True)
            y = y.mean(1)
            if np.abs(y).max() < 1e-3:
                bad.append(f"{p['file']}: empty")
                continue
            digest = hashlib.md5(y.astype('f4').tobytes()).hexdigest()
            if seen.setdefault(digest, p['file']) != p['file']: bad.append(f"{p['file']} is a copy of {seen[digest]}")
            y = y * 10 ** (float(p['peak_db']) / 20) / np.abs(y).max()
            start = at(float(p['start_ms']))
            loud = int(np.abs(y).argmax())
            a, b = max(0, loud - at(10)), min(len(y), loud + at(40))
            if start + b > len(mono) or b - a < at(12): continue
            here = [db(np.sqrt(np.mean(sosfiltfilt(k, np.pad(y[a:b], at(20))) ** 2) * (b - a + 2 * at(20)) / (b - a))) for k in bands]
            gap = max(h - db(np.sqrt(np.mean(g[start + a:start + b] ** 2))) for h, g in zip(here, heard))
            if gap < -5: bad.append(f"{p['file']} cannot be heard: {-gap:.0f} dB under the rest in its best range")
        if r['level'] == 'bed': continue
        if r['level'] in 'AB' and max(float(p['peak_db']) for p in own) < PEAK[r['level']] - 3.5: bad.append(f"{r['id']} {r['title']}: too quiet for level {r['level']}")
        hits = sorted(float(p['hit_ms']) for p in own)
        for h in r['hits']:
            if not any(abs(h - x) <= 6 for x in hits): bad.append(f"{r['id']} {r['title']}: nothing placed at {h}")
    print(f"{name.upper()} {m.KEY}: median {median:.1f}, loudest tenth {p90:.1f}, peak {peak:.1f} dBFS, {sum(map(len, placed.values()))} sounds placed, {len(bad)} problems")
    print('\n'.join(bad))
    return not bad


if __name__ == '__main__':
    if sys.argv[1] == 'write': write()
    else: sys.exit(0 if all([check(n) for n in sys.argv[2:]]) else 1)
