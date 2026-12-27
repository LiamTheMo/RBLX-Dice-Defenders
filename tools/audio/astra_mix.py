"""Offline review using the decoded deliverables. Unlabelled combat uses picture transients."""
import astra_preview as player
from astra_shows import *
from scipy.signal import find_peaks
import csv
from PIL import Image
STAGE='05'
@lru_cache(5)
def decoded(path):
    path=path.with_suffix('.ogg')
    return sf.read(path,always_2d=True,dtype='float32')[0]
player.read=decoded

base=Preview.save
def bed(v,k,g=.045):
    for a in range(0,int(v.duration)+1,30):
        v.cue(k,a,g=g/.085)
def save(v):
    if v.name.startswith('dice_'):bed(v,'RiftAmbience',.027)
    if v.name.startswith('bosses_'):bed(v,['RiftAmbience','RoomsAmbience','SpiralAmbience','SchoolAmbience'][int(v.name[12])-1],.029)
    if v.name=='rolls':
        v.bed('Lobby',.12,51.5,54.88)
    base(v)
Preview.save=save
def activity(v):
    # Detect high-contrast attacks in the board area. No gameplay event log is present in map footage.
    stream=imageio_ffmpeg.read_frames(str(v.path),output_params=['-vf','scale=160:98'])
    meta=next(stream)
    prev=None
    intensity=[]
    for data in stream:
        x=np.frombuffer(data,np.uint8).reshape(98,160,3)[20:78,24:-24].astype('float32')
        intensity.append(np.mean(abs(x-prev)) if prev is not None else 0)
        prev=x
    return find_peaks(intensity,distance=7,prominence=3.1,height=6)[0]/meta['fps']
def maps(name,stage=STAGE):
    raid=name.startswith('raid')
    if raid:
        v=Preview(name,stage)
        prefix='Raid_Culling' if name=='raid_culling' else 'Raid_Shibuya'
        starts=[0,7.6,15.6] if name=='raid_culling' else [0,11.2,23.1]
        for j,a in enumerate(starts):
            v.bed(prefix+str(j+1)+('_Arc' if prefix=='Raid_Culling' else ''),.18,a,(starts[j+1]+.25 if j<2 else None))
        if name=='raid_culling':
            bed(v,'CullingAmbience')
            bed(v,'BarrierGate',.018)
            for k,t in [('TaskReels',.52),('NextChampion',7.6),('TaskLaws',9.1),('NextChampion',15.6),('TaskCircuit',17.1)]:v.cue(k,t,g=.68)
        else:
            bed(v,'ShibuyaAmbience')
            bed(v,'MetroHum',.019)
            bed(v,'BurnLoop',.022)
            for t in [9.93,17.94,26.06,31.9,39.2]:
                v.cue('CutWarn',t-1,g=.61)
                v.cue('CutHit',t,g=.75)
            for t in starts[1:]:v.cue('PhaseUp',t)
    else:
        v=first(name,stage)
        bed(v,['RiftAmbience','RoomsAmbience','SpiralAmbience','SchoolAmbience'][int(name[-1])-1],.033)
        if name=='map_world4':bed(v,'SchoolGatePortal',.018)
    if stage==STAGE:
        ids=['C01','C02','R06','M06','L05','C03','S02','R09']
        stop={'map_world2':51.34,'map_world3':35.52,'map_world4':35.5}.get(name,v.duration)
        for j,t in enumerate(activity(v)):
            if t<.13 or t>=stop:continue
            id=ids[j%len(ids)]
            v.cue(id+'.fire',t-.083,j%4)
            v.cue(id+'.hit',t,(j+2)%4)
            if j%7==2:v.cue('EnemyDown',t,j%5,g=.61)
    v.save()
def lobby(stage):
    v=Preview('lobby_evolution_roll',stage)
    v.bed('Lobby',.24,0,21.65)
    v.bed('Lobby',.24,27.36,28.28)
    v.bed('Lobby',.24,34.14)
    v.cue('StationLoop',0,g=.34)
    for j,t in enumerate([2.35,4.05,12.6,15.2]):v.cue('ShrineTwinkle'+str(j%3+1),t,g=.46)
    v.cue('Evolution',21.72)
    v.cue('Evolution',28.46)
    for j,t in enumerate([35.6,38,40,42,44,46,48,50,52,54,56,58,60]):
        v.cue('TraitClick'+str(j%3+1),t)
    v.save()
def run():
    for stage in ['04',STAGE]:
        for n in ['map_world1','map_world2','map_world3','map_world4','raid_shibuya','raid_culling']:maps(n,stage)
        lobby(stage)
    for n in ['moments','punch','bonds_and_die_card','coop_menu','menus']:
        v=first(n,STAGE)
        if n=='moments':
            for t,key in [(1,'R06.nightbloom'),(3.97,'R05.fog'),(6.95,'E08.finale'),(9.92,'L03.reach'),(12.88,'M02.step')]:
                if key in v.index:v.cue(key,t+.19,g=.79)
        if n in ['bonds_and_die_card','punch']:bed(v,'SchoolAmbience',.03)
        if n=='menus':v.cue('MarketStall',0,g=.23)
        v.save()
    for r in 'SMLERC':preview_dice(r,STAGE)
    for i in range(1,5):show(i,STAGE)
    previews(STAGE)
def qc():
    folder=ROOT/'previews'/STAGE
    with (folder/'review.csv').open('w',newline='') as out:
        table=csv.writer(out)
        table.writerow(['clip','s','lufs','truePeak','phoneLoss','events'])
        for p in sorted((ROOT/'clips').glob('*.mp4')):
            q=folder/p.name
            if not q.exists():continue
            a=subprocess.check_output([ff,'-v','error','-i',str(q),'-map','0:a:0','-f','f32le','-ac','1','-ar','44100','-'])
            x=np.frombuffer(a,np.float32)
            phone=db(d.rms(d.band(x,180,14500))/d.rms(x))
            from render_dungeon_rooms import loudness
            lu,tp=loudness(q)
            table.writerow([p.name,round(len(x)/SR,3),lu,tp,phone,len(json.loads(q.with_suffix('.json').read_text()))])
            print(q.name,lu,tp,phone,flush=True)
if __name__=='__main__':
    from astra_dice import preview as preview_dice
    if 'qc' not in sys.argv:run()
    qc()

