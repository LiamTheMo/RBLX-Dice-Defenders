"""Roll-cutscene cue sounds into Assets/SFX/roll (or argv[1]): Windup, Whoosh, Accent, Chime, Push, Confirm,
QMark, DarkPulse, RiseTone, Impact, SecretChime. House style of make_ui_sounds.py / make_roll_whirr.py:
44.1 kHz mono, default_rng(7), sine + 2.76x inharmonic overtone chimes, exp decays, short attack/release, OGG Vorbis.
The cutscene retunes cues at play time with PlaybackSpeed (design.md pitch column), so every file is authored at pitch 1.0.
Pure synthesis from noise and sines; no melody and no recorded material. Deterministic.

Usage: python tools/make_roll_cutscene_sounds.py [out_dir]   Needs numpy + soundfile.
Prints name, duration, peak, RMS dBFS, and a sha-free summary used by _roll_job/moderation/audio_check.md.
"""
import os
import sys

import numpy as np
import soundfile as sf

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Assets', 'SFX', 'roll')
rng = np.random.default_rng(7)
PEAK = 0.7  # between UI (0.55) and whirr (0.85)


def T(d):
    return np.arange(int(d * SR)) / SR


def bandnoise(d, f0, f1, q=0.8):
    """White noise through the state-variable bandpass, centre swept exponentially f0 -> f1 over d seconds."""
    t = T(d)
    n = len(t)
    f = f0 * (f1 / f0) ** (t / d)
    F = 2 * np.sin(np.pi * np.minimum(f, 9000) / SR)
    x = rng.standard_normal(n)
    y = np.zeros(n)
    lo = bp = 0.0
    for i in range(n):
        lo += F[i] * bp
        hi = x[i] - lo - q * bp
        bp += F[i] * hi
        y[i] = bp
    return y / np.abs(y).max()


def sweep(d, f0, f1):
    t = T(d)
    f = f0 * (f1 / f0) ** (t / d)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def plink(d, f, decay, over=0.35, attack=0.002):
    t = T(d)
    return (np.sin(2 * np.pi * f * t) + over * np.sin(2 * np.pi * f * 2.76 * t)) * np.exp(-t * decay) * np.minimum(t / attack, 1)


def mix(y, w, start=0.0, g=1.0):
    i = int(start * SR)
    y[i:i + len(w)] += g * w[:max(0, len(y) - i)]


def fade_out(y, rel=0.02):
    n = int(rel * SR)
    y[-n:] *= np.linspace(1, 0, n)
    return y


def save(name, y):
    y = y - y.mean()
    y = PEAK * y / np.abs(y).max()
    sf.write(os.path.join(OUT, name + '.ogg'), y.astype('float32'), SR, format='OGG', subtype='VORBIS')
    rms = 20 * np.log10(np.sqrt(np.mean(y ** 2)))
    print(f'{name}\t{len(y) / SR:.2f}s\tpeak {np.abs(y).max():.2f}\trms {rms:.1f} dBFS')


def build():
    # Windup: low wind rising + a faint rising tone, the build before the spin catches (0 -> stage 1).
    d = 1.2
    t = T(d)
    y = 0.8 * bandnoise(d, 150, 1400) + 0.35 * sweep(d, 90, 260)
    save('Windup', fade_out(y * np.sin(np.pi * 0.5 * t / d) ** 1.5 * np.minimum(t / 0.05, 1), 0.08))

    # Whoosh: ring passes the camera; bell-shaped band sweeping down, quiet body underneath.
    d = 0.55
    t = T(d)
    y = (0.9 * bandnoise(d, 2600, 500) + 0.25 * sweep(d, 220, 110)) * np.sin(np.pi * t / d) ** 2
    save('Whoosh', y)

    # Accent: one stage-colour step. Round plink + octave sparkle, retuned by PlaybackSpeed per stage.
    y = np.zeros(int(0.7 * SR))
    mix(y, plink(0.7, 660, 7), 0, 1.0)
    mix(y, plink(0.4, 1320, 14, 0.2), 0.02, 0.45)
    mix(y, bandnoise(0.12, 4000, 8000) * np.exp(-T(0.12) * 40), 0, 0.2)
    save('Accent', fade_out(y, 0.05))

    # Chime: reveal bell, two partials plus a stacked fifth, long ring; rarity set by pitch/volume at play time.
    y = np.zeros(int(1.6 * SR))
    mix(y, plink(1.6, 1046.5, 3.2, 0.4, 0.003), 0, 1.0)
    mix(y, plink(1.6, 1568, 4.2, 0.3, 0.003), 0.015, 0.45)
    mix(y, plink(1.6, 2093, 5.5, 0.2, 0.003), 0.03, 0.25)
    save('Chime', fade_out(y, 0.1))

    # Push: camera into the die; rising whoosh that swells to the cut + low sub rise.
    d = 0.9
    t = T(d)
    y = (0.9 * bandnoise(d, 300, 3500) + 0.5 * sweep(d, 70, 180)) * (t / d) ** 1.4 * np.minimum((d - t) / 0.04, 1)
    save('Push', y)

    # Confirm: soft two-note UI settle (not a melody: two plinks a fifth apart, same as UiOpen family).
    y = np.zeros(int(0.5 * SR))
    mix(y, plink(0.4, 784, 9, 0.25), 0, 1.0)
    mix(y, plink(0.4, 1175, 9, 0.25), 0.07, 0.8)
    save('Confirm', fade_out(y, 0.05))

    # QMark: the "?" pop; bubbly scoop up into a short tone, retuned x1 / 1.189 / 1.414 per mark.
    d = 0.35
    t = T(d)
    f = 420 * (1 + 0.5 * np.exp(-t * 40))
    y = (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.2 * np.sin(4 * np.pi * np.cumsum(f) / SR)) * np.exp(-t * 12) * np.minimum(t / 0.004, 1)
    mix(y, plink(0.2, 1500, 40, 0.2), 0, 0.3)
    save('QMark', fade_out(y, 0.03))

    # DarkPulse: slow sub throb in the black, one heartbeat-like swell, no noise.
    d = 1.4
    t = T(d)
    y = (np.sin(2 * np.pi * 48 * t) + 0.3 * np.sin(2 * np.pi * 96 * t)) * np.sin(np.pi * np.minimum(t / 0.7, 1)) ** 2 * np.exp(-np.maximum(t - 0.5, 0) * 2.5)
    save('DarkPulse', fade_out(y, 0.1))

    # RiseTone: slow rising tension tone with a growing shimmer, tuned to nothing in particular.
    d = 1.5
    t = T(d)
    y = (sweep(d, 110, 440) + 0.4 * sweep(d, 221, 884) + 0.25 * bandnoise(d, 2000, 7000)) * (t / d) ** 2 * np.minimum((d - t) / 0.03, 1)
    save('RiseTone', y)

    # Impact: pitch-dropping thump + filtered noise click, house accent from KNOWLEDGE_A1 section C.
    d = 1.0
    t = T(d)
    f = 40 + 90 * np.exp(-t * 18)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 4.5) * np.minimum(t / 0.002, 1)
    mix(y, bandnoise(0.06, 3000, 600) * np.exp(-T(0.06) * 60), 0, 0.5)
    mix(y, bandnoise(0.5, 900, 200) * np.exp(-T(0.5) * 9), 0, 0.3)
    save('Impact', fade_out(y, 0.08))

    # SecretChime: the red reveal; long bell with a stacked fifth and a slow bloom of detuned air.
    d = 2.4
    t = T(d)
    y = np.zeros(len(t))
    mix(y, plink(d, 880, 1.6, 0.45, 0.004), 0, 1.0)
    mix(y, plink(d, 1318.5, 2.0, 0.35, 0.004), 0.02, 0.6)
    mix(y, plink(d, 1760, 2.6, 0.25, 0.004), 0.04, 0.4)
    y += 0.18 * (np.sin(2 * np.pi * 440 * t) + np.sin(2 * np.pi * 441.5 * t)) * np.sin(np.pi * t / d) ** 2
    save('SecretChime', fade_out(y, 0.15))


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    build()
