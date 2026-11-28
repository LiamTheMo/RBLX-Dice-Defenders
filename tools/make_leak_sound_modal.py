"""Generate EnemyLeak_modal.ogg (Assets/SFX/game, or the directory in argv[1]): the "tack" when an enemy slips into the exit portal.
A stick striking a block of hard wood, built the physical way: one tiny noisy impulse (the strike) excites a handful of
damped resonators (the wood's modes), so it rings like a real object instead of a sine tone. A short click on top gives
the sharp front edge, and a quick low knock gives it the weight of damage.

Usage: python tools/make_leak_sound.py [out_dir]   Needs numpy, scipy, soundfile.
"""
import os
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, lfilter

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Assets', 'SFX', 'game', 'v1')
rng = np.random.default_rng(8)
N = int(0.2 * SR)
lp = lambda x, fc: lfilter(*butter(2, fc / (SR / 2), 'low'), x)

# the strike: ~1.5 ms of dull noise shaped like a half-sine, so it excites the modes without hiss
n_hit = int(0.0015 * SR)
hit = np.zeros(N)
hit[:n_hit] = lp(rng.standard_normal(n_hit), 6000) * np.sin(np.pi * np.arange(n_hit) / n_hit)
hit[:n_hit] += np.sin(np.pi * np.arange(n_hit) / n_hit)

def mode(x, freq, decay, gain):
    """two-pole resonator ringing at `freq` Hz; amplitude falls to 1/e in `decay` seconds"""
    r = np.exp(-1 / (decay * SR))
    th = 2 * np.pi * freq / SR
    out = lfilter([1], [1, -2 * r * np.cos(th), r * r], x)
    return out / np.abs(out).max() * gain  # every mode starts at its own `gain`, whatever its pitch

# hard wood: a strong mid mode (the "tack"), upper modes that die fast, and a short low knock for body
y = (
    mode(hit, 880, 0.030, 1.0)
    + mode(hit, 1560, 0.022, 0.7)
    + mode(hit, 2750, 0.014, 0.35)
    + mode(hit, 4300, 0.008, 0.18)
    + mode(hit, 310, 0.018, 0.2)
)
y *= 1 / np.abs(y).max()
click = lp(rng.standard_normal(N), 5000) * np.exp(-np.arange(N) / SR * 900) * 0.35  # ~1 ms bright edge
y = y + click
y *= 0.8 / np.abs(y).max()
y[-int(0.02 * SR):] *= np.linspace(1, 0, int(0.02 * SR))
os.makedirs(OUT, exist_ok=True)
sf.write(os.path.join(OUT, 'EnemyLeak_modal.ogg'), y.astype(np.float32), SR, format='OGG', subtype='VORBIS')
print('EnemyLeak_modal.ogg %.2f s' % (len(y) / SR))
