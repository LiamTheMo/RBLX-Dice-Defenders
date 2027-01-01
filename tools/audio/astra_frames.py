"""Sample the actual recordings, with extra frames for authored moves."""
import csv, subprocess, sys, re
from pathlib import Path
from PIL import Image, ImageDraw
import imageio_ffmpeg as ff
root=Path(__file__).resolve().parents[2]/'Assets/SFX/astra'
out=root/'study'
out.mkdir(exist_ok=True)
def sheet(name):
    return list(csv.reader((root/('cues_'+name+'.csv')).open(encoding='utf-8-sig')))[1:]
def grid(path):
    stem=path.stem
    stream=ff.read_frames(str(path),output_params=['-vf','scale=320:196'])
    meta=next(stream)
    dur=meta['duration']
    print(stem,dur,flush=True)
    fps=meta['fps']
    groups=[]
    if stem.startswith('dice') or stem.startswith('boss'):
        for row in sorted([r for r in sheet('dice' if stem.startswith('dice') else 'bosses') if r[6]==path.name],key=lambda r:float(r[7] or 0)):
            if not row[7]:continue
            start=float(row[7])
            if stem.startswith('dice'):
                beats=[float(t)/1000 for t in re.findall(r'@(\d+)',row[8])]
                h=max(beats or [.105])
                label=row[0]+' '+row[2][:3]
            else:
                h=float(row[5] or .55)
                label=row[0][:6]+' '+row[3][:6]
            groups.append([(start+t,label) for t in [.06,h*.56,h,h+.15]])
    else:
        step=.25 if stem in ('moments','rolls','bonds_and_die_card','menus','punch','coop_menu') or stem.startswith('drop') else 2
        groups=[[(i*step,'')] for i in range(int(dur/step))]
    interest={round(t*fps) for g in groups for t,_ in g}
    frames={}
    for i,data in enumerate(stream):
        if i in interest:frames[i]=Image.frombytes('RGB',(320,196),data)
    w=126 if len(groups[0])==4 else 156
    h=int(w*.61)
    cols=8
    rows=14
    flat=sum(groups,[])
    for base in range(0,len(flat),cols*rows):
        batch=flat[base:base+cols*rows]
        img=Image.new('RGB',(cols*w,(h+13)*((len(batch)+cols-1)//cols)))
        d=ImageDraw.Draw(img)
        for j,(t,label) in enumerate(batch):
            x,y=j%cols*w,j//cols*(h+13)
            f=frames.get(round(t*fps))
            if f:img.paste(f.resize((w,h)),(x,y))
            d.text((x,y+h),f'{label} {t:.2f}',fill='white')
        img.save(out/f'{stem}_{base//(cols*rows)}.jpg',quality=89)
if __name__=='__main__':
    for p in sorted((root/(sys.argv[1] if len(sys.argv)>1 else 'clips')).glob('*.mp4'),key=lambda p: p.stem.startswith(('dice','drop'))):grid(p)
