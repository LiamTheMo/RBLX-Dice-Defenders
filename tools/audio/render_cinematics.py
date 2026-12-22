"""Stereo roll scores and boss-drop cue masters. Requires numpy, scipy, soundfile."""
import csv
import json
from pathlib import Path
import zlib

import numpy as np
from scipy import signal
import soundfile as sf

import render_combat_banks as dsp


ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "Assets/SFX/cinematic"
SR = dsp.RATE
SOURCES = dsp.TEXTURES
NOTE = 293.664768  # D4
MAJOR = (0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26, 28, 31)
MINOR = (0, 2, 3, 7, 10, 12, 14, 15, 19, 22, 24, 26, 27, 31)


def seed(name):
    dsp.rng = np.random.default_rng(zlib.crc32(name.encode()))


def hz(semitones):
    return NOTE * 2 ** (semitones / 12)


def blank(d):
    return np.zeros((round(d * SR), 2))


def place(mix, sample, at, gain, pan=0):
    if sample.ndim == 1:
        angle = (1 + np.asarray(pan)) * np.pi / 4
        sample = np.column_stack([sample * np.cos(angle), sample * np.sin(angle)])
    dsp.layer(mix, sample, at, gain)


def brush(duration, upward=True):
    start, end = (209, 2590) if upward else (3100, 215)
    return dsp.air(duration, start, end, .89 if upward else .11)


def koto(note, duration=.84):
    """Two close strings, a sharp pick and a quick bend into the note."""
    t = dsp.clock(duration)
    f = hz(note)
    p = dsp.phase(f * (1 + .011 * np.exp(-t / .036)))
    x = np.sin(p) + .57 * np.sin(p * 1.003)
    for n in range(2, min(15, int(14000 / f))):
        ratio = n * np.sqrt(1 + .00038 * n ** 2)
        x += np.sin(p * ratio) * np.sin(2.16 * n) / n ** .8 * np.exp(-n * t / .43)
    x += .43 * dsp.noise(t, 1650, 7800) * np.exp(-t / .007)
    return dsp.taper(x * np.exp(-t / .205), .0008, .063)


def ensemble(duration, notes, attack=.08, heroic=False):
    """Staggered string desks or brighter brass. Independent swells and vibrato."""
    out = blank(duration)
    t = dsp.clock(duration)
    for i, note in enumerate(notes):
        f = hz(note)
        for width in (-1, 1):
            vibrato = np.sin(dsp.rng.uniform(27, 34) * t + dsp.rng.random() * 6)
            drift = .0032 * vibrato + width * .0023 - .026 * np.exp(-t / .036)
            p = dsp.phase(f * (1 + drift))
            swell = (1 - np.exp(-t / attack)) * (.64 + .35 * np.exp(-t / .42))
            x = np.sin(p)
            for n in range(2, min(17, round(8000 / f))):
                x += np.sin(p * n) * n ** (-.98 if heroic else -1.34) * swell
            x += .048 * dsp.noise(t, 630, 4080)
            place(out, dsp.taper(x * swell, .011, duration * .39),
                  dsp.rng.uniform(0, .013), .57 / len(notes) ** .5, width * (.39 + .08 * (i % 4)))
    return out


def wood(pitch):
    x = dsp.strike(pitch, .019, (1, 1.51, 2.84, 3.72, 5.15), .14)
    t = dsp.clock(.041)
    dsp.layer(x, dsp.noise(t, 1300, 5900) * np.exp(-t / .007), .001, .62)
    return dsp.taper(x)


def tumble(mix, start, end, gain, count):
    """Hard lacquered dice glance off the table, then bounce in smaller hops."""
    for i in range(count):
        u = i / count
        pos = start + (end - start) * (1 - (1 - u) ** 1.65)
        p = dsp.rng.uniform(-.7, .7)
        f = dsp.rng.uniform(470, 930)
        g = gain * (1 - .6 * u)
        place(mix, wood(f), pos, g, p)
        place(mix, wood(f * 1.44), pos + dsp.rng.uniform(.009, .026), .48 * g, p * .76)


def glitter(mix, at, notes, step, gain, spread=.68):
    for i, n in enumerate(notes):
        bell = dsp.strike(hz(n), .157, (1, 2.005, 3.012, 5.63))
        pos = at + i * step
        pan = spread * (2 * i / max(1, len(notes) - 1) - 1)
        place(mix, bell, pos, gain * .9 ** i, pan)
        place(mix, bell, pos + .143, gain * .18, -pan)


def hit(mix, at, weight, pitch=0):
    place(mix, dsp.gesture("Kick"), at, .75 * weight)
    place(mix, dsp.strike(hz(pitch - 19), .23, dsp.HIDE, .48), at + .009, weight * .7)
    place(mix, brush(.41, False), at, .42 * weight, .14)
    place(mix, dsp.droplets(.63, 1230, 35, "ember"), at + .014, .32 * weight, -.31)


def reveal(mix, at, size, tonic=0, minor=False):
    third = 3 if minor else 4
    chord = [tonic + i for i in (-24, -12, -5, 0, third, 7)]
    hit(mix, at, .48 + size * .22, tonic)
    place(mix, ensemble(.84 + .19 * size, chord, .017, True), at, .52 + size * .18)
    place(mix, dsp.strike(hz(tonic + 12), .42, dsp.BRONZE), at, .54)
    scale = MINOR if minor else MAJOR
    glitter(mix, at + .027, [tonic + n for n in scale[4:7 + size]], .052, .38)
    if size >= 3:
        cymbal = dsp.clock(1.61)
        place(mix, dsp.noise(cymbal, 3200, 10900) * np.exp(-cymbal / .38), at, .19)
        place(mix, ensemble(1.52, [tonic + i for i in (7, 12, 12 + third)], .155), at + .054, .62)
        place(mix, dsp.gesture("Drum"), at + .154, .36, -.29)
        place(mix, dsp.gesture("Drum"), at + .235, .28, .38)


def master(mix, room=1.24, wet=.27, peak=.78):
    dry = np.column_stack([dsp.band(x, 42, 14900) for x in mix.T])
    stereo = np.column_stack([dsp.hall(x, room, wet) for x in dry.T])
    window = min(len(stereo), SR // 10)
    body = max(dsp.rms(stereo[i:i + window]) for i in range(0, len(stereo) - window + 1, window // 2))
    x = np.tanh(stereo * .32 / max(body, .002))
    x = np.column_stack([dsp.taper(channel, .0008, min(.14, .13 * len(x) / SR)) for channel in x.T])
    return dsp.normalized(x) * peak


# Times on the animation clock in RollCutsceneData. Includes the asset's reverb tail.
ROLLS = {
    "Common": (3.7, [], 1.25, 1.5, 2.05),
    "Rare": (4.6, [1.4], 1.95, 2.2, 2.9),
    "Epic": (5.7, [.9, 2.4], 2.95, 3.2, 4),
    "Legendary": (7.3, [.9, 2.3, 3.7], 4.25, 4.5, 5.55),
    "Mythic": (8.7, [.8, 2.1, 3.4, 4.7], 5.25, 5.5, 6.85),
    "Secret": (13.5, [.6, 1.8, 3, 4.2], 4.6, None, 11.5),
}


def roll(name, tier):
    seed(name)
    duration, accents, radial, push, confirm = ROLLS[name]
    mix = blank(duration)
    tumble(mix, 0, .39, .49, 5)
    place(mix, brush(.54, False), .012, .37, np.linspace(-.6, .6, round(.54 * SR)))
    place(mix, koto(-12), .03, .61)
    place(mix, koto(-5), .126, .35, .36)
    # Establish a major pentatonic phrase. Each higher tier extends the cadence.
    beats = [0, *accents, radial]
    for i, (at, end) in enumerate(zip(beats, beats[1:])):
        width = end - at
        root = (0, 2, 4, 7, 9)[i]
        part = MAJOR[i:i + (3 if i < 3 else 5)]
        for j, note in enumerate(part):
            place(mix, koto(note), at + width * j / len(part), .39 + .10 * (j == 0), (-1) ** j * .36)
        if i:
            place(mix, dsp.strike(hz(root + 12), .24, dsp.ICE), at, .42)
            hit(mix, at, .44 + .13 * i, root)
        if tier >= 2:
            place(mix, ensemble(width + .19, [root - 24, root - 12, root - 5], .095), at, .59)
        flight = min((.48, .33, .59, .45, .36)[i], width * .75)
        gust = dsp.air(flight, (165, 530, 151, 325, 417)[i], (1640, 2480, 1160, 3120, 4050)[i], .79 + .028 * i)
        place(mix, gust, end - flight - .03, .15 + .032 * i, .37 * (-1) ** i)
        tumble(mix, end - flight, end - .065, .128 + .024 * i, 4 + i)
        if tier >= 3:
            place(mix, dsp.strike(hz(-19 + root), .32, dsp.HIDE, .34), at, .59)
            if i > 0:
                glitter(mix, at + .038, [root + 12, root + 19, root + 24], .057, .23)
        if i >= 2:
            for j in range(4):
                place(mix, dsp.gesture("Drum"), at + width * (.49 + .118 * j), .29 + .12 * j, .38 * (-1) ** j)
    place(mix, dsp.tape(dsp.texture("M03_14"), .68), radial - .259, .48)
    reveal(mix, radial, min(tier, 4), 0)
    if name == "Secret":
        # Interrupt a false major reward. Three question marks climb into the cut.
        mix *= np.interp(dsp.clock(duration), [0, 4.87, 5.02, 5.13], [1, 1, .08, 0])[:, None]
        for i, (at, n) in enumerate(((5, 0), (5.6, 3), (6.2, 6))):
            place(mix, koto(n - 5), at, .84, (.58, -.58, 0)[i])
            place(mix, koto(n + 7), at + .083, .51)
            place(mix, dsp.gesture("Drum"), at, .45 + .16 * i)
        place(mix, ensemble(.88, [-25, -13, -1, 6], .21, True), 6.18, 1.05)
        place(mix, brush(.79), 6.21, .63)
        for at in (7.6, 7.77, 8.24, 8.38):
            place(mix, dsp.gesture("Kick"), at, .6 if at in (7.6, 8.24) else .31)
        place(mix, ensemble(1.27, [-25, -13, -6, -1, 3], .29), 8, .89)
        place(mix, brush(1.14), 8.08, .61)
        place(mix, dsp.tape(dsp.texture("M03_15"), -.97), 8.18, .57)
        hit(mix, 9.3, 2)
        place(mix, dsp.strike(73.42, .44, dsp.BRONZE), 9.3, 1.45)
        place(mix, dsp.gesture("Stone"), 9.324, .43)
        place(mix, ensemble(.88, [-24, -12, -5, 3], .029, True), 9.31, 1.16)
        reveal(mix, 10.1, 5, minor=True)
        for j, semitone in enumerate([0, 7, 10, 12, 15, 19]):
            place(mix, koto(semitone), 10.36 + j * .127, .52, .49 * (-1) ** j)
    else:
        place(mix, brush(.41, False), push, .35)
        if tier >= 3:
            glitter(mix, push + .14, [19, 16, 12, 7], .085, .27)
    place(mix, wood(634), confirm, .29)
    if name == "Secret":
        place(mix, dsp.strike(hz(12), .53, dsp.BRONZE), confirm, .54)
        glitter(mix, confirm + .026, (15, 19, 24, 27, 31), .076, .39)
        place(mix, dsp.droplets(1.36, 1960, 36, "ice"), confirm + .093, .15)
    else:
        place(mix, koto(12), confirm, .57)
        place(mix, koto(19), confirm + .071, .32)
    x = master(mix, 1.24 + tier * .19, .24 + .022 * tier)
    if name == "Secret":
        x *= np.interp(dsp.clock(duration), [0, 6.987, 7, 7.59, 7.6], [1, 1, 0, 0, 1])[:, None]
    return x


def short_rolls():
    times = {"Windup": .82, "Whoosh": .43, "Accent": .61, "Chime": .96, "Push": .51, "Confirm": .5,
             "QMark": .44, "DarkPulse": .62, "RiseTone": 1.3, "Impact": 1.18, "SecretChime": 1.85}
    for name, duration in times.items():
        seed(name)
        x = blank(duration)
        if name == "Windup":
            tumble(x, 0, .42, .51, 6)
            place(x, brush(.7), .02, .29)
        elif name in ("Whoosh", "Push", "RiseTone"):
            place(x, brush(duration, name == "RiseTone"), 0, .46)
            if name == "RiseTone":
                place(x, ensemble(duration, [-13, -1, 6], .2), 0, .81)
        elif name in ("Accent", "Impact", "DarkPulse"):
            hit(x, 0, 1)
            if name != "DarkPulse":
                place(x, koto(7 if name == "Accent" else -12), .01, .78)
        elif name == "SecretChime":
            reveal(x, 0, 4, minor=True)
        elif name == "Chime":
            glitter(x, 0, (0, 7, 12), .063, .76)
        else:
            place(x, wood(611), 0, .45)
            place(x, koto(0 if name == "Confirm" else -5), .003, .58)
            place(x, koto(12 if name == "Confirm" else 7), .084, .45)
        yield name, master(x, .77, .2)


def drop(row):
    """Preserve the original character takes, composing around their timing and key."""
    name = row["file"][:-4]
    seed(name)
    boss, cue = name.split("_")[1:3]
    root = {"M03": 0, "M04": 3, "M05": -5}[boss]
    d = row["dur_s"]
    x = blank(d)
    original, sr = sf.read(SOURCES / row.get("dir", "") / row["file"], always_2d=True)
    assert sr == SR and abs(len(original) / sr - d) < .005
    place(x, original, 0, 1)
    if cue.startswith("V"):
        # Centre the performance. A filtered double at the sides leaves the words clear.
        take = original[:, 0]
        low = dsp.band(take, 135, 780)
        place(x, low, .014, .32, -.54)
        place(x, dsp.band(take, 660, 3600), .026, .24, .64)
        return master(x, .68, .15)
    y = blank(d)
    number = {"R01": "01", "R02": "20"}.get(cue, cue)
    n = int(number)
    if boss == "M04" and n >= 19:
        n -= 1  # Court Jester adds an encore snap between reveal and dissolve.
    if n == 1:
        place(y, koto(root - 12), 0, .56)
        if boss == "M03":
            hit(y, 0, 1.22)
            place(y, ensemble(2.45, [-24, -12, -5, 3], .044, True), 0, 1.13)
            place(y, dsp.gesture("Gong"), .19, .47)
        elif boss == "M04":
            for j, note in enumerate((3, 7, 10, 15)):
                place(y, koto(note), j * .08, .46)
            tumble(y, .3, .56, .56, 7)
        else:
            place(y, dsp.gesture("Drum"), 0, .86)
            place(y, dsp.gesture("Drum"), .28, .73)
            place(y, dsp.gesture("Coins"), .06, .39)
    elif n in (2, 8, 12, 20):
        chord = [root - 12, root - 5, root, root + (3 if boss == "M03" and n < 20 else 4)]
        place(y, ensemble(d, chord, .11, n == 8), 0, .86)
        if n == 12:
            y *= np.linspace(.04, 1, len(y))[:, None]
        elif n != 8:
            for i, note in enumerate(chord):
                place(y, koto(note + 12), i * d / 5, .22, .41 * (-1) ** i)
    elif n in (3, 9, 19):
        notes = MAJOR if boss != "M03" or n == 19 else MINOR
        for i in range(4):
            place(y, koto(root + notes[i + 5]), i * d * .22, .36, .46 * (-1) ** i)
        glitter(y, .1, [root + n for n in notes[8:12]], .17, .25)
    elif n == 5:
        t = dsp.clock(d)
        for pan in (-.7, .7):
            haze = dsp.noise(t, 260 if boss == "M03" else 880, 2750)
            place(y, haze * (.72 + .22 * np.sin(2.35 * t + pan)), 0, .39, pan)
        y *= np.sin(np.pi * t / d)[:, None] ** .66
    elif n in (4, 6, 11, 14, 22):
        place(y, brush(d, n != 22), 0, .49, np.linspace(-.77, .77, len(y)))
        if n in (6, 11):
            for i, delta in enumerate([0, 7, 12, 19]):
                place(y, koto(root + delta), i * d * .22, .47, .25 * (-1) ** i)
    elif n == 7:
        hit(y, 0, .66 if boss == "M04" else 1.16, root)
        if boss == "M03":
            place(y, dsp.gesture("Blade"), .139, .29)
            place(y, ensemble(1.64, [-24, -12, -5], .08, True), 0, .81)
        elif boss == "M04":
            tumble(y, .08, .36, .4, 6)
        else:
            place(y, dsp.gesture("Coins"), .06, .54)
    elif n == 13:
        t = dsp.clock(d)
        place(y, dsp.noise(t, 90, 290) * np.exp(-t / .15), 0, .31)
    elif n == 15:
        tumble(y, 0, .62, .58, 14)
        place(y, dsp.droplets(.88, 2100, 42, "ice" if boss == "M03" else "ember"), 0, .45)
    elif n == 16:
        glitter(y, 0, [root + n for n in [0, 7, 12, 16, 19]], .092, .58)
        place(y, koto(root), .026, .8)
    elif n == 17:
        reveal(y, 0, 4, root)
        if boss == "M04":
            tumble(y, .38, .84, .49, 8)
        elif boss == "M05":
            place(y, dsp.gesture("Coins"), .32, .59)
    elif n == 18 and "Encore" in name:
        place(y, wood(1263), 0, .78)
        place(y, koto(root + 12), .029, .55)
    elif n in (10, 18, 21, 23):
        place(y, brush(d, False), 0, .26, np.linspace(.62, -.62, len(y)))
        place(y, koto(root + (7 if n == 23 else -5)), .021, .48)
    else:
        raise ValueError(name)
    # Keep the original voices audible inside mixed character cues.
    ratio = .54 if n in (7, 8, 10, 18) else .88
    y *= ratio * dsp.rms(x) / max(.0001, dsp.rms(y))
    return master(x + y, min(d * 1.2, 1.66), .25)


def write(name, samples):
    path = OUT / (name + ".wav")
    sf.write(path, samples, SR, subtype="PCM_16")
    info = sf.info(path)
    assert info.frames == len(samples) and info.samplerate == SR and info.channels == 2
    assert info.duration < 420 and path.stat().st_size < 20_000_000
    print(f"{name} {info.duration:.3f}s {path.stat().st_size} bytes")


def measure(name, samples):
    peak = abs(signal.resample_poly(samples, 4, 1, axis=0)).max()
    assert np.isfinite(samples).all() and 0 < peak < 1
    return [name, round(len(samples) / SR, 5),
            *np.round(20 * np.log10([abs(samples).max(), dsp.rms(samples), peak]), 2)]


def bank(name, cues, index, measurements):
    gap = blank(.22)
    parts = [gap]
    for key, x in cues:
        assert key not in index
        start = sum(map(len, parts)) / SR
        index[key] = dict(bank=name, start=round(start, 6), finish=round(start + len(x) / SR, 6))
        measurements.append(measure(key, x))
        parts.extend([x, gap])
    write(name, np.concatenate(parts))


def main():
    OUT.mkdir(exist_ok=True)
    index, measurements = {}, []
    for tier, name in enumerate(ROLLS):
        x = roll(name, tier)
        write("Roll_" + name, x)
        measurements.append(measure("Roll_" + name, x))
    bank("RollCues", short_rolls(), index, measurements)
    cues = json.loads((SOURCES / "manifest.json").read_text())
    for name, bus in [("DropEffects", "CutsceneSfx"), ("DropScore", "CutsceneScore")]:
        bank(name, ((row["file"][:-4], drop(row)) for row in cues if row["bus"] == bus), index, measurements)
    (OUT / "manifest.json").write_text(json.dumps(index, indent=2) + "\n", encoding="utf-8")
    with (OUT / "measurements.csv").open("w", newline="") as report:
        writer = csv.writer(report)
        writer.writerow(["Name", "Duration", "Peak dBFS", "RMS dBFS", "4x peak dB"])
        writer.writerows(measurements)


if __name__ == "__main__":
    main()
