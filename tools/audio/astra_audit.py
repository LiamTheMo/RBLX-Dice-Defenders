"""Resolve previous regions through the original cue lookup. Check decoded lengths and marker clocks."""
from astra_audio import *
from pathlib import Path
import sys, tempfile
sys.path.insert(0,str(ROOT.parents[2]/'tests/luau'))
import run
p=ROOT/'replaced.json'
history=json.loads(p.read_text())
ids=json.loads((ROOT/'approved.json').read_text())
names={}
for r in sheet('dice'):
    die,_,kind,slug=r[:4]
    if kind=='basic attack':
        for op in ['hit','fire']:names[f'{die}.{op}']=(die,op,'')
    elif slug:names[f'{die}.{slug}']=(die,'ability',slug)
source=run.shared_chunks()
code="""
local e=game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local a=require(e.CombatAudioAssets)
local c=require(e.CombatAudioCueData)
local function show(key, old)
    local asset=a[old]
    if type(asset)=="table" then
        print(key, old, asset.id)
    elseif asset then
        print(key, old, asset)
    end
end
for name,asset in a do
    if name:sub(1,4)~="Mix/" then show(name,name) end
end
"""
for key,(die,op,move) in names.items():
    code+=f'do local r=c.Dice("{die}","{op}",{{}},{{moveId="{move}"}}) if r then show("{key}",r.preferred or r.voice) end end\n'
with tempfile.TemporaryDirectory() as tmp:
    f=Path(tmp)/'archive.luau'
    f.write_text(source+code,encoding='utf-8')
    raw=subprocess.check_output(['luau',str(f)],text=True)
old={}
for row in raw.splitlines():
    fields=row.split()
    if len(fields)==3 and fields[-1].isdigit():old[fields[0]]=(fields[1],int(fields[2]))
models=dict(HiveSovereign='KingAnt',HexWarlord='MageOrc',CrescentReaper='CrescentLord',LotusOracle='MountainSerpent',MeridianFist='DrumbeatFiend')
for row in sheet('bosses'):
    if row[5]:
        name=models.get(row[0],row[0])
        slug=row[3]
        warn='RiseIronDock' if slug=='IronDock' else ('LongRise' if float(row[5])>2 else 'Rise')+name
        for new,prev in [('Warn'+slug,warn),('Release'+slug,'Cast'+slug)]:
            if prev in old:old[new]=old[prev]
for key,r in history.items():
    base=re.sub(r'_\d+$','',key.split('@')[0])
    base=re.sub(r'^Boss(Phase\d)(\w+)$',r'\2\1',base)
    if base in old and r.get('bank','').startswith(('Dice','Boss','Tempo')):
        r['previousRegion'],r['old']=old[base]
    if base in ['DuoReady','DuoMerge','DangerAlert','CloseCall']:
        r['old']=136993087613192 if base!='CloseCall' else 108332977983548
    if base in ['Accent','DarkPulse','Impact','Push','RiseTone','SecretChime']:r['old']=107999293650655
    if base.startswith('ShrineTwinkle') or base in ['Chime','QMark','Confirm','Windup','Whoosh']:r['old']=80793567232454
    if base=='PunchHit':r['old']=136993087613192
    if base=='CoopSearch':r['old']=None
for k,v in ids.items():
    if k.endswith('_Arc') and k not in history:history[k]=dict(old=history[k[:-4]]['new'],new=v)
p.write_text(json.dumps(history,indent=2))
print('Old combat entries still missing:',[k for k,r in history.items() if not r['old'] and r.get('bank','').startswith(('Dice','Boss','Tempo'))][:15])
base={}
for path in sorted(BANK.glob('*.json')):
    rows=json.loads(path.read_text())
    x=sf.info(path.with_suffix('.wav'))
    y=sf.info(path.with_suffix('.ogg'))
    assert x.samplerate==y.samplerate==SR and x.frames==y.frames
    last=0
    for k,r in rows.items():
        assert r['start']<=r['finish']<=x.frames/SR+.0001 and max(r['oggPeak'],r['peak'])<=-3
        assert len(rows)==1 or r['start']-last>=.2399
        last=r['finish']
        base[k]=r
for speed in (2,3):
    delta=[]
    for k,r in base.items():
        if k.endswith('@'+str(speed)):
            orig=base[k[:-2]]
            markers=r.get('beats',[r['finish']-r['start']])
            before=orig.get('beats',[orig['finish']-orig['start']])
            assert len(markers)==len(before)
            delta.extend(abs(a/speed-b)*1000 for a,b in zip(before,markers))
    print(speed,'x max authored timing error (ms)',max(delta))
    assert max(delta)<.015
print(len(base),'checked regions')

