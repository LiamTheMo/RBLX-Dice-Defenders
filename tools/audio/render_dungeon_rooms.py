"""Two original instrumental scores. Requires NumPy, SciPy, SoundFile and imageio-ffmpeg."""
from functools import cache
from pathlib import Path
import re
import subprocess
import sys

import imageio_ffmpeg
import numpy as np
from scipy import signal
import soundfile as sf

import render_combat_banks as dsp
from render_cinematics import blank, hz, koto, place, seed, wood


SR = dsp.RATE
OUT = Path(__file__).resolve().parents[2] / "Assets/SFX/bgm/worlds_rework"
REST = None


@cache
def instrument(voice, note, milliseconds, alt):
    """A small sample library, generated on demand with three performances of each note."""
    seed(f"{voice}/{note}/{milliseconds}/{alt}")
    f = hz(note)
    dur = milliseconds / 1000
    t = dsp.clock(dur)
    u = t / dur
    if voice == "pluck":
        x = koto(note, dur)
        # A bridge rattle dips away from the sustained string.
        rattle = dsp.noise(t, 1060, 6500) * np.exp(-t / .026)
        resonance = dsp.band(x, 280, 880)
        bend = dsp.phase(f * (1 + .038 * np.exp(-t / .037)))
        twang = np.sin(3.006 * bend + 1.67 * np.sin(2.012 * bend)) * np.exp(-t / .126)
        return dsp.taper(x + .34 * rattle + .43 * resonance + .71 * twang, .0007)
    if voice == "chime":
        return dsp.strike(f, .316, (1, 2.004, 2.671, 4.009), .005)
    if voice == "wind":
        # An airy, slightly breathless approach into each phrase.
        bend = .009 * np.sin((30 + alt) * t) * np.clip((u - .1) * 2, 0, 1)
        bend -= (.083 if dur > .52 else .039) * np.exp(-t / .041) + .036 * u ** 13
        p = dsp.phase(f * (1 + bend))
        x = np.sin(p) + .26 * np.sin(2 * p) + .095 * np.sin(3 * p + .11)
        x += dsp.noise(t, 1100, 5210) * (.084 + .28 * np.exp(-t / .034))
        return dsp.taper(x * (.86 + .13 * np.sin(t * 8 + alt)), .028, min(.12, dur * .35))
    if voice == "pulse":
        p = dsp.phase(f * (1 + .022 * np.exp(-t / .028)))
        x = np.sin(p) + .48 * np.sin(p * 2) + .36 * np.sin(p * 3)
        x += .18 * np.sin(4 * p + 2 * np.sin(p)) * (1 - u)
        return dsp.taper(np.tanh(1.04 * x) * np.exp(-1.6 * u), .009, .035)
    if voice == "glass":
        p = dsp.phase(f * (1 + .003 * np.sin(22 * t)))
        x = np.sin(p + 1.78 * np.sin(p * 2.02) * np.exp(-t / .032))
        return dsp.taper(x * np.exp(-t / .126), .003)
    if voice == "bass":
        p = dsp.phase(f * (1 + .018 * np.exp(-t / .017)))
        x = np.sin(p) + .49 * np.sin(2.01 * p) + .18 * np.sin(3 * p)
        x += .26 * np.sin(p * .998 + .53)
        return dsp.taper(x * np.exp(-1.58 * u), .014, .059)
    # Bowed strings and distant horns use several independently tuned players.
    attack, release, slope, desks = {
        "bow": (.073, .185, 1.23, 3),
        "stroke": (.022, .081, 1.08, 3),
        "horn": (.054, .139, .91, 3),
        "choir": (.17, .32, 1.41, 3),
    }[voice]
    x = np.zeros_like(t)
    for i in range(desks):
        pitch = 1 + (i - 1) * .0046
        vib = np.sin(dsp.rng.uniform(28, 35) * t + dsp.rng.uniform(0, 5))
        drift = .0048 * vib - (.023 if voice == "horn" else .009) * np.exp(-t / .026)
        p = dsp.phase(f * (pitch + drift)) + dsp.rng.uniform(0, 1)
        env = .81 + .18 * np.sin(t * 3.6 + i)
        for n in range(1, min(18, round(9400 / f))):
            gain = 1 / n ** slope
            if voice == "choir":
                gain *= .45 + 1.84 * np.exp(-((f * n - 710) / 227) ** 2)
            if voice == "horn":
                gain *= 1 + .76 * np.exp(-((f * n - 610) / 281) ** 2)
            x += np.sin(n * p) * gain * env / desks
    if voice == "stroke":
        x *= np.exp(-u * 2)
    x += .034 * dsp.noise(t, 540, 4400)
    return dsp.taper(x, min(attack, .25 * dur), min(release, dur * .39))


@cache
def drum(kind, alt):
    seed(f"drum/{kind}/{alt}")
    if kind == "rim":
        return wood(572 + 41 * alt)
    if kind in ("dust", "hat", "brush"):
        dur = {"hat": .079, "dust": 1.59, "brush": .249}[kind]
        t = dsp.clock(dur)
        x = dsp.noise(t, 4300, 12900) + .26 * dsp.noise(t, 2500, 5200)
        return dsp.taper(x * np.exp(-4.78 * t / dur), .002)
    if kind == "snare":
        t = dsp.clock(.244)
        x = dsp.noise(t, 570, 7600) * np.exp(-t / .087)
        x += dsp.strike(175, .072, dsp.HIDE, .39)[:len(t)]
        return dsp.taper(x, .0014)
    f, decay, pitch = {
        "deep": (65, .188, .61), "skin": (98, .16, .39), "high": (151, .117, .36),
        "kick": (53, .105, 3.41),
    }[kind]
    x = dsp.strike(f + 1.52 * alt, decay, dsp.HIDE, pitch)
    t = dsp.clock(.16)
    dsp.layer(x, .65 * dsp.noise(t, 337, 5400) * np.exp(-t / .016), .002)
    dsp.layer(x, wood(f * 4), .004, .32)
    return np.tanh(x)


class Part:
    def __init__(self, bars, beats, bpm, transpose):
        self.beat = 60 / bpm
        self.bar = self.beat * beats
        self.shift = transpose
        self.frames = round(self.bar * bars * SR)
        self.mix = blank(self.bar * bars + 4)
        self.rng = np.random.default_rng(221 + bpm)
        self.start = 0

    def play(self, voice, pitch, at, length, gain, pan=0):
        # The timing offsets are shorter than a wooden beater hitting a drum head.
        start = max(0, self.start + self.beat * at + self.rng.uniform(-.008, .008))
        alt = self.rng.integers(3)
        if pitch is None:
            x = drum(voice, alt)
        else:
            x = instrument(voice, self.shift + pitch, round(length * self.beat * 1000), alt)
        place(self.mix, x, start, gain * self.rng.uniform(.92, 1.04), pan)

    def rhythm(self, kind, pattern, gain, pan=0):
        for i, at in enumerate(pattern):
            self.play(kind, None, at, 0, gain * (1 if i == 0 else .79), pan)

    def line(self, voice, melody, unit, gain, pan=0, shift=0):
        pos = 0
        for pitch, length in melody:
            if pitch is not None:
                self.play(voice, pitch + shift, pos * unit, length * unit + .093, gain, pan)
            pos += length


# Rift Dungeon. Middle D is zero. The three-note call is traded between horns
# and strings while a quiet metallic sequence traces the brighter magic.
RIFT_CHORDS = {
    "d": (-24, (-12, -5, 0, 3, 7)), "b": (-28, (-9, -4, 0, 3, 8)),
    "g": (-31, (-7, -2, 2, 5, 10)), "f": (-33, (-9, -5, 0, 3, 7)),
    "c": (-26, (-10, -5, -2, 2, 7)), "a": (-29, (-8, -5, -1, 4, 7)),
    "m": (-29, (-9, -5, 0, 3, 7)), "e": (-31, (-7, -4, 0, 5, 8)),
}
CALL = (
    [(0, 3), (7, 1), (10, 2), (7, 2)], [(8, 4), (3, 2), (REST, 1), (5, 1)],
    [(7, 3), (3, 1), (2, 2), (0, 2)], [(-2, 5), (REST, 1), (-2, 1), (2, 1)],
    [(3, 2), (7, 1), (8, 2), (10, 1), (12, 2)], [(10, 4), (7, 3), (3, 1)],
    [(5, 2), (8, 2), (7, 1), (5, 1), (3, 2)], [(4, 5), (-1, 1), (0, 1), (2, 1)],
)
CREST = (
    [(12, 3), (10, 1), (8, 2), (7, 2)], [(5, 2), (7, 2), (10, 3), (12, 1)],
    [(15, 4), (12, 1), (10, 1), (7, 2)], [(10, 3), (7, 1), (5, 2), (3, 2)],
    [(8, 3), (10, 1), (12, 2), (15, 2)], [(14, 4), (10, 2), (7, 2)],
    [(12, 1), (10, 1), (8, 2), (7, 2), (5, 2)], [(7, 5), (4, 1), (2, 1), (-1, 1)],
)


def rift():
    p = Part(48, 4, 120, 0)
    roadmap = ("dbdcdbga", "dbfcbdga", "bcdfbcea", "dmgedbca", "bcdfbcea", "dbfcbdga")
    for bar, key in enumerate("".join(roadmap)):
        p.start = bar * p.bar
        section, i = divmod(bar, 8)
        root, notes = RIFT_CHORDS[key]
        still = section == 3 or (section == 5 and i > 5)
        high = section in (2, 4)
        # String motor in 3+3+2, with four different endings.
        pattern = ((0, 1, 2, 1, 0, 1, 3, 2), (0, 2, 1, 0, 1, 2, 4, 3),
                   (0, 1, 2, 3, 1, 2, 3, 4), (0, 1, 2, 1, 3, 2, 1, 0))[i % 4]
        for j, k in enumerate(pattern):
            if not still:
                p.play("stroke", notes[k], j / 2, .53, .28 if j in (0, 3, 6) else .18, -.36)
            if j % 2 or still:
                at = j / 2 + .25
                p.play("glass", notes[k] + (12 if section != 3 else 0), at, .83, .061 if not still else .104, .44)
        for j, n in enumerate(notes[1:4]):
            p.play("choir" if still else "bow", n, 0, 4.24, .137 if still else .103, (j - 1) * .73)
        if still:
            p.play("bass", root, 0, 3.6, .33)
            p.play("chime", notes[3] + 12, 1.52, 1, .084, .55)
            if bar % 2 == 0:
                p.rhythm("deep", [0, .46], .24)
        else:
            for a, length in ((0, .94), (1.5, .45), (2, .98), (3.25, .64)):
                p.play("pulse", root + (12 if a == 1.5 else 0), a, length, .44)
            p.rhythm("kick", [0, 1.5, 2.5] if i % 2 else [0, .75, 2, 2.75], .43)
            p.rhythm("snare", [1, 3] if high else [2], .16, -.09)
            p.rhythm("hat", [.5, 1.5, 2.5, 3.5], .067, .46)
            if section in (1, 2, 4):
                p.rhythm("brush", [.25, 2.25], .043, -.47)
            if i in (3, 7):
                p.rhythm("high", [2.5, 2.75, 3, 3.25, 3.5], .17, -.41)
                p.rhythm("skin", [2.75, 3.5, 3.75], .23, .38)
        if i == 0:
            p.rhythm("dust", [0], .116, .17)
            p.rhythm("deep", [0], .43)
        if high:
            p.line("horn", CREST[i], .5, .251, -.04)
            p.line("bow", CREST[i], .5, .21, .28, -12)
            if section == 4:
                p.play("choir", notes[3] + 12, .45, 3.7, .131, -.38)
        elif section in (1, 5):
            p.line("horn" if section == 1 else "bow", CALL[i], .5, .27, .08)
        elif section == 0:
            if i in (0, 2, 4, 6):
                p.line("horn", CALL[i][:2], .5, .19, .08, -12)
            else:
                p.line("glass", CALL[i], .5, .115, .2)
        else:
            p.line("choir", CALL[i], .5, .195, .22)
        if i == 7:
            place(p.mix, dsp.air(1.39, 155, 2810, .93), p.start + .59, .099, -.16)
    return p


# Infinite Rooms. Each bar is six eighths at dotted-quarter = 90.
# B is home. Open fifths frame the exposed half-step C to B in the flute.
ROOM_CHORDS = {
    "b": (-24, (-5, 0, 3, 7, 12)), "g": (-16, (-4, 0, 3, 8, 12)),
    "a": (-14, (-2, 2, 5, 10, 14)), "d": (-21, (-9, -5, 3, 7, 10)),
    "e": (-19, (-7, 0, 5, 8, 12)), "f": (-17, (-5, 2, 6, 11, 14)),
    "s": (-17, (-5, 0, 2, 7, 12)), "c": (-23, (-4, 1, 5, 8, 13)),
}
LANTERN = (
    [(7, 2), (8, 1), (7, 1), (5, 2)], [(3, 3), (0, 1), (REST, 2)],
    [(5, 1), (7, 1), (10, 1), (12, 2), (10, 1)], [(7, 4), (3, 2)],
    [(0, 2), (3, 1), (5, 2), (7, 1)], [(8, 3), (7, 1), (5, 1), (3, 1)],
    [(1, 2), (0, 1), (1, 2), (5, 1)], [(2, 3), (REST, 1), (-5, 1), (0, 1)],
)
ASCENT = (
    [(12, 2), (8, 1), (7, 2), (5, 1)], [(3, 1), (5, 1), (7, 1), (10, 3)],
    [(14, 3), (12, 1), (10, 2)], [(7, 2), (12, 3), (REST, 1)],
    [(8, 2), (7, 1), (5, 2), (3, 1)], [(5, 1), (7, 1), (8, 1), (12, 3)],
    [(13, 2), (12, 1), (8, 1), (5, 2)], [(7, 4), (REST, 2)],
)
FALL = (
    [(3, 1), (7, 2), (12, 3)], [(10, 2), (7, 1), (5, 3)],
    [(8, 3), (5, 1), (3, 1), (0, 1)], [(7, 4), (REST, 2)],
    [(5, 3), (3, 1), (0, 2)], [(1, 3), (5, 1), (8, 2)],
    [(7, 1), (5, 1), (2, 1), (0, 2), (-5, 1)], [(0, 4), (REST, 2)],
)


def rooms():
    instrument.cache_clear()
    drum.cache_clear()
    p = Part(64, 6, 270, -3)
    roadmap = ("bgabegcs", "bgabegcf", "egabgecs", "badbecsb",
               "bgabegcs", "egabgecf", "bgabegcf", "bageecsb")
    for bar, key in enumerate("".join(roadmap)):
        p.start = bar * p.bar
        section, i = divmod(bar, 8)
        root, notes = ROOM_CHORDS[key]
        pulse = section in (2, 3, 5, 6)
        hushed = section == 4 or bar in (0, 1, 61, 62, 63)
        if section in (2, 5):
            melody = ASCENT[i]
        elif section in (3, 7):
            melody = FALL[i]
        else:
            melody = LANTERN[i]
        # Plucked lute answers every other flute phrase, with a second pick stroke.
        if section == 0 or section == 4 and i < 4:
            p.line("pluck", melody, 1, .219, .18)
            if i % 2 == 1:
                p.play("chime", notes[3] + 12, 3.02, 3, .086, -.51)
        elif section in (2, 6):
            p.line("bow", melody, 1, .36, -.19)
            p.line("wind", melody, 1, .252, .26)
        else:
            p.line("wind", melody, 1, .333, .17)
            if i in (1, 3, 7):
                p.line("pluck", melody, 1, .107, -.31, -12)
        p.play("bass", root, 0, 5.7, .341 if pulse else .284)
        if not hushed:
            p.play("stroke", notes[0] - 12, 3, 2.47, .235, .28)
            for j, n in enumerate(notes[:3]):
                p.play("bow", n - 12, 0, 6.55, .138, -.63 + .65 * j)
        else:
            p.play("choir", notes[1], 0, 6.47, .174, -.36)
        # Two interlocking figures, one in three and one crossing the bar in two.
        pattern = ((0, 1, 3, 2, 1, 3), (1, 0, 2, 3, 4, 2), (0, 3, 1, 0, 2, 1))[bar % 3]
        for j, n in enumerate(pattern):
            if hushed and j not in (0, 2, 3):
                continue
            p.play("pluck", notes[n] - 12, j, 3.7, .18 if j % 3 == 0 else .109, -.38)
            if pulse and j in (2, 4):
                p.play("pluck", notes[n], j + .49, 2.33, .082, .56)
        if i in (1, 5) and not hushed:
            for j in range(4):
                p.play("pluck", notes[j], 4.48 + j * .33, 2.27, .117, .37)
        if pulse:
            p.rhythm("deep", [0, 3] if i % 2 == 0 else [0, 2, 4.5], .48)
            p.rhythm("skin", [1.95, 3.5, 5], .294, .45)
            p.rhythm("rim", [1, 4], .093, -.46)
            p.rhythm("brush", [2, 5], .061, -.25)
        elif not hushed:
            p.rhythm("deep", [0], .36)
            p.rhythm("rim", [2, 5] if i % 2 else [3, 5], .103, .27)
            p.rhythm("skin", [3], .28, -.41)
        if i == 7 and bar != 63:
            p.rhythm("high", [3, 3.5, 4, 4.5, 5, 5.5], .23, -.54)
            p.rhythm("skin", [3.4, 4.43, 5.4], .32, .51)
        if i == 0:
            p.play("chime", 19, 0, 3, .106, -.46)
            if section == 0:
                p.rhythm("deep", [0, .59], .48)
            if pulse:
                p.rhythm("dust", [0], .097)
        if i in (3, 7):
            place(p.mix, dsp.air(.47, 250, 1900, .75), p.start + .796, .048, .6)
    return p


def loudness(path):
    output = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-nostats", "-hide_banner", "-i", str(path),
                             "-filter_complex", "ebur128=peak=true", "-f", "null", "-"],
                            stderr=subprocess.PIPE, text=True, check=True).stderr.split("Summary:")[-1]
    return tuple(float(re.search(pattern, output).group(1)) for pattern in
                 (r"I:\s*([-\d.]+) LUFS", r"Peak:\s*([-\d.]+) dBFS"))


def render(piece, name):
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / (name + ".ogg")
    seed(name)
    output = np.zeros((piece.frames, 2))
    for i in (0, 1):
        dry = dsp.band(piece.mix[:, i], 49, 13900)
        # Diffuse reflections are kept off the bass drum and folded over the bar line.
        send = dsp.band(dry, 226, 5700)
        y = dry + dsp.hall(send, 1.84, .32) - send
        y[:len(y) - piece.frames] += y[piece.frames:]
        output[:, i] = y[:piece.frames]
    y = np.tanh(output * .91)
    y *= .66 / np.max(abs(y))
    for attempt in range(3):
        with sf.SoundFile(path, "w", SR, 2, format="OGG", subtype="VORBIS", compression_level=.23) as stream:
            for pos in range(0, len(y), 4096):
                stream.write(y[pos:pos + 4096])
        integrated, peak = loudness(path)
        if peak < -3 and abs(integrated + 16) <= .4:
            break
        if integrated < -16 and peak - integrated > 12.65:
            y = np.tanh(1.63 * y)
            y *= .66 / np.max(abs(y))
        else:
            y *= 10 ** (min(-3.2 - peak, -16 - integrated) / 20)
    x, sr = sf.read(path)
    delta = np.max(abs(x[0] - x[-1]))
    print(f"{name}: {len(x)/sr:.3f}s {integrated:.1f} LUFS {peak:.1f} dBTP seam {delta:.5f} {path.stat().st_size} bytes")
    assert sr == SR and x.shape == output.shape and peak <= -3 and delta < .04
    assert path.stat().st_size < 20_000_000 and np.isfinite(x).all()


if __name__ == "__main__":
    for identifier, score in [("W1_RiftDungeon", rift), ("W2_InfiniteRooms", rooms)]:
        if len(sys.argv) == 1 or identifier in sys.argv[1:]:
            render(score(), identifier)
