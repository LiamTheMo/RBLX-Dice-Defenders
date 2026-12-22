"""Original Flash Step movement bank. Requires numpy, scipy and soundfile."""
import json

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

from render_game_feedback import OUT, RATE, band, blank, clock, layer, normalized, phase, rush, seed, taper


def finish(x, peak):
    x = band(band(x, 420, 8900), 430, 9800)
    return peak * normalized(taper(np.tanh(x * 1.38), .003, .025))


def render():
    seed("FlashStepV2")
    # The pressure crest passes before the silhouette vanishes at 60 ms.
    x = blank(.22)
    layer(x, rush(.162, 4400, 555, .165))
    layer(x, rush(.075, 1050, 6920, .39), 0, .53)
    layer(x, rush(.189, 1450, 615, .34), .029, .74)
    t = clock(.074)
    pitch = 670 + 2080 * np.exp(-t / .035)
    layer(x, taper(np.sin(phase(pitch)), .015, .058), .008, .21)
    yield "FlashVanish", finish(x, .60), .22

    # A soft trailing gust opens into three drifting partials as the coat clears.
    x = blank(.26)
    layer(x, rush(.188, 1240, 510, .12))
    layer(x, rush(.184, 3100, 1200, .22), .001, .28)
    t = clock(.236)
    for hz, gain in ((1174.66, .32), (1760, .21), (2354, .067)):
        p = phase(hz * (1 - .054 * np.exp(-t / .018)))
        layer(x, taper(np.sin(p) * np.exp(-t / .074), .036, .065), .008, gain)
    yield "FlashArrival", finish(x, .355), .19


def main():
    bank = "FlashStepV2"
    gap = blank(.22)
    chunks, cursor, manifest = [gap], len(gap), {}
    for name, x, gain in render():
        assert np.max(np.abs(resample_poly(x, 4, 1))) < .8
        manifest[name] = dict(bank=bank, start=round(cursor / RATE, 6),
                              finish=round((cursor + len(x)) / RATE, 6),
                              gain=gain, priority=2)
        chunks.extend((x, gap))
        cursor += len(x) + len(gap)
    OUT.mkdir(exist_ok=True, parents=True)
    sf.write(OUT / (bank + ".wav"), np.concatenate(chunks), RATE, subtype="PCM_16")
    (OUT / (bank + ".json")).write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
