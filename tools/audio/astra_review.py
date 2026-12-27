"""Review decoded previews at representative events and check compressed true peaks."""
from pathlib import Path
import json
import subprocess

from PIL import Image, ImageDraw
import imageio_ffmpeg
import numpy as np
import soundfile as sf

from astra_live import root, ff, meter

review = root.parent/'study'
previews = root.parent/'previews'
clips = sorted((previews/'05').glob('*.mp4')) + sorted((previews/'speed').glob('*.mp4'))
for page in range(0, len(clips), 6):
    sheet = Image.new('RGB', (768, 6*126))
    draw = ImageDraw.Draw(sheet)
    snippets = []
    for row, clip in enumerate(clips[page:page+6]):
        events = json.loads(clip.with_suffix('.json').read_text())
        stream = imageio_ffmpeg.read_frames(str(clip))
        d = next(stream)['duration']
        stream.close()
        t = min(d-2, events[len(events)//3][0] if events else d/2)
        draw.text((0,126*row), clip.stem, fill='white')
        for col, at in enumerate([.33,t,min(d-.5,t+.33),d*.79]):
            rgb = subprocess.check_output([ff,'-v','error','-ss',str(at),'-i',str(clip),'-frames:v','1',
                                           '-vf','scale=192:106','-pix_fmt','rgb24','-f','rawvideo','-'])
            sheet.paste(Image.frombytes('RGB',(192,106),rgb),(col*192,126*row+17))
        pcm = subprocess.check_output([ff,'-v','error','-ss',str(max(0,t-.27)),'-i',str(clip),
                                       '-t','2','-ar','24000','-ac','1','-f','f32le','-'])
        snippets.append(np.frombuffer(pcm,np.float32))
        if clip.parent.name=='speed':
            lu, peak = meter(clip)
            print(clip.name,d,lu,peak,flush=True)
            assert peak < -3
    sheet.save(review/f'mix{page}.jpg')
    sf.write(review/f'mix{page}.wav',np.concatenate(snippets),24000)

