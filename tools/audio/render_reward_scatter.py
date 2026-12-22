"""Render just the two reward launch sounds, leaving the original bank intact.

Run with Python 3, numpy, scipy and soundfile. The 60 ms item spacing is
shorter than the tail, so give the fan a soft attack and avoid repeated notes.
"""
import json

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

from render_game_feedback import (
    GLASS, OUT, RATE, band, blank, bloom, clock, layer, noise, normalized,
    rms, rush, seed, taper, tick,
)


def fan(item):
    seed("silk" if item else "gilt")
    x = blank(.22 if item else .28)
    # Two overlapping sheets of air make the gesture widen as the icons part.
    layer(x, rush(.172 if item else .202, 620, 2350, .28), 0, .86)
    layer(x, rush(.135 if item else .174, 1740, 5200, .31), .016, .31)
    # A brushed edge and a single overtone with a diffuse, unpitched tail.
    layer(x, tick(1520 if item else 2070, .004), .021, .24)
    layer(x, bloom(1174.66 if item else 1760, .03 if item else .048, GLASS, 0),
          .029, .24 if item else .46)
    for at, level in ((.045, .19), (.076, .14), (.108, .08)):
        t = clock(.044)
        grain = noise(t, 2550 if item else 3530, 8150)
        layer(x, taper(grain * np.exp(-t / .009), .002, .008), at, level)
    x = taper(band(x, 420, 7800), .007, .047)
    return np.rint(normalized(x) * .7 * 32767).astype(np.int16)


def main():
    OUT.mkdir(exist_ok=True, parents=True)
    gap = np.zeros(round(.22 * RATE), dtype=np.int16)
    pieces = [gap]
    cursor = len(gap)
    index = {}
    for name, gain in (("RewardBurst", .13), ("RewardScatter", .105)):
        data = fan(name == "RewardScatter")
        x = data.astype(float) / 32768
        peak = abs(resample_poly(x, 4, 1)).max()
        assert peak < .94
        print(name, "RMS and peak in dB", np.round(20 * np.log10([rms(x), peak]), 2))
        index[name] = dict(bank="RewardScatterV2", start=cursor / RATE,
                           finish=(cursor + len(data)) / RATE, gain=gain, priority=2)
        pieces.extend((data, gap))
        cursor += len(data) + len(gap)
    sf.write(OUT / "RewardScatterV2.wav", np.concatenate(pieces), RATE)
    (OUT / "RewardScatterV2.json").write_text(json.dumps(index, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
