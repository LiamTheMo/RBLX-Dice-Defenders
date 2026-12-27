from astra_boss import *
rolls={
'Common':(2.2,[.7,1.25],'wood','keys'),
'Rare':(3.1,[1.4,1.95],'water','pluck'),
'Epic':(4.2,[.9,2.4,2.95],'glass','wind'),
'Legendary':(5.8,[.9,2.3,3.7,4.25],'coin','horn'),
'Mythic':(7.2,[.8,2.1,3.4,4.7,5.25],'bell','bow'),
'Secret':(12,[.6,1.8,3,4.2,4.6,5,5.6,6.2,7.6,9.3],'void','drive'),
'Evolution':(5.8,[.6,1.44,2,3.1],'glass','horn'),
'MythicTrait':(3.7,[.55,1,1.7],'ice','wind'),
'SecretTrait':(4.8,[.6,1,1.55,1.84,2.1],'blade','seal')}
drops={'S04':('Sanguine',14.908,[.79,1.96,2.84,4.18,5.46,6.68,7.22,8.78,10.308],'blade','horn'),
       'S05':('Soulbound',19.514,[.77,1.27,2.88,3.71,5.92,6.53,7.21,8.96,10.62,11.71,13.34,14.714],'bell','wind'),
       'S06':('Caldera',15.723,[.56,1.77,3.19,4.35,5.03,6.18,7.49,8.91,9.4,10.923],'lava','drive'),
       'S07':('Patchwork',16.031,[.83,2.36,3.24,4.65,5.66,6.78,7.92,8.75,9.54,11.231],'thread','keys')}
def scene(k,dur,markers,mat,inst):
    bed=Cue(k+'bed',dur)
    fx=Cue(k+'fx',dur)
    hit=markers[-1]
    minor=k in ('Secret','Sanguine','Caldera','Patchwork','SecretTrait')
    theme=([-12,-5,-9,-2,0,3,7,6] if minor else [-12,-5,0,4,7,9,12,16])
    step={'Sanguine':.248,'Soulbound':.361,'Patchwork':.294,'Caldera':.446,'Secret':.31,'MythicTrait':.225,'Evolution':.286}.get(k,.405)
    if k=='Patchwork':theme=[0,1,-5,6,1,7,12,13]
    if k=='Caldera':theme=[-12,-12,-5,-6,-12,-5,-2,-6]
    if k=='Soulbound':theme=[7,12,16,14,7,9,4,2]
    for i,t in enumerate(np.arange(0,hit,step)):
        note=theme[(i+(i//8)*3)%8]
        bed.chord([note],.21+.17*t/hit,0,t,inst if i%3==0 else 'pluck',.82)
        if i%4==0:
            bed.chord([theme[(i//4)%4]-12,-5],.22,.027,t,'bow',2.02)
            bed.strike(t,81,.175,d.HIDE,.41,.84)
    bed.chord([0,3 if minor else 4,7,12],.62,.036,hit,inst,min(3,dur-hit))
    bed.chord([0,7,12,15 if minor else 16,19,24],.31,.127,hit,'glass')
    if dur-hit>2:bed.chord([19,15 if minor else 16,7,12],.39,.44,hit+.75,'keys',1.4)
    start={'Common':907,'Rare':640,'Epic':1183,'Legendary':309,'Mythic':468,'Secret':142}.get(k,302)
    fx.air(0,min(2,hit),start,2780,.27,.6)
    if k=='Secret':
        for t in [5,5.6,6.2,7.6]:
            fx.crush(t,74,1.21)
            fx.strike(t+.14,118,.11,d.HIDE,.74)
        fx.air(8,1.287,166,3591,.68,.92)
        fx.glide(8,1.27,147,740,.36,-1,.09)
    if k=='Caldera':
        for t in [1.71,3.21,5.01,6.2,7.51,10.923]:
            fx.crush(t,87,1.48)
            material(fx,'flame',t,267,1.52,1.2)
    if k=='Sanguine':
        for j in range(12):fx.strike(6.1+j*.121,215+16*j,.14,d.STEEL,.51)
    if k=='Patchwork':
        for j in range(10):fx.strike(5.24+j*.223,1200-47*j,.021,d.ICE,.46)
    if k=='Soulbound':fx.chord([0,7,14,16,19],.42,.18,11.65,'bell',1.55)
    fx.strike(0,247,.14,d.BRONZE,.36)
    for j,t in enumerate(markers):
        final=t==hit
        kind=mat
        if k=='Soulbound':kind='coin' if t<3.6 else 'wood' if t<6.5 else 'static' if t<10 else 'bell'
        if k=='Patchwork' and t>4:kind='clay' if j%2 else 'thread'
        if k=='Caldera' and t<4:kind='rock'
        if k=='Secret':kind=['glass','ice','bell','coin','glass','hide','hide','hide','hide','rock'][j]
        if k=='Caldera' and t>=4:kind='flame' if j%2 else 'rock'
        prev=markers[j-1] if j else 0
        span=min(.89,(t-prev)*.81)
        if final or j%2==0:fx.air(t-span,span,258,3820,.49 if final else .18,.89)
        material(fx,kind,t,185*2**(theme[j%8]/12+1),min(1.7,dur-t),1.12 if final else .48)
        if j%2 or final:fx.crush(t,78,.94 if final else .45)
        fx.grains(t,.58,1540,17 if final else 5,d.ICE,.29 if final else .14)
    if k=='Secret':
        fx.strike(10.1,660,.42,d.BRONZE,.72)
        fx.chord([0,7,12],.49,.058,11.5)
    if k=='Evolution':fx.strike(3.97,740,.18,d.BRONZE,.81)
    if k=='SecretTrait':fx.air(2.1,2.49,2300,215,.71,.17)
    out=[]
    for c in (bed,fx):
        x=c.x
        stereo=np.stack([x.copy(),x.copy()],axis=1)
        for j in range(8):
            delay=round((.037+.043*j)*SR)
            stereo[delay:,j%2]+=x[:-delay]*.27*.81**j
        if k=='Secret':
            stereo[int(6.92*SR):7*SR]*=np.linspace(1,0,round(.08*SR))[:,None]
            stereo[7*SR:int(7.6*SR)]=0
            stereo[int(7.6*SR):int(7.6*SR)+440]*=np.linspace(0,1,440)[:,None]
        out.append(stereo)
    return out
def shows():
    cut=Bank('Shows')
    for k,args in rolls.items():
        bed,fx=scene(k,*args)
        x=finish(.73*bed+fx)
        if k in ['MythicTrait','SecretTrait','Evolution']:cut.add(k,x,.34,3)
        else:
            b=Bank('Roll'+k)
            b.add('Roll'+k,x,.38,3)
            b.save(True)
    for id,(k,*args) in drops.items():
        bed,fx=scene(k,*args)
        cut.add('DropScore'+k,finish(bed),.245,3,setting='musicVolume')
        cut.add('DropScene'+k,finish(fx),.42,3)
    cut.save()
    b=Bank('Details')
    for k,n,dur in [('MythicSparkle',1,1.8),('SecretCrackle',3,.2),('EvolveAbsorb',5,.25),('TraitClick',3,.095),('ShrineTwinkle',3,.4),
        ('Windup',1,.8),('Whoosh',1,.25),('Chime',1,.4),('QMark',1,.2),('Confirm',1,.3),('Impact',1,1.18),('RiseTone',1,1.3),
        ('DarkPulse',1,.62),('SecretChime',1,1.85),('Accent',1,.61),('Push',1,.51),('TraitRiser',1,1.6),('TraitSweep',1,.56),
        ('TraitScatter',1,.51),('TraitPop',1,.18),('TraitReveal',1,.9),('TraitBlackout',1,.35)]:
        for i in range(n):
            key=k+(str(i+1) if n>1 else '')
            c=Cue(key,dur)
            if k in ('TraitClick','TraitPop','SecretCrackle','Impact','DarkPulse','TraitBlackout'):
                c.strike(0,720 if dur<.25 else 157,.021,d.HIDE,.77)
                c.grains(0,dur*.7,1340,3+i,d.STEEL,.35)
                if dur>.3:c.crush(0,85)
            elif k in ('Windup','RiseTone','Whoosh','TraitRiser','TraitSweep','Push','TraitScatter'):
                c.air(0,dur,360,4200,1,.74)
                c.glide(0,dur,230,562,.29,.45)
            else:
                c.chord([i*2,7+i*2,12+i*2],.78,dur*.185,0,'glass')
                c.grains(0,dur*.76,1397,7,d.ICE,.24)
            b.add(key,c.done(),.07 if k=='TraitClick' else .16,3)
    b.save()
def previews(stage='04'):
    v=first('rolls',stage)
    for r in sheet('other'):
        if r[0]=='shows' and r[1] in ('Evolution','MythicTrait','SecretTrait','SecretEclipse') or r[1].startswith('Roll_'):
            v.cue(r[1].replace('Roll_','Roll').replace('SecretEclipse','RollSecret'),float(r[5]))
    v.save()
    for id,(k,*_) in drops.items():
        v=Preview('drop_'+id,stage)
        for prefix in ['DropScore','DropScene']:v.cue(prefix+k,0)
        v.save()
if __name__=='__main__':
    shows()
    previews()
