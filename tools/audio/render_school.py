"""Edit the seven original World 4 effects reels. Requires numpy, scipy and soundfile."""
from functools import cache
import hashlib
import json
from pathlib import Path

import numpy as np
from scipy.signal import butter, resample_poly, sosfilt
import soundfile as sf


OUT = Path(__file__).resolve().parents[2] / "Assets/SFX/combat/banks/world4"
SR = 44100
# Source ranges in seconds, after listening to the unedited reels.
REELS = {
    "Tide": {
        "breaker": (0, 1.91), "splash": (2.066, 2.997), "surge": (3.015, 4.685),
        "slap": (3.732, 4.6), "gulp": (5.676, 6.186), "pool": (8.285, 9.998),
        "wet": (10, 10.452), "bubbles": (10.507, 11.979), "gurgle": (12.358, 13.949),
        "surf": (14, 15.66), "grind": (17.511, 19.842), "pearl": (20.038, 20.518),
        "shell": (22.983, 23.958), "drops": (24.003, 25.99),
    },
    "Briar": {
        "rock": (0, 1.978), "root": (2, 2.453), "chop": (2.568, 2.938),
        "split": (3.107, 3.681), "thorns": (4.012, 4.398), "spike": (4.55, 4.89),
        "sap": (5, 5.929), "seed": (6, 6.503), "bud": (6.726, 7.573),
        "beam": (7.78, 9.957), "stomp": (10.016, 10.525), "step": (10.632, 11.172),
        "trunk": (12, 12.509), "flute": (16, 17.694), "leaf": (17.58, 19.442),
        "sun": (19.66, 21.608), "timber": (21.517, 23.76), "sip": (24.055, 25.18),
    },
    "Seam": {
        "clap": (.067, .419), "twist": (2.159, 2.656), "mud": (2.656, 3.612),
        "splat": (4.205, 4.618), "putty": (4.602, 5.075), "pop": (5.17, 5.522),
        "pull": (5.978, 6.3), "squash": (6.497, 7.297), "rip": (7.992, 9.675),
        "ring": (9.975, 11.535), "laugh": (14.284, 15.365), "giggle": (15.369, 16.721),
        "yelp": (17.283, 18.235), "hiss": (18.357, 20.012), "pulse": (22.388, 22.964),
        "heart": (23.19, 23.716), "scream": (24.33, 25.979),
    },
    "Emperor": {
        "blade": (.078, .352), "seal": (2.123, 3.944), "iron": (4.015, 4.205),
        "clang": (4.254, 5.597), "boom": (7.971, 10.58), "fire": (8.585, 10.377),
        "bell": (11.973, 13.973), "drum": (13.972, 15.899), "taiko": (15.975, 17.579),
        "bone": (18.235, 18.822), "bones": (18.848, 19.894), "bow": (20.157, 21.509),
        "crank": (21.733, 23.616), "beast": (24.072, 26.165), "ash": (26.274, 27.938),
    },
    "Accents": {
        "creak": (2.045, 2.914), "wings": (4.205, 5.962), "seam": (6.02, 7.827),
        "whistle": (8.082, 9.336), "crackle": (9.54, 11.743), "chuckle": (12.247, 13.783),
        "glass": (13.97, 14.925),
    },
}


def frames(seconds):
    return round(seconds * SR)


@cache
def source(name):
    x, rate = sf.read(OUT / "source" / (name + ".wav"), always_2d=True)
    assert rate == 48000
    return resample_poly(x.mean(axis=1), 147, 160)


def band(x, low, high):
    return sosfilt(butter(2, (low, high), fs=SR, btype="bandpass", output="sos"), x)


def peak(x):
    return np.max(abs(resample_poly(x, 4, 1)))


def db(x):
    return round(float(20 * np.log10(max(x, 1e-12))), 2)


def rms(x):
    return np.sqrt(np.mean(x*x))


@cache
def clip(name, speed, eq):
    reel = next(k for k, items in REELS.items() if name in items)
    a, b = REELS[reel][name]
    x = source(reel)[frames(a):frames(b)]
    if speed < 0:
        x = x[::-1]
    if abs(speed) != 1:
        x = resample_poly(x, 100, round(100 * abs(speed)))
    if eq:
        x = band(x, *eq)
    x = x / np.max(abs(x))
    return x[np.argmax(abs(x) > .06):]


class Cue:
    def __init__(self, name, length, **marks):
        self.name = name
        self.samples = np.zeros(frames(length))
        self.marks = marks
        self.sources = []

    def add(self, part, at=0, level=1, speed=1, length=None, eq=None, attack=.0006, tail=.038):
        start = frames(at)
        x = clip(part, speed, eq)[:min(len(self.samples)-start, frames(length or 5))].copy()
        assert len(x) > 3, (self.name, part)
        a, b = min(frames(attack), len(x)//2), min(frames(tail), len(x)//2)
        x[:a] *= np.linspace(0, 1, a)
        x[-b:] *= np.linspace(1, 0, b)
        self.samples[start:start+len(x)] += level * x
        self.sources.append(part)

    def scatter(self, part, times, level, rates, length=.18):
        for i, t in enumerate(times):
            self.add(part, t, level, rates[i % len(rates)], length)

    def master(self):
        warning = "Rise" in self.name
        # A separate, simultaneous contact region supplies the weight.
        x = band(self.samples, 106 if self.name.startswith("Cast") else 37, 14800)
        x = np.tanh(x * (1.54 / np.max(abs(x))))
        if warning:
            # Match short-time energy before shaping a continuous rise across the entire lead.
            blocks = x.reshape(-1, frames(.05))
            energy = np.sqrt(np.mean(blocks**2, axis=1))
            floor = np.max(energy) * .035
            x /= np.interp(np.arange(len(x)), (np.arange(len(blocks))+.5)*frames(.05), energy + floor)
            x = np.tanh(x * .62) * np.linspace(.095, 1, len(x))**1.42
        tail = frames(.0014 if warning else .028)
        x[-tail:] *= np.linspace(1, 0, tail)
        return x * (.677 / peak(x))


def casts():
    c = Cue("CastTidalSurge", 1.32)
    c.add("breaker", speed=1.31, tail=.4)
    c.add("slap", 0, .77, 1.19)
    c.add("surf", .25, .47, 1.14, tail=.39)
    yield c
    c = Cue("CastShoalStorm", 1.32, landings=[.256, .606, .956])
    c.add("pool", 0, .49, 1.78, tail=.19)
    c.add("wet", 0, .64, 1.54)
    for i, t in enumerate(c.marks["landings"]):
        c.add("surf", t-.146, .34, -2.21, .166)
        c.add("splash", t, .97, 1.34-.185*i, .355, tail=.124)
    yield c
    c = Cue("CastPearlShell", 1.32, snaps=[0, .221, .378, .533])
    c.add("shell", speed=.69)
    c.add("clap", 0, .82, .84)
    c.scatter("bone", c.marks["snaps"][1:], .76, [1.36, 1.59, 1.9])
    c.scatter("shell", c.marks["snaps"][1:], .52, [1.09, 1.22, 1.56])
    c.add("pearl", .559, .68, .77)
    c.add("ring", .576, .29, .59, tail=.22)
    yield c
    c = Cue("CastDrownedShore", 1.32)
    c.add("breaker", speed=.91, length=.827, tail=.32)
    c.add("surge", 0, .73, 1.37, tail=.38)
    c.add("bubbles", .392, 1, 1.38, tail=.125)
    c.add("gulp", .93, .45, .87)
    yield c

    c = Cue("CastRootLash", 1.32, leaps=[.184, .314, .444])
    c.add("rock", speed=1.68, tail=.33)
    c.add("trunk", 0, .725, 1.174)
    c.scatter("root", c.marks["leaps"], .85, [1.64, 1.295, .951], .247)
    c.add("creak", .547, .77, .84, tail=.216)
    c.add("spike", .936, .493, .713)
    yield c
    c = Cue("CastThornOrbs", 1.32, spikes=[.186, .505, .826])
    for i, t in enumerate(c.marks["spikes"]):
        c.add("blade", t-.186, .465, .83+i*.14)
        c.add("thorns", t, .865, 1.37-.235*i)
        c.add("chop", t+.018, .62, 1.25-.165*i)
    yield c
    c = Cue("CastLeechBuds", 1.32, sprouts=[.436, .691])
    c.add("seed", speed=1.52)
    c.add("leaf", .094, .37, -2.01, tail=.206)
    c.scatter("bud", c.marks["sprouts"], .78, [1.55, 1.084], .251)
    c.add("sip", .815, .76, 1.43, tail=.197)
    yield c
    c = Cue("CastLotusCannon", 1.32)
    c.add("beam", speed=1.68, tail=.279)
    c.add("sun", 0, .34, -1.58, tail=.434)
    c.scatter("ring", [.217, .437, .657, .877], .33, [.84, 1.01, 1.16, 1.28], .318)
    yield c

    c = Cue("CastSoulTwist", 1.32, twist=.26)
    c.add("clap")
    c.add("splat", .019, .735, .88)
    c.add("twist", .26, .83, .71)
    c.add("putty", .717, .72, .78)
    c.add("yelp", .281, .21, 1.37, tail=.123)
    yield c
    c = Cue("CastSoulSurge", 1.32, land=.37)
    c.add("mud", speed=1.385)
    c.add("rip", 0, .68, -1.45, .458)
    c.add("squash", .37, .95, .953)
    c.add("giggle", .068, .488, 1.19, tail=.182)
    yield c
    c = Cue("CastStitchedIdol", 1.32, souls=[0, .151, .302])
    c.scatter("splat", c.marks["souls"], .807, [1.5, 1.23, .97])
    c.add("laugh", .216, .51, 1.35, tail=.196)
    c.add("clap", .637, .982, .79)
    c.add("pull", .889, .73, .85)
    c.add("seam", .794, .286, 1.61, tail=.14)
    yield c
    c = Cue("CastTrueForm", 1.32)
    c.add("rip", speed=1.28)
    c.add("glass", 0, .77, .788)
    c.add("ring", .077, .46, .852, tail=.28)
    c.add("wings", .321, .38, 1.93, tail=.126)
    c.scatter("blade", [.299, .486, .697, .931], .26, [.87, .79, .735, .667])
    yield c

    c = Cue("CastSeveringLine", 1.32, cuts=[0, .14])
    c.scatter("blade", c.marks["cuts"], 1, [1.341, .734], .448)
    c.scatter("pull", c.marks["cuts"], .42, [2.13, 1.962])
    c.add("clang", .145, .192, 1.284, tail=.39)
    c.add("hiss", .216, .206, -1.628, tail=.414)
    yield c
    c = Cue("CastWeighingCut", 1.32)
    c.add("seal", speed=1.347)
    c.add("root", 0, .438, .924)
    c.scatter("iron", [.168, .221, .451, .516], .74, [.83, 1.29, 1.11, .93])
    c.add("clang", .52, .689, .841, tail=.284)
    yield c
    c = Cue("CastCinderArrow", 1.32, detonation=.489)
    c.add("pull", speed=1.29)
    c.add("blade", 0, .694, .733)
    c.add("whistle", .044, .65, 2.24, .474)
    c.add("boom", .489, 1, 1.17, tail=.278)
    c.add("fire", .632, .409, 1.56, tail=.249)
    yield c
    c = Cue("CastBoneShrine", 1.32)
    c.add("crank", speed=1.927)
    c.add("rock", 0, .55, 1.66, tail=.374)
    c.add("bell", .265, .683, 1.32, tail=.324)
    c.scatter("blade", [.463, .697, .85, .987, 1.098], .722, [1.36, .982, 1.5])
    yield c


def lifecycle():
    c = Cue("BossSpawnAbyssalTide", 2.36, landing=.8, roar=1.23)
    c.add("pool", speed=1.28, tail=.21)
    c.add("surf", 0, .51, -1.9, .82)
    c.add("wet", .8, 1, .773)
    c.add("splash", .8, .91, .94)
    c.add("gurgle", 1.23, .91, 1.313, tail=.21)
    c.add("beast", 1.23, .42, 1.47, eq=(110, 920), tail=.284)
    yield c
    c = Cue("BossDeathAbyssalTide", 1.83, knees=.93, fall=1.33)
    c.add("drops", speed=1.23, tail=.25)
    c.add("surf", 0, .58, .92, tail=.571)
    c.add("wet", .93, .74, 1.225)
    c.add("slap", 1.33, 1, .94, tail=.178)
    c.add("gulp", 1.504, .84, 1.36)
    yield c
    c = Cue("BossSpawnBriarSentinel", 2.36, open=.8, step=1.47)
    c.add("leaf", speed=.91, tail=.49)
    c.add("flute", 0, .271, .88, tail=.592)
    c.add("creak", .8, 1, .637)
    c.add("split", .804, .45, .72)
    c.add("step", 1.47, .97, .737)
    c.add("rock", 1.47, .485, 1.27, tail=.31)
    yield c
    c = Cue("BossDeathBriarSentinel", 1.83, collapse=.77, shoot=1.564)
    c.add("timber", 0, .535, 1.66, 1.29, tail=.286)
    c.add("spike", 0, .437, .65)
    c.add("creak", .16, .524, 1.12)
    c.add("split", .77, 1, .91, .514)
    c.add("trunk", .77, .871, .69, .53)
    c.add("bud", 1.564, .19, 1.741)
    c.add("seed", 1.564, .112, 2.312)
    yield c
    c = Cue("BossSpawnSeamShifter", 2.36, stitches=.5, landing=1.1)
    c.add("hiss", speed=.91, tail=.65)
    c.add("pull", .5, .729, .819)
    c.add("rip", .515, .622, 1.95)
    c.add("splat", 1.1, .89, 1.21)
    c.add("stomp", 1.1, .387, 1.57)
    c.add("giggle", 1.328, .73, 1.29, tail=.179)
    yield c
    c = Cue("BossDeathSeamShifter", 1.83, collapse=1.1, fall=1.5)
    c.add("hiss", speed=.873)
    c.scatter("yelp", [0, .259, .568, .819], .617, [.91, 1.198, 1.44, 1.73], .331)
    c.add("rip", 1.1, .72, 1.88, .486)
    c.add("splat", 1.5, 1, .81, tail=.093)
    c.add("pulse", 1.5, .481)
    yield c
    c = Cue("BossSpawnHexEmperor", 2.36, step=1.47)
    c.add("drum", speed=.81)
    c.add("crank", .411, .381, 1.27, tail=.265)
    c.add("creak", .75, .347, .738)
    c.add("trunk", 1.47, .88, .68)
    c.add("seal", 1.47, .634, 1.28, tail=.263)
    c.add("bone", 1.514, .455, .822)
    yield c
    c = Cue("BossDeathHexEmperor", 1.83, laugh=1.03, fall=1.4)
    c.add("ash", speed=.92)
    c.add("crackle", 0, .312, -1.18, tail=.57)
    c.add("fire", .565, .367, -1.31, tail=.314)
    c.add("chuckle", 1.03, .948, 1.239, tail=.195)
    c.add("step", 1.4, .782, .823)
    c.add("bones", 1.404, .573, 1.28, tail=.147)
    yield c


def warnings():
    c = Cue("RiseAbyssalTide", 1.4)
    c.add("surf", speed=-1.08, tail=.002)
    c.add("gurgle", 0, .51, -.86, tail=.002)
    c.add("breaker", .09, .66, -1.406, attack=.33, tail=.002)
    yield c
    c = Cue("LongRiseAbyssalTide", 3.5)
    c.add("grind", speed=.635, tail=.002)
    c.add("surf", 0, .55, -.529)
    c.add("pool", .086, .569, .712)
    c.add("bubbles", 1.58, .64, 1.07)
    c.add("pool", 2.54, .782, 1.667, tail=.002)
    c.add("whistle", 1.068, .137, 1.531, eq=(970, 3700), tail=.21)
    c.add("whistle", 2.018, .114, 1.784, eq=(990, 3300), tail=.24)
    c.add("breaker", 1.25, .9, -.811, attack=.456, tail=.002)
    yield c
    c = Cue("RiseBriarSentinel", 1.4)
    c.add("creak", speed=.567, tail=.002)
    c.add("timber", 0, .8, -1.46, tail=.002)
    c.add("root", .93, .47, -.84, tail=.002)
    yield c
    c = Cue("LongRiseBriarSentinel", 3.5)
    c.add("flute", speed=.471, tail=.002)
    c.add("leaf", 0, .312, .634)
    c.add("wings", 1.57, .267, .87, attack=.428, tail=.002)
    c.add("sun", .708, .873, .646, attack=.671, tail=.002)
    yield c
    c = Cue("RiseSeamShifter", 1.4)
    c.add("hiss", speed=-1.09, tail=.002)
    c.add("mud", 0, .663, .59, tail=.002)
    c.scatter("putty", [0, .374, .683, .934, 1.125, 1.26], .72, [.72, .78, .83, 1.08, 1.22, 1.51], .284)
    c.add("rip", .443, .621, -1.485, tail=.002)
    yield c
    c = Cue("LongRiseSeamShifter", 3.5)
    c.add("seam", speed=.50, tail=.002)
    c.add("squash", 0, .735, .672)
    c.add("ring", .418, .329, -.482, tail=.002)
    c.scatter("heart", [.264, 1.022, 1.616, 2.119, 2.53, 2.836, 3.086, 3.29], 1, [.89, 1.057], .382)
    c.add("rip", 1.65, .902, -.855, tail=.002)
    yield c
    c = Cue("RiseHexEmperor", 1.4)
    c.add("clang", speed=-.89, tail=.002)
    c.add("bell", 0, .673, -1.18, tail=.002)
    c.add("hiss", 0, .25, 1.055, tail=.002)
    c.add("blade", 1.105, .657, -.795, tail=.002)
    yield c
    c = Cue("LongRiseHexEmperor", 3.5)
    c.add("crackle", speed=.59, tail=.002)
    c.add("bow", 0, .636, .572)
    c.add("creak", 1.87, .781, .498, attack=.372, tail=.002)
    c.add("fire", .712, .796, -.623, attack=.498, tail=.002)
    c.add("boom", 1.376, .881, -1.165, attack=.446, tail=.002)
    yield c


def details():
    c = Cue("BossContactAbyssalTide", .42)
    c.add("wet", speed=.846)
    c.add("slap", 0, .637, .74, tail=.122)
    yield c
    c = Cue("BossBlockAbyssalTide", .38)
    c.add("shell", speed=.796)
    c.add("trunk", 0, .672, 1.22)
    yield c
    c = Cue("BossBreakAbyssalTide", .84)
    c.add("glass", speed=.948)
    c.add("splash", .051, .649, 1.256)
    c.add("pearl", .315, .658)
    yield c
    c = Cue("AbyssalTidePhase2", 1.2, slaps=[.3, .43], roar=.63)
    c.add("pool", speed=1.47, level=.46)
    c.scatter("slap", c.marks["slaps"], .948, [1.64, 1.216])
    c.add("gurgle", .63, .9, 1.48, tail=.13)
    c.add("beast", .63, .483, 1.324, tail=.187)
    yield c
    c = Cue("AbyssalTidePhase3", 1.5, slam=.77, roar=1.13)
    c.add("surf", speed=-1.96, level=.667)
    c.add("wet", .77, 1, .83)
    c.add("ring", .781, .58, 1.26, tail=.197)
    c.add("glass", .778, .597, 1.51)
    c.add("beast", 1.13, .799, 1.18, tail=.1)
    c.add("gurgle", 1.13, .613, 1.65, tail=.09)
    yield c
    c = Cue("PearlShellExpire", .7)
    c.add("gulp")
    c.add("surf", .09, .447, -1.86, tail=.21)
    c.add("pearl", .214, .445, .768, tail=.137)
    yield c

    c = Cue("BossContactBriarSentinel", .42)
    c.add("trunk", speed=.837)
    c.add("rock", 0, .621, 1.53, tail=.184)
    yield c
    c = Cue("BossBlockBriarSentinel", .38)
    c.add("chop", speed=.87)
    c.add("stomp", 0, .767, 1.436)
    yield c
    c = Cue("BossBreakBriarSentinel", .84)
    c.add("split", speed=.824)
    c.add("sap", .083, .67, 1.206)
    c.add("leaf", .074, .284, 2.033, tail=.23)
    yield c
    c = Cue("BriarSentinelPhase2", 1.2, roar=.57)
    c.add("root", speed=.662)
    c.add("leaf", 0, .34, 1.45)
    c.add("timber", .57, .989, 1.452, tail=.21)
    c.add("creak", .57, .71, .92)
    yield c
    c = Cue("BriarSentinelPhase3", 1.5, slam=.33, roar=.8)
    c.add("leaf", speed=-1.56, level=.417)
    c.add("trunk", .33, 1, .679)
    c.add("rock", .33, .626, 1.654, tail=.26)
    c.add("crank", .379, .61, 2.31)
    c.add("timber", .8, .909, 1.08, tail=.171)
    c.add("beast", .8, .525, .837, tail=.181)
    yield c
    c = Cue("RootKnotExpire", .7)
    c.add("creak", speed=1.376)
    c.add("sip", .177, .729, 1.68)
    c.add("flute", .163, .368, 1.39, tail=.2)
    yield c
    c = Cue("LeechBudDue", .7)
    c.add("sip", speed=1.88)
    c.add("gulp", .067, .61, 1.35)
    c.add("pop", .427, .753, .847)
    c.add("step", .43, .468, 1.38)
    yield c

    c = Cue("BossContactSeamShifter", .42)
    c.add("splat", speed=.87)
    c.add("clap", 0, .86, .625)
    yield c
    c = Cue("BossBlockSeamShifter", .38)
    c.add("pulse", speed=.844)
    c.add("putty", 0, .637, 1.368)
    c.add("yelp", .033, .46, 1.825, tail=.14)
    yield c
    c = Cue("BossBreakSeamShifter", .84)
    c.scatter("pull", [0, .083, .163, .245], .8, [1.12, 1.35, 1.62, 1.93])
    c.add("squash", .274, .687, 1.39)
    c.add("giggle", .166, .51, 1.73)
    c.add("hiss", .206, .356, 2.23, tail=.174)
    yield c
    c = Cue("SeamShifterPhase2", 1.2, laugh=.50)
    c.add("bones", speed=1.83)
    c.add("pull", .16, .67, .79)
    c.add("laugh", .5, .889, 1.478, tail=.183)
    yield c
    c = Cue("SeamShifterPhase3", 1.5, scream=.77, landing=1.43)
    c.add("rip", speed=1.74)
    c.add("seam", .048, .64, 1.75)
    c.add("scream", .77, .798, 1.416, tail=.16)
    c.add("clap", 1.43, .926, 1.54)
    yield c
    c = Cue("SoulIdolExpire", .7)
    c.add("laugh", speed=1.689)
    c.add("squash", .012, .54, -1.16)
    c.add("heart", .382, .77, .95)
    yield c

    c = Cue("BossContactHexEmperor", .42)
    c.add("taiko", speed=1.34, tail=.13)
    c.add("blade", 0, .828, 1.346)
    c.add("iron", .011, .45, .52)
    yield c
    c = Cue("BossBlockHexEmperor", .38)
    c.add("bone", speed=1.44)
    c.add("iron", .021, .752, .705)
    yield c
    c = Cue("BossBreakHexEmperor", .84)
    c.add("glass", speed=1.166)
    c.add("bones", .047, .638, 1.29)
    c.add("clang", .019, .41, 1.327, tail=.314)
    yield c
    c = Cue("HexEmperorPhase2", 1.2, growl=.63)
    c.add("fire", speed=-1.37, tail=.19)
    c.add("crackle", 0, .67, 1.626)
    c.add("beast", .63, .971, .862, tail=.158)
    yield c
    c = Cue("HexEmperorPhase3", 1.5, arms=[0, .162, .333, .529], roar=.73)
    c.scatter("drum", c.marks["arms"], .845, [1.52, 1.24, 1, .717], .387)
    c.scatter("wings", c.marks["arms"], .29, [1.142, .872], .241)
    c.add("beast", .73, 1, 1.11, tail=.21)
    yield c
    c = Cue("HexSealDue", .7, blades=[0, .118])
    c.scatter("blade", c.marks["blades"], .77, [.947, .783], .36)
    c.add("iron", .124, .686, .711)
    c.add("seal", .198, .979, 1.578, tail=.159)
    yield c
    c = Cue("BoneShrineExpire", .9, tolls=[0, .357])
    c.scatter("bell", c.marks["tolls"], .845, [1.28, 1.53], .571)
    c.add("bones", .134, .349, 1.44)
    c.add("fire", .268, .476, -2.153, tail=.185)
    yield c


def loop(name, reel, length):
    # The final sample leads directly into the next untouched source sample.
    # Crossfade the extra recording over the head, away from the file seam.
    x = band(source(reel), 43 if reel == "Gate" else 90, 11900)
    n = frames(length)
    overlap = len(x) - n
    ramp = np.linspace(0, np.pi / 2, overlap)
    y = x[:n].copy()
    y[:overlap] = x[n:] * np.cos(ramp) + x[:overlap] * np.sin(ramp)
    y /= rms(y)
    accents = Cue(name, length)
    if reel == "Gate":
        accents.add("ring", .769, .51, -.664, attack=.564, tail=.682)
        accents.add("ring", 2.734, .37, .847, attack=.226, tail=.8)
        accents.add("ring", 4.156, .217, -.923, attack=.61, tail=.594)
    else:
        accents.add("ring", 11.273, .59, .61, eq=(760, 6700), attack=.042, tail=.75)
        accents.add("pearl", 11.965, .541, .754, attack=.023, tail=.259)
        accents.add("ring", 13.034, .317, .77, attack=.04, tail=.593)
    y += accents.samples
    # Keep isolated foreground pond drops and the distant chime under the music.
    if reel == "Garden":
        y = np.tanh(y / 6)
    # Rotate only. Choosing a quiet crossing also avoids a transient at initial play.
    start = np.argmin(abs(y[:SR]) + abs(y[1:SR+1])) + 1
    y = np.roll(y, -start)
    y *= .666 / peak(y)
    path = OUT / (name + ".wav")
    sf.write(path, y, SR, subtype="PCM_16")
    y, rate = sf.read(path)
    assert rate == SR and len(y) == n and y.ndim == 1
    assert abs(y[-1] - y[0]) < np.percentile(abs(np.diff(y)), 99.95)
    return dict(sha256=hashlib.sha256(path.read_bytes()).hexdigest(), seconds=length,
                peakDbTP=db(peak(y)), rmsDbFS=db(rms(y)), crossfade=overlap/SR,
                seamDelta=round(float(abs(y[-1]-y[0])), 6))


def main():
    gap = np.zeros(frames(.2))
    clips, regions, pos = [gap], {}, len(gap)
    for batch in (casts, lifecycle, warnings, details):
        for cue in batch():
            x = cue.master()
            assert cue.name not in regions
            regions[cue.name] = dict(start=pos/SR, finish=(pos+len(x))/SR, seconds=len(x)/SR,
                                     markers=cue.marks, sources=list(dict.fromkeys(cue.sources)))
            clips.extend([x, gap])
            pos += len(x) + len(gap)
    assert len(regions) == 58
    path = OUT / "SchoolBosses.wav"
    sf.write(path, np.concatenate(clips), SR, subtype="PCM_16")
    data, rate = sf.read(path)
    assert rate == SR and data.ndim == 1
    for name, r in regions.items():
        a, b = frames(r["start"]), frames(r["finish"])
        assert not data[a-len(gap):a].any() and not data[b:b+len(gap)].any()
        x = data[a:b]
        r["peakDbTP"] = db(peak(x))
        r["rmsDbFS"] = db(rms(x))
        r["attackMs"] = round(1000 * int(np.argmax(abs(x) > .002)) / SR, 2)
        assert r["peakDbTP"] <= -3 and r["attackMs"] < 5 and r["rmsDbFS"] > -31, (name, r)
        for key, times in r["markers"].items():
            for t in times if isinstance(times, list) else [times]:
                assert np.max(abs(x[frames(t):frames(t+.065)])) > .032, (name, key, t)
        if "Rise" in name:
            r["riseRmsDbFS"] = [db(rms(part)) for part in np.array_split(x, 5)]
            assert np.all(np.diff(r["riseRmsDbFS"]) > 0)
            assert np.argmax(abs(x)) > len(x) * .945
    loops = {"SchoolAmbience": loop("SchoolAmbience", "Garden", 30),
             "SchoolGatePortal": loop("SchoolGatePortal", "Gate", 6)}
    info = dict(sampleRate=SR, channels=1, seconds=len(data)/SR, loops=loops,
                sha256=hashlib.sha256(path.read_bytes()).hexdigest(), regions=regions)
    (OUT / "manifest.json").write_text(json.dumps(info, indent=2) + "\n")
    print(path.name, len(regions), info["seconds"], info["sha256"], loops)


if __name__ == "__main__":
    main()
