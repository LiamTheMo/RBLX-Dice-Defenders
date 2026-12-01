# C4 edits (owner-modified files, minimal hunks on current content)
- Roll.luau (owner hunk: PRESS_COOLDOWN 0.1 kept): +3 requires (RollCutscene, RollCutsceneSounds, RollMusicDuck); endCut/startCut helpers; apply branches "playing", rolling+cut, reveal abort, idle (no settle); Press passes cut = Available(NetClient.Last.Phase); shell:OnClose calls endCut.
- RollFlow.luau (owner hunk: REPLIES text kept): WATCHDOG, Press cut arg, Tick Playing branches, Done, Deadline, Next Playing.
- tests/luau/roll_flow.spec.luau (clean): 4 tests appended.
- Not touched: RollLogic.luau (no change needed), Shell/LobbyHud (hideUi done inline in Roll via shell.Bag.Scaled + hud.Hud.Visible).

## Reveal popup (UI agent)
- Roll.luau: +require RollRevealView (L20); after `render()` in the show=="reveal" branch: RollRevealView.Show(shell.Bag, a.result.Results, {reduced}); shell:OnClose: RollRevealView.Close().
- New: Roll/RollRevealLogic.luau, Roll/RollRevealView.luau, tests/luau/rollreveal.spec.luau.

## Score tracks (Roll.luau hunks)
Roll.luau: +require RollCutsceneLogic; `endCut` and `onDone` call `RollCutsceneSounds.StopTrack(0.3)`; in the `show == "playing"` branch, on first Known, `PlayTrack(TopRarity, State().tau)`. New: Cutscene/RollTrackLogic.luau (pure), tools/upload_roll_tracks.py, spec in tests/luau/rolladmin.spec.luau. Skip fades at its black point (onDone, ~0.15 s after the press).

## Speed + score move (D_speed_sound)
Roll.luau: -require RollCutsceneLogic; removed the 3 StopTrack/PlayTrack hunks (endCut keeps Abort, onDone, "playing" branch now just `local rem = RollCutscene.Known(a.result)`). The director (RollCutscene Known/finish/Skip/SetTime/Pause/SetSpeed) now owns the score.
