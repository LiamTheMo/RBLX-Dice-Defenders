"""Offline listening only. Equal game gains and identical pictures for each option."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import json

import numpy as np
import soundfile as sf

from astra_live import root, ff, previews, meter, sr
from astra_preview import Preview

with TemporaryDirectory() as tmp:
    scene = Path(tmp)/'picture.mp4'
    board = Preview('map_world1', '05')
    boss = Preview('bosses_world1_and_raids', '05')
    # Three identical 16 s waves followed by 16 s of boss footage.
    visuals = []
    parts = []
    for i in range(3):
        for clip, start in ((board, (0, 6, 12)[i]), (boss, (0, 17, 39)[i])):
            events = json.loads(clip.dest.with_suffix('.json').read_text())
            clip.x[:] = 0
            for at, cue, gain in events:
                if start <= at < start + 16:
                    clip.cue(cue, at - start, g=gain)
            y = clip.x[:16*sr].copy()
            y[-1323:] *= np.linspace(1,0,1323)[:,None]
            parts.append(y)
            visuals.extend(['-ss',str(start),'-t','16','-i',str(clip.path)])
    filters = ''.join(f'[{i}:v]fps=30,scale=960:588,setsar=1,setpts=PTS-STARTPTS[v{i}];' for i in range(6))
    filters += ''.join(f'[v{i}]' for i in range(6))+'concat=n=6:v=1:a=0[v]'
    subprocess.run([ff,'-v','error',*visuals,'-filter_complex',filters,'-map','[v]','-c:v','libx264',
                    '-threads','5','-crf','18','-preset','veryfast',str(scene)],check=True)
    sfx = np.concatenate(parts)
    for key in 'ABC':
        name = f'Battle_{key}_Live'
        path = root/(name+'.wav')
        samples, rate = sf.read(path,dtype='float32')
        assert rate==sr
        mp3 = path.with_suffix('.mp3')
        if not mp3.exists():
            subprocess.run([ff,'-v','error','-n','-i',str(path),'-codec:a','libmp3lame','-q:a','2',str(mp3)],check=True)
        assert abs(sf.info(mp3).duration-len(samples)/rate)<.05
        review = previews/(name+'_mix.mp4')
        x = (sfx + .22*np.resize(samples,sfx.shape)).astype('float32')
        x[-8820:] *= np.linspace(1,0,8820)[:,None]
        subprocess.run([ff,'-v','error','-y','-i',str(scene),'-f','f32le','-ar',str(sr),'-ac','2','-i','-',
                        '-map','0:v','-map','1:a','-c:v','copy','-c:a','aac','-b:a','256k',
                        '-movflags','faststart',str(review)],input=x.tobytes(),check=True)
        print(name,meter(mp3),meter(review),flush=True)

