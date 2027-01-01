"""Master the phase/drop audit from the original takes and scene clocks."""
import csv
import json
import sys
from pathlib import Path
from functools import cache

import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, resample_poly
from scipy.ndimage import maximum_filter1d
import render_secret_drops as library
from render_culling import Cue, RATE, frames, peak, seam, measure, digest

PROJECT = Path(__file__).resolve().parents[2]
OUT = PROJECT / "Assets/SFX/combat/banks/phase_drops"
SHEETS = PROJECT / "Assets/Models/Dice/_overhaul_v3/drops_v2/audio"
AUDIT = json.loads((OUT / "audit.json").read_text(encoding="utf8"))
REELS = {
    "Champions": "chitin staff armor sickle hide scales roar growling",
    "ElementsV2": "mana freeze whirl wet feathers seed vacuum coins",
    "HallV2": "hall stakes rubble heart ruby thread hands meteor",
}
CUTS = {key: (reel, i*3) for reel, keys in REELS.items() for i, key in enumerate(keys.split())}
DROPS = [("Sanguine",14908,10308), ("Soulbound",19514,14714),
         ("Caldera",15723,10923), ("Patchwork",16031,11231)]


def read(name):
    x, rate = sf.read(OUT / "source" / (name + ".wav"), always_2d=True)
    return resample_poly(x, RATE, rate, axis=0)


@cache
def source(key, speed=1, lo=65, hi=17000):
    if key not in CUTS:
        prefix = "" if any(key in keys for keys in library.CUTS.values()) else "old."
        return library.recording(prefix+key, speed, lo, hi)
    name, t = CUTS[key]
    x = reel(name)[frames(t):frames(t+2.94)]
    x = resample_poly(x if speed > 0 else x[::-1], 100, round(100*abs(speed)))
    x = sosfilt(butter(2,(lo,hi),fs=RATE,btype="bandpass",output="sos"), x)
    return x[np.argmax(abs(x) > np.max(abs(x))*.025):]


@cache
def reel(name):
    return read(name).mean(axis=1)


def save(name, x):
    path = OUT / (name + ".wav")
    assert np.isfinite(x).all() and abs(x[:44]).max() > 1e-6, name
    sf.write(path, x, RATE, subtype="PCM_16")
    y, rate = sf.read(path)
    stats = measure(y)
    assert rate == RATE and stats["peakDbTP"] <= -3, (name,stats)
    return dict(**stats,sha256=digest(path))


def report(name, data):
    (OUT / (name+".json")).write_text(json.dumps(data,indent=2)+"\n", encoding="utf8")


def loops():
    stats = {}
    for i in (12,21,22,23):
        key = AUDIT[i][0]
        music = i == 12
        x = read("Siege" if music else key+"Bed")
        if not music:
            x = x.mean(axis=1)
        x = sosfilt(butter(2,45,fs=RATE,btype="highpass",output="sos"),x,axis=0)
        y = seam(x,96 if music else 30,3 if music else 2.6)
        if not music:
            # Sparse, local details above the distant continuous air.
            accents = {
                21: [(4,"pluck",1.5), (4.28,"tick",1.7), (14,"chimes",.52), (23,"pluck",1.12)],
                22: [(3,"creak",.77),(9,"page",.7),(9.2,"slide",.69),(17,"creak",1.18),(24,"gateSlide",.8)],
                23: [(6,"temple",.82),(16,"wires",.57),(23,"bell",.71)],
            }
            level = np.std(y)
            for t, take, speed in accents[i]:
                z = source(take,speed,110,2600).copy()
                z *= np.interp(np.arange(len(z)),[0,440,len(z)*.64,len(z)-1],[0,1,1,0])
                y[frames(t):frames(t)+len(z)] += z*level*2.3/abs(z).max()
        stats[key] = save(key,y*.666/peak(y))
        print(key, stats[key]["rmsDbFS"], np.max(abs(y[-1]-y[0])),flush=True)
    report("loops",stats)

# name, lead, strike layers, trailing colour, optional repeated detailing
RECIPES = """
MiniBossSpawn robe foot+hide brass chain:2:.22:.095
BossWaveWarning swell deepBell+taiko brassBass temple:1:0:0
WaveStart sleeve wood+hide bell wood:1:.16:0
WaveClear glow chimes+tick bells gold:3:.18:.087
MergeDenied swipe wood+rubber down wood:1:.123:0
UiError soft court+wood down rubber:1:.14:0
UiEquip swipe die+clamp metal
LevelUp warm bell+glassRun windbell chimes:5:.18:.115
C01Overflow power mana+crack glassRun tick:6:.32:.056
C03Slam whistle meteor+slabs freeze crack:5:.59:.105
C09Flock flutter feathers+wing sleeve paper:4:.088:.066
C12Crush vacuum slabs+mana wet
C13Rain paper card+stamp flutter wax:4:.096:.13
C17Bellow copper deepBell+brassBass rumble wood:3:.09:.089
C19Reversal -ratchet chimes+pluck warm tick:3:0:.039
C20Rain whistle needle+wood tension stitch:6:.074:.082
E01Extract drag wet+shade chimes hiss:2:.27:.19
E03Deepwinter robe freeze+crack steam freeze:3:.33:.197
E04Sky gas jet+erupt flame skitter:4:.31:.088
E05Absolution chain deepBell+rods temple metal:5:.62:.26
E06Ruin windbell sickle+slabs sleeve sword:1:.34:0
E07Throw power arrow+wires sleeve
E08Finale broken pipes+wood glassRun toy:4:.16:.117
E09Quake gears fist+foot rubble jab2:1:.48:0
E10Flood whirl gulp+bite vacuum snap:9:.35:.124
E11Remold wet slap+clay shade rubber:2:.43:.16
E12Calm electric arc+static synth
R01Judgement rap stamp+court brass
R02Jackpot creak coins+gold bells token:8:.75:.109
R04Hellbite chain bite+clamp flame jet:1:.26:0
R05Fog hiss freeze+tick windbell pluck:3:.32:.147
R07Score dry hide+clapper copper taiko:2:.16:.159
R08Rage wood crack+rods flame
R09Ballet fabric slap+swipe sleeve paper:2:.054:.196
R10Omen drag slabs+scrape field clamp:1:1.21:0
R11Finale synth cannon+jab1 buzzer synth:2:.03:.018
R12Ghosts fabric rubber+shade whirl slap:5:.22:.293
R13Comet tension arrow+snap mana
R14Nightfall robe fabric+vacuum hall chimes:3:.86:.32
R15Encore sleeve hands+jab3 swipe sleeve:2:.12:.183
S04Crimsonvow sword ruby+blast bell tick:10:.37:.112
L03Crimson -chimes sickle+mana sleeve
L04Express rail gateSlide+steam whistle metal:5:.02:.091
L05Missiles clamp jet+fist gas snap:4:.32:.092
L06Twin sleeve sickle+swipe shade sickle:1:.21:0
L07Implode vacuum joints+crack mana wood:3:.12:.089
L09Court creak rap+court hall rap:1:.74:0
L10Horizon -rumble field+drag vacuum foot:1:1.84:0
L11Doubletake wires clamp+tick -reel clamp:1:.352:0
L11Directorscut clapper rip+snap sword swipe:2:.3:.17
M01Wyrm wing jet+metal flame
M01Sovereign wing flame+armor bell wing:1:.15:0
M01Reign gas erupt+copper jet flame:3:.04:.084
M01Nightmare -flame deepBell+blast lava
M02Eight sleeve sword+bell windbell swipe:8:0:.056
M02Clear gas flame+arrow bell
M03Rake scrape armor+crack drag scrape:2:.128:.074
M03Cross sleeve sickle+chain scrape armor:1:.21:0
M04Rift power field+dome rumble synth:2:.034:.381
M05Cards paper card+swipe flutter card:4:.1:.069
M05Encore flutter card+musicbox toy
M06Spore clay seed+rubber dust
M06Wildbloom creak seed+snap flutter rubber:5:.36:.088
M07Soulcut swipe sword+line copper
M07Threepart robe rods+wood metal rods:2:.297:.121
M07Reaper chain stakes+metal deepBell
M08Legion shade whirl+swipe hiss wet:4:.089:.087
M08Eye rumble whirl+gulp vacuum heart:1:1.04:0
M09Seventenths sleeve court+crack robe tick:2:.008:.083
S01Armada buzz synth+zap field pluck:4:.07:.091
S01Descent power cannon+rumble down
S02Wide sleeve sword+wood rip
S02Ten arrow swipe+needle bell line:10:0:.044
S02King temple sickle+taiko sword sickle:1:.213:0
S02Twin creak sword+gate sickle sword:1:.088:0
S02Rule gateSlide gate+foot sickle swipe:6:.38:.061
S03Seize armor clamp+chain vacuum
S03Chainbolt chain bolt+snap static
S04Second sleeve sword+mana chimes
S04Swornblades arrow stakes+wood metal sword:5:.17:.081
S05Blades sleeve armor+sword bell sword:1:.147:0
""".strip().splitlines()


def mix_moves():
    cues = {name:Cue(name,dict(seconds=d,mainHit=h),source)
            for name,d,h in AUDIT if h}
    for i, (color, detail) in enumerate([
        ("chitin","buzz"),("staff","flame"),("armor","sword"),
        ("sickle","sleeve"),("hide","jab3"),("scales","chimes")
    ]):
        for j in range(2):
            name, d, t = AUDIT[2*i+j]
            c = cues[name]
            c.add(color,0,.48,1.23-.35*j,t+.2).add("swell",0,.31,1.35,t+.15)
            if j:
                c.add("foot",0,.69,.82,.46).add("taiko",0,.52,.9,.56)
            c.hit(color,1,.89-.13*j).hit("growling" if j else "roar",.86,1.22-.072*i-.14*j)
            c.hit(detail,.66,1.04-.22*j).add(detail,t+.13,.35,.83+.14*j)
            c.scatter(("skitter","wood","metal","swipe","jab","crack")[i],
                      np.linspace(.07,t-.04,3+j*2),.24,[1,1.23,1.45],.12)
    for i,line in enumerate(RECIPES):
        name,lead,hit,tail,*extras = line.split()
        c = cues[name]
        t = c.center/RATE
        speed = (.87,.98,1.09,1.22,.93,1.04,1.16)[i%7]
        c.add(lead.lstrip("-"),0,.48,-speed if lead.startswith("-") else speed,t+.16)
        for n,key in enumerate(hit.split("+")):
            c.hit(key,1-.24*n,speed if not n else .94/speed)
        c.add(tail.lstrip("-"),t+.025,.42,-1 if tail.startswith("-") else speed*.93,tail=.11)
        for extra in extras:
            key,count,at,step = extra.split(":")
            count = int(count)
            speeds = np.linspace(1.6,.89,count) if name in {"E08Finale","C20Rain"} else np.linspace(.92,1.52,count)
            if name=="L06Twin":
                speeds = [speed*1.5]
            if name=="L11Doubletake":
                speeds = [speed]
            c.scatter(key,[float(at)+k*float(step) for k in range(count)],.52,speeds,.23)
    return cues


def banks():
    cues = mix_moves()
    regions = {}
    for bank, rows in [("BossPhases",AUDIT[:12]),("WorldEvents",AUDIT[13:21]),
                       ("TapMoves",AUDIT[24:57]),("EvolutionMoves",AUDIT[57:])]:
        parts = []
        start = 0
        for name, duration, target in rows:
            x = cues[name].finish()
            stats = save(name,x)
            y, rate = sf.read(OUT / (name+".wav"))
            assert abs(abs(y).argmax()-frames(target)) <= 1, name
            regions[name] = dict(bank=bank,start=round(start/RATE,3),
                                 finish=round((start+len(x))/RATE,3),mainHit=target,**stats)
            parts.extend([x,np.zeros(frames(.2))])
            start += len(x)+frames(.2)
        save(bank,np.concatenate(parts))
        print(bank,len(rows),flush=True)
    assert len(regions) == len(cues) == 93
    report("regions",regions)

# Each row is one CSV cue. Time offsets below are milliseconds relative to its
# start, not to the entire movie. Positive pan moves right. Negative rates reverse.
def layer(key, at=0, gain=1, rate=1, length=None, pan=0):
    return key, at, gain, rate, length, pan


def roll(key, offsets, gain=.7, rate=1, end=1.45, length=170, sweep=False):
    for i,t in enumerate(offsets):
        w = i/max(len(offsets)-1,1)
        pan = (2*w-1)*.8 if sweep else (-1)**i*.62
        yield layer(key,t,gain*(1-.17*(i%3)),rate+(end-rate)*w,length,pan)


def tracks():
    a = layer
    return [
        [
            [a("hall",rate=.58),a("sleeve",120,.22,.32),a("pluck",2430,.31,1.52)],
            [*roll("gas",range(0,781,260),1,1.38,.83,240),*roll("skitter",range(0,781,260),.45,1.25,.9,200)],
            [a("scrape",length=130),a("sword",120,1.4),a("foot",120,.96,.9),a("metal",311,.35,1.4,390,.6)],
            [a("tick",rate=1.7),a("pluck",27,.5,1.38)],
            [*roll("sword",range(0,201,40),1,.82,1.67,230,True),a("copper",200,.61,1.4)],
            [a("sleeve",length=170),*roll("stakes",range(150,491,34),1,.84,1.26,150),a("skitter",502,.5)],
            [a("armor",length=225),a("chain",202,.65),a("climb",160,1.4,2.2)],
            [a("swipe",length=60),a("rip",12,1.1,1.6,510,-.56),a("sickle",58,.78,1.44,520,.73)],
            [a("ruby",50,1.35),a("glassRun",0,.62,1.36),a("rubble",170,.82),a("slabs",176,.56,.76)],
            [a("robe",rate=.48),a("thunder",300,.64,.64),a("flutter",680,.51,.76)],
            [*roll("bolt",[0,280,620,1080],1,.96,1.15,190),a("roar",0,.57,1.19,490)],
            [a("swipe",rate=.53),a("rip",200,1,.8),a("sickle",200,.85,.72),a("sword",247,.74,1.6)],
            [a("armor"),a("foot",0,1.2),a("chain",127,.5,1.17)],
            [*roll("heart",[0,380,700,960,1170],1,1,1.3,200),*roll("wood",[0,380,700,960,1170],.5,.92,1.1,83)],
            [*roll("metal",range(0,1080,90),1,.71,1.78,220,True),a("climb",445,.73,1.55)],
            [a("ruby"),a("bell",11,.54,1.12)],
            [*roll("clamp",range(0,240,30)),a("sword",210,.78,1.14)],
            [a("flutter",rate=.54),a("warm",0,.46,.71),a("bell",2600,.46)],
        ], [
            [a("hall",rate=.35),a("buzz",0,.47,.53,None,-.61),a("field",3350,.36,.49,None,.7),a("buzz",6450,.46,.66)],
            [a("robe",length=125),a("heels",100,1.4),a("hide",100,.87),*roll("jet",[110,180,250,320],.37)],
            [a("coins"),*roll("gold",range(0,2100,139),.38,.81,1.21,160)],
            [a("brass"),a("jab2",0,.8),a("coins",35,.74,1.53)],
            [*roll("slabs",[0,82,164],1,.78,1.05,378),a("chain",140,.6),a("paper",280,.52)],
            [a("robe",length=80),a("step",50,1.35,.75),a("glow",70,.47,1.3)],
            [a("sleeve",length=244),a("rap",250,1.2,.81),a("foot",250,.78),a("bells",259,.48,1.24)],
            [*roll("robe",[0,750,1500],.77,.9,.74,1550,True),a("thunder",250,1,.72)],
            [*roll("arc",[0,280,550,820,1090,1360,1630,1900,2180,2450],1,1.19,1.5,149)],
            [a("down",length=330),a("snap",300,1.24),a("bolt",300),a("buzz",310,.64,1.5,300)],
            [a("brassBass"),a("organ",0,.71,.75,None,-.68),a("synth",0,.71,1.5,None,.68),a("climb",660,1.3)],
            [a("gold"),a("court"),a("bolt",0,.87),a("hide",0,.91,.85)],
            [a("heels"),a("wood",60),a("armor",120)],
            [*roll("flame",[0,420,742,1000],.49,.8,1.51,540),*roll("token",[49,460,800,1042]),a("electric",0,.74)],
            [a("mana"),a("chimes",10,.85),a("glassRun",21,.78,1.19)],
            [*roll("tick",[0,100,200,300]),*roll("zap",[250,400],.47)],
            [a("feathers",rate=.66),a("warm",0,.46,.72),a("token",2700,.53,.79)],
        ], [
            [a("lava",rate=.4),a("rumble",0,.83,.38),a("gulp",920,.4,.55),a("skitter",2400,.41,.65)],
            [*roll("jet",[0,80],1,.94,.74,590),a("flame",110,.46)],
            [a("drag",length=140),a("slabs",100),a("wood",100,1.3),a("staff",116,.78,1.6,300),a("hiss",198,.46)],
            [a("gas",rate=-1.77),a("needle",36,.66,1.5)],
            [a("deepBell",rate=-2.9)],
            [a("line",length=40,rate=1.64),a("sword",length=40,rate=2.1)],
            [a("drag"),a("slabs",46,.87,1.37),a("skitter",361,.56)],
            [a("tension",rate=.56),a("flame",0,.66,.89),*roll("creak",[500,1100],.54,1.12,1.51,395),a("power",710,.8)],
            [a("snap"),a("arrow",0,.94),*roll("jet",[20,100],.63,1.43,.78,470,True)],
            [a("rumble",length=222),a("meteor",200,1.28,.86),a("lava",223,.81,.93),a("slabs",231,.82)],
            [*roll("whistle",[0,83,165,420,504,580],.67,2.1,1.51,237),*roll("wet",[210,292,376,614,712,791])],
            [*roll("bolt",[0,312,641],1,.89,1.23,172)],
            [a("foot"),a("chain",70,.76),a("lava",46,.54)],
            [a("climb"),*roll("skitter",[0,330,610,820,990,1120,1210,1280],.66,.63,1.51,218)],
            [a("lava"),a("temple",7,.96,1.12),a("metal",18,.47)],
            [*roll("gas",range(0,500,100),.8,.7,1.52,290,True)],
            [a("flame",rate=.46),a("skitter",510,.43,.5),a("temple",2700,.76)],
        ], [
            [a("creak",rate=.52),a("tension",660,.65,.75),a("joints",2870,.61,.5)],
            [*roll("thread",range(0,1200,200),1,1,1.4,292)],
            [a("sleeve",length=127),a("soft",100,1.42,.74),a("pluck",101,.89,.64),a("down",127,.5)],
            [a("tick"),a("stitch",2,.74)],
            [a("roller",rate=.68),a("wood",41,.63,.59)],
            [*roll("pluck",range(0,304,19),1,.72,1.73,131),a("tension",0,.65)],
            [a("creak",length=75),a("crack",50),*roll("slap",[102,216],1,.7,.78,400),a("skitter",104,.49,1.4,400)],
            [*roll("thread",range(0,2160,360),1,.45,1.8,640),a("wet",0,.61),*roll("stitch",range(1810,2308,77))],
            [a("rip",rate=1.42),a("soft",0,.9,.66),a("hide",0,.53,.7)],
            [a("flutter"),a("paper",558,.57,.86)],
            [a("soft"),a("robe",26,.62,1.47)],
            [*roll("stitch",[0,160,308,445,571,686,790,884,968,1043,1108,1158],1,.83,1.48,97),
             *roll("thread",[0,160,308,445,571,686,790,884,968,1043,1108,1158],.46,1.4,1.92,130)],
            [a("warm"),*roll("soft",[0,48,96,144,192],.47)],
            [a("rip"),a("box",16,.83,1.43),a("glassRun",24,.68,1.43)],
            [*roll("needle",range(0,300,50)),*roll("soft",[100,202],.49)],
            [a("wires",rate=.51),a("fabric",10,.64,.5),a("musicbox",3440,.68,1.49)],
        ]
    ]


def effect(row, layers):
    start, hit, end = [int(row[k+"_ms"]) for k in ("start","hit","end")]
    n = frames(end/1000)-frames(start/1000)
    y = np.zeros((n,2))
    born = row["name"] == "The die is born"
    if born:
        layers += [layer("crack",0,1.65,1,5),layer("hide",0,1.4,.83,350),
                   layer("rumble",0,1.18,.62,250)]
    for i,(key,at,gain,speed,length,pan) in enumerate(layers):
        lo,hi = (42,90) if born and key=="rumble" else (76,16300)
        if row["cue"]=="S06-06":
            lo = 4400
        x = source(key,speed,lo,hi)
        pos = frames(at/1000)
        if row["kind"]!="bed" and hit != end:
            k = np.argmax(abs(x[:frames(.081)]))
            x = x[max(0,k-frames(.005)):] * np.sign(x[k])
        x = x[:min(n-pos,frames(length/1000) if length else n)].copy()
        attack = .005 if row["kind"]=="bed" or hit==end else .003
        feather(x,attack,.125 if len(x)>frames(.4) else .029)
        x *= gain/np.max(abs(x))
        y[pos:pos+len(x)] += x[:,None]*np.sqrt([1-pan,1+pan])
        if not pan and len(x)>1600:
            # Early side reflection, leaving a coherent centre for phones.
            y[pos+646:pos+len(x),i%2] += x[:-646]*.23
    feather(y,.0006,.021)
    if hit==end:
        y *= np.linspace(.14,1,n)[:,None]
    elif row["kind"]!="bed":
        d = np.arange(n)-frames((hit-start)/1000)
        y *= (.72+.28*np.exp(-(d/frames(.017))**2))[:,None]
    # Lift low-detail foley behind the transient for a small speaker mix.
    y = np.tanh(1.37*y/np.max(abs(y)))
    return y * (10**(int(row["peak_db"])/20)/peak(y))



def ramp(n):
    return .5 - .5*np.cos(np.linspace(0,np.pi,n))


def feather(x, attack, tail):
    """Keep edits off peak samples, including very short pitched fragments."""
    a = min(len(x)//3,frames(attack))
    b = min(len(x)//2,frames(tail))
    flat = x.reshape(len(x),-1)
    flat[:a] *= ramp(a)[:,None]
    flat[-b:] *= ramp(b)[::-1,None]


# Original in-game boss recordings. Clip at the recording's own sample rate,
# then retime warning leads to action markers without touching combat playback.
@cache
def bank_audio(bank):
    folder = OUT.parent
    if bank=="RewardReveal":
        folder = PROJECT/"Assets/SFX/rewards"
    elif bank=="CullingBosses":
        folder /= "culling"
    elif bank=="SchoolBosses":
        folder /= "world4"
    else:
        folder /= "boss_v2"
    return sf.read(folder/(bank+".wav"),always_2d=True)


@cache
def regions():
    import re
    path = PROJECT/"src/client/Controllers/Effects/CombatAudioAssets.luau"
    out = {"RevealChargeSecret":("RewardReveal",8.71,9.4),
           "RevealSlamSecret":("RewardReveal",12.7,14.5)}
    pattern = r"^\s*(\w+) = (?:school\(|culling\(banks\.(\w+), |\{ id = banks\.(\w+), start = )([.\d]+), (?:finish = )?([.\d]+)"
    for key,bank,legacy,a,b in re.findall(pattern,path.read_text(encoding="utf8"),re.M):
        out[key]=(bank or legacy or "SchoolBosses",float(a),float(b))
    return out


def boss_mix(scene, i, burst):
    """Print the gameplay layers once. The brief lists exact cast and landing times."""
    import re
    from scipy.signal import resample
    brief = (SHEETS/f"S0{i}_sound_brief.md").read_text(encoding="utf8")
    existing = brief.split("## Already in the game")[1].split("## Mix")[0]
    warnings = {}

    def place(key, ms, level, duration=None, pan=0):
        bank,a,b = regions()[key]
        wav,rate = bank_audio(bank)
        x = wav[round(a*rate):round(b*rate)].mean(axis=1)
        n = frames(duration if duration else b-a)
        x = resample(x,n)
        x = sosfilt(butter(2,(62,10800),fs=RATE,btype="bandpass",output="sos"),x)
        feather(x,.037 if duration else .0035,.062 if duration else .19)
        # Match perceived body, while preserving a little extra crest for strikes.
        x = np.tanh(x / max(.0001, np.std(x)*4))
        start = frames(ms/1000)
        scene[start:start+n] += level*x[:,None]*np.sqrt([1-pan,1+pan])

    # Sound effects accompanying the shot are never scheduled by the live
    # combat allocator. Even a triple strike can keep all three decays.
    for stamp,boss,what in re.findall(r"^\| (\d+) \| (\w+): (.*?) \|",existing,re.M):
        t = int(stamp)
        pan = {"HighRoller":-.36,"StormSovereign":.36}.get(boss,0)
        if boss=="RevealChargeSecret":
            place(boss,t,.133,(burst-140-t)/1000)
        elif boss=="RevealSlamSecret":
            place(boss,t,.255,pan=0)
        elif "entrance" in what:
            place("BossSpawn"+boss,t,.153,pan=pan)
        elif "death" in what:
            place("BossDeath"+boss,t,.107,pan=pan)
        elif "phase" in what:
            place(boss+"Phase3",t,.147)
        elif "wind-up" in what:
            warnings[boss]=t
        else:
            move = what.split(",")[0]
            start = warnings.pop(boss)
            seconds = (t-start)/1000
            factor = .55 if i==5 and seconds>2 else 1
            place(("LongRise" if seconds>2 else "Rise")+boss,start,.132*factor,seconds,pan)
            place("Cast"+move,t,.153*factor,pan=pan)
            place("BossContact"+boss,t,.054*factor,pan=pan)
    assert not warnings and existing.count("Reveal")==2


def space(x, decay, wet):
    """A shared diffuse tail across shots. Never carry it across the blackout."""
    from scipy.signal import oaconvolve
    rng = np.random.default_rng(72)
    n = frames(decay)
    for channel in range(2):
        ir = rng.normal(size=n) * np.exp(-6.7*np.arange(n)/n)
        ir[:frames(.017)] = 0
        ir = sosfilt(butter(2,(290,5950),fs=RATE,btype="bandpass",output="sos"),ir)
        ir /= np.linalg.norm(ir)
        x[:,channel] += wet*oaconvolve(x[:,channel],ir)[:len(x)]
    return x


def master(x, b, music):
    from scipy.ndimage import uniform_filter1d
    hush = b-frames(.14)
    x[hush:b] = 0
    # Compress the continuous mix gently, rather than limiting individual
    # shots as the camera changes. Use a linked stereo envelope.
    for early, part in [(True,x[:hush]),(False,x[b:])]:
        space(part, .82 if music else 1.05, .112 if music else .24)
        part[:] = sosfilt(butter(2,(42,13300 if music else 11300),fs=RATE,btype="bandpass",output="sos"),part,axis=0)
        win = frames(.47 if music else .29)
        level = np.sqrt(np.maximum(1e-8,uniform_filter1d(np.mean(part**2,axis=1),win)))
        target = .121 if music else .080
        scale = np.clip((target/level)**.47,.59,1.84)
        part *= uniform_filter1d(scale,frames(.17))[:,None]
        if early:
            feather(part,.008 if music else .001,.074)
        else:
            feather(part,.003,.30)
            part[frames(1.5):] *= np.linspace(1,.29,len(part)-frames(1.5))[:,None]
        # Slow-release peak control and a short accent at the real reveal.
        part[:] = np.tanh(part*1.55)
        env = maximum_filter1d(abs(part).max(axis=1),size=frames(.19))
        env = uniform_filter1d(env,frames(.145))
        part *= np.minimum(1,.7/np.maximum(env,1e-8))[:,None]
        if early:
            part *= min(target/np.std(part),.544/peak(part))
        else:
            front = frames(.015)
            idx = np.argmax(abs(part[:front]).max(axis=1))
            top = np.max(abs(part[idx]))
            assert top > 0
            sustain = min(1,.77*top/abs(part).max())
            w = np.arange(len(part))
            part *= (sustain+(1-sustain)*np.exp(-(np.maximum(w-idx,0)/frames(.026))**2))[:,None]
            part *= .691/peak(part)
    return x


def scenes():
    stats = {}
    for i,((name,ms,burst),recipes) in enumerate(zip(DROPS,tracks()),4):
        with (SHEETS/f"S0{i}_cue_sheet.csv").open(encoding="utf-8-sig") as f:
            rows = list(csv.DictReader(f))
        assert len(rows)==len(recipes)
        n,b = frames(ms/1000),frames(burst/1000)
        score = read(f"V2S0{i}")[:n]
        # Recut on the strongest nearby musical downbeat, keeping pitch fixed.
        region = score[b-frames(.16):b+frames(.32)]
        k = np.argmax(np.max(abs(region),axis=1))+b-frames(.16)
        release = score[k-frames(.008):].copy()
        score[b:] = 0
        score[b:b+len(release)] = release[:n-b]
        scene = np.zeros_like(score)
        duck = np.ones(n)
        for row,layers in zip(rows,recipes):
            x = effect(row,layers)
            start = frames(int(row["start_ms"])/1000)
            scene[start:start+len(x)] += x
            if int(row["peak_db"]) >= -6:
                hit = frames(int(row["hit_ms"])/1000)
                env = np.interp(np.arange(n)-hit,[-2425,0,4700,11025],[1,.631,.631,1])
                duck = np.minimum(duck,env)
        # Local levelling retains quiet rests, e.g. the organ stop before the heart.
        level = maximum_filter1d(np.max(abs(score),axis=1),size=frames(.6))
        from scipy.ndimage import uniform_filter1d
        score *= (.58/np.maximum(level.max()*.09,uniform_filter1d(level,frames(.27))))[:,None]
        score = np.tanh(score*min(1.64,.149/np.std(score))) * duck[:,None]
        boss_mix(scene, i, burst)
        for bus,x in [("Score",score),("Scene",scene)]:
            key = "Drop"+bus+name
            x = master(x,b,bus=="Score")
            stats[key] = save(key,x)
            peak_ms = np.max(abs(x),axis=1).argmax()*1000/RATE
            assert np.all(x[b-frames(.14):b]==0) and len(x)==n
            print(key,stats[key]["rmsDbFS"],round(peak_ms-burst,2),flush=True)
            assert abs(peak_ms-burst)<17
    report("scenes",stats)

def package():
    """Listen against the supplied pictures without changing the originals."""
    import imageio_ffmpeg
    import subprocess
    import zipfile

    previews = OUT / "previews"
    previews.mkdir(exist_ok=True)
    names = [row[0] for row in AUDIT]
    for i,(name,_,_) in enumerate(DROPS,4):
        files = ["Drop"+kind+name for kind in ("Score","Scene")]
        names.extend(files)
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-nostdin","-loglevel","error","-y",
                        "-i",SHEETS/f"S0{i}_cutscene.mp4","-i",OUT/(files[0]+".wav"),
                        "-i",OUT/(files[1]+".wav"),"-filter_complex",
                        "[1:a]volume=0.45[m];[2:a]volume=0.88[f];[m][f]amix=inputs=2:normalize=0[a]",
                        "-map","0:v:0","-map","[a]","-c:v","copy","-c:a","aac","-b:a","256k",
                        "-movflags","+faststart",previews/(name+".mp4")],check=True)
    assert len(set(names)) == 105
    with zipfile.ZipFile(OUT/"PhaseAndDropAudio.zip","w",zipfile.ZIP_DEFLATED) as z:
        for name in names:
            z.write(OUT/(name+".wav"),name+".wav")
        for name in ("audit","regions","scenes","loops","uploads"):
            z.write(OUT/(name+".json"),name+".json")


if __name__ == "__main__":
    for action in sys.argv[1:]:
        {"loops":loops,"banks":banks, "scenes":scenes,"package":package}[action]()
