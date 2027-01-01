"""Edit supplied performances only. No note generation or synthesized backing."""
import json
import re
import subprocess
import sys

import imageio_ffmpeg
import numpy as np
import soundfile as sf
from scipy import ndimage, signal
from astra_analyse import root, take

ff = imageio_ffmpeg.get_ffmpeg_exe()
sr = 44100
previews = root.parent / "previews/music_live"


def meter(path):
    result = subprocess.run([ff, "-hide_banner", "-nostats", "-i", str(path),
                             "-af", "ebur128=peak=true", "-f", "null", "-"],
                            stderr=subprocess.PIPE, text=True, check=True)
    summary = result.stderr.split("Summary:")[-1]
    return [float(re.search(k + r":\s*([-\d.]+)", summary)[1]) for k in ("I", "Peak")]


def hp(x, hz):
    return signal.sosfilt(signal.butter(2, hz, "highpass", fs=sr, output="sos"), x, axis=0)


def edit(n, source=None, duration=None):
    x, rate = take(source or n)
    assert x.shape[1] == 2
    x = signal.resample_poly(x, sr, rate, axis=0)
    if source in ('DuelA2','DuelB1'):
        # Their eighth-note trains came back at 240 per minute. Keep the
        # performance pitch and raise the actual quarter-note pulse to 144.
        end, end_rate = take(source+'End')
        assert end_rate == rate
        tail = signal.resample_poly(end,sr,rate,axis=0)
        audio = np.concatenate((x,tail)).astype('<f4')
        buf = subprocess.check_output([ff,'-v','error','-f','f32le','-ar',str(sr),'-ac','2','-i','-',
                                       '-af','rubberband=tempo=1.2:channels=together:transients=crisp',
                                       '-f','f32le','-'],input=audio.tobytes())
        x = np.frombuffer(buf,'<f4').reshape(-1,2)
    x = hp(x, 32)
    if n.startswith("Boss"):
        # Leave a little more room for the cast warnings.
        x -= (.32 if n=="Boss_W2" else .18) * signal.sosfilt(signal.butter(2, [1150, 3950], "bandpass", fs=sr, output="sos"), x, axis=0)
    # Fold the last room decay over the pickup. All raid stages share a bar grid.
    duration = duration or (99 if "Culling" in n else 102)
    size = round(duration * sr)
    head = max(0, np.flatnonzero(np.max(abs(x[:sr]), axis=1) > .002)[0] - 44)
    x = x[head:]
    overlap = min(len(x)-size, int((.14 if n.startswith('Battle_') else 1.9)*sr))
    assert overlap > 0
    out = x[:size].copy()
    out[:overlap] *= np.minimum(1, np.arange(overlap)/70)[:, None]
    out[:overlap] += x[size:size+overlap] * np.cos(np.linspace(0,np.pi/2,overlap))[:,None]**2
    out -= out.mean(axis=0)
    # Move the splice to a quiet, low-slope point within three milliseconds.
    if np.max(abs(out[0]-out[-1])) > .005:
        positions = np.arange(-130, 50)
        jump = abs(out[positions]-out[positions-1]).max(1)
        level = abs(out[positions]).max(1)
        offset = positions[np.argmin(jump + .035*level)]
        out = np.roll(out, -offset, axis=0)
    if np.max(abs(out[0]-out[-1])) > .004:
        # Smooth any isolated edge after quantisation with a 1 ms interpolation.
        k = 22
        curve = np.linspace(0,1,2*k)[:,None]
        v = np.concatenate((out[-k:],out[:k]))
        line = v[0]*(1-curve) + v[-1]*curve
        v += (line-v) * np.sin(curve*np.pi)**2
        out[-k:], out[:k] = v[:k], v[k:]
    if n == 'Boss_W3' or n.startswith('Battle_'):
        # Vorbis padding needs a short taper on the loud bass pickup.
        ramp = np.sin(np.linspace(0,np.pi/2,110))[:,None]**2
        out[:110] *= ramp
        out[-110:] *= ramp[::-1]
    return out


def limit(x, gain, ceiling):
    # Stereo-linked look-ahead. Keep accents in place.
    amp = np.max(abs(x),axis=1) * gain
    blocks = np.pad(amp, (0, -len(amp)%147), mode='wrap').reshape(-1,147).max(1)
    envelope = ndimage.maximum_filter1d(blocks, 13, mode="wrap")
    reduction = np.minimum(1, ceiling / np.maximum(envelope, 1e-8))
    smooth = ndimage.uniform_filter1d(reduction, 11, mode="wrap")
    y = x * gain * np.interp(np.arange(len(x))/147, np.arange(len(smooth)), smooth, period=len(smooth))[:, None]
    y -= y.mean(axis=0)
    return y


def master(n, source=None, duration=None):
    x = edit(n, source, duration)
    name = n + ("_Charge" if source and source.startswith("Rift") else "_Live")
    wav = root/(name+".wav")
    ogg = wav.with_suffix(".ogg")
    sf.write(wav, x, sr, subtype="FLOAT")
    gain = 10**((-16-meter(wav)[0])/20)
    ceiling = .593
    for i in range(8):
        y = limit(x, gain, ceiling)
        sf.write(wav, y, sr, subtype="PCM_24")
        lu, tp = meter(wav)
        if abs(lu+16) > .06:
            gain *= 10**((-16-lu)/20)
            continue
        subprocess.run([ff,"-v","error","-y","-i",str(wav),"-c:a","libvorbis","-q:a","6",str(ogg)],check=True)
        ol, ot = meter(ogg)
        if max(tp,ot) < -3.15:
            break
        ceiling *= .89
    else:
        raise RuntimeError((name,lu,tp))
    z, r = sf.read(ogg, dtype="float32")
    assert r == sr and len(z)==len(y)
    phone = 10*np.log10(np.mean(hp(z.mean(1),180)**2)/np.mean(z**2))
    assert phone > -16
    data = dict(seconds=len(y)/sr,lufs=lu,dBTP=tp,oggLUFS=ol,oggTP=ot,phoneDelta=round(float(phone),2))
    if source:
        levels = [round(float(10*np.log10(np.mean(u*u))),2) for u in np.array_split(y,8)]
        data.update(source=source,eighthsRmsDb=levels,span=round(max(levels)-min(levels),2))
        assert data['span'] <= 6
    for tag,a in [("wav",y),("ogg",z)]:
        diff = np.max(abs(a[0]-a[-1]))
        data[tag+"Step"] = round(float(diff),6)
        assert diff < .012 and np.max(abs(a.mean(0))) < .0001 and np.max(abs(a[:661])) > .0003
    wav.with_suffix(".json").write_text(json.dumps(data,indent=2))
    print(name,data,flush=True)
    # Full length, original picture and music, including one return to the start.
    if n.startswith("Raid"):
        clip = "raid_"+n[5:-1].lower()
    elif n.startswith("Boss"):
        clip = "bosses_world"+n[-1]+("_and_raids" if n.endswith("1") else "")
    elif n=="Battle":
        clip = "moments"
    else:
        clip = "map_world"+n[1]
    if source:
        if n.startswith("Battle"):
            clip = "map_world1"
        if name.endswith("_Charge"):
            n = name
    video = root.parent/"clips"/(clip+".mp4")
    subprocess.run([ff,"-loglevel","error","-y","-stream_loop","-1","-i",str(video),
                    "-stream_loop","1","-i",str(ogg),"-t",str(len(y)/sr+5),
                    "-map","0:v:0","-map","1:a:0","-c:v","copy","-c:a","aac","-b:a","256k",
                    "-movflags","+faststart",str(previews/(n+".mp4"))],check=True)


if __name__=="__main__":
    selections = {
        "W1_RiftDungeon_Charge": ("W1_RiftDungeon", "Rift3", 59 * 240 / 144),
        "Boss_W1_Charge": ("Boss_W1", "RiftBoss", 99),
        "Battle_A_Live": ("Battle_A", "DuelA2", 95),
        "Battle_B_Live": ("Battle_B", "DuelB1", 95),
        "Battle_C_Live": ("Battle_C", "DuelC1", 97.6),
    }
    for name in sys.argv[1:]:
        master(*selections.get(name, (name.removesuffix("_Live"),)))
