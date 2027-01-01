"""Builds Assets/SFX/astra/ORDERS_URUK.csv: one row per combat, raid, ambience and music sound of the Legends of Uruk event, for Astra.

The orders are Assets/SFX/astra/orders/uruk_*.txt (edit those). Lengths and beats of the dice come from the live profiles (uruk_beats.txt), those of the
bosses from Shared/BossAbilityLib. Stops when a move or an ability has no order, or an order has no move.
"""
import csv, re
from pathlib import Path

ROOT = Path(__file__).parents[2]
A = ROOT / 'Assets/SFX/astra'
COMBAT, FEEDBACK = 'src/client/Controllers/Effects/AstraCombat.luau', 'src/client/Controllers/Effects/AstraFeedback.luau'
MERGE = 'src/client/Controllers/Effects/GeneratedMerge.luau'
TELL = {'Merged': 'It answers a merge: a big moment.', 'Tap': 'His ultimate, the biggest sound of the die.', 'Ability': 'Comes by itself every few seconds: clear, not tiring.'}
RANK = {'C': 0, 'R': 1, 'E': 2, 'L': 3, 'M': 4, 'S': 5}
rows, bad = [], []


def lines(name):
    return [l for l in (A / 'orders' / name).read_text(encoding='utf8').splitlines() if l.strip()]


def add(batch, key, order, note, ms, takes, beats, gain, priority, where):
    rows.append([batch, key, order, note, ms, takes, beats, gain, priority, where])


# Dice: B|die|slot|move|picture ms|hit ms|props
beats = {}
for l in lines('uruk_beats.txt'):
    _, die, _, move, ms, hit, *props = l.split('\t')
    beats.setdefault(die, {})[move] = (int(ms), hit, props[0] if props else '')
display = (ROOT / 'src/shared/Display.luau').read_text(encoding='utf8')
sets = ''.join(p.read_text(encoding='utf8') for p in (ROOT / 'src/shared/Movesets').glob('*.luau'))
for l in lines('uruk_dice.txt'):
    die, *parts = l.split('|')
    orders = dict(p.split(': ', 1) for p in parts)
    name = re.search(die + r' = table\.freeze\(\{ Name = "([^"]+)"', display)[1]
    up = RANK[die[0]]
    add('1 dice', f'{die}.fire', orders.pop('fire'), f'{name}. The shot. Heard hundreds of times: short, dry, never tiring.', 154, 4, '', 0.1, 1, COMBAT)
    add('1 dice', f'{die}.hit', orders.pop('hit'), f'{name}. The popcorn pop plays with it: only a light accent of the material.', 103, 4, '', 0.075, 1, COMBAT)
    merge = orders.pop('merge')
    for step, extra in (('', 0), ('.mid', 64), ('.high', 128)):
        size = {'': 'pips 1 to 2, small and tight', '.mid': 'pips 3 to 4, heavier, one more layer', '.high': 'pips 5 to 7, the heaviest, a short proud ring'}[step]
        add('1 dice', f'{die}.merge{step}', merge, f'{name}. {size}. Two heavy dice lock together: people want to hear it again.',
            205 + 51 * up + extra, 3, '', round(0.13 + 0.014 * up + extra / 64 * 0.024, 3), 2, MERGE)
    kit = re.search(r'\n\t' + die + r' = \{.*?\n\t\},', sets, re.S)[0]
    for move, (ms, hit, props) in beats.pop(die).items():
        if move not in orders:
            bad.append(f'{die}.{move}: no order')
            continue
        kind = {'merge': 'Merged', 'ult': 'Tap'}.get((re.search(r'(\w+) = \{\s*id = "' + move + '"', kit) or 'xx')[1], 'Ability')
        long = 900 if ms > 3000 else ms + 60  # a loop on the picture is one sound
        gain, priority = {'Tap': (0.25, 4), 'Merged': (0.2, 3)}.get(kind, (0.17, 2))
        add('1 dice', f'{die}.{move}', orders.pop(move), f'{name}. {TELL[kind]} Also @2 (length x 0.55) and @3 (length x 0.4): same layers, own shorter timing, normal pitch.',
            long, 1, (f'main hit at {hit} ms; ' if hit not in ('nil', '0') else '') + f'picture {ms} ms; {props}', gain, priority, COMBAT)
    bad += [f'{die}.{m}: order without a move' for m in orders]
bad += [f'{d}: no orders' for d in beats]

# Bosses
lib = (ROOT / 'src/shared/BossAbilityLib.luau').read_text(encoding='utf8')
LOW = {'spawn': ('BossSpawn', 2550, 0.25), 'death': ('BossDeath', 1860, 0.25), 'phase2': ('BossPhase2', 830, 0.25), 'phase3': ('BossPhase3', 1140, 0.25), 'contact': ('BossContact', 245, 0.18)}
BIG = {'CityGate', 'SunkenGate', 'MorningStar', 'PaleStar', 'WakingMountain', 'WildHerd', 'GateLock', 'AshWings', 'CedarAxe', 'TarAxe', 'BlackWave', 'VeilDance', 'Undertow', 'Rampart', 'SunkenWall'}
for l in lines('uruk_bosses.txt'):
    boss, *parts = l.split('|')
    for part in parts:
        name, order = part.split(': ', 1)
        if name in LOW:
            prefix, ms, gain = LOW[name]
            add('2 bosses', prefix + boss, order, 'His hit on a die.' if name == 'contact' else 'No spoken voice.', ms, 1, '', gain, 4, COMBAT)
            continue
        cast = re.search('A\\("' + name + r'".*?CastAt = ([\d.]+)', lib, re.S)
        if not cast:
            bad.append(f'{boss}.{name}: no ability')
            continue
        at = float(cast[1])
        warn, release = order.split('; ', 1)
        add('2 bosses', 'Warn' + name, warn, f'Wind-up: grows for {at} s and leads into the release. Also @2 ({at / 2:.2f} s) and @3 ({at / 3:.2f} s): own shorter timing, normal pitch.',
            round(at * 1000), 1, '', 0.22, 4, COMBAT)
        add('2 bosses', 'Release' + name, release, 'The move lands. First hit in the first 20 ms.', 1500 if name in BIG else 880, 1, '', 0.25, 4, COMBAT)

for l in lines('uruk_other.txt'):
    key, ms, gain, order = l.split('|', 3)
    loop = 'loop' in ms
    add('3 raids', key, order, 'A file of its own, exactly this long, seamless: { id, gain, priority = 2, looped = true, generated = true }.' if loop else 'One take.',
        ms.split()[0], 1, '', gain, 2 if float(gain) < 0.25 else 3, FEEDBACK)
for l in lines('uruk_beds.txt'):
    key, ms, gain, where, order = l.split('|', 4)
    add('4 music and ambience', key, order, 'A file of its own, seamless loop.', ms, 1, '', gain, '', where)

with open(A / 'ORDERS_URUK.csv', 'w', encoding='utf-8-sig', newline='') as f:
    w = csv.writer(f)
    w.writerow(['Batch', 'Key', 'Make exactly this', 'Rules for this sound', 'Length (ms)', 'Takes', 'Beats of the picture', 'Gain', 'Priority', 'Wire to'])
    w.writerows(rows)
print(len(rows), 'orders;', len(bad), 'open')
print('\n'.join(bad[:60]))
raise SystemExit(1 if bad else 0)
