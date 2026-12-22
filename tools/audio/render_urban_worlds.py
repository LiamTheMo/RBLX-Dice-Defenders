"""Original Spiral Town and Cursed City scores.

Run with Python 3, numpy, scipy, soundfile and imageio-ffmpeg.
Each score folds release tails into the next downbeat before encoding.
"""
from functools import lru_cache
from pathlib import Path
import re
import subprocess
import sys

import imageio_ffmpeg
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

import render_combat_banks as dsp
from render_combat_banks import RATE, TAU, band, clock, layer, noise, normalized, phase, taper
from render_game_feedback import bloom, drum, rush, seed

DEST = Path(__file__).resolve().parents[2] / "Assets/SFX/bgm/worlds_rework"
FILES = {3: "W3_SpiralTown", 4: "W4_CursedCity"}


def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def lp(x, f):
    return sosfilt(butter(2, f, fs=RATE, output="sos"), x)


@lru_cache(maxsize=384)
def voice(kind, midi, length, color=0):
    """Each voice includes its release. Pitch is in semitones, duration in seconds."""
    f = hz(midi)
    t = clock(length)
    attack, release = .003, .039
    vibrato = np.sin((30 + color) * t + .8 * color) * np.minimum(1, 4 * t)
    if kind in ("slap", "sub"):
        slap = kind == "slap"
        p = phase(f * (1 + (.074 if slap else .23) * np.exp(-t / .013)))
        x = np.sin(p) + .48 * np.sin(2 * p) + .19 * np.sin(3 * p)
        if slap:
            x += sum(np.sin(i * p) * np.exp(-t * (2 + i)) * 1.38 / i for i in range(4, 17))
            x += noise(t, 990, 4900) * np.exp(-t * 94) * .36
        x = np.tanh(1.38 * x) * (.55 + .45 * np.exp(-t * 6))
    elif kind in ("chop", "drive"):
        # Muted guitar pick, harmonic rolloff with fret position, then cabinet.
        hot = kind == "drive"
        x = np.zeros_like(t)
        for offset in ((0, 7, 12) if hot else (0,)):
            p = phase(f * 2 ** (offset / 12) * (1 + .008 * np.exp(-t / .022)
                      + .0016 * vibrato + .0013 * color))
            for k in range(1, min(15, int(11200 / (f * 2 ** (offset / 12))))):
                x += np.sin(k * p) * np.sin(k * (.5 + .04 * color)) * np.exp(-t * k * .9) / k
        x += .22 * noise(t, 1900, 6500) * np.exp(-75 * t)
        x = np.tanh((3 if hot else 1.6) * x)
        x = band(x, 115 if hot else 350, 3750 if hot else 5400)
        x += .42 * band(x, 710, 1460)
        x *= .68 + .32 * np.exp(-t * 21) if hot else np.exp(-t * 8)
        release = min(length * .31, .06)
    elif kind in ("ufo", "reed"):
        # Scooped lead and its tighter reed response.
        ufo = kind == "ufo"
        p = phase(f * (1 + (.016 if ufo else .005) * vibrato
                      - (.21 if ufo else .035) * np.exp(-t / (.035 if ufo else .01))))
        x = np.sin(p + (.67 + .33 * np.exp(-t * 6)) * np.sin(2 * p)) if ufo else (
            np.sin(p) + .58 * np.sin(2 * p) + .32 * np.sin(3 * p) + .24 * np.sin(4 * p))
        x += .45 * np.sin(p * 1.008 + .86 * np.sin(p * 3.012))
        x = np.tanh(1.68 * x) * (.68 + .32 * np.exp(-t * 8))
        attack, release = (.021, .074) if ufo else (.008, .04)
    elif kind in ("choir", "bow", "spiccato"):
        choir = kind == "choir"
        short = kind == "spiccato"
        x = np.zeros_like(t)
        for j in range(-2, 3):
            p = phase(f * (1 + .0026 * j + .0015 * color
                      + .004 * np.sin((27 + j) * t + j * 3 + color)))
            x += np.exp(5 * (np.cos(p + 1.32 * j) - 1)) if choir else (
                (p / TAU + .23 * j) % 1 - .5)
        if choir:
            x = (band(x, 480, 760) + .64 * band(x, 970, 1320)
                 + .42 * band(x, 2140, 3150) + .09 * x)
            attack, release = .19, .38
        else:
            x = lp(x, 4900) + .48 * band(x, 550, 1380)
            x += noise(t, 1150, 5100) * (.023 + .084 * np.exp(-t * 62))
            attack, release = (.009, .045) if short else (.07, .2)
            if short:
                x *= np.exp(-t * 6)
    elif kind == "seal":
        x = sum(np.sin(TAU * f * k * t) * amp * np.exp(-t * decay)
                for k, amp, decay in ((1, 1, 2.8), (1.008, .5, 3.8), (2.74, .33, 6),
                                      (3.9, .19, 9), (5.08, .14, 11)))
    else:
        # Warm tine piano behind the guitar.
        p = TAU * f * t
        x = np.sin(p + np.sin(p * 2.002) * .75 * np.exp(-t * 9)) * np.exp(-2.6 * t)
    return taper(normalized(x), attack, release)


@lru_cache(maxsize=80)
def percussion(kind, v):
    t = clock(1.3 if kind == "crash" else .52)
    x = np.zeros_like(t)
    if kind == "kick":
        layer(x, drum(62 + v, .084))
        layer(x, rush(.028, 4600, 280, .1), 0, .36)
        x = np.tanh(x * 1.74)
    elif kind == "snare":
        layer(x, bloom(188 + v * 4, .054, dsp.HIDE, .36), 0, 1.33)
        x += noise(t, 790, 10600) * np.exp(-t / .071) * .59
        for j in range(3):
            layer(x, rush(.058, 3500, 1140, .11), j * .009, .66)
        x = np.tanh(x * 1.65)
    elif kind == "taiko":
        layer(x, bloom(92 + 16 * v, .135, dsp.HIDE, .23))
        layer(x, drum(91 + v * 15, .079), 0, .78)
        layer(x, rush(.121, 3800, 380, .09), 0, .65)
    elif kind == "rim":
        layer(x, bloom(530 + 24 * v, .017, dsp.HIDE, .04))
        layer(x, rush(.024, 3250, 700, .1), .002, .55)
    else:
        decay = {"crash": .37, "hat": .023, "open": .117}[kind]
        x = noise(t, 4500 + v * 280, 14800) * np.exp(-t / decay)
        x += .41 * noise(t, 2650, 6100) * np.exp(-t / (.48 * decay))
    return taper(normalized(x), .0006, .035)


class Score:
    def __init__(self, world, tempo, bars):
        self.world = world
        self.beat = 60 / tempo
        self.span = round(4 * bars * self.beat * RATE)
        self.mix = np.zeros((self.span + 4 * RATE, 2), dtype=np.float32)
        self.bar = 0
        self.rng = np.random.default_rng(4200 + world)

    def put(self, x, beat, amp, pan=0):
        at = (self.bar * 4 + beat) * self.beat
        for i, side in enumerate((-1, 1)):
            layer(self.mix[:, i], x, at, amp * np.sqrt(.5 + side * pan * .5))

    def play(self, kind, pos, note, beats, amp, pan=0, color=0):
        x = voice(kind, note, round(beats * self.beat, 5), color)
        self.put(x, pos, amp, pan)
        if kind in ("seal", "ufo", "reed"):
            self.put(x, pos + .75, amp * .19, -.54 if pan >= 0 else .54)
            self.put(x, pos + 1.5, amp * .079, pan)

    def hit(self, kind, pos, amp, pan=0):
        self.put(percussion(kind, int(self.rng.integers(0, 3))), pos, amp, pan)

    def turn(self, i, quiet=False):
        if i % 8 == 0:
            self.hit("crash", 0, .15 if quiet else .29, -.28)
        if i % 8 == 7:
            self.put(rush(1.4 * self.beat, 320, 6600, .92), 2.6, .12 if quiet else .26, .27)
            for j in range(4):
                self.hit("taiko" if self.world == 4 else "snare", 3 + j / 4,
                         (.081 if quiet else .14) * (1 + j * .42), -.34 + .21 * j)


# E Dorian with a borrowed flat second. The sixteenth-note rests let the bass answer.
TOWN_A = (
    (40, (55, 59, 62, 66), (0, 3, 7, 10), [(0, 71, .7), (.75, 74, .23), (1, 76, .82), (2.5, 79, .45), (3, 76, .7)]),
    (45, (55, 61, 64, 71), (0, 3, 7, 9), [(.25, 73, .44), (.75, 74, .22), (1, 73, .42), (1.5, 69, 1.24), (3.5, 67, .42)]),
    (40, (55, 59, 62, 66), (0, 3, 7, 10), [(0, 64, .41), (.5, 67, .4), (1.25, 71, .42), (1.75, 74, .51), (2.5, 71, .42), (3.25, 67, .61)]),
    (41, (57, 60, 64, 67), (0, 4, 7, 11), [(.5, 65, .45), (1, 69, .47), (1.75, 72, .65), (2.5, 71, .29), (3, 69, .3), (3.5, 65, .36)]),
    (40, (55, 59, 62, 66), (0, 3, 7, 10), [(0, 64, .47), (.75, 71, .28), (1, 74, .35), (1.5, 76, .77), (2.75, 79, .45), (3.25, 81, .68)]),
    (45, (55, 61, 64, 71), (0, 3, 7, 9), [(0, 76, .95), (1.5, 73, .42), (2, 69, .78), (3.25, 73, .38)]),
    (38, (54, 57, 61, 64), (0, 4, 7, 11), [(0, 74, .54), (.75, 73, .38), (1.5, 71, .88), (2.5, 69, .42), (3, 66, .67)]),
    (47, (57, 63, 66, 72), (0, 4, 7, 10), [(.25, 66, .42), (.75, 69, .75), (1.75, 72, .25), (2, 71, .59), (2.75, 63, .6)]),
)
TOWN_B = (
    (36, (55, 59, 64, 67), (0, 4, 7, 11), [(0, 76, 1.4), (1.5, 74, .45), (2, 72, .41), (2.75, 71, 1.15)]),
    (38, (54, 57, 62, 64), (0, 4, 7, 10), [(0, 69, .62), (.75, 74, .72), (1.5, 76, .78), (2.5, 78, 1.42)]),
    (40, (55, 59, 62, 66), (0, 3, 7, 10), [(0, 79, 1.32), (1.5, 78, .42), (2, 76, .66), (3, 71, .44), (3.5, 74, .36)]),
    (43, (55, 59, 62, 69), (0, 4, 7, 10), [(0, 71, .62), (.75, 67, 1.38), (2.5, 69, .45), (3, 71, .78)]),
    (36, (55, 59, 64, 67), (0, 4, 7, 11), [(0, 72, .74), (.75, 76, .69), (1.5, 79, 1.68), (3.5, 76, .39)]),
    (45, (55, 60, 64, 69), (0, 3, 7, 10), [(0, 81, .93), (1, 79, .41), (1.5, 76, .47), (2, 72, 1.68)]),
    (42, (57, 60, 64, 69), (0, 3, 6, 10), [(0, 69, 1.1), (1.25, 72, .51), (2, 76, .78), (3, 78, .83)]),
    (47, (57, 63, 66, 72), (0, 4, 7, 10), [(0, 75, 1.7), (2, 72, .4), (2.5, 71, .74)]),
)


def spiral_town():
    s = Score(3, 132, 48)
    for i in range(48):
        s.bar = i
        section, j = divmod(i, 8)
        chorus = section in (2, 4)
        hush = section == 3 or (section == 0 and j < 4)
        root, chord, steps, lead = (TOWN_B if chorus or section == 3 else TOWN_A)[j]
        s.turn(i, hush)
        for k in ((0, 2.5) if hush else ((0, 1.75, 2.5, 3.25) if j % 2 else (0, .75, 2, 2.75))):
            s.hit("kick", k, .61 if k == 0 else .5)
        for k in (1, 3):
            s.hit("rim" if hush else "snare", k + .014, .28 if hush else .38, -.09)
        for k in range(8):
            if not hush or k % 2:
                s.hit("open" if k == 7 and j % 2 == 0 else "hat",
                      k / 2 + .018 * (k % 2), .097 + .047 * (k % 2), .29)
        pattern = ((0, 0, .62), (.75, 12, .23), (1.5, steps[2], .45), (2, 0, .38),
                   (2.75, steps[1], .32), (3.5, steps[3], .28))
        if j % 2:
            pattern = ((0, 0, .45), (.75, steps[2], .44), (1.5, 12, .23),
                       (1.75, steps[3], .4), (2.5, 0, .71), (3.5, 7, .23))
        for at, note, hold in pattern:
            s.play("slap", at, root + note, hold, .36 if note == 0 else .30)
        for n, note in enumerate(chord):
            for at in ((.5, 2.75) if hush else (.5, 1.25, 2.5, 3.5)):
                s.play("chop", at + .014 * n, note, .28, .105, -.52, j % 2)
            if hush or chorus:
                s.play("keys", .012 * n, note, 2.8, .18, .42)
        if not hush:
            for pan, color in ((-.68, -1), (.68, 1)):
                for at, hold in ((0, 1.4), (1.5, .31), (2, .53), (2.75, .82)):
                    s.play("drive", at + .013 * (color + 1), root, hold, .206 if chorus else .146, pan, color)
        if section == 0 and j < 2:
            lead = lead[-2:]
        for at, note, hold in lead:
            synth = section == 3 or (not chorus and j % 2 == 1)
            s.play("ufo" if synth else "reed", at, note, hold, .181 if synth else .19, .08)
            if chorus and hold > .64:
                s.play("bow", at, note - 12, hold + .15, .2, -.31)
        if section == 3 or j in (3, 7):
            for n, at in enumerate((2.25, 2.75, 3.25, 3.75)):
                s.play("keys", at, chord[3 - n] + 12, .72, .138, .56)
    return s

# C-sharp Phrygian. Half-time kick patterns under a rotating 3+3+2 string figure.
CITY_A = (
    (37, (61, 64, 68), [(0, 73, 1.72), (2, 74, .68), (2.75, 73, 1.13)]),
    (37, (59, 64, 68), [(.5, 68, 1.31), (2.25, 71, .48), (2.75, 68, 1.1)]),
    (38, (62, 66, 69), [(0, 69, .67), (.75, 74, .73), (1.5, 78, 1.15), (3, 76, .77)]),
    (37, (61, 64, 68), [(0, 73, 2.1), (3, 68, .68)]),
    (33, (57, 61, 64), [(0, 69, 1.3), (1.5, 73, .49), (2, 76, 1.8)]),
    (35, (59, 62, 66), [(.5, 78, .55), (1.25, 74, .43), (1.75, 71, 1.72)]),
    (38, (62, 66, 69), [(0, 74, .74), (.75, 73, .69), (1.5, 69, .65), (2.25, 66, 1.42)]),
    (32, (56, 60, 63), [(0, 68, 1.59), (1.75, 72, 1.65)]),
)
CITY_B = (
    (33, (61, 64, 69), [(0, 81, 1.41), (1.5, 80, .45), (2, 76, .72), (2.75, 73, 1.12)]),
    (38, (62, 66, 69), [(0, 74, 1.46), (1.5, 78, .43), (2, 81, 1.75)]),
    (37, (61, 64, 68), [(0, 80, 1.72), (2, 76, 1.15), (3.25, 73, .68)]),
    (40, (59, 64, 68), [(0, 71, .74), (.75, 76, 1.25), (2.25, 80, 1.43)]),
    (42, (57, 61, 66), [(0, 78, 2.37), (2.5, 76, .53), (3.25, 73, .56)]),
    (38, (62, 66, 69), [(0, 74, .77), (1, 76, .55), (1.75, 78, 1.77)]),
    (32, (56, 60, 63), [(0, 75, 1.37), (1.5, 72, .63), (2.25, 68, 1.56)]),
    (37, (61, 64, 68), [(0, 73, 2.81)]),
)


def cursed_city():
    s = Score(4, 152, 56)
    for i in range(56):
        s.bar = i
        section, j = divmod(i, 8)
        rise = section in (2, 5)
        hush = (section == 0 and j < 4) or section == 3 or i >= 54
        root, chord, lead = (CITY_B if rise or section == 3 else CITY_A)[j]
        s.turn(i, hush)
        for n, note in enumerate(chord):
            if not rise or j % 2 == 0:
                s.play("choir", .052 * n, note - 12, 4.45, .27 if hush else .196,
                       (n - 1) * .56, n - 1)
            if rise or section == 4:
                s.play("bow", .017 * n, note, 4.12, .157, .62 - n * .61, n - 1)
        if hush or j in (0, 3, 6):
            s.play("seal", 0, chord[0], 4.23, .275, -.29)
            s.play("seal", 2.75, chord[2] + 12, 2.68, .099, .4)
        if hush:
            s.hit("taiko", 0, .58)
            s.hit("rim", 2.018, .19, .31)
            s.play("sub", 0, root, 3.3, .29)
            if j % 2:
                s.hit("taiko", 3.5, .29, -.39)
        else:
            steps = (0, 1.5, 2.75, 3.5) if j % 2 == 0 else (0, .75, 1.75, 3)
            for step in steps:
                s.hit("kick", step, .66 if step == 0 else .51)
                s.play("sub", step, root + (12 if step == 3.5 else 0),
                       .68 if step else .74, .38)
            s.hit("snare", 2.011, .48)
            s.hit("taiko", 2, .32)
            s.hit("rim", 2.053, .152, .36)
            if rise:
                s.hit("snare", 3.53, .22, -.22)
            for k in range(8):
                if k == 7 and j % 2:
                    for r in range(3):
                        s.hit("hat", k / 2 + r / 6, .12 - .023 * r, -.48 + .4 * r)
                else:
                    s.hit("open" if k == 3 else "hat", k / 2, .095 + .042 * (k % 2), -.36)
            if rise or section in (4, 6):
                for at, hold in ((0, .63), (.75, .32), (1.5, .39), (2, 1.28), (3.5, .32)):
                    for pan, v in ((-.76, -1), (.76, 1)):
                        s.play("drive", at + .009 * (1 + v), root + (12 if section == 4 else 0),
                               hold, .15, pan, v)
        # Eight short bows, accents on 0, 3 and 6 with a delayed low answer.
        if not hush or section == 3:
            pattern = (0, 2, 1, 0, 1, 2, 0, 2) if j % 2 else (0, 1, 2, 0, 2, 1, 0, 1)
            for k, idx in enumerate(pattern):
                accent = k in (0, 3, 6)
                s.play("spiccato", k / 2, chord[idx] - (12 if accent else 0),
                       .52 if accent else .33, .32 if accent else .214, -.29, k % 3 - 1)
                if accent:
                    s.play("spiccato", k / 2 + .041, root + 12, .65, .31, .35)
        if section > 0 and (not hush or j % 2 == 0):
            for at, note, hold in lead:
                s.play("bow", at, note, hold + .27, .34 if rise else .273, .13, 1)
                if rise or section == 6:
                    s.play("bow", at + .02, note - 12, hold + .16, .23, -.14, -1)
                elif section == 3:
                    s.play("seal", at, note, hold + .97, .157, .22)
        if i % 4 == 3:
            for k, at in enumerate((2.75, 3.25, 3.75)):
                s.hit("taiko", at, .21 + .088 * k, -.45 + k * .41)
        if j in (1, 5) and not rise:
            # A reverse metallic scrape draws the ear towards the next barrier pulse.
            s.put(voice("seal", chord[1], 1.08)[::-1], 4 - 1.08 / s.beat, .163, -.54)
    return s


def meter(path):
    log = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-hide_banner", "-i", str(path),
                          "-af", "ebur128=peak=true", "-f", "null", "-"],
                         stderr=subprocess.PIPE, check=True).stderr.decode(errors="ignore")
    report = log.split("Summary:")[-1]
    return tuple(float(re.search(key + r":\s+(-?[0-9.]+)", report)[1])
                 for key in ("I", "Peak", "LRA"))


def encode(dest, x):
    with sf.SoundFile(dest, "w", RATE, 2, format="OGG", subtype="VORBIS",
                      compression_level=.22) as stream:
        for i in range(0, len(x), 4096):
            stream.write(x[i:i + 4096])
    return meter(dest)


def master(score):
    n = score.span
    out = np.empty((n, 2))
    for ch in (0, 1):
        stem = band(score.mix[:, ch], 44, 14400)
        stem -= .16 * lp(stem, 124)
        stem = dsp.hall(stem, 1.21 if score.world == 3 else 1.94,
                        .17 if score.world == 3 else .255)
        stem[:len(stem) - n] += stem[n:]
        out[:, ch] = stem[:n]
    out = .74 * np.tanh(out * .25 / dsp.rms(out))
    name = FILES[score.world]
    dest = DEST / (name + ".ogg")
    loud, peak, _ = encode(dest, out)
    gain = min(-16 - loud, -3.25 - peak)
    loud, peak, spread = encode(dest, out * 10 ** (gain / 20))
    heard, sr = sf.read(dest)
    seam = abs(heard[-1] - heard[0]).max()
    print(name, len(heard) / sr, loud, peak, spread, seam, dest.stat().st_size)
    assert len(heard) == n and sr == RATE and peak <= -3 and seam < .045
    assert dest.stat().st_size < 20_000_000


if __name__ == "__main__":
    DEST.mkdir(exist_ok=True, parents=True)
    for world in (list(map(int, sys.argv[1:])) or [3, 4]):
        voice.cache_clear()
        percussion.cache_clear()
        seed(FILES[world])
        master(spiral_town() if world == 3 else cursed_city())
