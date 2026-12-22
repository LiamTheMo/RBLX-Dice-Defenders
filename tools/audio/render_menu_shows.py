"""Render the trait and evolution scores and variable one-shots.

Run python -B tools/audio/render_menu_shows.py with NumPy, SciPy, soundfile
and imageio_ffmpeg. Only the files in Assets/SFX/shows are written.
"""
import hashlib
import json
import subprocess

import imageio_ffmpeg
import numpy as np
import soundfile as sf

import render_combat_banks as dsp
from render_cinematics import ensemble, wood
from render_shrine import (
    ROOT, SR, BELL, GLASS, blank, breath, clock, dice, drum, hz, koto,
    master, measure, noise, phase, place, seed, sparkle, strike, taper,
)

OUT = ROOT / "Assets/SFX/shows"
FEEDBACK = ROOT / "Assets/SFX/game_rework"
GUARD = .20


class Score:
    """Bound each layer, including its decay, to its interval on the show clock."""

    def __init__(self, duration):
        self.audio = blank(duration)
        self.events = {}
        index = json.loads((FEEDBACK / "manifest.json").read_text())
        for name, at, gain in (("TraitBlackout", 0, 1.07), ("TraitRiser", .15, .82)):
            item = index[name]
            sample, rate = sf.read(FEEDBACK / "GameFeedback.wav",
                                   start=round(item["start"] * SR), stop=round(item["finish"] * SR))
            assert rate == SR
            self.layer(name, at, len(sample) / SR, 0)[:] = sample[:, None] * gain

    def layer(self, name, start, length, release=.025):
        self.events[name] = (start, blank(length), release)
        return self.events[name][1]

    def mix(self):
        timings = {}
        for name, (start, data, release) in self.events.items():
            if release:
                n = round(release * SR)
                data[-n:] *= np.linspace(1, 0, n)[:, None]
            assert np.max(abs(data[:441])) > .0001, name
            assert round(start * SR) + len(data) <= len(self.audio)
            place(self.audio, data, start, 1)
            timings[name] = {"start": start, "seconds": len(data) / SR}
        return master(self.audio, end=.133), timings


def mythic():
    seed("Petal constellation")
    score = Score(3.7)
    star = score.layer("MythicStarFall", .55, .45, .006)
    t = clock(.45)
    u = t / .45
    p = phase(hz(26) * 2 ** (-1.7 * u ** 2))
    shimmer = np.sin(p) + .33 * np.sin(2.012 * p) + .17 * np.sin(3.1 * p)
    place(star, taper(shimmer * (.058 + .084 * u), .004), 0, 1, .74 * (1 - u))
    place(star, dsp.air(.45, 4600, 517, .92), 0, .144)
    for at, n in zip([0, .124, .224, .305, .37, .419], [31, 28, 26, 24, 21, 19]):
        place(star, strike(hz(n), .053, GLASS), at, .098, .67 - at * 1.4)
    land = score.layer("MythicStarLand", 1, .6)
    drum(land, 0, .398, 87)
    place(land, strike(hz(12), .164, BELL, .004), 0, .237)
    place(land, dice()[1], 0, .531)
    sparkle(land, .027, [12, 19, 21, 24, 26, 31, 33, 36], .041, .169)
    sweep = score.layer("MythicLightSweep", 1.05, .65, .012)
    place(sweep, dsp.air(.65, 310, 4700, .88), 0, .179, np.linspace(-.71, .67, len(sweep)))
    for i, n in enumerate([7, 14, 19]):
        place(sweep, strike(hz(n), .13, GLASS, .002)[::-1], 0, .11, (-1) ** i * .61)
    bloom = score.layer("MythicBloom", 1.7, 1.2, .198)
    drum(bloom, 0, .45, 73)
    place(bloom, dsp.air(.76, 3640, 290, .073), 0, .151)
    for i, n in enumerate([-12, -5, 0, 4, 7, 12, 19]):
        side = (-1) ** i * (.14 + i * .11)
        place(bloom, strike(hz(n), .39, BELL if i < 3 else GLASS, .001), .006 * i, .21, side)
        if i < 5:
            breath(bloom, .018, n, 1.12, .128, -side)
    sparkle(bloom, .102, [12, 16, 19, 24, 31], .069, .116, .207)
    return score.mix()


def heart(out, f, gain):
    for at, mult, level in ((0, 1, 1), (.139, 1.22, .55)):
        t = clock(.21)
        p = phase(f * mult * (1 + .64 * np.exp(-t / .025)))
        pulse = np.sin(p) + .45 * np.sin(1.96 * p) + .217 * np.sin(2.54 * p)
        pulse += .34 * noise(t, 62, 374) * np.exp(-t / .021)
        place(out, taper(pulse * np.exp(-t / .06), .004), at, level * gain)


def secret():
    seed("Fractured eclipse")
    score = Score(4.8)
    strain = score.layer("SecretStrain", .5, 1.6, .001)
    t = clock(1.6)
    u = t / 1.6
    p = phase(59 * (1 + .29 * u + .013 * np.sin(t * 19)))
    place(strain, taper((np.sin(p) + .53 * np.sin(1.497 * p)) * (.104 + .118 * u), .06, .001), 0, 1)
    for i, f in enumerate([315, 466, 611]):
        bend = phase(f * (1 + .13 * u ** 2 + .008 * noise(t, 3, 24)))
        tension = np.sin(bend) + .43 * np.sin(2.056 * bend) + .25 * np.sin(3.79 * bend)
        place(strain, tension * (.038 + .061 * u) * np.sin((i + 3.2) * t) ** 8, 0, 1, (-1) ** i * .49)
    place(strain, dsp.air(1.6, 109, 1050, .971), 0, .128)
    heart(score.layer("SecretHeart1", .6, .35), 76, .648)
    heart(score.layer("SecretHeart2", 1, .4), 59, .872)
    for i, at in enumerate([1.45, 1.6, 1.75]):
        edge = score.layer(f"SecretCut{i + 1}", at, .35 if i == 2 else .25, .009)
        side = (-1) ** i
        t = clock(.117)
        p = phase((1330 + i * 390) * (1 + 1.35 * (1 - np.exp(-t * 49))))
        slice_noise = noise(t, 3640, 10600) + .71 * np.sin(p)
        place(edge, taper(slice_noise * np.exp(-t / .028), .00031), 0,
              .26 + .038 * i, side * np.linspace(-.71, .79, len(t)))
        place(edge, dsp.air(.139, 6200, 700, .146), 0, .277, .21 * side)
        place(edge, strike(hz([19, 24, 31][i]), .095, GLASS, -.04), .026, .167, side * .43)
    hit = score.layer("SecretBreak", 2.1, 1.5, .17)
    drum(hit, 0, .77, 56)
    place(hit, dsp.air(.94, 169, 49, .04), 0, .26)
    for side in (-1, 1):
        place(hit, dsp.droplets(1.34, 2040, 114, "ice"), 0, .136, side * .78)
        place(hit, dsp.droplets(.58, 280, 29, "stone"), 0, .181, side * .39)
        place(hit, dsp.air(.73, 5330, 440, .077), 0, .207, side * .63)
    title = score.layer("SecretTitle", 2.4, .6, .113)
    drum(title, 0, .756, 81)
    place(title, ensemble(.58, [-24, -17, -12, -5], .014, True), 0, .464)
    place(title, wood(182), 0, .41)
    fire = score.layer("SecretBurn", 2.1, 2.5, .56)
    t = clock(2.5)
    for side in (-1, 1):
        flames = noise(t, 61, 285) + .4 * noise(t, 290, 1260) + .13 * noise(t, 1380, 6300)
        motion = np.clip(.77 + .21 * noise(t, 2, 14), .27, 1.3)
        place(fire, taper(flames * motion * np.exp(-t / 2.94), .006), 0, .172, side * .67)
        place(fire, dsp.droplets(2.5, 2260, 89, "ember"), 0, .079, side)
    return score.mix()


def evolve():
    seed("Ascension")
    score = Score(5.8)
    orbit = score.layer("EvolveOrbit", .6, 1.4)
    for i, n in enumerate([0, 7, 12, 19]):
        pan = np.linspace(-.8, .8, round(.5 * SR)) * (-1) ** i
        place(orbit, dsp.air(.5, 450, 3480, .61), .296 * i, .094, pan)
        sparkle(orbit, .31 * i, [n + 12, n + 16], .064, .093)
    charge = score.layer("EvolveCharge", 2, 1.1, .001)
    t = clock(1.1)
    u = t / 1.1
    p = phase(hz(-12) * 2 ** (.08 * u ** 3))
    place(charge, (np.sin(p) + .51 * np.sin(2.007 * p)) * (.043 + .11 * u), 0, 1)
    for i, n in enumerate([0, 4, 7, 12, 19, 24]):
        place(charge, strike(hz(n), .109, GLASS)[::-1], .1 * i, .149, (-1) ** i * .46)
    place(charge, dsp.air(1.1, 235, 4630, .969), 0, .183)
    for i, pos in enumerate(np.linspace(0, 1, 16)):
        at = 1.07 * (1 - (1 - pos) ** 1.55)
        place(charge, dice()[i % len(dice())], at, .48 + .41 * pos, .45 * (-1) ** i)
    burst = score.layer("EvolveBurst", 3.1, 1.5, .29)
    drum(burst, 0, .728, 68)
    place(burst, dsp.air(.735, 3630, 330, .064), 0, .22)
    place(burst, ensemble(1.48, [-24, -12, -5, 0, 4, 7, 12], .024, True), 0, .38)
    for side in (-1, 1):
        place(burst, dsp.droplets(1.04, 2010, 49, "ice"), 0, .124, side * .73)
    sparkle(burst, 0, [7, 12, 16, 19, 24, 28], .032, .217, .197)
    tick = score.layer("EvolveStarsPop", 3.5, .25)
    place(tick, wood(1060), 0, .352)
    sparkle(tick, .006, [24, 31], .033, .212, .055)
    stamp = score.layer("EvolveStarStamp", 3.97, .5)
    place(stamp, wood(286), 0, .47)
    place(stamp, dice()[2], 0, 1)
    place(stamp, strike(hz(12), .113, dsp.STEEL, .002), .005, .235)
    fanfare = score.layer("EvolveFanfare", 4.05, 1.75, .264)
    for i, (at, n, d) in enumerate([(0, 4, .19), (.148, 7, .224), (.323, 9, .26),
                                    (.55, 14, .368), (.876, 12, .858)]):
        side = (-1) ** i * .34
        breath(fanfare, at, n, d, .321, -side)
        place(fanfare, koto(n - 12, d + .11), at, .106, side)
        place(fanfare, strike(hz(n + 12), d * .37, GLASS), at, .14, side)
    place(fanfare, strike(hz(0), .29, BELL), .876, .217)
    return score.mix()


def dynamic():
    seed("Crystal rain")
    x = np.zeros_like(clock(1.8))
    for i, n in enumerate([36, 31, 33, 28, 26, 24, 19, 21, 16, 14, 12]):
        dsp.layer(x, strike(hz(n), .119, GLASS, .003), .108 * i ** 1.12, .9 ** i)
    yield "MythicSparkle", x
    for i in range(3):
        t = clock(.2)
        p = phase((2160 + i * 457) * np.exp(-t / .041) * (1 + .36 * noise(t, 32, 540)))
        x = (np.sin(p) + noise(t, 1950, 8730)) * np.exp(-t / .021)
        for _ in range(5):
            dsp.layer(x, strike(dsp.rng.uniform(1350, 4270), .004, dsp.ICE, .53),
                      dsp.rng.uniform(.017, .151), .654)
        yield f"SecretCrackle{i + 1}", x
    for i, n in enumerate((0, 2, 4, 7, 9)):
        x = strike(hz(n + 12), .05, GLASS, -.043)
        dsp.layer(x, dice()[i], .004, 1.27)
        dsp.layer(x, wood(hz(n)), .013, .439)
        yield f"EvolveAbsorb{i + 1}", x
    x = dsp.air(.5, 287, 4430, .53)
    for i, n in enumerate([7, 19, 14, 26, 31]):
        dsp.layer(x, strike(hz(n), .028, GLASS, -.057), .056 * i, 1.28 * .87 ** i)
    yield "HologramTeleport", x


def make_bank():
    regions = {}
    gap = np.zeros_like(clock(GUARD))
    pieces = [gap]
    frame = len(gap)
    for name, cue in dynamic():
        x = .704 * dsp.normalized(taper(dsp.band(cue, 65, 14100), .00022, .026))
        assert np.max(abs(x[:44])) > .001, name
        regions[name] = {"start": frame / SR, "finish": (frame + len(x)) / SR, **measure(x)}
        pieces.extend([x, gap])
        frame += len(x) + len(gap)
    return np.concatenate(pieces), regions


def export(name, data):
    path = OUT / f"{name}.wav"
    sf.write(path, data, SR, subtype="PCM_16")
    x, rate = sf.read(path)
    assert rate == SR and x.shape == data.shape
    stats = measure(x)
    assert stats["peakDbTP"] <= -2.2
    report = subprocess.run([
        imageio_ffmpeg.get_ffmpeg_exe(), "-nostdin", "-i", str(path),
        "-af", "loudnorm=print_format=json", "-f", "null", "-"
    ], capture_output=True, check=True, text=True).stderr
    stats["lufs"] = float(json.loads(report[report.rfind("{"):report.rfind("}") + 1])["input_i"])
    stats["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
    print(name, stats)
    return stats


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    tracks = {}
    for name, render in (("MythicTrait", mythic), ("SecretTrait", secret), ("Evolution", evolve)):
        x, events = render()
        assert np.max(abs(x[:44])) > .0001 and not np.any(x[-1])
        tracks[name] = {**export(name, x), "events": events}
    bank, regions = make_bank()
    manifest = {
        "sampleRate": SR,
        "dice": json.loads((ROOT / "Assets/SFX/shrine/manifest.json").read_text())["source"],
        "stereo": tracks,
        "mono": {"ShowCues": {**export("ShowCues", bank), "regions": regions}},
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
