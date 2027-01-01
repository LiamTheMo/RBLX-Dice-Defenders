"""Original full-length scores. Run with the same dependencies as render_dungeon_rooms."""
from pathlib import Path
from functools import cache
import sys, json, subprocess, imageio_ffmpeg
import numpy as np
import soundfile as sf
from scipy import signal
import render_combat_banks as dsp
from render_cinematics import seed, place
from render_dungeon_rooms import drum, instrument, loudness
from render_urban_worlds import voice, percussion

ROOT = Path(__file__).resolve().parents[2]/'Assets/SFX/astra'
SR = 44100
# tonic, bpm, bars, front voice, answer, harmonic movements, two four-bar themes.
CHARTS = {
'W1_RiftDungeon':(62,136,56,'horn','bow',[0,-4,-2,-5,0,3,-4,-5],
'0..3.75. 10..8.73. 5.3.20.. -2..._23. 7.710.12.. 15..14.107. 8.735.2. -1..._...'.replace('10','a').replace('12','c').replace('15','f').replace('14','e').replace('-2','y').replace('-1','z')),
'W2_InfiniteRooms':(64,107,40,'pluck','wind',[0,1,0,-5,-2,1,5,0],
'71.0.._5 8..751.. 0..1.57. 5..._..0 1.58..c. d.c.8.75 7..51.0. y..0....'),
'W3_SpiralTown':(57,114,48,'ufo','reed',[0,5,0,-2,3,5,7,-5],
'_37.a_9. 75.3._0. _367.c.a 7.._3.50 c.a.9.7_ _57.a.c. f.ec.a.7 6.5_3.._'),
'W4_CursedSchool':(65,84,32,'bell','wind',[0,-4,-7,-5,0,-4,-2,-5],
'7...1.0. _...5.8. 7..51... 0...._.. c...d.c. 8...7.5. 1..0.y.. 0...._..'),
'Raid_Shibuya':(60,128,48,'bow','horn',[0,0,1,-5,0,6,1,-5],
'0.._107. 6...._.. 1.._108. 7...6... 0.1.6..7 c..d.c76 8.71..0. z..._...'),
'Raid_Culling':(63,172,64,'reed','pulse',[0,3,5,6,7,5,3,-5],
'0_37._a. c.7_3.6. 75.3._0_ 7.6.5.._ a_c.f_ec 7..a.7.6 5.3.0_3. 6..7_...'),
'Battle':(59,148,56,'wind','drive',[0,-2,3,-5,-4,-2,0,-5],
'0.27..5. 3..20.2. 7.a.c..a 7..._... 5.78.a.. c..a.7.5 3.5.2.0. y..z....')
}

@cache
def sample(v,m,ms,k):
    seed(str((v,m,ms,k)))
    if v=='bell':
        t=dsp.clock(ms/1000+.4)
        p=dsp.phase(440*2**((m-69)/12)*(1-.032*t+.004*np.sin(17*t)))
        x=sum(np.sin(p*r)*np.exp(-t*d)/r**.6 for r,d in [(1,2),(1.012,3),(2.64,4),(4.13,6)])
        return dsp.taper(x,.002,.09)
    if v in ('chop','drive','slap','sub','ufo','reed','seal','keys','spiccato'):
        return voice(v,m,ms/1000,k)
    return dsp.normalized(instrument(v,m-62,ms,k))

def compose(name,boss=False,stage=0):
    tonic,bpm,bars,lead,reply,roots,theme=CHARTS[name]
    world=list(CHARTS).index(name)
    if boss:
        bpm+=16
        bars+=8
    beat=60/bpm
    n=round(SR*beat*bars*4)
    mix=np.zeros((n+4*SR,2))
    rng=np.random.default_rng(991+world)
    def play(v,m,at,length,g,pan=0):
        k=int(rng.integers(3))
        if m is None:
            x=percussion(v,k) if world in (2,5) and v in ('kick','snare','crash') else drum(v,k)
        else:
            x=sample(v,tonic+m,round(beat*length*1000),k)
        place(mix,x,max(0,(b*4+at)*beat+rng.uniform(-.004,.004)),g*rng.uniform(.9,1.06),pan)
    def drums(v,beats,g,pan=0):
        for j,at in enumerate(beats):
            play(v,None,at,0,g*(1 if not j else .78),pan)
    for b in range(bars):
        s,i=divmod(b,8)
        last=b>=bars-8
        rest=s==2 and i<6 or last and i==7
        lift=(s>=3 or last or boss) and not rest
        r=roots[(i+(4 if s==2 else 0))%8]
        third=4 if r in (-4,3,1,-2,-5) else 3
        chord=[r,r+7,r+12,r+third+12]
        if i==0:
            drums('dust',[0],.16)
            if world in (3,4,5):play('seal',r-12,0,4,.31,.24)
        if not rest:
            kicks=[[0,1.5,2.75],[0,2.5],[0,.75,2.5,3.25],[0,1.75,3.5],[0,.5,2,3.25],[0,1.75,2.5],[0,2,2.75]][world]
            drums('deep' if world in (0,1,4) else 'kick',kicks,.62)
            drums(['skin','rim','snare','snare','skin','snare','snare'][world],
                  [[1.5,3],[1.5,3.5],[1,3],[2],[1,2.75],[1,3],[1,3]][world],.29,-.15)
            if lift or stage>=2:
                drums('high' if world in (0,1,4) else 'hat',[.5,1.25,2.5,3.75],.112,.42)
            if boss or stage==3:
                drums('kick',[.75,2,3.5],.36)
                drums('snare',[.75,2.75] if i%2 else [3.25],.13,-.35)
            if i in (3,7):
                drums('high' if world!=5 else 'snare',[3,3.25,3.5,3.75],.17,.22)
            if world in (2,5,6):
                drums('hat',np.arange(.25,4,.5),.081,.53)
        if world==2:
            for at,delta in [(0,0),(.76,12),(1.25,10),(1.77,0),(2.5,7),(3.25,12),(3.77,10)][:3 if rest else 7]:
                play('slap',r-24+delta,at,.37 if delta else .68,.44)
            for at in [.51,1.53,2.78,3.53]:
                for j in (third,7,10):play('chop',r+j,at,.21,.14,-.4)
            if lift:play('drive',r-12,2.77,.44,.16,.45)
        else:
            play('sub' if world in (3,5) else 'bass',r-24,0,3.85,.33)
            if not rest:play('pulse',r-24,2.5,1.36,.25)
        if world in (0,1,4,6):
            pat=[0,1,2,0,1,2,3,1] if world!=1 else [0,2,1,3,2,1,0,1]
            for j,k in enumerate(pat):
                if rest and j%3:continue
                at=j*.5
                if world==1:at=[0,.38,.76,1.52,1.9,2.28,3,3.48][j]
                play('pluck' if world==1 else 'spiccato',chord[k]-12,at,.45,.23 if j%3==0 else .147,(-1)**j*.43)
            if world==0:play('pulse',r-12,.75,1.1,.17,.33)
            if world==4 and stage>=2:
                for j in range(8):play('stroke',chord[j%3],.25+j/2,.21,.15,.39)
        if world==3:
            for at,k in [(0,0),(1.5,1),(1.75,2),(3.5,3)]:play('keys',chord[k]-12,at,1.1,.29,-.45)
            if lift:play('drive',r-24,0,1.85,.19,.23)
        if world==4:
            if stage==1:
                play('seal',r-17,2,3,.36,-.48)
            else:
                drums('deep',[.75,1.75,3.75],.47,.18)
                for at in [0,1.75,3]:
                    play('drive',r-24,at,.7,.28,.24)
                    play('horn',r-12,at,.8,.46,-.36)
            if stage==3:
                drums('snare',[.25,.5,1.5,2.25,2.5,3.25],.25)
                play('seal',6,1.5,3,.23,.53)
        if world==5:
            drums('rim',[0,1,2,3],.092,.53)
            for j in range(4):
                play(['glass','horn','drive'][max(0,stage-1)],chord[j]-(12 if stage>1 else 0),j+.5,.38,.21,-.46)
        for k in (0,1,2):
            play('keys' if world in (2,5) else 'bow',chord[k]-12,0,4.12,.102 if k else .13,(k-1)*.65)
        phrase=theme.split()[(i+(4 if s in (1,3) else 0))%8]
        if world==4 and stage==1 and i%2:continue
        for j,c in enumerate(phrase):
            if c in '._':continue
            length=1
            while j+length<len(phrase) and phrase[j+length]=='.':length+=1
            m={'y':-2,'z':-1}.get(c,int(c,16) if c not in 'yz' else 0)
            v=reply if rest or (i%4==3 and world!=3) or s==1 and i<4 else lead
            play(v,m-(12 if v=='drive' else 0),j*.5,length*.49+.06,.39 if v!='pluck' else .52,-.08)
            if lift or stage>=2:play('horn' if world!=1 else 'pluck',m-12,j*.5+.025,length*.5,.2,.28)
            if last and i<7:play('glass',m+12,j*.5+.25,1,.089,-.48)
    x=mix[:n]
    x[:len(mix)-n]+=mix[n:]
    for j in range(2):
        a=np.tile(x[:,j],1)
        for delay,g in [(.071+.016*j,.12),(.75*beat,.128),(1.5*beat,.056)]:
            x[:,j]+=g*np.roll(a,round(delay*SR))
        pad=np.r_[x[-SR:,j],x[:,j]]
        a=dsp.band(pad,38,13900)
        if boss or stage:a-=.43*dsp.band(a,980,4100)
        x[:,j]=a[SR:]
    x-=x.mean(axis=0)
    return x

def master(name,x):
    dest=ROOT/'music'
    dest.mkdir(exist_ok=True)
    path=dest/(name+'.wav')
    x=np.tanh(x*(.22/dsp.rms(x)))
    x-=x.mean(axis=0)
    sf.write(path,x*.69,SR,'PCM_24')
    lu,tp=loudness(path)
    x*=.69*10**(min(-16-lu,-3.65-tp)/20)
    sf.write(path,x,SR,'PCM_24')
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-v','error','-y','-i',str(path),'-c:a','libvorbis','-q:a','5',str(path.with_suffix('.ogg'))],check=True)
    lu,tp=loudness(path)
    decoded,rate=sf.read(path.with_suffix('.ogg'))
    oglu,ogtp=loudness(path.with_suffix('.ogg'))
    stats=dict(seconds=len(x)/SR,lufs=lu,truePeak=tp,encodedPeak=ogtp,encodedLufs=oglu,
        seam=float(abs(x[0]-x[-1]).max()),encodedSeam=float(abs(decoded[0]-decoded[-1]).max()),
        phoneDb=round(float(20*np.log10(dsp.rms(dsp.band(x.mean(axis=1),180,14000))/dsp.rms(x))),2))
    print(name,stats,flush=True)
    assert rate==SR and len(decoded)==len(x) and max(tp,ogtp)<=-3 and stats['encodedSeam']<.1
    path.with_suffix('.json').write_text(json.dumps(stats,indent=2))

if __name__=='__main__':
    for i,name in enumerate(CHARTS):
        for j in ([0,1] if i<4 else [1,2,3] if i<6 else [0]):
            title=('Boss_W'+str(i+1) if i<4 else name+str(j)) if j else name
            if len(sys.argv)>1 and title not in sys.argv:continue
            seed(title)
            master(title,compose(name,i<4 and j==1,j if i>=4 else 0))


