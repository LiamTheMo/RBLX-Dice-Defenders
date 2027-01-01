"""Build runtime region tables only from measured group assets verified in Studio."""
import json, re, sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]/'Assets/SFX/astra'
BANK=ROOT/'banks'
controllers=ROOT.parents[2]/'src/client/Controllers'
effects=controllers/'Effects'
def write(banks,combat=False):
    journal=ROOT/'replaced.json'
    history=json.loads(journal.read_text())
    ids=json.loads((ROOT/'approved.json').read_text())
    target=effects/('AstraCombat.luau' if combat else 'AstraFeedback.luau')
    if 'generated = true' in target.read_text():
        raise ValueError("The legacy writer would erase verified regions. Use generated <batch>.")
    prior=(effects/('CombatAudioAssets.luau' if combat else 'GameFeedbackAudioAssets.luau')).read_text()
    oldIds={k:int(i) for k,i in re.findall(r'(\w+) = (\d{10,})',prior)}
    for key,asset in re.findall(r'local function (\w+)\([^\n]+\n\s*return \{ id = (\d+)',prior):oldIds[key]=int(asset)
    entries=['-- Generated from the measured regional WAV manifests by tools/audio/astra_regions.py.','return {']
    for bank in banks:
        if bank not in ids:raise ValueError(bank)
        rows=json.loads((BANK/(bank+'.json')).read_text())
        for k,r in rows.items():
            a,b=r['start'],r['finish']
            extra=f", gain = {r['gain']}, priority = {r['priority']}"
            if r.get('looped'):extra+=', looped = true'
            count=sum(1 for name in rows if name.startswith(k+'_') and name[len(k)+1:].isdigit())
            if count:extra+=f', takes = {count+1}'
            if r.get('setting'):extra+=', setting = "'+r['setting']+'"'
            warm=1 if r.get('looped') or len(rows)==1 else 6
            entries.append(f'\t["{k}"] = {{ id = {ids[bank]}, start = {a:.8f}, finish = {b:.8f}, warm = {warm}{extra} }},')
            base=re.sub('_\\d+$','',k)
            match=re.search(r'^\s*'+base+r' = (?:\{\s*id = )?(\w+)',prior,re.M)
            val=match[1] if match else None
            old=oldIds.get(val,int(val) if val and val.isdigit() else None)
            history[k]=dict(old=old,new=ids[bank],bank=bank)
    entries.append('}')
    target.write_text('\n'.join(entries)+'\n')
    journal.write_text(json.dumps(history,indent=2))
if __name__=='__main__':
    if sys.argv[1]=='generated':
        sys.path.insert(0,str(ROOT/'generated'))
        from publish_regions import apply
        apply(sys.argv[2])
    else:
        write(sys.argv[2:],sys.argv[1]=='combat')

