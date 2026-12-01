# KNOWLEDGE_A1: roll cutscene camera + audio (written from memory, docs not re-fetched this pass)

## A. Camera
- Take over: `cam.CameraType = Enum.CameraType.Scriptable`, then set `cam.CFrame` and `cam.FieldOfView` every frame. [official]
- Drive it with `RunService:BindToRenderStep("RollCut", Enum.RenderPriority.Camera.Value + 1, fn)` (Camera = 200, so we run after the default camera and win). Unbind in one cleanup function. [official]
- Easing: compute alpha from a clock, then `TweenService:GetValue(alpha, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)`; `CFrame:Lerp` for position, scalar lerp for FOV. Prefer this to TweenService on the Camera because it can be sampled at any t, skipped, and unit-tested as pure timeline data (house style: BossFxData). [official/untested]
- Push into the die: tween distance and FOV together; keep FOV change <= ~15 deg and use the shot's own easing, no shake. [untested]
- Save before: CameraType, CameraSubject, CFrame, FieldOfView (project DEFAULT_FOV = 70). Restore UNDER the black: set CameraType = Custom, CameraSubject = humanoid, FieldOfView = saved, then fade up. If the project CameraController owns board/run cameras, restore through it (one owner), not by hand. [official/project]
- Controls: `require(player.PlayerScripts.PlayerModule):GetControls():Disable()` / `:Enable()`; keep a counter so overlapping or aborted runs never leave controls off. Also sink ButtonA/Space/click with `ContextActionService:BindActionAtPriority(name, fn, false, 3000, ...)` returning `Enum.ContextActionResult.Sink` (that sink is the skip input). [official/devforum]
- Hide UI: `StarterGui:SetCoreGuiEnabled`; read `GetCoreGuiEnabled` first and restore only what was on. Disable own HUD via a single `hud:SetCinematic(true)` flag, not per-gui loops. Roll.luau already calls `hud:SetBagMode`; add the cinematic flag next to it. [project]
- Black overlay: own ScreenGui, `IgnoreGuiInset = true` (covers the 58 px top bar area), `ResetOnSpawn = false`, `DisplayOrder` above every menu (e.g. 1000), full-size black Frame, `BackgroundTransparency` tweened. Create once, reuse. CoreGui topbar still draws over it, hence the SetCoreGuiEnabled step. [official]
- Interruptions (all must run the same `abort()` = restore camera, controls, GUI, overlay, stop sounds; snap, no fade needed):
  - `LocalPlayer.CharacterAdded` (respawn): abort. Default camera scripts re-subject the camera but may not undo Scriptable. [devforum/untested]
  - `GuiService.MenuOpened` (already closes Roll) and NetClient phase leaving Lobby: abort.
  - Leaving the game: the client dies, nothing to restore; the reward is already granted server-side, so no loss. [project]
  - Add a watchdog: if the cutscene is still running at `total + 2 s`, abort. Also restore on script destroy (`Destroying` / pcall around the render step).
- Skip: any click/tap/ButtonA after ~0.5 s (avoid an accidental skip from the Roll press itself): fade to black over 0.15 s, restore, show the reward. Same code path as the normal ending from "Return and reward". [untested]
- Comfort / reduced motion: when `SettingsLogic.get("reducedMotion")` is true use a SHORT version (about 1.0 to 1.5 s, T4 in map.md), no push and no FOV change, only a crossfade over a static medium view, no roll/spin camera, no pulses faster than 3 per second. No full-screen white flashes anywhere (use flashOpacity from FxCore). [project/official guidance on flashing]

## B. RollFlow TIMEOUT 10 vs Secret 12 s (map.md T1/T2)
Do not stretch RollFlow's spin to 12. Split two clocks:
1. Server wait: TIMEOUT 10 only applies while NO result is buffered (Sending/Rolling). It protects against a lost reply.
2. Presentation: once Reply ok and Result are buffered, the roll is committed; enter a new state "Playing" in which TIMEOUT is ignored and only the watchdog (cutscene total + 2 s, so 14 s for Secret) applies.
- Rarity is unknown until the result arrives, so play the shared shots (Roll begins, Shared spin) first and hold/loop the spin until the result exists, then branch into the rarity timeline. Results normally arrive within a few hundred ms, before the rarity-specific shots. If none arrives by t0 + 10 the existing TIMEOUT path (toast "Connection problem", restore) runs unchanged.
- Keep the timeline and per-rarity length in a pure module with one spec; RollFlow only gains "Playing" + `Done()` called by the cutscene. REVEAL 0.3 is already inside the storyboard totals, so set it to 0 when a cutscene ran. [project]
- Reduced motion: spin stays short, not 0, so the reveal still has a beat.

## C. Audio synthesis (Python, numpy + soundfile, house style)
- House style (make_ui_sounds.py / make_roll_whirr.py): SR 44100, `default_rng(7)`, mono float32, sine + one 2.76x inharmonic overtone for chimes, exp decay `exp(-t*k)`, 1 to 5 ms attack and ~10 to 20 ms release to avoid clicks, normalise to 0.55 (UI) to 0.85 (whirr) peak, write `format='OGG', subtype='VORBIS'`. [project]
- Whoosh: white noise through the state-variable bandpass already in make_roll_whirr.py, centre swept exponentially (e.g. 300 to 3000 Hz up for the push, down for the pass), bell envelope `sin(pi*t/d)**2`, add a quiet low sine for body. [project]
- Chime: 2 to 3 partials (f, 2.76f, 5.4f), plink decay 8 to 30, one per rarity at rising pitch (Common C6, Mythic with a fifth stacked). Accent / impact: sine with pitch dropping 120 to 40 Hz in 0.15 s + 20 ms filtered noise click, for the Secret cut. [untested]
- Cut sounds at the blackout with a 8 ms fade (Secret already does).
- Keep cue files separate from the Roll_*.ogg whirrs so the whirr can be ducked independently.

## D. Open Cloud upload and moderation
- Endpoint: `POST https://apis.roblox.com/assets/v1/assets`, multipart: `request` JSON `{"assetType":"Audio","displayName":...,"description":...,"creationContext":{"creator":{"groupId":"33284082"}}}` + `fileContent` (audio/ogg). Returns an operation; poll `GET /assets/v1/operations/{id}` until `done`, then read `response.assetId`. Needs an API key with asset read+write and the group as owner. Run it via Studio MCP `open_cloud_invoke` (memory: group uploads are pre-approved by the owner). [official]
- Moderation: audio is auto-reviewed; check `GET /assets/v1/assets/{id}?readMask=moderationResult` for Reviewing / Approved / Rejected. Short synthetic tones are usually approved in minutes, but a Rejected or still-Reviewing asset plays as silence/fails to load: never block the cutscene on it (PreloadAsync with a ~2 s timeout, then continue silent). [official/devforum]
- Permissions: group-owned audio is usable by group-owned experiences; if the place is user-owned, grant the experience access to the asset. Upload quotas are monthly and lower for non-ID-verified accounts, so batch the cues. [devforum, verify current numbers]
- Put the final ids in the same table style as UiSounds (id strings, one createSound path).

## E. Mixing and ducking
- Create `SoundGroup` "RollCut" under SoundService (Sound.SoundGroup = group) so one volume knob (times masterVolume x setting like UiSounds.play) controls all cutscene cues; sub-groups for Whirr / Cues optional. [official]
- Duck lobby music by tweening its SoundGroup.Volume to ~0.35 over 0.3 s at start and back over 0.5 s in `abort()`/end (always restored by the same cleanup). Sidechain `CompressorSoundEffect` exists but a plain tween is simpler and predictable. [official/untested]
- Sync: start the Roll_<rarity> whirr when the rarity is known, trimmed with `TimePosition` by the elapsed shared time so the ramp lines up with the storyboard (files are timed to spin + push, ending at the fade). [project]

## Not verified
Nothing here was run in Studio. Check on the Test Place: respawn mid-cutscene camera state, CoreGui restore, MenuOpened abort, and real moderation turnaround of the uploaded cues.
