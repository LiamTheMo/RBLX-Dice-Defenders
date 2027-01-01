"""Edit the Spiral Town bosses' isolated Foley reel into a mono combat bank.

Run python -B tools/audio/render_spiral_bosses.py with numpy, scipy,
soundfile and imageio-ffmpeg. Input takes live in world3/source. The other
layers are local combat, cutscene, and shrine recordings.
"""
from functools import cache
import hashlib
import json

import numpy as np
from scipy.signal import resample_poly
import soundfile as sf

from render_combat_banks import RATE, SFX, band, layer, normalized, rms, tape, taper, texture
from render_shrine import dice


OUT = SFX / "banks/world3"
SOURCE = OUT / "source/StudioFoley.wav"
BANK = "SpiralBosses"
TAKES = {
    "backfire": (0, .78), "skid": (.75, 1.98), "shards": (2, 2.41),
    "grit": (2.42, 3.99), "boom": (4, 4.93), "whip": (4.945, 5.35),
    "embers": (5.35, 5.95), "ring": (5.983, 6.86), "echo": (6.989, 7.73),
    "toe": (7.79, 8.175), "step": (8.185, 8.8), "body": (8.888, 9.43),
    "gleam": (9.5, 10.94), "hollow": (12, 12.63), "catch": (12.99, 13.134),
    "gold": (13.134, 13.99), "brass": (14, 15.98), "slam": (16, 16.49),
    "thread": (16.53, 17.47), "zip": (17.47, 17.96), "drops": (17.96, 18.97),
    "box": (20, 21.98), "rift": (22, 23.8), "howl": (23.98, 26.04),
    "rag": (26.08, 26.687), "string": (26.7, 28.87), "scream": (28.9, 30),
    "rush": (30.047, 31.99), "sub": (32.131, 33.994), "fall": (34, 34.385),
    "latch": (34.39, 34.948),
}


@cache
def foley():
    x, sr = sf.read(SOURCE, always_2d=True)
    return resample_poly(x.mean(axis=1), RATE, sr)


@cache
def take(name):
    if name in TAKES:
        a, b = TAKES[name]
        x = foley()[round(a * RATE):round(b * RATE)]
    elif name.startswith("die"):
        x = dice()[int(name[3:])]
    elif "_" in name:
        x = texture(name)
    else:
        x, sr = sf.read(SFX / (name + ".wav"))
        assert sr == RATE
    # Remove room tone before the transient, retaining its leading edge.
    return normalized(x[np.argmax(abs(x) > .013 * np.max(abs(x))):])


class Cut:
    def __init__(self, name, seconds, **marks):
        self.name, self.marks = name, marks
        self.x = np.zeros(round(seconds * RATE))
        self.sources = []

    def add(self, name, at=0, gain=1, speed=1, length=None, *, ramp=.0007, tail=.036, eq=None):
        x = take(name)
        if speed != 1:
            x = tape(x, speed)
        if eq:
            x = normalized(band(x, *eq))
        size = min(len(self.x) - round(at * RATE), len(x), round((length or 10) * RATE))
        assert size > 0, (self.name, name)
        layer(self.x, taper(x[:size], ramp, min(size / RATE * .37, tail)), at, gain)
        self.sources.append(name)

    def hits(self, name, times, gain, speeds, length=.13):
        for i, at in enumerate(times):
            self.add(name, at, gain, speeds[i % len(speeds)], length)

    def master(self):
        # Peak-match after light saturation, preserving the depth of the Seer rests.
        x = band(self.x, 35, 15400)
        x = taper(np.tanh(x * min(2.2, .137 / rms(x))), .00042, .027)
        if self.name == "CastEchoStep":
            stop = round(.35 * RATE)
            x[stop-181:stop] *= np.linspace(1, 0, 181)
            x[stop:] = 0
        peak = np.max(abs(resample_poly(x, 4, 1)))
        return x * .735 / peak


def casts():
    c = Cut("CastHighwayDash", 1.32, skid=.35)
    c.add("backfire")
    c.add("Flame", .018, .53, .85)
    c.hits("die1", np.linspace(.082, .87, 18), .21, [1.1, .69], .04)
    c.add("skid", .35, .52, 1.23, tail=.28)
    c.add("grit", .36, .43, 1.54, tail=.24)
    yield c
    c = Cut("CastHairSnare", 1.32, cinches=[.33, .57, .81])
    c.add("M04_23", 0, .76, 1.31)
    c.add("whip", .064, .84, .72)
    for i, at in enumerate(c.marks["cinches"]):
        c.add("thread", at, .58, 1.8 + .24 * i, .235)
        c.add("catch", at + .158, .62, .76 + i * .15)
        c.add("rag", at + .128, .39, 1.76, .17)
    yield c
    c = Cut("CastEmberToll", 1.32, toll=.258)
    c.add("M05_14", 0, .38, 1.6, .26)
    c.add("catch", .158, .82, .64)
    c.add("gold", .258, .9, .374, eq=(175, 5030), tail=.31)
    c.add("M03_16", .258, .62, .63, tail=.32)
    c.add("embers", .49, .56, .791)
    yield c
    c = Cut("CastTunnelHowl", 1.32, rings=[0, .29, .59])
    c.add("howl", 0, .47, 1.52, tail=.34)
    for i, at in enumerate(c.marks["rings"]):
        c.add("ring", at, .83 - .09 * i, 1.21 - .127 * i, .57)
        c.add("echo", at + .121, .24, .98, .594, eq=(340, 3480))
    yield c

    c = Cut("CastCrimsonPirouette", 1.32, swap=[.63, .822])
    c.add("Blade", 0, .84, 1.19)
    c.add("whip", .03, .65, 1.21)
    c.add("rag", .151, .29, .83)
    c.add("M04_23", .135, .46, .87)
    c.hits("hollow", c.marks["swap"], .89, [1.23, 1.57], .264)
    c.hits("die2", c.marks["swap"], .45, [1, 1.25])
    yield c
    c = Cut("CastTrapezeVault", 1.32, landing=.46)
    c.add("latch", 0, .64, 1.67, .199)
    c.hits("Wind", [.012, .15, .286], .63, [1.32, 1.56, 1.82], .201)
    c.add("toe", .46, .84, .85)
    c.add("gold", .46, .506, 1.3)
    c.add("body", .46, .427, 1.33)
    yield c
    c = Cut("CastHatTrick", 1.32, vanish=.523)
    c.add("M04_04", 0, .71, 1.51, .55)
    c.hits("rag", [.005, .219, .366], .376, [1.29, 1.54, 1.91], .19)
    c.add("M04_17", .523, .77, 1.24)
    c.add("M04_05", .526, .486, 1.87, tail=.233)
    c.add("gleam", .55, .38, 1.82)
    yield c
    c = Cut("CastGrandFinale", 1.32, ribbons=[.416, .573, .713, .84])
    c.add("latch", 0, .84, .92, .23)
    c.add("M04_23", .051, .45, .78)
    c.add("brass", .085, .51, 1.12, tail=.311)
    c.add("M04_16", .1, .46, 1.52, tail=.22)
    c.hits("catch", c.marks["ribbons"], .91, [1.08, 1.15, .92, .76])
    c.hits("thread", c.marks["ribbons"], .4, [2.2, 1.99], .142)
    yield c

    c = Cut("CastVoidPalm", 1.32, strike=0)
    c.add("slam", 0, .942, .87)
    c.add("boom", 0, .764, .84, .514, tail=.315)
    c.add("Wind", .012, .561, 1.08, .39)
    c.add("sub", .192, .29, 2.17, tail=.42)
    yield c
    c = Cut("CastEchoStep", 1.32, stop=.35)
    for i, at in enumerate([0, .078, .152, .238]):
        c.add("zip", at, .68 * .67 ** i, 2.25 + .23 * i, .187, eq=(1020, 9120))
        c.add("Electric", at, .55 * .58 ** i, 1.38, .143)
    yield c
    c = Cut("CastFateSpiral", 1.32, eye=.487)
    c.add("thread", 0, .42, 1.82)
    c.hits("M03_09", [0, .097, .238], .64, [1.52, 1.21, 1.74], .27)
    c.add("zip", .487, .48, .813)
    c.add("drops", .62, .72, 1.396)
    c.add("Crystal", .491, .5, .773)
    yield c
    c = Cut("CastSingularity", 1.32, collapse=.148)
    c.add("rift", .148, .796, 1.13, tail=.204)
    c.add("sub", .148, .612, 1.53)
    for i, at in enumerate((.353, .537, .689, .821, .917, 1.01, 1.084)):
        c.add("die" + str(i), at, .69 - i * .06, .86 + .08 * i)
        c.add("Wind", at, .27, 1.32 + i * .22, .233)
    yield c


def lifecycle():
    c = Cut("BossSpawnHighwayHag", 2.36, fall=.3, rasp=[1.2, 1.65])
    c.add("Wind", 0, .62, -1.77, .314)
    c.add("fall", .3, 1, .711)
    c.hits("body", [.3, .342, .426, .478], .568, [.79, 1.12], .213)
    c.add("M05_15", .44, .631, .906)
    c.add("howl", 1.2, .52, 1.23, .45)
    c.add("skid", 1.2, .537, .83, .45, tail=.126)
    c.add("embers", 1.604, .28, .747)
    yield c
    c = Cut("BossDeathHighwayHag", 1.83, fall=1.1)
    c.add("howl", 0, .442, 1.513, 1.1, tail=.46)
    c.add("scream", 0, .446, .674, .91, tail=.419)
    c.add("Flame", .17, .396, .759)
    c.add("fall", 1.1, 1, .67)
    c.add("grit", 1.12, .512, 1.91, tail=.217)
    c.add("Wind", 1.244, .536, .86, tail=.249)
    yield c
    c = Cut("BossSpawnCrimsonAcrobat", 2.36, toe=.36, curtsey=1.2)
    c.add("M04_04", 0, .509, 1.438)
    c.add("rag", 0, .321, 1.54)
    c.add("toe", .36, .73, 1.032)
    c.add("die4", .364, .509)
    c.add("gleam", .525, .311, 1.925)
    c.add("box", 1.2, .652, 1.669, tail=.184)
    c.add("gold", 1.2, .341, 1.031)
    yield c
    c = Cut("BossDeathCrimsonAcrobat", 1.83, collapse=1.1, lastNote=1.484)
    c.add("box", 0, .56, .732, .697, tail=.217)
    c.add("M04_21", .481, .386, .564, .8, tail=.231)
    c.add("rag", 1.1, .606, .968)
    c.add("body", 1.1, .652, .931, eq=(98, 970))
    c.add("gold", 1.484, .457, .843, tail=.166)
    yield c
    c = Cut("BossSpawnVoidSeer", 2.36, step=.46, pulse=1.2)
    c.add("rift", 0, .59, 1.358, .631)
    c.add("thread", 0, .462, 1.684)
    c.add("slam", .46, .766, .916)
    c.add("hollow", .46, .54, .61)
    c.add("M03_14", .583, .376, 1.28, .617)
    c.add("boom", 1.2, .716, .76)
    c.add("M03_12", 1.2, .404, .745, tail=.382)
    yield c
    c = Cut("BossDeathVoidSeer", 1.83, kneel=.7, fall=1.1, close=1.413)
    c.add("sub", 0, .543, 1.693, .933)
    c.hits("Electric", [.111, .37, .481, .594], .234, [.62, .82], .071)
    c.add("hollow", .7, .751, .483)
    c.add("body", 1.1, .927, .891)
    c.add("thread", 1.197, .25, -1.72, .251)
    c.add("zip", 1.413, .494, -1.294)
    yield c


def warnings():
    c = Cut("RiseHighwayHag", 1.4)
    c.add("embers", 0, .335, .628)
    c.add("grit", 0, .55, 1.196, ramp=.692)
    c.add("Flame", .263, .621, -.71, ramp=.229)
    c.add("skid", .721, .313, 1.835, ramp=.37)
    yield c
    c = Cut("LongRiseHighwayHag", 3.5)
    c.add("howl", 0, .616, -.59, ramp=.63)
    c.add("M03_14", .22, .426, .443, ramp=.814)
    c.add("rush", .679, .338, .68, ramp=1.963)
    spin = 3.43 * (1 - (1 - np.linspace(0, 1, 36)) ** 1.78)
    for i, at in enumerate(spin):
        c.add("gold", at, .135 + i * .005, 1.16 + i * .004, .071)
        c.add("die2", at, .184, 1.12 + .014 * i, .027)
    yield c
    for long in (False, True):
        duration = 3.5 if long else 1.4
        c = Cut(("Long" if long else "") + "RiseCrimsonAcrobat", duration)
        if long:
            c.add("M04_02", 0, .624, 1.126, 2.19, tail=.497)
            c.add("box", 1.658, .527, 1.033, ramp=.311)
        for i, u in enumerate(np.linspace(0, .98, 57 if long else 24)):
            at = duration * (1 - (1 - u) ** 1.37)
            c.add("hollow", at, .242 + .43 * u, .516 if i % 2 else .589, .079)
            c.add("Strike", at, .092 + .197 * u, .873 if i % 2 else .916, .071)
            c.add("grit", at, .084 + .211 * u, 2.61 if i % 2 else 2.8, .062, eq=(920, 8830))
        for i, u in enumerate((0, .337, .609, .815)):
            c.add("M04_04", duration * u, .39 + i * .09, (.69 if long else 1.17) + i * .238,
                  duration * .345)
        yield c
    c = Cut("RiseVoidSeer", 1.4)
    c.add("sub", 0, .623, -1.326, ramp=.516)
    c.add("M03_14", .121, .466, .76, ramp=.29)
    c.add("thread", .618, .492, -1.21)
    c.add("Wind", .664, .516, -.951)
    yield c
    c = Cut("LongRiseVoidSeer", 3.5, thinning=2.85)
    c.add("sub", 0, .751, .571, ramp=.563, tail=.702)
    c.add("M03_08", 0, .319, .54, 3.197, ramp=.59, tail=.968)
    c.add("M03_15", .873, .384, -.764, 2.22, ramp=.851, tail=.291)
    c.add("M03_14", 1.419, .542, .686, 1.72, tail=.414)
    c.add("drops", 2.721, .183, -1.361, tail=.511)
    yield c


def details():
    c = Cut("BossContactHighwayHag", .42)
    c.add("fall", 0, .865, 1.078)
    c.add("shards", .003, .597, .894)
    c.add("embers", .077, .38, 1.693)
    yield c
    c = Cut("BossBlockHighwayHag", .38)
    c.add("hollow", 0, .844, .771)
    c.add("catch", .012, .652, .773)
    c.add("gold", .054, .297, .571)
    yield c
    c = Cut("BossBreakHighwayHag", .84)
    c.add("whip", 0, .71, 1.258)
    c.add("shards", .07, .83, 1.089)
    c.add("M05_15", .113, .691, 1.562, tail=.119)
    yield c
    c = Cut("HighwayHagPhase2", 1.2, smack=.5)
    c.add("Wind", 0, .394, -1.375, .5)
    c.add("slam", .5, .887, 1.069)
    c.add("shards", .5, .553, .891)
    c.add("Flame", .557, .726, 1.316)
    yield c
    c = Cut("HighwayHagPhase3", 1.5, shriek=.76)
    c.add("rush", 0, .472, -2.58, ramp=.38)
    c.add("scream", .76, .751, 1.32, tail=.189)
    c.add("howl", .76, .448, 1.73, tail=.237)
    yield c
    c = Cut("HairKnotTighten", .6)
    c.add("rag", 0, .525, 1.748)
    c.add("thread", .014, .615, 2.441)
    c.add("catch", .138, .841, .89)
    c.add("gleam", .181, .389, -2.76, tail=.113)
    yield c
    c = Cut("EmberTollCollect", .7, coins=[0, .174])
    c.hits("M05_16", c.marks["coins"], .641, [1.311, 1.585], .321)
    c.hits("hollow", [.076, .25], .781, [.729, .85])
    c.add("embers", .237, .559, 1.32)
    yield c
    c = Cut("BossContactCrimsonAcrobat", .42)
    c.add("Strike", 0, .852, .768)
    c.add("whip", .013, .511, 1.442)
    c.add("rag", .037, .388, 1.762)
    yield c
    c = Cut("BossBlockCrimsonAcrobat", .38)
    c.add("body", 0, .682, 1.421, eq=(113, 710))
    c.add("rag", 0, .379, 1.843)
    c.add("gold", .031, .296, 1.581, tail=.141)
    yield c
    c = Cut("BossBreakCrimsonAcrobat", .84)
    c.add("M04_23", 0, .568, 1.946)
    c.add("grit", 0, .636, 2.387, .296, eq=(570, 7850))
    c.add("Crystal", .109, .792, 1.279)
    c.add("M04_16", .17, .396, 1.744, tail=.14)
    yield c
    c = Cut("CrimsonAcrobatPhase2", 1.2, pose=.5)
    c.add("M04_04", 0, .674, 1.873, .5)
    c.add("catch", .5, .78, 1.174)
    c.add("die3", .51, .618)
    c.add("toe", .524, .784, 1.41)
    c.add("M04_18", .521, .46, .96)
    yield c
    c = Cut("CrimsonAcrobatPhase3", 1.5, scream=.76)
    c.add("rag", 0, .351, 1.212)
    c.add("M04_05", 0, .387, 1.246, .611, tail=.271)
    c.add("string", .76, .647, 1.252, tail=.184)
    c.add("scream", .76, .396, 1.479, tail=.154)
    yield c
    c = Cut("PhantomHatVanish", .7)
    c.add("latch", 0, .82, 1.524)
    c.add("M04_19", .076, .476, 1.76, tail=.138)
    c.add("gleam", .115, .395, -2.328)
    yield c
    c = Cut("BossContactVoidSeer", .42)
    c.add("boom", 0, .821, 1.29, tail=.177)
    c.add("Electric", 0, .538, 1.323)
    yield c
    c = Cut("BossBlockVoidSeer", .38)
    c.add("hollow", 0, .636, .617, eq=(120, 2200))
    c.add("Crystal", .004, .508, .746, eq=(123, 2490), tail=.183)
    yield c
    c = Cut("BossBreakVoidSeer", .84)
    c.add("M03_15", 0, .791, 1.653)
    c.add("shards", 0, .652, 1.461)
    c.hits("thread", [.143, .252, .326], .375, [2.132, 2.386, 2.632])
    c.add("Wind", .41, .583, 1.628)
    yield c
    c = Cut("VoidSeerPhase2", 1.2, fists=.5)
    c.add("M03_14", 0, .461, 1.76, .496)
    c.add("rift", .5, .827, 1.37, tail=.208)
    c.hits("Electric", [.5, .537], .531, [.837, 1.261], .334)
    yield c
    c = Cut("VoidSeerPhase3", 1.5, lift=.76)
    c.add("sub", 0, .51, -2.34)
    c.add("M03_06", 0, .354, 1.56, .8)
    c.add("M03_16", .76, .526, .829, tail=.223)
    c.add("gleam", .76, .49, 1.908)
    c.add("M03_20", .76, .39, 1.175, tail=.24)
    yield c
    c = Cut("FateStrike", .7, bolts=[.095, .195, .291])
    c.add("thread", 0, .59, 2.532, .145)
    c.add("catch", .032, .754, .921)
    c.hits("Electric", c.marks["bolts"], .64, [1.45, 1.265, 1.089], .232)
    c.hits("slam", c.marks["bolts"], .487, [1.674, 1.49, 1.42], .272)
    yield c


def main():
    gap = np.zeros(round(.22 * RATE))
    clips, index, pos = [gap], {}, len(gap)
    for batch in (casts, lifecycle, warnings, details):
        for cue in batch():
            x = cue.master()
            assert cue.name not in index and np.isfinite(x).all()
            for label, stamp in cue.marks.items():
                for at in stamp if isinstance(stamp, list) else [stamp]:
                    j = round(at * RATE)
                    if label == "stop":
                        assert not x[j:].any()
                    elif label == "rasp" and at == stamp[-1]:
                        assert np.max(abs(x[j-2646:j])) > .035
                    else:
                        assert np.max(abs(x[j:j + 2646])) > .035, (cue.name, at)
            index[cue.name] = dict(start=pos / RATE, finish=(pos + len(x)) / RATE,
                                   seconds=len(x) / RATE, markers=cue.marks,
                                   sources=list(dict.fromkeys(cue.sources)))
            clips.extend([x, gap])
            pos += len(x) + len(gap)
    assert len(index) == 43
    path = OUT / f"{BANK}.wav"
    sf.write(path, np.concatenate(clips), RATE, subtype="PCM_16")
    data, rate = sf.read(path)
    assert rate == RATE and data.ndim == 1
    for name, info in index.items():
        a, b = (round(info[k] * RATE) for k in ("start", "finish"))
        assert not data[a-len(gap):a].any() and not data[b:b+len(gap)].any()
        x = data[a:b]
        info["peakDbTP"] = round(float(20 * np.log10(np.max(abs(resample_poly(x, 4, 1))))), 2)
        info["rmsDbFS"] = round(float(20 * np.log10(rms(x))), 2)
        assert info["peakDbTP"] <= -2.2 and info["rmsDbFS"] > -32, name
    manifest = dict(bank=BANK, sampleRate=rate, channels=1, seconds=len(data)/rate,
                    sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
                    sourceSha256=hashlib.sha256(SOURCE.read_bytes()).hexdigest(), regions=index)
    (OUT / f"{BANK}.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(path.name, len(index), manifest["seconds"], manifest["sha256"])


if __name__ == "__main__":
    main()
