"""Standalone interface bank. Run with Python 3, numpy, scipy and soundfile."""
import json

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

from render_game_feedback import (
    OUT, RATE, band, blank, clock, layer, noise, normalized, phase, seed, taper,
)


def felt(length, frequency, decay, glide=1.0):
    """Rounded resonant note with a damped, tactile onset."""
    t = clock(length)
    p = phase(frequency * glide ** (t / length))
    partials = (np.sin(p) + .32 * np.sin(p * 2.01) * np.exp(-t / .034)
                + .11 * np.sin(p * 3.02) * np.exp(-t / .019))
    envelope = (1 - np.exp(-t / .0035)) * np.exp(-t / decay)
    return taper(partials * envelope, .003, .015)


def brush(length, opening):
    """An airy fabric motion without a sharp noise spike."""
    t = clock(length)
    progress = t / length
    low = noise(t, 300, 980)
    high = noise(t, 950, 2600)
    mix = progress if opening else 1 - progress
    x = low * (1 - mix) + high * mix * .56
    return taper(x * np.sin(np.pi * progress) ** 1.8, .012, .025)


def veil(length, frequency, glide):
    """A smooth, faintly magical glide with a restrained upper fifth."""
    t = clock(length)
    progress = t / length
    contour = 1 - (1 - progress) ** 2
    p = phase(frequency * glide ** contour)
    x = np.sin(p) + .26 * np.sin(p * 1.5) + .14 * np.sin(p * 2.002)
    return taper(x * np.sin(np.pi * progress) ** 1.45, .012, .027)


def pulse_click(frequency):
    """A distinct short electronic snap above the airy resonance."""
    t = clock(.046)
    p = phase(frequency * (1 + .38 * np.exp(-t / .006)))
    upper = np.sin(p * 1.53) * np.exp(-t / .009)
    tone = (np.sin(p + .45 * np.sin(p * 1.7)) + .48 * upper) * np.exp(-t / .014)
    edge = normalized(noise(t, 2600, 7000)) * np.exp(-t / .007)
    x = tone + .72 * edge
    return normalized(taper(x, .0008, .009))


def render():
    seed("arcane interface pulse")

    x = blank(.075)
    layer(x, felt(.063, 784, .018, 1.055), .002, .75)
    layer(x, brush(.054, True), 0, .36)
    layer(x, pulse_click(2370), .003, .68)
    yield "UiHover", x, .066, 1

    x = blank(.106)
    layer(x, felt(.093, 523.25, .026, .89), 0, 1)
    layer(x, felt(.064, 1046.50, .015, .97), .004, .29)
    layer(x, brush(.046, False), 0, .30)
    layer(x, pulse_click(2050), .001, 1.60)
    yield "UiClick", x, .177, 1

    x = blank(.285)
    layer(x, brush(.211, True), .009, .60)
    layer(x, veil(.251, 293.66, 1.49), .012, .80)
    layer(x, felt(.178, 587.33, .053), .075, .34)
    layer(x, felt(.134, 880, .032), .121, .16)
    layer(x, pulse_click(2310), .003, 1.34)
    yield "UiOpen", x, .185, 2

    x = blank(.218)
    layer(x, brush(.174, False), 0, .58)
    layer(x, veil(.191, 440, .70), 0, .79)
    layer(x, felt(.116, 293.66, .037, .92), .085, .33)
    layer(x, pulse_click(1860), .003, 1.31)
    yield "UiClose", x, .177, 2

    for i, freq in enumerate((587.33, 659.25, 783.99), 1):
        x = blank(.119)
        layer(x, felt(.105, freq, .032, 1.03), 0, 1)
        layer(x, felt(.073, freq * 1.5, .018), .012, .25)
        layer(x, brush(.056, True), .002, .25)
        layer(x, pulse_click(freq * 3.1), .004, .72)
        yield f"UiPop{i}", x, .093, 1


def main():
    OUT.mkdir(exist_ok=True, parents=True)
    bank = "UiFeedbackV5"
    gap = np.zeros(round(.22 * RATE), dtype=np.int16)
    chunks, cursor, manifest, cues = [gap], len(gap), {}, {}
    for name, x, gain, priority in render():
        x = band(x, 170, 6800)
        x = taper(normalized(x), .0012, .019) * .72
        assert abs(resample_poly(x, 4, 1)).max() < .9
        manifest[name] = dict(bank=bank, start=round(cursor / RATE, 6),
                              finish=round((cursor + len(x)) / RATE, 6),
                              gain=gain, priority=priority)
        chunks.extend((np.rint(x * 32767).astype(np.int16), gap))
        cursor += len(x) + len(gap)
        cues[name] = x * gain
    sf.write(OUT / (bank + ".wav"), np.concatenate(chunks), RATE)
    (OUT / (bank + ".json")).write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    demo = blank(3.3)
    for key, at in (("UiHover", .02), ("UiHover", .23), ("UiClick", .45),
                    ("UiOpen", .87), ("UiPop1", 1.26), ("UiPop2", 1.44),
                    ("UiPop3", 1.62), ("UiHover", 1.93), ("UiHover", 1.98),
                    ("UiHover", 2.03), ("UiClick", 2.45), ("UiClose", 2.84)):
        layer(demo, cues[key], at)
    sf.write(OUT / (bank + "_Audition.wav"), normalized(demo) * .75, RATE)


if __name__ == "__main__":
    main()
