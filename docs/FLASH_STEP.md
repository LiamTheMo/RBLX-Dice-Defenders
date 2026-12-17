# Flash step

A short eased dash for the player avatar, in the lobby, world hubs and the in-match arena.

## Controls
- PC: Q. Gamepad: L1. Touch devices (touch, no keyboard) only: a round two-chevron button up and to the left of the jump button (`buildButton` in the controller sets the position). No button on desktop.
- Direction: the move input (camera-relative), or the way the avatar faces when idle.
- Ignored while typing in chat, while a lobby menu or the results screen is open, during the loading screen and drop cutscene, when dead, seated or ragdolled, and while a step is running. A step blocked by a wall right in front does nothing. No cooldown, but a new step is refused while one runs and until the body has fully reappeared (REAPPEAR seconds), so it cannot be spammed.

## Tunables (`src/client/Controllers/FlashStepLogic.luau`)
| Constant | Default | Meaning |
|---|---|---|
| DISTANCE | 12 | studs per step |
| DURATION | 0.18 | seconds of travel (ease-out cubic) |
| COOLDOWN | 0 | seconds (none) |
| VANISH / REAPPEAR | 0.06 / 0.22 | seconds to fade the body out / back in |
| FOV_DELTA / FOV_DELTA_REDUCED | 4 / 2 | degrees the view widens at the peak |
| LAG | 2 | studs the camera trails at the peak |
| SPRING | 14 | camera spring stiffness |
| MARGIN | 1.6 | studs kept clear of walls |

## How it works
- The avatar root is moved per frame (PreSimulation) along an ease-out curve, horizontal only, so gravity and jumping still apply. Before starting, three rays ahead (feet, middle, head) shorten the step at walls, and a floor probe every 4 studs stops it before a gap (skipped if the avatar starts airborne). The board's invisible wall (CameraController.clampBody) still applies.
- At the end horizontal velocity is zeroed and AutoRotate restored; death, respawn or a character change cancels cleanly.
- Camera: Roblox's own camera scripts keep following the avatar. A function bound at Camera priority + 1 shifts the camera back along the step direction by a critically damped spring (so it lags, then eases back with no snap), and widens FieldOfView with a quick-rise, slow-fall envelope back to the exact starting FOV. The offset is only applied while the camera is the default (Custom) one; on the fixed board camera only the FOV widen shows.
- Reduced motion (Effects quality Low): FOV +4 only, no camera lag, no trail, no dust. Screen shake setting is not used.
- Vanish: at the start every body part and face decal fades to invisible (0.06 s) under a black Highlight coat and a burst of blurred speed lines, a blurred black speed lines (soft beams along the dash, no smoke, no trail), then at the end the body fades back in (0.22 s) while the black coat clears and a second burst of speed lines plays. Part transparency is set on the owning client, so others see it too; the Highlight and trail are local. Death restores the body at once.
- Server: none. Movement is client-authoritative like walking, and the server has no speed or teleport check to trip.

## Not verified
- Not run in Studio at all (no Test Place tab was open): feel, camera lag, the vanish and reappear, and the black coat, trail and smoke looks are unseen.
- Q may clash with any other Q binding the game adds later.
- Feel.Punch was not used: it jumps to full FOV instantly, while the step needs a ramp.
