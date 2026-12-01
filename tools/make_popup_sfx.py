"""Popup 'pop': soft round lip/bubble pop (pure low sine with a quick small rise, heavily low-passed puff, no click or
overtones). Three pitches to play at random. Writes Assets/SFX/ui/UiPop1-3.ogg."""
import numpy as np, soundfile as sf
SR = 44100; rng = np.random.default_rng(3)
def pop(f0, d=.1):
    t = np.arange(int(d*SR))/SR
    f = f0*(1+.9*(1-np.exp(-t*110)))                         # rises ~1.9x in ~20 ms
    y = np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*50)*np.minimum(t/.004, 1)
    y += .3*np.convolve(rng.standard_normal(len(t)), np.ones(60)/60, 'same')*np.exp(-t*220)   # soft airy puff, no snap
    y *= np.minimum((d-t)/.02, 1)
    return .7*y/np.abs(y).max()
for i, f in enumerate((450, 478, 507), 1):
    sf.write(f'Assets/SFX/ui/UiPop{i}.ogg', pop(f).astype(np.float32), SR, format='OGG', subtype='VORBIS')
