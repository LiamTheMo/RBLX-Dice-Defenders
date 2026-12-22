"""Standalone interface bank. Run with Python 3, numpy, scipy and soundfile."""
import json

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

from render_game_feedback import (
    OUT, RATE, band, blank, bloom, clock, hall, layer, noise, normalized,
    rush, seed, taper,
)


def clasp(f):
    # A single soft catch. Its upper modes die away before the brushed tail.
    t = clock(.044)
    attack = noise(t, 1240, 8700) * np.exp(-t * 298)
    x = .38 * taper(attack, .00023, .003)
    layer(x, bloom(f, .007, (1, 1.62, 2.3, 4.13, 6.9), .07))
    layer(x, bloom(1.68 * f, .004, (1, 1.47, 2.55)), .009, .31)
    return normalized(x)


def silk(length, reverse=False):
    a, b = (2910, 600) if reverse else (720, 3090)
    return rush(length, a, b, .32) + rush(length, a * 1.42, b * 1.6, .48) * .31


def shine(length, f):
    # The bowed shimmer swells in behind the contact, with no pitched attack.
    t = clock(length)
    x = blank(length)
    for factor, amp in ((1, 1), (1.5, .84), (2.001, .56), (3.01, .24)):
        for detune in (.992, 1.007):
            x += np.sin(2 * np.pi * t * f * factor * detune) * amp
    env = (1 - np.exp(-t / .024)) * np.exp(-4.8 * t / length)
    return normalized(x * env)


def render():
    seed("paper charm")
    x = blank(.088)
    layer(x, silk(.072), 0, .54)
    layer(x, clasp(1420), .004, .29)
    layer(x, shine(.064, 1318), .007, .25)
    yield "UiHover", x, .067, 1
    x = blank(.15)
    layer(x, clasp(890))
    layer(x, silk(.096), .002, .46)
    layer(x, shine(.113, 880), .002, .31)
    yield "UiClick", x, .17, 1
    for opening in (True, False):
        x = blank(.42 if opening else .32)
        layer(x, clasp(827 if opening else 715))
        layer(x, silk(.202 if opening else .174, not opening), .002, .61)
        layer(x, shine(.31 if opening else .245, 587 if opening else 440), .009, .48)
        if opening:
            layer(x, shine(.266, 1174), .096, .32)
        else:
            layer(x, clasp(645), .084, .45)
        yield "UiOpen" if opening else "UiClose", x, .215, 2
    for i, freq in enumerate((740, 880, 988), 1):
        x = blank(.175)
        layer(x, silk(.118), 0, .81)
        layer(x, clasp(freq), .009, .59)
        layer(x, shine(.151, freq), .006, .43)
        yield f"UiPop{i}", x, .122, 1


def main():
    OUT.mkdir(exist_ok=True, parents=True)
    bank = "UiFeedbackV2"
    gap = np.zeros(round(.22 * RATE), dtype=np.int16)
    chunks, cursor, manifest, cues = [gap], len(gap), {}, {}
    for name, x, gain, priority in render():
        x = hall(band(x, 355, 8400), .42, .25)
        x = taper(normalized(np.tanh(x * 1.64)), .0004, .017) * .71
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
                    ("UiPop3", 1.62), ("UiHover", 2.01), ("UiHover", 2.12),
                    ("UiHover", 2.23), ("UiClick", 2.45), ("UiClose", 2.84)):
        layer(demo, cues[key], at)
    sf.write(OUT / "UiFeedbackV2_Audition.wav", normalized(demo) * .75, RATE)


if __name__ == "__main__":
    main()
