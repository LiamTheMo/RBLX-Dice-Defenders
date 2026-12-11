"""Boss-die drop cutscene sound effects v2 (M03 Cursed King, M04 Court Jester, M05 Goblin King), synthesised from the owner's
full audio direction (voices, layered beats, long reveal tails). Reads audio_cues.json (key, file, start/end, gain) in the cutscene
reference folder and writes into a NEW folder <cutscene>/audio_v2/: OGG 44.1 kHz (mono for placed point cues, stereo for beds and
tails) named CS_M0x_NN_Name.ogg as in audio/, 24-bit WAV masters in audio_v2/wav/, voice stems in audio_v2/voices/, manifest.json.
Masters are peak-normalised to -1 dBFS; the cue gain_db is NOT baked in (volume = 10^(gain_db/20), see manifest.json).
Some cues are longer than their v1 length so reverb tails fit (manifest dur_s). Usage: python tools/make_cutscene_sfx.py [cutscene_dir]"""
import json, os, sys, zlib
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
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
    x = gen(d + xf); N = n_(d); X = n_(xf); y = x[:N].copy(); u = np.linspace(0, np.pi / 2, X); u = u[:, None] if x.ndim == 2 else u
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

# ------------------------------------------------------------------ voices (formant synthesis, pitched low = bigger)
FORM = {'a': (730, 1090, 2440), 'o': (570, 840, 2410), 'u': (300, 870, 2240), 'i': (270, 2290, 3010), 'e': (530, 1840, 2480)}
def mput(o, x, at):
    i = int(round(at * SR))
    if i >= len(o): return
    j = min(len(o), i + len(x)); o[i:j] += x[:j - i]
def st(x): return np.stack([x, x], 1)
def mix(*xs):
    o = np.zeros(max(len(x) for x in xs))
    for x in xs: o[:len(x)] += x
    return o
def mono(x): return x.mean(1) if x.ndim == 2 else x
def rs(x, r): return np.interp(np.arange(0, len(x) - 1, r), np.arange(len(x)), x)   # r<1: slower and lower
def vox(d, f0, vow, shift=1., growl=0., breath=.1, vib=0., rasp=0., g=1., a=.01, r=.03):
    """glottal saw through moving vowel formants; f0 = Hz or keypoints, vow = vowel sequence, shift < 1 = bigger throat"""
    t = tt(d); n = len(t)
    f = np.full(n, float(f0)) if np.isscalar(f0) else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(f0)), f0)
    f = f * (1 + vib * np.sin(2 * np.pi * 5.5 * t) + .006 * filt(R.standard_normal(n), 'lowpass', 40))
    src = saw(f, t, 30)
    if growl: src = src * (1 + growl * np.sin(2 * np.pi * 45 * t)) / (1 + growl)
    x = src + breath * .6 * R.standard_normal(n) + rasp * .5 * filt(R.standard_normal(n), 'lowpass', 5000)
    K = len(vow); idx = np.linspace(0, 1, n); y = 0
    for i, v in enumerate(vow):
        w = np.ones(n) if K == 1 else np.maximum(0, 1 - abs(idx - i / (K - 1)) * (K - 1))
        y = y + w * sum(am * filt(x, 'bandpass', (fc * shift * .9, fc * shift * 1.12)) for fc, am in zip(FORM[v], (1, .6, .3)))
    y = y + .3 * filt(src, 'lowpass', 400)
    return g * y * env(t, a, r, d)

def king_entry(d=.35):
    """deep supernatural bellow 'Ahhh-HAA' falling in pitch, 3 layered takes (octave down, detuned) + a choir note"""
    o = np.zeros(n_(d))
    for sc, g, gr in ((1, 1, .5), (.5, .8, .6), (1.012, .6, .4)):
        mput(o, vox(.17, [125 * sc, 100 * sc], ['o', 'a'], 1., gr, .08, .01, .1, g), 0)
        mput(o, vox(d - .15, [105 * sc, 68 * sc], ['a'], .9, .8, .5, 0, .5, g, .004, .05) * np.exp(-tt(d - .15) / .14), .15)
    mput(o, choir([hz('D3')], d, 'ah', .02, .1, g=.5), 0)
    return o
def king_idle(d=1.0):
    """slow heavy wet breath inside a helm with a faint metallic rasp (seamless loop, one cycle per d)"""
    def g(D):
        t = tt(D); c = (t % d) / d
        e = np.where(c < .35, np.sin(np.pi * c / .35) ** 2 * .45, np.sin(np.pi * np.clip((c - .35) / .65, 0, 1)) ** 1.4)
        x = filt(nz(D), 'bandpass', (250, 1800)) + 1.2 * filt(nz(D), 'bandpass', (620, 780))
        wet = filt(nz(D), 'lowpass', 600) * (R.random(len(t)) > .995) * 4
        rasp = (sin(1450, t) + .6 * sin(2210, t)) * .04 * filt(nz(D), 'lowpass', 60)
        return (x + wet + rasp) * e
    return loop(g, d)
def king_ghost(d=.6):
    o = np.zeros(n_(d))
    for sc, g in ((1, 1), (1.01, .6), (.5, .5)): mput(o, vox(d, [146.8 * sc, 98 * sc], ['o', 'u'], 1., .3, .25, .015, 0, g, .04, .3), 0)
    return o + .35 * filt(nz(d), 'bandpass', (200, 1500)) * np.sin(np.pi * tt(d) / d) ** 2 * (tt(d) / d)
def king_dissolve(d=.5): return rs(king_entry(), .72)[::-1][:n_(d)]

def jester_entry(d=.35):
    o = np.zeros(n_(d))
    for sc, g in ((1, 1), (1.025, .7)):
        for st_, f0, f1 in ((0, 200, 260), (.115, 260, 330), (.23, 330, 430)):
            mput(o, vox(.11, [f0 * sc, f1 * sc], ['u', 'o'], 1.05, 0, .35, .02, 0, g, .006, .02), st_)
    return o
def jester_chuckle(d=.55):
    o = np.zeros(n_(d))
    for st_ in (0, .16, .32): mput(o, vox(.1, [105, 95], ['e', 'a'], .95, .2, .5, 0, .2, 1, .004, .03), st_)
    mput(o, struck('bell', hz('F6'), d - .32, .2, .5), .32); return o
def jester_giggle(d=1.5):
    def g(D):
        o = np.zeros(n_(D))
        for k in range(int(D / .15)): mput(o, vox(.08, [440 + R.uniform(-30, 40), 520], ['i', 'e'], 1.1, 0, .3, .02, 0, R.uniform(.6, 1), .004, .02), k * .15)
        return o
    return loop(g, d)
def jester_ghost(d=.6):
    t = tt(.3); f = 1800 * (500 / 1800) ** (t / .3) * (1 + .03 * np.sin(2 * np.pi * 9 * t)); o = np.zeros(n_(d))
    mput(o, sin(f, t) * .6 * env(t, .01, .05, .3), 0)
    for st_, g in ((.3, .8), (.42, .5)): mput(o, vox(.09, [330, 300], ['i'], 1.1, 0, .4, .01, 0, g, .01, .04), st_)
    return o
def jester_ha(d=.15): return vox(d, [230, 200], ['a'], 1.05, .2, .6, 0, .3, 1, .003, .04) + burst(d, 800, 5000, .02, .8)
def jester_dissolve(d=.5):
    o = np.zeros(n_(d)); mput(o, slide(hz('A3'), hz('D3'), .4, 'trom', .9, .02, .1, 7), 0); mput(o, burst(.03, 300, 3000, .01, .6), .44)
    for k, g in enumerate((.5, .35, .2)): mput(o, vox(.09, [260 - 30 * k, 230 - 30 * k], ['a'], 1.1, 0, .4, 0, 0, g, .005, .03), .08 + .12 * k)
    return o

def goblin_entry(d=.35):
    o = np.zeros(n_(d))
    for sc, g in ((1, 1), (.5, .7)):
        mput(o, vox(.15, [85 * sc, 130 * sc], ['o', 'a'], .8, .9, .3, 0, .8, g, .005, .02), 0)
        mput(o, laugh(d - .15, 170 * sc, .75, 4, g * .9), .15)
    mput(o, filt(nz(.15), 'bandpass', (200, 1200)) * (1 + np.sin(2 * np.pi * 50 * tt(.15))) * .4, 0); return o
def goblin_idle(d=1.5):
    def g(D):
        t = tt(D); p = saw(55 * (1 + .01 * np.sin(2 * np.pi * 3 * t)), t, 20) * (1 + np.sin(2 * np.pi * 26 * t)) / 2
        y = filt(p, 'lowpass', 500) + .5 * filt(nz(D), 'bandpass', (150, 900)) * (1 + np.sin(2 * np.pi * 26 * t)) / 2
        for c in (1.0, 1.0 + d):
            if c < D - .13: mput(y, burst(.12, 500, 3000, .05, .8) * 2, c)
        return y
    return loop(g, d)
def goblin_mutter(scale=1., d=1.2):
    o = np.zeros(n_(d))
    for st_, du, vw, f in ((0, .26, ['u', 'a', 'i'], [95, 105]), (.34, .16, ['a', 'o'], [105, 90]), (.55, .3, ['u', 'a', 'i'], [100, 92])):
        mput(o, vox(du * scale, f, vw, .82, .4, .35, .01, .6, 1, .02, .05), st_ * scale)
    return o
def goblin_roar(d=1.3):
    o = out(d)
    for sc, g in ((1, 1), (.5, .6), (1.015, .7)): add(o, vox(d - .1, [120 * sc, 100 * sc, 88 * sc], ['a'], .85, .6, .35, .005, .6, g, .02, .5), 0, 0)
    for _ in range(8): add(o, vox(.8, R.uniform(150, 260), ['a'], R.uniform(.8, 1.2), .2, .4, .01, .3, R.uniform(.25, .5), .05, .4), .35 + R.uniform(0, .15), R.uniform(-.9, .9))
    return o
def goblin_dissolve(d=.5): return laugh(d, 170, .75, 5, 1.0)[::-1]

# ------------------------------------------------------------------ shared sound objects
def timp(f=90, d=.9, g=1.):
    t = tt(d); return g * (sin(f * (1 + .35 * np.exp(-t / .04)), t) * np.exp(-t / .28) + .3 * burst(d, 100, 900, .02))
def tom(f=65, d=.5, g=1.):
    t = tt(d); return g * (sin(f * (1 + .7 * np.exp(-t / .03)), t) * np.exp(-t / .15) * np.minimum(t / .002, 1) + .4 * burst(d, 300, 2500, .012))
def organ(freqs, d, a=.3, r=.3, g=1.):
    t = tt(d); y = sum(sum(w * np.sin(k * ph(f, t)) for k, w in ((1, 1), (2, .7), (3, .5), (4, .4), (6, .25), (8, .15))) for f in freqs)
    return g * y * (1 + .04 * np.sin(2 * np.pi * 5.5 * t)) * env(t, a, r, d) / max(len(freqs), 1)
def chain_clinks(o, t0, t1, n, p0, p1, g):
    for i in range(n):
        s = t0 + (t1 - t0) * (i + R.uniform(0, .6)) / n; p = p0 + (p1 - p0) * i / max(n - 1, 1)
        add(o, struck('coin', R.uniform(1500, 4000), .12, .05, g * R.uniform(.4, 1)), s, p); add(o, burst(.05, 300, 1500, .012, g * .5), s, p)
def crowd(d, n, flo, fhi, g=1.):
    o = out(d)
    for _ in range(n): add(o, vox(d * R.uniform(.6, 1), [(f := R.uniform(flo, fhi)), f * 1.1], [str(R.choice(['a', 'o', 'e']))], R.uniform(.9, 1.15), 0, .5, .01, .1, g * R.uniform(.5, 1), .1, .25), R.uniform(0, d * .2), R.uniform(-.9, .9))
    return o
def applause(d, g=1.):
    o = out(d)
    for _ in range(int(d * 260)): add(o, burst(.015, 1200, 5000, .004, g * R.uniform(.2, 1)), d * R.random() ** 1.7, R.uniform(-.9, .9))
    return o
def babble(d, n, g=1.):
    o = out(d)
    for _ in range(n): add(o, filt(laugh(.28, R.uniform(150, 230), R.uniform(1., 1.4), 3, g * R.uniform(.4, 1)), 'lowpass', 3500), R.uniform(0, d - .3), R.uniform(-1, 1))
    return o
def murmur(d, g=1.):
    t = tt(d); return np.stack([filt(nz(d), 'bandpass', (300, 2500)) * (1 + .7 * np.sin(2 * np.pi * R.uniform(3, 6) * t + R.uniform(0, 6))) * g for _ in range(2)], 1)

# ------------------------------------------------------------------ shared cue shapes (floors with their one 'alive' event)
def c_silence(b, d, s0):
    fl = {'M03': floor_tone(d, 200, 4500), 'M04': floor_tone(d, 300, 6000), 'M05': floor_tone(d, 120, 2500, .6)}[b]; p = np.abs(fl).max(); o = fl.copy()
    if b == 'M03': x = sub(75, 50, .25, .07, 1.0); add(o, x / np.abs(x).max() * 2.2 * p, .2, 0)             # one faint heartbeat thud at 5.0
    if b == 'M04':
        x = struck('mbox', hz('F5') * 2 ** (-30 / 1200), .5, .3, 1.); add(o, x / np.abs(x).max() * 2.0 * p, .25, 0)   # one faint flat note at 5.05
    if b == 'M05':                                                                                              # one coin drops at 5.05 and rolls
        for tm, g in ((0, 1), (.09, .6), (.16, .4), (.21, .3), (.25, .2), (.275, .15)):
            x = struck('coin', 2300 * R.uniform(.95, 1.05), .1, .03, 1.); add(o, x / np.abs(x).max() * 2.5 * p * g, .25 + tm, .3)
        add(o, filt(nz(.25), 'bandpass', (1500, 3500)) * np.sin(np.pi * tt(.25) / .25) * .6 * p, .27, .3)
    return o
def c_suckback(b, d, s0):
    m = d - .02; t = tt(m)
    if b == 'M03': x = pan(choir([hz('A3'), hz('D4')], m, 'ah', .14, .001, .6, g=1.) * (t / m) ** 2, 0) + .4 * whoosh(m, 500, 6500, .4, 1.0)
    elif b == 'M04': x = pan(filt(nz(m), 'highpass', 3500), 0)
    else:
        x = out(m)
        for i in range(14): add(x, struck('coin', R.uniform(2000, 4500), .04, .02, R.uniform(.4, 1)), m * R.random(), R.uniform(-.7, .7))
        x = x * 1 + .5 * whoosh(m, 500, 6500, .4, 1.0)
    return rev(x * ((t / m) ** 2.2)[:, None], .15, .25)
def c_tail(b, d, s0):
    o = out(d + .6); add(o, pad(b, d + .6, .9), 0, 0); o = pad_lp(o, 3500, 300)[:n_(d)]
    if b == 'M04':
        for tm in (.1, .17): add(o, jingle(.5), tm, 0)
        for i, tm in enumerate((.0, .12, .28)): add(o, struck('mbox', hz(['C6', 'A5', 'F5'][i]), .3, .2, .6), tm, 0)
    else: add(o, struck({'M03': 'bell', 'M05': 'marim'}[b], hz({'M03': 'D6', 'M05': 'A5'}[b]), d, .22, .5), .02, .2)
    return rev(o, .35, .2)
def c_restore(b, d, s0):
    o = out(d)
    if b == 'M03': add(o, burst(.06, 2000, 8000, .015, .5), .02, 0)
    if b == 'M04': add(o, struck('bell', hz('F6'), .3, .12, .5), 0, 0)
    if b == 'M05': add(o, struck('coin', 2300, .15, .03, .8), 0, 0)
    return o
def c_rise_base(b, d):
    o = whoosh(d, 300, 8000, .35, 1.8); t = tt(d)
    if b == 'M03': o += pan(sin(40 + 70 * (t / d) ** 2, t) * (t / d) ** 2 * .7, 0)
    return o

CH = {'M03': ['D2', 'A2', 'D3', 'F3', 'A3'], 'M04': ['F4', 'A4', 'C5', 'E5'], 'M05': ['A1', 'E2', 'A2', 'C3', 'E3']}
def pad(b, d, g=1.):
    o = out(d); n = [hz(x) for x in CH[b]]
    if b == 'M03': add(o, choir(n[2:], d, 'ah', .5, .5, g=.8) + choir(n[:2], d, 'oh', .5, .5, g=.7) + organ(n[:3], d, .5, .5, .5), 0, 0)
    if b == 'M04':
        t = tt(d); add(o, sum(sin(f * 2, t) for f in n[:3]) * .12 * env(t, .4, .4, d), 0, 0)
        for i in range(int(d / .2)): add(o, struck('cel', hz(['F5', 'A5', 'C6', 'E6', 'G5'][i % 5]), .6, .35, .5), i * .2, R.uniform(-.5, .5))
    if b == 'M05':
        add(o, brass(n[0], d, .4, .4, 500, 1.1) + reed(n[2], d, .4, .4, 1100, .7) + reed(n[3], d, .4, .4, 1100, .4) + reed(n[4], d, .4, .4, 1100, .4), 0, 0)
        for i in range(int(d / .3)): add(o, struck('marim', hz(['A4', 'C5', 'E5', 'A5'][i % 4]), .25, .15, .5 * (1 - .6 * i * .3 / d)), i * .3, R.uniform(-.5, .5))
    return o * g

# ------------------------------------------------------------------ per-boss cues
def M03(k, d, s0):
    o = out(d); t = tt(d)
    if k == 'sting':
        add(o, organ([hz('D2'), hz('A2'), hz('C#3')], 1.8, .45, 1.2, 1.6), 0, 0); add(o, brass(hz('D2'), .9, .45, .4, 900, .6), 0, 0)
        add(o, filt(nz(.25), 'highpass', 3000) * (np.arange(n_(.25)) / n_(.25)) ** 2 * .12, 0, 0)
        add(o, mix(struck('bell', hz('D4'), 3.2, 1.1, .8), struck('bell', hz('A4'), 2.5, .7, .3)), .25, .2); return rev(o, 3.0, .4)
    if k == 'gather_bed':
        for i, (tm, g) in enumerate(((.05, .3), (.5, .5), (.95, .8))): add(o, vox(.32, [220, 200], ['a'], 1., 0, 2.0, .01, 0, g, .12, .12), tm, (i - 1) * .3)
        add(o, air(d, 200, 1500) * .35 * np.sin(np.pi * t / d), 0, 0); chain_clinks(o, 0, .7, 6, -1, -.8, .4); chain_clinks(o, .7, 1.4, 6, .8, 1, .4)
        for i in range(6): add(o, struck('glass', hz(['A5', 'D6', 'F6'][i % 3]), .5, .3, .15 + .12 * i), .1 + i * .25, -.7 + .28 * i)
        add(o, timp(70, .9, 1.0), .3, 0); add(o, timp(70, .9, .8), 1.1, 0); return rev(o, .6, .25)
    if k == 'gather_tick': sparse(o, np.sort(R.uniform(0, d - .1, 9)), 'glass', [3000, 3600, 4200, 2500], .15, .05, .6); return rev(o, .4, .3)
    if k == 'gather_whoosh':
        for i, p in enumerate((-.9, .9, -.5, .5)): add(o, filt(whoosh(.45, 2500, 700, .6, 1.0, p), 'lowpass', 4000), .1 + .3 * i, 0, .8)
        return o
    if k == 'edge_smoke':
        def g(D):
            tt_ = tt(D); return np.stack([filt(nz(D), 'lowpass', 300) * (1 + .5 * np.sin(2 * np.pi * (4 / d) * tt_ + c)) + .4 * air(D, 300, 1200) * (1 + .6 * np.sin(2 * np.pi * (7 / d) * tt_ + 2 * c)) for c in (0, 1.3)], 1)
        return loop(g, d)
    if k == 'riser':
        m = d; f = np.where(t < m / 2, hz('D3') * 1.5 ** (t / (m / 2)), hz('A3') * 2 ** (t / (m / 2) - 1))
        sw = (t / m) ** 2; add(o, filt(saw(f, t, 14), 'lowpass', 3000) * sw + .6 * sin(35 + 35 * t / m, t) * sw, 0, 0)
        add(o, brass(hz('D2'), m, .55, .02, 1100, .7), 0, 0); add(o, whoosh(d, 400, 9000, .4, 2.0), 0, 0, .5)
        add(o, filt(nz(m), 'highpass', 4000) * sw * (1 + np.sin(2 * np.pi * 40 * t)) * .15, 0, 0)               # cymbal roll
        add(o, sin(2000 + 3000 * sw + 150 * np.sin(2 * np.pi * 220 * t), t) * sw * .18, 0, 0); return rev(o, .3, .2)  # bowed-metal screech
    if k == 'boss_enter':
        add(o, st(king_entry() * 1.3), 0, 0); add(o, struck('gong', hz('D2'), d, .8, 1.) + struck('gong', hz('D2') * 1.012, d, .8, .7), 0, 0)
        add(o, brass(hz('D1'), .5, .01, .3, 700, 1.2), 0, 0); add(o, sub(80, 35, .8, .3, 1.0), 0, 0)
        add(o, choir([hz('D3'), hz('Eb3')], .5, 'ah', .01, .25, g=.8), 0, 0); chain_clinks(o, .05, .3, 8, 0, 0, .6); return rev(o, 3.0, .35)
    if k == 'boss_hold':
        add(o, choir([hz('D3'), hz('F3'), hz('A3')], d, 'ah', .3, .3, g=.8) + choir([hz('D2'), hz('A2')], d, 'oh', .3, .3, g=.6) + organ([hz('D2'), hz('A2'), hz('D3')], d, .3, .3, .6) + brass(hz('D2'), d, .5, .3, 900, .6), 0, 0)
        add(o, struck('bell', hz('A5'), .9, .5, .5), .05, .2)
        for f, tm in ((hz('A6'), .15), (hz('D7'), .3), (hz('F6'), .5)): add(o, struck('glass', f, .5, .25, .15), tm, R.uniform(-.5, .5))
        add(o, st(king_idle()[:n_(d)]) * .7, 0, 0)
        sd = filt(nz(.7), 'bandpass', (2500, 6500)) * np.sin(np.pi * tt(.7) / .7) ** 2 * .35 + .15 * (sin(3100, tt(.7)) + sin(4700, tt(.7))) * np.sin(np.pi * tt(.7) / .7); add(o, sd, .3, -.3)
        return rev(o, .6, .3)
    if k == 'boss_spark':
        sparse(o, np.sort(R.uniform(0, d - .15, 4)), 'glass', [2800, 3400, 4200], .2, .07, .7); sparse(o, np.sort(R.uniform(0, d - .1, 3)), 'bell', [4000, 5200], .15, .05, .5); return rev(o, .4, .25)
    if k == 'boss_dim':
        x = choir([hz('A3')], d, 'oh', .02, .3, .2, g=.5); x = sweep_sos(x, 'lowpass', 3000, 400) * (1 - t / d)
        add(o, x, 0, 0); add(o, air(d, 200, 1200) * .5 * np.sin(np.pi * t / d), 0, 0, .5); add(o, st(king_ghost(d)) * 1.2, 0, 0); return rev(o, .4, .3)
    if k == 'rise_whoosh':
        o = c_rise_base('M03', d)
        for i, f in enumerate((hz('D5'), hz('F5'), hz('A5'))): add(o, struck('glass', f, d - i * .25, .7, .2 + .3 * i), i * .25, (i - 1) * .4)
        return rev(o, .35, .25)
    if k == 'rise_pulse':
        x = (sin(110, t) + .6 * sin(165, t) + .2 * sin(112, t)) * (t / d) ** 1.5; add(o, filt(x, 'lowpass', 600), 0, 0)
        w = (t / d)[:, None]; hi = choir([hz('D5'), hz('A5')], d, 'oo', .4, .02, .1, g=.5) * 0 + choir([hz('D5'), hz('A5')], d, 'oo', .1, .02, .1, g=.5)
        ah = choir([hz('D5'), hz('A5')], d, 'ah', .1, .02, .1, g=.6); add(o, (hi * (1 - w[:, 0]) + ah * w[:, 0]) * (t / d) ** 1.2, 0, 0); return rev(o, .3, .2)
    if k == 'silence': return c_silence('M03', d, s0)
    if k == 'suckback': return c_suckback('M03', d, s0)
    if k == 'reveal_spray':
        clatter(o, 26, 0, d - .15, 1.4, .8, 1800, 5200, 'glass', .95, .1, .4); clatter(o, 30, 0, d - .1, 1.2, .5, 300, 1400, 'coin', .9, .02, .06); return rev(o, .5, .3)
    if k == 'reveal_chime': add(o, struck('bowl', hz('D5'), d, .5, 1.) + struck('bowl', hz('D5') * 1.004, d, .5, .6), 0, 0); return rev(o, .5, .3)
    if k == 'reveal_hit':
        add(o, sub(70, 38, 1.2, .45, 1.4), 0, 0); add(o, struck('gong', hz('D2'), d, .9, 1.) + struck('gong', hz('D2') * 1.014, d, .9, .7), 0, 0)
        add(o, organ([hz('D3'), hz('F#3'), hz('A3'), hz('D4')], 2.0, .005, 1.0, 1.0), 0, 0); add(o, sum(brass(hz(x), 1.2, .01, .5, 2200, .5) for x in ('D3', 'F#3', 'A3', 'D4')), 0, 0)
        add(o, choir([hz('D3'), hz('D4'), hz('F#4'), hz('A4')], 1.6, 'ah', .01, .9, .2, g=1.0), 0, 0)
        add(o, np.stack([burst(1.4, 3000, 12000, .45, .8), burst(1.4, 3000, 12000, .45, .8)], 1), 0, 0); add(o, struck('bowl', hz('D5'), 2.5, .9, .6), 0, 0)
        clatter(o, 25, 0, .7, 1.3, .4, 300, 1500, 'coin', .9, .02, .06); add(o, burst(.05, 300, 3000, .01, 1.2), 0, 0); return rev(o, 2.6, .3)
    if k == 'dissolve':
        add(o, choir([hz('A3'), hz('F3')], d, 'oh', .02, .3, g=.7), 0, 0); o = sweep_sos(o, 'lowpass', 3500, 500)
        add(o, st(king_dissolve(d)) * 1.0, 0, 0); add(o, pan(air(d, 200, 2500) * .3 * np.sin(np.pi * t / d), 0), 0, 0); return rev(o, .4, .25)
    if k == 'hold_motes': sparse(o, [.1, .6, 1.1, 1.5], 'glass', [2800, 3500, 4200], .4, .18, .7); return rev(o, .7, .4)
    if k == 'hold_bed':
        add(o, pad('M03', d, .9), 0, 0); sparse(o, [.3, 1.0, 1.6], 'bell', [hz('A5'), hz('D6'), hz('F5')], 1.0, .5, .3); return rev(o, .6, .3)
    if k == 'tail_close': return c_tail('M03', d, s0)
    if k == 'fade_whoosh':
        add(o, whoosh(d, 6000, 500, .5, .8) * .8, 0, 0); add(o, choir([hz('D3')], d, 'oh', .05, .1, .3, g=.2), 0, 0); return o
    if k == 'restore': return c_restore('M03', d, s0)

def M04(k, d, s0):
    o = out(d); t = tt(d)
    if k == 'sting':
        for i, nm in enumerate(('F4', 'A4', 'C5')): add(o, struck('pizz', hz(nm), .25, .12, 1.0), i * .08, (i - 1) * .4)
        add(o, filt(nz(.7), 'highpass', 3500) * np.exp(-tt(.7) / .25) * .45 + struck('glass', 5200, .7, .25, .2), 0, 0, 1); add(o, sub(110, 45, .35, .1, 1.3), 0, 0)
        add(o, struck('bell', hz('F5'), .6, .25, .8), .25, 0); riffle(o, .3, .25, .02, .006, .7); return rev(o, .3, .2)
    if k == 'gather_bed':
        for i, nm in enumerate(('F5', 'A5', 'C6', 'E6')): add(o, struck('mbox', hz(nm) * 2 ** (R.uniform(-25, 25) / 1200), .5, .3, .6), i * .35, (i - 1.5) * .3)
        for i in range(5): add(o, jingle(.4), i * .3, R.uniform(-.7, .7))
        add(o, filt(nz(d), 'highpass', 4500) * (R.random(n_(d)) > .985) * .8, 0, 0, .5); add(o, murmur(d, .06), 0, 0); return rev(o, .35, .2)
    if k == 'gather_tick':
        for i, st_ in enumerate(np.sort(R.uniform(0, d - .12, 9))): add(o, struck('bell', R.choice([hz('F6'), hz('A6'), hz('C7'), hz('E6')]), .15, .08, .5), st_, -.8 if i % 2 else .8)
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
        m = d; f = hz('F4') * 4 ** (t / m); add(o, filt(saw(f, t, 12), 'lowpass', 5000) * (t / m) ** 1.5 * .8, 0, 0)
        tm = 0
        while tm < m: add(o, burst(.03, 2000, 8000, .01, .3 + .5 * tm / m), tm, R.uniform(-.3, .3)); tm += .035 - .02 * tm / m     # snare roll
        add(o, brass(hz('F3'), m, .5, .02, 2500, .6), 0, 0); add(o, sin(800 * 4 ** (t / m), t) * (1 + .3 * np.sin(2 * np.pi * 8 * t)) * (t / m) * .3, 0, 0)  # slide whistle
        run(o, 0, m, .09, .03, 70, .6); add(o, filt(nz(m), 'highpass', 5000) * (t / m) ** 2 * .3 * (R.random(n_(m)) > .8), 0, 0); return rev(o, .25, .2)
    if k == 'boss_enter':
        add(o, st(jester_entry() * 1.2), 0, 0); tb = tt(.4); add(o, sin(180 * (1 + 1.2 * np.exp(-tb / .1) * np.cos(2 * np.pi * 16 * tb)), tb) * np.exp(-tb / .12) * .7, 0, 0)
        add(o, jingle(.7), .05, 0); add(o, sum(brass(hz(x), .35, .005, .15, 3500, .5) for x in ('F3', 'A3', 'C4')), 0, 0)
        add(o, filt(nz(.25), 'highpass', 4500) * np.exp(-tt(.25) / .06) * .4, .02, 0, 1); return rev(o, .25, .2)
    if k == 'boss_hold':
        for i in range(int(d / .15)): add(o, struck('cel', hz(['F4', 'C5', 'A4', 'B4', 'F5', 'C5'][i % 6]), .4, .22, .8), i * .15, (i % 3 - 1) * .4)
        add(o, sum(sin(f, t) for f in (hz('F4'), hz('A4'), hz('B4'))) * .05 * env(t, .2, .3, d), 0, 0)
        tb = tt(.18); add(o, sin(700 * (1 + .6 * np.exp(-tb * 18) * np.cos(2 * np.pi * 14 * tb)), tb) * np.exp(-tb / .08) * .7, .25, 0)
        add(o, st(jester_chuckle()) * 1.0, .6, 0); return rev(o, .3, .2)
    if k == 'boss_spark':
        sparse(o, np.sort(R.uniform(0, d - .1, 5)), 'cel', [hz('F6'), hz('A6'), hz('C7'), hz('B6')], .15, .06, .7); sparse(o, np.sort(R.uniform(0, d - .1, 3)), 'glass', [3200, 4500], .1, .04, .4); return rev(o, .3, .2)
    if k == 'boss_dim':
        add(o, slide(800, 300, .18, 'kazoo', .6), 0, 0); x = filt(jingle(.5), 'lowpass', 3500); add(o, x, .1, 0); add(o, x, .24, 0, .5); add(o, st(jester_ghost(d)), 0, 0); return rev(o, .3, .2)
    if k == 'rise_whoosh':
        o = c_rise_base('M04', d); tm = 0
        while tm < d: add(o, burst(.03, 2500 + 3000 * tm / d, 9000, .012, .3), tm, R.uniform(-.4, .4)); tm += .05 - .03 * tm / d      # brush roll, climbing
        run(o, 0, d, .12, .03, 85, .7)                                                                                                   # timpani roll
        add(o, filt(saw(hz('C5') * 2 ** (t / d * 1.5) * (1 + .06 * (np.sin(2 * np.pi * 12 * t) > 0)), t, 10), 'lowpass', 4500) * (t / d) * .35, 0, 0); return rev(o, .3, .2)
    if k == 'rise_pulse':
        for i, f in enumerate([hz(x) for x in ('F5', 'G5', 'A5', 'B5', 'C6', 'D6', 'E6', 'F6', 'G6', 'A6', 'B6', 'C7')] * 2): add(o, struck('bell', f, .4, .2, .25 + .5 * i / 24), i * .04, (i % 5 - 2) * .3)
        return rev(o, .4, .3)
    if k == 'silence': return c_silence('M04', d, s0)
    if k == 'suckback': return c_suckback('M04', d, s0)
    if k == 'reveal_spray':
        clatter(o, 22, 0, d - .1, 1.4, .8, 2500, 6500, 'glass', .95, .08, .3)
        for _ in range(5): add(o, jingle(.5), R.uniform(0, .7), R.uniform(-.9, .9))
        for _ in range(3): riffle(o, R.uniform(0, .6), .12, .012, .006, .4)
        return rev(o, .35, .25)
    if k == 'reveal_chime':
        for i, f in enumerate([hz(x) for x in ('F5', 'A5', 'C6', 'F6', 'A6', 'C7', 'E7', 'F7')]): add(o, struck('bell', f, .5, .25 + (.45 if i == 7 else 0), 1 if i == 7 else .6), i * .075, (i - 3.5) * .15)
        return rev(o, .5, .3)
    if k == 'reveal_hit':
        add(o, burst(.05, 500, 9000, .01, 1.8), 0, 0); add(o, sub(130, 45, .35, .1, 1.3), 0, 0); add(o, filt(nz(.25), 'bandpass', (800, 3500)) * np.exp(-tt(.25) / .06) * .4, 0, 0)  # popper + gasp
        add(o, sum(brass(hz(x), .6, .008, .2, 3800, .5) for x in ('F3', 'A3', 'C4', 'F4', 'C5')), 0, 0)
        add(o, filt(nz(d), 'highpass', 3500) * np.exp(-t / .45) * .5, 0, 0, 1)
        add(o, filt(nz(.4), 'bandpass', (5000, 9500)) * np.exp(-tt(.4) / .15) * (1 + .6 * np.sin(2 * np.pi * 70 * tt(.4))) * .3, 0, 0, .6)
        add(o, crowd(.9, 14, 180, 420, 1.0) * (np.sin(np.pi * tt(.9) / .9) ** .6)[:, None], .03, 0); return rev(o, 2.0, .25)
    if k == 'second_hit':
        tw = tt(.02); add(o, sin(3000 * np.exp(-tw / .004) + 400, tw) * .8, 0, 0); add(o, burst(.06, 2500, 14000, .012, 1.6), 0, 0, 1)
        add(o, filt(nz(.14), 'highpass', 4000) * np.exp(-tt(.14) / .04) * .8 * np.minimum((.14 - tt(.14)) / .02, 1), .005, 0, 1)
        add(o, struck('bell', hz('C7'), .6, .18, .9), .02, .5); add(o, st(jester_ha() * 1.3), .02, 0); return rev(o, .25, .2)
    if k == 'dissolve': add(o, st(jester_dissolve(d) * 1.0), 0, 0); return rev(o, .25, .15)
    if k == 'hold_motes': sparse(o, [.1, .5, .9, 1.3, 1.55], 'cel', [hz('F6'), hz('A6'), hz('C7'), hz('G6')], .3, .15, .6); return rev(o, .6, .35)
    if k == 'hold_bed':
        add(o, pad('M04', d, .5), 0, 0); mel = [('F5', 0), ('A5', .3), ('C6', .6), ('E6', .9), ('C6', 1.2), ('A5', 1.5)]
        for nm, tm in mel: add(o, struck('mbox', hz(nm) * (2 ** (-35 / 1200) if nm == 'A5' and tm > 1 else 1), .5, .3, .8), tm, 0)        # last phrase note drifts flat
        sparse(o, [.2, .7, 1.2], 'glass', [4000, 5200, 6300], .25, .1, .4)
        for i, s_ in enumerate([.3, .8, 1.5]): add(o, jingle(.4 - .1 * i), s_, R.uniform(-.6, .6))
        ap = applause(d, .15) * (1 - t / d)[:, None]; add(o, np.stack([filt(ap[:, 0], 'lowpass', 2500), filt(ap[:, 1], 'lowpass', 2500)], 1), 0, 0); return rev(o, .5, .3)
    if k == 'tail_close': return c_tail('M04', d, s0)
    if k == 'fade_whoosh':
        add(o, whoosh(d - .1, 5000, 700, .5, .7) * .5, 0, 0); tw = tt(.015); add(o, burst(.1, 1500, 12000, .02, 1.4), .24, 0); add(o, sin(2500 * np.exp(-tw / .004) + 300, tw) * .6, .24, 0); return o
    if k == 'restore': return c_restore('M04', d, s0)

def M05(k, d, s0):
    o = out(d); t = tt(d)
    if k == 'sting':
        add(o, tom(55, .5, 1.5), 0, 0); add(o, brass(hz('A1'), .32, .06, .04, 700, 1.0) + reed(hz('A1'), .32, .06, .04, 700, .6), 0, 0); add(o, brass(hz('C2'), .3, .06, .1, 800, 1.0) + reed(hz('C2'), .3, .06, .1, 800, .6), .3, 0)
        clatter(o, 9, .05, .2, 1.0, .5, 1800, 3500, 'coin', .6, .03, .08); add(o, struck('gong', hz('A2'), .35, .3, .5), .25, 0); return rev(o, .35, .2)
    if k == 'gather_bed':
        for s_ in (0, .667, 1.333): add(o, tom(70, .5, 1.3), s_, 0)
        for i in range(9): add(o, struck('coin', R.uniform(1600, 3200), .1, .03, R.uniform(.2, .5)), .05 + i * .15 + R.uniform(0, .05), R.uniform(-.7, .7))
        add(o, sin(hz('A5'), t) * .05 * env(t, .3, .2, d) + air(d, 2000, 4500) * .06, 0, 0)
        for c, tm in ((520, .35), (430, 1.0)): tc = tt(.3); add(o, sin(c * (1 + .3 * tc / .3), tc) * np.sin(np.pi * tc / .3) * .08, tm, R.uniform(-.5, .5))          # metal creaks
        add(o, babble(d, 10, .18), 0, 0)                                                                                                                              # the horde, far
        for _ in range(14): add(o, burst(.012, 1500, 5000, .004, .35), .3 + R.random() * .35, R.uniform(-.5, .5))                                                    # bone rattle
        return rev(o, .3, .2)
    if k == 'gather_tick': sparse(o, np.sort(R.uniform(0, d - .08, 10)), 'coin', [2400, 3000, 3600], .06, .02, .4); return rev(o, .25, .2)
    if k == 'gather_whoosh':
        for i, p in enumerate((-.9, .9, -.5, .5)): add(o, filt(whoosh(.45, 3000, 800, .5, 1.0, p), 'lowpass', 5000) + .3 * pan(air(.45, 2000, 3500) * np.sin(np.pi * tt(.45) / .45), p), .1 + .3 * i, 0, .8)
        return o
    if k == 'edge_smoke':
        def g(D):
            tt_ = tt(D); a = [filt(nz(D), 'lowpass', 400) * (1 + .6 * np.sin(2 * np.pi * (3 / d) * tt_ + c)) for c in (0, 1.1)]
            for c in range(2):
                for cs in ((.18, 520), (.52, 430), (.83, 600)): s = int(cs[0] * D * SR); tc = tt(.35); a[c][s:s + len(tc)] += .15 * sin(cs[1] * (1 + .3 * tc / .35), tc) * np.sin(np.pi * tc / .35)
            return np.stack(a, 1)
        return loop(g, d)
    if k == 'riser':
        m = d; run(o, 0, m, .1, .025, 120, .8); add(o, brass(hz('A1'), m, .55, .02, 900, 1.0) * (t / m) ** 1.5, 0, 0)
        for i, nm in enumerate(('A4', 'C5', 'D5', 'E5', 'G5', 'A5')): add(o, struck('marim', hz(nm), .15, .1, .6), .12 + i * .06, (i - 2.5) * .25)
        add(o, choir([hz('A5')], m, 'ah', .3, .02, .1, g=.12), 0, 0); clatter(o, 24, 0, m - .02, .5, .35, 1800, 3500, 'coin', .7, .03, .08)
        add(o, slide(hz('A3'), hz('E4'), m, 'trom', .5, .3, .02, 0), 0, 0); return rev(o, .25, .15)
    if k == 'boss_enter':
        add(o, st(goblin_entry() * 1.2), 0, 0); add(o, reed(hz('A2'), .35, .03, .1, 1000, .8), 0, 0)
        add(o, mix(sub(90, 40, .3, .12, 1.2), burst(.1, 60, 500, .04, 1.0)), 0, 0); clatter(o, 10, .03, .25, 1.0, .5, 1500, 3500, 'coin', .8, .04, .1)
        add(o, brass(hz('A2'), .5, .02, .3, 2500, .9), .05, 0); add(o, struck('gong', hz('A2'), d, .4, .8), 0, 0); return rev(o, .35, .2)
    if k == 'boss_hold':
        add(o, pad('M05', d, .9), 0, 0); add(o, struck('glass', hz('A6'), .25, .12, .6), .05, .3); add(o, tom(70, .5, .8), .25, 0); add(o, tom(70, .5, .7), .92, 0)
        add(o, st(goblin_idle()[:n_(d)]) * .7, 0, 0); return rev(o, .4, .2)
    if k == 'boss_spark':
        sparse(o, np.sort(R.uniform(0, d - .08, 6)), 'coin', [3200, 4200], .08, .03, .5); sparse(o, np.sort(R.uniform(0, d - .15, 3)), 'marim', [hz('A5'), hz('C6'), hz('E6')], .15, .1, .6); return rev(o, .3, .2)
    if k == 'boss_dim':
        add(o, sweep_sos(laugh(.4, 140, .7, 4, 1.0), 'lowpass', 3000, 400), 0, 0); add(o, filt(nz(.2), 'bandpass', (1500, 3500)) * np.sin(np.pi * tt(.2) / .2) * .3, .3, 0)
        clatter(o, 8, .2, .55, 1.0, .35, 800, 1800, 'coin', .5, .03, .06); add(o, st(goblin_mutter(.45)) * .8, .05, 0); return rev(o, .25, .15)
    if k == 'rise_whoosh':
        o = c_rise_base('M05', d); run(o, 0, d, .09, .025, 120, .7); clatter(o, 14, .3, d - .05, .8, .2, 2200, 4200, 'coin', .7, .03, .06)
        add(o, slide(hz('A2'), hz('A3'), d, 'trom', .6, .5, .05, 0), 0, 0)
        for i, (tm, f0, g) in enumerate(((.3, 100, .4), (.55, 112, .5), (.8, 125, .7), (1.05, 140, 1.2))): add(o, st(vox(.17, [f0, f0 * 1.15], ['a'], .85, .3, .4, 0, .3, g, .01, .05)), tm, 0)
        return rev(o, .3, .2)
    if k == 'rise_pulse':
        add(o, filt(sin(110, t) + .5 * sin(220, t) + .15 * sin(111, t), 'lowpass', 700) * env(t, .5, .2, d), 0, 0)
        for s_ in (.2, .5, .8): add(o, struck('coin', R.uniform(1800, 2800), .3, .1, .3), s_, R.uniform(-.5, .5))
        return rev(o, .3, .2)
    if k == 'silence': return c_silence('M05', d, s0)
    if k == 'suckback': return c_suckback('M05', d, s0)
    if k == 'reveal_spray': clatter(o, 70, 0, d - .15, 1.5, .9, 1400, 3800, 'coin', .95, .045, .1); return rev(o, .3, .2)
    if k == 'reveal_chime': add(o, struck('bell', hz('A6'), d, .5, 1.) + struck('coin', 2400, d, .35, .6) + struck('bell', hz('A6') * 1.005, d, .5, .5), 0, 0); return rev(o, .4, .25)
    if k == 'reveal_hit':
        add(o, sub(70, 40, .9, .3, 1.2), 0, 0); clatter(o, 120, 0, 1.6, 1.3, .8, 1300, 4000, 'coin', .95, .05, .1)
        add(o, mix(struck('bell', hz('A4'), 2.0, .5, 1.), struck('bell', hz('A5'), 1.5, .4, .5)), 0, 0); add(o, sum(brass(hz(x), .5, .006, .15, 3500, .5) for x in ('A3', 'C#4', 'E4', 'A4', 'A5')), 0, 0)
        add(o, tom(60, .7, 1.6), 0, 0); add(o, mix(sub(60, 30, .5, .25, .8), burst(.15, 80, 1200, .08, 1.0), struck('gong', hz('A1') * 2, 1.5, .5, .6)), .05, 0)       # war drum + vault door
        clatter(o, 20, .05, .5, 1.0, .5, 250, 1000, 'coin', .9, .02, .06); add(o, goblin_roar() * 1.4, 0, 0)
        add(o, whoosh(.6, 2000, 11000, .4, .7) * .5, 0, 0, 1); sparse(o, [.05, .12, .2, .28], 'glass', [4000, 5200, 6500], .2, .08, .35)
        clatter(o, 50, .6, d - .15, 2.2, .35, 1400, 3800, 'coin', .95, .05, .1); return rev(o, 2.3, .25)       # falling-coin tail
    if k == 'dissolve':
        add(o, st(goblin_dissolve(d)) * 1.0, 0, 0); add(o, slide(hz('A3'), hz('D3'), .35, 'trom', .6, .02, .1, 0), .15, 0); clatter(o, 6, .05, .3, 1.0, .3, 900, 2000, 'coin', .5, .03, .06); return rev(o, .25, .15)
    if k == 'hold_motes':
        for s_ in (.15, .6, 1.0, 1.4):
            f = R.uniform(2000, 3000); add(o, struck('coin', f, .2, .06, .6), s_, R.uniform(-.6, .6)); add(o, struck('coin', f * 1.1, .12, .04, .3), s_ + .07, R.uniform(-.6, .6)); add(o, struck('coin', f * .9, .1, .04, .2), s_ + .12, R.uniform(-.6, .6))
        return rev(o, .4, .25)
    if k == 'hold_bed':
        add(o, pad('M05', d, .9), 0, 0); add(o, air(d, 1500, 4000) * .05 * np.sin(np.pi * t / d), 0, 0)
        for s_ in (.4, .9, 1.3): add(o, struck('coin', R.uniform(1800, 2800), .15, .05, .3), s_, R.uniform(-.6, .6))
        add(o, st(filt(laugh(.3, 170, .9, 4, .15), 'lowpass', 2500)), 1.45, 0); return rev(o, .5, .25)
    if k == 'tail_close': return c_tail('M05', d, s0)
    if k == 'fade_whoosh':
        add(o, whoosh(d - .1, 5000, 600, .5, .8) * .5, 0, 0); add(o, struck('bell', hz('A6'), .15, .08, .25), .22, 0); add(o, struck('coin', 3000, .12, .05, .3), .27, 0); return o
    if k == 'restore': return c_restore('M05', d, s0)

BOSS = {'M03': M03, 'M04': M04, 'M05': M05}
DUR = {('M03', 'sting'): 3.5, ('M03', 'boss_enter'): 3.0, ('M03', 'reveal_hit'): 3.0, ('M04', 'sting'): 1.0, ('M04', 'boss_enter'): .6,
       ('M04', 'reveal_hit'): 2.4, ('M05', 'boss_enter'): .9, ('M05', 'reveal_hit'): 2.8}
MONO = {'gather_tick', 'gather_whoosh', 'riser', 'boss_enter', 'boss_spark', 'boss_dim', 'rise_whoosh', 'suckback', 'dissolve', 'fade_whoosh', 'restore', 'hold_motes'}
VOICES = {'M03': [('V01_KingEntry', king_entry, .35), ('V02_KingIdleBreath', king_idle, 1.0), ('V03_KingGhostOut', king_ghost, .6), ('V04_KingDissolve', king_dissolve, .5)],
          'M04': [('V01_JesterEntry', jester_entry, .35), ('V02_JesterChuckle', jester_chuckle, .55), ('V03_JesterGiggleLoop', jester_giggle, 1.5), ('V04_JesterGhostOut', jester_ghost, .6), ('V05_JesterDissolve', jester_dissolve, .5), ('V06_JesterEncoreHA', jester_ha, .15)],
          'M05': [('V01_GoblinEntry', goblin_entry, .35), ('V02_GoblinIdleGrowl', goblin_idle, 1.5), ('V03_GoblinMutter', goblin_mutter, 1.2), ('V04_GoblinRoar', goblin_roar, 1.3), ('V05_GoblinDissolve', goblin_dissolve, .5)]}

def seed(name):
    global R; R = np.random.default_rng(zlib.crc32(name.encode()))
def render(b, c):
    seed(c['id']); k = c['key']; d = DUR.get((b, k), round(c['end_s'] - c['start_s'], 3)); x = BOSS[b](k, d, c['start_s'])
    if k in MONO: x = st(mono(x))
    if k == 'edge_smoke': y = finish(x, d, loopy=True)
    elif k in ('riser', 'suckback'): y = finish(x, d, tail_gap=.02)
    else: y = finish(x, d, fo=.3 if (b, k) in DUR else .01)
    return y[:, 0] if k in MONO else y

def save(base, y, ogg_dir, wav_dir):
    sf.write(os.path.join(wav_dir, base + '.wav'), y, SR, subtype='PCM_24'); sf.write(os.path.join(ogg_dir, base + '.ogg'), y.astype(np.float32), SR, format='OGG', subtype='VORBIS')
    m = mono(y); sp = np.abs(np.fft.rfft(m)); fr = np.fft.rfftfreq(len(m), 1 / SR); z = np.abs(y[0]).max(), np.abs(y[-1]).max()
    print(f'{base:44}{"mono" if y.ndim == 1 else "st":>5}{len(y)/SR:6.2f}{20*np.log10(np.abs(y).max()):8.1f}{z[0]:8.4f}{z[1]:8.4f}{(sp*fr).sum()/max(sp.sum(),1e-9):9.0f}')

def main():
    cues = json.load(open(os.path.join(CS, 'audio_cues.json'), encoding='utf-8'))
    root = os.path.join(CS, 'audio_v2'); wav = os.path.join(root, 'wav'); vc = os.path.join(root, 'voices'); vw = os.path.join(wav, 'voices')
    for p in (root, wav, vc, vw): os.makedirs(p, exist_ok=True)
    man = []; print(f'{"file":44}{"ch":>5}{"dur":>6}{"peak dB":>8}{"start":>8}{"end":>8}{"cent Hz":>9}')
    for b, v in cues['bosses'].items():
        items = [(c, render(b, c)) for c in v['cues']]
        items.append((dict(v['reduced_cues'][0], file=f'CS_{b}_R01_ReducedSting.wav'), items[0][1]))
        r2 = dict(v['reduced_cues'][1], file=f'CS_{b}_R02_ReducedPad.wav'); seed(r2['id']); y = finish(BOSS[b]('hold_bed', 2.0, .6), 2.0); a = n_(.4); y[-a:] *= np.linspace(1, 0, a)[:, None]; items.append((r2, y))
        for c, y in items:
            base = c['file'][:-4]; save(base, y, root, wav)
            man.append(dict(id=c['id'], file=base + '.ogg', start_s=c['start_s'], dur_s=round(len(y) / SR, 3), channels=1 if y.ndim == 1 else 2, volume=round(10 ** (c['gain_db'] / 20), 4), gain_db=c['gain_db'], bus=c['bus'], loop=bool(c.get('loop'))))
        for name, fn, d in VOICES[b]:
            seed(b + name); x = fn(d); x = mono(x) if x.ndim == 2 else x; y = finish(np.stack([x, x], 1), len(x) / SR, loopy='Idle' in name or 'Loop' in name)[:, 0]
            save(f'CS_{b}_{name}', y, vc, vw)
    json.dump(man, open(os.path.join(root, 'manifest.json'), 'w'), indent=1)

if __name__ == '__main__': main()
