"""Offline music editing and comparisons. Only uses the recorded takes."""
from pathlib import Path
import json
import subprocess
import sys
import tempfile

import numpy as np
import soundfile as sf
from scipy import signal

from astra_live import ff, hp, limit, meter, previews, root, sr
from astra_analyse import take

# Start and stop positions are bar boundaries in the original 120 BPM performances.
map_name = 'W1_RiftDungeon'
boss_name = 'Boss_W1'
arrangements = {
    map_name: (144, [
        ('Crown', 0, 40, 0), ('Judgment', 12, 28, -2),
        ('Crown', 40, 64, 1.1), ('Crown', 64, 100, -.5),
    ]),
    boss_name: (160, [
        ('Judgment', 0, 14, 0), ('Dominion', 14, 28, 1),
        ('Judgment', 28, 44, 0), ('Dominion', 44, 50, .5),
        ('Crown', 2, 14, .7), ('Judgment', 12, 28, -.4),
        ('Dominion', 50, 70, .8), ('Judgment', 50, 76, -.5),
    ]),
}


def play_order(name):
    bpm, sections = arrangements[name]
    stems = {key: take(key)[0] for key in {row[0] for row in sections}}
    rate = 48000
    length = sum(b-a for key, a, b, db in sections)
    mix = np.zeros((length*rate, 2), dtype=np.float32)
    pos = 0
    for key, a, b, db in sections:
        source = stems[key]
        gain = 10**(db/20)
        size = (b-a)*rate
        piece = source[a*rate:b*rate] * gain
        # Carry room sound past the next downbeat without blurring that attack.
        k = int(rate*.042)
        piece[:k] *= np.sin(np.linspace(0, np.pi/2, k))[:,None]
        mix[pos:pos+size] += piece
        pos += size
        if b*rate+k <= len(source):
            mix[pos%len(mix):pos%len(mix)+k] += source[b*rate:b*rate+k] * gain * np.cos(np.linspace(0,np.pi/2,k))[:,None]
        else:
            mix[pos-k:pos] *= np.cos(np.linspace(0,np.pi/2,k))[:,None]
    # Give the pitch-preserving stretch handles on either side of the seam.
    pad = rate * 2
    raw = np.concatenate((mix[-pad:],mix,mix[:pad]))
    audio = subprocess.check_output([ff,'-v','error','-f','f32le','-ar',str(rate),'-ac','2','-i','-',
        '-af',f'rubberband=tempo={bpm/120}:channels=together:transients=crisp',
        '-ar',str(sr),'-f','f32le','-'],input=raw.tobytes())
    x = hp(np.frombuffer(audio,'<f4').reshape(-1,2), 33)
    count = round(length*sr*120/bpm)
    start = round(2*sr*120/bpm)
    if name == boss_name:
        x -= .21*signal.sosfilt(signal.butter(2,[1200,3800],fs=sr,btype='bandpass',output='sos'),x,axis=0)
    # Join overlapping handles then rotate onto the cleanest nearby sample.
    y = x[start:start+count].copy()
    k = int(sr*.04)
    cross = np.linspace(0,1,k)[:,None]
    y[-k:] = y[-k:]*(1-cross)+x[start-k:start]*cross
    offsets = np.arange(-115,116)
    step = np.max(abs(y[offsets]-y[offsets-1]),axis=1)
    offset = offsets[np.argmin(step+.08*np.max(abs(y[offsets]),axis=1))]
    y = np.roll(y,-offset,axis=0)
    y -= y.mean(0)
    return y


def master(name):
    dest = root/(name+'_Throne.wav')
    x = play_order(name)
    with tempfile.TemporaryDirectory() as work:
        wav = Path(work)/dest.name
        sf.write(wav,x,sr,subtype='FLOAT')
        gain = 10**((-16-meter(wav)[0])/20)
        ceiling = .56
        for _ in range(8):
            y = limit(x,gain,ceiling)
            sf.write(wav,y,sr,subtype='PCM_24')
            lu,tp = meter(wav)
            if lu != -16:
                gain *= 10**((-16-lu)/20)
                continue
            peaks = {'wav':tp}
            for ext, codec, q in [('ogg','libvorbis',7),('mp3','libmp3lame',2)]:
                path = wav.with_suffix('.'+ext)
                subprocess.run([ff,'-v','error','-y','-i',str(wav),'-c:a',codec,'-q:a',str(q),str(path)],check=True)
                peaks[ext] = meter(path)[1]
            if max(peaks.values()) < -3.1:
                break
            ceiling *= .88
        else:
            raise ValueError('Peak or integrated level outside target')
        levels = [round(float(10*np.log10(np.mean(q*q))),2) for q in np.array_split(y,8)]
        data = dict(seconds=len(y)/sr,bpm=arrangements[name][0],lufs=lu,truePeaks=peaks,
                    eighthsRmsDb=levels,span=round(max(levels)-min(levels),2))
        assert data['span'] < 6
        for ext in peaks:
            p = wav.with_suffix('.'+ext)
            z, rate = sf.read(p,dtype='float32')
            delta = 10*np.log10(np.mean(hp(z.mean(1),180)**2)/np.mean(z**2))
            step = float(np.max(abs(z[0]-z[-1])))
            data[ext] = dict(step=round(step,6),phoneDelta=round(delta,2))
            assert rate==sr and z.shape[1]==2 and abs(len(z)-len(y)) < 100
            assert np.max(abs(z[:661])) > .0003 and np.max(abs(z.mean(0))) < .00015
            assert step < .025 and delta > -16, data
        for ext in peaks:
            dest.with_suffix('.'+ext).write_bytes(wav.with_suffix('.'+ext).read_bytes())
        dest.with_suffix('.json').write_text(json.dumps(data,indent=2))
        print(name,data,flush=True)


if __name__=='__main__':
    for name in arrangements:
        master(name)

