# Flash bisect (white flashes across the map / screen)

Presentation-only switches, read from workspace attributes by the modules named below. Use them in a live Play session (Studio command bar, client side: Run the line while the CLIENT view is active, or use `Test > Current: Client`). Each switch is pcall-guarded and does nothing to gameplay.

Turn one on, look for the flash for ~60 s (idle flares fire every 6-14 s, re-emits every 20 s), turn it off, try the next:

```lua
workspace:SetAttribute("FxNoIdle", true)        -- every dice idle (board + lobby followers): Effects/Dice Play(idle)
workspace:SetAttribute("FxNoBeats", true)       -- every other dice beat: fire, hit, ability, merge, summon
workspace:SetAttribute("FxNoLobbyDice", true)   -- the lobby follower dice (LobbyFollowers): models, idle, icons
workspace:SetAttribute("FxNoBoss", true)        -- boss ability FX, boss objects (BossFx.Call, BossObjectFx.On, boss modules)
workspace:SetAttribute("FxNoFeel", true)        -- full-screen Feel flash / vignette and every Feel.Play preset
workspace:SetAttribute("FxNoLighting", true)    -- Bloom, SunRays, ColorCorrection, DepthOfField, Blur off, Atmosphere haze 0 (LightingSwitch)
```

Restore: `workspace:SetAttribute("FxNoBoss", nil)` (same for each). Idles come back within 2 s.

| Flash stops with | It is |
| --- | --- |
| FxNoIdle | an idle layer (steady decal, stream, or periodic flare) of a board die |
| FxNoBeats | a fire / hit / ability / merge beat |
| FxNoLobbyDice (and only in the lobby) | a lobby follower die or its idle |
| FxNoBoss | a boss ability, aura or breakable-object effect |
| FxNoFeel | a Feel full-screen flash or vignette (boss clip events: SlamHeavy, PhaseChange, ParryFreeze, MeteorImpact, BossDeath) |
| FxNoLighting | a post effect: Bloom blowing out additive particles, sun rays, a ColorCorrection pulse, Atmosphere haze |
| none of them | world geometry (Neon / lamp / portal / crystal part or a SurfaceGui / Beam in the place file), UI frame, or the camera: select the flashing object with the Studio Explorer while it flashes, or `FxNoLighting` + check `workspace.CurrentCamera` children |

Quick combined test: set all six at once; if the flash survives, it is not VFX or post-processing.
Narrowing a dice hit: `workspace:SetAttribute("FxNoIdle", true)` first (idle is the only always-on dice source), then the quality tier (Settings > Graphics Low) to see if it scales with particle count.
