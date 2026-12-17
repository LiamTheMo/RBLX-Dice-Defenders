import json,os,re
OUT=r"C:\Users\asus\Projects\Roblox\RBLX-Dice-Defenders\src\client\Controllers\Effects\Boss\KitDump"
os.makedirs(OUT,exist_ok=True)
TEX={
"13674360091":"FxTex_CK_SlashSheet","13675373197":"FxTex_RingThick","126034245450101":"FxTex_RingThick","15014002418":"FxTex_RingThin","18140248952":"FxTex_RingDash",
"16892226410":"FxTex_StarBurst","91924863141962":"FxTex_Flare","77024587778878":"FxTex_SoftGlow","16034321024":"FxTex_ArcCircle","13452273491":"FxTex_Smoke2",
"100448991779680":"FxTex_TickRing","18765326355":"FxTex_Ripple","16892247104":"FxTex_R02_Starburst","13312871240":"FxTex_Crack","14004161351":"FxTex_Ember",
"16867492882":"FxTex_Smoke1","16892332741":"FxTex_C09_Burst","10357935135":"FxTex_StarBurst","16892282672":"FxTex_Star12","13675402560":"FxTex_Star4",
"13676340630":"FxTex_SoftGlow","7845168136":"FxTex_StreakClean","13676697224":"FxTex_ThinStreak","13683892970":"FxTex_HardGlow","13684001601":"FxTex_Streak",
"1075864321":"FxTex_SoftGlow","1021559161":"FxTex_StarFine","6390608047":"FxTex_Sparkle4","6594529149":"FxTex_RingDash","5403480383":"FxTex_Sparkle4",
"7458821155":"FxTex_ThinStreak","7225262171":"FxTex_E11_Arc","4728868369":"FxTex_StarFine","4609193944":"FxTex_RingThin","7556244791":"FxTex_RingDash",
"7556077455":"FxTex_RingDash","7450898297":"FxTex_StarBurst","7553323419":"FxTex_Star8","7556074751":"FxTex_RingThick","5238525822":"FxTex_Bubble",
"5238478413":"FxTex_Spike","5420292447":"FxTex_SoftGlow","5238574777":"FxTex_StarFine","5239271518":"FxTex_Dust","6820835549":"FxTex_Spike",
"6779878570":"FxTex_Sparkle4","6820821916":"FxTex_Spike","6820871121":"FxTex_E11_Arc","6820785776":"FxTex_Dust","6820806418":"FxTex_Chip",
"5513790059":"FxTex_Streak","10439914655":"FxTex_CurlSmoke1","11204150798":"FxTex_CurlSmoke2","8708637750":"FxTex_SoftGlow","11058965417":"FxTex_R03_HaloRing",
"3052949762":"FxTex_Flare","10598374841":"FxTex_Star4","13976927757":"FxTex_ChainLink","13712001736":"FxTex_Spike","10953167939":"FxTex_HardGlow",
"16879578139":"FxTex_Chip","76152181726382":"FxTex_Ripple","16879789169":"FxTex_SoftGlow","16879808635":"FxTex_Chip","118883496017040":"FxTex_Crack",
"16877851515":"FxTex_RingThin","3057073083":"FxTex_C09_Star5","129871600983536":"FxTex_Sparkle4","8618373035":"FxTex_E11_Arc","6706234595":"FxTex_Wisp2",
"9438732369":"FxTex_StarBurst","8132607319":"FxTex_S02_Rock","112629787601025":"FxTex_Mist","17391818367":"FxTex_Star4","16056965573":"FxTex_Dust",
"13271148125":"FxTex_Dust","15435019950":"FxTex_Sparkle4","13828261486":"FxTex_Spike","8030734851":"FxTex_Spike","286708119":"FxTex_SoftGlow",
"341300088":"FxTex_Smoke1","7216853898":"FxTex_C05_Reticle","17086409913":"FxTex_Sparkle4","17086390547":"FxTex_RingDash","17088300017":"FxTex_E11_Arc",
"6943856265":"FxTex_RingThin","7524787479":"FxTex_Streak","6930625149":"FxTex_Dust","7363690160":"FxTex_Spike","7363803708":"FxTex_Shockwave",
"7552993102":"FxTex_Spiral","16937144632":"FxTex_Crack","16937229477":"FxTex_C09_Burst","2930247814":"FxTex_HexMark","3283071087":"FxTex_HexMark",
"3386621521":"FxTex_SoftGlow","1315202524":"FxTex_Spike","7008088022":"FxTex_BadgePlate","7008034274":"FxTex_BadgePlate","6943856265":"FxTex_RingThin",
"16879808635":"FxTex_Chip","298984512":"FxTex_Sparkle4","1075864321":"FxTex_SoftGlow",
}
LOOK={"FxTex_CK_SlashSheet":"4x4 crescent slash sweep","FxTex_RingThick":"thick ring","FxTex_RingThin":"thin ring"}
def lit(v,ind=0):
    if isinstance(v,bool): return "true" if v else "false"
    if isinstance(v,(int,float)): 
        return repr(round(v,3)).rstrip('0').rstrip('.') if isinstance(v,float) and '.' in repr(v) else repr(v)
    if isinstance(v,str): return json.dumps(v)
    if isinstance(v,list): return "{"+",".join(lit(x) for x in v)+"}"
    if isinstance(v,dict): return "{"+",".join(f"{k}={lit(x)}" for k,x in v.items())+"}"
    return "nil"
KEEP_PE=["tex","rate","lifetime","speed","acceleration","drag","velocityInheritance","spreadAngle","size","transparency","color","rotation","rotSpeed","lightEmission","lightInfluence","squash","orientation","emissionDirection","shape","shapeStyle","shapeInOut","shapePartial","flipbookLayout","flipbookMode","flipbookFramerate","lockedToPart","zOffset","at","up","attrs","path","partSize"]
def conv(name,src,title,notes=""):
    d=json.load(open(f"" + os.environ.get("KIT_JSON_DIR","dump") + f"/{src}.json.txt",encoding="utf8"))
    items=d['items']
    first=next((i for i in items if i.get('at')),None)
    org=[0,0,0]
    if first and max(abs(c) for c in first['at'])>100: org=first['at']
    def rel(p): return [round(p[i]-org[i],3) for i in range(3)] if p else p
    lines=[]
    miss=set()
    for it in items:
        c=it['class']
        if c=='ParticleEmitter':
            r={}
            for k in KEEP_PE:
                if k in it: r[k]=it[k]
            tx=it['tex']
            if tx not in TEX: miss.add(tx); continue
            r['tex']=TEX[tx]
            r['kitSheet']=it['flipbookLayout'] if it['flipbookLayout']!="None" else None
            if r['kitSheet'] is None: del r['kitSheet']
            r['at']=rel(it['at'])
            if r.get('up')==[0,1,0]: r.pop('up')
            r['n']=it['path'].split('.')[-1]; r['g']=it['path'].rsplit('.',1)[0] if '.' in it['path'] else ''
            r.pop('path',None)
            # strip defaults to keep the file readable
            for k,dv in (("velocityInheritance",0),("lightInfluence",0),("lockedToPart",False),("zOffset",0),("shapePartial",1)):
                if r.get(k)==dv: r.pop(k,None)
            if r.get('shape')=="Box": r.pop('shape'); r.pop('shapeStyle',None); r.pop('shapeInOut',None) if r.get('shapeInOut')=="Outward" else None
            if r.get('shapeStyle')=="Volume": r.pop('shapeStyle',None)
            if r.get('shapeInOut')=="Outward": r.pop('shapeInOut',None)
            if r.get('emissionDirection')=="Top": r.pop('emissionDirection',None)
            if r.get('flipbookMode')=="Loop" and r.get('flipbookLayout')=="None": r.pop('flipbookMode'); 
            if r.get('flipbookLayout')=="None": r.pop('flipbookLayout',None); r.pop('flipbookFramerate',None); r.pop('flipbookMode',None)
            lines.append(("emitters",r))
        elif c=='Beam':
            r={k:it[k] for k in ("path","width0","width1","color","transparency","lightEmission","curveSize0","curveSize1","segments","textureSpeed","textureLength","a0","a1") if k in it}
            r['tex']=TEX.get(it.get('tex'),"?"); r['a0']=rel(r.get('a0')); r['a1']=rel(r.get('a1')); lines.append(("beams",r))
        elif c=='Trail':
            lines.append(("trails",{k:it[k] for k in it if k!='class'}))
        elif c in('PointLight','SpotLight','SurfaceLight'):
            lines.append(("lights",{k:it[k] for k in ("path","color","brightness","range")}))
        elif c=='Highlight':
            lines.append(("highlights",{k:it[k] for k in ("path","fill","fillT","outline","outlineT")}))
        elif c in('MeshPart',):
            lines.append(("meshes",{"path":it['path'],"size":it['size'],"material":it['material'],"color":it['color'],"transparency":it['transparency'],"cf":[*rel(it['cf'][:3]),*it['cf'][3:]],"note":"kit mesh id replaced by our pooled mesh at replay"}))
    if miss: print("MISSING TEX",name,miss)
    out=["--!strict",f"-- Kit dump (data only) of the kit effect `{title}` ({d['root']}), copied property by property with the kit's own values.",
         "-- Texture ids are replaced by our FxTextures keys (kit art is third party). `kitSheet` marks emitters that were flipbooks in the kit.",
         "-- Emit schedule: attrs.EmitDelay / attrs.EmitCount (the kit plays Emit(count) after the delay); emitters without EmitCount are loops.",
         "-- Positions `at` are studs from the effect's root, kit scale. Replayed by CrimsonKnightFxData.fromKit, see docs/BOSS_VFX_CRIMSONKNIGHT.md."]
    if notes: out.append("-- "+notes)
    out.append("return {")
    out.append(f'\tname = "{name}",')
    out.append(f'\trootAttrs = {lit(d.get("rootAttrs") or {})},')
    for sec in ("emitters","beams","trails","lights","highlights","meshes"):
        rows=[r for s,r in lines if s==sec]
        if not rows: continue
        out.append(f"\t{sec} = {{")
        for r in rows: out.append("\t\t"+lit(r)+",")
        out.append("\t},")
    out.append("}")
    open(os.path.join(OUT,f"CrimsonKnight_{name}.luau"),"w",encoding="utf8",newline="\n").write("\n".join(out)+"\n")
    print(name,len([1 for s,_ in lines if s=="emitters"]),"emitters")
import sys
for name,src,title in [("SlashExample","SlashExample","Slash Example"),("AstralCopy","AstralCopy","Astral Copy"),("ParryBurst","ParryBurst","Parry burst"),("Parry","parry","parry"),
 ("GuardBreak","guardBreak","guard break"),("Block","Block","Block"),("Pull","Pull","Pull (Rage Pull)"),("ChainAura","ChainAuraVFX","ChainAuraVFX"),
 ("DeathEffect","DeathEffect","Death effect"),("Spawn","Spawn","Spawn"),("CurseAura","SasukeCurseAura","SasukeCurseAura"),("Shadow","shadow","Particle Pack shadow"),
 ("SummoningFree","SummoningFree","Summoning Free VFX"),("ShieldBreak","ShieldBreak01","Golden Particle Pack Anime Shield-Break-01"),("Crack","Crack01","Golden Particle Pack Anime Crack-01"),
 ("TechSphere","TechSphere","Tech Sphere")]:
    conv(name,src,title)
