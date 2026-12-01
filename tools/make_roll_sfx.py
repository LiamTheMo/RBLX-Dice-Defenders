"""Layered roll-menu sound design, one full-length mix per rarity, timed to
Assets/UI/new/roll menu/rolling animation/storyboard.md (t=0 is the Roll press, files end at the reward UI).
Layers: wind whirr, magical wind-up tone, front/behind ring whooshes (panned), rarity-tinted sparkles,
platform pulses, colour-change riser + note accents (ascending E-G-C-E per stage), radial pulse + rarity chime,
camera-push whoosh, reward confirm. Secret adds a tension drone, three '?' pops, a hard cut at the blackout,
then a separate dark sequence (outline, particle dissolve, red-backlit reveal)."""
import numpy as np, soundfile as sf
from scipy.signal import fftconvolve, lfilter
SR = 44100
OUT = 'Assets/SFX/game/rolling anim/'
rng = np.random.default_rng(11)
PENT = [1, 9/8, 5/4, 3/2, 5/3, 2, 9/4]
NOTE = {'silver': 1046.5, 'blue': 659.25, 'purple': 783.99, 'gold': 1046.5, 'pink': 1318.5}

# ---------- primitives (all mono, return arrays) ----------
def tt(d): return np.arange(int(d*SR))/SR

def svf(x, f, q, mode='bp'):
    f = np.broadcast_to(np.asarray(f, float), x.shape)
    F = (2*np.sin(np.pi*np.minimum(f, SR/6)/SR)).tolist(); xs = x.tolist()
    y = [0.0]*len(xs); lo = bp = 0.0
    for i in range(len(xs)):
        lo += F[i]*bp; bp += F[i]*(xs[i]-lo-q*bp)
        y[i] = bp if mode == 'bp' else lo
    y = np.array(y); return y/max(np.abs(y).max(), 1e-9)

def noise_sweep(d, f0, f1, q=.5, mode='bp'):
    t = tt(d); return svf(rng.standard_normal(len(t)), f0*(f1/f0)**(t/d), q, mode)

def bell(f, d, g=1., bright=1.):
    t = tt(d); y = 0
    for r, a, dc in ((1, 1, 1), (2.76, .45*bright, .55), (5.4, .2*bright, .35), (8.93, .1*bright, .2)):
        y = y + a*np.sin(2*np.pi*f*r*t)*np.exp(-t/(d*dc/4.5))
    return g*y*np.minimum(1, t/.003)*np.minimum(1, (d-t)/.02)

def ping(f, d=.3, g=1.):
    t = tt(d); return g*(np.sin(2*np.pi*f*t)+.4*np.sin(5.52*np.pi*f*t)*np.exp(-t*20))*np.exp(-t*9/d)*np.minimum(1, t/.002)

def thump(f0, f1, d, g=1.):
    t = tt(d); f = f1+(f0-f1)*np.exp(-t*18)
    return g*np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/(d/4))*np.minimum(1, t/.004)

def pad(freqs, d, att=.5, rel=.5, H=6, g=1.):
    t = tt(d); y = np.zeros_like(t)
    for f in freqs:
        for c in (-7, 0, 6):
            ph = 2*np.pi*f*2**(c/1200)*t+rng.uniform(0, 6.28)
            for k in range(1, H+1): y += np.sin(k*ph)/k**1.3
    return g*y*np.minimum(1, t/att)*np.minimum(1, (d-t)/rel)/(len(freqs)*3)

class Mix:
    def __init__(s, total):
        s.n = int(total*SR); s.m = np.zeros((2, s.n)); s.c = np.zeros((2, s.n)); s.v = np.zeros((2, s.n))
    def add(s, bus, x, t0, pan=0., g=1., send=0.):
        a = (np.asarray(pan, float)+1)*np.pi/4
        st = np.stack([np.cos(a)*x*g, np.sin(a)*x*g]); i = int(t0*SR)
        if i >= s.n: return
        j = min(i+st.shape[1], s.n)
        getattr(s, bus)[:, i:j] += st[:, :j-i]
        if send: s.v[:, i:j] += send*st[:, :j-i]
    def render(s, wet=1.2):
        w = np.array([fftconvolve(s.v[k], IR[k])[:s.n] for k in (0, 1)])
        return s.m+s.c+wet*w

def make_ir():
    n = int(2.6*SR); t = np.arange(n)/SR; irs = []
    for _ in range(2):
        x = lfilter([.25], [1, -.75], rng.standard_normal(n)*np.exp(-t/.28)); x[:int(.012*SR)] = 0; irs.append(x)
    ir = np.array(irs); return ir/np.sqrt((ir**2).sum(1, keepdims=True))
IR = make_ir()

# ---------- cue builders ----------
def platform_pulse(M, t, s=1., root=523.25):
    d = tt(.8); M.add('c', np.sin(2*np.pi*np.cumsum(62-20*d/.8)/SR)*np.sin(np.pi*np.minimum(d/.8, 1))**1.5, t, g=.5*s)
    M.add('c', noise_sweep(.35, 500, 2600, .6)*np.sin(np.pi*tt(.35)/.35)**2, t, g=.12*s, send=.3)
    M.add('c', bell(root, 1.0, .12*s), t+.05, send=.7)

def radial(M, t, lvl):
    d = .45+.55*lvl; n = noise_sweep(d, 7000, 400, .6, 'lo')*np.exp(-tt(d)/(d/4))
    M.add('c', n, t, -.4, .22, send=.3); M.add('c', np.roll(n, 700), t, .4, .22)
    M.add('c', thump(75, 38, .5+.4*lvl, .5*lvl), t, send=.2)

CHORD = {'common': [1046.5, 1568], 'rare': [659.25, 987.77, 1318.5], 'epic': [783.99, 1174.7, 1568, 1975.5],
         'legendary': [523.25, 783.99, 1046.5, 1318.5, 1568, 2093], 'mythic': [329.63, 659.25, 830.6, 987.77, 1318.5, 1480, 1661],
         'secret': [880, 1174.7]}
def chime(M, t, key, lvl):
    for i, f in enumerate(CHORD[key]):
        M.add('c', bell(f, 1.2+1.6*lvl, .33*(1-.07*i)), t+.03*i, (i % 3-1)*.35, send=.6)

def stage_cue(M, t, kind, lvl):
    f = NOTE[kind]; rl = .35; u = tt(rl)/rl      # sweep lasts 0.6 s: riser from its start, note lands mid-sweep
    if kind != 'silver':   # colour sweeps across the die surface, rising into the note
        M.add('c', noise_sweep(rl, 500, 5200, .4)*u**2, t, np.linspace(-.9, .9, len(u)), .3, send=.2)
        M.add('c', np.sin(2*np.pi*np.cumsum(f/2*2**u)/SR)*u**1.5, t, g=.22)
    ta = t+rl
    M.add('c', bell(f, 1.5, .5), ta, send=.6); M.add('c', bell(2*f, 1., .22), ta+.01, .3, send=.6)
    M.add('c', thump(130, 65, .3, .3 if kind != 'silver' else .12), ta)
    for k in range(6): M.add('c', ping(2*f*rng.choice(PENT), .3, .12), ta+.02*k+rng.uniform(0, .15), rng.uniform(-.8, .8), send=.5)
    if kind == 'gold':    # glittering run up
        for k, r in enumerate((1, 5/4, 3/2, 2, 5/2)): M.add('c', ping(f*2*r, .5, .18), ta+.05*k, (k-2)*.3, send=.6)
    if kind == 'pink':    # low accent signalling the next stage
        M.add('c', pad([82.4, 123.5], 1.4, .05, .9, 4, .5), ta, send=.3)
        M.add('c', thump(160, 41, 1.0, .6), ta)

def reward(M, t, key, lvl):
    f = CHORD[key][0]; r = 1.5 if key != 'secret' else 4/3
    M.add('c', bell(f, 1.0, .22), t, -.2, send=.5); M.add('c', bell(f*r, 1.3+.6*lvl, .26), t+.09, .2, send=.6)

def fanfare(M, t, notes, lvl, d=2.2):
    """Grand hit: swell in, brass-like stab (+octave), timpani, cymbal wash, rising bell run, glitter."""
    u = tt(.5)/.5; M.add('c', noise_sweep(.5, 800, 8000, .3)*u**2, t-.5, g=.3*lvl)
    M.add('c', pad(notes, d, .03, d*.6, 12, .6*lvl), t, send=.35)
    M.add('c', pad([f*2 for f in notes[:3]], d*.8, .03, d*.5, 8, .28*lvl), t, send=.35)
    cy = noise_sweep(d, 5000, 9000, .2)*np.exp(-tt(d)/(d*.3)); M.add('c', cy, t, -.35, .3*lvl); M.add('c', np.roll(cy, 800), t, .35, .3*lvl)
    for k in range(2): M.add('c', thump(110, 52, 1., .9*lvl), t+.12*k, send=.2)
    for k, f in enumerate(notes): M.add('c', bell(f*4, 2.2, .22*lvl), t+.06*k, (k-2)*.3, send=.8)
    for _ in range(30): M.add('c', ping(1318.5*rng.choice(PENT), .4, .06*lvl), t+rng.uniform(0, d*.8), rng.uniform(-1, 1), send=.6)

def reward_grand(M, t, key, lvl, d=.9):
    f = CHORD[key][0]
    for k, r in enumerate((1, 1.5, 2)): M.add('c', bell(f*r, 1.6+.6*lvl, .3), t+.08*k, (k-1)*.4, send=.7)
    M.add('c', pad([f/4, f/2, f*.75], d, .05, d*.6, 8, .5*lvl), t, send=.3); M.add('c', thump(90, 45, .7, .6*lvl), t)
    for _ in range(14): M.add('c', ping(f*2*rng.choice(PENT), .4, .08), t+rng.uniform(0, d), rng.uniform(-1, 1), send=.6)

def push(M, a, b, lvl):
    d = b-a; u = tt(d)/d; w = noise_sweep(d, 250, 5200, .35)*u**2; g = .55*(.5+.5*lvl)
    M.add('m', w, a, -.5, g); M.add('m', np.roll(w, 900), a, .5, g, send=.1)
    M.add('m', np.sin(2*np.pi*np.cumsum(60+80*u**2)/SR)*u**2, a, g=.3)

# ---------- continuous spin bed ----------
def spin(M, end, pts, lvl, stages, thin, drone):
    n = int(end*SR); t = np.arange(n)/SR
    sp = np.convolve(np.interp(t, *zip(*pts)), np.ones(2205)/2205, 'same'); spc = np.clip(sp, 0, 1.2)
    m = np.exp((spc-.1)/.95*np.log(13))   # ring clock multiplier m(t) from spin-timings.md
    # no noise bed or gliding tone any more; just a soft, steady low pad so the whooshes sit on something
    M.add('m', pad([130.8, 196], end, .6, .2, 3, .1)[:n]*np.minimum(1, t/.3), 0, send=.2)
    if drone:             # Secret: unsettling sub tension that swells and pulses faster
        r = np.clip((t-2.6)/(end-2.6), 0, 1)
        dr = pad([55, 82.4, 110], end, 1.5, .01, 5, 1)[:n]
        M.add('m', dr*r**1.3*.7, 0, send=.1)
    # cartoon spin: one "whoo-eoop" lap per revolution, locked to spin-timings.md / RollCutsceneData. Layers = the die tumble
    # (3.2 rad/s x m = 30.56*m RPM, faded in over shot 1, capped at 48 rad/s = 458 RPM), the purple ring (20*m RPM) and the two gold
    # rings (GoldB 15*m, GoldA 12*m RPM); m = ring clock multiplier. Floors keep the opening from going silent. Pan circles; register climbs with speed.
    fade = np.clip(t/.5, 0, 1)
    for off, base, pan0, rpm, floor, g in ((0., 230, 1, 30.56, .5, 1.9), (np.pi, 160, -1, 20., .35, .7), (np.pi/2, 130, 1, 15., .3, .5), (3*np.pi/2, 110, -1, 12., .25, .5)):   # die loudest; rings behind it
        rev = np.minimum(rpm*m/60*(fade if rpm > 30 else 1), 458/60)
        ph = np.cumsum(np.maximum(floor, rev))/SR*2*np.pi+off; fr = (ph/(2*np.pi)) % 1
        f = base*(1+.35*spc)*2**(1.2*np.sin(np.pi*fr))
        env = (.15+.85*np.sin(np.pi*fr)**1.5)*np.minimum(1, t/.25)
        sw = svf(rng.standard_normal(n), f*1.3, .35)*env
        wh = np.sin(np.cumsum(f)/SR*2*np.pi)*env
        pan = -.8*pan0*np.cos(ph)
        M.add('m', sw, 0, pan, .22*g, send=.15); M.add('m', wh, 0, pan, .07*g, send=.2)
    # sparkles tinted by the current stage
    tq = .1
    while tq < end-.3:
        s = float(np.interp(tq, t, sp)); root = 523.25
        for ts, kind in stages:
            if tq >= ts+.3: root = NOTE[kind]
        M.add('c', ping(root*rng.choice(PENT)*2, .35, .05*(.6+.4*lvl)), tq, rng.uniform(-.9, .9), send=.5)
        tq += rng.exponential(1/((1.5+8*s)*(.6+.4*lvl)))

def question(M, t, f, pan):
    M.add('c', bell(f, 1.0, .5, 1.3), t, pan, send=.5)
    M.add('c', np.sin(2*np.pi*np.cumsum(f/1.5+(f-f/1.5)*np.minimum(tt(.08)/.06, 1))/SR)*np.exp(-tt(.08)*30), t, pan, .35)
    M.add('c', noise_sweep(.04, 2000, 6000, .5)*np.exp(-tt(.04)*80), t, pan, .35)
    M.add('c', thump(220, 90, .2, .4), t)

# ---------- Secret dark sequence (after the blackout) ----------
def secret_dark(M):
    M.add('c', thump(62, 38, .8, .5), 7.2, send=.5); M.add('c', bell(293.66, 2.5, .22, .15), 7.25, send=1.)
    M.add('c', pad([73.4, 110], 3.9, 2., 1.5, 5, .35), 7.2, send=.3)
    for k in range(6):   # thin lines trace the outline
        t0 = 8.0+.15*k; u = tt(.2)/.2
        M.add('c', np.sin(2*np.pi*np.cumsum(2500+3000*u)/SR)*np.sin(np.pi*u)**2, t0, np.linspace(-.7, .7, len(u))*(-1)**k, .09, send=.6)
    for ts, p in ((8.45, -.4), (8.8, .4)): M.add('c', bell(2637, .6, .25), ts, p, send=.8)
    u = tt(1.1)/1.1; M.add('c', np.sin(2*np.pi*np.cumsum(80+90*u)/SR)*u**1.5, 8.0, g=.3)
    for _ in range(9): M.add('c', ping(rng.uniform(3000, 6000), .08, .07), rng.uniform(8.0, 9.1), rng.uniform(-1, 1), send=.5)
    # outline breaks into particles, soft impact, brief pause
    for _ in range(60): M.add('c', ping(rng.uniform(2500, 7000), .12, .09), 9.1+rng.uniform(0, .5), rng.uniform(-1, 1), send=.5)
    M.add('c', thump(90, 35, .5, .8), 9.1); M.add('c', noise_sweep(.15, 3000, 200, .6, 'lo')*np.exp(-tt(.15)*20), 9.1, g=.3)
    M.add('c', pad([146.8, 174.6, 220, 277.2], 1.9, 1., .9, 6, .3), 9.1, send=.3)   # red backlight swell
    u = tt(.55)/.55
    M.add('c', noise_sweep(.55, 400, 7000, .3)*u**2, 9.55, g=.4); M.add('c', np.sin(2*np.pi*np.cumsum(220*4**u)/SR)*u**2, 9.55, g=.25)
    # reveal: deep bell, red radial pulse, arpeggiated bells, brightening pad, glitter
    t = 10.1
    M.add('c', bell(146.8, 4.5, .8, .8), t, send=.6); M.add('c', thump(70, 32, 1.2, 1.), t)
    radial(M, t, 1.)
    for i, f in enumerate((293.66, 440, 698.46, 1108.7, 1318.5)): M.add('c', bell(f, 3., .3-.03*i), t+.045*i, (i-2)*.3, send=.8)
    M.add('c', pad([146.8, 220, 349.2, 554.4, 659.25], 1.9, .15, .9, 10, .4), t, send=.4)
    for _ in range(25): M.add('c', ping(1174.7*rng.choice(PENT), .4, .07), t+rng.uniform(0, .9), rng.uniform(-1, 1), send=.6)
    fanfare(M, t, [146.8, 220, 293.7, 349.2, 440, 554.4], 1.1, 2.6)
    reward_grand(M, 11.5, 'secret', 1., .5)   # confirmation plays as the screen fades back up

# ---------- per-rarity scripts (times from the storyboard's hit-point cheat sheet) ----------
# ring speed (x opening speed) climbs exponentially from the press to the push (storyboard: Common 4.5x ... Mythic 13x);
# bed speed 0.1..1.05 maps log-linearly onto that
def climb(end, tp, rend, secret=False):
    t = np.arange(0, end+.1, .1); out = []
    for x in t:
        if secret: r = 13**(x/2.6) if x <= 2.6 else 13*1.15**((x-2.6)/4.4)
        else: r = rend**(min(x, tp)/tp)
        out.append((float(x), .1+.95*np.log(r)/np.log(13)))
    return out
S = {   # stages = colour sweep starts (0.6 s each); mid = extra platform pulses; climax = radial pulse + chime time
 'Common': dict(total=2.2, lvl=.4, pts=climb(1.9, 1.5, 4.5), stages=[(.7,'silver')], climax=1.25, chime='common',
   push=(1.5,1.9), reward=(2.05,'common')),
 'Rare': dict(total=3.1, lvl=.55, pts=climb(2.7, 2.2, 6), stages=[(1.4,'blue')], climax=1.95, chime='rare',
   push=(2.2,2.7), reward=(2.9,'rare')),
 'Epic': dict(total=4.2, lvl=.7, pts=climb(3.8, 3.2, 8), stages=[(.9,'blue'),(2.4,'purple')], mid=[1.65], climax=2.95, chime='epic',
   push=(3.2,3.8), reward=(4.0,'epic')),
 'Legendary': dict(total=5.8, lvl=.85, pts=climb(5.3, 4.5, 10), stages=[(.9,'blue'),(2.3,'purple'),(3.7,'gold')], mid=[1.6,3.0],
   climax=4.25, chime='legendary', fan=[130.8, 196, 261.6, 329.6, 392], push=(4.5,5.3), reward=(5.55,'legendary')),
 'Mythic': dict(total=7.2, lvl=1., pts=climb(6.5, 5.5, 13), stages=[(.8,'blue'),(2.1,'purple'),(3.4,'gold'),(4.7,'pink')], mid=[1.45,2.75,4.05],
   climax=5.25, chime='mythic', fan=[164.8,246.9,329.6,415.3,493.9,740], push=(5.5,6.5), reward=(6.85,'mythic')),
 'Secret': dict(total=12., end=7.0, lvl=1., pts=climb(7.0, 7.0, 15, True), stages=[(.6,'blue'),(1.8,'purple'),(3.0,'gold'),(4.2,'pink')],
   mid=[5.6,6.2], climax=4.6, chime='mythic', questions=[(5.0,587.33,-.5),(5.6,698.46,.5),(6.2,880,0.)], secret=True),
}
TAIL = 1.5   # seconds past the storyboard length so the reward chime rings out instead of being cut off; the game lets it finish over the reward UI
if __name__ == '__main__':
    for name, c in S.items():
        L = c['total']+TAIL; A = Mix(L); lvl = c['lvl']; end = c.get('end') or c['push'][1]
        platform_pulse(A, 0, lvl)
        for k, (ts, kind) in enumerate(c['stages']): platform_pulse(A, ts, .5+.12*k)
        for p in c.get('mid', []): platform_pulse(A, p, .7)
        spin(A, end, c['pts'], lvl, c['stages'], None, c.get('secret'))
        for ts, kind in c['stages']: stage_cue(A, ts, kind, lvl)
        radial(A, c['climax'], min(1., lvl+.1)); chime(A, c['climax'], c['chime'], lvl)
        if 'fan' in c: fanfare(A, c['climax'], c['fan'], lvl)
        for ts, f, p in c.get('questions', []): question(A, ts, f, p)
        if 'push' in c:
            push(A, *c['push'], lvl)
            rt, rkey = c['reward']; (reward_grand if rkey in ('legendary', 'mythic') else reward)(A, rt, rkey, lvl)
            i = int(end*SR); f = int(.15*SR); A.m[:, i-f:i] *= np.linspace(1, 0, f)   # motion stops as the screen fades to black
        out = A.render()
        if c.get('secret'):   # everything cut dead at the 7.0 blackout, then the dark sequence plays
            i = int(7.0*SR); f = int(.004*SR); out[:, i-f:i] *= np.linspace(1, 0, f); out[:, i:] = 0
            B = Mix(L); secret_dark(B); out += B.render()
        out = out.T; f = int(.5*SR); out[-f:] *= np.linspace(1, 0, f)[:, None]   # tail rings out, then a gentle fade
        out = np.tanh(.9*out)/np.tanh(.9); out *= .85/np.abs(out).max()
        assert np.isfinite(out).all() and len(out) == int(L*SR)
        sf.write(OUT+'Roll_'+name+'.ogg', out.astype(np.float32), SR, format='OGG', subtype='VORBIS')
        print(name, L, 's', 'rms', round(float(np.sqrt((out**2).mean())), 3))
