"""Edit original recorded cues and four stereo scores for the Secret drops."""
from functools import cache
from pathlib import Path
import json
import zipfile

import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, resample_poly
from render_culling import Cue, clip, frames, peak, seam, RATE, GUARD

ROOT = Path(__file__).resolve().parents[2] / "Assets/SFX/combat/banks/secret_drops"
SCORES = {"Sanguine": 18, "Caldera": 19, "Soulbound": 25.4, "Patchwork": 19.4}
CUES = {
    "SecretDice": {
        "SigS07": (2.4, .89), "S07Sew": (.9, .1), "S07Stitch": (.6, .27),
        "S07Fist": (1, .22), "S07Crown": (.8, .5), "S07Masterpiece": (1.7, .88),
        "S07Spools": (1.4, .2), "L04Whistle": (1.9, .65), "M01Wail": (1.8, .2),
        "L01Devour": (1.2, .15), "R16Forfeit": (1.2, .1), "E11Reshape": (.9, .4),
        "E10Litter": (.8, .25),
    },
    "RaidTasks": {
        "TaskReels": (1.2, .3), "DrumLit": (.4, .02), "TaskLaws": (1.2, .4),
        "LawKept": (.6, .05), "LawBroken": (.8, .05), "TaskCircuit": (1.2, .3),
        "CircuitLink": (.35, 0), "SovereignStep": (.5, .05), "ThrownBack": (1.4, .1),
        "RevealToken": (.45, 0), "RewardCollectToken": (.18, 0), "MarketBuy": (.7, .05),
        "MarketSoldOut": (.35, .03),
    },
}
CUTS = {
    "Needles": dict(rip=(.08,1.25), slap=(2,2.65), stitch=(4,4.36), tension=(6.05,6.86),
                    soft=(8,8.63), needles=(10.04,11.48), flock=(11.95,13.8), spool=(16.03,17.93)),
    "Rail": dict(whistle=(.02,.92), rail=(1.85,4.9), wing=(5.01,6.5), bite=(7.98,8.21), crack=(10,10.28)),
    "Clay": dict(clay=(.08,1.84), paws=(2.01,2.4), growl=(2.56,3.81), shade=(4,4.88),
                 chimes=(6.03,7.2), musicbox=(8,9.93)),
    "Arena": dict(drums=(.04,2.24), sting=(3.02,3.99), paper=(4.14,4.93), rap=(5,5.75),
                  stamp=(7,7.76), chain=(9,9.72), rods=(11,11.9), electric=(12.01,14.01),
                  stepstone=(15,15.57), blast=(17,17.82), drag=(18,19.83)),
    "Trade": dict(token=(.02,.53), metal=(2.45,2.88), till=(4,4.87), rubber=(6.12,6.65),
                  windbell=(7.96,9.77), flutter=(10,11.94)),
    "SetPieces": dict(sword=(.1,1.12), wall=(2.01,3.16), gateSlide=(4,5.85), flame=(6,7.9),
                      arrow=(8,9.05), erupt=(10,11.71), staticArc=(12,13.88), fabric=(14,15.86),
                      creak=(16,17.92), needle=(18.65,19.48), bell=(19.96,21.65), dust=(21.91,23.64)),
    "Timbres": dict(pipes=(0,3.05), temple=(3.1,5.94), taiko=(6,8.76), brassBass=(9.02,11.82),
                    synth=(12,14.95), warm=(15,17.89), broken=(18,20.96), box=(21,23.75)),
}


@cache
def take(name):
    x, rate = sf.read(ROOT / "source" / (name + ".wav"))
    assert rate == 48000 and x.ndim == 2
    return resample_poly(x, 147, 160, axis=0)


@cache
def recording(key, speed=1, lo=65, hi=17000):
    if key.startswith("old."):
        return clip(key[4:], speed, lo, hi)
    reel = next(name for name in CUTS if key in CUTS[name])
    a, b = CUTS[reel][key]
    x = take(reel)[frames(a):frames(b)].mean(axis=1)
    if speed < 0:
        x = x[::-1]
    x = resample_poly(x, 100, round(abs(speed)*100))
    x = sosfilt(butter(2, (lo, hi), fs=RATE, btype="bandpass", output="sos"), x)
    return x[np.argmax(abs(x) > np.max(abs(x))*.03):]


def dice(q):
    c = q["SigS07"]
    c.add("fabric",0,.27,1.2,.35).add("rip",.34,.91,1.14,.5,strike=True)
    c.add("crack",.34,.81,.8,.17,strike=True).add("fabric",.34,.5,1.3,.56,strike=True)
    c.add("flock",.4,.23,.8,.8).add("creak",.54,.22,1.45,.5)
    c.hit("slap",1,.8).hit("soft",.69,.65,hi=1200).add("slap",1.04,.49,1.1)
    c.add("tension",1.34,.38,.74).add("stitch",1.64,.38).add("box",1.7,.2,1.5)
    c = q["S07Sew"]
    c.add("fabric",0,.15,1.85,.15).hit("stitch",1,1.05).hit("needle",.6,1.5)
    c.scatter("stitch",[.19,.28,.37],.46,[1.15,1.33,1.46],.105)
    c.add("tension",.34,.4,1.4).add("box",.49,.32,1.8)
    q["S07Stitch"].add("old.wires",0,.64,2.1,.29).hit("tension",1,1.37).hit("stitch",.56,1.2)
    q["S07Fist"].add("old.slabs",0,.35,1.2,.33).hit("soft",1,.75).hit("slap",.55,.68).add("creak",.25,.31,1.8)
    q["S07Crown"].add("needles",0,.38,1.9).scatter("stitch",[.11,.22,.33],.32,[1.4,1.6,1.8],.12).hit("needle",1,1.2).hit("old.pluck",.52,1.6)
    q["S07Masterpiece"].add("flock",0,.42,1.6,.93).add("fabric",.08,.24,-1.3,.7).hit("tension",1,.78).hit("rip",.7,1.3).add("box",1,.24,1.7)
    q["S07Spools"].add("old.joints",0,.25,1.6,.36).hit("stitch",1,.74).hit("old.wood",.69,.7).scatter("stitch",[.35,.48,.64],.55,[.8,.82,.96]).add("spool",.28,.32,1.6)
    c = q["L04Whistle"]
    c.add("whistle",0,.52,1,.77).add("whistle",0,.34,.75,.76).add("rail",.2,.63,1.18)
    c.hit("old.copper",1,.73).hit("old.slabs",.65,1.4,.62).add("old.gears",.81,.27,.82)
    q["M01Wail"].add("wing",0,.42,1.25,.56).hit("old.sleeve",1,.7).hit("sword",.89,.76).add("old.wires",.21,.26,.9,1.24,tail=.58)
    q["L01Devour"].add("bite",0,.32,1.34).hit("crack",1,.74).hit("old.die",.74,.88).add("old.gulp",.27,.48,1.95,.55).add("old.slabs",.77,.59,1.3)
    q["R16Forfeit"].add("old.die",0,.3,1.4,.13).hit("crack",1,1.4).add("dust",.15,.34,1.75).add("chimes",.24,.32,1.2).add("bell",.58,.29,1.85)
    q["E11Reshape"].add("clay",0,.54,1.45,.83).hit("old.gulp",1,2.4,.2).hit("old.die",.46,1.65,.18)
    q["E10Litter"].add("shade",0,.23,1.6).hit("paws",1,1.35).add("paws",.33,.51,1.57).add("growl",.37,.39,1.6)


def tasks(q):
    q["TaskReels"].add("drums",0,.38,1.6).hit("old.reel",1,1.4).add("sting",.41,.44,1.25)
    q["DrumLit"].add("old.tumbler",0,.15,1.45,.1).hit("old.wood",1,1.25).hit("old.lever",.64,1.3).add("bell",.065,.37,1.52)
    q["TaskLaws"].add("paper",0,.42,1.14).add("old.page",0,.31,1.2).hit("rap",1,.79).hit("old.wood",.53,.61)
    q["LawKept"].add("paper",0,.22,1.45,.16).hit("stamp",1,.81).add("old.deepBell",.09,.49,1.16)
    q["LawBroken"].add("old.page",0,.27,1.2,.14).hit("rap",1,.71).hit("crack",.62,1.12).add("chain",.12,.52,1.4).add("old.pip",.36,.55,1)
    q["TaskCircuit"].add("old.field",0,.23,1.25).hit("rods",1,.87).add("rods",.41,.51,1.24).add("electric",.36,.48,1.52)
    q["CircuitLink"].hit("old.zap",1,1.57).hit("old.pluck",.55,1.29).add("electric",.04,.31,2.4)
    q["SovereignStep"].add("old.sleeve",0,.18,1.56,.15).hit("stepstone",1,.73).hit("old.foot",.61,.78,.38).add("old.zap",.1,.28,1.51)
    q["ThrownBack"].add("old.arc",0,.29,1.85,.2).hit("blast",1,.78).hit("old.bolt",.74,.8).add("drag",.22,.54,1.33).add("old.scrape",.29,.39,.8).add("old.rumble",.12,.42,1.48,lo=85)
    q["RevealToken"].hit("token",1,.75).hit("old.wood",.64,.96).add("old.deepBell",.06,.35,1.3)
    q["RewardCollectToken"].hit("metal",1,.89,hi=8200).hit("old.gold",.3,1.17,hi=6200)
    q["MarketBuy"].add("old.scrape",0,.19,2,.27).hit("till",1,1.3).scatter("old.gold",[.08,.14,.21],.38,[.9,1.17,1.33],.12).add("bell",.24,.52,1.8)
    q["MarketSoldOut"].add("paper",0,.24,2.5,.12).hit("rubber",1,1.23).hit("old.wax",.42,.91)


def write(name, x):
    path = ROOT / (name + ".wav")
    sf.write(path,x,RATE,subtype="PCM_16")
    pcm, rate = sf.read(path)
    assert rate == RATE and pcm.shape == x.shape and peak(pcm) <= 10**(-3/20)
    assert np.max(abs(pcm[:44])) > 0, name
    return pcm


def effects(bank, mix):
    cues = {key: Cue(key,dict(seconds=d, mainHit=t), recording) for key,(d,t) in CUES[bank].items()}
    mix(cues)
    guard = np.zeros(GUARD)
    pieces, layout = [], {}
    pos = 0
    for name, cue in cues.items():
        x = cue.finish()
        if name == "SigS07":
            first = frames(.34)
            width = frames(.02)
            window = x[first-width:first+width]
            window *= 1 + (.94*abs(x[cue.center])/abs(x[first])-1)*np.hanning(len(window))
            x *= .655/peak(x)
        pcm = write(name, x)
        assert np.argmax(abs(pcm)) == cue.center, name
        if name == "SigS07":
            # Match the first tear to the hand slap's peak without re-triggering the cue.
            assert np.argmax(abs(pcm[frames(.33):frames(.35)])) == frames(.01)
        layout[name] = dict(start=pos/RATE,finish=(pos+len(pcm))/RATE,hit=cue.center/RATE)
        pieces.extend([pcm,guard])
        pos += len(pcm)+GUARD
    write(bank,np.concatenate(pieces[:-1]))
    return layout

# The stereo recordings carry the harmony. Cue points are edits of the
# recorded instruments and set pieces, with brief dips for the live attacks.
def score(name, envelope, hits, accents):
    length = SCORES[name]
    x = take(name).copy()
    assert len(x) == frames(length)
    time = np.arange(len(x))/RATE
    x /= np.max(abs(x))
    x *= np.interp(time, *zip(*envelope))[:,None]
    for key, at, level, speed, duration, pan in accents:
        layer = recording(key, speed).copy()[:frames(duration)]
        layer *= level/np.max(abs(layer))
        layer[:frames(.005)] *= np.linspace(0,1,frames(.005))
        fade = min(frames(.24),len(layer)//3)
        layer[-fade:] *= np.linspace(1,0,fade)
        start = frames(at)
        x[start:start+len(layer)] += layer[:,None]*np.array([1-pan,1+pan])
    for at in hits:
        x *= (1-.40*np.exp(-((time-at)/.19)**2))[:,None]
    # Bring the room in at frame zero even on quiet openings.
    room = take("Awning")[frames(2):frames(3)]
    room = room/np.max(abs(room)) * .012
    room *= np.linspace(1,0,len(room))[:,None]
    x[:len(room)] += room
    x[-frames(.46):] *= np.linspace(1,0,frames(.46))[:,None]
    x = sosfilt(butter(2, 56, fs=RATE, btype="highpass", output="sos"), x, axis=0)
    write("DropScore"+name, x * (.65 / peak(x)))


def scores():
    score("Sanguine", [(0,.23),(.54,.32),(.6,.6),(4.2,.62),(6.1,.74),(6.2,1),(8.3,.82),
                       (10.19,.65),(10.22,0),(11.5,0),(13.35,.43),(13.4,.84),(15,.75),(18,.01)],
          [2.4,4.3,8.3,10.2,11.5,13.4],
          [("pipes",.55,.27,.91,2.7,0),("sword",2.4,.15,1.6,.65,-.45),("sword",2.53,.1,1.84,.58,.47),
           ("old.sleeve",4.19,.13,.8,.58,-.2),("wall",6.2,.2,.78,1.45,.27),
           ("pipes",6.2,.33,.83,3.55,0),("sword",8.3,.17,1.2,.56,-.5),("sword",8.78,.12,1.6,.5,.43),
           ("dust",10.2,.06,.96,1.25,0),("pipes",11.5,.08,-1.1,1.8,0),("pipes",13.4,.22,1,3,0)])
    score("Caldera", [(0,.36),(.55,.65),(2.9,.6),(5,.62),(7.4,.62),(8.86,.8),(8.9,1),
                      (10.77,.8),(10.87,.09),(12.2,.14),(14.16,.38),(14.2,.85),(17,.5),(19,.02)],
          [2.9,5,7.4,10.8,12.2,14.2],
          [("old.lava",0,.12,.83,2,.25),("temple",.55,.29,.94,2.24,-.15),
           ("sword",2.9,.21,1.72,.48,-.45),("gateSlide",2.98,.17,.87,1.74,.31),
           ("flame",5,.14,.82,2.33,.15),("arrow",7.4,.22,1.12,.78,-.23),
           ("taiko",8.9,.48,.94,1.86,-.12),("erupt",8.9,.32,.72,2,.24),
           ("old.lava",10.8,.16,.72,2.15,.35),("temple",12.2,.08,-1.43,1.97,0),
           ("temple",14.2,.29,1,2.7,0),("taiko",14.2,.2,1.1,2.3,-.13)])
    score("Soulbound", [(0,.21),(.55,.72),(4.68,.65),(4.8,.38),(8.9,.24),(9.05,.62),
                        (13.39,.64),(13.4,1),(15.76,.9),(15.86,.012),(17.25,.01),(17.38,0),
                        (18.6,0),(20.55,.1),(20.6,.76),(23,.63),(25.4,.01)],
          [4.8,9.05,13.4,17.3,18.6,20.6],
          [("brassBass",.55,.23,1,2.78,-.2),("pipes",4.8,.29,1,2.98,0),("rap",4.8,.16,.77,.6,0),
           ("synth",9.05,.34,1,2.86,.16),("staticArc",9.17,.13,1,1.67,-.37),
           ("brassBass",13.4,.22,1.12,2.23,-.23),("pipes",13.4,.23,1.12,2.3,0),
           ("synth",13.4,.24,1.12,2.3,.25),("warm",18.6,.18,1,2.9,0),
           ("bell",20.6,.18,1.38,1.26,-.32),("warm",20.6,.28,1.15,2.4,0)])
    score("Patchwork", [(0,.32),(.55,.78),(2.85,.68),(5,.61),(7.2,.85),(9.55,.54),(9.6,.025),
                        (11.1,.06),(12.6,.42),(14.55,.52),(14.6,.93),(17,.66),(19.4,.01)],
          [2.85,5,7.2,9.6,11.1,12.6,14.6],
          [("creak",0,.07,1.45,.61,.23),("broken",.55,.25,1,2.4,-.21),
           ("broken",2.85,.22,.87,1.97,.17),("wall",5,.23,1.5,.72,.17),("creak",5,.13,1,.94,-.36),
           ("fabric",7.2,.16,1.14,1.46,-.19),("broken",7.2,.27,1.45,1.9,.32),
           ("box",9.6,.04,1.31,1.44,.23),("rip",11.1,.13,.92,1.16,0),
           ("needle",12.6,.19,1.34,.55,-.46),("needle",12.77,.16,1.56,.47,.45),
           ("stitch",13.06,.26,1.3,.2,-.32),("stitch",13.21,.25,1.43,.2,.34),
           ("tension",13.49,.12,1,.67,0),("box",14.6,.3,1,2.72,0)])


def market():
    x = take("Stall").mean(axis=1)
    wind = take("Awning").mean(axis=1)
    x = x/np.max(abs(x))*.33 + np.tile(wind,2)[:len(x)]/np.max(abs(wind))*.46
    for key, at, speed, gain in [("flutter",1.6,1,.14),("creak",4.2,.68,.12),
                               ("windbell",7.4,1.2,.19),("flutter",11.1,.73,.13),
                               ("creak",14,.94,.11),("windbell",17.2,.94,.13)]:
        layer = recording(key,speed).copy()
        layer *= gain/np.max(abs(layer))
        layer *= np.interp(np.arange(len(layer))/RATE,[0,.18,len(layer)/RATE-.26,len(layer)/RATE],[0,1,1,0])
        start = frames(at)
        x[start:start+len(layer)] += layer
    x = seam(x,20,1.88)
    write("MarketStall", x * (.45/peak(x)))


def package():
    names = ["DropScore"+k for k in SCORES]+[k for bank in CUES.values() for k in bank]+["MarketStall"]
    assert len(names) == 31
    with zipfile.ZipFile(ROOT/"SecretDropsWAV.zip", "w", zipfile.ZIP_DEFLATED) as archive:
        for name in names:
            path = ROOT/(name+".wav")
            archive.write(path,path.name)
    with zipfile.ZipFile(ROOT/"SecretDropsWAV.zip") as archive:
        assert archive.testzip() is None and len(archive.namelist())==31


if __name__ == "__main__":
    scores()
    market()
    regions = {"SecretDice":effects("SecretDice",dice),"RaidTasks":effects("RaidTasks",tasks)}
    (ROOT/"regions.json").write_text(json.dumps(regions,indent=2)+"\n")
    package()


