# Common movesets, final (C01-C11)

Data: `src/shared/Movesets/Common.luau`. Pip text is generated from it (`Shared/PipText`). Spec: `tests/luau/moveset_common.spec.luau`. Nothing here is verified in Roblox Studio. All numbers are first guesses for the owner's balance pass. Every pip 3 / 5 / 7 row below is the real generated text.

Pilots C01-C05 keep their behaviour (tags became plain numbers with the same values, the pip 7 move moved into the `capstone` block with a scale, C04 gained a small pip 5 passive and a stronger orbit: 6 hits at 150% instead of 45%). C06-C11 are new.

## Per die

| Die | Pip 1-2 (Config/Dice) | Pip 3-4 (new ability) | Pip 5-6 (passive / second ability) | Pip 7 (capstone) |
|---|---|---|---|---|
| C01 Mana Shard | Hits Grunts 5% harder | Grunt kills: +1 mana (5 mana = a charged shot: blast 8 studs, 120%) | Brute / Boss kills: +3 mana | +50% damage, +25% radius. Tap (6s cd, auto at 8 enemies / a Boss / full mana): hit every enemy 45%, +20% per mana |
| C02 Rift Dagger | Fast stabs, bonus every 6th hit | On crit: repeat the hit 100% | On kill: +10% attack speed 1.5s, x3 stacks | +50% buffs, +50% duration. Every 10th attack: one random enemy per pip, 45% each |
| C03 Gate Maul | Slow heavy, +12% vs armored | Every 4th hit: blast 10 studs 45%, slow 25% 1.5s | Hitting Brutes / Bosses: they take +10% damage 4s | +50% damage, +25% radius. Tap (45s cd, auto): front enemy 1200%, stun 1.5s, Boss +25% damage taken 4s |
| C04 Twin Fang | Two shots, the 2nd at a random enemy | 2nd shot: bleed 45%/s 4s | On kill: other fang's next shot crits. Passive +12% damage | +50% damage, +25% duration. Every 10s: 6 weakest enemies, 150% each |
| C05 Hunter Bow | Aims at the toughest | First hit each wave: enemies take +10% damage 4s | At 75% of the lane (4s cd): crossing enemy takes 500% | +50% buffs, +50% damage. Every 3rd hit: pierce 3 enemies, 100% |
| C06 Tide Form | Hits slow 15% 1.5s | Every 4th hit: 3 enemies behind take 60%, slow 25% 2s. On kill: pull enemies 35% together (10 studs) | Passive: row +12% attack speed. On crit: freeze 1s (Bosses slowed 30%) | +100% targets, +50% damage. Every 10s: whirlpool 12 studs, 5s, 60%/s, slow 45%, pulls the lane in 50% |
| C07 Bolt Form | Every 4th attack chains 1 enemy for 60% | On kill: jump to a random enemy 80%. 3rd hit in a row on one enemy: stun 0.8s | Every 6th attack: 3 flash hits on the front, 50% each. Passive +10% attack speed | +100% targets, +50% damage. Brute / Boss spawns: hit it 600% and stun 1.5s. Every 12s: chain 5 enemies 100% |
| C08 Lucky Shoe | Slow, +60% vs Brutes / Bosses | Each summon (30%): refund 50% of its MP. Hitting Brutes / Bosses (25%): knock back 8% of the lane (Boss 4%) | Passive +10% damage, Power Ups 15% cheaper. Brute / Boss kills: +0.5 summon of MP | +50% buffs, +50% pull. Boss spawn: all dice +30% damage 15s and 2 free summons. Wave clear: next summon free |
| C09 Fate Charm | Every hit rolls 40-260% | Every hit (25%): roll again 100%. On kill (20%): this die +40% damage 4s | Passive +25% damage with 4 different dice. Teammate merges (50%): teammate dice +20% damage 5s | +50% damage, +25% duration. Every 7th hit: 7 rolls on the toughest enemy, 80% each |
| C10 Spirit Rope | 8% chance to root 1.5s (once per enemy) | Every 3rd hit: link 2 enemies, share 40% 4s. On crit: root 2s | Boss spawn: seal its abilities 4s. Passive +25% vs Bosses | +50% duration, +25% shared damage. Every 20s: root all 2.5s, slow 30% 4s; Duel: lock a die 2.5s |
| C11 Ember Burst | Splash 8 studs 50% | Every hit: burn 30%/s 3s. Every 4th hit: ground fire 6 studs, 4s, 35%/s | Every 5th hit: blast 16 studs 80%. Passive: adjacent dice +10% damage | +50% damage. At 60% of the lane (4s cd): fire wall 10 studs, 6s, 80%/s. Tap (40s cd, auto): burn every enemy 50%/s 6s |

Boss handling: root, link, freeze, stun and the C06 pull never work on Bosses (C06 freeze slows them 30%, C08 punt pulls them half as far, C10 seals them, C03 weakens them).
Co-op: C09 gift pays the teammate. Duel: C10 circle locks one die through the griefing budget. Solo: unchanged (Mate = your own board).

## Marker beats for the VFX agents (`Mv = "<Die>.<move>"`, contract in MOVESET_FRAMEWORK.md section 12)

| Marker | Beat |
|---|---|
| C01.fill / fillBig | mana wisp into the orb (bigger for fillBig); `Mt.mana` brightens it |
| C01.splash / overflow | ring burst on the target / ring pulse across the lane, every enemy flashes |
| C02.echo / rush / flurry | afterimage stab / speed streaks, stack pips / fan of blade flashes, one per pip |
| C03.quake / crack / slam | ground ring, frost tint on slowed / armour-crack mark / camera shake, floor crack, stun stars |
| C04.rend / pair / orbit | red drips / other fang glows / both fangs orbit then strike `Ids` in order |
| C05.mark / last / pierce | red marker over the target / glowing arrow at `Tg` / arrow through `Ids` |
| C06.ribbon | water ribbon through the target and `Ids`, blue slow tint |
| C06.undertow / squall | spiral pulling `Ids` toward the dead enemy (`Gt.At`) / ice-blue flash, freeze crystal |
| C06.whirlpool | spiral pool decal on `Zn` (`At`, `Radius`, `Until`), ends on `C06.zoneEnd`; lane pulled together (`Gt`) |
| C07.jump / static / flash | zigzag bolt to `Ids[1]` / crackle on the target / three white flash frames on the front enemy |
| C07.thunder / storm | thick bolt from above on the spawned Brute or Boss (`Tg`) / chain lightning across `Ids` |
| C08.lucky / punt / bounty | clover sparkle on the board and a coin refund / shoe kick, target knocked back / gold coins from the kill |
| C08.giant / jackpot | golden aura on every die (`Cl`) for 15s / free-summon glow on the summon button |
| C09.reroll / hot / sevens | dice shower, second damage number / die glows hot / seven jackpot numbers on `Ids` |
| C09.gift | sparkle on the teammate's board dice (`Cl`) when the teammate merges |
| C10.tether / knot / seal | red-white rope between the linked `Ids` / rope tightens, root tag / paper tag stamp on the Boss |
| C10.circle | rope circle sweeps the lane, tags on every `Ids`; in a Duel `Pr` lists the locked cell |
| C11.kindle / trail / bloom | flame-wheel on the target / ground fire decal on `Zn` (`C11.zoneEnd` ends it) / large fire ring |
| C11.wall / inferno | wall of flame on `Zn` at the crossing point / fire washes over every enemy, burn icon on `Ids` |

## Simulator

```python
import sys; sys.path.insert(0, "tools/sim")
import lib
starter = ["C01", "C02", "C03", "C04", "C05"]
deck = lambda x: starter if x == "base" else [x] + [d for d in starter if d != x][:4]   # the die plus four starter dice
jobs = [dict(id=f"{x}|{s}", frac=0.5, a=deck(x), seed=s, hpMul=0.1)
        for x in ["base"] + [f"C{n:02d}" for n in range(1, 12)] for s in range(1, 7)]
res = lib.run_jobs(jobs)   # res[id]["wave"], res[id]["moves"] = {"C06.ribbon": (times, damage)}
```

Waves reached (mean of 6 seeds, frac 0.5, deck = die + 4 starter dice; "base" = the starter deck):

| hpMul | base | C01 | C02 | C03 | C04 | C05 | C06 | C07 | C08 | C09 | C10 | C11 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1.0 | 14.8 | 14.8 | 14.7 | 14.7 | 14.8 | 14.8 | 15.0 | 14.8 | 16.2 | 15.0 | 14.8 | 17.8 |
| 0.1 | 34.0 | 34.0 | 36.0 | 34.0 | 34.0 | 35.2 | 34.0 | 32.8 | 34.2 | 35.2 | 34.3 | 34.5 |

At hpMul 0.03 and 0.01 (4 seeds) every die is within 54-59 / 41-43 waves of the base deck. The pip 3 and 5 rows of every die fire in the sim (counters above); pip 7 rows are almost never reached by the bot (it merges only on a full board), so they are covered only by the spec smoke run.
