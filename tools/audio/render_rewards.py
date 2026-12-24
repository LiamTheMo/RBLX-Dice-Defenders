"""Edit the three original reward Foley reels into the game bank.

Run python -B tools/audio/render_rewards.py with numpy, scipy and soundfile.
Edit points refer to the 48 kHz originals. All regions are exported at 44.1 kHz.
"""
import hashlib
import json
from pathlib import Path

import numpy as np
from scipy.signal import butter, resample_poly, sosfilt
import soundfile as sf


ROOT = Path(__file__).resolve().parents[2] / "Assets/SFX/rewards"
SR = 44100
REELS = ("Rewards", "Materials", "Rarities")
SOURCE = {}
for reel in REELS:
    pcm, rate = sf.read(ROOT / "source" / (reel + ".wav"), always_2d=True)
    assert rate == 48000
    SOURCE[reel] = pcm.mean(axis=1)


def peak(x):
    return np.max(abs(resample_poly(x, 4, 1)))


def db(x):
    return round(float(20 * np.log10(x)), 2)


class Cue:
    def __init__(self, name, duration, gain, stop=None):
        self.name, self.gain = "Reveal" + name, gain
        self.x = np.zeros(round(SR * duration))
        self.stop = round(SR * (stop or duration))

    def mix(self, reel, start, end, gain=1, *, at=0, speed=1, eq=None, fade=.022, rise=None):
        x = SOURCE[reel][round(start * 48000):round(end * 48000)]
        if speed < 0:
            x = x[::-1]
        x = resample_poly(x, 147, round(160 * abs(speed)))
        if eq:
            x = sosfilt(butter(2, eq, fs=SR, btype="bandpass", output="sos"), x)
        index = round(at * SR)
        x = x[:self.stop-index]
        assert len(x)
        if rise:
            x *= np.linspace(rise, 1, len(x))
        f = min(round(SR * fade), len(x) // 2)
        x[:14] *= np.linspace(0, 1, 14)
        x[-f:] *= np.linspace(1, 0, f)
        self.x[index:index+len(x)] += x * (gain / np.max(abs(x)))

    def master(self):
        x = sosfilt(butter(2, (32, 14500), fs=SR, btype="bandpass", output="sos"), self.x)
        x = np.tanh(x * (1.35 / max(abs(x))))
        x[self.stop-58:self.stop] *= np.linspace(1, 0, 58)
        x[self.stop:] = 0
        return x * (.675 / peak(x))


def cues():
    dry, mat, rare = REELS
    for i, (a, b, attack, rate) in enumerate(((0, .267, 0, .92), (1.996, 2.28, 4, 1), (0, .24, 4, 1.11)), 1):
        c = Cue(f"Slam{i}", .30, .23)
        c.mix(dry, a, b, .86, speed=rate)
        c.mix(mat, attack, attack + .087, .84, speed=rate * .62, eq=(78, 1300))
        c.mix(mat, 14.005, 14.081, .64, speed=rate * .67, eq=(50, 540))
        c.mix(mat, 12, 12.055, .45, speed=rate)
        yield c
    c = Cue("Whoosh", .14, .14, stop=.09)
    c.mix(mat, 2.002, 2.145, .35, speed=.51, eq=(240, 4500), fade=.002, rise=.22)
    c.mix(rare, .86, 1.032, 1, speed=-1.86, eq=(150, 1450), fade=.002, rise=.16)
    yield c
    c = Cue("Tick", .04, .093)
    c.mix(dry, 4.113, 4.153, .87, eq=(1300, 9300), fade=.009)
    c.mix(mat, 12, 12.041, .65, speed=1.75, fade=.008)
    yield c
    # Two outside chimes from the recorded rising arcade blip, with its middle cut out.
    c = Cue("Total", .25, .164)
    c.mix(mat, 10.035, 10.138, .85)
    c.mix(mat, 10.245, 10.46, 1, at=.088, fade=.06)
    c.mix(dry, 10.054, 10.133, .83, speed=1.375)
    yield c
    c = Cue("Coin", .45, .148)
    c.mix(mat, 8, 8.59, .7, eq=(850, 9800), speed=1.32, fade=.11)
    c.mix(mat, 16, 16.33, .73, speed=1.62)
    for t, g, v in ((0, .76, 1.4), (.132, .55, 1.77), (.232, .46, 1.53), (.315, .265, 1.93)):
        c.mix(dry, 10.054, 10.171, g, at=t, speed=v)
        c.mix(rare, 11.505, 11.905, g, at=t, speed=v, eq=(1800, 8700))
    yield c
    c = Cue("Gem", .45, .133)
    c.mix(mat, 6, 6.45, fade=.08)
    c.mix(mat, 8.12, 8.23, .23, at=.052)
    c.mix(dry, 10.054, 10.14, .54)
    yield c
    c = Cue("Crystal", .5, .127)
    c.mix(dry, 7.024, 7.56, 1, speed=.89, fade=.108)
    c.mix(mat, 8, 8.48, .365, at=.049, speed=-1.08, eq=(1800, 9000), fade=.083)
    yield c
    c = Cue("Xp", .4, .128)
    c.mix(mat, 10.035, 10.435, fade=.07)
    yield c
    c = Cue("Item", .45, .14)
    c.mix(mat, 12, 12.316, speed=.68)
    c.mix(mat, 14.005, 14.28, .66, speed=.81)
    c.mix(rare, 1.23, 1.89, .54, at=.034, speed=1.12, eq=(980, 8900), fade=.119)
    yield c
    c = Cue("Potion", .45, .158)
    c.mix(mat, 14.005, 14.242, .91)
    c.mix(mat, 6, 6.25, .214, speed=.57, fade=.12)
    c.mix(mat, 18.006, 18.135, .611, at=.098, speed=1.25)
    c.mix(dry, 11.012, 11.122, .81, at=.222, speed=.57)
    yield c
    c = Cue("Die", .5, .151)
    c.mix(mat, 16, 16.248, .88, speed=1.56)
    c.mix(mat, 16.49, 16.823, .876, at=.148, speed=1.75)
    c.mix(dry, 1.997, 2.177, .73, at=.333)
    c.mix(mat, 4, 4.08, .921, at=.333, speed=1.154)
    yield c

    c = Cue("ChargeLegendary", .44, .178)
    c.mix(rare, .59, 1.03, rise=.54, fade=.002)
    c.mix(mat, 8, 8.45, .315, speed=-1.06, rise=.1, fade=.004)
    yield c
    c = Cue("ChargeMythic", .54, .197)
    c.mix(rare, 3.81, 4.56, speed=1.39, rise=.34, fade=.005)
    c.mix(mat, 6, 6.58, .261, speed=-1.08, rise=.12, fade=.004)
    for t, v in ((.08, .116), (.245, .182), (.36, .229), (.445, .288), (.497, .32)):
        c.mix(rare, 8.11, 8.26, v, at=t, speed=1.54, fade=.027)
    yield c
    c = Cue("ChargeSecret", .69, .237, stop=.64)
    c.mix(rare, 7.462, 8.105, .8, rise=.63, fade=.013)
    c.mix(rare, 8.104, 8.32, .728, at=.132, speed=.92, fade=.051)
    c.mix(rare, 8.364, 8.497, .92, at=.414, speed=.66, fade=.045)
    yield c
    c = Cue("SlamLegendary", 1.2, .292)
    c.mix(rare, 1.036, 2.248, fade=.183)
    c.mix(mat, 6, 6.83, .41, speed=.5, fade=.27)
    c.mix(mat, 8, 8.83, .23, at=.154, speed=.86, fade=.19)
    c.mix(rare, 11.506, 12.43, .32, speed=1.14, eq=(190, 2900), fade=.26)
    c.mix(rare, 8.5, 8.937, .38, speed=1.39, eq=(180, 3150), fade=.19)
    yield c
    c = Cue("SlamMythic", 1.5, .322)
    c.mix(rare, 4.571, 5.96, speed=.926, fade=.215)
    c.mix(rare, 1.088, 2.23, .51, speed=.8, eq=(54, 630), fade=.295)
    c.mix(mat, 8, 8.963, .282, at=.226, speed=.813, fade=.22)
    c.mix(rare, 3.8, 4.575, .27, at=.057, speed=-.586, eq=(240, 3500), fade=.285)
    yield c
    c = Cue("SlamSecret", 1.8, .36)
    c.mix(rare, 8.487, 10.15, speed=.923, fade=.23)
    c.mix(rare, 11.503, 12.259, .526, speed=.546, fade=.34)
    c.mix(rare, 1.091, 2.2, .44, speed=.78, eq=(42, 470), fade=.327)
    c.mix(mat, 2, 2.83, .164, at=.025, speed=.52, eq=(550, 5100), fade=.54)
    yield c
    c = Cue("Stamp", .35, .211)
    c.mix(rare, 11.502, 12.053, speed=1.58, fade=.125)
    c.mix(rare, 11.524, 12.06, .61, speed=1.19, eq=(850, 6300), fade=.095)
    c.mix(mat, 6, 6.4, .223, at=.022, speed=.85, fade=.15)
    c.mix(mat, 4, 4.091, .614)
    yield c


def check_mix(data, regions):
    """Test each ordinary and grand card, including the pitched ticks, at full settings."""
    def add(key, at, speed=1):
        region = regions["Reveal" + key]
        a, b = round(region["start"] * SR), round(region["finish"] * SR)
        x = data[a:b] * region["gain"]
        if speed != 1:
            x = resample_poly(x, 100, round(100 * speed))
        p = round((at + .69) * SR)
        mix[p:p+len(x)] += x

    peaks = {}
    for rarity, lead in (("", 0), ("Legendary", .44), ("Mythic", .54), ("Secret", .69)):
        highest = 0
        for take in ("Slam1", "Slam2", "Slam3"):
            for material in ("", "Coin", "Gem", "Crystal", "Xp", "Item", "Potion", "Die"):
                mix = np.zeros(round(2.5 * SR))
                add("Whoosh", -.09)
                add(take, 0)
                if material:
                    add(material, 0)
                if rarity:
                    add("Charge" + rarity, -lead)
                    add("Slam" + rarity, 0)
                    add("Stamp", .24)
                for i in range(1, 6):
                    add("Tick", i * .055, .9 + i * .06)
                add("Total", .32)
                highest = max(highest, peak(mix))
        assert db(highest) <= -3
        peaks[rarity or "Ordinary"] = db(highest)
    return peaks


def main():
    gap = np.zeros(round(.2 * SR))
    clips, regions, pos = [gap], {}, len(gap)
    for cue in cues():
        x = cue.master()
        assert cue.name not in regions
        clips.extend((x, gap))
        regions[cue.name] = dict(start=pos/SR, finish=(pos+len(x))/SR, gain=cue.gain)
        pos += len(x) + len(gap)
    assert len(regions) == 20
    path = ROOT / "RewardReveal.wav"
    sf.write(path, np.concatenate(clips), SR, subtype="PCM_16")
    data, rate = sf.read(path)
    assert rate == SR and data.ndim == 1
    for key, r in regions.items():
        a, b = round(r["start"] * SR), round(r["finish"] * SR)
        assert not data[a-len(gap):a].any() and not data[b:b+len(gap)].any()
        x = data[a:b]
        if key in ("RevealWhoosh", "RevealChargeSecret"):
            assert not x[-round(.05*SR):].any()
        r["peakDbTP"] = db(peak(x))
        r["rmsDbFS"] = db(np.sqrt(np.mean(x*x)))
        r["attackMs"] = round(1000 * int(np.argmax(abs(x) > .004)) / SR, 2)
        assert r["peakDbTP"] <= -3 and r["attackMs"] < 5, (key, r)
    info = dict(sampleRate=SR, channels=1, seconds=len(data)/SR,
                sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
                fullVolumeMixPeakDbTP=check_mix(data, regions), regions=regions)
    (ROOT / "manifest.json").write_text(json.dumps(info, indent=2) + "\n")
    print(len(regions), info["seconds"], info["sha256"])


if __name__ == "__main__":
    main()
