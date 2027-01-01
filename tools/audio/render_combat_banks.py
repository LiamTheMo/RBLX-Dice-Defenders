"""Render the combat one-shots, region index, offline checks and listening reel.

Run with Python 3, numpy, scipy and soundfile. All sources are local. The short
cutscene textures were originally synthesized by tools/make_cutscene_sfx.py.
"""
import csv
from functools import cache
import json
from pathlib import Path
import zlib

import numpy as np
from scipy import signal
import soundfile as sf


RATE = 44100
PROJECT = Path(__file__).resolve().parents[2]
SFX = PROJECT / "Assets/SFX/combat"
BANKS = SFX / "banks"
TEXTURES = PROJECT / "Assets/Models/Dice/reference/v1.00 Release/cutscene/audio_v2"
TAU = np.pi * 2


def clock(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def layer(track, sample, delay=0, level=1):
    start = round(delay * RATE)
    if start < len(track):
        size = min(len(sample), len(track) - start)
        track[start:start + size] += level * sample[:size]


def rms(sample):
    return np.sqrt(np.mean(sample ** 2))


def band(x, lo, hi):
    return signal.sosfilt(signal.butter(2, [lo, hi], "bandpass", fs=RATE, output="sos"), x)


def phase(hz):
    return TAU / RATE * np.cumsum(hz)


def taper(x, attack=.002, release=.02):
    t = np.arange(len(x)) / RATE
    return x * np.minimum(1, t / attack) * np.minimum(1, t[::-1] / release)


def normalized(x):
    return x / max(np.max(np.abs(x)), 1e-6)


def tape(x, speed):
    if speed < 0:
        x, speed = x[::-1], -speed
    return signal.resample_poly(x, 100, round(100 * speed))


@cache
def texture(key):
    # Resample the game's existing synthetic gestures into underscoring layers.
    path, = TEXTURES.glob(f"CS_{key}_*.ogg")
    x, rate = sf.read(path, always_2d=True)
    assert rate == RATE
    return normalized(x.mean(axis=1))


def noise(t, low, high):
    x = band(rng.normal(size=len(t)), low, high)
    return x / (rms(x) + 1e-7)


def air(duration, start, end, peak=.3):
    """Doppler-like shift in the noisy air around a moving edge."""
    t = clock(duration)
    x = np.zeros_like(t)
    pos = t * 10 / duration
    for i, hz in enumerate(np.geomspace(start, end, 11)):
        x += np.maximum(0, 1 - abs(pos - i)) * noise(t, hz * .53, hz * 1.7)
    env = np.interp(t / duration, [0, peak, 1], [0, 1, 0])
    return x * env ** 1.6


def strike(f, decay, modes, fall=.015):
    """Different impact surfaces have different resonances and damping."""
    t = clock(decay * 5)
    pos = phase(f * (1 + fall * np.exp(-t / .011)))
    x = sum(np.sin(pos * ratio + rng.uniform(-1, 1))
            * np.exp(-t * (1 + .22 * i) / decay) / (1 + .45 * i)
            for i, ratio in enumerate(modes) if f * ratio < 14600)
    return taper(x, .0008)


STEEL = (1, 1.031, 2.72, 3.80, 5.42, 6.11, 9.71)
ICE = (1, 2.19, 2.66, 4.96, 7.63)
HIDE = (1, 1.59, 2.12, 2.29, 3.46, 4.14)
BRONZE = (1, 1.497, 2.02, 2.397, 3.023, 4.11, 5.3)


def droplets(d, f, count, kind):
    """Small transients disperse and pitch-shift independently."""
    x = np.zeros_like(clock(d))
    for _ in range(count):
        time = rng.random() ** 1.6
        pitch = f * 2 ** rng.uniform(-1, 1.4)
        dur = rng.uniform(.008, .048)
        if kind == "bubble":
            sample = strike(pitch, dur * .55, (1, 2), -.68)
        elif kind == "ember":
            t = clock(dur)
            sample = taper(noise(t, pitch * .4, pitch * 1.8) * np.exp(-t * 5 / dur), .0002, .002)
        else:
            sample = strike(pitch, dur, ICE if kind == "ice" else HIDE, .16)
        layer(x, sample, d * .87 * time, rng.uniform(.22, 1) * (1 - time * .75))
    return taper(x)


def throat(d, f, lift, formants):
    """Unvoiced breath and a rough glottal pulse through three resonant cavities."""
    t = clock(d)
    hz = f * (1 + .065 * noise(t, 8, 35) + .045 * np.sin(31 * t)) * lift ** (t / d)
    p = phase(hz)
    source = np.exp(6 * (np.cos(p) - 1)) * (1 + .45 * np.sin(.5 * p + 1)) + .067 * noise(t, 80, 5800)
    x = sum(normalized(band(source, vowel * .73, vowel * 1.24)) / (1 + .73 * i)
            for i, vowel in enumerate(formants))
    return np.tanh(2.2 * x) * np.sin(np.pi * (t / d) ** .65)


def hall(x, seconds, wet):
    """Predelay, separate early reflections and a darker diffuse tail."""
    t = clock(seconds)
    ir = (noise(t, 115, 1650) + .46 * noise(t, 1700, 5400) * np.exp(-8 * t / seconds))
    ir *= (1 - np.exp(-t / .028)) * np.exp(-6.9 * t / seconds)
    diffuse = signal.fftconvolve(x, ir)[:len(x)]
    result = x.copy()
    layer(result, diffuse, .032, wet * rms(x) / max(rms(diffuse), 1e-6))
    for delay, level in ((.019, .33), (.049, -.27), (.083, .21), (.139, -.18)):
        layer(result, x, delay, wet * level)
    return result


def gesture(name):
    """Short, reusable building blocks. Keep the attack clean for overlapping casts."""
    if name in ("Kick", "Drum", "Strike", "Shot", "Impact"):
        freq, decay, snap = {
            "Kick": (54, .155, 3.6), "Drum": (93, .17, .51),
            "Strike": (133, .052, 2.1), "Shot": (263, .033, 1.8), "Impact": (62, .21, 3.35),
        }[name]
        x = strike(freq, decay, HIDE, snap)
        t = clock(.22)
        layer(x, noise(t, 380, 5600) * np.exp(-t / .013), .002, .77)
        layer(x, strike(freq * 2.8, .027, STEEL, .81), .006, .32)
        if name == "Impact":
            layer(x, droplets(.46, 440, 36, "stone"), .018, .67)
            layer(x, texture("M03_17"), .028, 1.5)
        return np.tanh(.89 * x)
    if name == "Blade":
        x = strike(831, .148, STEEL, .055)
        layer(x, air(.17, 5300, 510, .21), 0, 1.22)
        layer(x, strike(2420, .065, STEEL, -.09), .011, .36)
        layer(x, droplets(.24, 2300, 23, "ember"), .03, .59)
        return x
    if name == "Stone":
        x = droplets(.52, 331, 44, "stone")
        layer(x, strike(146, .096, HIDE, .5), 0, 1.16)
        layer(x, droplets(.25, 2000, 31, "ember"), .015, .97)
        return x
    if name == "Electric":
        t = clock(.41)
        arc = phase(132 + 2400 * np.exp(-t / .026) + 35 * noise(t, 20, 110))
        gate = (.2 + .8 * np.sin(phase(11 + 75 * np.exp(-t / .04))) ** 6)
        buzz = np.sin(arc + 2.7 * np.sin(arc * 1.51)) + .7 * noise(t, 1300, 7400)
        return gate * buzz * np.exp(-t / .21) + .24 * droplets(.41, 1550, 47, "ember")
    if name == "Flame":
        t = clock(.78)
        flare = noise(t, 88, 550) * (.78 + .42 * noise(t, 8, 28))
        return (flare + .32 * noise(t, 780, 4000)) * np.exp(-t / .19) + droplets(.78, 1430, 90, "ember")
    if name in ("Water", "Toxin", "Pop"):
        f, n = {"Water": (1000, 100), "Toxin": (364, 44), "Pop": (607, 7)}[name]
        x = droplets(.48, f, n, "bubble")
        layer(x, strike(f * .78, .041, (1, 2, 3.05), -.77), 0, 1.22)
        layer(x, air(.23, 440, f * 2, .17), .005, .31 if name == "Water" else .16)
        return x
    if name == "Wind":
        return air(.43, 414, 2760, .26) + .75 * air(.43, 810, 120, .17)
    if name == "Shadow":
        x = throat(.68, 124, .42, [354, 847, 2400])
        layer(x, tape(texture("M03_14"), .55), 0, .45)
        layer(x, strike(110, .18, BRONZE, 2.4), .031, .56)
        return x
    if name == "Machine":
        t = clock(.54)
        motor = phase(71 + 155 * (1 - np.exp(-t / .055)) * np.exp(-t / .21))
        x = np.sin(motor + 2.3 * np.sin(motor * 3)) * np.exp(-t / .17)
        for dt, f in ((0, 781), (.045, 381), (.082, 511), (.185, 641)):
            layer(x, strike(f, .014, STEEL, .61), dt, 1.21)
        return x
    if name == "Ratchet":
        x = strike(993, .018, STEEL, .03)
        layer(x, strike(495, .015, STEEL), .016, .86)
        layer(x, droplets(.054, 2700, 8, "ember"), .001, 1.54)
        return x
    if name in ("Crystal", "Chime", "Sparkle", "Gong"):
        notes = {"Crystal": [880, 1318], "Chime": [587, 880, 1174],
                 "Gong": [146.83, 220], "Sparkle": [1174, 1760, 2217, 2637, 3520]}[name]
        decay = {"Crystal": .147, "Chime": .18, "Gong": .34, "Sparkle": .075}[name]
        x = np.zeros_like(clock(.31 + decay * 4))
        for i, f in enumerate(notes):
            layer(x, strike(f, decay, BRONZE if name in ("Gong", "Chime") else ICE),
                  i * .052, .82 ** i)
        if name == "Crystal":
            layer(x, droplets(.37, 1580, 29, "ice"), .012, .72)
        return x
    if name == "Roar":
        return throat(.84, 107, .42, [480, 1080, 1790])
    if name == "Swarm":
        t = clock(.61)
        p = phase(101 + 8 * noise(t, 6, 31) + 59 * np.sin(5.4 * t))
        x = np.sin(p + 2 * np.sin(2.01 * p)) + .52 * noise(t, 450, 2500)
        return x * (.4 + .6 * np.sin(42 * t) ** 4) * np.exp(-t / .36)
    if name == "Beam":
        t = clock(.84)
        p = phase(77 + 118 * np.exp(-t / .12) + 9 * noise(t, 11, 85))
        ray = np.sin(p * 2 + 4 * np.sin(p * 1.52)) + .68 * np.sin(p + 1.1 * np.sin(p * 2))
        return ray * np.exp(-2.8 * t) + .37 * air(.84, 3100, 370, .1)
    if name == "Choir":
        return texture("M03_02")
    if name == "Draw":
        return tape(texture("M03_15"), -.83)
    if name == "Whip":
        return texture("M04_23")
    if name == "Coins":
        return texture("M05_15")
    if name == "Bloom":
        return texture("M03_17")
    raise ValueError(name)


# Each event is (offset in ms, gesture, tape speed, optional gain).
# The impact routed by the client is a separate layer. These phrases start at release.
CASTS = {
    "BladeRush": [(0, "Blade", .71), (28, "Wind", 1.45), (190, "Blade", 1.37), (250, "Stone", 1.85)],
    "CrimsonFury": [(0, "Drum", .81), (26, "Flame", .88), (94, "Roar", 1.23), (229, "Blade", .69)],
    "ParryStance": [(0, "Blade", .54), (37, "Gong", 1.5), (131, "Machine", 1.84, .48)],
    "ShadowRanks": [(0, "Blade", .69), (80, "Choir", .86), (201, "Shadow", 1.12), (415, "Drum", .76)],
    "VowMark": [(0, "Whip", 1.37), (57, "Blade", 1.24), (250, "Gong", 1), (267, "Machine", .76)],
    "BroodSac": [(0, "Toxin", 1.32), (95, "Water", 1.44), (325, "Drum", .83), (345, "Toxin", .58)],
    "Chrysalis": [(0, "Whip", .89), (63, "Wind", 1.42), (225, "Wind", 1.66), (390, "Chime", .75), (580, "Kick", 1)],
    "Devour": [(0, "Stone", 1.52), (18, "Strike", .96), (67, "Roar", .94), (299, "Toxin", .61), (463, "Pop", .64)],
    "HiveFrenzy": [(0, "Swarm", 1.1), (15, "Wind", .83), (300, "Stone", 1.18), (336, "Swarm", 1.56)],
    "Updraft": [(0, "Wind", .53), (75, "Swarm", .85), (265, "Wind", .77), (517, "Whip", .93)],
    "WingGale": [(0, "Swarm", .84), (0, "Wind", 2.41), (82, "Wind", 2.11), (163, "Wind", 1.73), (286, "Whip", .78)],
    "GravityHymn": [(0, "Choir", 1), (0, "Drum", .97), (120, "Drum", .87), (240, "Drum", .72), (360, "Kick", 1)],
    "HellfireMeteor": [(0, "Flame", .66), (10, "Beam", .65), (74, "Roar", .94), (161, "Stone", .88)],
    "HexBarrier": [(0, "Crystal", .61), (16, "Choir", .98), (92, "Gong", 1.5), (193, "Electric", .6)],
    "RaiderCall": [(0, "Stone", .8), (18, "Roar", 1.81), (416, "Roar", 1.51), (520, "Flame", 1.31)],
    "WarChant": [(0, "Drum", 1), (8, "Choir", .91), (64, "Chime", .5), (230, "Chime", .75), (399, "Chime", 1)],
    "CrimsonGyre": [(0, "Blade", .64), (102, "Wind", .81), (185, "Blade", .83), (323, "Blade", 1.16), (417, "Blade", 1.57)],
    "ReapingGuard": [(0, "Gong", .75), (10, "Blade", .82), (82, "Blade", 1.24), (248, "Shadow", 1.31)],
    "TwinReap": [(0, "Blade", 1.19), (9, "Whip", 1.68), (203, "Wind", 1.91), (256, "Blade", .51), (267, "Kick", 1.17), (276, "Whip", .92)],
    "VenomBloom": [(0, "Toxin", .85), (63, "Blade", .74), (220, "Toxin", 1.34), (328, "Water", .63)],
    "FaultlineKick": [(0, "Strike", .71), (13, "Stone", .58), (110, "Drum", .81), (220, "Stone", 1.15)],
    "MeridianCompass": [(0, "Ratchet", .92), (75, "Ratchet", 1.13), (143, "Ratchet", 1.38), (231, "Strike", 1.11), (234, "Gong", 2)],
    "PulseStep": [(0, "Drum", 1), (71, "Whip", .69), (194, "Drum", 1.5), (294, "Drum", 1.16), (441, "Kick", 1.15)],
    "SkyHammer": [(0, "Drum", .63), (21, "Wind", .65), (66, "Gong", .75), (223, "Stone", .85)],
    "FrostFans": [(0, "Blade", 1.43), (28, "Crystal", 1.24), (81, "Blade", .91), (229, "Sparkle", .76)],
    "FrozenLotus": [(0, "Crystal", .79), (47, "Stone", 2.5), (185, "Crystal", 1.17), (300, "Coins", 1.6), (401, "Sparkle", .66)],
    "PaleGarden": [(0, "Crystal", .5), (75, "Choir", 1.5), (147, "Crystal", .75), (330, "Crystal", 1), (506, "Wind", 1.14)],
    "RimeNeedles": [(0, "Whip", 1.66), (13, "Crystal", 1.4), (60, "Crystal", 1.8), (128, "Crystal", 1.5), (168, "Blade", 1.54)],
    "WinterMirror": [(0, "Crystal", .66), (57, "Draw", 1.83), (285, "Chime", 1), (396, "Crystal", 1.32)],
    "CurseTalisman": [(0, "Whip", .78), (10, "Roar", 1.23), (244, "Gong", .97)],
    "SpiritCall": [(0, "Choir", 1.2), (7, "Roar", .76), (160, "Wind", .69), (368, "Roar", 1.57, .65)],
    "Stampede": [(0, "Drum", .82), (52, "Stone", .77), (124, "Drum", .96), (201, "Roar", 1), (243, "Drum", .78), (326, "Drum", .67)],
    "AbductionBeam": [(0, "Machine", 1.53), (34, "Beam", .68), (162, "Electric", -.87), (362, "Wind", .88)],
    "DroneDeploy": [(0, "Machine", .91), (84, "Swarm", 1.19), (196, "Machine", 1.51), (274, "Swarm", 1.55)],
    "ShieldGrid": [(0, "Electric", 1), (60, "Machine", .68), (148, "Electric", 1.5), (288, "Electric", 2), (320, "Gong", 1.5)],
    "SpiralCharge": [(0, "Beam", 1), (32, "Beam", .75), (128, "Beam", .5), (288, "Electric", .79)],
    "Engulf": [(0, "Shadow", .6), (35, "Toxin", -.88), (313, "Roar", .75), (430, "Pop", .5)],
    "EyeBloom": [(0, "Toxin", .61), (9, "Shadow", .79), (195, "Electric", 1.5), (295, "Beam", 1.42)],
    "GazeLock": [(0, "Shadow", 1.19), (32, "Machine", .72), (215, "Beam", 1.11), (234, "Strike", .7)],
    "SpiralWail": [(0, "Roar", .67), (44, "Choir", 1.39), (101, "Roar", 1.41), (211, "Wind", 1.25)],
    "CursedMend": [(0, "Toxin", 1.25), (22, "Choir", 1.17), (110, "Chime", .75), (280, "Chime", 1)],
    "DomainBarrier": [(0, "Gong", .74), (28, "Wind", -.71), (111, "Crystal", .85), (242, "Shadow", .79)],
    "StitchSwap": [(0, "Whip", 1.43), (81, "Whip", .95), (190, "Toxin", .8), (307, "Blade", 1.5)],
    "Eruption": [(0, "Flame", .65), (21, "Stone", .75), (102, "Roar", .69), (265, "Bloom", .81), (430, "Stone", 1.12)],
    "MagmaVent": [(0, "Flame", 1.2), (12, "Wind", 1.07), (115, "Toxin", .47), (245, "Flame", .74)],
    "MoltenStride": [(0, "Drum", .75), (63, "Flame", .71), (224, "Stone", .66), (326, "Drum", .93)],
    "BarkArmor": [(0, "Stone", 1.43), (44, "Stone", .71), (92, "Drum", .61), (198, "Gong", 1.5)],
    "Bloom": [(0, "Chime", .5), (43, "Water", .88), (192, "Chime", 1), (343, "Choir", 1.38)],
    "RootBind": [(0, "Whip", .69), (59, "Stone", 1.57), (192, "Whip", 1.12), (314, "Drum", .92)],
    "Saplings": [(0, "Stone", 1.2), (40, "Pop", .64), (142, "Pop", .86), (247, "Pop", 1.18), (370, "Water", .72)],
}


SIGNATURES = {
    "L01": [(0, "Swarm", .69), (36, "Blade", 1.21), (160, "Toxin", .77), (227, "Strike", .68)],
    "L02": [(0, "Drum", .93), (67, "Drum", 1.42), (163, "Drum", .71), (181, "Choir", 1.01), (195, "Flame", 1.21)],
    "L03": [(0, "Blade", .82), (62, "Blade", 1.23), (128, "Blade", 1.64), (161, "Gong", 1.5)],
    "L04": [(0, "Machine", 1.22), (78, "Beam", 1.56), (145, "Beam", .78), (275, "Chime", .75)],
    "L05": [(0, "Machine", .66), (8, "Drum", .8), (151, "Roar", .87), (153, "Stone", .77), (301, "Machine", 1.34)],
    "L06": [(0, "Whip", .74), (30, "Shadow", 1.32), (150, "Whip", .97), (166, "Shadow", .83)],
    "L07": [(0, "Crystal", .82), (90, "Crystal", 1.23), (167, "Machine", .8), (205, "Gong", .75)],
    "L08": [(0, "Gong", 1), (26, "Chime", 1), (130, "Coins", .81), (231, "Chime", 1.5)],
    "M01": [(0, "Roar", .69), (26, "Drum", .77), (78, "Flame", .67), (342, "Roar", 1.19), (472, "Wind", 1.4)],
    "M02": [(0, "Blade", .61), (53, "Flame", .94), (148, "Blade", .92), (214, "Chime", .75), (301, "Choir", 1.44)],
    "M03": [(0, "Whip", 1.1), (54, "Blade", .82), (110, "Wind", 1.4), (147, "Blade", 1.15), (198, "Roar", 1.29), (230, "Flame", .87)],
    "M04": [(0, "Shadow", .67), (18, "Beam", -2.1), (327, "Electric", 1.39), (358, "Bloom", 1), (370, "Kick", 1.22)],
    "S01": [(0, "Electric", .68), (95, "Beam", .83), (113, "Beam", 1.23), (220, "Gong", .75), (432, "Machine", .91)],
    "S02": [(0, "Blade", .71), (47, "Blade", 1.19), (148, "Blade", 1.53), (166, "Blade", .54), (190, "Roar", .78), (312, "Gong", 1)],
    "S03": [(0, "Shadow", .7), (30, "Choir", .75), (108, "Coins", .53), (187, "Roar", .77), (320, "Gong", 1.5), (470, "Wind", 1.25)],
    "S04": [(0, "Toxin", -2.4), (23, "Whip", 1.61), (182, "Strike", .83), (194, "Blade", .58), (216, "Kick", 1.31), (280, "Toxin", .76), (330, "Water", .55, .48)],
}


LIFECYCLE = {
    "BossSpawn": [(0, "Gong", .75), (15, "Drum", .82), (128, "Choir", .83), (255, "Roar", .92), (423, "Kick", 1), (455, "Flame", .74)],
    "BossDeath": [(0, "Bloom", .92), (12, "Stone", .64), (79, "Roar", .67), (292, "Crystal", .55), (705, "Drum", .69), (718, "Stone", .88), (872, "Coins", .7)],
    "BossBlock": [(0, "Gong", 2), (8, "Strike", 1.43), (52, "Machine", 1.02)],
    "BossBreak": [(0, "Crystal", .51), (31, "Stone", .93), (63, "Coins", 1.65), (111, "Kick", 1.52)],
}


WINDUPS = {
    # Main sound, accelerating detail, opening pitch, vocal color.
    "CrimsonKnight": ("Blade", "Machine", .78, [355, 850, 1700]),
    "KingAnt": ("Swarm", "Toxin", 1.21, [544, 1180, 2600]),
    "MageOrc": ("Choir", "Flame", .84, [385, 841, 1220]),
    "CrescentLord": ("Gong", "Blade", .92, [292, 873, 2044]),
    "DrumbeatFiend": ("Strike", "Drum", .89, [401, 620, 1320]),
    "MountainSerpent": ("Crystal", "Sparkle", .82, [719, 1310, 2570]),
    "GiantBeastSpirit": ("Roar", "Wind", .69, [301, 576, 1520]),
    "MothershipCore": ("Beam", "Ratchet", 1.1, [320, 1000, 2440]),
    "SpiralIdol": ("Shadow", "Electric", .75, [442, 780, 2630]),
    "FlowerCurse": ("Whip", "Choir", 1.33, [650, 1420, 2640]),
    "FourHandSovereign": ("Flame", "Stone", .74, [330, 701, 1230]),
    "HollowCocoonColossus": ("Stone", "Chime", .76, [470, 930, 1470]),
}
LONG = {"CrescentLord", "DrumbeatFiend", "MountainSerpent", "MothershipCore",
        "SpiralIdol", "FourHandSovereign", "HollowCocoonColossus"}
CORE = "Blade Chime Crystal Electric Flame Impact Machine Pop Shadow Sparkle Stone Strike Toxin Water Wind".split()


def phrase(duration, events):
    x = np.zeros_like(clock(duration))
    for ms, name, pitch, *gain in events:
        sample = tape(gesture(name), pitch)
        # Match body level without flattening short percussive transients.
        ref = rms(sample[:round(RATE * .18)])
        sample *= .23 / max(.07, ref, np.max(np.abs(sample)) * .16)
        layer(x, taper(sample, .0007), ms / 1000, gain[0] if gain else 1)
    return x


def feature(duration, events):
    """A short, dark resonance under the lead gives large events physical scale."""
    x = phrase(duration, events)
    t = clock(duration)
    first = events[0][1]
    f = 73.42 if first in ("Drum", "Stone", "Kick", "Flame", "Machine", "Roar") else 110
    pulse = np.zeros_like(t)
    for detune in (.989, 1.008, 1.496):
        p = phase(detune * f * (1 + .48 * np.exp(-t / .037) + .004 * noise(t, 5, 17)))
        pulse += np.sin(p + .34 * np.sin(p)) + .27 * np.sin(2 * p) + .18 * np.sin(3 * p)
    pulse = .104 * pulse + .087 * noise(t, 83, 324)
    x += taper(pulse * np.exp(-t / .3), .024)
    return x


def rise(model, lead):
    first, detail, pitch, formants = WINDUPS[model]
    events = [(0, first, pitch, .88), (0, "Drum", pitch * 1.25, .51)]
    beats = [.28, .56, .76, .885] if lead < 2 else [.18, .36, .52, .65, .76, .85, .92]
    for at in beats:
        events.append((lead * at * 1000, detail, pitch * (.94 + at), .23 + .49 * at))
    x = phrase(lead + .1, events)
    t = clock(lead)
    # Keep the release out of the warning. The last 35 ms open a gap for the hit.
    layer(x, throat(lead * 1.1, pitch * 84, 1.6, formants), 0, .33)
    layer(x, air(lead, 206, 3170, .97) * (t / lead) ** 2, 0, .44)
    layer(x, tape(texture("M03_14"), .59), lead - .271, .62)
    x *= np.interp(np.arange(len(x)) / RATE, [0, lead - .04, lead, lead + .1], [1, 1, .04, 0])
    return x


def master(x, spacious=False):
    # Compensate for the bass-heavy score and preserve small speaker attacks.
    body = band(x, 48, 12200)
    body += .23 * band(body, 330, 2600)
    body += .41 * signal.sosfilt(signal.butter(1, 530, fs=RATE, output="sos"), body)
    x = hall(body, 1.72 if spacious else .68, .38 if spacious else .17)
    x = taper(x, .00065, min(.13, len(x) / RATE * .17))
    window = round(RATE * .08)
    loudest = max(rms(x[i:i + window]) for i in range(0, len(x) - window, window // 2))
    x = np.tanh(x * .38 / loudest)
    x = band(x, 38, 13400)
    x = taper(normalized(x), .00035, .012) * .76
    assert np.isfinite(x).all()
    return np.round(32767 * x).astype(np.int16)


def render():
    for name in CORE + ["Shot"]:
        yield "CombatCore", name, lambda n=name: gesture(n)[:round(RATE * (.22 if n == "Shot" else .7))]
    yield "CombatCore", "Charge", lambda: rise("MountainSerpent", .82)
    for name in CORE:
        def fire(n=name):
            # Compact launch gesture with a common quiet attack and distinct material.
            return phrase(.26, [(0, "Shot", 1.3, .38), (2, n, 1.29), (18, "Wind", 2.11, .29)])
        yield "CombatCore", "Fire" + name, fire
    for name in CORE:
        def hit(n=name):
            extra = "Blade" if n == "Machine" else "Stone" if n in ("Impact", "Strike", "Flame") else "Strike"
            return phrase(.55 if n == "Strike" else 1.1,
                          [(0, n, .79), (4, extra, 1.62, .72), (14, "Kick", 1.2, .69)])
        yield "CombatCore", "Hit" + name, hit
    for name, score in LIFECYCLE.items():
        duration = {"BossBlock": .66, "BossBreak": 1.1, "BossDeath": 2.1, "BossSpawn": 1.8}[name]
        yield "CombatCore", name, lambda s=score, d=duration: phrase(d, s)
    for model in WINDUPS:
        yield "BossWindup", "Rise" + model, lambda m=model: rise(m, 1.4)
        if model in LONG:
            yield "BossWindup", "LongRise" + model, lambda m=model: rise(m, 3.5)
    for name, score in CASTS.items():
        yield "BossCast", "Cast" + name, lambda s=score: feature(1.32, s)
    for name, score in SIGNATURES.items():
        duration = {"L": 1.12, "M": 1.38, "S": 1.55}[name[0]]
        yield "DiceSignature", "Sig" + name, lambda d=duration, s=score: feature(d, s)


def montage(sounds):
    reel = np.zeros_like(clock(22))
    for at, model, cast, material in (
        (0, "CrescentLord", "TwinReap", "Wind"),
        (3, "KingAnt", "WingGale", "Toxin"),
        (6, "MountainSerpent", "FrozenLotus", "Water"),
        (9, "MothershipCore", "SpiralCharge", "Impact"),
    ):
        layer(reel, sounds["Rise" + model], at, .65)
        layer(reel, sounds["Cast" + cast], at + 1.4)
        layer(reel, sounds["Hit" + material], at + 1.4, .56)
    for i, key in enumerate(["SigL04", "SigM01", "SigM04", "SigS02", "SigS04", "BossDeath"]):
        layer(reel, sounds[key], 12 + i * 1.55)
    sf.write(SFX / "Audition.wav", normalized(reel) * .82, RATE)


def main():
    global rng
    BANKS.mkdir(parents=True, exist_ok=True)
    manifest, sounds, banks = {}, {}, {}
    gap = np.zeros(round(.22 * RATE), dtype=np.int16)
    for bank, name, make in render():
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        x = master(make(), bank != "CombatCore" or name.startswith("Boss"))
        sounds[name] = x / 32768.
        parts = banks.setdefault(bank, [gap])
        start = sum(map(len, parts))
        assert name not in manifest
        manifest[name] = dict(bank=bank, start=round(start / RATE, 6), finish=round((start + len(x)) / RATE, 6))
        parts.extend([x, gap])
    for bank, parts in banks.items():
        path = BANKS / (bank + ".wav")
        data = np.concatenate(parts)
        sf.write(path, data, RATE, subtype="PCM_16")
        readback, rate = sf.read(path, dtype="int16")
        assert rate == RATE and np.array_equal(readback, data)
        assert path.stat().st_size < 20000000 and len(data) < 420 * RATE
        print(f"{bank}: {len(parts)//2} sounds, {len(data)/RATE:.3f}s, {path.stat().st_size} bytes")
    (BANKS / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    montage(sounds)
    with (BANKS / "measurements.csv").open("w", newline="") as report:
        writer = csv.writer(report)
        writer.writerow(["Cue", "Seconds", "Peak dBFS", "RMS dBFS", "4x peak dB", "300-5000 Hz energy (%)"])
        for name, audio in sounds.items():
            peak = np.max(np.abs(audio))
            oversampled = np.max(np.abs(signal.resample_poly(audio, 4, 1)))
            assert 0 < peak < .8 and oversampled < 1 and audio[0] == audio[-1] == 0
            energy = abs(np.fft.rfft(audio)) ** 2
            hz = np.fft.rfftfreq(len(audio), 1 / RATE)
            mids = energy[(hz > 300) & (hz < 5000)].sum() / energy.sum()
            writer.writerow([name, len(audio) / RATE, *np.round(20 * np.log10([peak, rms(audio), oversampled]), 2),
                             round(100 * mids, 1)])


if __name__ == "__main__":
    main()
