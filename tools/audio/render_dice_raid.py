"""Offline edits of the original Sound recordings. Requires numpy, scipy, soundfile."""
from functools import cache
import hashlib
import json
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt


ROOT = Path(__file__).resolve().parents[2] / "Assets/SFX/combat/banks/dice_raid"
SR = 44100


def frames(seconds):
    return round(SR * seconds)


def peak(x):
    return float(np.max(abs(resample_poly(x, 4, 1, axis=0))))


def db(x):
    return round(float(20 * np.log10(max(1e-12, x))), 2)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def source(name):
    folder = ROOT if name not in {"Tide", "Briar", "Seam", "Emperor", "Accents"} else ROOT.parent / "world4"
    x, rate = sf.read(folder / "source" / (name + ".wav"), always_2d=True)
    assert rate == 48000
    return resample_poly(x, 147, 160, axis=0)


def theme():
    # The recorded opening groove repeats at 96.00. Crossfade its matching
    # downbeats over one measure, leaving the seam itself sample-contiguous.
    x = source("RaidSource")
    n, fade = frames(96), frames(1.6)
    head, tail = x[:fade], x[n:n+fade]
    correlation = np.corrcoef(head.mean(axis=1), tail.mean(axis=1))[0, 1]
    assert correlation > .7 and x.shape[1] == 2
    y = x[:n].copy()
    blend = np.linspace(0, 1, fade)[:, None]
    blend = blend * blend * (3 - 2 * blend)
    y[:fade] = head * blend + tail * (1 - blend)
    y *= .663 / peak(y)
    # Rotate at a quiet stereo crossing just before the opening drum attack.
    window = y[-frames(.055):]
    level = np.max(abs(window), axis=1)
    cut = np.argmin(level[:-1] + level[1:] + np.max(abs(np.diff(window, axis=0)), axis=1)) + 1
    y = np.roll(y, len(window) - cut, axis=0)
    path = ROOT / "RaidTheme.wav"
    sf.write(path, y, SR, subtype="PCM_16")
    pcm, rate = sf.read(path)
    assert rate == SR and pcm.shape == (n, 2)
    assert np.max(abs(pcm[-1]-pcm[0])) < np.percentile(abs(np.diff(pcm, axis=0)), 99.9)
    result = dict(sha256=digest(path), sampleRate=SR, channels=2, seconds=n/SR,
                  peakDbTP=db(peak(pcm)), rmsDbFS=db(np.sqrt(np.mean(pcm**2))),
                  crossfade=fade/SR, headTailCorrelation=round(float(correlation), 4),
                  seamDelta=round(float(np.max(abs(pcm[-1]-pcm[0]))), 6))
    assert result["peakDbTP"] <= -3
    (ROOT / "RaidTheme.json").write_text(json.dumps(result, indent=2) + "\n")
    print(result)


# In/out points on the original effects takes. The additional foley below
# comes from the existing Sound recordings for the school.
TAKES = {
    "Spirit": dict(breath=(.2, 1.975), silver=(1.994, 2.996), ping=(2.577, 2.996),
                   claw=(3.983, 5.847), pull=(7.003, 7.993), beam=(7.995, 9.954),
                   spiral=(10.01, 12.35), roar=(12.352, 13.164), gulp=(13.18, 13.57),
                   blossom=(16.125, 17.99), rake=(18, 19.636)),
    "Arsenal": dict(steel=(.058, 1.85), whistle=(2.101, 3.942), spear=(3.987, 5.527),
                    chain=(5.986, 7.676), stake=(7.98, 9.44), bars=(9.985, 11.638),
                    blade=(11.988, 12.758), gavel=(13.99, 14.77), oak=(15.989, 16.826),
                    lock=(17.979, 18.819)),
    "Matter": dict(rocks=(.09, 1.798), hum=(1.895, 3.95), implode=(3.991, 5.89),
                   clap=(5.989, 6.345), frame=(7.985, 9.95), tick=(10.005, 10.67),
                   shatter=(11.987, 13.956), flip=(14.472, 14.689),
                   leaves=(16, 18.64), whip=(18.7, 19.315)),
    "Flourish": dict(riffle=(.08, 2.953), card=(3.017, 3.272), toy=(4.01, 5.369),
                     stamp=(5.99, 6.434), camera=(6.99, 7.502), shutter=(8.022, 8.637),
                     click=(9, 9.45), press=(10, 10.4), latch=(10.47, 10.985),
                     ice=(10.99, 12.03), glint=(12.08, 13.5), paper=(13.53, 15.96)),
    "Tide": dict(surf=(0, 1.91), splash=(2.066, 2.997), vortex=(8.285, 9.998),
                 bubbles=(10.507, 11.979), shore=(14, 15.66)),
    "Briar": dict(roots=(2, 2.45), seeds=(6, 6.51), sprout=(6.726, 7.573),
                  trunk=(12, 12.5), flower=(19.66, 21.608)),
    "Seam": dict(leather=(5.978, 6.3), grab=(6.497, 7.3), glass=(9.975, 11.535)),
    "Emperor": dict(edge=(.078, .352), ring=(4.254, 5.597), fire=(8.585, 10.377)),
    "Accents": dict(creak=(2.045, 2.914)),
}


@cache
def reel(name):
    return source(name).mean(axis=1)


def excerpt(take, speed, lo, hi):
    name = next(name for name, cuts in TAKES.items() if take in cuts)
    start, end = TAKES[name][take]
    x = reel(name)[frames(start):frames(end)]
    if speed < 0:
        x = x[::-1]
    x = resample_poly(x, 100, round(abs(speed) * 100))
    x = sosfilt(butter(2, (lo, hi), btype="bandpass", fs=SR, output="sos"), x)
    first = np.flatnonzero(abs(x) > .032 * np.max(abs(x)))[0]
    return x[first:]


class Cue:
    def __init__(self, name, duration, main, **markers):
        self.name = name
        self.audio = np.zeros(frames(duration))
        self.hit = frames(main)
        self.markers = markers
        self.takes = []

    def put(self, take, at=0, gain=1, speed=1, length=None, *, strike=False,
            attack=.0006, tail=.045, lo=60, hi=17400):
        x = excerpt(take, speed, lo, hi)
        if length is not None:
            x = x[:frames(length)]
        start = frames(at)
        if strike:
            # Align the transient on each impact track before summing.
            window = {"splash": .42, "gulp": .24, "grab": .27, "blossom": .28}.get(take, .085)
            j = np.argmax(abs(x[:frames(window)]))
            start -= j
            if x[j] < 0:
                x = -x
        x = x[max(0, -start):]
        start = max(0, start)
        x = x[:len(self.audio) - start].copy()
        a, b = min(frames(attack), len(x) - 1), min(frames(tail), len(x) // 2)
        x[:a] *= np.linspace(.01, 1, a)
        x[-b:] *= np.linspace(1, 0, b)
        self.audio[start:start+len(x)] += x * (gain / np.max(abs(x)))
        self.takes.append(take)
        return self

    def main(self, take, *args, **kwargs):
        return self.put(take, self.hit/SR, *args, strike=True, **kwargs)

    def mix(self):
        # Smoothly duck diffuse tails and isolate the transient. Keep the
        # one-shot duration and every secondary marker fixed.
        x = self.audio
        distance = abs(np.arange(len(x)) - self.hit)
        x *= .77 + .23 * np.exp(-(distance / frames(.046)) ** 2)
        drive = {"SigM05": 3, "SigL09": 2.25, "SigM07": 1.8, "L11Still": 1.87}.get(self.name, 1.28)
        x = np.tanh(x * (drive / np.max(abs(x))))
        j = np.argmax(abs(x))
        assert abs(j - self.hit) < frames(.055), (self.name, j / SR)
        if j != self.hit:
            width = min(frames(.076), self.hit - 1)
            bounds = [self.hit - width, self.hit + width]
            pos = np.arange(*bounds)
            mapped = np.interp(pos, [bounds[0], self.hit, bounds[1]], [bounds[0], j, bounds[1]])
            x[pos] = np.interp(mapped, np.arange(len(x)), x)
        # A brief gain contour keeps a neighbouring glass edge from
        # overtaking the attack after reconstruction between PCM frames.
        x *= 1 + .12 * np.exp(-(distance / frames(.001)) ** 2)
        return x * (.675 / peak(x))


def cues():
    q = Cue("SigS05Queen", 2.2, 1.22, breathCrest=.68, secondClaw=1.32)
    q.put("breath", 0, .57, 1.23, .86, attack=.63, tail=.18)
    q.put("silver", .66, .39, 1.14).put("pull", .83, .30, 1.8, .38)
    q.main("claw", .95, 1.35).main("edge", .65, .86)
    q.put("rake", 1.32, .71, 1.16, strike=True).put("blade", 1.32, .50, .76, strike=True)
    yield q
    q = Cue("SigS05", 1.8, .92, release=.65)
    q.put("pull", 0, .47, 1.39, .65).put("glint", .04, .22, -1.56, .61)
    q.put("beam", .65, .69, 1.04, attack=.13, tail=.23)
    q.main("blossom", .92, 1.18).main("ping", .52, .98).put("glass", .94, .32, 1.21, tail=.23)
    yield q
    q = Cue("SigM07", 2.1, .96, whistle=.60)
    q.put("steel", 0, .47, 1.52, .75).put("whistle", .60, .40, 1.72, .37)
    q.main("spear", 1, .91).main("trunk", .57, .89, .27)
    q.put("chain", 1.03, .45, 1.44).put("rocks", 1.08, .22, 1.65, tail=.15)
    yield q
    q = Cue("SigM08", 2.5, 1.40, drill=.80)
    q.put("spiral", 0, .49, 1.49, 1.22).put("breath", .03, .27, -1.32, .83)
    q.put("vortex", .22, .29, 1.41).put("roar", .8, .62, .98)
    q.main("splash", 1.02, .92).main("implode", .54, 1.37, .52)
    q.put("surf", 1.41, .42, 1.6, tail=.20)
    yield q
    q = Cue("SigL09", 2.2, 1.29, gavel=.55)
    q.put("creak", 0, .42, 1.43, .55).put("gavel", .55, .82, .91, strike=True)
    q.put("creak", .68, .39, -.97, .59).put("chain", .69, .23, .87, .57)
    q.put("edge", 1.11, .41, .94).main("blade", .71, .69).main("oak", 1, .76)
    q.put("ring", 1.31, .24, .71, tail=.24)
    yield q
    q = Cue("SigL10", 2.6, 1.94, star=.65)
    q.put("rocks", 0, .45, -1.18, 1.14).put("hum", .65, .54, .94, 1.34, lo=48)
    q.put("pull", 1.53, .30, 1.55, .40).main("implode", 1.04, .86, lo=44, tail=.21)
    q.main("trunk", .58, .70, .26).put("roots", 1.99, .44, 1.12)
    yield q
    q = Cue("SigL11", 2.4, 1.80, clapper=.44, frame=.86, projector=1.42)
    q.put("camera", 0, .23, .84, .39).put("clap", .44, .62, 1.12, strike=True)
    q.put("frame", .86, .77, 1.03, .32, strike=True).put("ice", .86, .30, 1.26, .35)
    q.put("tick", 1.42, .102, .66, .24, strike=True)
    q.main("shatter", 1.01, 1.35, tail=.13).main("latch", .35, .87)
    yield q
    q = Cue("SigM05", 2.2, 1, storm=.45)
    q.put("riffle", 0, .52, 1.75, .56).put("riffle", .45, .51, -1.56, .68)
    q.put("paper", .45, .39, 1.42, .59).main("flip", .94, .85).main("card", .54, 1.13)
    q.put("toy", 1, .63, 1.06, tail=.14)
    yield q
    q = Cue("SigM06", 2.7, 1.3, vines=.6)
    q.put("leaves", 0, .46, 1.21, 1.43).put("rocks", 0, .23, .82, .76)
    q.put("whip", .6, .62, .89).put("sprout", .86, .29, 1.64)
    q.main("flower", .75, 1.09, tail=.38).main("roots", .84, 1.2).main("sprout", .37, 1.12)
    q.put("blossom", 1.31, .49, 1.26, tail=.24).put("seeds", 1.64, .21, .91)
    yield q

    yield Cue("S05Claw", .6, .24).put("rake", 0, .56, 1.81).main("edge", .86, 1.16)
    yield (Cue("S05Borrow", .8, .32).put("ping", 0, .62, -1.22, .32)
           .main("glint", .84, 1.57).main("ice", .44, 1.30))
    q = Cue("S05VowField", 1.4, .42)
    q.put("whistle", 0, .38, 1.75, .45).put("steel", .01, .36, 1.21, .61)
    for at, speed in [(.374, 1.47), (.415, 1.05), (.455, 1.19), (.512, 1.48)]:
        q.put("stake", at, .43, speed, strike=True)
    yield q.main("bars", 1.12, 1.34).put("ring", .52, .33, 1.21)
    q = Cue("M07Nullify", 1.3, .49, stakes=[.11, .235, .37, .49])
    q.put("chain", 0, .30, 1.51)
    for at, speed in zip(q.markers["stakes"], [1.15, .94, 1.03, .83]):
        q.put("stake", at, .63 if at < .49 else 1.05, speed, .43, strike=True)
    yield q.put("chain", .62, .45, -1.64, .46).put("latch", 1.05, .44, .92)
    yield Cue("M07Behead", .5, .09).put("edge", 0, .42, 1.42).main("blade", 1, 1.31)
    yield Cue("M08Absorb", .6, .42).put("pull", 0, .46, 1.92, .42).main("gulp", 1, 1.46, hi=7600)
    yield (Cue("M08Tide", 1.5, .75).put("surf", 0, .58, .94, .81, hi=5600)
           .main("splash", .91, .72, hi=4300).put("shore", .78, .50, -1.71))
    yield (Cue("M08Possess", 1.4, .54).put("claw", 0, .40, 1.41, .60, hi=3300)
           .main("grab", 1, .79, hi=2500).main("press", .56, .72, hi=2200)
           .put("fire", .57, .51, 1.24, tail=.15))
    yield (Cue("L09Verdict", .7, .28).put("paper", 0, .41, 1.74, .38)
           .main("stamp", 1, .88).main("oak", .68, 1.23))
    yield (Cue("L09Cage", 1.4, .58, lock=.98).put("chain", 0, .42, 1.73, .56)
           .main("bars", 1, .74).main("stake", .52, .82).put("lock", .98, .77, 1.35, strike=True))
    yield (Cue("L10Starfall", 1, .38).put("whistle", 0, .39, 1.92, .40)
           .put("fire", 0, .28, -1.67, .38).main("spear", .95, .75).main("implode", .48, 1.29, .34)
           .put("shatter", .41, .43, 1.49, tail=.17))
    yield (Cue("L11Still", .7, .22).put("camera", 0, .47, 1.95, .23)
           .main("shutter", 1.08, 1.23).put("ice", .24, .60, 1.42).put("click", .39, .34, 1.16))


def bank():
    path = ROOT / "DiceAbilities.wav"
    guard = np.zeros(frames(.2))
    parts = [guard]
    regions = {}
    start = len(guard)
    for cue in cues():
        mix = cue.mix()
        end = start + len(mix)
        regions[cue.name] = dict(start=start/SR, finish=end/SR, seconds=len(mix)/SR,
                                 mainHit=cue.hit/SR, markers=cue.markers, takes=cue.takes)
        parts.extend([mix, guard])
        start = end + len(guard)
    sf.write(path, np.concatenate(parts), SR, subtype="PCM_16")
    pcm, rate = sf.read(path)
    assert rate == SR and pcm.ndim == 1 and len(regions) == 21 and not pcm[:len(guard)].any()
    for name, region in regions.items():
        start = frames(region["start"])
        end = frames(region["finish"])
        x = pcm[start:end]
        assert not pcm[end:end+len(guard)].any()
        assert np.max(abs(x[:44])) > .0001
        over = resample_poly(x, 4, 1)
        region.update(peakDbTP=db(np.max(abs(over))), samplePeakSec=np.argmax(abs(x))/SR,
                      truePeakSec=round(float(np.argmax(abs(over))/(SR*4)), 6),
                      rmsDbFS=db(np.sqrt(np.mean(x**2))))
        print(name, region["samplePeakSec"], region["truePeakSec"], region["peakDbTP"], region["rmsDbFS"])
        assert region["peakDbTP"] <= -3 and region["samplePeakSec"] == region["mainHit"]
        assert abs(region["truePeakSec"] - region["mainHit"]) < .0005
    meta = dict(sha256=digest(path), sampleRate=SR, channels=1, seconds=len(pcm)/SR,
                guardSeconds=.2, regions=regions)
    (ROOT / "DiceAbilities.json").write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    theme()
    bank()
