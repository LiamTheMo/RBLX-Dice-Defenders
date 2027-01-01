"""Run python -B tools/audio/render_shrine.py to render the shrine stereo masters.

Requires numpy, scipy, soundfile and imageio_ffmpeg. All instruments and sound
design are synthesized here except the individual dice impacts sampled from
Joseph Sardin's CC0 recording Two dice on wooden table (see manifest).
"""
import hashlib
import json
import subprocess
from functools import cache

import imageio_ffmpeg
import numpy as np
from scipy import signal
import soundfile as sf

import render_combat_banks as dsp
from render_cinematics import ROOT, SR, blank, hz, koto, place, seed
from render_combat_banks import clock, noise, phase, strike, taper, TAU


OUT = ROOT / "Assets/SFX/shrine"
DICE = OUT / "source/Dice.ogg"
ROLLS = {
    # duration, color landings, pull, burst, rush, reveal
    "Common": (2.2, [.7], .9, 1.25, 1.5, 2.05),
    "Rare": (3.1, [1.4], 1.6, 1.95, 2.2, 2.9),
    "Epic": (4.2, [.9, 2.4], 2.6, 2.95, 3.2, 4),
    "Legendary": (5.8, [.9, 2.3, 3.7], 3.9, 4.25, 4.5, 5.55),
    "Mythic": (7.2, [.8, 2.1, 3.4, 4.7], 4.9, 5.25, 5.5, 6.85),
    "Secret": (12, [.6, 1.8, 3, 4.2], 4.25, 4.6, None, 11.5),
}
REGIONS = {
    "Twinkle1": (.2, .6), "Twinkle2": (.8, 1.2), "Twinkle3": (1.4, 1.8),
    "Burst": (2, 2.4), "QMark": (2.6, 2.8), "Reveal": (3, 3.3),
    "LotusIntro": (3.5, 4.3), "Ribbon": (4.5, 4.75),
}
GLASS = (1, 2.007, 3.012, 4.8, 6.84)
BELL = (1, 1.003, 1.501, 2.002, 2.61, 3.054, 4.18)


@cache
def dice():
    x, rate = sf.read(DICE)
    assert rate == 48000
    # Independent impacts, retaining the short reflection off the table.
    takes = []
    for ms in (100, 4129, 4210, 7293, 7369, 10286, 12857, 15254, 19493, 21599, 24146, 26529):
        clip = x[(ms - 5) * 48:(ms + 54) * 48]
        clip = signal.resample_poly(clip, 147, 160)
        takes.append(taper(dsp.normalized(clip), .001, .02))
    return takes


def drum(out, at, level, f=79):
    t = clock(.8)
    p = phase(f * (1 + .7 * np.exp(-t / .016) + .09 * np.exp(-t / .12)))
    x = sum(a * np.sin(p * r) * np.exp(-t * d) for a, r, d in (
        (1, 1, 5.8), (.59, 1.59, 9), (.41, 2.14, 15), (.29, 3.56, 21)))
    x += .53 * noise(t, 130, 675) * np.exp(-t / .028)
    x += .23 * noise(t, 700, 4100) * np.exp(-t / .008)
    place(out, taper(x, .001), at, level)


def breath(out, at, note, length, gain, pan, choir=False):
    """A bent bamboo flute note or an open vowel with a broad vibrato."""
    t = clock(length)
    drift = np.sin(dsp.rng.uniform(28, 36) * t + dsp.rng.random() * TAU)
    f = hz(note) * (1 + .005 * drift - .044 * np.exp(-t / .049))
    p = phase(f)
    if choir:
        x = np.sin(p) * .75
        for n in range(2, 13):
            formant = np.exp(-((n * hz(note) - 730) / 220) ** 2)
            formant += .45 * np.exp(-((n * hz(note) - 1140) / 195) ** 2)
            x += (formant + .08) * np.sin(n * p) / n ** .66
    else:
        x = np.sin(p) + .22 * np.sin(2 * p) + .083 * np.sin(3 * p)
        x += noise(t, 700, 4800) * (.09 + .34 * np.exp(-t / .095))
    place(out, x * np.sin(np.pi * t / length) ** .74, at, gain, pan)


def petals(out, at, length, gain):
    for _ in range(round(length * 32)):
        t = clock(dsp.rng.uniform(.032, .121))
        f = dsp.rng.uniform(1000, 5400)
        x = noise(t, f, f * 1.8) * np.sin(np.linspace(0, np.pi, len(t))) ** 2
        place(out, x, at + dsp.rng.uniform(0, length - .13), gain * dsp.rng.uniform(.3, 1), dsp.rng.uniform(-1, 1))


def sparkle(out, at, notes, step, gain, decay=.083):
    for i, n in enumerate(notes):
        pan = (-1) ** i * (.26 + .37 * dsp.rng.random())
        place(out, strike(hz(n), decay, GLASS, .004), at + i * step, gain * .91 ** i, pan)


def ribbon(out, at, side, gain):
    t = clock(.25)
    x = .45 * dsp.air(.25, 1180, 5800, .56)
    for f in (hz(12), hz(19), hz(26)):
        x += .31 * np.sin(TAU * f * (t + .001 * np.sin(9 * t)))
    place(out, x * np.sin(np.pi * t / .25), at, gain, side * .81 * np.cos(t * np.pi / .25))


def lotus(out):
    seed("Opening petals")
    petals(out, 0, .8, .034)
    place(out, dsp.air(.64, 170, 2150, .68), 0, .094)
    place(out, koto(-12), .012, .226, -.26)
    place(out, strike(hz(7), .224, BELL, .002), .055, .15, .2)
    sparkle(out, .158, [12, 14, 19], .096, .091)
    breath(out, .103, 0, .69, .099, -.16)


def color(out, at, step):
    note = [0, 2, 7, 9, 14][step]
    place(out, koto(note, .6), at, .285, -.14)
    place(out, strike(hz(note + 12), .12, GLASS), at + .009, .181, .16)
    drum(out, at, .255, 98)
    if step == 0:
        place(out, dsp.air(.95, 410, 3900), at, .092)
    elif step == 1:
        place(out, strike(1270, .048, (1, 2), -.71), at + .047, .185, -.21)
        place(out, dsp.droplets(.94, 936, 14, "bubble"), at + .082, .147, .33)
    elif step == 2:
        t = clock(.36)
        arc = phase(1800 * np.exp(-t * 6) * (1 + .21 * noise(t, 14, 250)))
        spark = (np.sin(arc) + noise(t, 2400, 8600)) * np.exp(-t / .099)
        place(out, taper(spark), at + .024, .157, -.23)
        sparkle(out, at + .187, [19, 26, 31], .084, .091)
    elif step == 3:
        place(out, strike(hz(-10), .22, dsp.BRONZE, .089), at, .192)
        for n, pan in ((-10, -.6), (-5, .32), (2, .61)):
            breath(out, at, n, 1, .125, pan, True)
    else:
        petals(out, at, .95, .053)
        for i, n in enumerate([2, 7, 9, 12, 14, 19]):
            place(out, koto(n, .38), at + .041 * (i + 1), .127, -.6 + .22 * i)


def burst(out, at, tier):
    length = [.5, .7, .9, 1.3, 1.6][tier]
    drum(out, at, .262 + .081 * tier, [136, 97, 80, 72, 65][tier])
    place(out, dsp.air(.45, 2660, 270, .051), at, .167)
    sparkle(out, at, [12, 19, 24, 26, 31], .041, .241, .12)
    for side in (-1, 1):
        place(out, dsp.droplets(.8, 1980, 19, "ice"), at + .013, .097, .71 * side)
    if tier == 0:
        place(out, strike(866, .055, (1, 2), -.57), at, .248)
    if tier == 1:
        for side in (-1, 1):
            place(out, dsp.droplets(.7, 1400, 56, "bubble"), at, .123, side * .62)
    if tier == 2:
        place(out, dsp.air(.87, 211, 61, .07), at, .27)
        place(out, dsp.droplets(.58, 172, 33, "stone"), at, .198)
    if tier >= 2:
        for n, pan in ((-12, -.42), (-5, .51), (0, .11), (7, -.36), (14, .44)):
            place(out, strike(hz(n), length * .239, GLASS if tier == 2 else BELL, .006), at, .176, pan)
    if tier >= 3:
        place(out, strike(hz(-19), .38, dsp.BRONZE, .15), at, .261)
        for n, pan in ((-12, -.21), (-5, .45), (2, -.7), (7, .23)):
            breath(out, at, n, length, .146, pan, True)
    if tier == 4:
        drum(out, at + .142, .319, 85)
        petals(out, at, 1.56, .051)
        place(out, dsp.air(1.42, 560, 3250, .31), at, .119, .23)
        sparkle(out, at + .235, [14, 19, 21, 26, 31, 36], .078, .122, .175)


def reveal(out, at):
    place(out, dice()[2], at, 1.44)
    place(out, dice()[0], at + .024, .96, .19)
    place(out, strike(hz(12), .092, BELL, .004), at + .029, .256)
    place(out, strike(hz(24), .068, GLASS), at + .048, .13, -.15)


def secret(out):
    t = clock(2)
    rumble = noise(t, 53, 183) * (.47 + .24 * np.sin(14 * t) + .2 * t)
    place(out, taper(rumble, .33, .088), 5, .237)
    for i, f in enumerate([248, 311, 372]):
        at = 5 + .6 * i
        place(out, strike(f, .098, (1, 1.014, 2.74, 4.9), .061), at, .589)
        place(out, strike(f * 4.6, .016, (1, 1.82, 2.64)), at, .329)
        place(out, dsp.droplets(.46, 294, 17, "stone"), at + .074, .116, .39 * (-1) ** i)
        w = clock(.63)
        whisper = noise(w, 346, 848) + .57 * noise(w, 960, 1550) + .38 * noise(w, 3900, 7350)
        place(out, taper(whisper * np.exp(-w * 3.9), .022)[::-1], at, .207, .69 * (-1) ** i)
    for f in [227, 238, 341]:
        t = clock(.6)
        place(out, taper(np.sin(phase(f * 2 ** (t * 1.61))), .097, .032), 6.2, .172)
    drum(out, 7.6, .71, 59)
    drum(out, 7.748, .396, 72)
    t = clock(1.3)
    for f, side in ((293, -.53), (440, .26), (587, .48), (884, -.64)):
        p = phase(f * 2 ** (t / 1.3))
        place(out, taper((np.sin(p) + .22 * np.sin(2.03 * p)) * (t / 1.3) ** 1.5), 8, .092, side)
    for i, n in enumerate([0, 7, 12, 14, 19, 24, 26, 31, 36]):
        place(out, strike(hz(n), .115, GLASS, .001)[::-1], 8 + .088 * i, .165, .58 * (-1) ** i)
    place(out, dsp.air(1.3, 330, 5620, .965), 8, .158)
    drum(out, 9.3, .989, 58)
    place(out, dsp.air(.84, 179, 67, .053), 9.3, .297)
    for side in (-1, 1):
        place(out, dsp.droplets(.86, 2190, 104, "ice"), 9.3, .18, .77 * side)
        place(out, dsp.air(.59, 6710, 1220, .045), 9.3, .204, side * .5)
    for f, gain, pan in ((110, .414, 0), (220, .197, -.38), (329, .183, .41), (466, .092, -.25)):
        place(out, strike(f, .534, BELL, .014), 10.1, gain, pan)
    place(out, strike(657, .407, (1, 1.006, 2.074, 3.19), .001), 10.108, .152, -.2)
    place(out, strike(110, .31, dsp.BRONZE, .111), 10.109, .217, .1)
    breath(out, 10.1, -2, 1.4, .19, .37, True)
    breath(out, 10.1, -9, 1.4, .18, -.49, True)


def room(out):
    # Fixed stereo room response keeps the first 300 ms sample-identical on
    # both sides of the transition from the opening bank to the known score.
    seed("Cedar room")
    for channel in out.T:
        dry = dsp.band(channel, 38, 15500)
        t = clock(1.42)
        ir = (noise(t, 225, 5100) + noise(t, 105, 1380)) * np.exp(-t * 5)
        ir *= 1 - np.exp(-t * 38)
        channel[:] = dry
        dsp.layer(channel, signal.fftconvolve(dry, ir / np.linalg.norm(ir)), .028, .115)
        for delay, gain in ((.016, .081), (.049, -.061), (.081, .073)):
            dsp.layer(channel, dry, delay, gain)


def master(out, rest=None, end=.056):
    room(out)
    if rest:
        for start, stop in rest:
            a, b = round(start * SR), round(stop * SR)
            n = round(.018 * SR)
            out[a-n:a] *= np.linspace(1, 0, n)[:, None]
            out[a:b] = 0
    n = round(end * SR)
    out[-n:] *= np.linspace(1, 0, n)[:, None]
    return .76 * np.tanh(out * 1.2)


def score(name, tier):
    length, lands, pull, hit, rush, finish = ROLLS[name]
    out = blank(length)
    lotus(out)
    seed(name + " shrine")
    t = clock(hit - .335)
    lift = t / t[-1]
    p = phase(hz(-12) * (1 + .005 * np.sin(t * 19) + .026 * lift ** 4))
    hum = np.sin(p) + .57 * np.sin(1.5 * p) + .3 * np.sin(3.015 * p)
    hum += .56 * np.sin(4 * p) * lift ** 2 + .41 * np.sin(6.012 * p) * lift ** 4
    place(out, taper(hum * (.064 + .066 * lift), .29), .305, 1)
    count = max(2, round(pull / .48))
    for i in range(count):
        u = i / (count - 1)
        ribbon(out, .306 + (pull - .539) * (1 - (1 - u) ** 1.32), (-1) ** i, .091)
    n = round((hit - .3) * 7)
    for i in range(n):
        u = i / (n - 1)
        at = .312 + (hit - .406) * (1 - (1 - u) ** 1.46)
        pan = dsp.rng.uniform(-.64, .64)
        place(out, dice()[dsp.rng.integers(len(dice()))], at, .54 + .29 * u, pan)
        if dsp.rng.random() < .44:
            place(out, dice()[i % len(dice())], at + .017, .239, pan * .69)
    for i, at in enumerate(lands):
        step = i if tier == 0 else i + 1
        color(out, at, step)
        if i < len(lands) - 1:
            breath(out, at + .11, [2, 7, 9][i], lands[i + 1] - at - .16, .149, (-1) ** i * .34)
            place(out, koto([-5, 2, 7][i]), at + .58, .154, (-1) ** i * .41)
    for n in (0, 7, 12, 19):
        place(out, strike(hz(n), .062, GLASS)[::-1], pull, .189, dsp.rng.uniform(-.5, .5))
    place(out, dsp.air(.32, 480, 4100, .943), pull, .185)
    burst(out, hit, min(tier, 4))
    rests = [(hit - .031, hit)]
    if rush is None:
        secret(out)
        rests.append((7, 7.6))
    else:
        d = min(.8, finish - rush)
        place(out, dsp.air(d, 310, 3140, .57), rush, .166, np.linspace(-.52, .47, round(d * SR)))
        sparkle(out, rush + .076, [19, 21, 26, 31], .084, .104)
        if tier >= 2:
            breath(out, rush + .018, 12, finish - rush - .024, .172, -.16)
        if tier >= 3:
            sparkle(out, finish - .43, [19, 21, 26], .107, .111)
    reveal(out, finish)
    return master(out, rests, min(.136, (length - finish) * .53))


def bank():
    out = blank(4.95)
    for i, (name, (start, end)) in enumerate(REGIONS.items()):
        seed(name)
        cue = blank(end - start)
        if name.startswith("Twinkle"):
            sparkle(cue, .004, [(19, 24, 31), (21, 26, 33), (24, 31, 26)][i], .059, .141, .072)
        elif name == "Burst":
            burst(cue, 0, 0)
        elif name == "QMark":
            place(cue, strike(864, .038, (1, 2.005), -.64), 0, .424)
            sparkle(cue, .058, [24], 0, .168)
        elif name == "Reveal":
            reveal(cue, 0)
        elif name == "LotusIntro":
            lotus(cue)
        elif name == "Ribbon":
            ribbon(cue, 0, 1, .159)
        place(out, master(cue), start, 1)
    return out


def idle():
    seed("Shrine garden")
    # Render two complete cycles plus a lead-in for reflections. Taking the
    # second one preserves phase, chime tails and room ambience at the seam.
    out = blank(20)
    t = clock(20)
    for f, side, gain, offset in ((146.8, -.22, .052, 0), (220, .4, .041, 1.9),
                                  (293.7, -.44, .037, 2.4), (440.1, .21, .015, 3.8)):
        mod = TAU * t * .1 + offset
        x = np.sin(TAU * t * f + .41 * np.sin(2 * mod)) * (.74 + .26 * np.sin(mod))
        place(out, x, 0, gain, side)
    for at, n, pan, volume in ((1.34, 12, -.48, .077), (1.53, 19, -.19, .054),
                               (4.19, 14, .63, .049), (7.93, 7, .41, .062),
                               (8.3, 12, .33, .049), (9.57, 21, -.65, .041)):
        chime = strike(hz(n), .39, GLASS, .002)
        place(out, chime, at, volume, pan)
        place(out, chime, at + 10, volume, pan)
    room(out)
    return out[10 * SR:] * .89


def measure(x):
    def db(a):
        return round(float(20 * np.log10(a)), 2)
    tp = np.max(np.abs(signal.resample_poly(x, 4, 1, axis=0)))
    assert tp < .81 and np.all(np.isfinite(x))
    return {"seconds": round(len(x) / SR, 5), "peakDbTP": db(tp), "rmsDbFS": db(dsp.rms(x))}


def save(name, samples):
    path = OUT / f"{name}.wav"
    sf.write(path, samples, SR, subtype="PCM_16")
    x, rate = sf.read(path)
    assert rate == SR and x.shape == samples.shape
    data = measure(x)
    report = subprocess.run([
        imageio_ffmpeg.get_ffmpeg_exe(), "-nostdin", "-i", str(path),
        "-af", "loudnorm=print_format=json", "-f", "null", "-"
    ], capture_output=True, check=True, text=True).stderr
    data["lufs"] = float(json.loads(report[report.rfind("{"):report.rfind("}") + 1])["input_i"])
    data["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
    print(name, data)
    return data


def main():
    cues = bank()
    first = cues[round(3.5 * SR):round(3.8 * SR)]
    garden = idle()
    # The loop seam should be smaller than a typical adjacent-sample change.
    assert np.all(abs(garden[-1] - garden[0]) < np.std(np.diff(garden, axis=0), axis=0))
    files = {"Cues": save("Cues", cues), "Idle": save("Idle", garden)}
    for i, (name, times) in enumerate(ROLLS.items()):
        x = score(name, i)
        assert np.max(abs(first - x[:len(first)])) < 1e-9
        length, lands, pull, hit, rush, finish = times
        assert len(x) == round(length * SR) and not np.any(x[-1])
        assert np.max(abs(x[round((hit - .03) * SR):round(hit * SR)])) == 0
        transients = [*lands, hit, finish]
        if name == "Secret":
            assert np.max(abs(x[7 * SR:round(7.6 * SR)])) == 0
            transients.extend([5, 5.6, 6.2, 7.6, 9.3, 10.1])
        for at in transients:
            assert np.max(abs(x[round(at * SR):round((at + .041) * SR)])) > .25
        files[name] = save(name, x)
        files[name].update(landings=lands, pull=pull, burst=hit, rush=rush, reveal=finish)
    manifest = {
        "sampleRate": SR, "channels": 2,
        "source": {"name": "Two dice on wooden table", "author": "Joseph Sardin",
                   "url": "https://bigsoundbank.com/2-des-sur-table-en-bois-s0581.html",
                   "license": "CC0", "sha256": hashlib.sha256(DICE.read_bytes()).hexdigest()},
        "files": files,
        "regions": {k: dict(start=a, finish=b, **measure(cues[round(a * SR):round(b * SR)]))
                    for k, (a, b) in REGIONS.items()},
        "secret": {"knocks": [5, 5.6, 6.2], "slide": [6.2, 6.8], "silence": [7, 7.6],
                   "heartbeat": 7.6, "rise": [8, 9.3], "shatter": 9.3, "bell": [10.1, 11.5]},
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
