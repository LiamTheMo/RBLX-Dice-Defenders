from astra_dice import *
from astra_feedback import make
models=dict(HiveSovereign='KingAnt',HexWarlord='MageOrc',CrescentReaper='CrescentLord',LotusOracle='MountainSerpent',MeridianFist='DrumbeatFiend')
profiles=dict(KingAnt='swarm bone 185',MageOrc='march flame 125',CrimsonKnight='iron blade 186',
              CrescentLord='blade steam 472',DrumbeatFiend='hide ice 142',MountainSerpent='silk bell 664',
              HighwayHag='motor bone 211',CrimsonAcrobat='silk march 415',VoidSeer='void orbit 96',
              SeamShifter='thread clay 633',AbyssalTide='water beast 132',BriarSentinel='bark rock 182',
              HexEmperor='blade bell 294',HighRoller='gear coin 631',GrandMagistrate='wood iron 361',StormSovereign='static march 209')
def warning(k,p,dur):
    c=Cue(k,dur)
    t=d.clock(dur)
    u=t/dur
    f=float(p[2])
    pitch=(265+f*.49)*(1+.48*u**1.75)
    phase=d.phase(pitch)
    ratio=[1.497,2.018,2.71,1.26,1.189][zlib.crc32(k.encode())%5]
    shift=d.phase((f+175)*(1+.36*u))
    shell=np.sin(phase+1.34*np.sin(shift))+.77*np.sin(ratio*phase)
    c.x=(.061+.89*u**1.82)*(.38*shell+.36*d.noise(t,640+f,1950+f)+.22*np.sin(phase))
    # A narrow-band carrier remains clear even when the individual material is quiet.
    a=Cue('grain'+k,dur)
    material(a,p[0],0,f,dur,.4)
    c.x+=a.x*(.21+.25*u)
    c.x*=np.minimum(1,(dur-t)/.004)
    return finish(c.x)
def bosses():
    voicesBank=Bank('BossLife')
    casts=Bank('BossAction')
    alerts=Bank('BossAlerts')
    for id in profiles:
        p=profiles[id].split()
        f=float(p[2])
        for role,dur in [('Spawn',2.55),('Death',1.86),('Phase2',.83),('Phase3',1.14),('Contact',.245)]:
            key='Boss'+role+id
            c=Cue(key,dur)
            if role=='Spawn':
                material(c,p[0],0,f,1.52,1)
                c.air(0,.69,315,2700,.69,.84)
                c.crush(.69,79,1.36)
                material(c,p[1],.685,f*1.37,1.66,1.23)
                c.chord([-12,-5,int(f)%6],.49,.159,.69,'horn',1.18)
                c.grains(.75,1.49,f*3,18,d.HIDE,.28)
            elif role=='Death':
                c.crush(0,127,.98)
                c.glide(0,1.69,259,54,.75,2.4,1.21)
                material(c,p[1],.07,f,.8,1)
                material(c,p[0],.64,f*.51,1.19,.74)
                c.grains(.35,1.4,f,19,d.STEEL,.41)
            elif role=='Contact':
                c.crush(0,156,.69)
                material(c,p[1],.006,f*1.52,.19,.84)
            else:
                material(c,p[0],0,f,dur,.61)
                c.chord([-19,-12,-6] if role=='Phase3' else [-17,-10],.68,.062,0,'drive',dur*.64)
                c.crush(.138,83)
            voicesBank.add(key,c.done(),.32 if role=='Spawn' else .119 if role=='Contact' else .224,4)
        for r in sheet('bosses'):
            if models.get(r[0],r[0])!=id or not r[5]:continue
            ability=r[3]
            dur=float(r[5])
            alerts.add('Warn'+ability,warning(ability,p,dur),.184,4)
            colour={'Rain':'coin','Seal':'paper','Fist':'hide','Wing':'swarm','Shrine':'bell','Spear':'static','Mirror':'ice',
                    'Gale':'wind','Cut':'blade','Venom':'water','Flame':'flame','Tide':'water','Root':'bark','Gavel':'wood','Arrow':'flame','Storm':'static'}
            accent=next((v for k,v in colour.items() if k in ability),p[1])
            key='Release'+ability
            length=1.51 if dur>=2 else .88
            c=Cue(key,length)
            c.crush(0,93,.98)
            material(c,accent,0,f,length,1.24)
            material(c,p[0],.031,f*.82,length*.87,.85)
            n=2+zlib.crc32(key.encode())%5
            for j in range(n):
                c.strike(.071+j*.089,f*(1+j*.21),.063,d.BRONZE,.63/(1+j*.36))
            if dur>=2:c.air(0,1.28,3700,126,.92,.06)
            casts.add(key,c.done(),.246,4)
    for bank in (voicesBank,casts,alerts):bank.save()
def raids():
    b=Bank('RaidEvents')
    for group,k,_,length,*_ in sheet('other'):
        if group!='raid':continue
        if k=='ClashPulse':
            pulse=Bank('Clash')
            pulse.add(k,make(k,0,2),.135,3,looped=True)
            pulse.save(True)
            continue
        p=profiles['HexEmperor' if k in ('CutWarn','CutHit','EmperorOpen','ClashStart','BossBreak','PhaseUp') else
                   'HighRoller' if k.startswith(('Score','Rule','Round','TaskReels','Drum','Clash')) else
                   'StormSovereign' if k in ('TaskCircuit','CircuitLink','SovereignStep','ThrownBack') else 'GrandMagistrate'].split()
        dur=float(length)
        if k=='CutWarn':x=warning(k,p,dur)
        else:
            c=Cue(k,dur)
            minor=k.endswith(('Lost','Lose','Broken','Low','Seconds'))
            material(c,p[0],0,float(p[2]),min(.54,dur),.67)
            if k.startswith(('Score','Clock','Last','Drum','Circuit','DieStep')):
                c.strike(0,624,.043,d.BRONZE)
                c.chord([0,7,12][:1 if minor else 2],.64,.041)
            else:
                c.crush(0,105,.8)
                material(c,p[1],.037,float(p[2])*1.47,dur*.79,.52)
                lines={
                    'ClashStart':('drive',[-12,-5,-12,-9]),'ClashWin':('horn',[0,7,12,16,19]),
                    'ClashLose':('bow',[0,-2,-5,-9]),'BossBreak':('seal',[12,0,-12]),
                    'PhaseUp':('stroke',[-12,-9,-5,0,3,7]),'EmperorOpen':('bell',[0,7,12]),
                    'NextChampion':('horn',[-12,-5,0,-2,7]),'TaskCircuit':('pulse',[0,6,12,18]),
                    'TaskReels':('keys',[0,4,7,11,14,19]),'TaskLaws':('bow',[-12,-5,-9]),
                    'RoundWon':('reed',[0,4,7,12]),'ThrownBack':('drive',[7,1,-5,-11]),
                    'RoundLost':('wind',[5,3,0,-2]),'CutHit':('glass',[12,-12])}
                inst,notes=lines.get(k,('pluck' if minor else 'glass',[0,-2,-5] if minor else [0,7,12]))
                c.chord(notes,.38,dur*.56/len(notes),.025,inst)
                if k in ('CutHit','BossBreak','ClashStart'):c.air(0,dur*.63,6300,420,.89,.04)
            x=c.done()
        b.add(k,x,.116 if dur<.4 else .207,3)
    b.save()
def show(n,stage='03'):
    name='bosses_world'+str(n)+('_and_raids' if n==1 else '')
    v=Preview(name,stage)
    v.bed('Boss_W'+str(n)+'_Arc',.15,0,79.93 if n==1 else None)
    if n==1:
        for k,a,b in [('Raid_Shibuya3',79.7,103),('Raid_Culling1_Arc',102.75,126.25),('Raid_Culling2_Arc',126,149.5),('Raid_Culling3_Arc',149.25,None)]:v.bed(k,.16,a,b)
    for id,_,_,k,_,lead,clip,start,*_ in sheet('bosses'):
        if clip!=v.path.name or not start:continue
        t=float(start)
        if lead:
            v.cue('Warn'+k,t)
            v.cue('Release'+k,t+float(lead))
        else:v.cue(('BossSpawn' if k=='ENTRANCE' else 'BossDeath')+models.get(id,id),t)
    v.save()
if __name__=='__main__':
    bosses()
    raids()
    for i in range(1,5):show(i)
