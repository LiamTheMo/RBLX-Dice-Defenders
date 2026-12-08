"""Boss-die drop cutscene sound effects (M03 Cursed King, M04 Court Jester, M05 Goblin King), synthesised from the audio briefs.
Reads audio_cues.json (the cue list: key, file, start/end, gain) in the cutscene reference folder and writes, per cue, a 48 kHz
24-bit stereo WAV master (name from the cue file field) plus an OGG for upload, into <cutscene>/audio/ and <cutscene>/audio/ogg/.
File t=0 is the cue's start_s, length is end_s - start_s. Masters are peak-normalised (-1 dBFS; reveal_hit -3 dBFS); the cue's
gain_db is NOT baked in, it is the playback volume (volume = 10^(gain_db/20)) and is written to audio/manifest.json.
Usage: python tools/make_cutscene_sfx.py [cutscene_dir]   Needs numpy, scipy, soundfile."""
import json, os, sys, zlib
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve

SR = 48000
HERE = os.path.dirname(os.path.abspath(__file__))
CS = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '..', 'Assets', 'Models', 'Dice', 'reference', 'v1.00 Release', 'cutscene')
R = np.random.default_rng(0)

# ------------------------------------------------------------------ primitives
def n_(d): return int(round(d * SR))
def tt(d): return np.arange(n_(d)) / SR
def hz(name):
    k = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}[name[0]]; i = 1
    if name[i] in '#b': k += 1 if name[i] == '#' else -1; i += 1
    return 440 * 2 ** ((k + 12 * (int(name[i:]) + 1) - 69) / 12)
def ph(f, t): return 2 * np.pi * np.cumsum(np.broadcast_to(f, t.shape)) / SR
def sin(f, t): return np.sin(ph(f, t))
def saw(f, t, h=16):
    p = ph(f, t); H = max(1, int(min(h, 15000 // max(float(np.max(f)), 1))))
    return 0.6 * sum(np.sin(k * p) / k for k in range(1, H + 1))
def filt(x, kind, fc, order=2):
    if kind == 'bandpass': fc = (max(fc[0], 20), min(fc[1], 21000))
    else: fc = min(fc, 21000)
    return sosfilt(butter(order, fc, btype=kind, fs=SR, output='sos'), x, axis=0)
def nz(d): return R.standard_normal(n_(d))
def out(d): return np.zeros((n_(d), 2))
def pan(x, p): return np.stack([x * np.cos((p + 1) * np.pi / 4), x * np.sin((p + 1) * np.pi / 4)], 1)
def add(o, x, at=0., p=0., g=1.):
    i = int(round(at * SR))
    if i >= len(o) or i + len(x) <= 0: return
    x = (pan(x, p) if x.ndim == 1 else x) * g
    if i < 0: x = x[-i:]; i = 0
    j = min(len(o), i + len(x)); o[i:j] += x[:j - i]
def rev(x, rt=.6, wet=.3):
    n = int(rt * SR); t = np.arange(n) / SR; y = np.zeros_like(x)
    for c in range(2):
        ir = filt(R.standard_normal(n) * np.exp(-t * 6.9 / rt), 'lowpass', 6000); ir /= np.sqrt((ir ** 2).sum())
        y[:, c] = fftconvolve(x[:, c], ir)[:len(x)]
    return x + wet * y
def sweep_sos(x, kind, f0, f1, q=None, K=18):
    """time-varying filter by crossfading K fixed filters"""
    n = len(x); idx = np.arange(n); hop = n / K; res = np.zeros_like(x, dtype=float)
    for k in range(K + 1):
        w = np.maximum(0, 1 - abs(idx - k * hop) / hop); fc = f0 * (f1 / f0) ** (k / K)
        y = filt(x, kind, fc if q is None else (fc * (1 - q), fc * (1 + q)))
        res += y * (w[:, None] if x.ndim == 2 else w)
    return res
def whoosh(d, f0, f1, q=.35, curve=1.5, p=0.):
    """band noise sweeping f0->f1 with a swell/fade envelope"""
    x = sweep_sos(nz(d), 'bandpass', f0, f1, q); t = np.linspace(0, 1, len(x))
    return pan(x * np.sin(np.pi * t ** curve) ** 1.3, p)
def air(d, lo, hi): return filt(nz(d), 'bandpass', (lo, hi))

KINDS = {
    'glass': ([1, 2.76, 5.4, 8.93], [1, .5, .3, .12], [1, .5, .28, .12]),
    'bell': ([1, 2.0, 2.42, 3.0, 4.1, 5.43], [1, .6, .5, .4, .25, .15], [1, .7, .55, .45, .3, .2]),
    'gong': ([1, 1.47, 2.09, 2.57, 3.37, 4.1, 5.2], [1, .8, .6, .5, .4, .3, .2], [1, .9, .75, .6, .5, .4, .3]),
    'bowl': ([1, 2.71, 5.15], [1, .45, .2], [1, .6, .35]),
    'mbox': ([1, 2.0, 5.9], [1, .35, .2], [1, .4, .15]),
    'cel': ([1, 2.0, 4.0, 7.1], [1, .4, .2, .1], [1, .5, .3, .15]),
    'marim': ([1, 3.9, 9.2], [1, .45, .12], [1, .22, .07]),
    'pizz': ([1, 2, 3], [1, .5, .25], [1, .5, .3]),
    'coin': ([1, 2.76, 5.4], [1, .6, .35], [1, .7, .5]),
}
def struck(kind, f, d, tau=.3, g=1., att=.001):
    r, a, m = KINDS[kind]; t = tt(d)
    y = sum(ai * sin(f * ri, t) * np.exp(-t / (tau * mi)) for ri, ai, mi in zip(r, a, m) if f * ri < 20000)
    return g * y * np.minimum(t / att, 1)
def env(t, a, r, d):
    return np.minimum(t / max(a, 1e-4), 1) * np.minimum((d - t) / max(r, 1e-4), 1)
def choir(freqs, d, vowel='ah', a=.3, r=.3, breath=.12, vib=5.2, g=1.):
    t = tt(d); y = 0
    for f in freqs:
        for dt in (-.004, 0, .004):
            y = y + saw(f * (1 + dt) * (1 + .005 * np.sin(2 * np.pi * vib * t + R.uniform(0, 6.3))), t, 14)
    form = {'ah': [(750, 1.), (1200, .6), (2600, .2)], 'oh': [(450, 1.), (800, .5), (2500, .1)], 'oo': [(300, 1.), (870, .4)]}[vowel]
    v = sum(gi * filt(y, 'bandpass', (fc * .85, fc * 1.15)) for fc, gi in form) + .5 * filt(y, 'lowpass', 500)
    v = v + breath * filt(nz(d), 'bandpass', (800, 3500)) * np.max(np.abs(v)) * .3
    return g * v * env(t, a, r, d)
def brass(f, d, a=.15, r=.1, lp=2500, g=1.):
    t = tt(d); y = filt(saw(f * (1 + .003 * np.sin(2 * np.pi * 5.5 * t)), t, 24), 'lowpass', lp)
    return g * y * env(t, a, r, d)
def reed(f, d, a=.1, r=.1, lp=1100, g=1.):
    t = tt(d); p = ph(f * (1 + .004 * np.sin(2 * np.pi * 5 * t)), t)
    y = filt(sum(np.sin(k * p) / k for k in (1, 3, 5, 7, 9, 11)) + .4 * np.sin(2 * p), 'lowpass', lp)
    return g * y * env(t, a, r, d)
def sub(f0, f1, d, tau, g=1.):
    t = tt(d); f = f1 + (f0 - f1) * np.exp(-t / .15)
    return g * sin(f, t) * np.exp(-t / tau) * np.minimum(t / .003, 1)
def burst(d, lo, hi, tau, g=1.):
    t = tt(d); return g * filt(nz(d), 'bandpass', (lo, hi)) * np.exp(-t / tau) * np.minimum(t / .0015, 1)
def drum(f=130, d=.2, g=1.):
    t = tt(d); fr = f * (.6 + .4 * np.exp(-t / .03))
    return g * (sin(fr, t) * np.exp(-t / .07) + .3 * burst(d, 800, 3000, .01))
def jingle(g=1., hi=1.):
    o = out(.25)
    for _ in range(6): add(o, struck('glass', R.uniform(3500, 8000) * hi, .12, .05, R.uniform(.4, 1)), R.uniform(0, .05), R.uniform(-.6, .6))
    return o * g
def laugh(d, f0=140, shift=.7, pulses=6, g=1.):
    t = tt(d); y = np.zeros(len(t)); step = (d - .04) / pulses; pl = step * .6
    for i in range(pulses):
        tp = tt(pl); f = f0 * (1.3 - .5 * i / pulses) * (1 + .12 * np.exp(-tp * 40))
        v = saw(f, tp, 16) * np.sin(np.pi * tp / pl) ** 1.3 * (1 - .35 * i / pulses)
        s = int((.02 + i * step) * SR); e = min(len(y), s + len(v)); y[s:e] += v[:e - s]
    form = sum(gi * filt(y, 'bandpass', (fc * shift * .85, fc * shift * 1.2)) for fc, gi in ((800, 1), (1300, .6), (2800, .2)))
    wheeze = .15 * filt(nz(d), 'bandpass', (1500 * shift, 4000 * shift)) * (np.sin(2 * np.pi * (pulses / d) * t) > 0)
    return g * (form + wheeze)
def slide(f0, f1, d, kind='kazoo', g=1., a=.02, r=.04, wah=0.):
    t = tt(d); f = f0 * (f1 / f0) ** (t / d); y = saw(f, t, 20)
    if kind == 'kazoo': y = filt(y, 'bandpass', (700, 2600)) * (1 + .4 * np.sin(2 * np.pi * 110 * t))
    else:
        c = 900 * (1 + .5 * np.sin(2 * np.pi * wah * t)) if wah else 900 + 0 * t
        y = sweep_sos(y, 'bandpass', 500, 1800, .5) if not wah else sum(w * filt(y, 'bandpass', (fc * .7, fc * 1.3)) for w, fc in ((.5, 600), (.5, 1500))) * (1 + .5 * np.sin(2 * np.pi * wah * t))
    return g * y * env(t, a, r, d)
def pad_lp(x, f0, f1): return sweep_sos(x, 'lowpass', f0, f1)
def clatter(o, n, t0, t1, decay=1.6, g=.6, flo=1200, fhi=3200, kind='coin', pspread=.9, tau=.04, dur=.1):
    for _ in range(n):
        st = t0 + (t1 - t0) * R.random() ** decay; gg = g * R.uniform(.4, 1) * (1 - .55 * (st - t0) / max(t1 - t0, 1e-3))
        add(o, struck(kind, R.uniform(flo, fhi), dur, tau, gg), st, R.uniform(-pspread, pspread))
def sparse(o, times, kind, f_choices, d, tau, g=1., p=.7):
    for st in times: add(o, struck(kind, R.choice(f_choices), d, tau, g * R.uniform(.5, 1)), st, R.uniform(-p, p))
def floor_tone(d, lo, hi, lowrumble=0):
    y = np.stack([filt(nz(d), 'bandpass', (lo, hi)) for _ in range(2)], 1)
    if lowrumble: y += lowrumble * np.stack([filt(nz(d), 'lowpass', 120) for _ in range(2)], 1)
    return y
def loop(gen, d, xf=.5):
    """seamless loop: render d+xf, fold the tail over the head with an equal-power crossfade"""
    x = gen(d + xf); N = n_(d); X = n_(xf); y = x[:N].copy(); u = np.linspace(0, np.pi / 2, X)[:, None]
    y[:X] = x[:X] * np.sin(u) + x[N:N + X] * np.cos(u); return y
def riffle(o, at, ln, r0, r1, g=.5):
    t = at
    while t < at + ln:
        add(o, burst(.012, 1800, 7000, .003, g * R.uniform(.5, 1)), t, R.uniform(-.4, .4)); t += r0 + (r1 - r0) * (t - at) / ln
def run(o, at, ln, r0, r1, f=130, g=.6, grow=True):
    t = at
    while t < at + ln:
        k = (t - at) / ln; add(o, drum(f * (1 + .1 * R.random()), .12, g * (.3 + .7 * k if grow else 1)), t, R.uniform(-.2, .2)); t += r0 + (r1 - r0) * k
def finish(x, d, peak=.891, fi=.01, fo=.01, loopy=False, tail_gap=0.):
    x = np.asarray(x, float); n = n_(d)
    x = x[:n] if len(x) >= n else np.vstack([x, np.zeros((n - len(x), 2))])
    x = x - x.mean(0)
    if tail_gap: x[n - n_(tail_gap):] = 0
    if not loopy:
        a, b = n_(fi), n_(fo); x[:a] *= np.linspace(0, 1, a)[:, None]; x[n - b:] *= np.linspace(1, 0, b)[:, None]
        if tail_gap: x[n - n_(tail_gap):] = 0
    return x / max(np.abs(x).max(), 1e-9) * peak

# ------------------------------------------------------------------ boss palettes: chords
CH = {'M03': ['D2', 'A2', 'D3', 'F3', 'A3'], 'M04': ['F4', 'A4', 'C5', 'E5'], 'M05': ['A1', 'E2', 'A2', 'C3', 'E3']}

def pad(b, d, g=1.):
    """sustained boss pad, used by hold_bed / tail_close / reduced pad"""
    o = out(d); n = [hz(x) for x in CH[b]]
    if b == 'M03': add(o, choir(n[2:], d, 'ah', .5, .5, g=.8) + choir(n[:2], d, 'oh', .5, .5, g=.7), 0, 0)
    if b == 'M04':
        t = tt(d); add(o, sum(sin(f * 2, t) for f in n[:3]) * .12 * env(t, .4, .4, d), 0, 0)
        for i in range(int(d / .2)): add(o, struck('cel', hz(['F5', 'A5', 'C6', 'E6', 'G5'][i % 5]), .6, .35, .5), i * .2, R.uniform(-.5, .5))
    if b == 'M05':
        add(o, brass(n[0], d, .4, .4, 500, 1.1) + reed(n[2], d, .4, .4, 1100, .7) + reed(n[3], d, .4, .4, 1100, .4) + reed(n[4], d, .4, .4, 1100, .4), 0, 0)
        for i in range(int(d / .3)): add(o, struck('marim', hz(['A4', 'C5', 'E5', 'A5'][i % 4]), .25, .15, .5 * (1 - .6 * i * .3 / d)), i * .3, R.uniform(-.5, .5))
    return o * g

# ------------------------------------------------------------------ shared cue shapes
def c_silence(b, d, s0):
    y = {'M03': floor_tone(d, 200, 4500), 'M04': floor_tone(d, 300, 6000), 'M05': floor_tone(d, 120, 2500, .6)}[b]
    return y
def c_suckback(b, d, s0):
    m = d - .02; t = tt(m); x = whoosh(m, 500, 6500, .4, 1.0) if b != 'M04' else pan(filt(nz(m), 'highpass', 3500), 0)
    if b == 'M05':
        o = out(m)
        for i in range(14): add(o, struck('coin', R.uniform(2000, 4500), .04, .02, R.uniform(.4, 1)), m * R.random(), R.uniform(-.7, .7))
        x = x * .5 + o
    return rev(x * ((t / m) ** 2.2)[:, None], .15, .25)
def c_tail(b, d, s0):
    o = out(d + .6); add(o, pad(b, d + .6, .9), 0, 0); o = pad_lp(o, 3500, 300)[:n_(d)]
    last = {'M03': ('bell', 'D6'), 'M04': ('mbox', 'F6'), 'M05': ('marim', 'A5')}[b]
    if b == 'M04':
        for tm in (.1, .17): add(o, jingle(.5), tm, 0)
        for i, tm in enumerate((.0, .12, .28)): add(o, struck('mbox', hz(['C6', 'A5', 'F5'][i]), .3, .2, .6), tm, 0)
    else: add(o, struck(last[0], hz(last[1]), d, .22, .5), .02, .2)
    return rev(o, .35, .2)
def c_restore(b, d, s0):
    o = out(d)
    if b == 'M03': add(o, burst(.06, 2000, 8000, .015, .5), .02, 0)
    if b == 'M04': add(o, struck('bell', hz('F6'), .3, .12, .5), 0, 0)
    if b == 'M05': add(o, struck('coin', 2300, .15, .03, .8), 0, 0)
    return o
def c_rise_whoosh(b, d, s0):
    o = whoosh(d, 300, 8000, .35, 1.8); t = tt(d); sw = (t / d) ** 2
    if b == 'M03': o += pan(sin(40 + 70 * (t / d) ** 2, t) * sw * .7, 0)
    if b == 'M04': run(o, 0, d, .03, .012, 700, .15, True)
    if b == 'M05':
        run(o, 0, d, .09, .025, 120, .7); clatter(o, 14, .3, d - .05, .8, .2, 2200, 4200, 'coin', .7, .03, .06)
    return o
def c_floor_fix(x): return x

# ------------------------------------------------------------------ per-boss cues
def M03(k, d, s0):
    o = out(d); t = tt(d)
    if k == 'sting':
        org = sum(sum(np.sin(j * ph(f, t)) / j ** 1.2 for j in (1, 2, 3, 4, 6)) for f in (hz('D2'), hz('A2'), hz('D3'), hz('E3')))
        add(o, org * (t / d) ** 1.4 * .4, 0, 0); add(o, brass(hz('D2'), d, .5, .05, 900, .8), 0, 0)
        cym = filt(nz(.25), 'highpass', 3000) * (np.arange(n_(.25)) / n_(.25)) ** 2 * .12; add(o, cym, 0, 0)
        add(o, struck('bell', hz('D5'), .35, .4, .5), .25, .3); return rev(o, .5, .35)
    if k == 'gather_bed':
        add(o, choir([hz('D3'), hz('A3')], d, 'oh', .5, .3, .35, g=.7) + .5 * air(d, 150, 900) * (1 - .3 * np.cos(2 * np.pi * 1.4 * t / d)), 0, 0)
        for i in range(6): add(o, struck('glass', hz(['A5', 'D6', 'F6'][i % 3]), .5, .3, .15 + .12 * i), .1 + i * .25, (-.7 + .28 * i))
        return rev(o, .6, .25)
    if k == 'gather_tick': sparse(o, np.sort(R.uniform(0, d - .1, 9)), 'glass', [3000, 3600, 4200, 2500], .15, .05, .6); return rev(o, .4, .3)
    if k == 'gather_whoosh':
        for i, p in enumerate((-.9, .9, -.5, .5)): add(o, filt(whoosh(.45, 2500, 700, .6, 1.0, p), 'lowpass', 4000), .1 + .3 * i, 0, .8)
        return o
    if k == 'edge_smoke':
        def g(D):
            tt_ = tt(D); a = np.stack([filt(nz(D), 'lowpass', 300) * (1 + .5 * np.sin(2 * np.pi * (4 / d) * tt_ + c)) + .4 * air(D, 300, 1200) * (1 + .6 * np.sin(2 * np.pi * (7 / d) * tt_ + 2 * c)) for c in (0, 1.3)], 1)
            return a
        return loop(g, d)
    if k == 'riser':
        m = d; f = np.where(t < m / 2, hz('D3') * (1.5) ** (t / (m / 2)), hz('A3') * 2 ** (t / (m / 2) - 1) * 1.0)
        x = filt(saw(f, t, 14), 'lowpass', 3000) * (t / m) ** 2 + .6 * sin(35 + 35 * t / m, t) * (t / m) ** 2
        add(o, x, 0, 0); add(o, whoosh(d, 400, 9000, .4, 2.0), 0, 0, .5); return rev(o, .3, .2)
    if k == 'boss_enter':
        add(o, filt(nz(d), 'bandpass', (80, 150)) * np.sin(np.pi * t / d) * 2 + sin(80, t) * np.exp(-t / .15) * .6, 0, 0)
        add(o, struck('gong', hz('D2') * 1.0, d, .3, 1.2) + struck('gong', hz('D2') * 1.012, d, .3, .8), 0, 0); add(o, brass(hz('D2'), d, .01, .1, 1200, .9), 0, 0)
        add(o, choir([hz('D3'), hz('Eb3')], d, 'oh', .03, .1, g=.7), 0, 0); return rev(o, .3, .2)
    if k == 'boss_hold':
        add(o, choir([hz('D3'), hz('F3'), hz('A3')], d, 'ah', .3, .3, g=.8) + choir([hz('D2'), hz('A2')], d, 'oh', .3, .3, g=.6) + brass(hz('D2'), d, .5, .3, 900, .6), 0, 0)
        add(o, struck('glass', hz('A5'), .6, .4, .5), .05, .2); return rev(o, .6, .3)
    if k == 'boss_spark':
        sparse(o, np.sort(R.uniform(0, d - .15, 4)), 'glass', [2800, 3400, 4200], .2, .07, .7); sparse(o, np.sort(R.uniform(0, d - .1, 3)), 'bell', [4000, 5200], .15, .05, .5); return rev(o, .4, .25)
    if k == 'boss_dim':
        f = hz('A3') * .6666 ** (np.minimum(t / (d * .6), 1)); x = choir([hz('A3')], d, 'oh', .02, .3, .2, g=.5)
        x = sweep_sos(x, 'lowpass', 3000, 400) * (1 - t / d); add(o, x, 0, 0); add(o, air(d, 200, 1200) * .5 * np.sin(np.pi * t / d) , 0, 0, .5); return rev(o, .4, .3)
    if k == 'rise_whoosh': return c_rise_whoosh('M03', d, s0)
    if k == 'rise_pulse':
        x = (sin(110, t) + .6 * sin(165, t) + .2 * sin(112, t)) * (t / d) ** 1.5; add(o, filt(x, 'lowpass', 600), 0, 0); return o
    if k == 'silence': return c_silence('M03', d, s0)
    if k == 'suckback': return c_suckback('M03', d, s0)
    if k == 'reveal_spray':
        clatter(o, 26, 0, d - .15, 1.4, .8, 1800, 5200, 'glass', .95, .1, .4); clatter(o, 30, 0, d - .1, 1.2, .5, 300, 1400, 'coin', .9, .02, .06); return rev(o, .5, .3)
    if k == 'reveal_chime':
        add(o, struck('bowl', hz('D5'), d, .5, 1.) + struck('bowl', hz('D5') * 1.004, d, .5, .6), 0, 0); return rev(o, .5, .3)
    if k == 'reveal_hit':
        add(o, sub(70, 42, 1.0, .35, 1.3), 0, 0); add(o, struck('gong', hz('D2'), d, .45, 1.) + struck('gong', hz('D2') * 1.014, d, .45, .7), 0, 0)
        add(o, brass(hz('D2'), .6, .005, .3, 1500, .8), 0, 0); add(o, burst(1.0, 3000, 12000, .3, .9), 0, 0, 1); clatter(o, 18, 0, .5, 1.3, .5, 2500, 6000, 'glass', .9, .1, .3)
        add(o, burst(.05, 300, 3000, .01, 1.2), 0, 0); return rev(o, .6, .15)
    if k == 'dissolve':
        add(o, choir([hz('A3'), hz('F3')], d, 'oh', .02, .3, g=.7) * 1, 0, 0)
        x = sweep_sos(o, 'lowpass', 3500, 500); return rev(x + pan(air(d, 200, 2500) * .3 * np.sin(np.pi * t / d), 0), .4, .25)
    if k == 'hold_motes': sparse(o, [.1, .6, 1.1, 1.5], 'glass', [2800, 3500, 4200], .4, .18, .7); return rev(o, .7, .4)
    if k == 'hold_bed':
        add(o, pad('M03', d, .9), 0, 0); sparse(o, [.3, 1.0, 1.6], 'bell', [hz('A5'), hz('D6'), hz('F5')], .6, .3, .3); return rev(o, .6, .3)
    if k == 'tail_close': return c_tail('M03', d, s0)
    if k == 'fade_whoosh':
        add(o, whoosh(d, 6000, 500, .5, .8) * .8, 0, 0); add(o, choir([hz('D3')], d, 'oh', .05, .1, .3, g=.2), 0, 0); return o
    if k == 'restore': return c_restore('M03', d, s0)

def M04(k, d, s0):
    o = out(d); t = tt(d)
    if k == 'sting':
        for i, nm in enumerate(('F4', 'A4', 'C5')): add(o, struck('pizz', hz(nm), .25, .12, 1.0), i * .08, (i - 1) * .4)
        add(o, struck('bell', hz('F5'), .35, .25, .8), .25, 0); riffle(o, .3, .25, .02, .006, .7); return rev(o, .3, .2)
    if k == 'gather_bed':
        for i, nm in enumerate(('F5', 'A5', 'C6', 'E6')): add(o, struck('mbox', hz(nm), .5, .3, .6), i * .35, (i - 1.5) * .3)
        for i in range(5): add(o, jingle(.4), i * .3, R.uniform(-.7, .7))
        add(o, filt(nz(d), 'highpass', 4500) * (R.random(n_(d)) > .985) * .8, 0, 0, .5); return rev(o, .35, .2)
    if k == 'gather_tick':
        for i, st in enumerate(np.sort(R.uniform(0, d - .12, 9))): add(o, struck('bell', R.choice([hz('F6'), hz('A6'), hz('C7'), hz('E6')]), .15, .08, .5), st, -.8 if i % 2 else .8)
        return rev(o, .3, .2)
    if k == 'gather_whoosh':
        for i in range(6): add(o, filt(whoosh(.25, 1200, 3500, .4, 1.0, -.8 if i % 2 else .8), 'lowpass', 5000), .05 + .22 * i, 0, .7)
        return o
    if k == 'edge_smoke':
        def g(D):
            tt_ = tt(D); w = lambda c: air(D, 700, 5000) * (1 + .5 * np.sin(2 * np.pi * (5 / d) * tt_ + c))
            return np.stack([w(0) + .05 * filt(nz(D), 'highpass', 6000) * (1 + np.sin(2 * np.pi * (3 / d) * tt_)), w(1.7) + .05 * filt(nz(D), 'highpass', 6000) * (1 + np.sin(2 * np.pi * (3 / d) * tt_ + 1))], 1)
        return loop(g, d)
    if k == 'riser':
        m = d; f = hz('F4') * 4 ** (t / m); x = filt(saw(f, t, 12), 'lowpass', 5000) * (t / m) ** 1.5; add(o, x * .8, 0, 0)
        run(o, 0, m, .05, .015, 800, .15); add(o, filt(nz(m), 'highpass', 5000) * (t / m) ** 2 * .3 * (R.random(n_(m)) > .8), 0, 0); return rev(o, .25, .2)
    if k == 'boss_enter':
        add(o, slide(hz('C4'), hz('G4'), .17, 'kazoo', .8) , 0, 0); add(o, slide(hz('G4'), hz('C5'), .17, 'kazoo', .9), .18, 0); add(o, jingle(.7), .05, 0); return o
    if k == 'boss_hold':
        for i in range(int(d / .15)): add(o, struck('cel', hz(['F4', 'C5', 'A4', 'B4', 'F5', 'C5'][i % 6]), .4, .22, .8), i * .15, (i % 3 - 1) * .4)
        add(o, sum(sin(f, t) for f in (hz('F4'), hz('A4'), hz('B4'))) * .05 * env(t, .2, .3, d), 0, 0)
        tb = tt(.18); f = 700 * (1 + .6 * np.exp(-tb * 18) * np.cos(2 * np.pi * 14 * tb)); add(o, sin(f, tb) * np.exp(-tb / .08) * .7, .25, 0); return rev(o, .3, .2)
    if k == 'boss_spark':
        sparse(o, np.sort(R.uniform(0, d - .1, 5)), 'cel', [hz('F6'), hz('A6'), hz('C7'), hz('B6')], .15, .06, .7); sparse(o, np.sort(R.uniform(0, d - .1, 3)), 'glass', [3200, 4500], .1, .04, .4); return rev(o, .3, .2)
    if k == 'boss_dim':
        add(o, slide(800, 300, .18, 'kazoo', .8), 0, 0); x = jingle(.5) ; x = filt(x, 'lowpass', 3500); add(o, x, .1, 0); add(o, x, .24, 0, .5); return rev(o, .3, .2)
    if k == 'rise_whoosh': return c_rise_whoosh('M04', d, s0)
    if k == 'rise_pulse':
        notes = [hz(x) for x in ('F5', 'G5', 'A5', 'B5', 'C6', 'D6', 'E6', 'F6', 'G6', 'A6', 'B6', 'C7')]
        for i, f in enumerate(notes * 2): add(o, struck('bell', f, .4, .2, .25 + .5 * i / 24), i * .04, (i % 5 - 2) * .3)
        return rev(o, .4, .3)
    if k == 'silence': return c_silence('M04', d, s0)
    if k == 'suckback': return c_suckback('M04', d, s0)
    if k == 'reveal_spray':
        clatter(o, 22, 0, d - .1, 1.4, .8, 2500, 6500, 'glass', .95, .08, .3)
        for _ in range(5): add(o, jingle(.5), R.uniform(0, .7), R.uniform(-.9, .9))
        for _ in range(3): riffle(o, R.uniform(0, .6), .12, .012, .006, .4)
        return rev(o, .35, .25)
    if k == 'reveal_chime':
        run_ = [hz(x) for x in ('F5', 'A5', 'C6', 'F6', 'A6', 'C7', 'E7', 'F7')]
        for i, f in enumerate(run_): add(o, struck('bell', f, .5, .25 + (.45 if i == len(run_) - 1 else 0), 1 if i == len(run_) - 1 else .6), i * .075, (i - 3.5) * .15)
        return rev(o, .5, .3)
    if k == 'reveal_hit':
        add(o, burst(.03, 500, 9000, .008, 1.5), 0, 0); add(o, sub(130, 45, .3, .1, 1.0), 0, 0)
        add(o, filt(nz(.4), 'bandpass', (5000, 9500)) * np.exp(-tt(.4) / .15) * (1 + .6 * np.sin(2 * np.pi * 70 * tt(.4))) * .25, 0, 0, .6)
        add(o, filt(nz(d), 'highpass', 3500) * np.exp(-t / .3) * .3, 0, 0, 1)
        add(o, sum(brass(hz(x), .45, .008, .15, 3500, .5) for x in ('F3', 'A3', 'C4', 'F4')), 0, 0); return rev(o, .35, .15)
    if k == 'second_hit':
        tw = tt(.02); add(o, sin(3000 * np.exp(-tw / .004) + 400, tw) * .8, 0, 0)
        add(o, burst(.06, 2500, 14000, .012, 1.6), 0, 0, 1); add(o, filt(nz(.14), 'highpass', 4000) * np.exp(-tt(.14) / .04) * .8 * np.minimum((.14 - tt(.14)) / .02, 1), .005, 0, 1)
        add(o, struck('bell', hz('C7'), .6, .18, .9), .02, .5); return rev(o, .25, .2)
    if k == 'dissolve':
        add(o, slide(hz('A3'), hz('D3'), .45, 'trom', .9, .02, .1, 7), 0, 0); add(o, burst(.03, 300, 3000, .01, .6), .45, 0, 0); return rev(o, .25, .15)
    if k == 'hold_motes': sparse(o, [.1, .5, .9, 1.3, 1.55], 'cel', [hz('F6'), hz('A6'), hz('C7'), hz('G6')], .3, .15, .6); return rev(o, .6, .35)
    if k == 'hold_bed':
        add(o, pad('M04', d, .8), 0, 0); sparse(o, [.2, .7, 1.2], 'glass', [4000, 5200, 6300], .25, .1, .4)
        for i, st in enumerate([.3, .8, 1.5]): add(o, jingle(.4 - .1 * i), st, R.uniform(-.6, .6))
        return rev(o, .5, .3)
    if k == 'tail_close': return c_tail('M04', d, s0)
    if k == 'fade_whoosh':
        add(o, whoosh(d - .1, 5000, 700, .5, .7) * .5, 0, 0); tw = tt(.015); add(o, burst(.1, 1500, 12000, .02, 1.4), .24, 0); add(o, sin(2500 * np.exp(-tw / .004) + 300, tw) * .6, .24, 0); return o
    if k == 'restore': return c_restore('M04', d, s0)

def M05(k, d, s0):
    o = out(d); t = tt(d)
    if k == 'sting':
        add(o, brass(hz('A1'), .32, .06, .04, 700, 1.0) + reed(hz('A1'), .32, .06, .04, 700, .6), 0, 0); add(o, brass(hz('C2'), .3, .06, .1, 800, 1.0) + reed(hz('C2'), .3, .06, .1, 800, .6), .3, 0)
        clatter(o, 9, .05, .2, 1.0, .5, 1800, 3500, 'coin', .6, .03, .08); add(o, struck('gong', hz('A2'), .35, .3, .5), .25, 0); return rev(o, .35, .2)
    if k == 'gather_bed':
        for st in (0, .667, 1.333): add(o, drum(125, .2, .9), st, 0); add(o, drum(105, .15, .45), st + .16, 0)
        for i in range(9): add(o, struck('coin', R.uniform(1600, 3200), .1, .03, R.uniform(.2, .5)), .05 + i * .15 + R.uniform(0, .05), R.uniform(-.7, .7))
        add(o, sin(hz('A5'), t) * .05 * env(t, .3, .2, d) + air(d, 2000, 4500) * .06, 0, 0); return rev(o, .3, .2)
    if k == 'gather_tick': sparse(o, np.sort(R.uniform(0, d - .08, 10)), 'coin', [2400, 3000, 3600], .06, .02, .4); return rev(o, .25, .2)
    if k == 'gather_whoosh':
        for i, p in enumerate((-.9, .9, -.5, .5)): add(o, filt(whoosh(.45, 3000, 800, .5, 1.0, p), 'lowpass', 5000) + .3 * pan(air(.45, 2000, 3500) * np.sin(np.pi * tt(.45) / .45), p), .1 + .3 * i, 0, .8)
        return o
    if k == 'edge_smoke':
        def g(D):
            tt_ = tt(D); a = [filt(nz(D), 'lowpass', 400) * (1 + .6 * np.sin(2 * np.pi * (3 / d) * tt_ + c)) for c in (0, 1.1)]
            for c in range(2):
                for cs in ((.18, 520), (.52, 430), (.83, 600)):
                    s = int(cs[0] * D * SR); tc = tt(.35); a[c][s:s + len(tc)] += .15 * sin(cs[1] * (1 + .3 * tc / .35), tc) * np.sin(np.pi * tc / .35)
            return np.stack(a, 1)
        return loop(g, d)
    if k == 'riser':
        m = d; run(o, 0, m, .1, .025, 120, .8); add(o, brass(hz('A1'), m, .55, .02, 900, 1.0) * (t / m) ** 1.5, 0, 0)
        for i, nm in enumerate(('A4', 'C5', 'D5', 'E5', 'G5', 'A5')): add(o, struck('marim', hz(nm), .15, .1, .6), .12 + i * .06, (i - 2.5) * .25)
        add(o, choir([hz('A5')], m, 'ah', .3, .02, .1, g=.12) , 0, 0); clatter(o, 24, 0, m - .02, .5, .35, 1800, 3500, 'coin', .7, .03, .08); return rev(o, .25, .15)
    if k == 'boss_enter':
        add(o, laugh(d, 140, .7, 5, 1.0), 0, 0); add(o, reed(hz('A2'), d, .03, .1, 1000, .8), 0, 0); return rev(o, .2, .15)
    if k == 'boss_hold':
        add(o, pad('M05', d, .9), 0, 0); add(o, struck('glass', hz('A6'), .25, .12, .6), .05, .3); return rev(o, .4, .2)
    if k == 'boss_spark':
        sparse(o, np.sort(R.uniform(0, d - .08, 6)), 'coin', [3200, 4200], .08, .03, .5); sparse(o, np.sort(R.uniform(0, d - .15, 3)), 'marim', [hz('A5'), hz('C6'), hz('E6')], .15, .1, .6); return rev(o, .3, .2)
    if k == 'boss_dim':
        x = laugh(.4, 140, .7, 4, 1.0) ; fall = sweep_sos(x, 'lowpass', 3000, 400); add(o, fall, 0, 0)
        add(o, filt(nz(.2), 'bandpass', (1500, 3500)) * np.sin(np.pi * tt(.2) / .2) * .3, .3, 0)
        clatter(o, 8, .2, .55, 1.0, .35, 800, 1800, 'coin', .5, .03, .06); return rev(o, .25, .15)
    if k == 'rise_whoosh': return c_rise_whoosh('M05', d, s0)
    if k == 'rise_pulse':
        add(o, filt(sin(110, t) + .5 * sin(220, t) + .15 * sin(111, t), 'lowpass', 700) * env(t, .5, .2, d), 0, 0)
        for st in (.2, .5, .8): add(o, struck('coin', R.uniform(1800, 2800), .3, .1, .3), st, R.uniform(-.5, .5))
        return rev(o, .3, .2)
    if k == 'silence': return c_silence('M05', d, s0)
    if k == 'suckback': return c_suckback('M05', d, s0)
    if k == 'reveal_spray': clatter(o, 70, 0, d - .15, 1.5, .9, 1400, 3800, 'coin', .95, .045, .1); return rev(o, .3, .2)
    if k == 'reveal_chime': add(o, struck('bell', hz('A6'), d, .5, 1.) + struck('coin', 2400, d, .35, .6) + struck('bell', hz('A6') * 1.005, d, .5, .5), 0, 0); return rev(o, .4, .25)
    if k == 'reveal_hit':
        add(o, sub(70, 40, .9, .3, 1.2), 0, 0); clatter(o, 90, 0, .9, 1.3, .8, 1300, 4000, 'coin', .95, .05, .1)
        add(o, struck('bell', hz('A4'), d, .5, 1.) + struck('bell', hz('A5'), d, .4, .5), 0, 0)
        add(o, sum(brass(hz(x), .4, .006, .12, 3500, .5) for x in ('A3', 'C#4', 'E4', 'A4')), 0, 0)
        add(o, whoosh(.6, 2000, 11000, .4, .7) * .6, .0, 0, 1); sparse(o, [.05, .12, .2, .28], 'glass', [4000, 5200, 6500], .2, .08, .35); return rev(o, .4, .15)
    if k == 'dissolve':
        x = laugh(.4, 140, .7, 5, 1.0)[::-1]; add(o, np.stack([x, x], 1), 0, 0); add(o, slide(hz('A3'), hz('D3'), .35, 'trom', .6, .02, .1, 0), .15, 0); return rev(o, .25, .15)
    if k == 'hold_motes':
        for st in (.15, .6, 1.0, 1.4):
            f = R.uniform(2000, 3000); add(o, struck('coin', f, .2, .06, .6), st, R.uniform(-.6, .6)); add(o, struck('coin', f * 1.1, .12, .04, .3), st + .07, R.uniform(-.6, .6)); add(o, struck('coin', f * .9, .1, .04, .2), st + .12, R.uniform(-.6, .6))
        return rev(o, .4, .25)
    if k == 'hold_bed':
        add(o, pad('M05', d, .9), 0, 0); add(o, air(d, 1500, 4000) * .05 * np.sin(np.pi * t / d), 0, 0); return rev(o, .5, .25)
    if k == 'tail_close': return c_tail('M05', d, s0)
    if k == 'fade_whoosh':
        add(o, whoosh(d - .1, 5000, 600, .5, .8) * .5, 0, 0); add(o, struck('bell', hz('A6'), .15, .08, .25), .22, 0); add(o, struck('coin', 3000, .12, .05, .3), .27, 0); return o
    if k == 'restore': return c_restore('M05', d, s0)

BOSS = {'M03': M03, 'M04': M04, 'M05': M05}

def render(b, c):
    global R
    R = np.random.default_rng(zlib.crc32(c['id'].encode()))
    d = round(c['end_s'] - c['start_s'], 3); k = c['key']
    x = BOSS[b](k, d, c['start_s'])
    if k == 'edge_smoke': return finish(x, d, loopy=True)
    if k == 'riser': return finish(x, d, tail_gap=.02)
    if k == 'suckback': return finish(x, d, tail_gap=.02)
    return finish(x, d, peak=.708 if k == 'reveal_hit' else .891)

def main():
    cues = json.load(open(os.path.join(CS, 'audio_cues.json'), encoding='utf-8'))
    wav = os.path.join(CS, 'audio'); ogg = os.path.join(wav, 'ogg'); os.makedirs(ogg, exist_ok=True)
    man = []; print(f'{"file":44}{"dur":>6}{"peak dB":>8}{"start":>8}{"end":>8}{"cent Hz":>9}')
    for b, v in cues['bosses'].items():
        items = [(c, render(b, c)) for c in v['cues']]
        items.append((dict(v['reduced_cues'][0], file=f'CS_{b}_R01_ReducedSting.wav'), items[0][1]))
        r2 = dict(v['reduced_cues'][1], file=f'CS_{b}_R02_ReducedPad.wav', key='reduced_pad')
        global R; R = np.random.default_rng(zlib.crc32(r2['id'].encode())); y = BOSS[b]('hold_bed', 2.0, .6)
        a = n_(.4); y = finish(y, 2.0); y[-a:] *= np.linspace(1, 0, a)[:, None]; items.append((r2, y))
        for c, y in items:
            fn = c['file']; sf.write(os.path.join(wav, fn), y, SR, subtype='PCM_24')
            sf.write(os.path.join(ogg, fn[:-4] + '.ogg'), y.astype(np.float32), SR, format='OGG', subtype='VORBIS')
            m = y.mean(1); sp = np.abs(np.fft.rfft(m)); fr = np.fft.rfftfreq(len(m), 1 / SR)
            print(f'{fn:44}{len(y)/SR:6.2f}{20*np.log10(np.abs(y).max()):8.1f}{abs(y[0]).max():8.4f}{abs(y[-1]).max():8.4f}{(sp*fr).sum()/max(sp.sum(),1e-9):9.0f}')
            man.append(dict(id=c['id'], file=fn, ogg='ogg/' + fn[:-4] + '.ogg', start_s=c['start_s'], dur_s=round(len(y) / SR, 3), volume=round(10 ** (c['gain_db'] / 20), 4), gain_db=c['gain_db'], bus=c['bus'], loop=bool(c.get('loop'))))
    json.dump(man, open(os.path.join(wav, 'manifest.json'), 'w'), indent=1)

if __name__ == '__main__': main()
