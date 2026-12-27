"""Move the markers in time, leave resonators and pitch curves at concert pitch."""
from astra_boss import *
import astra_preview as player

def build(speed):
    target=Bank('Tempo'+str(speed))
    for rarity in 'SMLERC':
        rows=json.loads((BANK/f'Dice{rarity}.json').read_text())
        for key,r in rows.items():
            if 'beats' not in r:continue
            power={2:1,3:2,4:3}[r['priority']]
            cues=[t/speed for t in r['beats']]
            length=r['finish']-r['start']
            # Keep at least 110 ms of resonance after the last hit, including at 3x.
            dur=max(max(cues)+.11,length/speed,min(length,.24 if power<2 else .4))
            x=design(key,voices[key[:3]],dur,cues,power)
            target.add(f'{key}@{speed}',x,r['gain'],r['priority'],beats=cues,move=r['move'])
    for id,_,_,ability,_,delay,*_ in sheet('bosses'):
        if not delay:continue
        p=profiles[models.get(id,id)].split()
        target.add(f'Warn{ability}@{speed}',warning(ability,p,float(delay)/speed),.184,4)
    target.save()

def review(speed,name):
    v=Preview(name,'speed')
    v.duration/=speed
    v.x=v.x[:round(SR*v.duration)]
    v.dest=v.dest.with_name(f'{name}_{speed}x.mp4')
    dice=name.startswith('dice')
    v.bed('W1_RiftDungeon_Arc' if dice else 'Boss_W2_Arc',.16)
    for row in sheet('dice' if dice else 'bosses'):
        if row[6]!=v.path.name or not row[7]:continue
        t=float(row[7])/speed
        id,_,kind,move=row[:4]
        if dice:
            if kind=='basic attack':
                v.cue(id+'.fire',t)
                v.cue(id+'.hit',t+.12/speed)
            else:
                if kind=='merge ability':
                    v.cue('MergeSnap',t,g=.56)
                    v.cue('MergeCall',t,g=.38)
                v.cue(f'{id}.{move}@{speed}',t)
        elif row[5]:
            v.cue(f'Warn{move}@{speed}',t)
            v.cue('Release'+move,t+float(row[5])/speed)
        else:v.cue(('BossSpawn' if move=='ENTRANCE' else 'BossDeath')+models.get(id,id),t)
    v.x[-882:]*=np.linspace(1,0,882)[:,None]
    v.x*=min(2,.55/np.max(abs(v.x)))
    subprocess.run([ff,'-v','error','-y','-i',str(v.path),'-f','f32le','-ar',str(SR),'-ac','2','-i','pipe:0',
        '-map','0:v','-map','1:a','-vf',f'setpts=(PTS-STARTPTS)/{speed},fps=60','-c:v','libx264','-preset','veryfast',
        '-crf','18','-c:a','aac','-b:a','224k','-movflags','faststart',str(v.dest)],input=v.x.tobytes(),check=True)
    v.dest.with_suffix('.json').write_text(json.dumps(sorted(v.events),indent=1))
    print(v.dest.name,flush=True)
if __name__=='__main__':
    for speed in [2,3]:
        if 'review' not in sys.argv:build(speed)
        for n in ['dice_1_secret','bosses_world2']:review(speed,n)
