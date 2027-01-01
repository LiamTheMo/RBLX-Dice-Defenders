"""Guarded regions, deterministic material synthesis and phone/codec checks."""
import csv, json, re, subprocess, zlib
import numpy as np
import soundfile as sf
import imageio_ffmpeg
from scipy import signal
from astra_score import ROOT, SR, sample
import render_combat_banks as d
from render_cinematics import seed, place

ff=imageio_ffmpeg.get_ffmpeg_exe()
BANK=ROOT/'banks'
BANK.mkdir(exist_ok=True)
def sheet(name):
    with (ROOT/('cues_'+name+'.csv')).open(encoding='utf-8-sig') as f:
        return list(csv.reader(f))[1:]

def db(x):
    return round(float(20*np.log10(max(1e-10,x))),3)

def peak(x):
    return max(abs(signal.resample_poly(x[max(0,i-128):i+SR*3+128],4,1,axis=0)).max()
               for i in range(0,len(x),SR*3))

def check(x):
    mono=x.mean(axis=1) if x.ndim==2 else x
    phone=db(d.rms(d.band(mono,180,15000))/d.rms(x))
    tp=db(peak(x))
    assert np.isfinite(x).all() and tp<=-3 and phone>-18 and abs(x.mean(axis=0)).max()<.00005,(tp,phone,x.mean())
    assert max(abs(mono[:662]))>.0003
    return dict(peak=tp,phone=phone,rms=db(d.rms(x)))

def finish(raw,stereo=False,loop=False):
    if stereo and raw.ndim==1:
        raw=np.column_stack([raw+.23*np.roll(raw,1310),raw+.28*np.roll(raw,1970)])
    filt=signal.butter(2,42,'highpass',fs=SR,output='sos')
    x=signal.sosfilt(filt,np.concatenate([raw[-SR:],raw]) if loop else raw,axis=0)[-len(raw):]
    x=np.tanh(x*(.26/d.rms(x)))
    win=np.ones(len(x)) if loop else d.taper(np.ones(len(x)),.00045,min(len(x)/SR*.17,.074))
    if x.ndim==2:win=win[:,None]
    x*=win
    x-=x.sum(axis=0)*win/win.sum()
    return x*(.526/peak(x))

class Bank:
    def __init__(self,name):
        self.name=name
        self.rows={}
        self.x=[]
        self.offset=0

    def add(self,key,x,gain=.32,priority=2,**extra):
        assert key not in self.rows
        guard=np.zeros((10584,)+x.shape[1:])
        self.offset+=len(guard)
        self.rows[key]=dict(start=self.offset/SR,finish=(self.offset+len(x))/SR,gain=gain,priority=priority,
                            **check(x),**extra)
        self.x.extend([guard,x])
        self.offset+=len(x)

    def save(self,standalone=False):
        x=self.x[1] if standalone else np.concatenate(self.x+[self.x[0]])
        if standalone:
            row=next(iter(self.rows.values()))
            row.update(start=0,finish=len(x)/SR)
        path=BANK/(self.name+'.wav')
        sf.write(path,x,SR,'PCM_24')
        subprocess.run([ff,'-v','error','-y','-i',str(path),'-c:a','libvorbis','-q:a','7',str(path.with_suffix('.ogg'))],check=True)
        y,sr=sf.read(path.with_suffix('.ogg'))
        assert len(y)==len(x) and sr==SR
        for key,r in self.rows.items():
            a,b=round(SR*r['start']),round(SR*r['finish'])
            part=y[a:b]
            r['oggPeak']=db(peak(part))
            r['snr']=db(d.rms(x[a:b])/d.rms(part-x[a:b]))
            assert r['oggPeak']<=-3 and r['snr']>10,(key,r)
            if not standalone:
                assert abs(y[a-8000:a-1200]).max()<.0002
                assert abs(part[:2]).max()<.04 and abs(part[-2:]).max()<.04,(key,part[:2],part[-2:])
            elif r.get('looped'):assert abs(part[0]-part[-1]).max()<.08
        path.with_suffix('.json').write_text(json.dumps(self.rows,indent=2))
        print(self.name,len(self.rows),round(len(x)/SR,2),flush=True)

class Cue:
    def __init__(self,key,duration):
        seed(key)
        self.rng=d.rng
        self.x=np.zeros(round(duration*SR))
        self.duration=duration
        self.flex=self.rng.uniform(.88,1.12)
    def put(self,at,x,g=1):
        d.layer(self.x,d.normalized(x),at,g)
    def strike(self,t,f,tail,m=d.HIDE,g=1,bend=.1):
        self.put(t,d.strike(f*self.rng.uniform(.964,1.036),tail*self.flex,m,bend),g)
    def air(self,t,dur,a,b,g=.45,p=.3):
        self.put(t,d.air(dur,a,b,p),g)
    def glide(self,t,dur,a,b,g=.5,decay=3,rough=.34):
        z=d.clock(dur)
        p=d.phase(np.geomspace(a,b,len(z)))
        self.put(t,d.taper(np.sin(p+rough*np.sin(2*p))*np.exp(-z/dur*decay),.001,.013),g)
    def chord(self,notes,g=.5,step=.062,start=0,kind='glass',dur=.45):
        for i,m in enumerate(notes):
            self.put(start+step*i,sample(kind,62+m,int(dur*1000),int(self.rng.integers(3))),g*(1-.08*i))
    def crush(self,t,f,g=1):
        self.strike(t,f,.085,d.HIDE,g,1.5)
        self.strike(t+.002,f*3,.028,(1,1.38,3.2,5),g*.71,.4)
        self.air(t,.087,3400,290,.48*g,.056)
        self.glide(t,.26,f*1.6,54,.87*g,4,.64)
    def grains(self,t,dur,f,n,m=d.ICE,g=.4):
        for _ in range(n):
            dt=self.rng.random()**1.5
            self.strike(t+dt*dur,f*self.rng.uniform(.58,1.6),self.rng.uniform(.005,.036),m,g*(1-.68*dt))
    def done(self,wide=False):
        if self.duration>.55:
            for at,g in [(.051,.15),(.093,.085),(.162,.06)]:
                d.layer(self.x,self.x.copy(),at,g)
        return finish(self.x,wide)

