"""Layered roll-menu sound design, one mix per rarity, scored to the storyboard "Full event timeline" cue tables
(Assets/UI/new/roll menu/rolling animation/storyboard.md + spin-timings.md); t=0 is the Roll press. Every cue is placed at its
table time with its table pitch ratio and volume: Windup bed from 0, Accent per colour sweep, Chime(s) at the climax, Push, Confirm
at the fade-up, and for Secret QMark x3, StopAll at the 7.00 blackout, DarkPulse, RiseTone, Impact, SecretChime, Confirm.
Spin layer = cartoon whoosh laps locked to the die / ring RPM. Files run TAIL seconds past the storyboard length so rings finish."""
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

# ---------- cue builders (pitch = the table's playback ratio on a native note, vol = the table's volume) ----------
ACC, CHM, CNF, QM = 523.25, 1046.5, 783.99, 587.33   # native notes: Accent C5, Chime C6, Confirm G5, QMark D5

def platform_pulse(M, t, s=1., root=523.25):
    d = tt(.8); M.add('c', np.sin(2*np.pi*np.cumsum(62-20*d/.8)/SR)*np.sin(np.pi*np.minimum(d/.8, 1))**1.5, t, g=.5*s)
    M.add('c', noise_sweep(.35, 500, 2600, .6)*np.sin(np.pi*tt(.35)/.35)**2, t, g=.12*s, send=.3)

def radial(M, t, lvl):
    d = .45+.55*lvl; n = noise_sweep(d, 7000, 400, .6, 'lo')*np.exp(-tt(d)/(d/4))
    M.add('c', n, t, -.4, .22, send=.3); M.add('c', np.roll(n, 700), t, .4, .22)
    M.add('c', thump(75, 38, .5+.4*lvl, .5*lvl), t, send=.2)

def accent(M, t, pitch, vol):
    """Colour-change rising note: riser sweeping across the stereo field, then the note (pitch < 1 = low accent)."""
    f = ACC*pitch; rl = .3; u = tt(rl)/rl
    M.add('c', noise_sweep(rl, 500, 5200, .4)*u**2, t, np.linspace(-.9, .9, len(u)), .3*vol, send=.2)
    M.add('c', np.sin(2*np.pi*np.cumsum(f/2*2**u)/SR)*u**1.5, t, g=.22*vol)
    M.add('c', bell(f, 1.5, .5*vol), t+rl, send=.6); M.add('c', thump(130, 65, .3, .3*vol), t+rl)
    if pitch < 1:
        M.add('c', pad([82.4, 123.5], 1.4, .05, .9, 4, .5*vol), t+rl, send=.3); M.add('c', thump(160, 41, 1., .6*vol), t+rl)

def chime(M, t, pitch, vol):
    M.add('c', bell(CHM*pitch, 1.2+1.2*vol, .45*vol), t, send=.6)

def confirm(M, t, vol):
    M.add('c', bell(CNF, 1.3, .3*vol), t, send=.6)

def fanfare(M, t, notes, vol, d=2.2):
    """Weight for the biggest hits only (no extra dings): swell in, brass-like stab (+octave), timpani, cymbal wash."""
    u = tt(.5)/.5; M.add('c', noise_sweep(.5, 800, 8000, .3)*u**2, t-.5, g=.3*vol)
    M.add('c', pad(notes, d, .03, d*.6, 12, .6*vol), t, send=.35)
    M.add('c', pad([f*2 for f in notes[:3]], d*.8, .03, d*.5, 8, .28*vol), t, send=.35)
    cy = noise_sweep(d, 5000, 9000, .2)*np.exp(-tt(d)/(d*.3)); M.add('c', cy, t, -.35, .3*vol); M.add('c', np.roll(cy, 800), t, .35, .3*vol)
    for k in range(2): M.add('c', thump(110, 52, 1., .9*vol), t+.12*k, send=.2)

def push(M, a, b, vol):
    d = b-a; u = tt(d)/d; w = noise_sweep(d, 250, 5200, .35)*u**2; g = .6*vol
    M.add('m', w, a, -.5, g); M.add('m', np.roll(w, 900), a, .5, g, send=.1)
    M.add('m', np.sin(2*np.pi*np.cumsum(60+80*u**2)/SR)*u**2, a, g=.3*vol)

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

def question(M, t, pitch, pan, vol):
    f = QM*pitch
    M.add('c', bell(f, 1.0, .5*vol, 1.3), t, pan, send=.5)
    M.add('c', np.sin(2*np.pi*np.cumsum(f/1.5+(f-f/1.5)*np.minimum(tt(.08)/.06, 1))/SR)*np.exp(-tt(.08)*30), t, pan, .35*vol)
    M.add('c', noise_sweep(.04, 2000, 6000, .5)*np.exp(-tt(.04)*80), t, pan, .35*vol)
    M.add('c', thump(220, 90, .2, .4*vol), t)

def edge_line():
    u = tt(.2)/.2; return np.sin(2*np.pi*np.cumsum(2500+3000*u)/SR)*np.sin(np.pi*u)**2

# ---------- Secret dark sequence (after the 7.00 cut), times from the storyboard dark-sequence table ----------
def secret_dark(M):
    sweep = np.linspace(-.7, .7, int(.2*SR))
    M.add('c', thump(62, 38, .8, .5), 7.6, send=.5); M.add('c', bell(293.66, 2.5, .22, .15), 7.65, send=1.)   # DarkPulse 7.60 (vol .4)
    M.add('c', pad([73.4, 110], 3.6, 2., 1.5, 5, .35), 7.6, send=.3)                                           # red backlight fades up 7.60-8.20
    for k in range(4): M.add('c', edge_line(), 8.0+.12*k, sweep*(-1)**k, .09, send=.6)                         # 4 front edges draw in at 8.00
    for k in range(8): M.add('c', edge_line(), 8.55+.07*k, sweep*(-1)**k, .09, send=.6)                        # other 8 edges at 8.55, done 9.10
    u = tt(1.1)/1.1; M.add('c', np.sin(2*np.pi*np.cumsum(80+90*u)/SR)*u**1.5, 8.0, g=.3)                       # RiseTone 8.00 (vol .6)
    for _ in range(9): M.add('c', ping(rng.uniform(3000, 6000), .08, .07), rng.uniform(8.3, 9.1), rng.uniform(-1, 1), send=.5)    # motes 8.30-9.10
    for _ in range(60): M.add('c', ping(rng.uniform(2500, 7000), .12, .09), 9.1+rng.uniform(0, .3), rng.uniform(-1, 1), send=.5)  # outline -> particles
    M.add('c', thump(90, 35, .5, .8), 9.3); M.add('c', noise_sweep(.15, 3000, 200, .6, 'lo')*np.exp(-tt(.15)*20), 9.3, g=.3)      # Impact 9.30 (vol .7)
    M.add('c', pad([146.8, 174.6, 220, 277.2], 1.3, .25, .9, 6, .3), 9.3, send=.3)                             # silhouette glow 9.30-9.55
    t = 10.1                                                                                                    # SecretChime 10.10 (vol .9) + red pulse
    M.add('c', bell(146.8, 4.5, .72, .8), t, send=.6); M.add('c', bell(293.66, 3., .27), t, send=.8); M.add('c', thump(70, 32, 1.2, .9), t)
    radial(M, t, 1.)
    fanfare(M, t, [146.8, 220, 293.7, 349.2, 440, 554.4], 1., 2.6)
    confirm(M, 11.5, .6)                                                                                        # Confirm 11.50 (vol .6)

# ---------- per-rarity scripts: cue tables from the storyboard (t, pitch, vol) ----------
def climb(end, tp, rend, secret=False):
    t = np.arange(0, end+.1, .1); out = []
    for x in t:
        if secret: r = 13**(x/2.6) if x <= 2.6 else 13*1.15**((x-2.6)/4.4)
        else: r = rend**(min(x, tp)/tp)
        out.append((float(x), .1+.95*np.log(r)/np.log(13)))
    return out
FAN = {'Legendary': [130.8, 196, 261.6, 329.6, 392], 'Mythic': [164.8, 246.9, 329.6, 415.3, 493.9, 740]}
S = {   # stages = sweep starts; acc/chm/cnf = Accent / Chime / Confirm cues; pulse = platform pulses (opening pulse at 0 is implicit)
 'Common': dict(total=2.2, lvl=.4, push=(1.5, 1.9, .6), rend=4.5, stages=[(.7, 'silver')], pulse=[.7],
   acc=[], chm=[(1.25, 1.0, .7)], cnf=[(2.05, .7)], climax=1.25),
 'Rare': dict(total=3.1, lvl=.55, push=(2.2, 2.7, .7), rend=6, stages=[(1.4, 'blue')], pulse=[],
   acc=[(1.4, 1.122, .7)], chm=[(1.95, 1.122, .9)], cnf=[(2.9, .75)], climax=1.95),
 'Epic': dict(total=4.2, lvl=.7, push=(3.2, 3.8, .8), rend=8, stages=[(.9, 'blue'), (2.4, 'purple')], pulse=[1.65],
   acc=[(.9, 1.122, .7), (2.4, 1.26, .85)], chm=[(2.95, 1.26, .9), (2.95, 1.887, .45)], cnf=[(4.0, .8)], climax=2.95),
 'Legendary': dict(total=5.8, lvl=.85, push=(4.5, 5.3, .9), rend=10, stages=[(.9, 'blue'), (2.3, 'purple'), (3.7, 'gold')], pulse=[1.6, 3.0, 3.7],
   acc=[(.9, 1.122, .7), (2.3, 1.26, .8), (3.7, 1.335, .85)], chm=[(4.25, 1.335, 1.), (4.25, 2.0, .5), (5.55, 2.0, .35)],
   cnf=[(5.55, .85)], climax=4.25, fan=(4.25, 1.)),
 'Mythic': dict(total=7.2, lvl=1., push=(5.5, 6.5, 1.), rend=13, stages=[(.8, 'blue'), (2.1, 'purple'), (3.4, 'gold'), (4.7, 'pink')],
   pulse=[1.45, 2.75, 3.4, 4.05], acc=[(.8, 1.122, .7), (2.1, 1.26, .8), (3.4, 1.335, .85), (4.7, .75, .9), (5.25, 1.498, .9)],
   chm=[(5.25, 1.498, 1.), (5.25, 2.245, .5), (6.85, 1.498, .3)], cnf=[(6.85, .9)], climax=5.25, fan=(5.25, 1.)),
 'Secret': dict(total=12., end=7.0, lvl=1., secret=True, rend=15, stages=[(.6, 'blue'), (1.8, 'purple'), (3.0, 'gold'), (4.2, 'pink')],
   pulse=[4.2, 5.6, 6.2], acc=[(.6, 1.122, .7), (1.8, 1.26, .8), (3.0, 1.335, .85), (4.2, .75, .9)],
   chm=[(4.6, 1.498, 1.), (4.6, 2.245, .5)], climax=4.6, q=[(5.0, 1.0, -.5), (5.6, 1.189, .5), (6.2, 1.414, 0.)]),
}
TAIL = 1.5   # seconds past the storyboard length so the reward chime rings out instead of being cut off; the game lets it finish over the reward UI
if __name__ == '__main__':
    for name, c in S.items():
        L = c['total']+TAIL; A = Mix(L); lvl = c['lvl']; end = c.get('end') or c['push'][1]
        pts = climb(end, c['push'][0] if 'push' in c else 7.0, c['rend'], c.get('secret'))
        platform_pulse(A, 0, lvl)
        for p in c['pulse']: platform_pulse(A, p, .7)
        spin(A, end, pts, lvl, c['stages'], None, c.get('secret'))
        for t, pitch, vol in c['acc']: accent(A, t, pitch, vol)
        radial(A, c['climax'], min(1., lvl+.1))
        for t, pitch, vol in c['chm']: chime(A, t, pitch, vol)
        if 'fan' in c: fanfare(A, c['fan'][0], FAN[name], c['fan'][1])
        for t, pitch, pan in c.get('q', []): question(A, t, pitch, pan, .85)
        if 'push' in c:
            push(A, *c['push'])
            for t, vol in c['cnf']: confirm(A, t, vol)
            i = int(end*SR); f = int(.15*SR); A.m[:, i-f:i] *= np.linspace(1, 0, f)   # motion stops as the screen fades to black
        out = A.render()
        if c.get('secret'):   # StopAll: everything cut dead at the 7.0 blackout, then the dark sequence plays
            i = int(7.0*SR); f = int(.004*SR); out[:, i-f:i] *= np.linspace(1, 0, f); out[:, i:] = 0
            B = Mix(L); secret_dark(B); out += B.render()
        out = out.T; f = int(.5*SR); out[-f:] *= np.linspace(1, 0, f)[:, None]   # tail rings out, then a gentle fade
        out = np.tanh(.9*out)/np.tanh(.9); out *= .85/np.abs(out).max()
        assert np.isfinite(out).all() and len(out) == int(L*SR)
        sf.write(OUT+'Roll_'+name+'.ogg', out.astype(np.float32), SR, format='OGG', subtype='VORBIS')
        print(name, L, 's', 'rms', round(float(np.sqrt((out**2).mean())), 3))
