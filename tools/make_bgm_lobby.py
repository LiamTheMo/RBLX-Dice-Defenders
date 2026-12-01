"""Compose and render "Hall of Dice", the lobby BGM loop (D major with a few minor colours, 100 BPM, 4/4, 112 bars ~4:29).
The warm, welcoming sibling of make_bgm_battle.py: same palette (D, brass, timpani, bells, choir) but the hall is lit
- plucked lute and harp, flute, a cosy sax, strings, soft hand percussion. Brass and choir only arrive in the heroic
sections; one shadowy D-minor section nods to the battle theme. Ends on the dominant (A) so it loops into bar 1.

One score (the tables below) drives both outputs, so the sheet music and the audio can never disagree:
  Assets/SFX/bgm/Lobby.ogg       - layered synth voices + reverb, loop-safe (the reverb tail wraps onto bar 1)
  docs/music/Lobby.musicxml      - Lead / Strings / Bass parts + chord symbols (open in MuseScore, Flat, Finale...)

Usage: python tools/make_bgm_lobby.py [out_dir]   Needs numpy, scipy, soundfile.
"""
import os
import re
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, lfilter, oaconvolve

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'Assets', 'SFX', 'bgm')
SCORE_DIR = os.path.join(ROOT, 'docs', 'music')
SR, BPM = 44100, 100
SPB = 60 / BPM
rng = np.random.default_rng(21)

# ---------------------------------------------------------------- the score
# Melody tokens "pitch/beats" ("r" = rest), one 8-bar section each; harmony is one chord per bar.
LA = ("F#5/1 A5/.5 F#5/.5 D5/1 F#5/1;E5/1 A5/.5 E5/.5 C#5/1 E5/1;D5/1 F#5/.5 D5/.5 B4/1 D5/1;"
      "C#5/1 F#5/.5 C#5/.5 A4/1 C#5/1;B4/1 D5/.5 G5/.5 B5/1 A5/1;A5/1 F#5/.5 D5/.5 F#5/2;"
      "G5/1 E5/.5 G5/.5 B5/1 G5/1;E5/1.5 C#5/.5 E5/2")                       # the welcome tune
LB = ("B4/2 D5/1 F#5/1;G5/2 B5/1 A5/1;F#5/1.5 A5/.5 D6/2;C#6/1 B5/1 A5/2;"
      "B5/2 A5/1 F#5/1;G5/1.5 F#5/.5 E5/2;E5/1 A5/1 C#6/1 A5/1;E6/2 r/1 C#6/1")   # tender, long lines
LC = ("D5/.5 F#5/.5 A5/.5 F#5/.5 D6/1 r/.5 A5/.5;G5/.5 B5/.5 D6/.5 B5/.5 G6/1 r/.5 D6/.5;"
      "A5/.5 F#5/.5 D5/.5 F#5/.5 A5/1 r/.5 F#5/.5;E5/.5 A5/.5 C#6/.5 A5/.5 E6/1 r/.5 C#6/.5;"
      "D6/.5 A5/.5 F#5/.5 A5/.5 D6/1 r/1;B5/.5 G5/.5 D5/.5 G5/.5 B5/1 r/.5 A5/.5;"
      "C#6/.5 A5/.5 E5/.5 A5/.5 C#6/.5 E6/.5 A6/1;D6/2 r/2")                   # playful, bouncing
LD = ("D5/1 G5/1 B5/2;A5/1.5 F#5/.5 D6/2;E6/2 C#6/1 A5/1;D6/1.5 B5/.5 F#5/2;"
      "G5/1 B5/1 D6/1 G6/1;F#6/2 D6/1 A5/1;E6/1.5 G5/.5 C6/2;C#6/1 E6/1 A6/2")   # heroic, broad
LE = ("A4/2 F#5/2;E5/1 D5/1 F#5/2;B4/2 D5/1 G5/1;F#5/1.5 E5/.5 D5/2;"
      "D5/2 F#5/1 B5/1;A5/1.5 F#5/.5 D5/2;G5/1 E5/1 B4/2;C#5/2 E5/2")           # lullaby
LF = ("D5/1.5 F5/.5 A5/2;Bb5/1.5 A5/.5 F5/2;G5/1 Bb5/1 D6/2;C#6/1 E6/1 A5/2;"
      "D6/1.5 C6/.5 A5/1 F5/1;E5/1 G5/1 C6/2;Bb5/1.5 G5/.5 D5/2;C#6/2 E6/2")    # the shadow, a nod to the battle theme
CH = {  # name: (bass root, fifth, triad)
    'D': (38, 45, (62, 66, 69)), 'G': (43, 50, (59, 62, 67)), 'A': (45, 52, (61, 64, 69)),
    'Bm': (47, 54, (62, 66, 71)), 'Em': (40, 47, (59, 64, 67)), 'F#m': (42, 49, (61, 66, 69)),
    'C': (36, 43, (60, 64, 67)), 'Dm': (38, 45, (62, 65, 69)), 'Bb': (46, 53, (58, 62, 65)),
    'Gm': (43, 50, (58, 62, 67)),
}
P1, P2, P3, P4 = 'D A Bm F#m G D Em A', 'Bm G D A Bm G A A', 'D G D A D G A D', 'G D A Bm G D C A'
P5, P6 = 'D D G G Bm Bm Em A', 'Dm Bb Gm A Dm C Gm A'
# label, melody, chords, lead instruments (layered), harmony voices (0-2), energy level
SECTIONS = [
    ('Gate', LE, P5, ('flute',), 0, 'calm'),
    ('Welcome', LA, P1, ('flute',), 0, 'soft'),
    ('Welcome2', LA, P1, ('flute', 'lute'), 0, 'mid'),
    ('Tender', LB, P2, ('sax',), 0, 'soft'),
    ('Play', LC, P3, ('lute', 'bell'), 0, 'mid'),
    ('Heroes', LD, P4, ('trumpet', 'flute'), 0, 'full'),
    ('Welcome3', LA, P1, ('flute', 'violin'), 1, 'mid'),
    ('Rest', LE, P5, ('violin',), 0, 'calm'),
    ('Shadow', LF, P6, ('sax',), 0, 'soft'),
    ('Play2', LC, P3, ('lute', 'sax'), 1, 'full'),
    ('Tender2', LB, P2, ('flute', 'violin'), 1, 'mid'),
    ('Heroes2', LD, P4, ('trumpet', 'violin'), 2, 'peak'),
    ('Welcome4', LA, P1, ('flute', 'trumpet'), 1, 'full'),
    ('Dusk', LE, P5, ('flute',), 0, 'calm'),     # ends on A, the dominant: loops into 'Gate'
]
BARS = 8 * len(SECTIONS)
NAMES = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}

def midi(tok):
    m = re.fullmatch(r'([A-G])([b#]?)(\d)', tok)
    return 12 * (int(m[3]) + 1) + NAMES[m[1]] + {'b': -1, '#': 1, '': 0}[m[2]]

def parse(mel):
    """-> list of bars, each [(beat_in_bar, midi_or_None, dur)]"""
    bars = []
    for bar in mel.split(';'):
        b, out = 0.0, []
        for tok in bar.split():
            p, d = tok.split('/')
            out.append((b, None if p == 'r' else midi(p), float(d)))
            b += float(d)
        assert b == 4, bar
        bars.append(out)
    assert len(bars) == 8
    return bars

def bass_events(level, root, fifth):
    """(beat, midi, beats): one source for the audio and the notation"""
    if level == 'calm':
        return [(0, root, 4)]
    if level == 'soft':
        return [(0, root, 1), (1, fifth, 1), (2, root, 1), (3, fifth, 1)]
    return [(0, root, 1), (1, fifth, .5), (1.5, root, .5), (2, root, 1), (3, fifth, .5), (3.5, root + 12, .5)]

# ---------------------------------------------------------------- instruments (mono arrays)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
lp = lambda x, fc: lfilter(*butter(2, fc / (SR / 2), 'low'), x)
hp = lambda x, fc: lfilter(*butter(2, fc / (SR / 2), 'high'), x)
bp = lambda x, lo, hi: lfilter(*butter(2, [lo / (SR / 2), hi / (SR / 2)], 'band'), x)
noise = lambda n: rng.standard_normal(n)

def env(n, a, rel):
    t = np.arange(n) / SR
    e = np.minimum(t / a, 1)
    r = min(int(rel * SR), n)
    e[-r:] *= np.linspace(1, 0, r)
    return e

def harmonics(f, n, weights, vib=0.0, vib_hz=5.5, maxhz=4000, delay=0.25):
    t = np.arange(n) / SR
    ph = np.cumsum(f * (1 + vib * np.sin(2 * np.pi * vib_hz * t) * np.minimum(t / delay, 1))) / SR
    return sum(w * np.sin(2 * np.pi * k * ph) for k, w in weights(max(1, int(maxhz / f))))

def saw(f, dur, bright=3000, a=0.02, rel=0.08, detune=(1.0,), vib=0.0):
    n = int(dur * SR)
    w = sum(harmonics(f * d, n, lambda K: ((k, 1 / k) for k in range(1, K + 1)), vib, maxhz=bright) for d in detune)
    return w / len(detune) * env(n, a, rel)

def flute(f, dur):
    n = int(dur * SR)
    w = harmonics(f, n, lambda K: ((1, 1), (2, .25), (3, .12)), vib=0.006)
    return (w + lp(noise(n), 3000) * 0.04) * env(n, min(0.06, dur * 0.3), 0.08)

def sax(f, dur):
    n = int(dur * SR)
    w = harmonics(f, n, lambda K: ((k, (1 if k % 2 else 0.45) / k) for k in range(1, K + 1)), vib=0.007, maxhz=3000)
    return (w + lp(noise(n), 2500) * 0.05) * env(n, min(0.045, dur * 0.3), 0.07)

def trumpet(f, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    wt = lambda K: ((k, 1 / k) for k in range(1, K + 1))
    w = harmonics(f, n, wt, 0.005, maxhz=2800) + harmonics(f, n, wt, 0.005, maxhz=7000) * np.exp(-t * 10) * 0.6
    return w * env(n, min(0.02, dur * 0.3), 0.05) * 0.6

def violin(f, dur):
    """bowed: slow attack, vibrato that blooms, softly bright"""
    n = int(dur * SR)
    w = sum(harmonics(f * d, n, lambda K: ((k, 1 / k ** 1.1) for k in range(1, K + 1)), 0.008, 5.6, 3500, 0.35) for d in (0.998, 1.002))
    return w / 2 * env(n, min(0.09, dur * 0.4), 0.12) * 0.8

def lute(f, dur):
    """Karplus-Strong plucked string: a noise burst circulating in a damped delay line.
    An allpass in the loop supplies the fractional delay, so the pitch is right to the cent (an integer-length line is
    up to ~17 cents off at A5, which would beat against the flute)."""
    n = int(dur * SR)
    target = SR / f - 0.5            # loop delay needed, minus the half sample of the averaging filter
    L = int(target - 0.5)
    d = target - L                   # fractional part, 0.5 .. 1.5
    C = (1 - d) / (1 + d)            # first-order allpass coefficient for that delay
    x = np.zeros(n)
    x[:L + 2] = lp(noise(L + 2), 2500)  # a softer pluck: mellow, not a buzzy wire
    den = np.zeros(L + 3)
    den[0], den[1] = 1, C
    den[L:L + 3] -= 0.498 * np.array([C, 1 + C, 1])   # y[n] = x[n] - C y[n-1] + g/2 (1+z^-1)(C+z^-1) y[n-L]
    y = lfilter([1], den, x)
    return hp(lp(y / (np.abs(y).max() + 1e-9), 2800), 60) * env(n, 0.001, 0.05)  # hp: the burst leaves a DC offset

def bell(f, dur):
    t = np.arange(int(dur * SR)) / SR
    w = sum(g * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) for r, g, d in ((1, 1, 3.5), (2.76, .5, 6), (5.4, .25, 10), (8.93, .12, 16)))
    return w * env(len(t), 0.001, 0.05) * 0.5

def strings(f, dur, a=0.35, rel=0.7):
    n = int(dur * SR)
    t = np.arange(n) / SR
    w = 0
    for cents, vib_hz, ph0 in ((-9, 5.0, 0.3), (0, 5.4, 1.9), (9, 5.8, 2.7)):
        ph = np.cumsum(f * 2 ** (cents / 1200) * (1 + 0.003 * np.sin(2 * np.pi * vib_hz * t + ph0) * np.minimum(t / 0.5, 1))) / SR
        w = w + sum(np.sin(2 * np.pi * k * ph) / k ** 1.3 for k in range(1, int(1800 / f) + 1))
    return w / 3 * env(n, a, rel) * 0.35

def choir(f, dur):
    n = int(dur * SR)
    w = sum(harmonics(f * d, n, lambda K: ((k, 1 / k) for k in range(1, K + 1)), 0.004, maxhz=4000) for d in (0.995, 1.0, 1.005))
    return (bp(w, 600, 900) + 0.6 * bp(w, 1000, 1400) + 0.15 * w) * env(n, 0.4, 0.5) * 0.6

def pizz(f, dur):
    """soft bass: triangle + a low saw growl, plucky"""
    n = int(dur * SR)
    t = np.arange(n) / SR
    tri = harmonics(f, n, lambda K: ((k, (-1) ** (k // 2) / k ** 2) for k in range(1, K + 1, 2)), maxhz=3000) * 1.6
    gr = harmonics(f, n, lambda K: ((k, 1 / k) for k in range(1, K + 1)), maxhz=800) * 0.4
    return (tri + gr) * np.exp(-t * 3.5) * env(n, 0.004, 0.04)

def kick():
    t = np.arange(int(0.25 * SR)) / SR
    return np.sin(2 * np.pi * np.cumsum(55 + 90 * np.exp(-t * 30)) / SR) * np.exp(-t * 14)

def tock():
    """woodblock-ish rim tap"""
    t = np.arange(int(0.12 * SR)) / SR
    return (np.sin(2 * np.pi * 1100 * t) * np.exp(-t * 70) + 0.5 * np.sin(2 * np.pi * 2300 * t) * np.exp(-t * 110)
            + lp(noise(len(t)), 5000) * np.exp(-t * 600) * 0.4)

def shaker():
    t = np.arange(int(0.07 * SR)) / SR
    return hp(noise(len(t)), 6000) * np.minimum(t / 0.012, 1) * np.exp(-t * 45)

def tambourine():
    t = np.arange(int(0.25 * SR)) / SR
    return (hp(noise(len(t)), 4500) * np.exp(-t * 28) * 0.6 + np.sin(2 * np.pi * 6500 * t) * np.exp(-t * 30) * 0.15
            + np.sin(2 * np.pi * 8700 * t) * np.exp(-t * 36) * 0.1)

def snare():
    t = np.arange(int(0.25 * SR)) / SR
    shell = np.sin(2 * np.pi * np.cumsum(165 * (1 + 0.6 * np.exp(-t * 45))) / SR) * np.exp(-t * 16)
    wires = hp(lp(noise(len(t)), 6500), 1100) * (0.65 * np.exp(-t * 11) + 0.35 * np.exp(-t * 38))
    return shell * 0.75 + wires * 0.7

def drum(m, dur=1.2):
    """calfskin timpani: mallet thump, two body modes, a little pitch fall"""
    t = np.arange(int(dur * SR)) / SR
    ph = np.cumsum(hz(m) * (1 + 0.12 * np.exp(-t * 14))) / SR
    body = np.sin(2 * np.pi * ph) * np.exp(-t * 3.2) + 0.45 * np.sin(3 * np.pi * ph) * np.exp(-t * 5) + 0.2 * np.sin(4 * np.pi * ph) * np.exp(-t * 7)
    return (body + lp(noise(len(t)), 1800) * np.exp(-t * 90) * 0.5) * 1.1

def crash(dur=1.8):
    t = np.arange(int(dur * SR)) / SR
    return hp(noise(len(t)), 4500) * np.exp(-t * 2.4) * 0.5

LEAD = {'flute': (flute, 0.22), 'sax': (sax, 0.3), 'trumpet': (trumpet, 0.2), 'violin': (violin, 0.17),
        'lute': (lute, 0.4), 'bell': (lambda f, d: bell(f * 2, 0.7), 0.16)}

# ---------------------------------------------------------------- mixer
N = int(BARS * 4 * SPB * SR)
TAIL = int(3.5 * SR)
dry = np.zeros((2, N + TAIL))
wet = np.zeros((2, N + TAIL))

def put(t_beat, sig, gain, pan=0.0, send=0.0):
    i = int(t_beat * SPB * SR)
    sig = sig[:N + TAIL - i]
    for ch, side in ((0, -1), (1, 1)):
        g = gain * np.sqrt(0.5 * (1 + side * pan))  # equal-power pan
        dry[ch, i:i + len(sig)] += sig * g
        wet[ch, i:i + len(sig)] += sig * g * send

# ---------------------------------------------------------------- arrangement
SCALE = [12 * o + d for o in range(2, 8) for d in (1, 2, 4, 6, 7, 9, 11)]  # D major, for the harmony voices
RANK = {'calm': 0, 'soft': 1, 'mid': 2, 'full': 3, 'peak': 4}
for s, (label, mel, chords, leads, harm, level) in enumerate(SECTIONS):
    bars = parse(mel)
    chs = chords.split()
    assert len(chs) == 8, chords
    rank = RANK[level]
    to_calm = SECTIONS[(s + 1) % len(SECTIONS)][5] == 'calm'
    for b in range(8):
        base = (s * 8 + b) * 4
        root, fifth, triad = CH[chs[b]]

        # LEAD: the section's instruments in layers; harmony voices a diatonic third / fifth below
        for beat, m, d in bars[b]:
            if m is None:
                continue
            dur = d * SPB * 0.95
            for name in leads:
                fn, g = LEAD[name]
                put(base + beat, fn(hz(m), min(dur, 1.8) if name == 'lute' else dur), g, {'flute': -0.1, 'trumpet': 0.2, 'violin': 0.25}.get(name, 0), 0.3)
            i = max(j for j in range(len(SCALE)) if SCALE[j] <= m)
            for lo, pan in ((2, -0.3), (4, 0.3))[:harm]:
                put(base + beat, violin(hz(SCALE[i - lo]), dur), 0.09, pan, 0.3)
            if rank >= 2 and 'bell' not in leads:   # glockenspiel sparkle on the tune
                put(base + beat, bell(hz(m + 12), 0.6), 0.06, 0.35, 0.5)

        # STRINGS pad: always, warm and slow
        for m in triad:
            put(base, strings(hz(m - 12), 4 * SPB), 0.045 + 0.01 * (rank >= 3), 0, 0.6)

        # HARP / LUTE accompaniment: quarters in calm, then 8th-note arpeggios
        steps = 4 if level == 'calm' else 8
        for i in range(steps):
            put(base + i * 4 / steps, lute(hz(triad[[0, 1, 2, 1, 2, 1, 0, 1][i % 8]] + (12 if level == 'calm' else 0)), SPB * 0.9), 0.17, -0.45, 0.35)

        # BASS
        for beat, m, d in bass_events(level, root, fifth):
            put(base + beat, pizz(hz(m), d * SPB * 0.95), 0.34 if rank else 0.28, 0)

        # BRASS chords and CHOIR in the grand sections
        if rank >= 3:
            for beat, d in ((0, 1.5), (2, 1)) if level == 'full' else ((0, 4),):
                for m in triad:
                    put(base + beat, saw(hz(m - 12), d * SPB, 1500, a=0.05, rel=0.2, detune=(0.997, 1.003)), 0.045, 0.3, 0.3)
        if level == 'peak':
            for m in triad:
                put(base, choir(hz(m - 12), 4 * SPB), 0.1, 0, 0.7)

        # BELL sparkle in the calm bits
        if level == 'calm' and b % 2 == 0:
            put(base, bell(hz(triad[2] + 12), 2.5), 0.12, 0.3, 0.6)

        # PERCUSSION: hand drum & shaker (soft), tambourine & kick (mid), snare, timpani & crash (full, peak)
        if level == 'calm':
            if b % 2 == 0:
                put(base, drum(root), 0.35, 0, 0.3)
        else:
            for k in (0, 2) + ((2.5,) if rank >= 2 else ()):
                put(base + k, kick(), 0.3 + 0.07 * rank)
            for i in range(8):
                put(base + i / 2, shaker(), 0.16 + 0.04 * (i % 2 == 0), 0.35)
            if rank >= 2:
                for k in (0.5, 1.5, 2.5, 3.5):
                    put(base + k, tambourine(), 0.17, 0.4, 0.2)
            for k in (1, 3):
                put(base + k, snare() if rank >= 3 else tock(), 0.3 + 0.05 * rank if rank >= 3 else 0.3, 0.05, 0.15)
            if rank >= 3:
                put(base, drum(root), 0.4 + 0.06 * rank, -0.1, 0.3)
            if b == 0 and rank >= 3:
                put(base, crash(), 0.4, 0, 0.3)
            if b == 7 and rank >= 2 and not to_calm:  # roll into the next section
                for i in range(6):
                    put(base + 3 + i / 6, snare(), 0.14 + 0.05 * i, 0, 0.1)

# ---------------------------------------------------------------- reverb (a warm hall), loop-wrap, normalise, encode
n_ir = int(2.4 * SR)
ir = np.stack([lp(noise(n_ir) * np.exp(-np.arange(n_ir) / SR * 2.3), 5000) * 0.02 for _ in range(2)])
mix = dry + np.stack([oaconvolve(wet[c], ir[c])[:N + TAIL] for c in (0, 1)])
loop = mix[:, :N].copy()
loop[:, :TAIL] += mix[:, N:N + TAIL]          # the last bar's tail rings into bar 1 -> seamless loop
loop = np.tanh(loop * 0.9) / np.tanh(0.9)
loop *= 0.75 / np.abs(loop).max()
assert np.isfinite(loop).all()
os.makedirs(OUT, exist_ok=True)
with sf.SoundFile(os.path.join(OUT, 'Lobby.ogg'), 'w', SR, 2, format='OGG', subtype='VORBIS') as f:
    for i in range(0, N, SR):  # chunked: one huge write overflows libsndfile's stack on this machine
        f.write(loop[:, i:i + SR].T.astype(np.float32))
print('Lobby.ogg: %.1f s, peak %.2f, rms %.3f' % (N / SR, np.abs(loop).max(), np.sqrt((loop ** 2).mean())))

# ---------------------------------------------------------------- MusicXML (same data)
SPELL = {0: ('C', 0), 1: ('C', 1), 2: ('D', 0), 4: ('E', 0), 5: ('F', 0), 6: ('F', 1), 7: ('G', 0), 9: ('A', 0), 10: ('B', -1), 11: ('B', 0)}
TYPE = {1: ('16th', 0), 2: ('eighth', 0), 3: ('eighth', 1), 4: ('quarter', 0), 6: ('quarter', 1), 8: ('half', 0), 12: ('half', 1), 16: ('whole', 0)}

def xnote(m, d, chord=False):
    ty, dot = TYPE[int(d * 4)]
    if m is None:
        pitch = '<rest/>'
    else:
        st, al = SPELL[m % 12]
        pitch = '<pitch><step>%s</step>%s<octave>%d</octave></pitch>' % (st, '<alter>%d</alter>' % al if al else '', m // 12 - 1)
    return '<note>%s%s<duration>%d</duration><type>%s</type>%s</note>' % (
        '<chord/>' if chord else '', pitch, int(d * 4), ty, '<dot/>' if dot else '')

def part(pid, clef, bars_fn, harmony=False):
    out = ['<part id="%s">' % pid]
    for n in range(BARS):
        s, b = divmod(n, 8)
        x = ['<measure number="%d">' % (n + 1)]
        if n == 0:
            x.append('<attributes><divisions>4</divisions><key><fifths>2</fifths></key><time><beats>4</beats>'
                     '<beat-type>4</beat-type></time><clef><sign>%s</sign><line>%d</line></clef></attributes>' % clef)
            if harmony:
                x.append('<direction placement="above"><direction-type><words>Warm and welcoming</words></direction-type></direction>')
        if harmony:
            if b == 0:
                x.append('<direction placement="above"><direction-type><rehearsal>%s</rehearsal></direction-type>'
                         '<sound tempo="%d"/></direction>' % (SECTIONS[s][0], BPM))
            c = SECTIONS[s][2].split()[b]
            alter = {'#': 1, 'b': -1}.get(c[1:2], 0)
            x.append('<harmony><root><root-step>%s</root-step>%s</root><kind text="%s">%s</kind></harmony>' % (
                c[0], '<root-alter>%d</root-alter>' % alter if alter else '', 'm' if c.endswith('m') else '',
                'minor' if c.endswith('m') else 'major'))
        x.append(''.join(bars_fn(s, b)))
        out.append(''.join(x) + '</measure>')
    return ''.join(out) + '</part>'

def lead_bar(s, b):
    return [xnote(m, d) for _, m, d in parse(SECTIONS[s][1])[b]]

def strings_bar(s, b):
    return [xnote(m - 12, 4, i > 0) for i, m in enumerate(CH[SECTIONS[s][2].split()[b]][2])]

def bass_bar(s, b):
    root, fifth, _ = CH[SECTIONS[s][2].split()[b]]
    return [xnote(m, d) for _, m, d in bass_events(SECTIONS[s][5], root, fifth)]

xml = ('<?xml version="1.0" encoding="UTF-8"?><score-partwise version="3.1"><work><work-title>Hall of Dice</work-title></work>'
       '<part-list><score-part id="P1"><part-name>Lead (flute / sax / trumpet / violin / lute)</part-name></score-part>'
       '<score-part id="P2"><part-name>Strings pad</part-name></score-part>'
       '<score-part id="P3"><part-name>Bass</part-name></score-part></part-list>'
       + part('P1', ('G', 2), lead_bar, True) + part('P2', ('G', 2), strings_bar) + part('P3', ('F', 4), bass_bar)
       + '</score-partwise>')
os.makedirs(SCORE_DIR, exist_ok=True)
with open(os.path.join(SCORE_DIR, 'Lobby.musicxml'), 'w', encoding='utf-8') as f:
    f.write(xml)
print('Lobby.musicxml written')
