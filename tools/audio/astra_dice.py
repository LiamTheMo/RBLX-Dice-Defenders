"""Voice cards in catalog order. Character materials recur at each marker."""
from astra_preview import *
cards={
'S': 'orbit:iron:91 blade:bell:294 void:march:112 blade:glass:440 bell:beast:370 lava:rock:105 thread:clay:633',
'M': 'beast:iron:130 bell:flame:587 motor:claw:116 void:orbit:185 paper:spring:458 bark:water:245 chain:blade:338 swarm:void:147 clock:hide:864',
'L': 'water:claw:230 march:bone:134 blade:ice:659 steam:keys:330 motor:iron:91 mist:hide:208 bark:clock:332 bell:gear:196 wood:chain:185 orbit:rock:82 clock:paper:848 spring:motor:284 water:swarm:350',
'E': 'void:water:155 rock:bell:110 ice:string:824 flame:blade:248 chain:rock:164 wind:blade:544 orbit:wind:277 keys:bell:392 hide:water:198 claw:swarm:172 clay:spring:284 hide:static:134',
'R': 'iron:wood:360 coin:paper:932 bone:swarm:640 chain:beast:210 mist:ice:740 paper:glass:831 march:static:164 claw:flame:350 silk:hide:510 rock:orbit:207 bass:motor:110 silk:wood:420 steam:string:700 silk:void:130 hide:wind:260 coin:blade:330',
'C': 'glass:water:740 blade:clock:831 ice:hide:147 bone:claw:618 string:bark:293 water:blade:494 static:wind:927 claw:iron:340 swarm:wood:490 silk:blade:784 motor:hide:220 wind:rock:235 paper:wood:568 coin:glass:987 gear:wood:391 hide:march:205 bell:wind:196 bark:blade:371 glass:mist:659 iron:bark:520'}
voices={f'{r}{j+1:02}':p.split(':') for r,line in cards.items() for j,p in enumerate(line.split())}
def material(c,kind,t,f,length,g):
    l=max(.044,min(c.duration-t,length))
    f*=c.rng.uniform(.96,1.04)
    z=d.clock(l)
    if kind in ('blade','iron','chain','claw','thread','gear','clock'):
        count={'blade':1,'iron':2,'chain':7,'claw':3,'thread':5,'gear':4,'clock':2}[kind]
        for j in range(count):
            at=t+j*l*.52/count
            c.strike(at,(1+j*.26)*f*(2 if kind in ('thread','blade') else 1),min(l*.29,.17)/(1+j*.28),d.STEEL,g*.74,.029)
            if kind in ('blade','claw','thread'):c.air(at,l*.4,6300,890,g*.84,.11)
            else:c.strike(at,f*.57,.018,(1,2.3,4.1),g*.56)
    elif kind in ('rock','bone','bark','wood','hide','march'):
        m={'rock':(1,1.19,1.98,3.1),'bone':(1,2.2,4.7),'bark':(1,2.4,4.2,6.1),'wood':(1,2.8,5.3),'hide':d.HIDE,'march':d.HIDE}[kind]
        c.strike(t,f,.14*l,m,g,.53)
        if kind in ('hide','march'):
            c.crush(t,f*.74,g*.78)
            if kind=='march':c.crush(t+l*.37,f*.94,g*.61)
        else:c.grains(t,l*.69,f*2.3,6 if kind!='rock' else 18,m,g*.56)
    elif kind in ('bell','glass','ice','coin','keys','bass','string'):
        m={'ice':d.ICE,'coin':d.BRONZE,'bell':d.BRONZE,'glass':(1,2.01,3.9,6.6)}.get(kind)
        if m:
            c.strike(t,f,l*.35,m,g,.003)
            if kind=='bell':c.strike(t,f*1.007,l*.33,m,g*.53,.002)
            else:c.grains(t,l*.6,f*1.8,12 if kind=='ice' else 4,m,g*.41)
        else:
            note=round(69+12*np.log2(f/440))
            c.put(t,sample({'keys':'keys','bass':'slap','string':'pluck'}[kind],note,int(1000*l),1),g)
            c.strike(t,f*2,.015,d.STEEL,g*.35)
    elif kind in ('mist','wind','paper','silk','steam','flame','static','swarm'):
        freq,n,mod={'mist':(3900,1,0),'wind':(2210,2,2),'paper':(4800,5,12),'silk':(2800,1,4),
            'steam':(6300,1,17),'flame':(920,2,28),'static':(6900,9,87),'swarm':(1370,5,135)}[kind]
        for i in range(n):
            c.air(t+i*l*.58/n,l*(.91 if n==1 else 1.13/n),freq*c.rng.uniform(.72,1.32),freq*.31,g*.83,.46 if kind!='static' else .05)
        c.put(t,d.noise(z,160,freq)*np.exp(-z*3/l)*(.5+.44*np.cos(6.28*mod*z)),g*.67)
        if kind in ('flame','static'):c.grains(t,l,f,15,d.HIDE,g*.42)
    elif kind in ('water','lava','clay','spring'):
        n={'water':14,'lava':9,'clay':4,'spring':1}[kind]
        for i in range(n):
            a=f*c.rng.uniform(.57,1.45)
            c.glide(t+l*i*.68/n,l*(.33 if n>1 else .98),a*.6,a*(1.9 if kind!='clay' else .22),g*.53,4,.68)
        c.air(t,l,1150,259,g*.8,.27)
        if kind=='lava':c.crush(t,88,g*.86)
    else:
        mod={'beast':36,'motor':71,'orbit':5,'void':13}[kind]
        ph=d.phase(f*(1+.18*np.sin(mod*z*6.28)+.62*np.exp(-z/.035)))
        x=np.sin(ph+2.1*np.sin(ph*(1.48 if kind=='orbit' else 1.97)))
        if kind=='beast':x=np.tanh(3*x+d.noise(z,103,1590))
        if kind=='motor':x=signal.sawtooth(ph)*.74+.35*x
        c.put(t,d.taper(x*np.exp(-z*2/l),.002,.025),g)
        c.glide(t,l,1.5*f,.56*f,g*.56)
def design(key,profile,dur,beats,power,take=0):
    c=Cue(key,dur)
    a,b,f=profile
    f=float(f)
    if power==0:
        material(c,a,0,f,dur*.87,.82)
        material(c,b,[.006,.025,.014,.037][take],f*[.69,1.33,.84,1.57][take],dur*.75,.65)
        c.air(0,dur*.68,1900*c.flex,503,.28,.12+take*.1)
        return c.done()
    main=max(beats)
    material(c,a,0,f,min(dur,.68),.49 if main else .91)
    if main>.084:
        c.air(0,main*.976,264,3520,.4,.88)
        if power>=2:c.glide(0,main*.95,83,254,.28,-.67,.73)
        # A move has an individual cadence and resonant tail, independent of its surface.
    rhythm=zlib.crc32(key.encode())
    for j,part in enumerate(([0,.16,.52],[0,.31],[0,.12,.24,.44],[0,.4,.47,.68],[0,.09,.61])[rhythm%5]):
        at=main+part*(dur-main)
        note=[1,1.498,2.003,1.197,1.78][(rhythm//11+j)%5]
        c.strike(at,f*note,.04 if power==1 else .094,(1,2.02,3.04,5.23),.62/(1+j*.31),.16)
    if power==2:
        c.air(main,(dur-main)*.89,1250+f,175,.42,.09)
        if dur-main>.29:material(c,a,main+.17,f*.71,(dur-main)*.61,.45)
    if power>=3:
            c.x[round((main-.041)*SR):round(main*SR)]*=np.linspace(1,0,round(main*SR)-round((main-.041)*SR))**3
    for j,t in enumerate(beats):
        g=1 if t==main else .49
        material(c,b,t,f*[.68,.94,1.44][j%3],min(.74,dur-t),g)
        if power>=2 or a in ('hide','rock','motor','beast'):c.crush(t,80+f*.066,g*(.51 if power==1 else .92))
        else:c.strike(t,232,.048,d.HIDE,g*.55,.6)
        if power>1:material(c,a,t+.012,f*1.47,min(.95,dur-t),g*.53)
    # A move has an individual cadence and resonant tail, independent of its surface.
    rhythm=zlib.crc32(key.encode())
    for j,part in enumerate(([0,.16,.52],[0,.31],[0,.12,.24,.44],[0,.4,.47,.68],[0,.09,.61])[rhythm%5]):
        at=main+part*(dur-main)
        note=[1,1.498,2.003,1.197,1.78][(rhythm//11+j)%5]
        c.strike(at,f*note,.04 if power==1 else .094,(1,2.02,3.04,5.23),.62/(1+j*.31),.16)
    if power==2:
        c.air(main,(dur-main)*.89,1250+f,175,.42,.09)
        if dur-main>.29:material(c,a,main+.17,f*.71,(dur-main)*.61,.45)
    if power>=3:
        c.air(main,min(1.26,dur-main),2350,121,.63,.045)
        c.grains(main,dur-main,1.7*f,28,d.STEEL,.39)
        c.glide(main,dur-main,194,54,.61,4,.8)
    return c.done()

def dice(r):
    bank=Bank('Dice'+r)
    contacts=[]
    for row in sheet('dice'):
        id,_,move,slug,_,_,clip,start,visual=row[:9]
        if id[0]!=r or not start:continue
        p=voices[id]
        if move=='basic attack':
            for i in range(4):
                suffix='_'+str(i+1) if i else ''
                key=id+'.fire'+suffix
                bank.add(key,design(key,p,[.154,.195,.167,.209][i],[0],0,i),.054,1)
                key=id+'.hit'+suffix
                a,b,f=p
                contacts.append((key,design(key,(b,a,str(float(f)*.71)),[.103,.124,.146,.116][i],[0],0,i)))
            continue
        key=id+'.'+slug
        power={'skill':1,'merge ability':2,'ultimate':3,'bond':2}.get(move,1)
        length=float(visual.split()[0])/1000 if re.match(r'^\d+ ms',visual) else .65
        cap=[0,.9,1.8,8][power]
        dur=min(cap,max([0,.35,.74,1][power],length))
        hitsAt={int(t)/1000 for t in re.findall(r'\[(\d+)\+',visual)}
        flashes={int(t)/1000 for t in re.findall(r'flash@(\d+)',visual)}
        beats=sorted(t for t in (hitsAt|flashes) if t<=dur-.048) or [0]
        bank.add(key,design(key,p,dur,beats,power),[0,.115,.182,.289][power],power+1,beats=beats,move=move)
    for k,x in contacts:bank.add(k,x,.041,1)
    bank.save()
def preview(r,stage='02'):
    rows=[row for row in sheet('dice') if row[0][0]==r and row[7]]
    v=Preview(rows[0][6][:-4],stage)
    v.bed(music[0],.087)
    for row in rows:
        id,_,move,slug=row[:4]
        t=float(row[7])
        if move=='basic attack':
            v.cue(id+'.fire',t,g=2)
            v.cue(id+'.hit',t+.12,g=2)
        else:
            if move=='merge ability':
                v.cue('MergeSnap',t,g=.47)
                v.cue('MergeCall',t,g=.27)
            v.cue(id+'.'+slug,t,g=1.21)
    v.save()
if __name__=='__main__':
    for rarity in sys.argv[1:] or 'SMLERC':
        dice(rarity)
        preview(rarity)
