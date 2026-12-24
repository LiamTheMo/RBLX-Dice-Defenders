"""Edit Sound's original recordings into the Shibuya board and street masters."""
from functools import cache
from pathlib import Path
import hashlib
import json

import numpy as np
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt


ROOT = Path(__file__).resolve().parents[2] / "Assets/SFX/combat/banks/shibuya"
RATE = 44100


def frames(seconds):
    return round(RATE * seconds)


def peak(x):
    return np.max(np.abs(resample_poly(x, 4, 1)))


def db(level):
    return round(float(20 * np.log10(max(1e-10, level))), 2)


@cache
def source(name):
    folder = {"Matter": "dice_raid", "Arsenal": "dice_raid", "Emperor": "world4",
              "Tide": "world4"}.get(name, ROOT.name)
    x, rate = sf.read(ROOT.parent / folder / "source" / (name + ".wav"))
    assert rate == 48000 and x.ndim == 2
    return resample_poly(x.mean(axis=1), 147, 160)


def cut(name, start, end, speed=1, lo=55, hi=17200):
    x = source(name)[frames(start):frames(end)]
    if speed < 0:
        x = x[::-1]
    x = resample_poly(x, 100, round(abs(speed)*100))
    x = sosfilt(butter(2, (lo, hi), fs=RATE, btype="bandpass", output="sos"), x)
    return x / np.max(abs(x))


def place(dst, x, gain, at=0, attack=.0004, tail=.035):
    offset = frames(at)
    y = x[:len(dst)-offset].copy()
    a = min(frames(attack), len(y)-1)
    b = min(frames(tail), len(y)-1)
    y[:a] *= np.linspace(.03, 1, a)
    y[-b:] *= np.linspace(1, 0, b)
    dst[offset:offset+len(y)] += gain*y


def effects():
    ignite = np.zeros(frames(.9))
    place(ignite, cut("Foley", 0, .79, 1.44), .85)
    place(ignite, cut("Foley", 14.02, 14.66, 1.74, 100, 4700), .49, .095)
    place(ignite, cut("Emperor", 8.59, 9.48, 1.25), .65, .153)
    place(ignite, cut("Foley", 3.99, 4.93, 1.29), .54, .26, tail=.11)
    yield "BurnIgnite", ignite

    warning = np.zeros(frames(1.6))
    place(warning, cut("Emperor", 8.586, 10.32, -.93), .42, attack=1.48)
    place(warning, cut("Foley", 6.55, 7.995, .85), .81, .008, tail=.002)
    place(warning, cut("Foley", 14, 15.13, -.81, 240, 11200), .42, .442, 1.09, .013)
    warning *= np.linspace(.22, 1, len(warning)) ** 1.4
    warning[-frames(.044):] *= np.linspace(1, 1.6, frames(.044))
    yield "BurnWarn", warning

    pip = np.zeros(frames(.8))
    place(pip, cut("Foley", 9.999, 10.31, .88), 1)
    place(pip, cut("Foley", 4.138, 5.04, 1.22), .46, .037)
    place(pip, cut("Foley", 11.999, 12.72, 1.29), .36, .089)
    yield "BurnPipLost", pip

    douse = np.zeros(frames(.9))
    place(douse, cut("Tide", 2.066, 2.78, 1.3), .69)
    place(douse, cut("Foley", 14, 15.57, 1.63), .74, .032, tail=.18)
    place(douse, cut("Foley", 17.999, 18.96, 1.06), .85, .245, tail=.12)
    yield "BurnDouse", douse


def seam(x, duration, blend):
    n, fade = frames(duration), frames(blend)
    # Crossfade matching ambience over the loop and rotate into a quiet
    # zero crossing so that the final boundary is contiguous in the take.
    y = x[:n].copy()
    t = np.linspace(0, 1, fade)
    t = t*t*(3 - 2*t)
    correlation = np.corrcoef(x[:fade], x[n:n+fade])[0, 1]
    gain = np.sqrt((1-t)**2 + t*t + 2*t*(1-t)*max(0, correlation))
    y[:fade] = (x[n:n+fade]*(1-t) + t*x[:fade]) / gain
    segment = y[-frames(.22):]
    index = np.argmin(abs(segment[1:]) + abs(segment[:-1])) + 1
    return np.roll(y, len(segment)-index)


def beds():
    # Keep the few loud snaps for impacts. Only continuous crackle goes here.
    fire = cut("Fire", .65, 5.25, lo=120)
    yield "BurnLoop", seam(np.tanh(1.6*fire), 4, .57), -22

    city = cut("City", .56, 34.62, lo=38)
    # Distant masonry filtered through several city blocks.
    place(city, cut("Matter", 3.991, 5.89, .63, 45, 740), .44, 16.3, .15, .9)
    place(city, cut("Arsenal", 3.99, 5.52, .6, 90, 1240), .29, 16.53, .18, .62)
    place(city, cut("Matter", .09, 1.798, .64, 125, 1750), .22, 17.1, .6, .91)
    yield "ShibuyaAmbience", seam(city, 30, 3.7), -18

    metro = cut("Metro", .7, 9.15, lo=42)
    metro += .105 * cut("City", 10.2, 18.65, lo=240, hi=3800)
    yield "MetroHum", seam(metro, 6, 1.8), -20


def measurements(x):
    return dict(peakDbTP=db(peak(x)), rmsDbFS=db(np.sqrt(np.mean(x*x))),
                peakTime=round(float(np.argmax(abs(x))/RATE), 6))


def write(name, x, rms=None):
    if rms is not None:
        x *= min(.675/peak(x), 10**(rms/20)/np.sqrt(np.mean(x*x)))
    path = ROOT / (name + ".wav")
    sf.write(path, x, RATE, subtype="PCM_16")
    pcm, rate = sf.read(path)
    assert rate == RATE and pcm.ndim == 1 and len(pcm) == len(x)
    result = dict(sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
                  seconds=len(pcm)/RATE, **measurements(pcm))
    assert result["peakDbTP"] <= -3
    if rms is not None:
        result["seamDelta"] = round(float(abs(pcm[-1]-pcm[0])), 7)
        assert result["seamDelta"] < .001
    return result, pcm


def render():
    meta = dict(sampleRate=RATE, channels=1, guardSeconds=.2)
    guard = np.zeros(frames(.2))
    parts, start, regions = [guard], len(guard), {}
    for name, x in effects():
        x *= .675/peak(x)
        regions[name] = dict(start=start/RATE, finish=(start+len(x))/RATE, seconds=len(x)/RATE)
        parts.extend([x, guard])
        start += len(x)+len(guard)
    bank, pcm = write("BurnBoard", np.concatenate(parts))
    for name, region in regions.items():
        begin, end = frames(region["start"]), frames(region["finish"])
        x = pcm[begin:end]
        assert not np.any(pcm[begin-len(guard):begin]) and not np.any(pcm[end:end+len(guard)])
        assert max(abs(x[:44])) > .00001
        region.update(measurements(x))
        if name == "BurnWarn":
            assert region["peakTime"] > 1.595
    meta["BurnBoard"] = dict(**bank, regions=regions)
    for name, x, rms in beds():
        meta[name], _ = write(name, x, rms)
    (ROOT / "manifest.json").write_text(json.dumps(meta, indent=2) + "\n")
    print(json.dumps(meta, indent=2))


if __name__ == "__main__":
    render()
