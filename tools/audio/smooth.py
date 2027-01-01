"""Is a cutscene's sound one smooth track, or many clips with holes between them?

    python tools/audio/smooth.py film S09 [more ids]    effects.wav and music.wav of Assets/SFX/films/<id>, mixed as the game plays them
    python tools/audio/smooth.py <file.wav> [more]      any finished track

Looks at the loudness of every 50 ms against the loud parts of the track (its 95th percentile). The owner's normal rolls
(Assets/SFX/shrine/Common to Mythic.wav) are the bar: no hole, and hardly any sound that is cut off instead of ringing out.
    holes  stretches of 150 ms or more that are 30 dB under the loud parts   limit 0
    cuts   falls of more than 15 dB within 150 ms, per second                limit 0.35
"""
import sys
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
STEP, HOLE, FALL, CUTS = 0.05, -30, 15, 0.35
GAIN = {"effects": 0.42, "music": 0.245}  # GameFeedbackAudioAssets: FilmScene, FilmScore


def load(path):
    with wave.open(str(path)) as w:
        raw, ch, width, rate = w.readframes(w.getnframes()), w.getnchannels(), w.getsampwidth(), w.getframerate()
    if width == 3:
        b = np.frombuffer(raw, np.uint8).reshape(-1, 3).astype(np.int32)
        a = ((b[:, 0] << 8 | b[:, 1] << 16 | b[:, 2] << 24) >> 8) / 8388608
    else:
        a = np.frombuffer(raw, "<i2") / 32768
    return a.reshape(-1, ch), rate


def measure(a, rate):
    k = int(rate * STEP)
    n = len(a) // k
    db = 20 * np.log10(np.sqrt((a[: n * k].reshape(n, -1) ** 2).mean(1)) + 1e-6)
    rel = db - np.percentile(db, 95)
    holes, start = [], None
    end = n - int(0.5 / STEP)  # the last half second may fade away
    for i in range(end + 1):
        if i < end and rel[i] < HOLE:
            start = i if start is None else start
        elif start is not None:
            if i - start >= 3:
                holes.append((round(start * STEP * 1000), round(i * STEP * 1000)))
            start = None
    low = rel[3:] - rel[:-3] < -FALL
    cuts = int((low[1:] & ~low[:-1]).sum() + low[0])
    return holes, cuts / (n * STEP)


def main(args):
    films = args[:1] == ["film"]
    bad = 0
    for name in args[1:] if films else args:
        if films:
            parts = [(load(ROOT / "Assets/SFX/films" / name / f"{k}.wav"), g) for k, g in GAIN.items()]
            size = min(len(a) for (a, _), _ in parts)
            a, rate = sum(a[:size] * g for (a, _), g in parts), parts[0][0][1]
        else:
            a, rate = load(name)
        holes, cuts = measure(a, rate)
        ok = not holes and cuts <= CUTS
        bad += not ok
        print(f"{'OK  ' if ok else 'FAIL'} {Path(name).name:24} {len(holes)} holes {holes}  {cuts:.2f} cuts a second")
    return bad


if __name__ == "__main__":
    t = np.linspace(0, 4, 4 * 44100, False)
    tone = np.sin(t * 2000)[:, None] * 0.3
    assert measure(tone, 44100) == ([], 0.0)
    broken = tone.copy()
    broken[44100:66150] = 0
    assert measure(broken, 44100) == ([(1000, 1500)], 0.25)
    sys.exit(1 if main(sys.argv[1:]) else 0)
