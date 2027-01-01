"""Second arrangements with composed bridges and an independent rhythm section per raid."""
from astra_score import *
from astra_audio import Cue, d
import astra_score as score
from render_cinematics import place
BRIDGES=[
 [[3,2,-2,0],[5,3,2,-2],[8,5,3,0],[7,5,-1,2]],
 [[8,7,5,1],[0,-5,-7,-11],[5,8,12,13],[7,1,0,-5]],
 [[10,9,7,3],[12,10,9,5],[6,7,10,12],[15,12,10,7]],
 [[1,-5,0,-7],[8,5,1,0],[7,8,12,13],[5,1,0,-5]],
 [],[[3,6,7,10],[12,7,3,0],[6,3,0,-2],[7,6,3,-1]]]
def arrange(name,boss=False,stage=0):
    world=list(CHARTS).index(name)
    tonic,bpm,bars,lead,reply,roots,theme=CHARTS[name]
    if boss:bpm+=16;bars+=8
    beat=60/bpm
    length=round(4*beat*bars*SR)
    mix=np.zeros((length+4*SR,2))
    seed(name+str(stage)+str(boss))
    if stage:
        lead,reply=[('pluck','glass'),('horn','bow'),('drive','reed')][stage-1]
    pad=['bow','pluck','keys','bell','',('glass','bow','pulse')[stage-1]][world]
    bstart=bars-16 if bars<=40 else bars-24
    hook=8 if bars<=40 else 16
    for b in range(bars):
        i=b%8
        intro=b<4
        rise=4<=b<hook
        hush=bstart<=b<bstart+6
        turn=bstart+6<=b<bstart+8
        last=b>=bars-8
        full=not (intro or rise or hush or turn)
        r=roots[(i+(4 if rise or hush else 0))%8]
        if hush:r=[-9,-7,-4,-5,-9,-2][b-bstart]
        gain=.76 if intro or hush else .85 if rise else 1.02 if last else .94
        def put(x,t,g,p=0):
            place(mix,x,(b*4+t)*beat,g*gain,p)
        def note(v,m,t,l,g,p=0):
            put(sample(v,m+tonic,int(l*beat*1000),(b+int(t*4))%3),t,g,p)
        def kit(v,pattern,g,p=0):
            for j,t in enumerate(pattern):put(drum(v,(j+b)%3),t,g*(1 if j==0 else .78),p)
        if stage==1:
            # Ratchets slow into brass coin stops.
            if i in [0,4]:
                c=Cue('reel'+str(b),1.36)
                for j in range(15):c.strike(.027*j+.003*j*j,860+33*j,.012,d.BRONZE,.62)
                c.strike(.992,1750,.11,d.ICE)
                put(c.done(),0,.75,.25)
            for j,m in enumerate([0,7,12,15,19,15,12,7] if i%2==0 else [10,7,3,0,3,7,10,12]):
                if not hush or j%3==0:note('glass',r+m,j*.5,.41,.25,.5-j/7)
        if stage==2:
            if i%2==0:
                c=Cue('court'+str(b),1.18)
                for t in [0,.33,.82]:
                    c.strike(t,363,.041,(1,2.46,3.71),1.4)
                    c.crush(t,126,.89)
                put(c.done(),0,1.37)
            note('horn',r-12,0,2.65,.36,-.27)
            note('bow',r-5,.5,2.8,.23,.46)
        if stage==3:
            if b%4==0:
                c=Cue('storm'+str(b),1.32)
                c.air(0,1.32,5700,143,1,.062)
                c.grains(0,.43,3140,26,d.ICE,.36)
                c.crush(.094,71,1.5)
                put(c.done(),0,1.05)
            kit('hat',[0,.25,.75,1.25,1.75,2.25,2.5,3.25,3.75],.12,.36)
            note('drive',r-24,0,1.42,.42)
            note('sub',r-24,1.75,1.94,.54)
        if intro or hush:
            cell=BRIDGES[world][b%4]
            if intro:cell=[[0,7,3,2],[7,1,0,5],[3,7,10,9],[7,1,0,-5],[],[0,3,6,7]][world]
            note('keys' if world!=0 else 'bow',r-12,0,4.1,.22,.32)
            if boss:kit('deep',[0,2.75] if i%2 else [0],.41)
            rhythm=[0,1.75,2.25,3.5] if hush else [0,2.5]
            for j,t in enumerate(rhythm):
                m=cell[(j+b)%4]
                note(reply if hush else pad,m,t,1.64 if j==0 else .72,.32,-.24)
                if hush and i%2:note('keys',m+7,t+.32,.82,.16,.51)
            if b==3:kit('rim',[2,2.75,3.5,3.75],.17)
            continue
        if turn:
            for j in range(8 if b==bstart+6 else 14):
                kit('skin' if world!=2 else 'snare',[j*(.5 if b==bstart+6 else .25)],.08+.021*j)
            note('bow',-5,0,3.34,.35)
            note(reply,7,0,3.27,.29,.26)
            continue
        if b==hook or last and not i:kit('dust',[0],.25)
        if not rise or b>=hook-4:
            kicks=[[0,1.5,2.75],[0,2.5],[0,.75,2.5,3.25],[0,1.75,3.5],[],[[0,1.75,2.5],[0,2.75],[0,.75,1.75,2.5,3.75]][stage-1]][world]
            kit('deep' if world in (0,1) or stage==2 else 'kick',kicks,.65)
            kit('rim' if world==1 else 'skin' if world==0 or stage==2 else 'snare',
                [2] if world==3 or stage==2 else [1.5,3.5] if world==1 else [1,3],.33,-.21)
            if boss or last:kit('kick',[.75,2,3.5],.38)
            if world in (2,5):kit('hat',np.arange(.5,4,.5),.074,.53)
            if i%4==3:kit('high',[2.75,3.25,3.5,3.75],.22,.38)
        if world==2:
            for t,m in [(0,0),(.76,12),(1.25,10),(1.77,0),(2.5,7),(3.25,12),(3.77,10)]:
                note('slap',r-24+m,t,.43 if m else .67,.46)
            for t in [.51,1.53,2.78,3.53]:
                for m in [3,7,10]:note('chop',r+m,t,.22,.17,-.4)
        else:
            note('sub' if world in (3,5) else 'bass',r-24,0,3.75,.39)
            note('pulse',r-24,2.5,1.32,.25)
        for j,m in enumerate([0,7,12,0,7,12,15,7] if i%2==0 else [0,12,7,15,12,7,0,7]):
            if rise and j%2 and b<hook-4:continue
            if world in (0,1):note('pluck' if world==1 else 'spiccato',r+m-12,[0,.38,.76,1.52,1.9,2.28,3,3.48][j] if world==1 else j*.5,.45,.23 if j%3==0 else .15,(-1)**j*.45)
            elif world==3 and j%2==0:note('keys',r+m-12,j*.5,1.37,.28,-.4)
        if world==3 and full:note('drive',r-24,0,1.75,.23,.31)
        if full:
            for j in (0,7,12):note('keys' if world in (2,5) else 'bow',r+j-12,0,4.12,.14,(j-6)/10)
        phrase=theme.split()[(i+(4 if rise else 0))%8]
        if rise and b<hook-4:phrase=phrase[:4]
        for j,ch in enumerate(phrase):
            if ch in '._':continue
            l=1
            while j+l<len(phrase) and phrase[j+l]=='.':l+=1
            m={'y':-2,'z':-1}.get(ch,int(ch,16) if ch not in 'yz' else 0)
            v=reply if rise or i%4==3 or (full and not last and (b-hook)//8%2) else lead
            at=j*.5
            note(v,m-(12 if v=='drive' else 0),at,l*.49+.06,.39 if v!='pluck' else .53,-.08)
            if full:note('horn' if world!=1 else 'pluck',m-12,at+.025,l*.5,.22,.29)
            if last:
                note('wind' if world!=3 else 'keys',m+12,at+.012,l*.47,.185,.42)
                note('glass',m+12,at+.25,.75,.126,-.57)
        if last or (full and b>=bstart+8):
            for j,m in enumerate(BRIDGES[world][i%4]):
                note('stroke' if world!=2 else 'drive',m-12,j+.38,.43,.19,-.35)
        if boss:kit('high',[.5,1.25,2.5,3.75],.16,.45)
    x=mix[:length]
    x[:len(mix)-length]+=mix[length:]
    for j in range(2):
        a=x[:,j].copy()
        for delay,g in [(.071+.016*j,.12),(.75*beat,.128),(1.5*beat,.056)]:
            x[:,j]+=g*np.roll(a,round(delay*SR))
        a=dsp.band(np.r_[x[-SR:,j],x[:,j]],38,13900)
        if boss or stage:a-=.43*dsp.band(a,980,4100)
        x[:,j]=a[SR:]
    return x-x.mean(axis=0)
if __name__=='__main__':
    for i,name in enumerate(CHARTS):
        if i in (4,6):continue
        for j in ([0,1] if i<4 else [1,2,3]):
            title=(('Boss_W'+str(i+1) if i<4 else name+str(j)) if j else name)+'_Arc'
            if len(sys.argv)>1 and title not in sys.argv:continue
            master(title,arrange(name,i<4 and j==1,j if i==5 else 0))

