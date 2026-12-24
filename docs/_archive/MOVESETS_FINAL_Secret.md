# Secret movesets: final per-die summary (S01, S02)

Data: `src/shared/Movesets/Secret.luau`; text is generated (PipText). Spec: `tests/luau/moveset_secret.spec.luau`. Nothing is verified in Studio. Markers are `Mv = "<Die>.<move>"` (framework section 12).

## S01 Dawn Form (the sunrise die; Wyrmfire core, pierce 5)

| Tier | Numbers | VFX beats (marker) |
|---|---|---|
| Base (pip 1-2) | pierce 5; Wyrmfire every 10 s, 2%/s of max hp for 5 s (bosses 1%) | gold beam; lane-wide burn wash |
| Pip 3 | `kindle`: every 4th hit chain 3 enemies at 120%, burn 50%/s for 4 s. `glow`: on kill +25% attack speed 4 s | `S01.kindle` sun sparks hop along `Ids`; `S01.glow` die flares |
| Pip 5 | `zeal` passive +20% damage, +10% attack speed. `sunbeam`: every 12 s a ground zone at the front enemy, 10 studs, 5 s, 80%/s, slow 20%. `glare`: boss spawn is sealed 3 s | `S01.sunbeam` beam from above, `Zn` zone with `zoneEnd`; `S01.glare` halo on the boss `Tg` |
| Pip 7 | capstone x1.5 damage / count, x1.25 duration. `sunrise` Tap (45 s, auto at 8 enemies or a boss): stun all non-bosses 2 s, every enemy loses 6% max hp (boss 0.6%) | `S01.sunrise` full-screen gold corona with rotating ring, every `Ids` enemy flashes |
| Evo 1 | Sunrise also restores 1 life (once per match) and gives the Co-op teammate +25% attack speed 8 s | `S01.sunrise` second ring toward the teammate board |
| Evo 2 | `dawn`: each wave start all your dice +20% damage 5 s | `S01.dawn` `Cl` cells glow gold |

## S02 Doom Crown (the army die; behaviour of the pilot kept)

| Tier | Numbers | VFX beats (marker) |
|---|---|---|
| Base (pip 1-2) | every 15 hits 10% current hp to every enemy (bosses 2.5%) | dark beam; corona pulse |
| Pip 3 | `doom`: a life is lost (30 s cd): every enemy loses 4% current hp (bosses 1%). `decree`: boss spawn takes +20% damage 8 s | `S02.doom` black-purple corona, pulse over `Ids`; `S02.decree` crown mark on the boss |
| Pip 5 | `raise`: every 5th kill raises a shadow (cap 3, 25% damage, till wave end). `throne`: wave clear makes the next summon free | `S02.raise` hand rises, shadow kneels (`Sh`); `S02.throne` crown glint |
| Pip 7 | capstone: pct and shadow share x1.5. `arise` Tap (45 s, auto): 9 s window. `army`: each kill in it, a shadow strikes the front for 5% (7.5% at pip 7) of the fallen's max hp | `S02.arise` crown flares for `Mt.arise`; `S02.army` shadow of `Tg` slashes `Ids`; `S02.shadowHit`, `S02.fade` |
| Evo 1 | shadows last 3 waves, cap 6; `legion` raises a shadow at every wave start | `S02.legion` shadow rises at wave start |
| Evo 2 | Duel: each kill during Arise sends 1 Grunt at 50% hp into their lane (budgeted) | `S02.army` with `Pr.Kind == "Grunts"` |

## Sim (tools/sim, frac 0.5, deck = die + C02-C05, 4 seeds)

| hpMul | starter deck (C01-C05) | S01 | S02 |
|---|---|---|---|
| 1.0 | waves 16, 13, 17, 13 | 27, 47, 76, 55 | 59, 51, 50, 47 |
| 0.1 | 35, 31, 37, 35 | 70, 55, 89, 96 | 67, 51, 77, 77 |

Every S01 row fired at hpMul 0.1 (seeds 3-4); S02 raise/throne/shadowHit fire, army/arise only when the bot taps (seed 3). Evo rows barely change waves in the sim.
