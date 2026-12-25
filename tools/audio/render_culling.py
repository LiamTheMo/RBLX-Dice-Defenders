"""Offline edits of the tournament and Shibuya recordings.

Requires numpy, scipy and soundfile. With no options, render all WAVs.
--check compares the delivered banks against their individual files.
--package exports the individual WAV and MP3 archives using imageio-ffmpeg.
"""
import argparse
from functools import cache
from pathlib import Path
import hashlib
import json
import re

import numpy as np
from scipy.signal import butter, resample_poly, sosfilt
import soundfile as sf
from scipy.ndimage import maximum_filter1d, uniform_filter1d

import render_school
import render_dice_raid


ROOT = Path(__file__).resolve().parents[2] / "Assets/SFX/combat/banks/culling"
RATE = 44100
GUARD = RATE // 5
LOOPS = {"ClashPulse": 4, "CullingAmbience": 30, "BarrierGate": 6}


def frames(t):
    return round(t * RATE)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def regions(refresh=False):
    """Keep the delivered layout stable if the working brief changes."""
    manifest = ROOT / "regions.json"
    if not refresh and manifest.exists():
        return json.loads(manifest.read_text())
    rows = re.findall(r"^\| [0-9]+ \| (.+?) \| (.+?) \| (.+?) \| (.+?) \|", (
        ROOT.parents[4] / "docs/SOUNDS_TO_MAKE.md").read_text(encoding="utf8"), re.M)
    assert len(rows) == 82
    banks = {"CullingBosses": [], "CullingDice": [], "CullingEvents": []}
    for i, (name, duration, use, hit) in enumerate(rows):
        if name in LOOPS or name == "CullingTheme":
            continue
        bank = "CullingBosses" if i < 39 else "CullingDice" if 49 <= i < 69 else "CullingEvents"
        if bank == "CullingDice":
            duration = use
        banks[bank].append((name, float(duration), hit if hit == "end" else float(hit)))
    banks["CullingBosses"].append(("RiseIronDock", 1.4, "end"))
    for base, count in (("ScoreUp", 3), ("PunchHit", 4)):
        _, duration, hit = next(t for t in banks["CullingEvents"] if t[0] == base)
        banks["CullingEvents"].extend((base + str(i), duration, hit) for i in range(2, count+1))
    result = {}
    for bank, items in banks.items():
        pos = GUARD
        result[bank] = {}
        for name, duration, hit in items:
            end = pos + frames(duration)
            result[bank][name] = dict(start=pos/RATE, finish=end/RATE, seconds=duration, mainHit=hit)
            pos = end + GUARD
    manifest.write_text(json.dumps(result, indent=2) + "\n")
    return result


def peak(x):
    # Process channels independently to limit memory on the long stereo master.
    if x.ndim == 2:
        return max(peak(channel) for channel in x.T)
    return float(np.max(abs(resample_poly(x, 4, 1))))


def db(x):
    return round(float(20 * np.log10(max(x, 1e-12))), 2)


def measure(x):
    return dict(seconds=len(x)/RATE, channels=x.ndim, sampleRate=RATE,
                peakDbTP=db(peak(x)), rmsDbFS=db(np.sqrt(np.mean(x*x))))


def write(name, x):
    path = ROOT / (name + ".wav")
    sf.write(path, x, RATE, subtype="PCM_16")
    pcm, rate = sf.read(path)
    assert rate == RATE and pcm.shape == x.shape
    stats = dict(sha256=digest(path), **measure(pcm))
    assert stats["peakDbTP"] <= -3
    return pcm, stats


def read(take, stereo=False):
    x, sr = sf.read(ROOT / "source" / (take + ".wav"))
    assert sr == 48000
    return resample_poly(x if stereo else x.mean(axis=1), 147, 160, axis=0)


def seam(x, length, fade):
    n, span = frames(length), frames(fade)
    y = x[:n].copy()
    head, tail = x[:span], x[n:n+span]
    rho = np.corrcoef(head.ravel(), tail.ravel())[0, 1]
    w = np.linspace(0, 1, span)
    if x.ndim == 2:
        w = w[:, None]
    w = w*w*(3-2*w)
    amp = np.sqrt(w**2 + (1-w)**2 + 2*w*(1-w)*max(0, rho))
    y[:span] = (head*w + tail*(1-w)) / amp
    # Rotate to a contiguous low-level crossing before the first downbeat.
    region = y[-frames(.052 if x.ndim == 2 else .24):]
    if region.ndim == 1:
        region = region[:, None]
    score = abs(region[:-1])+abs(region[1:])+abs(region[1:]-region[:-1])
    return np.roll(y, len(region)-np.argmin(np.max(score, axis=1))-1, axis=0)


def pulse():
    # Four consecutive natural strokes. Place each recorded peak exactly on
    # the second, preserving the approach to stroke one over the loop seam.
    x = read("Drum")
    clips = []
    for i in range(1, 5):
        start = frames(i)
        index = start + np.argmax(abs(x[start:start+frames(.06)]))
        part = x[index-frames(.09):index+frames(.91)].copy()
        part[:441] *= np.linspace(0, 1, 441)
        part[-441:] *= np.linspace(1, 0, 441)
        clips.append(part)
    return np.roll(np.concatenate(clips), -frames(.09))


def beds():
    yield "ClashPulse", pulse(), -19
    dome = read("CityDome")[frames(.5):]
    dome = sosfilt(butter(2, 34, fs=RATE, btype="highpass", output="sos"), dome)
    yield "CullingAmbience", seam(dome, 30, 3.6), -19
    gate = read("Gate")[frames(.35):]
    gate = sosfilt(butter(2, 72, fs=RATE, btype="highpass", output="sos"), gate)
    yield "BarrierGate", seam(gate, 6, 2.6), -19
    # Strongly correlated repeat in the recorded breakbeat at 104.8275 s.
    yield "CullingTheme", seam(read("Theme", stereo=True), 104.8275, 1.38), -15.5


def loops():
    summary = {}
    for name, x, rms in beds():
        x *= min(.67/peak(x), 10**(rms/20)/np.sqrt(np.mean(x*x)))
        y, stats = write(name, x)
        stats["seamDelta"] = round(float(np.max(abs(y[-1]-y[0]))), 7)
        if name == "ClashPulse":
            stats["beats"] = [i+np.argmax(abs(y[i*RATE:i*RATE+4410]))/RATE for i in range(4)]
            assert stats["beats"] == [0, 1, 2, 3]
        assert stats["seamDelta"] < .025, stats
        summary[name] = stats
        print(name, stats, flush=True)
    (ROOT / "loops.json").write_text(json.dumps(summary, indent=2) + "\n")


# Recorded takes selected by ear. These ranges are independent from the
# delivery regions: first remove the gaps on each reel, then mix the stems.
CUTS = {
    "Casino": dict(heels=(.013,.24), step=(.27,.505), brass=(2.019,2.82), reel=(4.025,5.60),
                   lever=(7.02,7.67), tumbler=(9.99,11.74), gold=(12.024,12.44),
                   slide=(13.992,14.93), bells=(15.993,17.61)),
    "Court": dict(foot=(1.999,3.77), scale=(4.094,5.88), roller=(6.016,7.94),
                  organ=(7.999,9.943), court=(9.991,10.99), page=(11.13,11.90),
                  wax=(11.993,12.47), deepBell=(15.997,18.53)),
    "Storm": dict(bolt=(.091,1.24), climb=(2.55,4.06), volts=(4.01,5.972),
                  thunder=(6.022,7.96), overload=(7.975,9.99), copper=(12.23,13),
                  field=(13.998,15.94)),
    "Contest": dict(tick=(.075,.251), win=(1.988,3.905), buzzer=(4.02,5.55),
                    swipe=(6.003,6.18), card=(8.001,8.17), glow=(9.998,11.93),
                    wood=(12.001,12.28), clapper=(14,14.21), gate=(16,17.04),
                    swell=(18.16,19.998)),
    "Impact": dict(jab=(.015,.228), jab1=(2,2.22), jab2=(4,4.22), jab3=(6,6.22),
                   jab4=(8,8.22), dome=(9.992,11.29), die=(14.006,14.37),
                   glassRun=(16.69,18.66), ratchet=(18.08,19.99)),
    "Elements": dict(rumble=(.04,1.95), lava=(1.993,3.60), jet=(3.91,4.31),
                     gas=(4.38,5.76), skitter=(6.02,7.87), slabs=(7.994,9.99),
                     scrape=(12.04,12.856), drop=(12.864,13.55), dry=(14,14.36),
                     line=(15.013,15.26), snap=(16,16.23), gulp=(17.993,19.79)),
    "Machine": dict(gears=(.079,.78), power=(2.004,3.94), cannon=(3.996,5.91),
                    wires=(6,7.69), clamp=(10.368,10.914), fist=(12.003,12.92),
                    joints=(14.068,15.21), toy=(16.065,17.83)),
    "Texture": dict(sleeve=(.377,.998), robe=(2.132,3.798), chalk=(4,5.88),
                    zap=(6.018,6.397), arc=(8.383,9.21), hiss=(10.031,11.316),
                    static=(12.002,13.949), pluck=(15.99,16.34), buzz=(18.02,19.99)),
    "Foley": dict(pip=(9.994,10.21), down=(11.99,12.71), steam=(14.014,15.35)),
}


@cache
def mono(name):
    if name == "Foley":
        x, sr = sf.read(ROOT.parent / "shibuya/source/Foley.wav")
        assert sr == 48000
        return resample_poly(x.mean(axis=1), 147, 160)
    return read(name)


@cache
def clip(key, speed, lo, hi):
    if key.startswith("w."):
        return render_school.clip(key[2:], speed, (lo, hi))
    if key.startswith("d."):
        return render_dice_raid.excerpt(key[2:], speed, lo, hi)
    reel = next(n for n in CUTS if key in CUTS[n])
    start, finish = CUTS[reel][key]
    x = mono(reel)[frames(start):frames(finish)]
    if speed < 0:
        x = x[::-1]
    x = resample_poly(x, 100, round(100*abs(speed)))
    x = sosfilt(butter(2, (lo, hi), fs=RATE, btype="bandpass", output="sos"), x)
    return x[np.argmax(abs(x) > np.max(abs(x))*.03):]


class Cue:
    def __init__(self, name, target, source=clip):
        self.source = source
        self.name = name
        self.x = np.zeros(frames(target["seconds"]))
        self.rise = target["mainHit"] == "end"
        self.center = len(self.x) - frames(.002) if self.rise else frames(target["mainHit"])
        self.layers = []

    def add(self, key, at=0, gain=1, speed=1, duration=None, *, attack=.0003,
            tail=.04, lo=65, hi=17000, strike=False):
        x = self.source(key, speed, lo, hi)
        offset = frames(at)
        if strike:
            # Slip the recorded attack onto the requested frame. For zero-hit
            # cues this keeps the attack itself and trims away its approach.
            i = int(np.argmax(abs(x[:frames(.15)])))
            offset -= i
            if x[i] < 0:
                x = -x
        trim = max(0, -offset)
        offset = max(0, offset)
        n = min(len(self.x) - offset, frames(duration) if duration else len(x))
        x = x[trim:trim+n].copy()
        assert len(x) > 8, (key, at, self.name)
        if not strike or not trim:
            a = min(frames(attack), len(x)//2)
            x[:a] *= np.linspace(.03, 1, a)
        b = min(frames(tail), len(x)//2)
        x[-b:] *= np.linspace(1, 0, b)
        self.x[offset:offset+len(x)] += gain * x / np.max(abs(x))
        self.layers.append(dict(take=key, at=at, rate=speed))
        return self

    def hit(self, key, *args, **kwargs):
        return self.add(key, self.center/RATE, *args, strike=True, **kwargs)

    def scatter(self, key, times, gain, speeds, length=.2):
        for i, t in enumerate(times):
            self.add(key, t, gain, speeds[i % len(speeds)], length, strike=True)
        return self

    def finish(self):
        x = self.x
        target = self.center
        position = np.arange(len(x))
        distance = abs(position-target)
        if self.rise:
            # Smooth the level of the underlying recording before the build.
            rms = np.sqrt(np.maximum(1e-10,uniform_filter1d(x*x, frames(.110))))
            x = x / np.maximum(.08*np.max(rms), rms)
            x = np.tanh(.58*x) * np.linspace(.085, 1, len(x))**1.35
            x[-frames(.0017):] *= np.linspace(1, 0, frames(.0017))
        else:
            x *= .74 + .26*np.exp(-(distance/frames(.036))**2)
            x = np.tanh(x*1.8/np.max(abs(x)))
        # Restrict overshoots outside the strike with a look-ahead envelope.
        # The target stays a real recorded peak and the tails retain dynamics.
        width = frames(.008)
        lo, hi = max(0, target-width), min(len(x),target+width)
        anchor = int(lo + np.argmax(abs(x[lo:hi])))
        if target == 0:
            anchor = 0
        d = abs(position - anchor)
        x *= 1 + .18*np.exp(-(d/frames(.001))**2)
        ceiling = abs(x[anchor])*(.80+.21*np.exp(-(d/frames(.003))**2))
        envelope = maximum_filter1d(abs(x), size=frames(.017))
        x *= np.minimum(1, ceiling/np.maximum(1e-8, envelope))
        if target != anchor:
            # Sample-align the last few milliseconds of the selected peak.
            left = max(0, target-frames(.032))
            right = min(len(x)-1, target+frames(.032))
            points = np.arange(left, right)
            mapped = np.interp(points, [left,target,right], [left,anchor,right])
            x[points] = np.interp(mapped, position, x)
        assert np.argmax(abs(x)) == target, (self.name,target,np.argmax(abs(x)))
        assert abs(x[:44]).max() > 1e-6, self.name
        # Leave extra headroom on dense repeated attacks. Short clicks and
        # signatures need their full transient to cut through an active wave.
        rms_limit = -18 if self.rise else {
            "L13Lagoon": -21, "L13Shoal": -21, "L13Riptide": -20,
            "S06Eruption": -20, "L12Cannon": -20, "StormSovereignPhase2": -21,
        }.get(self.name)
        gain = .655 / peak(x)
        if rms_limit:
            gain = min(gain,10**(rms_limit/20)/np.sqrt(np.mean(x*x)))
        return x*gain


def bank(name, build):
    layout = regions()[name]
    cues = {k:Cue(k,v) for k,v in layout.items()}
    build(cues)
    guard = np.zeros(GUARD)
    pieces = [guard]
    for k,q in cues.items():
        x = q.finish()
        pcm, item = write(k, x)
        assert np.argmax(abs(pcm)) == q.center, k
        true_index = int(np.argmax(abs(resample_poly(pcm, 4, 1))))
        item.update(samplePeak=q.center, peakSeconds=q.center/RATE,
                    truePeakSeconds=round(true_index/(RATE*4), 7), layers=q.layers)
        layout[k].update(item)
        print(k, round(item["peakSeconds"],4), item["truePeakSeconds"],
              item["peakDbTP"], item["rmsDbFS"], flush=True)
        pieces.extend([pcm,guard])
    y, record = write(name,np.concatenate(pieces))
    for k,row in layout.items():
        a,b = frames(row["start"]),frames(row["finish"])
        assert not y[a-GUARD:a].any() and not y[b:b+GUARD].any()
        assert np.array_equal(y[a:b],sf.read(ROOT/(k+".wav"))[0])
    record.update(regions=layout, guardSeconds=.2)
    (ROOT / (name+".json")).write_text(json.dumps(record, indent=2)+"\n")


def events(q):
    for n, rate in zip(["ScoreUp","ScoreUp2","ScoreUp3"], [.86,1,1.19]):
        q[n].hit("tick",1,rate).hit("toy",.37,1.38*rate)
    q["RoundWon"].add("glow",0,.27,1.4).hit("win",1,1.16,tail=.19).hit("toy",.48,1.41)
    q["RoundLost"].add("swell",0,.23,-1.38,.33).hit("buzzer",1,.93).add("down",.23,.39,.77)
    q["RuleOffer"].add("d.paper",0,.34,1.86,.19).add("d.flip",.009,.39,.91)
    q["RuleOffer"].hit("card",1,.98).hit("d.card",.54,1.07).add("d.card",.49,.61,1.27)
    q["RulePick"].add("sleeve",0,.24,2.05,.13).hit("card",1,1.07).hit("d.flip",.48)
    q["RulePick"].add("glow",.092,.63,1.58,tail=.12)
    q["ClockLow"].hit("wood",1,1.24).hit("die",.65,1.31).hit("toy",.12,1.65,.26)
    q["NextChampion"].add("scale",0,.47,1.1,1.29).add("d.chain",.45,.37,-1.6,.73)
    q["NextChampion"].hit("gate",1,.79).hit("w.taiko",.78,.89,.69).add("d.lock",1.28,.35)

    q["CutWarn"].hit("w.blade",.83,.77).hit("d.blade",.66,.81)
    q["CutWarn"].add("scrape",.025,.42,.86,tail=.018).add("d.ring",.05,.32,1.24,tail=.026)
    q["DieStep"].add("sleeve",0,.28,2.1,.07).hit("die",1,1.05).hit("pip",.42,1.21)
    q["CutHit"].hit("d.blade",1,1.46).add("pip",.178,.73,.95,strike=True)
    q["EmperorOpen"].hit("foot",1,1.18).hit("deepBell",.63,1.51).add("glow",.16,.48,1.49,tail=.17)
    q["ClashStart"].add("w.bell",0,.54,.73).add("d.pull",.03,.36,1.76,.46)
    q["ClashStart"].hit("d.implode",1,1.22).hit("w.drum",.66,1.17,.59).add("field",.58,.29,1.37)
    q["ClashWin"].add("d.glint",0,.21,-2.04,.21).hit("dome",1,.9)
    q["ClashWin"].hit("toy",.64,1.27).add("glow",.24,.48,1.09)
    q["ClashLose"].add("d.pull",0,.45,1.5,.22).hit("court",1,.82).hit("w.taiko",.78,.87,.51)
    q["ClashLose"].add("down",.26,.54,.62).add("buzzer",.46,.38,.77)
    q["PhaseUp"].add("swell",0,.6,1.04).hit("w.taiko",1,.75,.76).hit("court",.52,.91)
    q["PhaseUp"].add("deepBell",.46,.22,.86,tail=.19)
    q["LastSeconds"].hit("clapper",1,.87).hit("heels",.46,.8).hit("wood",.37,.76)
    q["PunchSwing"].add("robe",0,.27,1.85,.15).hit("sleeve",.69,1.63)
    for i,rate in enumerate([1.06,.93,1.16,.85],1):
        punch = q["PunchHit" if i==1 else "PunchHit"+str(i)]
        punch.hit("jab"+str(i),1,rate).hit(["pip","dry","snap","die"][i-1],.43,.91*rate)
        punch.add("jab",.001,.8,.78*rate,.15,lo=96,hi=900)
        punch.add("sleeve",.009,.086,1.53*rate,.15)
    q["BossBreak"].hit("w.split",1,.79).hit("gate",.74,1.17)
    q["BossBreak"].add("d.shatter",.027,.46,1.23,.47).add("glassRun",.15,.4,1.39,tail=.2)
    q["BossBreak"].add("glow",.28,.36,1.77,tail=.18)


def dice(q):
    sky = q["SigS06"]
    sky.add("rumble",0,.6,1.02,1.42).add("d.pull",.12,.43,1.28,.68)
    sky.hit("slabs",1,1.08).hit("d.implode",.76,1.29,.57).hit("d.spear",.73,.87)
    sky.add("lava",.93,.38,.94,tail=.18).add("w.fire",1.21,.47,.91,tail=.26)
    sky.scatter("w.root",[1.2,1.58,1.79,2.14],.24,[1.07,1.25,.95],.3)

    close = q["SigM09"]
    close.scatter("wood",[0,.22,.46],.42,[1.03,.94,.83])
    close.add("robe",.17,.33,1.85,.55).add("sleeve",.58,.49,1.72,.22)
    close.hit("d.blade",1,.91).hit("w.blade",.73,.83).hit("w.iron",.51,1.2)
    close.add("w.clang",.815,.83,.79,tail=.25).add("d.ring",.907,.59,1.12,tail=.24)

    shot = q["SigL12"]
    shot.add("gears",0,.49,1.42,.41).add("power",.19,.39,1.95,.56)
    shot.scatter("zap",[.24,.39,.54],.26,[.83,1,1.21],.13)
    shot.hit("cannon",.87,1.29).hit("fist",.74,.88).hit("w.beam",.73,.97,tail=.26)
    shot.add("d.whip",.9,.67,1.36,strike=True).add("wires",.9,.23,1.39,tail=.21)

    jaws = q["SigL13"]
    jaws.add("w.surge",0,.55,-1.44,.61).add("w.gurgle",.25,.41,1.23,.42)
    jaws.hit("w.chop",1,.68).hit("w.slap",.51,.93).hit("w.trunk",.76,.71)
    jaws.add("w.gulp",.72,.66,.67).add("gulp",.86,.39,.82)
    jaws.add("w.bubbles",.98,.37,.8,tail=.29)

    vents = q["S06Vents"]
    vents.add("rumble",0,.33,1.62,.32).hit("w.root",1,.97).hit("w.rock",.72,1.48,.33)
    vents.add("jet",.202,.71,.85).add("jet",.633,.67,.73).add("w.fire",.23,.27,1.31,tail=.18)
    beetle = q["S06Beetles"]
    beetle.add("skitter",0,.58,1.52,.49).hit("w.sap",.68,1.29).hit("w.pop",1,.89)
    beetle.add("gas",.46,.5,1.46,.21)
    eruption = q["S06Eruption"]
    eruption.add("rumble",0,.33,-1.37,.41).add("gas",.04,.47,-1.55,.35)
    eruption.hit("lava",.65,1.27).hit("w.boom",.88,1.43,.46).add("w.fire",.45,.83,1.19)
    eruption.add("d.roots",.44,.5,.88).add("arc",.602,.23,.74)
    q["S06Crater"].add("slabs",0,.58,.89,1.09).hit("drop",.87,.72).hit("w.rock",.9,1.34)
    q["S06Crater"].add("w.ash",.59,.38,1.53,tail=.18).add("d.seeds",.78,.24,1.4)

    q["M09Mark"].add("chalk",0,.49,1.89,.31).hit("swipe",1,1.16)
    q["M09Ratio"].add("sleeve",0,.39,2,.23).hit("jab3",.64,.71).hit("w.split",1,1.18)
    q["M09Ratio"].add("w.blade",.138,.51,.85)
    q["M09Collapse"].add("w.split",0,.59,1.36,.37).add("chalk",.01,.24,.85,.37)
    q["M09Collapse"].hit("slabs",1,1.22,tail=.12).hit("d.trunk",.89,.7)
    grid = q["M09Grid"]
    grid.add("chalk",0,.51,2.2,.49).scatter("line",[0,.077,.167,.222,.307,.371],.24,[1.31,1.42],.064)
    grid.hit("w.blade",1,1.1).hit("d.blade",.8,1.47).add("d.ring",.468,.37,1.42)

    q["L12Rocket"].add("clamp",0,.54,1.66,.17).add("jet",.091,.53,1.48,.25)
    q["L12Rocket"].hit("fist",1,1.03).hit("d.bars",.45,1.54,.33)
    q["L12Cannon"].add("gears",0,.51,1.64,.23).add("power",.098,.38,1.98,.26)
    q["L12Cannon"].hit("w.beam",1,1.39).hit("gate",.73,1.16).add("cannon",.36,.51,1.07,tail=.2)
    q["L12Strings"].add("wires",0,.42,1.91,.36).add("sleeve",.03,.38,1.83)
    q["L12Strings"].hit("d.whip",1,1.15).hit("pluck",.48,1.36).add("w.creak",.34,.44,1.37)
    q["L12Spare"].add("joints",0,.54,1.55,.59).hit("gears",.74,1.31)
    q["L12Spare"].hit("die",.72,.87).add("toy",.37,.87,1.09,tail=.12)

    q["L13Gnaw"].add("w.wet",0,.48,1.41).hit("snap",.97,.88).hit("w.splat",.62,1.33)
    q["L13Shoal"].add("w.bubbles",0,.45,1.27).add("w.surge",0,.41,1.56,.5)
    q["L13Shoal"].hit("w.wet",1,1.53).scatter("snap",[.326,.459,.544,.648],.37,[1,1.23,1.3])
    q["L13Riptide"].add("w.breaker",0,.48,1.76,.61).hit("w.splash",1,1.15)
    q["L13Riptide"].add("w.surf",.564,.47,-1.42,tail=.14)
    q["L13Lagoon"].add("w.gurgle",0,.43,.98).hit("w.surge",.96,1.12).hit("w.slap",.62,1.18)
    q["L13Lagoon"].add("w.bubbles",.43,.62,.74,tail=.13)


def bosses(q):
    roll = q["BossSpawnHighRoller"]
    roll.add("sleeve",0,.31,1.66,.22).hit("heels",1,.94).hit("jab2",.46,.78)
    roll.add("step",.6,.72,.91,strike=True).add("brass",1.2,.53,1.07,strike=True)
    roll.add("gold",1.35,.28,1.2)
    for name in ("RiseHighRoller","LongRiseHighRoller"):
        r = q[name]
        length = len(r.x)/RATE
        r.add("roller",0,.33,1.21 if length<2 else .61,tail=.001)
        if length > 2:
            r.scatter("lever",[.43,.83,1.20],1,[.88,.98,1.1],.31)
            r.add("reel",1.31,.74,.84,tail=.001)
        else:
            r.add("reel",0,.72,1.05,tail=.001)
        r.add("ratchet",length-1.3,.67,1.30,tail=.001)
        end = length-.004
        r.scatter("line",[end-t for t in (1.16,.88,.67,.49,.36,.255,.17,.10,.046,0)],
                  .52,[.88,.99,1.05,1.17],.079)
    q["CastReelDrop"].hit("d.oak",1,.73).hit("w.drum",.83,1.02,.65)
    q["CastReelDrop"].add("tumbler",.075,.74,1.32,tail=.1)
    rain = q["CastTokenRain"]
    rain.add("d.steel",0,.18,1.71,.37).hit("gold",1,.68).hit("die",.69,.8)
    times = [.275,.45,.63,.72,.85,1.07,1.145]
    rain.scatter("gold",times,.69,[.58,.84,.74,.91]).scatter("step",times,.51,[1.18,1.08,.96])
    rain.add("tumbler",.43,.34,1.44)
    q["CastLuckyDoors"].hit("slide",1,.84).hit("gate",.84,.97)
    q["CastLuckyDoors"].add("d.latch",.44,.62,.93).add("buzz",.3,.35,1.26,tail=.16)
    q["CastJackpotPunch"].hit("jab1",1,.61).hit("fist",.86,.83).hit("w.taiko",.72,1.12,.49)
    q["CastJackpotPunch"].add("jab2",.001,.97,.55,.18,lo=83,hi=850)
    q["CastJackpotPunch"].add("bells",.09,.52,1.06).add("tumbler",.18,.39,1.16)
    q["CastJackpotPunch"].scatter("gold",[.15,.43,.62,.94,1.25],.29,[.9,.72,1.11])
    q["HighRollerPhase2"].add("swell",0,.34,1.93,.81,attack=.55).hit("brass",1,1.28)
    q["HighRollerPhase2"].hit("win",.38,1.28).add("arc",.73,.42,1.11).add("zap",.88,.33)
    dead = q["BossDeathHighRoller"]
    dead.add("reel",0,.58,1.18,.69).add("lever",.53,.78,.76,strike=True)
    dead.add("ratchet",.56,.46,-1.56,1.02).add("tumbler",.76,.29,-1.03,.83)
    dead.hit("court",.92,1.14).hit("slide",.71,.88)

    judge = q["BossSpawnGrandMagistrate"]
    judge.add("robe",0,.48,1.23,1.13).add("scale",.33,.39,.98)
    judge.hit("foot",1,.88).hit("w.rock",.67,1.24,.67).add("d.chain",1.19,.27,.86,tail=.19)
    for name in ("RiseGrandMagistrate","RiseIronDock"):
        r = q[name]
        r.add("organ",0,.74,.59,tail=.002).add("d.pull",.18,.15,.73,tail=.002,hi=1100)
        r.add("field",0,.19,.78,tail=.002)
        if name == "RiseIronDock":
            r.scatter("d.gavel",[.27,.57,.83],.97,[1.11,1.18,1.24],.21)
    scales = q["LongRiseGrandMagistrate"]
    scales.add("w.creak",0,.53,.5).add("w.bow",1.04,.55,.68,tail=.001)
    scales.add("organ",0,.28,.61,tail=.001).add("d.chain",.53,.43,.68,tail=.001)
    scales.scatter("w.iron",[.27,.71,1.17,1.54,1.88,2.19,2.45,2.67,2.84,2.974],
                   .57,[.71,.8,.87,.94],.143)
    q["CastGavelFall"].hit("d.gavel",1,.72).hit("w.rock",.87,1.24,.76)
    q["CastGavelFall"].add("w.ash",.074,.36,1.15).add("d.rocks",.15,.25,1.14)
    q["CastVerdictSeal"].hit("d.stamp",1,.83).hit("wax",.75,1.11)
    q["CastVerdictSeal"].add("steam",0,.45,1.7).scatter("d.stamp",[.34,.714],.76,[.92,1.02],.47)
    q["CastIronDock"].hit("d.bars",1,.89).hit("w.iron",.64,.76)
    q["CastIronDock"].add("d.lock",.38,.61,.89).add("lever",.78,.43,.8)
    q["CastScalesOfLaw"].hit("d.stake",1,.62).hit("deepBell",.82,.79)
    q["CastScalesOfLaw"].add("scale",.069,.38,1.27).add("w.creak",.2,.26,.74)
    q["GrandMagistratePhase2"].add("d.paper",0,.39,1.67).add("d.gavel",.39,.75,.96,strike=True)
    q["GrandMagistratePhase2"].hit("d.gavel",1,.76).hit("court",.59,1.6)
    q["GrandMagistratePhase2"].add("page",.68,.49,1.07).add("d.riffle",.72,.35,1.63)
    dead = q["BossDeathGrandMagistrate"]
    dead.add("robe",0,.45,1.46).add("d.chain",.21,.37,.91,1.27)
    dead.add("foot",.9,.58,1.24,.45,strike=True).hit("d.gavel",1,.85).hit("court",.81,.87)
    dead.add("joints",1.52,.4,1.47)

    q["BossSpawnStormSovereign"].add("bolt",0,.61,1.13).hit("foot",.9,.86).hit("zap",.86,.77)
    q["BossSpawnStormSovereign"].add("static",.31,.43,.97,tail=.21).add("arc",.55,.34,.76)
    q["RiseStormSovereign"].add("climb",0,.7,.92,tail=.001).add("static",0,.53,1.23,tail=.002)
    q["RiseStormSovereign"].add("power",.21,.38,1.52,tail=.001)
    beast = q["LongRiseStormSovereign"]
    beast.add("thunder",0,.66,-.66,tail=.001).add("overload",.56,.77,.76,tail=.001)
    beast.add("climb",1.39,.49,.84,tail=.001).add("static",1.2,.55,.96,tail=.002)
    q["CastSkySpear"].hit("bolt",1,1.15).hit("zap",.64,1.34).add("copper",.043,.44,.79)
    q["CastSkySpear"].add("w.clang",.017,.3,1.11)
    marks = q["CastChargeMarks"]
    marks.hit("pluck",1,.75).hit("zap",.61,1.14)
    marks.scatter("pluck",[.36,.73],.78,[.98,1.23],.43).scatter("zap",[.36,.73],.48,[1.27,1.49])
    marks.add("copper",.77,.29,1.19)
    q["CastStormAnchor"].hit("copper",.87,.61).hit("d.spear",.81,1.09).hit("fist",.71,.87)
    q["CastStormAnchor"].add("field",.085,.61,1.35).add("static",.094,.4,1.38)
    # Convey the pass by changing perspective and Doppler falloff in mono.
    beast = q["CastThunderBeast"]
    beast.hit("bolt",.92,.9).hit("overload",1,1.22).add("overload",.44,.58,.81,hi=3900,tail=.26)
    beast.add("arc",.038,.52,1.55).add("thunder",.11,.41,1.11)
    q["StormSovereignPhase2"].add("overload",0,.69,1.13).hit("bolt",1,.87)
    q["StormSovereignPhase2"].hit("clamp",.57,.69).add("arc",.68,.4,.96)
    q["StormSovereignPhase3"].add("thunder",0,.58,-1.14,.89).add("volts",.25,.32,1.47,.52)
    q["StormSovereignPhase3"].hit("bolt",1,.76).hit("w.boom",.64,1.33,.75).hit("zap",.59,.72)
    q["StormSovereignPhase3"].add("overload",.775,.69,1.21,lo=80,hi=3000,tail=.3)
    q["StormSovereignPhase3"].add("court",.776,.92,1.04,tail=.37)
    q["StormSovereignPhase3"].add("static",.79,.68,1.56,tail=.11)
    dead = q["BossDeathStormSovereign"]
    dead.add("field",0,.41,.97,1.47).add("climb",.16,.38,-.95,1.33)
    dead.scatter("zap",[1.10,1.195,1.295],.89,[1.21,1.02,.81],.086)
    dead.scatter("static",[1.10,1.195,1.295],.64,[1.27,1.03,.83],.073)
    dead.hit("foot",1,1.04).hit("d.trunk",.64,.77)

    q["BossContactHighRoller"].hit("gold",.86,.66).hit("jab",.99,1.14)
    q["BossContactGrandMagistrate"].hit("step",1,.67).hit("w.rock",.62,1.69,.35)
    q["BossContactStormSovereign"].hit("zap",1,.96).hit("arc",.57,1.54,.34)
    q["BossBlockHighRoller"].hit("gold",1,1.16).hit("toy",.22,1.42)
    q["BossBlockGrandMagistrate"].hit("wax",1,.76).hit("w.iron",.7,.87)
    q["BossBlockStormSovereign"].hit("zap",.88,1.34).hit("tick",.63,.84).hit("copper",.44,1.32)
    q["BossBreakHighRoller"].hit("dome",1,1.44).hit("gold",.92,.69).add("tumbler",.097,.48,1.31)
    q["BossBreakGrandMagistrate"].hit("w.split",1,.94).hit("wax",.56,.73).add("d.chain",.096,.52,1.42)
    q["BossBreakStormSovereign"].hit("w.pop",1,1.18).hit("zap",.71,.84).add("hiss",.08,.54,1.23)
    q["VerdictSealDue"].hit("d.gavel",1,1.11).add("pip",.21,.83,.97,strike=True)
    q["ChargeMarksDue"].hit("zap",1,.86).hit("hiss",.48,1.32,.39).add("pip",.24,.87,1.07,strike=True)


def check():
    uploads = json.loads((ROOT / "uploads.json").read_text())
    layout = regions()
    masters = json.loads((ROOT / "loops.json").read_text())
    for title, rows in layout.items():
        masters[title] = json.loads((ROOT / (title + ".json")).read_text())
        pcm, rate = sf.read(ROOT / (title + ".wav"))
        assert rate == RATE and pcm.ndim == 1
        last = 0
        for name, row in rows.items():
            a, b = frames(row["start"]), frames(row["finish"])
            assert a-last == GUARD and not pcm[last:a].any()
            last = b
            path = ROOT / (name + ".wav")
            meta = masters[title]["regions"][name]
            assert digest(path) == meta["sha256"]
            x, sr = sf.read(path)
            assert sr == RATE and len(x) == frames(row["seconds"])
            assert np.array_equal(pcm[a:b], x) and x[:44].any()
            index = np.argmax(abs(x))
            if row["mainHit"] == "end":
                assert index == len(x) - frames(.002)
            else:
                assert index == frames(row["mainHit"])
            assert abs(meta["truePeakSeconds"] - index/RATE) < .0005
        assert len(pcm)-last == GUARD and not pcm[last:].any()
    for title, meta in masters.items():
        path = ROOT / (title + ".wav")
        assert digest(path) == meta["sha256"] == uploads[title]["sha256"]
        x, sr = sf.read(path)
        assert sr == RATE and x.ndim == (2 if title == "CullingTheme" else 1)
        assert peak(x) <= 10 ** (-3/20)
        if title in LOOPS:
            assert len(x) == frames(LOOPS[title])
        if title == "ClashPulse":
            for i in range(4):
                assert np.argmax(abs(x[i*RATE:i*RATE+frames(.5)])) == 0
        if title == "CullingTheme":
            assert 90 <= len(x)/RATE <= 120
        print(title, meta["seconds"], meta["peakDbTP"], uploads[title]["moderation"])


def package():
    import imageio_ffmpeg
    import subprocess
    import tempfile
    import zipfile

    names = [*LOOPS, "CullingTheme", *(n for bank in regions().values() for n in bank)]
    assert len(set(names)) == 88
    encoder = imageio_ffmpeg.get_ffmpeg_exe()
    with tempfile.TemporaryDirectory(dir=ROOT) as scratch:
        for name in names:
            wav = ROOT / (name + ".wav")
            mp3 = Path(scratch) / (name + ".mp3")
            subprocess.run([encoder, "-v", "error", "-n", "-i", str(wav),
                            "-codec:a", "libmp3lame", "-q:a", "2", str(mp3)], check=True)
            data, rate = sf.read(mp3, always_2d=True)
            info = sf.info(wav)
            assert rate == RATE and data.shape == (info.frames, info.channels)
        for suffix, base in (("wav", ROOT), ("mp3", Path(scratch))):
            archive = ROOT / ("Culling" + suffix.upper() + ".zip")
            with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=4) as out:
                for name in names:
                    filename = name + "." + suffix
                    out.write(base / filename, filename)
            with zipfile.ZipFile(archive) as saved:
                assert saved.testzip() is None and len(saved.namelist()) == len(names)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--check", action="store_true")
    cli.add_argument("--package", action="store_true")
    cli.add_argument("--refresh-layout", action="store_true")
    args = cli.parse_args()
    if args.refresh_layout:
        regions(refresh=True)
    if args.check:
        check()
    if args.package:
        package()
    if not any(vars(args).values()):
        loops()
        for title, build in [("CullingEvents",events),("CullingDice",dice),("CullingBosses",bosses)]:
            bank(title,build)
