"""Builds Assets/SFX/astra/ORDERS.csv: one row per sound Astra must make, with the exact order and where to wire it.

Orders live in Assets/SFX/astra/orders/*.txt (edit those). Picture times come from the cue sheets, lengths and gains
from the regions the game plays today. Stops when a move has no order or an order has no move.
"""
import csv, re
from pathlib import Path

ROOT = Path(__file__).parents[2]
A = ROOT / 'Assets/SFX/astra'
FX = ROOT / 'src/client/Controllers/Effects'
MODEL = dict(HiveSovereign='KingAnt', HexWarlord='MageOrc', CrescentReaper='CrescentLord', LotusOracle='MountainSerpent', MeridianFist='DrumbeatFiend')


def sheet(name):
    return list(csv.DictReader(open(A / name, encoding='utf-8-sig')))


def regions(name):
    out = {}
    for key, body in re.findall(r'\["([^"]+)"\] = \{([^}]*)\}', (FX / name).read_text(encoding='utf8')):
        num = {k: float(v) for k, v in re.findall(r'(start|finish|gain|takes) = ([\d.]+)', body)}
        out[key] = num
    return out


COMBAT, FEEDBACK = regions('AstraCombat.luau'), regions('AstraFeedback.luau')
rows, missing = [], []


def add(batch, key, table, order, clip='', at='', beats='', note='', new=None):
    """new = (length ms, takes, gain) of a sound that has no region yet: the row says so."""
    r = (COMBAT if table == 'AstraCombat.luau' else FEEDBACK).get(key)
    if r is None and new:
        r, note = dict(start=0, finish=new[0] / 1000, takes=new[1], gain=new[2]), f'{note} NEW KEY: adding the region is the whole wiring.'.strip()
    if r is None:
        missing.append(f'{key}: no region in {table}')
        r = {}
    # a looped file has no start and finish: the only one, ClashPulse, is exactly 2 s
    ms = round((r['finish'] - r['start']) * 1000) if 'finish' in r else 2000 if r else ''
    rows.append([batch, key, order, note, ms, int(r.get('takes', 1)), clip, at, beats, r.get('gain', ''), f'src/client/Controllers/Effects/{table}'])


def lines(name):
    return [l for l in (A / 'orders' / name).read_text(encoding='utf8').splitlines() if l.strip()]


# Dice
info, moves, small = {}, {}, {}
for r in sheet('cues_dice.csv'):
    if r['Move'] == 'basic attack':
        info[r['Die']] = r
    elif r['Move id'] and r['Move'] != 'bond':  # a bond has no sound of its own: BondLink plays
        moves.setdefault(r['Die'], {})[r['Move id']] = (r['Clip'], r['Starts at (s)'], r['Visual length and beats (ms)'])
for r in sheet('cues_extra.csv'):
    if r['Phase'] == 'ability':
        moves.setdefault(r['Die'], {}).setdefault(r['Move id'], (r['Clip of the die'], '', r['Visual beats']))
        small[f"{r['Die']}.{r['Move id']}"] = r['When it plays']
for line in lines('dice.txt'):
    die, *parts = line.split('|')
    orders = dict(p.split(': ', 1) for p in parts)
    d = info.pop(die)
    for key in ('fire', 'hit'):
        note = 'The shot. Heard hundreds of times: short, dry, never tiring.' if key == 'fire' else \
            'The popcorn pop (DiceHit1-4) plays together with it: only a light accent of the material, no big impact.'
        add('3 dice', f'{die}.{key}', 'AstraCombat.luau', orders.pop(key), d['Clip'], d['Starts at (s)'], '', f"{d['Name']}. {note}")
    for move, (clip, at, beats) in moves.pop(die, {}).items():
        if f'{die}.{move}' not in COMBAT and move not in orders:
            continue  # a passive without a sound of its own
        if move not in orders:
            missing.append(f'{die}.{move}: no order')
            continue
        fast = 'Also make @2 and @3: same layers, own shorter timing, normal pitch.' if f'{die}.{move}@2' in COMBAT else ''
        when = small.get(f'{die}.{move}')
        fast = f'Plays at {when}: very quiet and short.' if when else fast
        add('3 dice', f'{die}.{move}', 'AstraCombat.luau', orders.pop(move), clip, at, beats, f"{d['Name']}. {fast}".strip(), (180, 3, 0.03) if when else None)
    missing += [f'{die}.{m}: order without a move' for m in orders]
missing += [f'{d}: no orders' for d in info]

# Bosses
cues = {}
for r in sheet('cues_bosses.csv'):
    cues.setdefault(r['Boss'], {})[r['Cue']] = r
for line in lines('bosses.txt'):
    boss, *parts = line.split('|')
    own, model = cues.pop(boss), MODEL.get(boss, boss)
    for part in parts:
        name, order = part.split(': ', 1)
        low = {'spawn': ('BossSpawn', 'ENTRANCE'), 'death': ('BossDeath', 'DEATH'), 'phase2': ('BossPhase2', 'PHASES'),
               'phase3': ('BossPhase3', 'PHASES'), 'contact': ('BossContact', None)}.get(name)
        if low:
            r = own.pop(low[1], None) or own.get('x', {}) if low[1] != 'PHASES' else own.get('PHASES', {})
            add('4 bosses', low[0] + model, 'AstraCombat.luau', order, r.get('Clip', ''), r.get('Starts at (s)', ''), '',
                'His hit on a die.' if name == 'contact' else 'No spoken voice.')
            continue
        r = own.pop(name)
        warn, release = order.split('; ', 1)
        hit = r['Hit after the wind-up starts (s)']
        t = r['Starts at (s)']
        add('4 bosses', 'Warn' + name, 'AstraCombat.luau', warn, r['Clip'], t, '',
            f'Wind-up: grows for {hit} s and leads into the release. Also @2 and @3: own shorter timing, normal pitch.')
        add('4 bosses', 'Release' + name, 'AstraCombat.luau', release, r['Clip'], round(float(t) + float(hit), 2) if t else '', '',
            'The move lands. First hit in the first 20 ms.')
    own.pop('PHASES', None)
    missing += [f'{boss}.{c}: no order' for c in own]
missing += [f'{b}: no orders' for b in cues]

# Raids, scenes, ambience
other = {}
for r in sheet('cues_other.csv'):
    for name in re.split(r' \+ |, ', r['Name']):
        other[name.strip()] = r
for line in lines('other.txt'):
    key, order = line.split(': ', 1)
    r = other.get(key, {})
    if r.get('Group') == 'ambience':
        where = 'src/client/Controllers/UiSounds.luau: only this ID' if key == 'AfkChamber' else 'src/client/Controllers/Effects/SchoolAudio.luau: only this ID'
        rows.append(['7 ambience', key, order, 'Seamless loop, one bank file of its own. Quiet place, no melody, no drone from a synth.', 30000, 1, r.get('Clip', ''), r.get('Starts at (s)', ''), '', 'keep', where])
        continue
    table = 'AstraFeedback.luau' if key in FEEDBACK or key not in COMBAT else 'AstraCombat.luau'
    add({'raid': '5 raids', 'ambience': '7 ambience'}.get(r.get('Group'), '6 scenes'), key, table, order, r.get('Clip', ''), r.get('Starts at (s)', ''))

with open(A / 'ORDERS.csv', 'w', encoding='utf-8-sig', newline='') as f:
    w = csv.writer(f)
    w.writerow(['Batch', 'Key', 'Make exactly this', 'Rules for this sound', 'Length (ms)', 'Takes', 'Clip', 'Starts at (s)', 'Beats of the picture (ms)', 'Gain (keep)', 'Wire to'])
    w.writerows(rows)
print(len(rows), 'orders;', len(missing), 'open')
print('\n'.join(missing[:60]))
