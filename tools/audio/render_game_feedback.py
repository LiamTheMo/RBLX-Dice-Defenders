"""Original Dice Defenders interface and gameplay sounds.

Run with Python 3, NumPy, SciPy and soundfile. The generator uses the shared
combat synthesis primitives but reads no samples or other rendered audio.
"""
import csv
import json
from pathlib import Path
import zlib

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

import render_combat_banks as dsp
from render_combat_banks import (
    HIDE, ICE, RATE, TAU, air, band, clock, droplets, hall, layer, noise,
    normalized, phase, rms, strike, taper,
)

OUT = Path(__file__).resolve().parents[2] / "Assets/SFX/game_rework"
WOOD = (1, 1.53, 2.83, 4.17, 6.2, 8.13)
GOLD = (1, 1.017, 2.53, 3.91, 5.31)
GLASS = (1, 2.003, 3.02, 4.34, 5.43)
PIPS = (587.33, 659.26, 739.99, 880, 987.77, 1174.66)


def blank(duration):
    return np.zeros(round(duration * RATE))


def seed(key):
    dsp.rng = np.random.default_rng(zlib.crc32(key.encode()))


def rush(length, start, end, peak=.3):
    return normalized(air(length, start, end, peak))


def tick(f, decay=.013):
    # Hard lacquer against a softer core, followed by a short, quieter rebound.
    x = strike(f, decay, WOOD, .07)
    t = clock(.023)
    layer(x, taper(noise(t, 1250, 8700) * np.exp(-t * 430), .00012, .002), 0, .42)
    layer(x, strike(f * 1.75, .005, WOOD), .009, .36)
    return normalized(x)


def drum(f, d=.09):
    t = clock(5 * d)
    p = phase(f * (1 + 2.55 * np.exp(-t / .013)))
    return taper((np.sin(p) + .35 * np.sin(2 * p) + .18 * np.sin(3.1 * p))
                 * np.exp(-t / d), .001)


def bloom(f, d, modes=GLASS, bend=.012):
    return normalized(strike(f, d, modes, bend))


def twinkle(x, at, span, level, pitches, decay=.09):
    for i, hz in enumerate(pitches):
        layer(x, bloom(hz, decay), at + span * (i / (len(pitches) - 1)) ** 1.24,
              level * (.89 ** i))


def ui():
    x = blank(.13)
    layer(x, tick(1020, .008), 0, 1.11)
    layer(x, bloom(740, .016, GLASS, -.11), .004, .48)
    layer(x, tick(1350), .017, .48)
    yield "UiClick", x, .18, 1
    for opening in (True, False):
        x = blank(.43 if opening else .33)
        layer(x, tick(700 if opening else 555))
        layer(x, rush(.19, 380, 2800, .42) if opening else rush(.15, 2200, 290), .004, .61)
        layer(x, drum(180 if opening else 136, .04), .008 if opening else .082, .38)
        notes = (587, 880, 1175) if opening else (740, 440)
        twinkle(x, .009, .095 if opening else .066, .95, notes, .071 if opening else .044)
        layer(x, tick(995 if opening else 420), .104 if opening else .085, .74)
        yield "UiOpen" if opening else "UiClose", x, .23, 2
    for i, f in enumerate((440, 494, 587), 1):
        x = blank(.21)
        layer(x, bloom(f, .037, (1, 2, 3), -.62))
        layer(x, tick(f * 2.5), .003, .63)
        layer(x, bloom(2 * f, .026), .024, .44)
        yield f"UiPop{i}", x, .15, 1
        x = blank(.095)
        layer(x, tick(f * 1.22, .009))
        layer(x, tick(f * 2.11, .006), .022, .61)
        layer(x, bloom(f, .014, WOOD, .22), .009, .74)
        yield f"TraitClick{i}", x, .13, 1


def rewards():
    for item in (False, True):
        x = blank(.57)
        layer(x, drum(126, .055), .002, .68)
        layer(x, rush(.26, 280, 3100), .005, .78)
        layer(x, tick(444), .001)
        for i in range(12):
            at = .019 + .36 * (i / 11) ** 1.45
            sound = tick(dsp.rng.uniform(470, 1400)) if item else bloom(
                PIPS[i % 6] * (2 if i % 3 else 1), .044, GOLD)
            layer(x, sound, at, .78 - i * .047)
        if item:
            twinkle(x, .04, .14, .53, (440, 587, 880), .054)
        yield "RewardScatter" if item else "RewardBurst", x, .22, 2
    x = blank(.36)
    layer(x, drum(184, .048), 0, .67)
    layer(x, tick(460, .023))
    layer(x, tick(900), .062, .42)
    twinkle(x, .018, .056, .66, (440, 880), .05)
    yield "RewardPlop", x, .15, 1
    for i, f in enumerate((587.33, 739.99, 880), 1):
        for kind in ("Coin", "Gem", "Crystal", "Xp"):
            x = blank(.25 if kind != "Crystal" else .34)
            if kind == "Coin":
                layer(x, tick(1680), 0, .77)
                layer(x, bloom(f * 2, .038, GOLD))
                layer(x, bloom(f * 3, .031, GOLD), .032, .64)
            elif kind == "Gem":
                layer(x, tick(1110), 0, .69)
                twinkle(x, .002, .042, 1, (f, f * 2), .048)
            elif kind == "Crystal":
                layer(x, bloom(f / 2, .072, ICE), .002, 1.13)
                layer(x, droplets(.09, 1950, 8, "ice"), 0, .17)
                twinkle(x, .012, .061, .78, (f * 1.5, f * 2, f * 3), .049)
            else:
                layer(x, bloom(f, .038, (1, 2), -.56))
                layer(x, rush(.093, 470, 2000), 0, .45)
                layer(x, bloom(f * 1.5, .03, GLASS, -.15), .031, .42)
            yield f"RewardCollect{kind}{i}", x, .10, 1


def action():
    x = blank(.28)
    layer(x, tick(660), 0, .91)
    layer(x, drum(111, .04), .002, .72)
    layer(x, rush(.165, 4500, 260, .18), 0, 1.25)
    layer(x, rush(.165, 970, 3150, .7), .03, .41)
    layer(x, bloom(1090, .036, ICE, .83), .004, .29)
    yield "FlashVanish", x, .22, 2
    x = blank(.4)
    layer(x, rush(.17, 280, 2400, .18), 0, 1.07)
    layer(x, drum(97, .059), .005, .68)
    layer(x, tick(380), .002)
    layer(x, bloom(880, .06, ICE, -.17), .013, .52)
    layer(x, droplets(.19, 1650, 9, "ember"), .018, .24)
    yield "FlashArrival", x, .19, 2
    for i, f in enumerate((164, 187, 152, 198), 1):
        x = blank(.235)
        layer(x, drum(f, .033), 0, .82)
        layer(x, tick(f * 3))
        layer(x, rush(.082, 3050, 410), .002, .74)
        layer(x, bloom(f * 2, .029, HIDE, .25), .007, .57)
        yield f"DiceHit{i}", x, .05, 1
    x = blank(.68)
    for t, f in ((0, 330), (.122, 220)):
        layer(x, drum(f / 2, .066), t, .73)
        layer(x, bloom(f, .073, (1, 2, 2.99, 4), .13), t)
        layer(x, tick(f * 2), t, .45)
    layer(x, rush(.31, 1400, 210), .104, .63)
    yield "EnemyLeak", x, .27, 3


def weapons():
    for ice in (False, True):
        name = "Icicle" if ice else "WoodenBat"
        x = blank(.31 if ice else .44)
        layer(x, rush(.17 if ice else .32, 4600 if ice else 1840, 370 if ice else 157,
                      .33 if ice else .55), 0, 1.29)
        layer(x, rush(.19 if ice else .28, 1060, 180, .4), .024 if ice else .074, .82)
        if ice:
            layer(x, bloom(1350, .044, ICE, .23), .031, .25)
            layer(x, droplets(.145, 2840, 11, "ice"), .024, .073)
        else:
            layer(x, bloom(206, .043, WOOD, .44), .151, .3)
        yield name + "Swing", x, .23, 2
        x = blank(.63 if ice else .42)
        layer(x, drum(119 if ice else 96, .071), .002, 1.14)
        layer(x, tick(545 if ice else 389, .026), 0, 1.26)
        layer(x, rush(.095, 4800, 380, .07), 0, 1.31)
        if ice:
            layer(x, bloom(862, .093, ICE, .05), .008, .88)
            layer(x, droplets(.35, 1570, 24, "ice"), .023, .33)
        else:
            layer(x, bloom(315, .054, WOOD, .16), .002, 1.05)
            layer(x, droplets(.17, 688, 12, "ember"), .017, .31)
            layer(x, tick(489), .034, .65)
        yield name + "Hit", x, .27, 2


def trait():
    x = blank(.55)
    layer(x, drum(73, .108), 0, 1.1)
    layer(x, rush(.28, 2240, 136, .15), 0, 1.36)
    layer(x, bloom(220, .081, HIDE, .37), .008, .81)
    yield "TraitBlackout", x, .29, 3
    x = blank(.48)
    layer(x, rush(.415, 190, 2900, .91), 0, .95)
    layer(x, bloom(440, .115)[::-1][-len(x):], 0, .56)
    layer(x, bloom(660, .092)[::-1], 0, .38)
    yield "TraitRiser", x, .24, 2
    x = blank(.4)
    layer(x, tick(589), 0, 1.2)
    layer(x, drum(146, .057), .005)
    layer(x, bloom(440, .075, GLASS, -.48), .003, .82)
    yield "TraitPop", x, .22, 2
    x = blank(.96)
    layer(x, rush(.74, 480, 3900, .57), 0, .87)
    twinkle(x, .105, .53, .61, PIPS, .099)
    layer(x, rush(.41, 330, 1510, .92), .55, .82)
    yield "TraitSweep", x, .21, 2
    x = blank(1.24)
    layer(x, drum(73, .18), .003, 1.32)
    layer(x, rush(.44, 3600, 191, .055), 0, 1.03)
    for i, f in enumerate((293.66, 440, 587.33, 739.99, 1174.66)):
        layer(x, bloom(f, .22), i * .008, .89 - i * .086)
    yield "TraitReveal", x, .31, 3
    x = blank(1.11)
    layer(x, droplets(.73, 2130, 34, "ice"), .004, .28)
    twinkle(x, .012, .57, .82, PIPS, .1)
    yield "TraitScatter", x, .16, 2


def horns(f, duration):
    # Three performers. Valve onset bends into the note before vibrato builds.
    t = clock(duration)
    x = np.zeros_like(t)
    for cents in (-7, 0, 6):
        vibrato = .004 * np.sin(TAU * t * (5.2 + cents * .07)) * np.minimum(1, t * 3)
        p = phase(f * 2 ** (cents / 1200) * (1 - .047 * np.exp(-t / .017) + vibrato))
        for h in range(1, 13):
            x += np.sin(p * h) * min(1, 2.8 / h ** 1.54) * (.72 + .28 * np.exp(-t * h))
    env = .64 + .36 * np.exp(-t * 7)
    return taper(normalized(x) * env, .022, min(.18, duration * .34))


def results():
    # Stingers follow the title entrance. The decaying chord leaves space for tiles.
    for key, duration, melody, chords in (
        ("Victory", 3.28,
         [(0, 69, .19), (.214, 74, .117), (.357, 78, .117), (.50, 81, .42),
          (1, 78, .18), (1.22, 81, .16), (1.43, 86, .94)],
         [(0, 50, 4), (.50, 55, 4), (1, 57, 4), (1.43, 50, 4)]),
        ("Defeat", 2.95,
         [(0, 74, .42), (.46, 72, .23), (.73, 70, .29), (1.09, 69, .92)],
         [(0, 50, 3), (.73, 46, 4), (1.09, 38, 3)]),
        ("GameOver", 2.64,
         [(0, 62, .32), (.31, 69, .31), (.65, 76, .22), (.94, 74, .81)],
         [(0, 50, 2), (.65, 45, 5), (.94, 50, 2)]),
    ):
        x = blank(duration)
        win = key == "Victory"
        summary = key == "GameOver"
        for i, (at, note, third) in enumerate(chords):
            f = 440 * 2 ** ((note - 69) / 12)
            end = chords[i + 1][0] if i + 1 < len(chords) else duration - .67
            for n in (0, third, 7):
                layer(x, horns(f * 2 ** (n / 12), end - at + .08), at, .24 if summary else .48)
            layer(x, drum(max(64, f / 2), .17), at, .57 if summary else 1.13)
            layer(x, bloom(153, .11, HIDE, .42), at, .32 if summary else .66)
            layer(x, rush(.31, 3750, 405, .045), at, .28 if summary else .59)
        for at, note, hold in melody:
            f = 440 * 2 ** ((note - 69) / 12)
            if summary:
                layer(x, bloom(f / 2, .16, WOOD), at, .96)
                layer(x, bloom(f * 2, .09), at + .042, .41)
            else:
                layer(x, horns(f / 2, hold + .036), at, 1.03)
            layer(x, bloom(f, .126 if hold < .5 else .305), at, .91)
            layer(x, tick(f), at, .29)
        at = chords[-1][0]
        if win:
            layer(x, rush(.34, 450, 3600, .92), at - .34, .76)
            layer(x, rush(1.05, 6100, 1500, .02), at, .72)
        if win or summary:
            twinkle(x, at + .058, .66, .71, PIPS if win else (880, 659, 587), .136)
        else:
            layer(x, rush(1.38, 1450, 132, .21), at - .2, .89)
            layer(x, drum(64, .22), at + .34, 1.24)
            layer(x, bloom(118, .132, HIDE, .41), at + .34, .88)
            layer(x, bloom(146.83, .39, HIDE, .016), at, .81)
        yield key, x, .34, 3


def finish(x, name):
    long = len(x) > RATE
    x = band(x, 53, 10700)
    # Short routine cues stay dry. Longer flourishes carry a shared room tail.
    x = hall(x, 1.85 if long else .46, .36 if long else .12)
    x = taper(x, .00037, min(len(x) / RATE * .21, .24))
    win = round(.065 * RATE)
    level = max(rms(x[j:j + win]) for j in range(0, len(x) - win, win // 3))
    x = band(np.tanh(x * (.35 / level)), 43, 12500)
    x = taper(normalized(x), .0003, .009) * .76
    peak = abs(resample_poly(x, 4, 1)).max()
    assert peak < .96 and np.isfinite(x).all(), name
    return np.rint(32767 * x).astype(np.int16)


def audition(sounds):
    demo = blank(24)
    def add(name, at):
        sound, gain = sounds[name]
        layer(demo, sound.astype(float) / 32768, at, gain)
    for at, name in ((0, "UiClick"), (.24, "UiOpen"), (.82, "UiClose"),
                     (1.32, "RewardBurst"), (3.55, "RewardScatter"), (4.14, "RewardPlop"),
                     (4.8, "FlashVanish"), (4.98, "FlashArrival"),
                     (5.66, "WoodenBatSwing"), (5.96, "WoodenBatHit"),
                     (6.52, "IcicleSwing"), (6.65, "IcicleHit"), (7.46, "EnemyLeak"),
                     (9.45, "TraitBlackout"), (9.6, "TraitRiser"), (10, "TraitPop"),
                     (10.25, "TraitSweep"), (11.25, "TraitReveal"), (11.25, "TraitScatter"),
                     (12.8, "Victory"), (16.32, "Defeat"), (19.56, "GameOver")):
        add(name, at)
    for j, kind in enumerate(("Coin", "Gem", "Crystal", "Xp")):
        for i in range(3):
            add(f"RewardCollect{kind}{i+1}", 1.72 + j * .44 + i * .092)
    for i in range(8):
        add(f"TraitClick{i%3+1}", 8.38 + i * .1)
    for i in range(4):
        add(f"DiceHit{i+1}", 22.47 + i * .22)
    for i in range(3):
        add(f"UiPop{i+1}", 23.41 + i * .17)
    sf.write(OUT / "Audition.wav", normalized(demo) * .8, RATE)


def main():
    OUT.mkdir(exist_ok=True, parents=True)
    bank, standalone, sounds = {}, {}, {}
    gap = np.zeros(round(.22 * RATE), dtype=np.int16)
    chunks = [gap]
    cursor = len(gap)
    rows = []
    for group in (ui, rewards, action, trait, results, weapons):
        seed(group.__name__)
        for key, sample, gain, priority in group():
            assert key not in sounds
            data = finish(sample, key)
            sounds[key] = data, gain
            info = dict(gain=gain, priority=priority)
            if group is weapons:
                sf.write(OUT / (key + ".wav"), data, RATE)
                standalone[key] = dict(duration=round(len(data) / RATE, 4), **info)
            else:
                bank[key] = dict(bank="GameFeedback", start=round(cursor / RATE, 6),
                                 finish=round((cursor + len(data)) / RATE, 6), **info)
                chunks.extend((data, gap))
                cursor += len(data) + len(gap)
            x = data.astype(float) / 32768
            rows.append([key, round(len(data) / RATE, 4), round(20 * np.log10(rms(x)), 2),
                         round(20 * np.log10(abs(resample_poly(x, 4, 1)).max()), 2), gain, priority])
    sf.write(OUT / "GameFeedback.wav", np.concatenate(chunks), RATE)
    for filename, mapping in (("manifest.json", bank), ("weapons.json", standalone)):
        (OUT / filename).write_text(json.dumps(mapping, indent=2) + "\n", encoding="utf-8")
    with (OUT / "measurements.csv").open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow(["cue", "seconds", "rms_dbfs", "true_peak_dbtp_4x", "gain", "priority"])
        writer.writerows(rows)
    audition(sounds)
    print(f"{len(bank)} bank regions, {len(standalone)} positional sounds")


if __name__ == "__main__":
    main()
