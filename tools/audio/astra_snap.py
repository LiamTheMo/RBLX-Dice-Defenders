"""Second pass over Astra's finished recordings: louder and snappier (owner, 2026-12-26: "really quiet and not snappy").

No new sound is made and no region moves. One-shots lose their soft lead-in and ring out sooner; every sound gets a sharper attack, more body
under its peak and a level near the reward pop-ups.

    python tools/audio/astra_snap.py master                 # Assets/SFX/astra/snap/<bank>.ogg + levels.json
    python tools/audio/astra_snap.py publish receipts.json  # {bank: approved asset id}: swaps ids and gains in the sound tables
"""
import glob, json, re, sys
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfiltfilt

ROOT = Path(__file__).resolve().parents[2]
ASTRA = ROOT / 'Assets/SFX/astra'
OUT = ASTRA / 'snap'
FX = ROOT / 'src/client/Controllers/Effects'
TABLES = ('AstraCombat', 'AstraFeedback', 'GeneratedMerge')
SKIP = re.compile(r'^(Stage(?!Details)|Score|FoleyResults|DuelTension)')  # cut to picture, jingles, the pulse loop
MIX = {'AstraCombat': 1.25, 'GeneratedMerge': 1.25, 'AstraFeedback': 1.0}  # CombatAudio MIX_GAIN; bosses play without it
PIVOT, RATIO, CEIL = -23.0, 0.45, 10 ** (-5 / 20)
CAP = {'AstraCombat': 0.25, 'GeneratedMerge': 0.25, 'AstraFeedback': 0.6}  # CombatAudio clamps a voice at 0.32 after the mix gain
ENTRY = re.compile(r'\["([^"]+)"\] = \{([^}]*)\}')


def banks():
    out = {}
    for f in glob.glob(str(ASTRA / 'generated/batch*.json')):
        if 'submission' not in f:
            out.update({v['id']: k for k, v in json.load(open(f)).items() if v})
    return out


def entries(table):
    for m in ENTRY.finditer((FX / (table + '.luau')).read_text(encoding='utf8')):
        d = dict(re.findall(r'(\w+) = ([^,\n]+)', m[2]))
        if 'generated' in d and 'start' in d and 'looped' not in d:
            yield m[1], {k: float(v) for k, v in d.items() if re.fullmatch(r'-?[\d.]+', v)}


def family(table, key):
    """Takes and the 2x / 3x versions of one sound share a gain; so do all the short accents of the dice."""
    base = re.sub(r'(_\d+|@\d+)+$', '', key)
    return base


def running(p, before, after):
    c = np.concatenate([[0], np.cumsum(p)])
    i = np.arange(len(p))
    a, b = np.maximum(0, i - before), np.minimum(len(p), i + after)
    return np.sqrt((c[b] - c[a]) / np.maximum(1, b - a)) + 1e-7


def loud(x, s):
    w = int(.05 * s)
    c = np.concatenate([[0], np.cumsum(x ** 2)])
    return 20 * np.log10(np.sqrt(np.max(c[w:] - c[:-w]) / w if len(x) > w else np.mean(x ** 2)) + 1e-9)


def snap(x, s, short):
    ms = s / 1000
    if short:
        e = running(x ** 2, int(ms), int(ms))
        hit = int(np.argmax(e > e.max() * .5))
        cut = min(hit - int(3 * ms), int(len(x) * .4))
        if cut > 0:
            x = np.concatenate([x[cut:], np.zeros(cut)])
    p = x ** 2
    rise = 20 * np.log10(running(p, 0, int(3 * ms)) / (running(p, int(45 * ms), 0) + running(p, 0, int(3 * ms)).max() * .02))
    g = np.clip(rise * .7, 0, 9 if short else 7)
    k = np.hanning(int(1.5 * ms) + 2)[1:-1]
    g = np.convolve(g, k / k.sum(), 'same')
    hi = sosfiltfilt(butter(2, 2500, 'high', fs=s, output='sos'), x) if len(x) > 60 else 0 * x
    y = x * 10 ** (g / 20) + hi * (10 ** (g / 20) - 1) * .7
    if short:
        e = running(y ** 2, int(ms), int(ms))
        t = np.arange(len(y)) - int(e.argmax()) - 45 * ms
        y *= 10 ** (-np.clip(t / (110 * ms), 0, 1.6) * 12 / 20)
    y /= np.abs(y).max() + 1e-9
    drive = 1.0
    while drive < 2.6 and -loud(np.tanh(y * drive) / np.tanh(drive), s) > (9.5 if short else 9):
        drive *= 1.12
    y = np.tanh(y * drive) / np.tanh(drive)
    a, b = max(2, int(.4 * ms)), int(5 * ms)
    y[:a] *= np.linspace(0, 1, a)
    y[-b:] *= np.linspace(1, 0, b)
    return y / np.abs(y).max() * CEIL


def master(job):
    bank, items = job
    x, s = sf.read(ASTRA / 'generated/banks' / (bank + '.wav'))
    x = x.mean(1) if x.ndim > 1 else x
    out, info = np.zeros(len(x)), []
    for table, key, d in items:
        a, b = round(d['start'] * s), round(d['finish'] * s)
        y = x[a:b]
        mix = 1.0 if table == 'AstraCombat' and not re.match(r'[A-Z]\d\d\.', key) else MIX[table]
        was = loud(y, s) + 20 * np.log10(d['gain'] * mix)
        z = snap(y, s, len(y) / s <= .36)
        out[a:b] = z
        info.append([table, key, was, loud(z, s), mix])
    return bank, s, out, info


def write(job):
    bank, s, x = job
    sf.write(OUT / (bank + '.wav'), x, s, subtype='PCM_16')
    with sf.SoundFile(OUT / (bank + '.ogg'), 'w', s, 1, format='OGG', subtype='VORBIS') as f:
        for i in range(0, len(x), 65536):
            f.write(x[i:i + 65536])
    y, _ = sf.read(OUT / (bank + '.ogg'))
    assert len(y) == len(x), bank
    return bank, float(np.abs(y).max())


def run():
    OUT.mkdir(exist_ok=True)
    names, jobs = banks(), defaultdict(list)
    for table in TABLES:
        for key, d in entries(table):
            name = names[int(d['id'])]
            if not SKIP.match(name):
                jobs[name].append((table, key, d))
    with ProcessPoolExecutor(6) as pool:
        done = list(pool.map(master, jobs.items()))
        start = {(t, k): d for v in jobs.values() for t, k, d in v}
        need, want = defaultdict(float), {}
        for bank, s, x, info in done:
            for table, key, was, now, mix in info:
                fam = (table, family(table, key))
                want[table, key] = PIVOT + (was - PIVOT) * RATIO
                need[fam] = max(need[fam], 10 ** ((want[table, key] - now) / 20) / mix)
        accent = [f for f in need if f[0] == 'AstraCombat' and start[f]['priority'] == 1 and not re.search(r'\.(fire|hit)$', f[1])]
        top = max((need[f] for f in accent), default=0)
        need.update({f: top for f in accent})
        gains = {f: round(min(CAP[f[0]], g), 3) for f, g in need.items()}
        for f in [f for f in gains if f[0] == 'GeneratedMerge' and f[1].endswith('.merge')]:  # a bigger pip stays louder
            mid, high = (f[0], f[1] + '.mid'), (f[0], f[1] + '.high')  # CombatAudioAssets adds 0.008 for each pip inside a tier
            gains[f] = min(gains[f], .2)
            gains[mid] = round(max(min(gains[mid], .225), gains[f] + .012), 3)
            gains[high] = round(max(min(gains[high], .248), gains[mid] + .02), 3)
        levels, files = {}, []
        for bank, s, x, info in done:
            for table, key, was, now, mix in info:
                g = gains[table, family(table, key)]
                k = min(1, 10 ** ((want[table, key] - now - 20 * np.log10(g * mix)) / 20))
                d = start[table, key]
                x[round(d['start'] * s):round(d['finish'] * s)] *= k
                levels[f'{table}/{key}'] = dict(bank=bank, gain=g, was=round(was, 1), now=round(now + 20 * np.log10(k * g * mix), 1))
            files.append((bank, s, x))
        for bank, peak in pool.map(write, files):
            print(f'{bank:16} peak {20 * np.log10(peak):.1f} dB')
    (OUT / 'levels.json').write_text(json.dumps(levels, indent=1) + '\n', encoding='utf8')
    print(len(levels), 'sounds in', len(files), 'banks')


def publish(receipts):
    ids, levels = json.load(open(receipts)), json.load(open(OUT / 'levels.json'))
    log = json.load(open(ASTRA / 'approved.json'))
    for table in TABLES:
        p = FX / (table + '.luau')
        raw = p.read_bytes().decode('utf8')

        def swap(m):
            v = levels.get(f'{table}/{m[1]}')
            if not v:
                return m[0]
            t = re.sub(r'\bid = \d+', f"id = {ids[v['bank']]}", m[0], count=1)
            return re.sub(r'\bgain = [\d.]+', f"gain = {v['gain']}", t, count=1)

        p.write_bytes(ENTRY.sub(swap, raw).encode('utf8'))
    log.update({'Snap_' + k: v for k, v in ids.items()})
    (ASTRA / 'approved.json').write_text(json.dumps(log, indent=2) + '\n', encoding='utf8')
    print(len(levels), 'regions now play from', len(ids), 'banks')


if __name__ == '__main__':
    run() if sys.argv[1] == 'master' else publish(sys.argv[2])
