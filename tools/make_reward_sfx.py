"""Reward fly-to-HUD sounds: RewardBurst, RewardCollectCoin1-3, RewardCollectGem1-3, RewardCollectXp1-3, RewardPlop, RewardFloatDie.
Pure numpy synthesis, dry, soft. Writes Assets/SFX/ui/. Usage: python tools/make_reward_sfx.py   Needs numpy + soundfile."""
import os
import numpy as np, soundfile as sf
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Assets', 'SFX', 'ui')
rng = np.random.default_rng(21)

def tt(d): return np.arange(int(d * SR)) / SR
def lp(x, n): return np.convolve(x, np.ones(n) / n, 'same')          # crude low-pass (moving average)
def sine(f, t): return np.sin(2 * np.pi * np.cumsum(np.broadcast_to(f, t.shape)) / SR)
def place(y, x, start): i = int(start * SR); y[i:i + len(x)] += x[:len(y) - i]
def finish(y, peak=.7):
    y = y - y.mean()                                                   # no DC
    y = y / np.abs(y).max() * peak
    n = len(y); a = int(.004 * SR); b = int(.02 * SR)                  # fades last, after all processing
    y[:a] *= np.linspace(0, 1, a); y[-b:] *= np.linspace(1, 0, b)
    return y

def burst():
    """A big pile of small items dropped and scattering: ~70 coin clinks, crystal tinks and tiny clatters raining down over
    ~0.6 s, thickest at the start and thinning out, each with a little thud, plus a soft rattly noise bed. No whoosh."""
    d = .65; t = tt(d); y = np.zeros(len(t))
    for i in range(70):
        st = .45 * rng.random() ** 1.5                                 # most hits early, a long tail of stragglers
        g = rng.uniform(.3, .8) * (1 - .55 * st / .45)
        f = rng.uniform(1200, 3000); r = rng.random()
        h = clink(f, .09, g) if r < .5 else tink(f * .9, .1, g * .9) if r < .8 else clink(f * .6, .05, g)
        place(y, h, st)
        th = tt(.02); place(y, .3 * g * sine(rng.uniform(200, 340), th) * np.exp(-th * 120) * np.minimum(th / .002, 1), st)
    rattle = lp(rng.standard_normal(len(t)), 3) * np.exp(-t * 6) * np.minimum(t / .01, 1)   # clattery noise bed
    y += .35 * rattle * (1 + .6 * np.sin(2 * np.pi * 38 * t))
    return finish(y)

def clink(f, d, g):
    t = tt(d)                                                          # one metallic coin hit: inharmonic partials
    y = sum(a * sine(f * r, t) * np.exp(-t * k) for r, a, k in ((1, 1, 38), (2.76, .6, 55), (5.4, .35, 80)))
    return g * y * np.minimum(t / .001, 1)

def coin(step, d=.22):
    """A coin dropping onto a pile: soft thud, bright landing clink, then 3 quick smaller rattle clinks."""
    y = np.zeros(int(d * SR)); k = 1 + .04 * step
    th = tt(.03); place(y, .5 * sine(260, th) * np.exp(-th * 90) * np.minimum(th / .002, 1), 0)
    place(y, clink(1250 * k, .12, 1.0), 0)
    for st, r, g in ((.028, .83, .55), (.055, 1.18, .4), (.085, .95, .25)):
        place(y, clink(1250 * k * r, .1, g), st)
    return finish(y)

def tink(f, d, g):
    t = tt(d)                                                          # glassy crystal hit: pure-ish partials, longer ring than a coin
    y = sum(a * sine(f * r, t) * np.exp(-t * k) for r, a, k in ((1, 1, 26), (2.4, .45, 40), (4.1, .25, 60)))
    return g * y * np.minimum(t / .001, 1)

def gem(step, d=.26):
    """A crystal dropping onto a stack of crystals: soft thud, glassy landing ting, then 3 quieter chiming taps."""
    y = np.zeros(int(d * SR)); k = 1 + .04 * step
    th = tt(.03); place(y, .45 * sine(200, th) * np.exp(-th * 90) * np.minimum(th / .002, 1), 0)
    place(y, tink(1000 * k, .16, 1.0), 0)
    for st, r, g in ((.035, 1.25, .5), (.07, 1.5, .38), (.11, 1.12, .24)):
        place(y, tink(1000 * k * r, .13, g), st)
    return finish(y)

def pluck(f, d, g):
    t = tt(d)                                                          # warm marimba-style note: sine + soft octave, round attack
    y = (sine(f, t) + .3 * sine(2 * f, t) * np.exp(-t * 40)) * np.exp(-t * 22)
    return g * y * np.minimum(t / .004, 1)

def xp(step, d=.26):
    """XP filling the bar: a quick rising two-note marimba "ba-ding" (fifth up) with a tiny sparkle on the top note."""
    y = np.zeros(int(d * SR)); k = 1 + .04 * step
    place(y, pluck(660 * k, .12, .7), 0)
    place(y, pluck(990 * k, .2, 1.0), .06)
    ts = tt(.08); place(y, .12 * sine(3300 * k, ts) * np.exp(-ts * 45) * np.minimum(ts / .002, 1), .07)
    return finish(y)

def plop():
    d = .28; t = tt(d); y = np.zeros(len(t))
    f = 220 + 480 * np.exp(-t / .03)
    y += sine(f, t) * np.exp(-t * 28) * np.minimum(t / .003, 1)
    th = tt(.08); place(y, .6 * sine(90, th) * np.exp(-th * 35) * np.minimum(th / .004, 1), 0)
    tg = tt(.1); place(y, .15 * sine(2200, tg) * np.exp(-tg * 45) * np.minimum(tg / .002, 1), .06)
    return finish(y)

def floatdie():
    """Die lifting off and hovering: a springy cartoon "boing-up" glide (damped pitch wobble) that settles into a soft
    bobbing hum with a couple of sparkles."""
    d = .55; t = tt(d)
    base = 380 + 520 * (1 - np.exp(-t * 9))                            # glide up 380 -> ~900 Hz
    f = base * (1 + .12 * np.sin(2 * np.pi * 9 * t) * np.exp(-t * 7))  # springy wobble that dies away
    env = np.minimum(t / .03, 1) * np.exp(-np.maximum(t - .25, 0) * 5)
    y = (sine(f, t) + .25 * sine(2 * f, t)) * env * (1 + .2 * np.sin(2 * np.pi * 6 * t) * (t > .2))   # hover bob
    for st, f0 in ((.2, 2400), (.32, 3000)):
        ts = tt(.1); place(y, .1 * sine(f0, ts) * np.exp(-ts * 35) * np.minimum(ts / .003, 1), st)
    return finish(y, .5)

files = {'RewardBurst': burst(), 'RewardPlop': plop(), 'RewardFloatDie': floatdie()}
for i in range(3):
    files[f'RewardCollectCoin{i+1}'] = coin(i); files[f'RewardCollectGem{i+1}'] = gem(i); files[f'RewardCollectXp{i+1}'] = xp(i)

os.makedirs(OUT, exist_ok=True)
print(f'{"file":22}{"dur s":>7}{"peak":>7}{"dom Hz":>8}{"KB":>6}{"start":>8}{"end":>8}')
for name in sorted(files):
    y = files[name]; p = os.path.join(OUT, name + '.ogg')
    sf.write(p, y.astype(np.float32), SR, format='OGG', subtype='VORBIS')
    r, _ = sf.read(p); sp = np.abs(np.fft.rfft(r * np.hanning(len(r))))
    print(f'{name:22}{len(r)/SR:7.3f}{np.abs(r).max():7.2f}{np.fft.rfftfreq(len(r), 1/SR)[sp.argmax()]:8.0f}'
          f'{os.path.getsize(p)/1024:6.1f}{abs(r[0]):8.4f}{abs(r[-1]):8.4f}')
