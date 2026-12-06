"""Generate EnemyLeak.ogg (Assets/SFX/game, or the directory in argv[1]) from the game's own dice hit sound: the same
tick, played back slower so it drops in pitch (a deep, heavy version of the hit players already hear), with a sub thump
under it for weight. Reads Assets/SFX/game/dice_hit_2.wav.

Usage: python tools/make_leak_sound.py [out_dir]   Needs numpy, scipy, soundfile.
"""
import os
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, lfilter, resample_poly

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', 'Assets', 'SFX', 'game')
V1 = os.path.join(GAME, 'v1')
OUT = sys.argv[1] if len(sys.argv) > 1 else V1
SR = 44100

src, sr = sf.read(os.path.join(GAME, 'dice_hit_2.wav'))
src = src if src.ndim == 1 else src.mean(1)
src = resample_poly(src, SR, sr)  # to the project rate

N = int(0.4 * SR)
lp = lambda x, fc: lfilter(*butter(2, fc / (SR / 2), 'low'), x)

def slowed(num: int, den: int, gain: float, cutoff: float | None = None):
    """the hit stretched num/den times: pitch x den/num, length x num/den; optionally low-passed"""
    x = resample_poly(src, num, den) * gain
    if cutoff:
        x = lp(x, cutoff)
    out = np.zeros(N)
    out[:min(N, len(x))] = x[:N]
    return out

t = np.arange(N) / SR
thump = np.sin(2 * np.pi * np.cumsum(70 + 40 * np.exp(-t * 35)) / SR) * np.exp(-t * 14)  # ~70 Hz sub: the weight of a lost life
# TACK: the hit itself, only a little lower (x0.75) and fully bright, so the front edge stays crisp.
# BODY: the same hit an octave down, filtered, so the sound is deep without being the only thing you hear.
rng = np.random.default_rng(4)
click = lfilter(*butter(2, 2500 / (SR / 2), 'high'), rng.standard_normal(N)) * np.exp(-t * 1200) * 0.25  # ~2 ms wooden edge, kept small (a loud one sounds like a shot)
y = slowed(4, 3, 1.4) + slowed(2, 1, 0.7, 2500) + thump * 0.06 + click
y *= 0.8 / np.abs(y).max()
y[-int(0.06 * SR):] *= np.linspace(1, 0, int(0.06 * SR))
os.makedirs(OUT, exist_ok=True)
sf.write(os.path.join(OUT, 'EnemyLeak_dicehit.ogg'), y.astype(np.float32), SR, format='OGG', subtype='VORBIS')
print('EnemyLeak_dicehit.ogg %.2f s' % (len(y) / SR))
