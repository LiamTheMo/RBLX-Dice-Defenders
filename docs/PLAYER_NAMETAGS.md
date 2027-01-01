# Player name tags

Every player's character carries one overhead tag: a gold "Level N" line over the white display name.

## Parts

| Part | File | Job |
|---|---|---|
| Rules and style | `src/shared/NameTagLogic.luau` | level and name text, style values, distance and count cap (pure, spec `tests/luau/nametag.spec.luau`) |
| Level replication | `src/server/Services/PlayerLevelService.luau` | sets Player attribute `Level` from profile Xp (`Progression.Level`) every 2 s, only when it changed |
| Drawing | `src/client/Controllers/PlayerNameTags.luau` | one BillboardGui in each character's Head, for local and remote players, respawns and late joiners |
| Default tag off | `src/server/Services/PlayerSetup.luau` | `Humanoid.DisplayDistanceType = None` so there is no double tag |

## Why it was not on all players

The repo had no level tag at all. The only overhead text was the Humanoid default name tag (name only, no level, no style).
Levels were only sent to their owner (lobby snapshot), so other clients could not read them. The reference look is not in
the repo or the Test Place (no such BillboardGui exists there); it was reproduced from the owner's screenshot.

## Style (all players identical)

- Font FredokaOne; level line 15 px gold `Color3.fromRGB(249,199,53)`, name line 20 px white; both with a `UIStroke` of
  `(9,14,24)`, thickness 2, round joins (same stroke and gold as the Bag/menu text).
- Billboard 200 x 46 px (level row 18 px, name row 28 px), `StudsOffset (0,2.6,0)` on the Head, `AlwaysOnTop`,
  `LightInfluence 0`, `MaxDistance 200`.
- Drawn: nearest 24 tags within 200 studs; the rest are disabled (re-evaluated every 0.25 s).
- Name text is `DisplayName` (falls back to `Name`, cut at 20 characters).

## Lifecycle

The billboard lives in the Head, so respawn or leaving removes it; `PlayerRemoving` also destroys it. The attribute is
polled because Xp changes in many places (rewards, codes, admin).

## Not done

The small avatar/badge icon behind the level in the reference screenshot is not drawn (no asset known).
Studio visual check is still to be done by the owner; sizes are estimates from the screenshot.
