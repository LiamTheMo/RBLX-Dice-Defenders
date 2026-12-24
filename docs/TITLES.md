# Player titles

A title is a short line shown above the level on the overhead name tag and under the name in the Profile menu. Titles are
**earned from stats**: the server re-derives the earned set from the profile each time. The one exception is BETA, which is granted on join while `TitleDefs.BETA_OPEN` is on.

## Flow

1. Profile menu -> TITLES button (top right of the header) opens the Titles popup: every title as a row with its unlock hint
   and an EQUIP / UNEQUIP / LOCKED button. The equipped title has a gold rim; a click outside or X closes the popup (it also
   closes when the Profile menu closes).
2. EQUIP sends `EquipTitle(seq, titleId)` ("" takes it off). Server (`Rules/Titles.Equip`) refuses `UnknownTitle` and `Locked`,
   else saves `profile.Titles.Equipped` and pushes Meta (`Meta.Titles = { Equipped, Earned }`), which redraws the popup and header.
3. `Services/PlayerLevelService` (2 s poll, like Level) copies the equipped id to the Player attribute `Title` (an id that is no
   longer earned reads as none). `Controllers/PlayerNameTags` draws it in a 14 px line above Level, in the title's rarity colour.

## Files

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

Stats: Level = account level; RunsPlayed; BestWave (Dice Kingdom); DuelWins = ranked 1v1 wins; Kills = Stats.Kills;
PlaySeconds (36000 = 10 h); DiceOwned = different dice in the collection; Rolls = Stats.Rolls; TrialCleared = Verdant Trial.
Boss kills are not tracked in the profile, so no title uses them.

## Adding a title

Append a `def(...)` line to `TitleDefs.List` with a new id (never reuse or renumber). A new Stat also needs a line in
`Rules/Titles.Stats` (the registry spec fails otherwise).
