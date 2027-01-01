"""Conform sound to original video timestamps without re-encoding the picture."""
from astra_audio import *
import sys
from functools import lru_cache
music=['W1_RiftDungeon','W2_InfiniteRooms','W3_SpiralTown','W4_CursedSchool']
@lru_cache(4)
def read(path):
    return sf.read(path,always_2d=True,dtype='float32')[0]
class Preview:
    def __init__(self,name,stage):
        self.name=name
        self.path=ROOT/'clips'/(name+'.mp4')
        self.dest=ROOT/'previews'/stage/self.path.name
        self.dest.parent.mkdir(exist_ok=True,parents=True)
        g=imageio_ffmpeg.read_frames(str(self.path))
        self.duration=next(g)['duration']
        g.close()
        self.x=np.zeros((round(self.duration*SR),2),dtype='float32')
        self.index={}
        self.events=[]
        for p in BANK.glob('*.json'):
            for k,r in json.loads(p.read_text()).items():self.index[k]=(p.with_suffix('.wav'),r)
    def bed(self,name,gain=.18,start=0,end=None):
        key = name.removesuffix('_Arc')
        if key == 'Lobby':
            source = ROOT.parent/'bgm/rework/Lobby.ogg'
        elif key == 'W3_SpiralTown':
            source = ROOT.parent/'bgm/worlds_rework/W3_SpiralTown.ogg'
        elif key in ('W1_RiftDungeon','Boss_W1'):
            source = ROOT/'music_live'/(key+'_Charge.ogg')
        else:
            source = ROOT/'music_live'/(key+'_Live.ogg')
        x=read(source)
        a=round(start*SR)
        b=min(len(self.x),round((end or self.duration)*SR))
        if b<=a:return
        piece=self.x[a:b]
        y=np.resize(x,(b,2))[a:b].copy()
        ramp=np.linspace(0,1,min(len(y)//2,round(SR*.25)))[:,None]
        y[:len(ramp)]*=ramp
        y[-len(ramp):]*=ramp[::-1]
        piece+=gain*y
    def cue(self,k,t,i=0,g=1):
        key=k+'_'+str(i+1) if i and k+'_'+str(i+1) in self.index else k
        p,r=self.index[key]
        x=read(p)[round(r['start']*SR):round(r['finish']*SR)]
        d.layer(self.x,x,t,g*r['gain'])
        self.events.append([round(t,5),key,g])
    def save(self):
        self.x[-1323:]*=np.linspace(1,0,1323)[:,None]
        self.x*=min(2,.55/np.max(abs(self.x)))
        subprocess.run([ff,'-v','error','-y','-i',str(self.path),'-f','f32le','-ar',str(SR),'-ac','2','-i','pipe:0','-map','0:v:0','-map','1:a:0','-c:v','copy','-c:a','aac','-b:a','224k','-movflags','faststart',str(self.dest)],input=self.x.tobytes(),check=True)
        self.dest.with_suffix('.json').write_text(json.dumps(sorted(self.events),indent=1))
        print(self.name,len(self.events),flush=True)

def first(name,stage='01'):
    v=Preview(name,stage)
    cue=v.cue
    if name.startswith('map'):
        v.bed(music[int(name[-1])-1])
        if name=='map_world1':cue('BossWaveWarning',12.73)
        elif name=='map_world2':
            for i,t in enumerate([2,33.6]):cue('SummonDie',t,i)
            cue('Defeat',51.75)
        elif name in ('map_world3','map_world4'):cue('Defeat',35.6)
    elif name.startswith('raid'):
        for j in range(3):v.bed(('Raid_Culling' if 'culling' in name else 'Raid_Shibuya')+str(j+1),.19,j*v.duration/3,(j+1)*v.duration/3+.25)
    elif name=='moments':
        v.bed(music[0],.139)
        for i,t in enumerate([1,3.97,6.95,9.92,12.88]):
            cue('MergeSnap',t,i)
            cue('MergeCall',t,i%3)
        for k,t in [('JokerCopy',23.82),('DuoReady',27.1),('DuoMerge',30.12),('CloseCall',41.8)]:cue(k,t)
        for t in [35.78,36.78,37.78,38.78,39.43,40.08,40.73,41.38]:cue('DangerAlert',t,g=.66)
    elif name=='punch':
        v.bed(music[3],.135)
        for i,t in enumerate(np.arange(2.8,9.8,1/6.5)):
            cue('PunchSwing',t,i%4)
            cue('PunchBig' if i%10==9 else 'PunchHit',t+.065,i%5 if i%10!=9 else i//10%3)
    elif name=='bonds_and_die_card':
        v.bed(music[3],.14)
        for i,t in enumerate([1.13,4.97,8.8]):cue('BondLink',t,i)
        for k,t in zip(['Close','Open','Switch','Close'],[12.87,14.85,16.72,18.05]):cue('Popup'+k,t)
    elif name=='coop_menu':
        v.bed('Lobby')
        cue('UiOpen',.96)
        for t in [1.05,5.05,9.05]:cue('CoopSearch',t)
    elif name=='menus':
        v.bed('Lobby')
        for r in sheet('other'):
            if r[4]=='menus.mp4' and r[5]:
                for i,t in enumerate(r[5].split(',')):
                    cue(r[1] if r[1]!='UiPop1' else 'UiPop'+str(i%3+1),float(t),i%3)
    elif name=='rolls':
        cue('LevelUp',51.87)
        for i,(t,m) in enumerate(zip([54.93,56.22,57.39,58.65,60,61.86,63.95,66.86],['Coin','Xp','Gem','Crystal','Token','Item','Item','Die'])):
            rare=['Legendary','Mythic','Secret'][i-5] if i>=5 else ''
            if rare:cue('RevealCharge'+rare,t-[.44,.54,.69][i-5])
            cue('RevealSlam'+(rare or str(i%3+1)),t)
            cue('Reveal'+m,t)
            if i<5:
                for j in range(8):cue('RevealTick',t+.06+j*.047,j%3)
                cue('RevealTotal',t+.46)
            else:cue('RevealStamp',t+.24)
    return v
if __name__=='__main__':
    for n in sys.argv[1:] or ['moments','punch','bonds_and_die_card','coop_menu','menus','rolls','map_world1','map_world2','map_world3','map_world4','raid_culling','raid_shibuya']:
        first(n).save()
