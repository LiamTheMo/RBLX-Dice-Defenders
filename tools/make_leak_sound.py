"""Generate EnemyLeak.ogg (Assets/SFX/game, or the directory in argv[1]): a round "PO" like the start of "pop".
A bilabial pop is a short, rounded, low-mid burst: the lips release (a tiny puff of air), and an "o" tone snaps down in
pitch and stops almost at once. Same bubbly family as the menu sounds in make_ui_sounds.py.

Usage: python tools/make_leak_sound.py [out_dir]   Needs numpy, scipy, soundfile.
"""
import os
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, lfilter

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Assets', 'SFX', 'game')
rng = np.random.default_rng(6)
N = int(0.16 * SR)
t = np.arange(N) / SR
lp = lambda x, fc: lfilter(*butter(2, fc / (SR / 2), 'low'), x)

# the "o": a sine that falls from ~620 Hz to ~250 Hz in about 45 ms, with a little second harmonic for roundness
f = 250 + 370 * np.exp(-t * 55)
ph = np.cumsum(f) / SR
tone = (np.sin(2 * np.pi * ph) + 0.25 * np.sin(4 * np.pi * ph)) * np.exp(-t * 32) * np.minimum(t / 0.002, 1)
# the "p": the lips letting go, a soft ~6 ms puff of air (low-passed so it is breath, not a hiss)
puff = lp(rng.standard_normal(N), 3000) * np.exp(-t * 300) * 0.5
# a hint of chest under the pop so it still reads as damage
chest = np.sin(2 * np.pi * 110 * t) * np.exp(-t * 40) * 0.25

y = tone + puff + chest
y *= 0.8 / np.abs(y).max()
y[-int(0.012 * SR):] *= np.linspace(1, 0, int(0.012 * SR))  # a pop ends, it does not ring
os.makedirs(OUT, exist_ok=True)
sf.write(os.path.join(OUT, 'EnemyLeak.ogg'), y.astype(np.float32), SR, format='OGG', subtype='VORBIS')
print('EnemyLeak.ogg %.2f s' % (len(y) / SR))
