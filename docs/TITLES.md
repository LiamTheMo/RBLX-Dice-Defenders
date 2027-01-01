# Player titles

A title is a short line shown above the level on the overhead name tag and under the name in the Profile menu. Titles are
**earned from stats**: the server re-derives the earned set from the profile each time. The one exception is BETA, which is granted on join while `TitleDefs.BETA_OPEN` is on.

## Flow

1. Profile menu -> TITLES button (top right of the header) opens the Titles window: a grid of title cards (locked ones dark with a
   padlock and a progress bar) and, on the right, the picked title as others see it over your head, how it is earned, your
   progress and an EQUIP / UNEQUIP / LOCKED button. Locked titles can be picked too, to see their effects.
2. EQUIP sends `EquipTitle(seq, titleId)` ("" takes it off). Server (`Rules/Titles.Equip`) refuses `UnknownTitle` and `Locked`,
   else saves `profile.Titles.Equipped` and pushes Meta (`Meta.Titles = { Equipped, Earned, Stats }`), which redraws the window and header.
3. `Services/PlayerLevelService` (2 s poll, like Level) copies the equipped id to the Player attribute `Title` (an id that is no
   longer earned reads as none). `Controllers/PlayerNameTags` draws it in a 14 px line above Level, in the title's rarity colour.

## Looks

Every title flows through its own colours with a soft shine; from Uncommon up most have small sprites round the text (leaves, bubbles,
stars, embers, confetti, slashes), and from Epic up a glow behind it. The looks are one table, `TitleFxLogic.Looks`; `TitleFx.apply(label, id)`
draws them on any TextLabel (name tag, Profile header, player card, Titles window). Reduce Motion leaves only still colours. A new
title needs a row in `TitleDefs.List` and one in `Looks` (the spec fails without it).

## Files

- `src/client/Controllers/TitleFxLogic.luau`, `TitleFx.luau`: the looks and motion (pure), and their drawing.
- `src/shared/TitleDefs.luau`: registry (id, text, colour, stat, goal, hint), `clean`, `Shape` (EquipTitle guard: "" or <= 8 bytes).
- `src/server/Rules/Titles.luau`: `Stats`, `Earned`, `Equipped`, `Equip`, `View` (pure).
- `src/server/Rules/ProfileSchema.luau`: `Titles = { Equipped = "" }`, cleaned on load (no version bump: a missing field defaults).
- `src/shared/Net/Remotes.luau`, `RemoteGuard`, `Config/Balance.Remotes.EquipTitle` (4/s, burst 6), `NetClient` (0.3 s interval).
- `src/shared/NameTagLogic.luau`, `src/client/Controllers/PlayerNameTags.luau`: the title line.
- `src/client/Controllers/Profile/Profile.luau`, `Profile/TitlesPopup.luau`: button, header line, popup.
- Specs: `tests/luau/titles.spec.luau`, `nametag.spec.luau`, `net_guard.spec.luau`, `profile_schema.spec.luau`.

## Titles

| Id | Title | Colour | Unlock |
|----|-------|--------|--------|
| OWNER | Owner | Crimson | Reserved for the owner. |
| DEVPICK | Dev's Pick | Lime | Only the developer gives this one (admin panel, GIVE, Titles). |
| VIP | VIP | Gold | Owns the VIP pass. |
| BETA | BETA | Teal | Joined during the beta. |
| T01 | Newcomer | Common | Level >= 1: Everyone starts here. |
| T02 | Apprentice | Uncommon | Level >= 5: Reach level 5. |
| T03 | Adept | Uncommon | Level >= 10: Reach level 10. |
| T04 | Veteran | Rare | Level >= 20: Reach level 20. |
| T05 | Master | Epic | Level >= 35: Reach level 35. |
| T06 | Grandmaster | Legendary | Level >= 50: Reach level 50. |
| T07 | Regular | Common | RunsPlayed >= 10: Play 10 runs. |
| T08 | Seasoned | Uncommon | RunsPlayed >= 50: Play 50 runs. |
| T09 | Relentless | Rare | RunsPlayed >= 200: Play 200 runs. |
| T10 | Marathoner | Epic | RunsPlayed >= 1000: Play 1,000 runs. |
| T11 | Wave Walker | Uncommon | BestWave >= 15: Reach wave 15. |
| T12 | Wave Breaker | Rare | BestWave >= 30: Reach wave 30. |
| T13 | Tide Turner | Epic | BestWave >= 47: Reach wave 47. |
| T14 | Unbroken | Legendary | BestWave >= 75: Reach wave 75. |
| T15 | Eternal | Mythic | BestWave >= 100: Reach wave 100. |
| T16 | Challenger | Common | DuelWins >= 1: Win a 1v1 duel. |
| T17 | Duelist | Rare | DuelWins >= 10: Win 10 duels. |
| T18 | Arena Champion | Legendary | DuelWins >= 50: Win 50 duels. |
| T19 | Slayer | Uncommon | Kills >= 1000: Defeat 1,000 enemies. |
| T20 | Horde Breaker | Epic | Kills >= 10000: Defeat 10,000 enemies. |
| T21 | Dedicated | Rare | PlaySeconds >= 36000: Play for 10 hours. |
| T22 | Collector | Rare | DiceOwned >= 20: Own 20 different dice. |
| T23 | Hoarder | Epic | DiceOwned >= 40: Own 40 different dice. |
| T24 | Lucky Hand | Uncommon | Rolls >= 100: Roll 100 times. |
| T25 | Verdant Victor | Rare | TrialCleared >= 1: Clear the Verdant Trial. |
| T26 | Graduate | Uncommon | GuideDone >= 1: Finish the Guidebook. |
| T27 | Gold Hand | Legendary | Legendary >= 1: Own a Legendary die. |
| T28 | Mythbound | Mythic | Mythic >= 1: Own a Mythic die. |
| T29 | Secret Keeper | Secret | Secret >= 1: Own a Secret die. |

Stats: Level = account level; RunsPlayed; BestWave (Dice Kingdom); DuelWins = ranked 1v1 wins; Kills = Stats.Kills;
PlaySeconds (36000 = 10 h); DiceOwned = different dice in the collection; Rolls = Stats.Rolls; TrialCleared = Verdant Trial.
Boss kills are not tracked in the profile, so no title uses them.

## Adding a title

Append a `def(...)` line to `TitleDefs.List` with a new id (never reuse or renumber). A new Stat also needs a line in
`Rules/Titles.Stats` (the registry spec fails otherwise).
