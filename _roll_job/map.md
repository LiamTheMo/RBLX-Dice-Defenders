# Roll cutscene recon: code map (read-only, src as of 2026-11-30)

## 1. Client roll UI (src/client/Controllers/Roll/)
- Roll.luau (337 lines). Roll.new(parent, {hud, toast}) gives :Open :Close :Toggle :IsOpen :Destroy.
  - Owns a Bag/Shell (name "Roll", free=true, banner "ROLL", tabs STANDARD/EVENT) and a View in shell.Slots.Content.
  - Show: _open calls render(), shell:Open(), hud:SetBagMode(true, "Roll"), binds ButtonB (ContextActionService).
  - Hide: shell:OnClose unbinds, hud:SetBagMode(false), flow:Close(), cancels wake, view:SetRolling(nil), view:SetPop(false), result = nil.
  - Auto-close: NetClient.State phase not Lobby/Ended; GuiService.MenuOpened.
  - Press (view:OnRoll, L162-205): blocked checks, 0.5 s cooldown, flow:Press(os.clock(), reducedMotion), apply(a), then task.spawn of NetClient.Request("Roll", POOL, count) (starter: NetClient.Request("TutorialAction","Roll","")) and apply(flow:Reply(gen, ok, code, now)).
  - apply(a) (L131-161): "rolling" -> view:SetRolling({Count, Max, Still}); "reveal" -> toast, result = a.result, SetRolling(nil), SetPop(not reduced), render(); "idle" -> clear, render(); "late" -> toast, show if open and idle. Then schedule().
  - schedule() (L118-130): task.delay to flow:Next(), then apply(flow:Tick(os.clock())). The only timer.
  - RollResult listener (L249): accepts Pool Standard or Tutorial, then apply(flow:Result(r, now)).
  - Placeholder marker: Roll.luau L112 "shortcut: placeholder roll animation, replace with real VFX later"; same tag RollFlow.luau L1; View.luau L5 documents SetRolling as the placeholder.
- RollFlow.luau (153 lines). Pure state machine, no Roblox calls.
  - States: Idle -> Sending (Press) -> Rolling (Reply ok) -> Revealing (buffered result and now >= t0 + spin) -> Idle (now >= t1 + reveal).
  - Constants: MIN_SPIN 0.6, REVEAL 0.3, TIMEOUT 10, STALE 5. Reduced motion sets spin and reveal to 0.
  - Methods: new(), IsIdle(), Blocked(), Press(now, reduced?), Reply(gen, ok, code, now), Result(r, now), Tick(now), Next(), Close(now?).
  - Tick order: reveal branch first, then timeout (now >= t0 + TIMEOUT, toast "Connection problem", gen bumped), then Revealing -> Idle.
  - Stale: a result arriving after abandon is returned as {late = r}.
- View.luau (758 lines). 2D panel only, no world objects.
  - SetRolling(state) (L728): sets _rolling, rebuilds. While rolling, three NEUTRAL dice tumble with TweenService (L185-200); Still disables the spin tween. Heading shows "ROLLING..." (L163). Buttons grey (L421, L454).
  - SetPop(on) (L733): result tiles fade in on next build (L209-226).
  - _stopTweens (L720), Destroy (L745).
- RollLogic.luau (191 lines). Pure: pool, oddsRows, price, maxCount, canAfford, buttons, pityCount/Text/Fraction, featured, resultTiles(results) (L153), resultToast(results) (L177).
- RollSprites.luau (47 lines). Sprite ids; new art ids are blank until uploaded.

## 2. Server result shape
- src/server/Rules/Roll.luau: Price (L15), Shape (L32), drawOne(pity, pool, rng) (L38), Draw(pity, pool, count, rng) (L60), Buy(profile, poolId, count, allowed, rng, discount) (L72). Success returns true, nil, {Pool, Results = {{Id, Rarity, New}}, Pity} (L104).
- src/server/Services/MatchService.luau handleRoll (L821-836): Roll.Buy, ProfileService.MarkChanged, Net.Fire("RollResult", player, result).
- src/server/Services/TutorialService.luau L36 also fires RollResult (starter rolls).
- src/shared/Net/Remotes.luau L33: RollResult = "Event", server to client, that player only.
- Client: NetClient.luau L22 RollResult Signal; L128-129 forwards OnClientEvent.
- The reward is decided on the server before presentation. The client only buffers it.

## 3. Settings
- src/shared/SettingsDefs.luau L182-190: id "reducedMotion", tab MISC, kind toggle, default false, noEffectYet false. Read as SettingsLogic.get("reducedMotion") == true. Used in Roll.luau L146/152/194, Bag/Shell.luau L522, BoardView, Codes, DamageText, DiceWiring, Dice/Loop, EmitterLayers, FxCore.

## 4. Camera, admin, sound
- CameraController.luau (128 lines): board and run camera only (Layout.Camera, DEFAULT_FOV 70, setControls, setBody, apply, watch, onState, Start). No lobby or roll hooks. A roll push and blackout needs new code, and restore must happen under the blackout.
- AdminPanel.luau (398 lines): no roll references. Not relevant.
- UiSounds.luau (170 lines): track ids (open, close, click, stingers, leak); local createSound(name, id, output) L30; local play(sound, setting) L44 (masterVolume x setting / 10000); Start() L108. No roll cues yet.
- Assets/SFX/game/rolling anim/Roll_{Common,Rare,Epic,Legendary,Mythic,Secret}.ogg exist, made by tools/make_roll_whirr.py. Nothing in src or tests references them yet.

## 5. Effects library (src/client/Controllers/Effects/)
- FxLib.luau (576 lines). Pools: PART_POOL_MAX 32, TRAIL_POOL_MAX 30, BEAM_POOL_MAX 12, EMITTER_POOL_MAX (FxCore, 24). Functions: Tier(reducedMotion) L81, Limiter(maxShots) L99, Run(update(dt)->bool, onEnd?, limiter?) L106, Live, Clear, Warm(keys?), Part(meshKey, props?) L218, Release, Trail(part, props?) L320, Beam(a0Parent, a1Parent, props?) L351, Emitter(cf, props?) L515, SetEmitter, Emit(h, n), ReleaseEmitter, EmitterStats, FaceCamera(cf, roll?) L556.
- EmitterLayers.luau (361 lines). Play(layers, cf, reducedMotion, k?, anchor?) L234 returns a handle; Impact(spec, hit, reducedMotion, k?) L355; setHost(h) L177; Budget() L190; validateExtras(layer) L74. Layers are data, so tint and scale per rarity are data changes.
- FxCore.luau (reference): tier(reduced, isPhone) L309, flashOpacity L325, scaleCount(tier, reduced, layer, n) L405, flashTransparency L419.
- BossFx.luau (485 lines): local reduced() L72 reads the setting.
- BossFxData.luau (86 lines): pure and frozen. PortalScale(age, open), WindupSeconds(castAt, now), Count(full, low, reduced), Spiral(...), Ballistic(vx, vy, vz, t, g). Good model for pure timing helpers.
- Dice VFX: Effects/DiceWiring.luau and Effects/Dice/Loop.luau (Loop.run ctx {cf, dieSize, parent, reducedMotion, ageMs}).

## 6. Tests and how they run
- Runner tests/luau/run.py: globs tests/luau/*.spec.luau (sorted). Each spec is bundled with tests/luau/prelude.luau (datatype stubs, fake instance tree) and every module under src/shared, src/server, src/client as loader functions (only required modules run). Helpers: test(name, fn) prelude L202, expect(cond, msg) L159, expectEq L166, expectNear L173. Needs the luau CLI on PATH. Flags: -v (print passes), --bundle NAME (print one bundle for Studio).
- Roll specs (all pass in baseline.json):
  - roll_flow.spec.luau 15/15: press/reply, failure codes, timeouts, close mid-roll, stale results, reduced motion, no randomness.
  - roll.spec.luau 10/10: RollLogic display (odds, prices, pity, tiles, toasts).
  - roll_rules.spec.luau 12/12: Config/Roll and Rules/Roll (prices, seeded distribution, pity, Buy failure paths).
- Related: rewards, settings, settings_save, shop, shop_rules, bossfx, fxcore, emitterlayers, mythicsecretfx, rarefx, epicfx, legendaryfx, commonsfx, featured_vfx, fxprofiles.
- A new pure timing module (rarity to shot table, spin length) would follow this style: one spec, pure logic, no Instances.

## 7. Traps and reuse
- T1 (timeout vs long cutscene): Tick fires the timeout at t0 + 10. The reveal needs t0 + spin. If spin is raised to the Secret total (12 s) and TIMEOUT stays 10, Secret rolls time out at 10 s with "Connection problem" while the cutscene still plays. Reveal-before-timeout order only helps when spin <= TIMEOUT.
- T2 (result timing): the cutscene length and final colour depend on rarity, but the result can arrive after the spin starts (Sending or Rolling). RollFlow reveals at t0 + spin with no rarity dependence. The cutscene must wait for the buffered result or pick its length from it.
- T3 (reveal tail): REVEAL 0.3 is added after the spin. The storyboard totals already include the reward UI opening, so do not double-count.
- T4 (reduced motion): Press sets spin 0 when reduced. The storyboard asks for a reduced-motion version, so use a short version rather than zero length.
- T5 (camera): no src code drives a world camera during a roll. Shell and View are 2D. A new controller or a hook is needed; the player camera must be restored under the blackout.
- T6 (embedding): tools/studio_map_v3.py wraps effects sources in [==[ ... ]==]. A source containing ]==] breaks the chunk.
- Reuse: RollFlow (keep pure), RollLogic (tile order, toasts), View.SetRolling and SetPop (the placeholder API the cutscene replaces), FxLib Tier/Run/Part/Emitter, EmitterLayers.Play with reducedMotion, UiSounds createSound pattern, SettingsLogic.get("reducedMotion").
