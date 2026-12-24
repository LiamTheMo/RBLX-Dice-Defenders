# Dice ornaments (floating object + baked ornament data)

Code: `src/client/Controllers/Effects/Dice/OrnamentData.luau` (data + validator), `OrnamentPlayer.luau` (runtime), `src/server/Services/DiceModelService.luau` (`IsNeon`), spec `tests/luau/ornament.spec.luau`. Rulings: O-003, O-005 in `docs/_archive/DICE_OVERHAUL_STATE.md`.

## Registering a die
Add ONE entry to `DATA` in `OrnamentData.luau` (key = die id) once its `<Id>_orn` asset is uploaded and loaded into `DiceModels` (the integrator step of the plan):

```lua
C03 = {
  model = "C03_orn",                       -- "<Id>_orn", must match
  size = 1.1,                              -- longest side, studs (<= 1.2)
  tris = 280,                              -- <= 300
  offset = { x = 1.5, y = 4.2, z = 1.5 },  -- hover centre, studs from the die centre (4-stud die)
  tilt = { x = 0, y = 0, z = 25 },         -- degrees (optional)
  bob = { amp = 0.08, period = 3.2 },      -- required; amp <= 0.15
  spin = 30, sway = { deg = 6, period = 2 }, orbit = { radius = 0.2, period = 5 },  -- optional
  glow = { "Mauler_OrnGlow" },             -- part names that pulse; must end in OrnGlow
  baked = { main = "#C0D2E9", trim = "#455673", glow = "#FFFFFF" },  -- colour roles of <Name>_Orn / _OrnTrim / _OrnGlow
  kicks = { recoil = { lift = 0.15, pitch = 4, ms = 400 }, cast = { lift = 0.15, glow = 1, ms = 600 } },  -- optional
},
```

## Validator limits (`OrnamentData.validate(id, spec)` returns the list of problems)
- Placement: hover centre |x|,|z| <= 1.7; max(|x|,|z|) - orbit radius >= 1.3 (the central 2.6 x 2.6 top-face square stays clear); hover 0.8 .. 2.2 above the top face (y 2.8 .. 4.2); top of the object <= 5.0 above the die centre; overhang past a side face (reach + orbit + size/2 - 2) <= 0.9.
- Budget: size <= 1.2 and tris <= 300 for Common to Epic; Legendary, Mythic and Secret (`Rule.maxSize` / `Rule.maxTris`): size <= 1.8, tris <= 800 (the briefs' envelope and floating-object budget). At most 30 live ornaments (`MAX_LIVE`).
- Per rarity (first letter of the id): spin <= 30 / 60 / 120 / 150 / 180 / 180 deg/s (C/R/E/L/M/S), orbit radius <= 0 / 0.2 / 0.3 / 0.3 / 0.3 / 0.3.
- Required: model, size, offset, bob, glow, baked (hex `#RRGGBB`).

## OrnGlow rule (paint)
`DiceModelService.IsNeon(typeId, suffix)` (used by `paint`): `OrnGlow` joined `NEON_SUFFIX`, and the existing exclusion of Common/Rare stays, so OrnGlow parts are Neon on Epic and above and dull plastic on Common/Rare (their pips do not glow). `Orn` and `OrnTrim` are plain plastic. Colours come from `DiceAssets.Colors` by part-name suffix, which the generator already derives from the GLB materials (no table change needed). Note: `DICE_OVERHAUL_PLAN.md` row 44 says "Neon for every rarity"; the task rule (dull on C/R) is implemented.

## Runtime (`OrnamentPlayer`)
- `Attach(anchor, typeId)`: clones `DiceModels/<Id>_orn` (pooled, <= 3 spare per id), scales it to `size`, parents it under the die's anchor part, registers it. Returns false (harmless) when the die has no entry or the asset has not loaded. Call again on pip change / evolution (it replaces). `Detach(anchor)` on removal or merge; an anchor that is destroyed is reaped by the loop anyway. `Clear()` on round / place teardown (also frees the pool).
- Hooks for the attack / ability effects (no-ops without an ornament): `Recoil(anchor)`, `Cast(anchor, tier)` (lift + glow pulse, a little stronger per tier), `SetGlow(anchor, 0..1)` (manual level, e.g. held while an ability is active).
- `SetQuality(q, reducedMotion)` with the `Quality.of` result: Low (phone) halves bob and spin, drops orbit and sway, 20 updates/s instead of 60; Reduced / reduced motion freezes the idle and the kicks (glow pulse still works).
- One shared Heartbeat, connected only while an ornament is alive; per ornament it skips when behind the camera, updates at a third of the rate beyond 70 studs and freezes beyond 160 studs. No per-ornament connections.
- Pure, tested: `pose(spec, motion, t, phase)`, `recoilEnv`, `castEnv`, `interval`, `OrnamentData.motion`.

## Not done here
`Visuals.luau` does not call `Attach` yet and `DiceWiring` does not call `Recoil` / `Cast` (integrator, O-010); `DATA` is empty until the first `<Id>_orn` asset exists; no Studio check of the real attach / pooling path.
