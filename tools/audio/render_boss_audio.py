"""Render original combat regions using the shared synthesis primitives.

Run with python -B tools/audio/render_boss_audio.py. No network or upload steps.
"""
import csv
import json

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

from render_combat_banks import (
    HIDE, ICE, STEEL, RATE, SFX, WINDUPS, LONG, air, band, clock, droplets,
    gesture, hall, layer, noise, normalized, phase, rms, strike, tape, taper, throat,
)
from render_game_feedback import blank, seed

OUT = SFX / "banks" / "boss_v2"


def db(x):
    return round(float(20 * np.log10(max(x, 1e-8))), 2)


def save(bank, entries):
    # Separate indices let one bank be rebuilt without touching other uploads.
    OUT.mkdir(parents=True, exist_ok=True)
    gap = blank(.22)
    index, chunks, rows = {}, [gap], []
    pos = len(gap)
    for name, x in entries:
        peak = np.max(np.abs(resample_poly(x, 4, 1)))
        assert peak < .92 and np.isfinite(x).all() and name not in index
        energy = abs(np.fft.rfft(x)) ** 2
        f = np.fft.rfftfreq(len(x), 1 / RATE)
        bright = round(float(100 * sum(energy[f > 3000]) / sum(energy)), 2)
        rows.append([name, round(len(x) / RATE, 5), db(peak), db(rms(x)), bright])
        index[name] = dict(bank=bank, start=round(pos / RATE, 6),
                           finish=round((pos + len(x)) / RATE, 6))
        chunks.extend([x, gap])
        pos += len(x) + len(gap)
    sf.write(OUT / (bank + ".wav"), np.concatenate(chunks), RATE, subtype="PCM_16")
    (OUT / (bank + ".json")).write_text(json.dumps(index, indent=2) + "\n", encoding="utf8")
    with (OUT / (bank + ".csv")).open("w", encoding="utf8", newline="") as data:
        table = csv.writer(data)
        table.writerow(["Cue", "Seconds", "4x peak dB", "RMS dBFS", "Energy above 3 kHz (%)"])
        table.writerows(rows)


def velvet(d, freq, lift=1, attack=.04):
    t = clock(d)
    x = blank(d)
    for ratio, amplitude in ((1, .72), (1.004, .33), (1.5, .31), (2.001, .23), (3.01, .11)):
        p = phase(ratio * freq * lift ** (t / d) * (1 + .002 * np.sin(26 * t)))
        x += amplitude * np.sin(p + .42 * np.sin(.5 * p))
    return taper(x, attack, d * .68)


def arbiter():
    # Ivory wheel, felted brass and a breath of higher overtones. Every-hit
    # learning and chip are short mechanical details with no prolonged bell.
    for key, d, f, decay, peak in [
        ("Fire", .142, 485, .018, .56), ("Hit", .144, 282, .024, .57),
        ("Heavy", .208, 196, .041, .61), ("Learn", .102, 587, .016, .47),
        ("Chip", .097, 436, .013, .46), ("Turn", .252, 329, .034, .57),
        ("Halo", .36, 367, .046, .53), ("Prime", .57, 294, .071, .61),
        ("Reckon", .61, 220, .085, .62), ("Summon", .54, 440, .061, .6),
        ("Merge", .69, 293.66, .08, .6), ("Verdict", .5, 220, .095, .67),
        ("Slam", .89, 146.83, .146, .69),
    ]:
        seed("Arbiter" + key)
        x = blank(d)
        layer(x, strike(f, decay, (1, 1.5, 2, 2.99, 4.1), .056))
        layer(x, air(d * .91, 1750, 420, .21), .002, .4 if key == "Fire" else .17)
        if key in ("Hit", "Turn", "Heavy", "Slam"):
            layer(x, strike(f * .68, decay * .78, HIDE, .62), .003, .77)
        if key in ("Turn", "Merge", "Verdict"):
            for i, at in enumerate((.024, .069, .102)):
                layer(x, strike(422 + 76 * i, .011, HIDE), at, .47)
        if d > .28:
            layer(x, velvet(d, f * .75, 1.49 if key == "Verdict" else 1), 0, .56)
            layer(x, strike(1174.66, decay * .92, ICE, .004), .028, .22)
            layer(x, strike(1760, decay, (1, 1.006)), .072, .13)
            notes = {"Merge": (1.5, 2, 3), "Summon": (1.5, 2), "Reckon": (2, 1.5),
                     "Slam": (2, 3, 4), "Prime": (2, 3), "Halo": (1.5,)}
            for i, ratio in enumerate(notes.get(key, ())):
                layer(x, strike(f * ratio, decay, (1, 2.001, 3.01)), .062 + .084 * i, .42)
            if key == "Verdict":
                layer(x, air(d, 200, 1740, .93), 0, .55)
            if key == "Slam":
                layer(x, gesture("Gong"), 0, .72)
            x = hall(x, .67, .2)
        x = band(band(x, 92, 2500), 88, 2250)
        yield "SigL08" if key == "Verdict" else "Arbiter" + key, peak * normalized(taper(x, .002, .025))

# Main pitch, entrance, object, contact and finishing material. Only the last
# two beats of a warning accelerate. Long warnings have a sustained inner voice.
PALETTES = {
    "KingAnt": (98, "Wings", "Husk", "Claw", "Molt"),
    "MageOrc": (82, "Chant", "Seal", "Plume", "Hymn"),
    "CrimsonKnight": (110, "Horn", "Guard", "Edge", "Spurs"),
    "CrescentLord": (123, "Sickle", "Venom", "Slice", "Wraith"),
    "DrumbeatFiend": (92, "Taiko", "Compass", "Palm", "Reed"),
    "MountainSerpent": (147, "Glass", "Frost", "Fan", "Blooming"),
    "GiantBeastSpirit": (87, "Howl", "Paper", "Hoof", "Shrine"),
    "MothershipCore": (130, "Orbit", "Servo", "Pulse", "Tractor"),
    "SpiralIdol": (78, "Wraith", "Eye", "Suction", "Scream"),
    "FlowerCurse": (139, "Blooming", "Thread", "Petal", "Lament"),
    "FourHandSovereign": (73, "Plume", "Cinder", "Quake", "Furnace"),
    "HollowCocoonColossus": (65, "Forest", "Branch", "Bark", "Reed"),
}

# Millisecond offsets start at the authoritative cast. Each phrase leaves room
# for the simultaneous material contact and tells a distinct short story.
SCORES = {
    # KingAnt
    "WingGale": "0:Wings 54:Fan 155:Claw 225:Wings:1.54",
    "BroodSac": "0:Husk 66:Venom 225:Husk:1.33 313:Wings",
    "Chrysalis": "0:Molt 90:Husk:.84 192:Blooming:.75 344:Husk:1.58",
    "Updraft": "0:Lift 29:Wings:.8 224:Lift:1.28 405:Wings:1.68",
    "HiveFrenzy": "0:Claw 24:Wings:1.48 106:Claw:1.2 195:Claw:1.58 222:Howl:1.4",
    "Devour": "0:Suction 154:Husk:.71 226:Claw:.59 242:Molt:.71",
    # MageOrc
    "GravityHymn": "0:Hymn 50:Fall 201:Seal:.72 410:Chant:.75",
    "RaiderCall": "0:Horn 66:Taiko 194:Horn:1.5 309:Spurs",
    "HellfireMeteor": "0:Fall 36:Plume 166:Quake 327:Cinder:.72",
    "WarChant": "0:Chant 11:Taiko:.74 197:Chant:1.5 315:Taiko",
    "HexBarrier": "0:Seal 88:Seal:1.5 183:Seal:2 230:Hymn:1.46",
    # CrimsonKnight
    "BladeRush": "0:Slice 39:Edge:.82 141:Slice:1.48 197:Edge:1.25",
    "ShadowRanks": "0:Spurs 79:Horn:.75 178:Spurs:1.16 328:Guard:.76",
    "ParryStance": "0:Guard 44:Edge 177:Spurs:1.4 290:Guard:1.5",
    "VowMark": "0:Seal 92:Edge:.6 194:Seal:.75 339:Guard:1.21",
    "CrimsonFury": "0:Horn 62:Plume:1.44 121:Edge 273:Horn:1.48",
    # CrescentLord
    "TwinReap": "0:Slice:1.29 32:Sickle:1.4 173:Slice:.78 206:Sickle:.85",
    "VenomBloom": "0:Venom 45:Sickle:.77 178:Venom:1.57 258:Molt",
    "ReapingGuard": "0:Sickle:.82 60:Guard:1.29 174:Sickle:1.32 255:Wraith",
    "CrimsonGyre": "0:Slice:.72 109:Sickle:.91 216:Slice 318:Sickle:1.27 421:Slice:1.46 516:Sickle:1.62",
    # DrumbeatFiend
    "MeridianCompass": "0:Compass 112:Compass:1.26 210:Palm 240:Reed:1.5",
    "SkyHammer": "0:Fall:1.45 12:Palm:.67 107:Taiko:.73 206:Quake:1.2",
    "PulseStep": "0:Taiko 58:Slice 162:Taiko:1.33 235:Slice:1.39 323:Palm:.75",
    "FaultlineKick": "0:Palm 31:Quake 113:Branch:.7 183:Quake:1.52",
    # MountainSerpent
    "FrostFans": "0:Fan 48:Fan:1.41 102:Frost:1.15 164:Glass",
    "FrozenLotus": "0:Frost:.68 90:Glass:.75 192:Glass 315:Glass:1.5 370:Blooming",
    "RimeNeedles": "0:Fan:1.67 32:Shard 85:Shard:1.2 132:Shard:1.5 171:Shard:1.82",
    "WinterMirror": "0:Glass:.68 75:Lift:1.62 223:Frost 335:Glass:1.36",
    "PaleGarden": "0:Frost:.7 76:Blooming 134:Glass 262:Glass:1.49 377:Glass:2 461:Fan:.76",
    # GiantBeastSpirit
    "CurseTalisman": "0:Paper 61:Seal 130:Howl:1.35 364:Shrine",
    "SpiritCall": "0:Shrine 41:Howl 190:Reed:1.25 348:Howl:1.53",
    "Stampede": "0:Hoof 53:Hoof:1.14 141:Howl:.83 193:Hoof:.94 263:Hoof:.75 398:Hoof:.68",
    # MothershipCore
    "AbductionBeam": "0:Tractor 28:Lift 161:Pulse:1.48 212:Orbit:1.49",
    "DroneDeploy": "0:Servo 94:Orbit:1.39 180:Servo:1.54 239:Orbit:1.86",
    "ShieldGrid": "0:Pulse:.78 63:Pulse 127:Pulse:1.34 191:Pulse:1.5 244:Servo 298:Orbit",
    "SpiralCharge": "0:Tractor:1.35 22:Tractor:.68 168:Pulse 271:Quake:1.31",
    # SpiralIdol
    "EyeBloom": "0:Eye 111:Eye:1.32 190:Eye:1.58 280:Wraith",
    "GazeLock": "0:Wraith 25:Eye:.89 193:Seal:.67 207:Eye:1.44",
    "SpiralWail": "0:Scream 46:Wraith:.81 169:Scream:1.56 268:Fan:.68",
    "Engulf": "0:Suction:.81 185:Eye:.54 260:Howl:.62 385:Husk:.61",
    # FlowerCurse
    "CursedMend": "0:Petal 37:Blooming 135:Thread 201:Glass:1.25 303:Lament",
    "DomainBarrier": "0:Seal:.74 29:Lament 134:Thread:.65 212:Seal:1.49",
    "StitchSwap": "0:Thread 78:Thread:1.48 146:Petal 219:Thread:.74 292:Shard:.83",
    # FourHandSovereign
    "MagmaVent": "0:Plume 33:Cinder 109:Lift 273:Plume:1.62",
    "MoltenStride": "0:Quake 55:Furnace:1.28 195:Quake:1.21 282:Cinder",
    "Eruption": "0:Furnace 11:Quake:.7 145:Plume 226:Quake:1.4 396:Cinder:.85",
    # HollowCocoonColossus
    "RootBind": "0:Branch 59:Thread:.62 144:Branch:1.52 233:Bark 356:Forest",
    "Saplings": "0:Bark 51:Branch 142:Branch:1.32 220:Branch:1.58 312:Forest:1.43",
    "BarkArmor": "0:Bark 80:Bark:1.3 145:Bark:1.52 230:Forest:.81",
    "Bloom": "0:Forest 64:Reed:.86 168:Petal 233:Branch:1.4 362:Blooming:.76",
}

# Pitch, decay, inharmonic modes and bend of the resonator around a contact.
STRIKES = {
    "Husk": (313, .04, (1, 1.573, 3.9, 5.7), .36),
    "Claw": (523, .038, STEEL, .13),
    "Guard": (247, .29, STEEL, .08),
    "Edge": (554, .15, (1, 1.491, 2.47, 4.74), .11),
    "Sickle": (392, .106, (1, 1.013, 2.43, 4.61, 7.2), .19),
    "Taiko": (95, .215, HIDE, .73),
    "Palm": (154, .09, (1, 1.62, 2.41, 3), 1.44),
    "Shard": (740, .078, (1, 1.51, 2.14), .052),
    "Hoof": (134, .071, (1, 1.41, 2.54, 4.522), .51),
    "Thread": (440, .074, (1, 2, 3.02, 4.04, 5.09), -.74),
    "Branch": (277, .058, (1, 2.31, 3.9, 5.21), .41),
    "Bark": (123, .137, (1, 2.69, 4.51, 5.23), .61),
}
VOICES = {
    "Howl": (103, .63, [415, 893, 1840]),
    "Scream": (161, 1.74, [612, 1140, 2520]),
    "Chant": (98, .91, [405, 850, 1430]),
    "Lament": (199, .68, [607, 1350, 2580]),
    "Molt": (155, 1.27, [740, 1230, 2450]),
    "Wraith": (80, .52, [375, 704, 2260]),
}
CHORDS = {
    "Glass": (587, (1, 2.008, 3.012), .231),
    "Seal": (196, (1, 1.501, 2, 3.101), .235),
    "Hymn": (123, (1, 1.5, 2.01, 2.5), .45),
    "Blooming": (294, (1, 1.5, 2.003, 3), .38),
    "Horn": (110, (1, 1.498, 2), .36),
    "Shrine": (220, (1, 2.02, 3.08, 4.11), .44),
    "Reed": (330, (1, 1.002, 2, 3), .32),
}
SWEEPS = {
    "Fan": (.218, 2340, 576, .23), "Lift": (.46, 240, 3700, .61),
    "Fall": (.36, 3150, 134, .28), "Slice": (.137, 5700, 450, .29),
    "Suction": (.284, 334, 1250, .74),
}


def material(key):
    if key in STRIKES:
        f, d, modes, bend = STRIKES[key]
        x = strike(f, d, modes, bend)
        layer(x, droplets(min(.2, 3 * d), f * 1.55, 17, "stone"), .002, .32)
        layer(x, air(.067, f * 6, f * 1.6, .09), .001, .62)
        if key in ("Edge", "Sickle", "Claw", "Thread"):
            layer(x, air(.16, 3450, 350, .18), .001, .67)
        if key in ("Edge", "Sickle", "Guard"):
            layer(x, strike(f * .45, .18, STEEL, .021), .012, .66)
            layer(x, air(.28, 950, 180, .19), 0, .57)
        return x
    if key in VOICES:
        f, end, vowels = VOICES[key]
        x = throat(.76, f, end, vowels)
        layer(x, throat(.69, f * .746, end, vowels), .051, .68)
        return x
    if key in CHORDS:
        f, chord, d = CHORDS[key]
        x = blank(d * 3)
        for i, ratio in enumerate(chord):
            if key in ("Glass", "Seal", "Shrine"):
                note = strike(f * ratio, d, (1, 2.024, 3.12), .016)
            else:
                note = velvet(d * 2, f * ratio, .955 if key == "Horn" else 1.02, .039)
                if key == "Horn":
                    note = np.tanh(2 * note)
            layer(x, note, i * .024, .74 ** i)
        if key == "Glass":
            layer(x, droplets(.53, 1360, 29, "ice"), .006, .64)
            layer(x, air(.38, 2850, 670, .11), 0, .53)
        return x
    if key in SWEEPS:
        d, a, b, peak = SWEEPS[key]
        t = clock(d)
        x = air(d, a, b, peak)
        x += .36 * taper(np.sin(phase(.46 * a * (b / a) ** (t / d))), peak * d, d * (1 - peak))
        return x
    if key in ("Orbit", "Tractor", "Pulse", "Eye"):
        start, end, rate, d = {
            "Orbit": (155, 340, 19, .53), "Tractor": (92, 253, 12, .704),
            "Pulse": (377, 79, 40, .18), "Eye": (209, 122, 8, .245),
        }[key]
        t = clock(d)
        f = start * (end / start) ** (t / d) * (1 + .044 * np.sin(rate * t * 6.28))
        p = phase(f)
        x = np.sin(p + 1.68 * np.sin(1.51 * p)) + .48 * np.sin(p * 2.014)
        x *= .71 + .29 * np.sin(rate * t * 6.28)
        return taper(x, .007, .66 * d) + .35 * air(d, 1850, 290, .12)
    if key in ("Plume", "Furnace", "Quake", "Forest"):
        f, top, decay = {"Plume": (93, 2450, .238), "Furnace": (67, 813, .387),
                         "Quake": (78, 404, .158), "Forest": (204, 2790, .248)}[key]
        t = clock(.93)
        x = (noise(t, f, top) + noise(t, f, f * 2)) * (1 + .39 * noise(t, 8, 31))
        x *= np.exp(-t / decay)
        layer(x, strike(f, decay, HIDE, 1.47), .002, 1.4)
        layer(x, droplets(.68, f * 5, 63, "stone"), .008, 1.56)
        return x
    if key == "Compass":
        x = blank(.116)
        for i in range(4):
            t = clock(.031)
            tick = noise(t, 830, 4600) * np.exp(-t / .005)
            layer(x, tick, .024 * i, .82)
            layer(x, strike(390 + 12 * i, .009, HIDE, .032), .024 * i, .69)
        return x
    if key in ("Spurs", "Paper", "Petal", "Cinder", "Frost"):
        f, n, kind, d = {
            "Spurs": (659, 13, "ember", .17),
            "Paper": (1440, 57, "ember", .21), "Petal": (1320, 32, "ember", .41),
            "Cinder": (932, 87, "ember", .54), "Frost": (988, 36, "ice", .4),
        }[key]
        x = droplets(d, f, n, kind)
        layer(x, air(d, 3300, f, .21), 0, .33)
        return x
    return gesture({"Wings": "Swarm", "Venom": "Toxin", "Servo": "Machine"}[key])


def place(x, ms, key, speed=1, gain=1):
    sample = tape(material(key), speed)
    scale = .19 / max(.05, rms(sample[:round(RATE * .24)]), abs(sample).max() * .17)
    layer(x, taper(sample, .0012, .022), ms / 1000, gain * scale)


def polish(x, peak=.71, wet=.31, release=.11):
    x = band(x, 57, 8400)
    x += .22 * band(x, 280, 2200)
    x = hall(x, 1.48, wet)
    x = taper(x, .0009, release)
    peak_window = max(rms(b) for b in np.array_split(x, round(len(x) / RATE * 10)))
    x = np.tanh(x * .26 / peak_window)
    return peak * normalized(taper(band(x, 50, 10400), .0008, .012))


def casts():
    for name, score in SCORES.items():
        seed("CastV2" + name)
        x = blank(1.32)
        for i, event in enumerate(score.split()):
            when, key, *rate = event.split(":")
            place(x, int(when), key, float(rate[0]) if rate else 1, 1 if i == 0 else .85)
        if name in ("RimeNeedles", "PaleGarden", "StitchSwap"):
            x = band(x, 75, 3200)
        yield "Cast" + name, polish(x)


def rises():
    for model, (f, hero, detail, hit, finish) in PALETTES.items():
        for lead in ([1.4, 3.5] if model in LONG else [1.4]):
            name = ("LongRise" if lead > 2 else "Rise") + model
            seed(name)
            t = clock(lead)
            u = t / lead
            x = velvet(lead, f * 1.48, 1.52, lead * .34) * .104
            x += throat(lead, f * 1.14, 1.39, WINDUPS[model][3]) * .19
            x += air(lead, 295, 2540, .95) * .25 * u ** 2
            place(x, 0, hero, .86, .61)
            if lead > 2:
                place(x, lead * 230, finish, .77, .64)
                place(x, lead * 450, hero, 1.03, .61)
                place(x, lead * 595, detail, 1.12, .42)
            for rel in (.36, .71, .851):
                place(x, lead * rel * 1000, detail, .63 + rel, .27 + .43 * rel)
            # Leave a small gap before the independent server strike.
            yield name, polish(x, .64, .22, .055)


def lifecycle():
    for model, (f, hero, detail, hit, finish) in PALETTES.items():
        seed(model + "Spawn")
        # Land first, reveal the identity on the roar, then let a short idle
        # breath die away before the boss starts its first warning.
        x = blank(2.36)
        place(x, 0, hit, .78)
        place(x, 21, "Taiko", .9, .65)
        place(x, 138, hero, .81, .84)
        place(x, 766 if model in ("KingAnt", "MageOrc", "CrimsonKnight") else 534, finish)
        layer(x, velvet(1.8, f * 1.5, 1.01, .18), .27, .109)
        layer(x, throat(1.07, f, .8, WINDUPS[model][3]), .76, .15)
        yield "BossSpawn" + model, polish(x, .71, .35)
        seed(model + "Death")
        x = blank(1.83)
        collapse = {"KingAnt": 900, "MageOrc": 933, "CrimsonKnight": 933}.get(model, 785)
        place(x, 0, hero, 1.25)
        place(x, 84, finish, .69, .73)
        layer(x, throat(.94, f * 1.51, .34, WINDUPS[model][3]), .017, .29)
        place(x, collapse, hit, .67, 1.26)
        place(x, collapse + 12, "Quake", .97, .52)
        place(x, collapse + 46, detail, 1.45, .68)
        yield "BossDeath" + model, polish(x, .67, .34)


def contacts():
    for model, (f, hero, detail, hit, finish) in PALETTES.items():
        seed(model + "Contact")
        x = blank(.416)
        place(x, 0, hit, 1.33, .87)
        layer(x, strike(f * 1.47, .078, HIDE, 1.58), .001, .42)
        yield "BossContact" + model, polish(x, .56, .14, .094)
        x = blank(.38)
        place(x, 0, detail, 1.52)
        place(x, 88, hit, 1.73, .38)
        yield "BossBlock" + model, polish(x, .45, .18)
        x = blank(.84)
        place(x, 0, detail, .78)
        place(x, 56, hit, .96, .74)
        layer(x, droplets(.37, f * 6, 51, "stone"), .04, .48)
        place(x, 124, finish, 1.48, .57)
        yield "BossBreak" + model, polish(x, .7, .26)


if __name__ == "__main__":
    save("ArbiterV2", arbiter())
    save("BossCastV2", casts())
    save("BossWindupV2", rises())
    save("BossLifeV2", lifecycle())
    save("BossContactV2", contacts())
