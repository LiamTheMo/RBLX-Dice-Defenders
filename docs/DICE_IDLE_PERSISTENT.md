# Persistent dice idle

Owner complaint: idle visuals kept respawning new effects (concentric ground rings in several sizes and phases) instead of one
effect that loops, is removed on any removal (merge, boss wipe, sell), and moves with the die (lobby followers).

## Root cause

1. Decal-type idle layers (ground ring, rune plate, seal, pool, halo, pip glow) were rate-based emitters: `rate 0.6-1.5`,
   `lifetime 2`, size / alpha curves that grow or pulse. Every emission is a new ring sprite, so 2-3 copies overlap, each at a different
   size and phase.
2. The idle was a 2 s beat re-run by a 30 s hold (`DiceWiring.holdStart` + `HOLD_REFRESH_S`, `Loop` safety stop 35 s,
   `LobbyFollowers.HOLD_S`): a periodic restart.
3. Emitters were world-space attachments under Terrain at the cell `cf`: a dragged / lifted die, or a lobby follower, left them behind.

## Design

* `Effects/Dice/IdleRegistry.luau` (pure, spec `tests/luau/idleregistry.spec.luau`): key -> handle. `Create(key, sig, start, token)` is
  idempotent; a changed `sig` (die id, quality tier, reduced motion) or `token` (the anchor part) builds the new idle first, then cancels
  the old one. `Remove(key, reason)`, `RemoveAll(reason)`, `Step(now)` (retries a refused start every 2 s), `Stats()` (live, created,
  removed, outstanding, leaks, per-reason counts).
* `Dice.Play(id, "idle", ctx)` sets `ctx.persist = true`: `Layers.holdSeconds` returns infinity (no 30 / 35 s stop), every rate
  emitter runs until cancelled.
* Decal-type layers (`IdleRegistry.isSteady`: role RING / GLOW / CORE, rate x lifetime <= 4, no drift speed, no accel) become ONE steady
  particle (`Layers.steadyOf`): burst 1, no rate, constant size (max of the authored curve), constant colour and opacity (mid of the
  authored curve), `rot_speed` spin in place, `Lifetime` 24 s with a 4 s fade in and out. `EmitterLayers` (`layer.steady`) re-emits the
  one particle every 20 s with the rotation phase it would have had, so the new copy fades in exactly under the old one fading out:
  identical image, no pop, never two visible. Stream layers (SPARKS, SMOKE, FLASH, TRAIL, anything drifting) stay rate based.
  A steady particle counts 1 in the idle budget (`DiceVfxLogic.estimate(beat, q, reduced, true)`).
  The Roblox `Lifetime` property accepts values up to at least 100000 (read back unchanged), so the 24 s cycle is conservative: it only
  exists in case the renderer caps long particles.
* Anchoring: emitters are parented to the die (`EmitterLayers.Play` `anchor` + new `anchorLocal`: the die frame expressed in the anchor
  frame, `LockedToPart = true`). `ctx.follow()` returns the die's current frame for mesh layers and clip layers (`Layers.buildMesh`,
  `Dice.playClip`).
  * Board dice: anchor = the die `Body` part (`world.dieAt`). Board dice only ever turn by the fixed arena yaw, so a ground ring stays
    flat and sits at the die base (`att_offset` -1.9 x k) when the die is dragged, lifted or merge-lowered.
  * Lobby followers: anchor = `fxBase`, a separate invisible part that copies the follower position every frame but NEVER rotates, so
    ground decals stay flat while the model spins.
  * If an anchor is destroyed before its emitters are released (arena rebuild), `FxLib.resetEmitter` rebuilds the pooled pair.

## Removal paths (every one calls the registry)

| Path | How |
| --- | --- |
| sell / merge (both consumed dice) / boss wipe / knockdown / evolution swap | board snapshot: the cell id changes or empties -> `DiceWiring.Board` -> `dropKey` -> `idle.Remove(k, "drop")`; empty cell -> `"empty"` |
| merged survivor | same id: the idle just stays (it does not depend on pips); a different id: dropKey + new idle |
| board resync (every snapshot) | `ensureIdle` is idempotent: no duplicates |
| quality / reduced motion change | `H().QualityKey()` is part of the sig: swap |
| arena rebuild (new seat / arena) | anchor part changes: swap |
| match end / projectile-effects off / `Wiring.Clear` | `Board(side, nil)` -> every cell empty; `Clear` -> `idle.RemoveAll("clear")` |
| die moved (drag) | nothing: it is anchored and moves |
| lobby: leave, character reset, equip change, match start, setting off, out of range, quality | `LobbyFollowers.destroyDice` / `stopFx` -> `idles.Remove` before the parts are destroyed |

Boss abilities that remove dice do it on the server; the client sees them only as board snapshot entries disappearing, so they all go
through the first row. There is no client-only "wipe" path.

## What is not pip dependent

The idle recipe does not depend on pips (`W1PipTier` scales attack beats only), so a merge that keeps the same die type does not rebuild
the survivor's idle. If a pip-dependent idle is added, put the tier in the `sig` passed to `Create`.

## Checks

* `tests/luau/idleregistry.spec.luau` (8 cases), `emitterlayers.spec.luau` (steady particle over 100 s, `Layers.expand`),
  `dicevfx_w1_loop_hold.spec.luau` (hold contract + O-031 caps with steady layers counted as 1), `vfx_router.spec.luau` (idle created
  once, removed on leave).
* Studio checklist (not run while the owner's playtest holds the place): place dice, count `ParticleEmitter` / emitted particles per die
  over 60 s (constant), merge / sell / wipe -> emitters gone, drag a die -> ring follows, lobby follower -> ring follows and stays flat.

## Flare and light pool (O-032)

Engine prerequisites of `docs/_archive/DICE_IDENTITY_VFX.md`. Specs: `idleflare.spec`, `rolecaps.spec`.

### Role caps per beat (`DiceVfxLogic.ROLE_CAPS`, `roleCap(id, ultimate)`, `roleCount(beat)`)

| Rarity | regular beat | ultimate (Tap / pip-7) beat |
| --- | --- | --- |
| Common / Rare / Epic | 3 | 3 |
| Legendary | 3 | 4 |
| Mythic | 4 | 5 |
| Secret | 5 | 6 |

Roles are distinct `role` values over all layer kinds. `validate` refuses any beat over the ultimate column (ceiling); the exact regular / ultimate split
is pinned by the ULTIMATE tables in the `dicevfx_w1_*` specs. Everything else is unchanged: 6 layers per beat, lifetime <= 2 s, rate <= 100,
burst <= 40, live caps, idle caps per die (`DiceVfxLogic.IDLE_LIVE_CAPS`: C 6, R 8, E 12, L 20, M 28, S 36; steady decal layers count 1 each via
`estimate(beat, q, reduced, true)`).

### Periodic flare (idle beat only)

```lua
idle = {
	dur_ms = 2000, loop = true, layers = { ... },
	flare = { every = 8, beat = "muster" },            -- a beat name: an ability name (beat.name) or "summon" / "merge" / "fire" / ...
	-- or inline:  flare = { every = 8, beat = { <layer>, <layer> } }   (ordinary schema layers; dur_ms derived from start_ms + dur_ms)
}
```

* Only Mythic (`maxLayers 1`, `<= 800 ms`, `every >= 8`) and Secret (`<= 3` layers, `<= 1500 ms`, `every >= 6`). Legendary and below: refused by
  `DiceVfxLogic.checkFlare` (called by `validate`). Live <= `FLARE_LIVE_CAP` (8) on Full and Low. Inline layer ids must be unique in the profile.
* Runner (`Effects/Dice/init.luau` `startFlares`, started by `playV2` for the idle phase, cancelled by the idle's cancel function, so every IdleRegistry removal
  also ends the schedule and any flare still playing): first flare after `1 + every * random` s (a board never flares together), then every `every` +-10%.
  Anchored exactly like the idle (same ctx). Same quality rules (`Quality.select`, Low drops `full` layers). No flare under Reduced Motion.
* Budget: counted in `idleLive` while it plays (skipped if it would pass `IDLE_CAP`), and at most `IdleRegistry.FLARE_MAX_ACTIVE` (2) alive across the whole
  scene (`IdleRegistry.newFlareGate`); a refused flare retries after 2 s. Pure helpers: `flareFirstDelay`, `flareNextDelay`, `newFlareGate`.

### Ground light pool (`pool = true`)

A steady emitter layer (idle beat, role RING / GLOW / CORE, Mythic or Secret only) marked `pool = true` is authored at its LOBBY size. `Layers.expand`
scales it by `IdleRegistry.poolScale` using `ctx.rarity` (set by `Dice.Play`) and `ctx.context` (`"lobby"` from `LobbyFollowers`; anything else, default
`"board"`, from `DiceWiring`). Size authored is in the usual 4-stud-die units (x `dieSize / 4`).

| Context | max pool diameter |
| --- | --- |
| lobby | Mythic 2.5 x die footprint, Secret 5 x (10 / 20 studs for the 4-stud die) |
| board | Mythic 2.5 x, Secret 3 x footprint (`BOARD_MULT`) and never over `CELL_STUDS * (1 + 2 * MARGIN_CELLS)` = 18 studs (one neighbouring cell of margin on each side) |

The result is still one steady particle (counts 1 live). It only shrinks, never enlarges. Pool layers on other rarities or on non-idle beats are refused by `validate`.


## Screen flashes (white blobs across the map)

Owner report: constant, vague white flashes spanning the map / screen. Root cause (static audit): 25 sprite keys in `FxTextures` had no uploaded id yet (`tex(nil, "glow")`: M01-M04, L05-L08, S01-S03 idle / ability art such as `FxTex_RayFan`, `HalfSun`, `UfoSaucer`, `ScanSweep`, `ShrineGate`, `CutLines`). Those resolve to the built-in `forcefield_glow` disc, so an idle RING / CORE layer authored at 9-18 studs became a permanent additive (LightEmission 1) white-ish disc of that size, per die, stacked over neighbours, while the per-beat ones (114 layers across all beats) flashed at that size. Guards:
- `FxCore.isPlaceholderTexture(key)`: `DiceVfxLogic.oldLayer` clamps such a layer to `PLACEHOLDER_MAX_STUDS` (3) and `PLACEHOLDER_OPACITY` (0.4) until the sprite is uploaded (remove nothing: the clamp lifts itself when the id lands).
- `Layers.steadyOf`: a non-pool steady decal is at most 2 die edges (GLOW, opacity <= 0.45) / 3 die edges (RING, CORE); per-die steady area budget per rarity in `tests/luau/idle_flash_guard.spec.luau`.
- `tools/scan_vfx_pngs.py`: every PNG under `Assets/UI/vfx` must not be a solid card (opaque > 60 % or > 50 % of the border opaque); sprites touching the frame only warn.
- Bisect in a live session (command bar, presentation only): `workspace:SetAttribute("FxNoIdle", true)` stops every idle effect, `workspace:SetAttribute("FxNoBeats", true)` stops fire / hit / ability / merge beats; set to `nil` to restore (idles come back within 2 s). If the flashes stop with `FxNoIdle`, they are idle layers; with `FxNoBeats`, they are hit / ability flashes.
