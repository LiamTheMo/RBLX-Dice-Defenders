"""Roll-menu spin sounds: wind-like whirr that ramps up with the die's colour stages.
Timings from Assets/UI/new/roll menu/rolling animation/storyboard.md (spin + push, ends at the fade to black)."""
import numpy as np, soundfile as sf
SR = 44100
OUT = 'Assets/SFX/game/rolling anim/'
# name: (length s, [(t, speed 0..1)] ramp keypoints, abrupt cut?)
S = {
 'Roll_Common':    (1.90, [(0,.10),(.3,.30),(1.1,.45),(1.5,.55),(1.9,.70)], False),
 'Roll_Rare':      (2.70, [(0,.10),(.4,.30),(1.1,.50),(1.6,.62),(2.2,.66),(2.7,.80)], False),
 'Roll_Epic':      (3.80, [(0,.10),(.5,.28),(1.2,.50),(1.7,.64),(2.8,.76),(3.2,.78),(3.8,.90)], False),
 'Roll_Legendary': (5.30, [(0,.10),(.5,.28),(1.1,.46),(1.8,.62),(2.6,.76),(3.7,.86),(4.5,.88),(5.3,1.0)], False),
 'Roll_Mythic':    (6.50, [(0,.10),(.5,.28),(1.1,.46),(1.8,.62),(2.6,.76),(3.3,.90),(4.4,.96),(5.5,.98),(6.5,1.1)], False),
 'Roll_Secret':    (7.00, [(0,.10),(.6,.28),(1.2,.50),(1.8,.66),(2.6,.90),(5.0,1.0),(7.0,1.08)], True),
}
rng = np.random.default_rng(7)
for name, (dur, pts, cut) in S.items():
    n = int(dur*SR); t = np.arange(n)/SR
    sp = np.interp(t, *zip(*pts))
    sp = np.convolve(sp, np.ones(2205)/2205, 'same')           # smooth the stage steps
    f0 = 120*(850/120)**np.clip(sp, 0, 1.1)                    # band centre rises exponentially with speed
    # state-variable bandpass over white noise, centre follows f0 (the "wind")
    x = rng.standard_normal(n); y = np.zeros(n); lo = bp = 0.0
    q = 0.7
    F = 2*np.sin(np.pi*np.minimum(f0, 9000)/SR)
    for i in range(n):
        lo += F[i]*bp; hi = x[i]-lo-q*bp; bp += F[i]*hi; y[i] = bp
    y /= np.abs(y).max()
    # tonal whirr: two detuned partials riding the speed, with a fast flutter that blurs out as speed rises
    ph = np.cumsum(55*(1+1.5*sp)/SR)*2*np.pi
    tone = (np.sin(ph)+.5*np.sin(2.01*ph))*0.5
    flut = 1 - (0.35*(1-np.clip(sp,0,1)))*(0.5+0.5*np.sin(np.cumsum(3+9*sp)/SR*2*np.pi))
    out = (0.8*y + 0.10*tone) * flut
    env = (0.12+0.88*np.clip(sp,0,1)**1.3) * np.minimum(1, t/0.05)
    if not cut: env *= np.minimum(1, (dur-t)/0.12)
    else:       env *= np.minimum(1, (dur-t)/0.008)             # Secret: motion sounds cut at blackout
    out *= env; out *= 0.85/np.abs(out).max()
    sf.write(OUT+name+'.ogg', out.astype(np.float32), SR, format='OGG', subtype='VORBIS')
    print(name, round(dur,2), 's')
