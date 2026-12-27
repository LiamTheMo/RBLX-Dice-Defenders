from astra_boss import *
beds={
'RiftAmbience':(94,795,73,'flame',12),'RoomsAmbience':(170,1173,110,'wood',7),
'SpiralAmbience':(420,3780,165,'orbit',5),'SchoolAmbience':(410,2580,196,'bark',5),
'SchoolGatePortal':(107,710,98,'mist',9),'ShibuyaAmbience':(81,659,55,'rock',9),
'MetroHum':(128,410,77,'iron',3),'CullingAmbience':(335,1908,155.56,'swarm',6),
'BarrierGate':(560,2100,311.12,'static',13),'MarketStall':(625,3400,293.66,'coin',8),
'AfkChamber':(456,1850,147,'glass',6),'StationLoop':(424,2340,220,'bell',7),
'BurnLoop':(90,1483,118,'flame',28)}
def ambience(k):
    a,b,f,mat,n=beds[k]
    c=Cue(k,32)
    t=d.clock(32)
    u=t/30
    c.x+=(.019 if k in ("ShibuyaAmbience","RiftAmbience","BurnLoop") else .005)*d.noise(t,a,b)*(.69+.26*np.cos((n%4+2)*6.28*u))
    c.x+=.006*d.noise(t,90,422)*(.7+.2*np.sin(6.28*u*4))
    for j in range(3):
        ph=d.phase(f*[1,1.503,2.008][j]*(1+.009*np.sin(6.28*u*(j+1))))
        c.x+=.012*np.sin(ph)*(.61+.32*np.sin((j+3)*6.28*u))
    for i in range(n):
        at=(i+c.rng.uniform(.1,.89))*30/n
        material(c,mat,at,f*c.rng.uniform(1.1,3.8),c.rng.uniform(.43,1.83),.057)
        if k=='SchoolAmbience':
            c.glide(at,.128,2510,3120,.022)
            c.glide(at+.18,.116,2840,2040,.023)
        if k in ('MarketStall','RoomsAmbience','RiftAmbience'):c.grains(at,.44,775,6,d.HIDE,.026)
        if k in ('StationLoop','AfkChamber'):c.chord([0,7,16],.053,.375,at,'keys',1.8)
        if k=='MetroHum':c.air(at,2.77,785,159,.16,.55)
    # Let the environmental events take the foreground in the gaps between phrases.
    if k=='RoomsAmbience':
        for at in [1,8.4,19,23]:
            c.air(at,1.6,910,238,.071,.42)
            c.strike(at+.98,438,.071,(1,2.3,4.1),.13)
    if k=='SpiralAmbience':
        for at in [.9,8,22]:
            c.glide(at,1.8,487,739,.036,1,.093)
            c.glide(at+.8,1.65,762,440,.034,1,.12)
    if k in ('CullingAmbience','BarrierGate'):
        for at in np.arange(.44,30,60/172*4):
            c.strike(at,622,.043,d.STEEL,.038)
    if k in ('StationLoop','AfkChamber','SchoolAmbience','MarketStall'):
        for j in range(6):
            c.chord([0,7,14] if j%2 else [4,12,19],.082,.42,.3+5*j,'keys' if k!='MarketStall' else 'glass',2.61)
    if k in ('RiftAmbience','BurnLoop','ShibuyaAmbience'):
        c.grains(0,30,471,165,d.HIDE,.097)
        for at in [.41,10.2,22.65]:c.air(at,3.85,131,739,.079,.33)
    x=c.x[:30*SR]
    w=np.linspace(0,np.pi/2,2*SR)
    x[:2*SR]=x[:2*SR]*np.sin(w)+c.x[-2*SR:]*np.cos(w)
    b=Bank(k)
    b.add(k,finish(x,loop=True),.085,1,looped=True,setting='ambienceVolume')
    b.save(True)
def burn():
    b=Bank('Burn')
    for k,dur,mat in [('BurnIgnite',.9,'flame'),('BurnWarn',1.6,'static'),('BurnPipLost',.8,'rock'),('BurnDouse',.9,'steam')]:
        c=Cue(k,dur)
        material(c,mat,0,298,dur,.78)
        c.air(0,dur,3200,184,.72,.12)
        if k=='BurnPipLost':c.crush(0,126)
        b.add(k,warning(k,['flame','rock',152],dur) if k=='BurnWarn' else c.done())
    b.save()
if __name__=='__main__':
    for name in sys.argv[1:] or beds:ambience(name)
    burn()
