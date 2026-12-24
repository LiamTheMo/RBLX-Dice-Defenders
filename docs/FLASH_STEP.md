# Flash step

A short eased dash for the player avatar, in the lobby, world hubs and the in-match arena.

## Controls
- PC: Q. Gamepad: L1. Touch devices (touch, no keyboard) only: Roblox's jump button art turned to point right, same size as the jump button, up and to the left of the jump button (`buildButton` in the controller sets the position). No button on desktop.
- Direction: the move input (camera-relative), or the way the avatar faces when idle.
- Ignored while typing in chat, while a lobby menu or the results screen is open, during the loading screen and drop cutscene, when dead, seated or ragdolled, and while a step is running. A step blocked by a wall right in front does nothing. No cooldown, but a new step is refused while one runs and until the body has fully reappeared (REAPPEAR seconds), so it cannot be spammed.

## Tunables (`src/client/Controllers/FlashStepLogic.luau`)
| Constant | Default | Meaning |
|---|---|---|
| DISTANCE | 23 | studs per step |
| DURATION | 0.18 | seconds of travel (ease-out cubic) |
| COOLDOWN | 0 | seconds (none) |
| VANISH / REAPPEAR | 0.06 / 0.22 | seconds to fade the body out / back in |
| FOV_DELTA / FOV_DELTA_REDUCED | 4 / 2 | degrees the view widens at the peak |
| LAG | 2 | studs the camera trails at the peak |
| SPRING | 14 | camera spring stiffness |
| MARGIN | 1.6 | studs kept clear of walls |

## How it works
- The avatar root is moved per frame (PreSimulation) along an ease-out curve, horizontal only and always measured from the start point, so gravity and jumping still apply and it never travels past the checked length. Before starting, three rays ahead (feet, middle, head) and a sweep of the whole body shorten the step at walls, corners and pillars, the landing spot must have room for the body (else the step gets shorter, or does not happen), and a floor probe every 4 studs stops it before a gap (skipped if the avatar starts airborne). The board's invisible wall (CameraController.clampBody) still applies.
- At the end horizontal velocity is zeroed and AutoRotate restored; death, respawn or a character change cancels cleanly.
- Camera: Roblox's own camera scripts keep following the avatar. A function bound at Camera priority + 1 shifts the camera back along the step direction by a critically damped spring (so it lags, then eases back with no snap), and widens FieldOfView with a quick-rise, slow-fall envelope back to the exact starting FOV. The offset is only applied while the camera is the default (Custom) one; on the fixed board camera only the FOV widen shows.
- Effects Quality Low widens the FOV by 2 degrees and skips camera lag and the trail. Medium and High widen it by 4 degrees. High adds extra streaks. Screen shake is independent.
- The body fades out under a black Highlight coat over 0.06 seconds and fades back in over 0.22 seconds. FlashVanish and FlashArrival play at the beginning and end of travel.
- The local trail in `Effects/FlashStepFx.luau` follows the root displacement. A broken ring marks departure, tapered beams trace travel, and a ground wake appears when the starting floor is within four studs. The ring and shards reuse the registered C11 DashRing and Chip textures.
- Steps of at least five studs leave a tilted, texture-free silhouette at 35% progress. Steps of at least nine studs add another at 68%. Held weapons are omitted. Cancellation destroys the trail immediately and Debris removes completed effects after 0.8 seconds.
- Each afterimage uses charcoal Neon geometry, charcoal mesh tinting and a matching Highlight fill. Its edge and fill fade with the silhouette.
- Movement remains client-authoritative like walking. Visual effects run on the owning client.

## Playtest checks
- Step with Q on clear ground. Inspect the trail from the side and verify body visibility and camera recovery. Repeat beside a wall, in midair and with Effects Quality Low.
- Check for leftover FlashStepTrail parts after one second and confirm repeated steps still trigger both audio cues.

**Completed / Passed.** The active Studio client's High quality Q step produced two afterimages, 24 tapered beams and three registered particle emitters. The recorded 49 frames included both Flash Step sound cues and cleanup, with zero client errors. Separate High and Medium probes verified dark, texture-free, noninteractive geometry and cleanup after 0.85 seconds. Six focused logic tests and source lint passed. The final charcoal-material revision was inspected in a temporary side-view rendering of the live effects module. The visible silhouettes, tapered speed lines, broken ring, ground wake and dark shards match the intended visual direction. All temporary geometry and camera overrides were removed.

**Requires Manual Validation.** Shortened steps, midair effects and lower-end device appearance can be checked on their respective layouts. Studio's native video recording reported NoDeviceSupport, so the visual review used still renders and actual Q-event sampling.
