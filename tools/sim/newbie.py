"""New players who press too little in World 1 Stage 1: python tools/sim/newbie.py (from the repo root)"""
import sys,subprocess,collections
sys.path.insert(0,'tools/sim'); import lib
from pathlib import Path
import tempfile
t=lib.specrun.build_bundle(Path('tools/sim/newbie.spec.luau')); f=Path(tempfile.gettempdir())/'dd_newbie.luau'; f.write_text(t,encoding='utf-8')
r=subprocess.run(['luau','-O2',str(f)],capture_output=True,text=True,timeout=100)
d=collections.OrderedDict()
for l in r.stdout.splitlines():
    p=l.split('\t')
    if p[0]=='R': d.setdefault((int(p[1]),p[2]),[]).append((p[3],int(p[4]),float(p[5]),float(p[6])))
if not d: print(r.stdout[-600:],r.stderr[-1200:])
med=lambda x:sorted(x)[len(x)//2]
for k,v in d.items():
    print(f"{k[1]:36} cleared {sum(a[0]=='Cleared' for a in v):2}/20  waves done {med([a[1] for a in v]):2}  run {med([a[2] for a in v]):.0f} s  wave 5 at {med([a[3] for a in v]):.0f} s")
