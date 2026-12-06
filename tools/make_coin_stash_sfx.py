"""Cartoony coin stash: a quick rising run of bright metallic coin clinks that lands in a pile. Writes Assets/SFX/ui/UiCoinStash.ogg."""
import numpy as np, soundfile as sf
SR = 44100; rng = np.random.default_rng(7)
def clink(f, d=.28):
    t = np.arange(int(d*SR))/SR
    y = sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t*k) for r, a, k in ((1, 1, 14), (2.76, .7, 22), (5.4, .45, 34), (8.9, .25, 50)))
    y += .5*np.convolve(rng.standard_normal(len(t)), [1, -1], 'same')*np.exp(-t*300)   # tiny metallic tick
    return y*np.minimum(t/.001, 1)
def coin_stash(): 
    out = np.zeros(int(1.0*SR))
    for i, (st, f, g) in enumerate(((0, 1500, .6), (.085, 1750, .7), (.17, 2000, .8), (.26, 2300, .9), (.37, 2700, 1.0), (.46, 2300, .6), (.52, 1900, .4))):
        c = clink(f*(1+rng.uniform(-.02, .02)))*g; s = int(st*SR); out[s:s+len(c)] += c
    return out
y = coin_stash(); y = y[:int(.95*SR)]; y *= np.minimum((len(y)-np.arange(len(y)))/(.05*SR), 1)
y = .8*y/np.abs(y).max()
sf.write('Assets/SFX/ui/UiCoinStash.ogg', y.astype(np.float32), SR, format='OGG', subtype='VORBIS')
