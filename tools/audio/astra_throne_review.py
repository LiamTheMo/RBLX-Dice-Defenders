"""Matched loudness and identical pictures and effects for the two arrangements."""
import json
from tempfile import TemporaryDirectory
from pathlib import Path
import subprocess
import numpy as np
import soundfile as sf
from astra_throne import arrangements, ff, root, sr, meter, previews, map_name, boss_name
from astra_preview import Preview


def picture(name, start, seconds):
    v = Preview(name,'05')
    for t, cue, g in json.loads(v.dest.with_suffix('.json').read_text()):
        if start <= t < start+seconds:
            v.cue(cue,t-start,g=g)
    if start:
        v.cue('RiftAmbience',0,g=.34)
    return v.path,v.x[:seconds*sr]


def video(source, dest, audio):
    subprocess.run([ff,'-loglevel','error','-y','-stream_loop','-1','-i',str(source),'-f','f32le',
        '-ar',str(sr),'-ac','2','-i','pipe:0','-map','0:v:0','-map','1:a:0','-c:v','copy',
        '-shortest','-c:a','aac','-b:a','256k','-movflags','+faststart',str(dest)],
        input=audio.astype('<f4').tobytes(),check=True)
    print(dest.name,meter(dest),flush=True)


def review():
    with TemporaryDirectory() as tmp:
        # Cut before the unrelated raid footage and use the same knight entrance twice.
        board, attacks = picture('map_world1',0,13)
        hall, warnings = picture('bosses_world1_and_raids',55,21)
        fight = Path(tmp)/'hall.mp4'
        subprocess.run([ff,'-v','error','-i',str(hall),'-t','79','-map','0:v','-c:v','copy',str(fight)],check=True)
        for name, source in [(map_name,board),(boss_name,fight)]:
            key = name+'_Throne'
            x,rate=sf.read(root/(key+'.ogg'))
            video(source,previews/(key+'.mp4'),np.concatenate([x,x[:sr*5]]))
        scene = Path(tmp)/'compare.mp4'
        subprocess.run([ff,'-v','error','-t','13','-i',str(board),'-ss','55','-t','21','-i',str(hall),
          '-filter_complex','[0:v]fps=30,scale=960:588,setsar=1,setpts=PTS-STARTPTS[a];'
          '[1:v]fps=30,scale=960:588,setsar=1,setpts=PTS-STARTPTS[b];[a][b]concat=n=2:v=1:a=0[v]',
          '-map','[v]','-c:v','libx264','-threads','4','-crf','17','-preset','veryfast',str(scene)],check=True)
        mixes=[]
        for version in ['Charge','Throne']:
            for name,sfx,gain in [(map_name,attacks,.22),(boss_name,warnings,.18)]:
                x,_=sf.read(root/(name+'_'+version+'.ogg'))
                mix = sfx + gain*x[:len(sfx)]
                mix[-1323:] *= np.linspace(1,0,1323)[:,None]
                mixes.append(mix)
        video(scene,previews/'World1_Charge_vs_Throne.mp4',np.concatenate(mixes)*1.8)


if __name__=='__main__':
    review()

