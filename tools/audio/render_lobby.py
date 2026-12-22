"""An 80-second instrumental loop in D major, 32 measures at 96 BPM."""
from functools import cache
from pathlib import Path

import numpy as np
from scipy import signal
import soundfile as sf

import render_combat_banks as dsp
from render_cinematics import blank, hz, koto, place, seed, wood

SR = dsp.RATE
BEAT = 60 / 96
BAR = BEAT * 4
DEST = Path(__file__).resolve().parents[2] / "Assets/SFX/bgm/rework/Lobby_fallback.ogg"

# Root and harp voicing in semitones relative to D4.
CHORDS = {
    "D": (-24, (-5, 0, 4, 9, 14)),
    "A": (-29, (-5, -1, 2, 7, 11)),
    "B": (-27, (-8, -3, 0, 4, 7)),
    "G": (-31, (-7, -3, 0, 7, 9)),
    "F": (-32, (-8, -5, -1, 4, 7)),
    "E": (-22, (-5, -3, 2, 5, 9)),
    "S": (-29, (-5, 0, 2, 7, 12)),
    "I": (-25, (-5, -1, 2, 7, 9)),
}

# Melody entries are pitch and length in eighth notes. Rests leave room for the answers.
REST = None
A = (
    ("D", [(4, 2), (7, 1), (9, 2), (7, 1), (4, 1), (2, 1)]),
    ("I", [(2, 3), (0, 1), (-5, 2), (REST, 1), (2, 1)]),
    ("B", [(4, 2), (7, 1), (9, 2), (12, 1), (14, 1), (12, 1)]),
    ("G", [(9, 4), (7, 1), (4, 1), (2, 2)]),
    ("D", [(0, 2), (2, 1), (4, 1), (7, 2), (9, 1), (7, 1)]),
    ("F", [(4, 3), (2, 1), (-1, 2), (REST, 2)]),
    ("G", [(-3, 1), (0, 1), (2, 2), (7, 2), (5, 1), (4, 1)]),
    ("S", [(2, 4), (REST, 1), (-5, 1), (0, 1), (2, 1)]),
)
B = (
    ("G", [(9, 3), (7, 1), (12, 2), (9, 1), (7, 1)]),
    ("A", [(7, 1), (4, 1), (2, 3), (4, 1), (7, 2)]),
    ("F", [(11, 2), (12, 1), (11, 1), (7, 2), (4, 2)]),
    ("B", [(9, 4), (4, 2), (REST, 1), (2, 1)]),
    ("E", [(2, 1), (5, 1), (9, 2), (7, 2), (5, 1), (2, 1)]),
    ("F", [(4, 2), (7, 1), (11, 2), (12, 1), (11, 1), (7, 1)]),
    ("G", [(9, 2), (12, 2), (14, 2), (12, 1), (9, 1)]),
    ("A", [(7, 3), (4, 1), (2, 2), (REST, 2)]),
)
C = (
    ("B", [(4, 3), (0, 1), (-3, 2), (REST, 2)]),
    ("F", [(4, 2), (2, 1), (-1, 1), (-5, 2), (REST, 2)]),
    ("G", [(0, 1), (2, 1), (5, 1), (7, 2), (9, 1), (12, 2)]),
    ("D", [(7, 2), (4, 3), (REST, 1), (0, 1), (2, 1)]),
    ("E", [(5, 3), (2, 1), (7, 2), (9, 1), (7, 1)]),
    ("A", [(11, 2), (7, 1), (4, 1), (2, 3), (-1, 1)]),
    ("D", [(0, 5), (REST, 3)]),
    ("S", [(REST, 4), (-5, 1), (-3, 1), (0, 1), (2, 1)]),
)


@cache
def flute(note, eighths, variant):
    d = eighths * BEAT / 2 + .043
    t = dsp.clock(d)
    # A soft chiff, a small scoop into the note, delayed hand vibrato.
    p = dsp.phase(hz(note) * (1 - .018 * np.exp(-t / .018)
                  + .0038 * np.sin((29 + variant) * t) * np.minimum(1, t / .22)))
    x = np.sin(p) + .23 * np.sin(2 * p) + .103 * np.sin(3 * p) + .065 * np.sin(4 * p)
    air = dsp.noise(t, 1200, 5900) * (.028 + .16 * np.exp(-t / .044))
    x = (x + air) * (.87 + .13 * np.sin(6 * t + variant))
    return dsp.taper(x, .044, .125)


@cache
def harp(note):
    t = dsp.clock(1.55)
    p = dsp.phase(hz(note) * (1 + .003 * np.exp(-t / .043)))
    wave = np.sin(p) + .54 * np.sin(2.002 * p) * np.exp(-t / .31)
    wave += .21 * np.sin(3.006 * p) * np.exp(-t / .24)
    wave += .39 * np.sin(1.0018 * p)
    x = wave * np.exp(-t / .38)
    dsp.layer(x, koto(note), 0, .46)
    return dsp.taper(x)


@cache
def bell(note):
    return dsp.strike(hz(note), .29, (1, 2.006, 3.964, 5.09), .003)


@cache
def bow(note):
    t = dsp.clock(BAR + .46)
    x = np.zeros_like(t)
    for offset in (-.0035, .0035):
        bend = offset + .0029 * np.sin(t * dsp.rng.uniform(29, 33) + dsp.rng.random() * 4)
        p = dsp.phase(hz(note) * (1 + bend))
        x += sum(np.sin(i * p) / i ** 1.26 for i in range(1, 8))
    return dsp.taper(x * (.66 + .24 * np.sin(1.79 * t)), .68, .79)


@cache
def bass(note):
    t = dsp.clock(1.54)
    p = dsp.phase(hz(note) * (1 + .033 * np.exp(-t / .041)))
    x = np.sin(p) + .59 * np.sin(2 * p) + .22 * np.sin(3 * p)
    x *= np.exp(-t / .53)
    dsp.layer(x, koto(note), 0, .18)
    return dsp.taper(x, .012)


def arrange():
    seed("Lantern Market")
    mix = blank(BAR * 32 + 4)
    for bar, (key, melody) in enumerate(A + B + A + C):
        origin = bar * BAR
        root, chord = CHORDS[key]
        section = bar // 8
        soft = bar in (0, 1, 24, 25, 30, 31)
        swing = dsp.rng.uniform(-.007, .007)

        def put(sample, beat, gain, pan=0):
            m = max(0, origin + BEAT * beat + swing + dsp.rng.uniform(-.009, .009))
            place(mix, sample, m, gain * dsp.rng.uniform(.92, 1.06), pan)

        put(bass(root), 0, .34)
        if not soft:
            put(bass(root + (7 if key != "I" else 5)), 2.5, .225)
        if bar not in (0, 24, 31):
            for i, note in enumerate(chord[:3]):
                put(bow(note), -.22 if bar > 0 else 0, .094 if section == 1 else .074, (i - 1) * .64)
        pattern = (0, 1, 2, 1, 3, 2, 1, 2) if bar % 2 == 0 else (0, 1, 2, 3, 1, 2, 3, 2)
        for j, idx in enumerate(pattern):
            if (soft and j in (3, 5, 7)) or (bar % 4 == 3 and j > 4):
                continue
            put(harp(chord[idx]), j / 2 + .03 * (j % 2), .16 if j % 2 == 0 else .105, -.36)
        if section in (1, 2):
            for j, idx in enumerate((1, 2, 3)):
                put(harp(chord[idx] + 12), 1.48 + j * .052, .056, .59)
        beat = 0
        for note, duration in melody:
            if note is not None:
                if section == 2 or bar in (24, 25):
                    put(harp(note + 12), beat, .22, .24)
                    put(bell(note + 12), beat + .008, .071, .37)
                    if duration >= 3:
                        put(flute(note, duration, bar % 3), beat, .154, -.16)
                else:
                    put(flute(note, duration, bar % 3), beat, .32, .14)
                    if duration >= 3 or (section == 1 and beat == 0):
                        put(bell(note + 12), beat + .015, .069, -.23)
            beat += duration / 2
        assert beat == 4
        if bar % 4 == 3 or bar in (5, 24, 25, 30):
            for i, idx in enumerate((2, 3, 4, 3)):
                put(bell(chord[idx] + 12), 2.87 + i * .237, .081 - .011 * i, .54 - i * .21)
        if not soft:
            for b in (0, 2.5):
                put(dsp.strike(91, .08, dsp.HIDE, .62), b, .163 if b == 0 else .102, -.06)
            for b in (1, 3):
                put(wood(621 if b == 1 else 549), b, .069, .3)
            for j in range(8):
                t = dsp.clock(.135)
                shaker = dsp.noise(t, 4300, 10300) * np.exp(-t / .035)
                put(dsp.taper(shaker, .01), j / 2 + .03 * (j % 2), .029 if j % 2 else .017, -.44)
    return mix


def main():
    x = arrange()
    # Fold the last measure's release and reflections into the next downbeat.
    span = round(BAR * 32 * SR)
    out = np.empty((span, 2))
    for i in range(2):
        dry = dsp.band(x[:, i], 41, 14200)
        y = dsp.hall(dry, 1.89, .28)
        y[:len(y) - span] += y[span:]
        out[:, i] = y[:span]
    out = dsp.normalized(np.tanh(1.03 * out)) * .77
    DEST.parent.mkdir(exist_ok=True, parents=True)
    with sf.SoundFile(DEST, "w", SR, 2, format="OGG", subtype="VORBIS", compression_level=.22) as encoder:
        for offset in range(0, len(out), 4096):
            encoder.write(out[offset:offset + 4096])
    heard, sr = sf.read(DEST)
    assert sr == SR and heard.shape == out.shape and DEST.stat().st_size < 20_000_000
    step = np.max(abs(heard[0] - heard[-1]))
    assert np.max(abs(heard)) < 1 and step < .04
    print("Seconds, encoded peak, RMS, wrap delta", span / SR, np.max(abs(heard)), dsp.rms(heard), step)


if __name__ == "__main__":
    main()
