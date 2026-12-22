"""Render original, short, dry combat sound layers for use by the game's cue mixer."""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

RATE = 44100
ROOT = Path(__file__).resolve().parents[2] / 'Assets' / 'SFX' / 'combat'
RNG = np.random.default_rng(7721)


def time(seconds):
    return np.arange(round(RATE * seconds)) / RATE


def sweep(t, a, b):
    frequency = a * (b / a) ** (t / max(t[-1], 1 / RATE))
    return np.sin(2 * np.pi * np.cumsum(frequency) / RATE)


def noise(t, low, high):
    sos = signal.butter(3, [low, high], btype='bandpass', fs=RATE, output='sos')
    x = signal.sosfilt(sos, RNG.normal(0, 1, len(t)))
    return x / max(np.max(np.abs(x)), 0.01)


def env(t, attack, decay):
    return np.minimum(t / attack, 1) * np.exp(-t / decay)


def write(name, x):
    length = min(len(x) // 4, round(RATE * .035))
    x[-length:] *= np.linspace(1, 0, length)
    x = np.tanh(1.25 * x)
    x *= .82 / max(.01, np.max(np.abs(x)))
    wavfile.write(ROOT / f'{name}.wav', RATE, np.int16(x * 32767))


def main():
    ROOT.mkdir(parents=True, exist_ok=True)
    t = time(.32)
    write('Strike', (.65*sweep(t, 210, 54) + .40*noise(t, 250, 4300))*env(t, .002, .058))
    t = time(.55)
    write('Blade', (.7*noise(t, 1100, 9300) + .28*sweep(t, 1700, 380) + .13*np.sin(2*np.pi*2500*t))*env(t, .035, .115))
    t = time(.65)
    write('Stone', (.6*sweep(t, 140, 34) + .55*noise(t, 70, 2400) + .17*noise(t, 4400, 8200))*env(t, .004, .18))
    t = time(.45)
    write('Electric', (.7*noise(t, 650, 9000) + .45*sweep(t, 120, 1800))*env(t, .004, .1)*(0.35+.65*np.sin(2*np.pi*92*t)**8))
    t = time(.8)
    write('Flame', (.75*noise(t, 170, 3600) + .23*noise(t, 4000, 8700) + .3*sweep(t, 92, 41))*env(t, .035, .23))
    t = time(.64)
    write('Water', (.48*noise(t, 380, 4600) + .46*sweep(t, 950, 175) + .22*sweep(t, 700, 290))*env(t, .028, .19)*(0.65+0.35*np.sin(2*np.pi*19*t)))
    t = time(.72)
    write('Crystal', sum(np.sin(2*np.pi*f*t)*a*np.exp(-t/d) for f,a,d in [(830,.6,.24),(1385,.35,.19),(2076,.26,.16),(3075,.15,.10)])*np.minimum(t/.005,1))
    t = time(.7)
    write('Toxin', (.44*noise(t, 160, 1900)+.38*sweep(t, 250, 65)+.22*sweep(t, 850, 180))*env(t, .015, .24)*(0.6+0.4*np.sin(2*np.pi*13*t)))
    t = time(.68)
    write('Wind', (.83*noise(t, 220, 5700)+.16*sweep(t, 240, 760))*env(t, .11, .19))
    t = time(.85)
    write('Shadow', (.55*sweep(t, 90, 29)+.38*noise(t, 90, 780)+.16*sweep(t, 442, 81))*env(t, .06, .26))
    t = time(.65)
    write('Machine', (.5*sweep(t, 230, 780)+.3*noise(t, 700, 5000)+.20*np.sin(2*np.pi*110*t))*env(t, .015, .18)*(0.4+.6*np.sin(2*np.pi*30*t)**4))
    t = time(.92)
    write('Chime', sum(np.sin(2*np.pi*f*t)*a*np.exp(-t/d) for f,a,d in [(523,.5,.36),(784,.34,.29),(1047,.26,.2),(1568,.15,.17)])*np.minimum(t/.006,1))
    t = time(.46)
    write('Pop', (.68*sweep(t, 380, 100)+.23*noise(t, 900, 5000))*env(t, .003, .085))
    t = time(1.1)
    write('Charge', (.42*sweep(t, 95, 610)+.35*noise(t, 380, 3800)+.17*sweep(t, 190, 1220))*np.minimum(t/.7,1)*np.exp(-np.maximum(t-.82,0)/.14))
    t = time(1.2)
    write('Impact', (.66*sweep(t, 130, 27)+.45*noise(t, 90, 3500)+.2*noise(t, 3300, 9500))*env(t,.003,.23))
    t = time(.85)
    write('Sparkle', sum(np.sin(2*np.pi*f*t)*a*np.exp(-t/d) for f,a,d in [(1320,.5,.15),(1770,.32,.20),(2360,.25,.16),(3500,.12,.10)])*np.minimum(t/.005,1))


if __name__ == '__main__':
    main()
