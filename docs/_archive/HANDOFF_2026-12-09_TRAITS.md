# Handoff: Trait Crystals + Trait Reroll NPC (paused 2026-12-09, nothing committed)

## Goal (owner's words)
New Trait Crystal currency (icon: `Assets/UI/new/icons/currency/Trait Crystal.png`) shown as a 3rd currency above the hotbar.
A temporary NPC rig with a custom proximity prompt style matching the UI; the prompt opens a new Trait Reroll menu where
players pick a die and spend crystals to reroll its trait (buffs/perks/stats on that die). References: two screenshots of
other games' "Trait Reroll" menus (crystal cell -> arrow -> unit cell, Reroll button, Filters/Index buttons).

## Done (all uncommitted, 96/96 specs passed before the client menu file was added)
- Icon uploaded to group 33284082: asset `100050969314234` (approved). Added as `Sprites.TraitCrystal` in `src/client/Controllers/Sprites.luau`.
- `src/shared/TraitDefs.luau`: Cost=1, 9 traits (Sturdy..Apex) with Dmg/Spd fractions, rarity weights, `Pick(a,b)`, `Describe`.
- `src/server/Rules/Traits.luau`: `Reroll(profile,id,rng)`, `Of(profile)`. Trait stored at `profile.Dice[id].Trait`.
- ProfileSchema: `TraitCrystals` field (Default + Migrate via `count`), `Trait` kept per die only if known. No version bump.
- `Rules/Rewards.luau`: `TraitCrystals` added to COUNTERS (so any bundle/cost can use it).
- `Rules/Match.luau`: seats carry `traits`; `Match.Trait`, `ClassMul` x(1+Dmg), attack speed adds Spd in the Period call. `Match.New` got two trailing params (traits, partnerTraits).
- `Services/MatchService.luau`: passes `Traits.Of`, meta has `TraitCrystals` and per-die `Trait`, `handleTraitReroll` + `Net.Handle("TraitReroll")`.
- Remote `TraitReroll` added in: shared/Net/Remotes.luau, RemoteGuard.Specs, Balance.Remotes, NetClient (interval + remote list). Specs updated: net_guard (matrix + valid), profile_schema (3 "covers" lists). New `tests/luau/traits.spec.luau`.
- HUD: `LobbyHud` 3rd counter (`CrystalLabel`, Scroller.Crystal, `SetTraitCrystals`); `Lobby.renderMeta` calls it.
- `src/client/Controllers/Trait/Trait.luau` WRITTEN but NOT yet wired, formatted, linted or tested.

## Remaining
1. Wire the menu in `src/client/Controllers/Lobby.luau`: require Trait, add `{ Name = "Trait", Key = "Trait" }` to MENUS, `ui.Trait = Trait.new(ui.Root, { hud = ui.LobbyHud, toast = toast })`, destroy in the teardown block (next to `ui.Codes`). Check `LobbyHud:SetBagMode(true, "Trait")` and `GetBagInsets` tolerate an unknown menu name.
2. NPC + prompt: build a temporary rig in the lobby (`workspace.Lobby_v3`, see StationService for streaming) with a `ProximityPrompt` (`Style = Custom`, `RequiresLineOfSight = false`); client script styles it with `ProximityPromptService.PromptShown` (UI-matching billboard, Fredoka text, Chrome look) and on `Triggered` calls `showPanel("Trait")`. Where the rig lives: create it from a server script (e.g. `StationService`-style module) or build once via Studio MCP in the Test Place tab (see memory `studio-use-test-place`). Pick a free spot near the PlayPortal / RollingStation.
3. Way to EARN crystals (owner did not say): at minimum an admin gift kind / code reward so it can be tested; ask the owner. Add `TraitCrystals` to `Rules/Gift`/`Admin` if wanted.
4. Run `"/c/Users/asus/.aftman/tool-storage/JohnnyMorganz/StyLua/2.6.0/StyLua.exe"` on all touched files, `selene src`, then `python tests/luau/run.py` (expect 96/96). Client modules cannot be required headless; only syntax-compiled.
5. Studio check (not done at all): HUD shows 3 currencies, menu layout at 844x390 / 1672 (memory `studio-phone-captures`), prompt styling, reroll round trip.
6. Optional polish the references show: Filters / Index buttons, pity bar, "Stored" slot. Not built.

## Notes
- Duels do not use dice levels/traits (Match.NewDuel passes none): intentional for now.
- Trait odds/numbers are first guesses in `TraitDefs` (tune with the owner).
- Other uncommitted work from this session (balance, UI, bots, 1v1 rewards, run-rewards drops, XP icon asset `76135727236433`, shop potion cell) is also unstaged; commit only my own paths (memory `shared-checkout-git-race`).
