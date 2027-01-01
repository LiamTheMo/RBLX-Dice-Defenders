"""Measure onsets and tonal centres of the supplied stereo performances."""
from pathlib import Path
import json,sys
import numpy as np
import soundfile as sf
from scipy import signal

root=Path(__file__).resolve().parents[2]/'Assets/SFX/astra/music_live'
notes='C C# D Eb E F F# G Ab A Bb B'.split()
def take(n):
    info=json.loads((root/'takes.json').read_text(encoding='utf-8-sig'))
    x,s=sf.read(root/'takes'/info[n]['file'],dtype='float32',always_2d=True)
    if n=='Raid_Shibuya1':
        y,t=take('ShibuyaReturn')
        assert s==t
        x=np.concatenate((x,y))
    return x,s

def analyse(x,s):
    x=signal.resample_poly(x.mean(1),8000,s)
    f,t,S=signal.stft(x,8000,nperseg=640,noverlap=600)
    flux=np.maximum(0,np.diff(np.abs(S)**.55,axis=1)).mean(0)
    f,u,Z=signal.stft(x,8000,nperseg=4096,noverlap=3552,nfft=8192)
    idx=(f>41)&(f<950)
    freq=f[idx]
    A=abs(Z[idx])**1.5
    A*=((A>np.roll(A,1,0))&(A>np.roll(A,-1,0)))
    A/=np.maximum(A.sum(0),.001)
    note=np.rint(69+12*np.log2(freq/440)).astype(int)%12
    c=np.array([A[note==i].sum(0) for i in range(12)])
    def report(a,b):
        y=flux[int(a*200):int(b*200)]
        y=y-y.mean()
        z=signal.correlate(y,y)[len(y)-1:]
        peaks=signal.find_peaks(z,distance=4)[0]
        peak=sorted([i for i in peaks if 55<i<176],key=lambda i:-z[i])[:3]
        chroma=c[:,(u>=a)&(u<b)].sum(1)
        bass=np.bincount(note[freq<155],A[(freq<155)][:,(u>=a)&(u<b)].sum(1),minlength=12)
        top=lambda q:' '.join(notes[i] for i in np.argsort(-q)[:4])
        print(int(a),[round(12000/i,1) for i in peak],top(chroma),'bass',top(bass))
    report(0,110)
    for a,b in [(7,24),(28,48),(52,65),(73,91)]:report(a,b)
if __name__=='__main__':
    for name in sys.argv[1:]:
        print(name)
        analyse(*(take(name) if name!='old' else sf.read(root.parent.parent/'bgm/worlds_rework/W3_SpiralTown.ogg')))
