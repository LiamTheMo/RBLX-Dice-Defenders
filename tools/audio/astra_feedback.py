from astra_audio import *

durations=dict(zip([r[1] for r in sheet('other') if r[0]=='new'],
    [.25,.3,.6,1.8,1.2,.7,.58,.9,.104,.15,.35,.18,.11,.13,4,.9,.4,.16,.16,.18,.15,.16,.16,.16,.18,.16,.15]))
durations.update(Upgrade=.2,SummonDie=.3,EnemyDown=.12,EliteDown=.5,StatusTether=.17,ClashPulse=2)
counts=dict(MergeSnap=5,MergeCall=3,PunchSwing=4,PunchHit=5,PunchBig=3,CoopReady=2,
            EnemyDown=5,SummonDie=4,Upgrade=3,BondLink=3,JokerCopy=3,PopupSwitch=3,UiClick=4,
            UiHover=3,UiOpen=3,UiClose=3,RewardBurst=3,RewardScatter=3,RewardPlop=3,RevealTick=3,WaveStart=3)
wood=(1,2.35,4.28,6.02)
pure=(1,2,3,4)
statuses=dict(Freeze=(1670,d.ICE,5),Stun=(1080,d.BRONZE,3),Root=(260,wood,6),
              Vulnerable=(680,d.STEEL,6),Weak=(360,pure,0),Poison=(540,pure,2),Burn=(170,d.HIDE,8),
              Slow=(220,pure,0),Pull=(470,wood,1),Link=(965,d.STEEL,2),Tether=(560,d.BRONZE,1))
tones=dict(DuoReady=[0,7,14],CloseCall=[-5,0,4,12],CoopFound=[4,7,14,16,19],
           UiEquip=[-5,7,12],MarketBuy=[0,7,16,19],LevelUp=[0,4,7,12,19,16,24],
           WaveStart=[-12,-5,0],WaveClear=[-5,0,4,7,12],MiniBossSpawn=[-19,-12,-11],
           BossWaveWarning=[-12,-6,-12,-13],Victory=[0,4,7,12,7,12,16,19,24],
           GameOver=[7,5,2,0,-5],Defeat=[3,0,-2,-5,-9,-12],MergeDenied=[-3,-9],
           UiError=[2,-3],MarketSoldOut=[-2,-6],EnemyLeak=[-5,-12],RevealTotal=[7,12])
def make(k,i,dur):
    c=Cue(k+str(i),dur)
    f=c.flex
    if k=='MergeSnap':
        c.strike(0,860*f,.016,wood,.86)
        c.strike([.027,.021,.032,.017,.035][i],401,.041,wood,1,.35)
        c.crush(.034,134,.72)
        c.grains(.041,.057,1740,3+i,d.BRONZE,.27)
    elif k=='MergeCall':
        c.glide(0,.23,285,732,.45,1.9)
        c.air(0,.27,600,4900,.32,.52)
        c.chord([[0,7,12],[4,9,16],[7,12,19]][i],.6,.048,.041)
    elif k=='DuoMerge':
        c.chord([0,7,14],.68,.083)
        c.chord([19,16,12],.65,.072,.065,'pluck')
        c.air(0,.382,180,4700,.57,.89)
        c.crush(.399,87,1.55)
        c.grains(.408,.76,1550,29,d.BRONZE,.33)
        for m in (-12,0,7,16):c.chord([m],.52,0,.4,'horn',1.12)
    elif k=='BondLink':
        c.strike(0,586,.19,d.ICE)
        c.strike(.085,438,.21,wood)
        for a in (290,604):c.glide(.062,.57,a,440,.51,.7,.09)
        c.chord([7,14,19],.52,.073,.46,'keys')
        c.grains(.28,.43,1930,13,d.ICE,.16)
    elif k=='JokerCopy':
        for j in range(6+i):c.air(j*.032,.055,4100,660,.37)
        c.glide(.083,.29,300,960,.5,.8,.7)
        c.strike(.387,498,.045,wood,1.2,.64)
        c.air(.39,.18,5000,1100)
        c.chord([12,19],.4,.04,.42)
    elif k in ('DangerAlert','ClashPulse'):
        for j in range(4 if k=='ClashPulse' else 1):
            for off,g in [(0,1),(.154,.68)]:
                c.crush(j*.5+off,92,.52*g)
                c.glide(j*.5+off,.29,237,157,.5*g,4,.19)
    elif k=='PunchSwing':
        c.air(0,dur,650*f,3100*f,1,.28+.085*i)
        c.glide(0,dur,430*f,136,.42,3)
    elif k in ('PunchHit','PunchBig','EnemyDown','EliteDown') or 'DiceHit' in k:
        big=k in ('PunchBig','EliteDown')
        c.crush(0,(87 if big else [142,192,124,152,177][i%5])*f)
        if k=="PunchHit":
            c.air(0,.047,5400,614,.5+i*.097,.08)
            c.strike(.006,241+29*i,.011+i*.003,d.HIDE,1,.66)
            c.x*=np.exp(-d.clock(dur)*(3+i*1.4))
        c.strike(.005+i*.002,372,.022,wood,.69,.82)
        c.grains(.014,.053,780,2+i,d.HIDE,.23)
        if big:c.air(.038,.28,3700,190,.66)
        if 'Enemy' in k:c.glide(.01,.096,740,152,.74)
    elif k.startswith('Status'):
        s=k[6:]
        a,m,n=statuses[s]
        c.strike(0,a,.025,m,.73,-.65 if s=='Poison' else .04)
        c.grains(.009,.084,a*1.43,n,m,.41)
        if s in ('Weak','Burn'):c.air(0,dur,4200,350,.95)
        elif s in ('Slow','Pull','Tether'):c.glide(0,dur,a,a*(.31 if s=='Slow' else 2.5),1)
        else:c.strike(.049,a*(1.5 if s!='Link' else .72),.016,m,.52)
    elif k=='CoopSearch':
        for j,m in enumerate([0,7,14,7]):
            c.chord([m],.39,.1,j,'keys',1.32)
            c.air(j,.95,440,1380,.073,.6)
        t=d.clock(4)
        c.x+=.084*np.sin(2*np.pi*294*t)*(.63+.35*np.cos(np.pi*t))
        return finish(c.x,loop=True)
    elif k in ('UiHover','UiClick','RevealTick','PopupSwitch') or k.startswith('UiPop'):
        c.strike(0,(1050 if k=='UiHover' else 633)*f,.012,wood)
        c.glide(.004,dur*.84,470*f,920*f if k!='UiClick' else 286,.62,3,.11)
        if k=='PopupSwitch':c.air(0,.105,5100,1700,1.25,.48)
    elif k in ('UiOpen','UiClose','PopupOpen','PopupClose','FlashVanish','FlashArrival','HologramTeleport','RevealWhoosh'):
        up=k in ('UiOpen','PopupOpen','FlashArrival','HologramTeleport')
        c.air(0,dur,490 if up else 4600,3900 if up else 490,.83,.3+i*.09)
        c.strike(0,550*f,.024,wood,.51)
        c.glide(0,dur,317 if up else 662,542 if up else 323,.21,3,.09)
        c.chord([4,12] if up else [7,0],.35,.046)
        if 'Flash' in k:c.grains(.03,.13,1754,13)
    elif k in ('Upgrade','CoopReady','SummonDie'):
        c.strike(0,512*f,.022,wood)
        c.crush(.023,180,.6)
        c.chord([0,7] if i==0 else [4,12] if i==1 else [7,16],.76,.04,.02)
    elif k.startswith(('RevealCharge','RewardBurst','RewardScatter')):
        c.air(0,dur,334,6490,.8,.82)
        c.glide(0,dur,230,620,.14,.5)
        if k.endswith("Secret"):
            c.x*=.37
            c.chord([0,7,12,19,24],.48,.079,0,"seal")
            c.air(.22,.41,120,3700,.72,.89)
            c.x[int(.64*SR):]=0
        elif k.endswith("Mythic"):
            c.chord([12,5,0,-5],.49,.093,0,"pluck")
            c.air(.1,.41,2700,150,.69,.8)
        c.grains(0,dur*.93,1280,round(41*dur))
    elif k.startswith('RevealSlam') or k=='RevealStamp':
        c.crush(0,120*f)
        c.strike(.017,288,.052,wood)
        c.grains(.017,dur*.48,1290,9)
        if dur>1:
            c.air(0,dur*.81,4500,280,.58)
            c.chord(([0,4,7,12] if dur==1.2 else [12,7,15,19,24] if dur==1.5 else [0,7,14,16,19,26]),.59,.082,.05,'pluck')
            c.chord([-12,-5,0],.34,.02,.1,'bow',dur*.8)
    elif k.startswith(('Reward','Reveal')) and k not in tones:
        material=next((a for a in ['Coin','Gem','Crystal','Xp','Token','Die','Potion','Plop'] if a in k),'Item')
        a,m={'Coin':(1174,d.BRONZE),'Gem':(1479,pure),'Crystal':(1760,d.ICE),'Xp':(587,pure),
             'Die':(440,wood),'Potion':(742,pure),'Token':(880,d.STEEL),'Plop':(228,wood),'Item':(587,d.HIDE)}[material]
        c.strike(0,a,dur*.18,m,1,-.55 if material in ('Potion','Plop') else .016)
        c.strike(.032*f,a*1.5,dur*.14,m,.52)
        if material in ('Xp','Gem','Potion'):c.glide(0,dur,a*.59,a*1.5,.84,3,.14)
        else:c.grains(.011,dur*.55,a*1.4,4,m,.26)
    else:
        notes=tones[k]
        c.crush(0,124,.6)
        c.chord(notes,.78,dur*.56/len(notes),.008,'horn' if dur>1 else 'glass',min(.88,dur*.56))
        if dur>.5:
            c.chord(notes,.41,dur*.56/len(notes),.042,'pluck')
            c.air(0,dur*.56,510,3250,.24)
            c.strike(dur*.56,147,dur*.075,d.BRONZE,.51)
    return c.done(k in ('DuoMerge','Victory','Defeat','GameOver','LevelUp') or k.startswith('RevealSlam') and dur>1)

if __name__=='__main__':
    banks=[Bank('Feedback'),Bank('Celebration'),Bank('Search')]
    for group,k,_,length,*rest in sheet('other')+[['new','StatusTether','','']]:
        if group not in ('new','menu','rewards','match'):continue
        for i in range(counts.get(k,3 if k.startswith('Status') else 1)):
            x=make(k,i,durations.get(k) or float(length))
            bank=banks[2 if k=='CoopSearch' else x.ndim-1]
            gain=.072 if k.startswith('Status') or k in ('UiHover','PunchSwing','RevealTick','CoopSearch') else .115 if k.startswith(('PunchHit','EnemyDown','UiPop','RewardCollect','DiceHit')) else .32
            bank.add(k+('_'+str(i+1) if i else ''),x,gain,1 if gain<.1 else 3 if group=='rewards' or x.ndim==2 else 2,looped=k=='CoopSearch')
    for b in banks:b.save(b.name=='Search')

