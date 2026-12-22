"""Render only the 12 s Secret Eclipse alternate ending.

Run python -B tools/audio/render_secret_eclipse.py with the original shrine
masters present. The existing Secret take remains the fallback.
"""
import hashlib
import json

import numpy as np
import soundfile as sf

import render_combat_banks as dsp
from render_shrine import (
    OUT, SR, BELL, GLASS, blank, breath, clock, drum, hz, master, noise,
    phase, place, save, seed, sparkle, strike, taper,
)


NAME = "SecretEclipse"
BEATS = (5, 5.6, 6.2)
REST = (7, 7.55)


def heartbeat(out, at, step):
    # The second, quieter valve closure gives the pulse a natural double beat.
    for delay, f, gain in ((0, 66 - 3 * step, .76), (.157, 83 - 4 * step, .478)):
        t = clock(.34)
        p = phase(f * (1 + .65 * np.exp(-t / .029)))
        pulse = np.sin(p) + .41 * np.sin(1.94 * p) + .21 * np.sin(2.51 * p)
        pulse += .36 * noise(t, 79, 354) * np.exp(-t / .051)
        place(out, taper(pulse * np.exp(-t / .066), .005), at + delay, gain)
    # Each darkened light leaves a smaller, lower remnant of the bright chord.
    t = clock(.39)
    f = hz([14, 7, 0][step])
    p = phase(f * 2 ** (-.61 * (t / .39) ** 1.4))
    light = np.sin(p) + .29 * np.sin(2.021 * p)
    place(out, taper(light * np.exp(-t / .117), .004), at, .097, (-1) ** step * .32)
    place(out, dsp.air(.36, 3250, 217, .15), at, .072, (-1) ** step * .53)


def collapse(out):
    for step, at in enumerate(BEATS):
        heartbeat(out, at, step)
    t = clock(.7)
    u = t / .7
    for side in (-1, 1):
        # Reverse the glass trails while drawing both sides into the center.
        pan = side * .85 * (1 - u)
        rush = dsp.air(.7, 168, 5100, .018)[::-1]
        place(out, rush + .3 * noise(t, 99, 670) * u ** 2, 6.3, .229, pan)
        p = phase((485 + side * 11) * 2 ** (-2.95 * u ** 1.49))
        place(out, np.sin(p) * u ** 1.7, 6.3, .185, pan)
        for i, n in enumerate([19, 14, 7, 2, -5]):
            length = .34 - .038 * i
            place(out, strike(hz(n), length / 5, GLASS)[::-1],
                  6.3 + .125 * i, .088, side * (.86 - .15 * i))


def rip(out):
    # The rising, thin blade harmonic crosses the stereo image in one stroke.
    t = clock(.128)
    p = phase(1710 + 2760 * (1 - np.exp(-t / .021)))
    edge = np.sin(p) + .42 * np.sin(1.59 * p) + .61 * noise(t, 3900, 10500)
    place(out, taper(edge * np.exp(-t / .031), .00032), REST[1], .278,
          np.linspace(-.61, .84, len(t)))
    place(out, dsp.air(.149, 6100, 930, .102), REST[1], .269, .36)
    place(out, strike(hz(31), .081, (1, 2.007, 3.17), -.09), 7.586, .076, .61)
    t = clock(.8)
    boom = phase(49 + 121 * np.exp(-t / .029))
    place(out, taper((np.sin(boom) + .52 * np.sin(2.08 * boom)) * np.exp(-t / .29)), 8, .583)
    place(out, dsp.air(.55, 1280, 97, .041), 8, .264)
    for side in (-1, 1):
        for i in range(12):
            crack = strike(dsp.rng.uniform(215, 780), .017, dsp.HIDE, .43)
            place(out, crack, 8 + .183 * (i / 12) ** 1.3, .109, side * i / 12)


def water(out):
    t = clock(1.3)
    u = t / 1.3
    for f, side in ((73.4, -.27), (109.7, .35), (155.6, -.56)):
        p = phase(f * (1 + .008 * np.sin(16 * t) + .11 * u ** 6))
        place(out, taper((np.sin(p) + .39 * np.sin(2.006 * p)) * (.45 + u), .175), 8, .166, side)
    for side in (-1, 1):
        place(out, dsp.air(1.3, 186, 3620, .983), 8, .125, .56 * side)
        place(out, dsp.droplets(1.21, 940, 23, "bubble"), 8.091, .085, .71 * side)
    for i, at in enumerate([8.156, 8.371, 8.53, 8.759]):
        drop = strike(hz(14 + i * 2), .049, (1, 2.013), -.54)
        place(out, drop, at, .118, (-1) ** i * .43)
        place(out, drop, at + .072, .039, (-1) ** (i + 1) * .59)
    for i, n in enumerate([0, 7, 14, 19, 24]):
        place(out, strike(hz(n), .147, GLASS)[::-1], 8.173 + i * .093, .118, (-1) ** i * .44)


def flood(out):
    drum(out, 9.3, .91, 56)
    place(out, dsp.air(.96, 155, 62, .042), 9.3, .314)
    for side in (-1, 1):
        place(out, dsp.droplets(.88, 2470, 88, "ice"), 9.3, .184, side * .76)
        place(out, dsp.droplets(.66, 331, 46, "stone"), 9.304, .169, side * .5)
        place(out, dsp.air(.49, 6840, 1380, .036), 9.3, .176, side * .66)
    # The minor second in the drone resolves into an open D major voicing.
    for i, n in enumerate([-12, -5, 4, 7, 14]):
        pan = (-1) ** i * (.09 + .14 * i)
        breath(out, 9.4, n, 1.19, .184, pan, True)
        place(out, strike(hz(n), .24, (1, 2.004, 3.013), .001), 9.4 + .026 * i, .15, pan)
    drum(out, 10.1, .696, 73)
    drum(out, 10.26, .336, 97)
    for i, n in enumerate([-12, 0, 7, 12, 16]):
        pan = (-1) ** i * (.21 + i * .093)
        breath(out, 10.1, n, 1.466, .151, pan, True)
        place(out, strike(hz(n), .312, BELL, .004), 10.1, .135, pan)
    sparkle(out, 10.14, [12, 14, 19, 21, 24, 31], .082, .17, .177)
    breath(out, 10.507, 12, .911, .138, -.26)
    # The ensemble recedes first, leaving the confirmation audible in the tail.
    out[11 * SR:] *= np.linspace(1, 0, SR)[:, None] ** 1.75
    place(out, strike(hz(12), .149, BELL, .002), 11.5, .13)
    place(out, strike(hz(24), .094, GLASS, .002), 11.545, .061, .17)


def render():
    seed(NAME)
    out = blank(12)
    collapse(out)
    rip(out)
    water(out)
    flood(out)
    out = master(out, end=.222)
    # A sub-millisecond ramp removes the discontinuity without a reverb tail.
    a, b = [round(t * SR) for t in REST]
    out[a-30:a] *= np.linspace(1, 0, 30)[:, None]
    out[a:b] = 0
    # Preserve the bright false ending exactly until the first blackout.
    source, rate = sf.read(OUT / "Secret.wav", frames=5 * SR)
    assert rate == SR
    fade = round(.04 * SR)
    source[-fade:] *= np.linspace(1, 0, fade)[:, None]
    out[:len(source)] = source
    return out


def main():
    originals = json.loads((OUT / "uploads.json").read_text())
    for name, record in originals.items():
        if name == NAME:
            continue
        assert hashlib.sha256((OUT / f"{name}.wav").read_bytes()).hexdigest() == record["sha256"]
    info = save(NAME, render())
    x, rate = sf.read(OUT / f"{NAME}.wav")
    assert rate == SR and x.shape == (12 * SR, 2) and info["peakDbTP"] <= -2
    intro, _ = sf.read(OUT / "Cues.wav", start=round(3.5 * SR), frames=round(.3 * SR))
    assert np.array_equal(intro, x[:len(intro)])
    a, b = [round(t * SR) for t in REST]
    assert not np.any(x[a:b]) and not np.any(x[-1])
    assert np.max(abs(x[a-220:a])) > .08 and np.max(abs(x[b:b+220])) > .08
    for at in (*BEATS, 7.55, 8, 9.3, 10.1, 11.5):
        assert np.max(abs(x[round(at * SR):round((at + .042) * SR)])) > .125
    info.update(file=f"{NAME}.wav", sampleRate=rate, channels=2,
                opening={"file": "Secret.wav", "sha256": originals["Secret"]["sha256"],
                         "chimes": [.6, 1.8, 3, 4.2], "falseBurst": 4.6},
                heartbeats=BEATS, suction=[6.3, 7], silence=REST, silentFrames=b-a,
                bladeSlice=7.55, tear=8, waterAndDrone=[8, 9.3], shatter=9.3,
                bloom=9.4, awakening=10.1, fade=[11, 12], confirm=11.5)
    (OUT / f"{NAME}.json").write_text(json.dumps(info, indent=2) + "\n")


if __name__ == "__main__":
    main()
