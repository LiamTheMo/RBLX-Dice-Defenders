"""Ring orbit prototype. Frame: die at origin, Y=up-ish world; camera 60 studs away on +Z (toward viewer).
Position(t) = C(t) + R*(cos(th) u + sin(th) v); plane normal n(t) precesses on a cone about n0; C(t) is a small ellipse.
Die = rounded box half 5, bevel 0.95, rotated arbitrarily (clearance is checked over many die orientations)."""
import numpy as np
rng = np.random.default_rng(1)
MIN_CLEAR = 0.6
def rx(a): c,s=np.cos(a),np.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def rz(a): c,s=np.cos(a),np.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def rot_axis(k,a):
    k=k/np.linalg.norm(k); K=np.array([[0,-k[2],k[1]],[k[2],0,-k[0]],[-k[1],k[0],0]])
    return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
D=np.radians
# name: R, tube radius (half of larger section dim), base normal, spin period s, precession cone deg/period s, centre ellipse (a1,a2) on axes e1,e2, period s, phase
RINGS = {
 "GoldA":  dict(R=15.2, tube=1.15, n0=rx(D(7))@[0,0,1],   spin=8.0, cone=65, pper=12.0, amp=(3.0,5.0), cper=6.0,  ph=0.0, dirn=+1),
 "GoldB":  dict(R=12.4, tube=0.95, n0=rx(D(-62))@rz(D(55))@[0,0,1], spin=8.0, cone=45, pper=6.0, amp=(1.5,2.6), cper=4.0, ph=2.0, dirn=+1),
 "Purple": dict(R=9.6,  tube=0.90, n0=rx(D(45))@rz(D(-30))@[0,0,1], spin=4.0, cone=40, pper=3.0, amp=(0.0,0.0), cper=3.0, ph=1.0, dirn=+1),
}
CAM = np.array([0.0, 0.26, 0.966]); CAM/=np.linalg.norm(CAM)   # unit vector die->camera
E1 = np.cross([0,1,0],CAM); E1/=np.linalg.norm(E1); E2=np.cross(CAM,E1)  # screen x, screen y

def frame(p, t):
    n0=np.asarray(p["n0"],float); n0/=np.linalg.norm(n0)
    perp=np.cross(n0,[0,1,0]); 
    if np.linalg.norm(perp)<1e-3: perp=np.cross(n0,[1,0,0])
    perp/=np.linalg.norm(perp)
    # tilt n0 by cone angle toward perp, then swing around n0 -> precession
    n=rot_axis(n0,p["dirn"]*2*np.pi*t/p["pper"])@(rot_axis(perp,D(p["cone"]))@n0)
    u=np.cross(n,CAM); 
    if np.linalg.norm(u)<1e-3: u=np.cross(n,[1,0,0])
    u/=np.linalg.norm(u); v=np.cross(n,u)
    # centre: ellipse along screen-x (E1) and depth (CAM)  -> ring body sweeps in front of / behind the die
    a1,a2=p["amp"]; w=2*np.pi*t/p["cper"]+p["ph"]
    c=a1*np.cos(w)*E1+a2*np.sin(w)*CAM
    return c,u,v,n

def sdf_rbox(q, half=5.0, r=0.95):  # q (...,3) in die frame
    b=half-r; d=np.abs(q)-b
    return np.linalg.norm(np.maximum(d,0),axis=-1)+np.minimum(np.max(d,axis=-1),0)-r

def run(mults=(0.5,1,1.5,2,3,4), n_dice=12, npts=2000, nt=240):
    th=np.linspace(0,2*np.pi,npts,endpoint=False)
    Ds=[np.eye(3)]+[rot_axis(rng.normal(size=3),rng.uniform(0,2*np.pi)) for _ in range(n_dice)]
    out={}
    for name,p in RINGS.items():
        per=np.lcm.reduce([int(round(x*10)) for x in (p["spin"],p["pper"],p["cper"])])/10  # common period (s) of scalar phases
        worst=1e9; sg=[]; 
        for m in mults:
            T=np.linspace(0,per/m,nt,endpoint=False)*m   # time*m covers one full period at speed m (geometry is time-scale invariant)
            Tm=T  # scaled time
            for t in Tm:
                c,u,v,n=frame(p,t)
                pts=c+p["R"]*(np.cos(th)[:,None]*u+np.sin(th)[:,None]*v)
                for Dm in Ds[:: (1 if m in (1,4) else 4)]:   # all dice at 1x/4x, subset otherwise
                    worst=min(worst,float((sdf_rbox(pts@Dm)-p["tube"]).min()))
        # depth analysis (1x): within die silhouette (screen radius 6) is ring in front (+) or behind (-)?
        T=np.linspace(0,per,1200,endpoint=False); s=[]; cs=[]
        for t in T:
            c,u,v,n=frame(p,t); pts=c+p["R"]*(np.cos(th)[:,None]*u+np.sin(th)[:,None]*v)
            sx=pts@E1; sy=pts@E2; d=pts@CAM; inside=(sx**2+sy**2)<6.0**2
            s.append(0 if not inside.any() else np.sign(d[inside].mean())); cs.append(np.sign(c@CAM))
        s=np.array(s); nz=s[s!=0]
        out[name]=dict(worst=worst,front=float((s>0).mean()),behind=float((s<0).mean()),none=float((s==0).mean()),
                       flips=int((np.diff(nz)!=0).sum()),period=per,cflips=int((np.diff(np.array(cs))!=0).sum()))
    return out
if __name__=="__main__":
    r=run()
    for k,v in r.items(): print(k,{a:(round(b,3) if isinstance(b,float) else b) for a,b in v.items()})
    assert all(v["worst"]>=MIN_CLEAR for v in r.values()), "clearance violated"; print("OK >= 0.6")
