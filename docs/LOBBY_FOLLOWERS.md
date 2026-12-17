# Lobby follower dice

Lobby only: each player's first equipped dice (slot order) float small behind them, with the die's real model, its idle
effects, and its rarity icon above.

- Replication: `Services/LobbyDiceService` sets Player attribute `LobbyDice` ("C01,R02,E03") every 2 s from `profile.Deck`
  (Rules/Deck validates and ownership-checks on equip), re-filtered against `profile.Dice` and capped by
  `Config/LobbyFollowers.maxFollowerDice(player)`. No remote: clients cannot write attributes for others, so nobody can show dice
  they do not own. The client re-parses defensively (`LobbyFollowerLogic.parse`).
- Entitlement: 3 now. `Config/LobbyFollowers.GamepassId = nil` (no product exists); set it and owners get 5. Layout supports 1..5.
- Client: `Controllers/LobbyFollowers` (one Heartbeat). Pure layout, smoothing and LOD in `Shared/LobbyFollowerLogic`
  (spec `tests/luau/lobbyfollowers.spec.luau`). Models are built by `Dice/Visuals.Apply` (pip 1, 1 stud, so overhaul models,
  charm and DiceBodyAnim come along), icon from `Sprites.DieArt`/`Sprites.Dice`.
- LOD (every 0.25 s): local player always full (model + icon + idle effects); nearest 6 other players within 60 studs full;
  further in range lite (no effects); beyond 60 (+10 hysteresis) destroyed. Low quality (phone): effects for the local player only.
  Reduced Motion: no bob or spin (effects follow `Quality`). Idle effects ride the die through the new optional
  `ctx.anchor` of `Dice.Play`/`Loop.run` (emitters only; mesh and clip layers skip as they are placed once).
- Teardown: setting off, local `InMatch`, other player `InMatch`, death/respawn (HRP changes), leave, equip change.
- Setting toggle NOT added: the settings registry size (21) is pinned by settings.spec, settings_save.spec and net_guard.spec (SaveSettings patch shape); adding one is a coordinated change. The controller already honours `SettingsLogic.get("lobbyDice") ~= false`, so adding a `lobbyDice` def later switches it on/off.
- Not done: model pooling (dice are built only on change, never per frame); gamepass product; icon-only settings art.
