# Icons to make (Settings and Quests menus)

Two pictures are missing; the menu shows a stand-in until they exist. To swap it, upload the PNG to the group (33284082; a user-owned image fails in game) and paste its id at the place named.

Format: square PNG, 512 x 512, transparent background, thick dark outline, glossy, one object filling about 85% of the canvas, no text, readable at 50 px.

| File | Where | Picture | Stand-in today |
|---|---|---|---|
| Settings_PerformanceMode.png | `performanceMode` in `src/client/Controllers/Settings/SettingsSprites.luau` | phone with a lightning bolt | the FPS monitor |
| Settings_AbilityTexts.png | `abilityTexts` in `src/client/Controllers/Settings/SettingsSprites.luau` | speech bubble with a lightning bolt | the Damage Numbers picture |

Done on 2026-12-23: 12 settings icons (`Assets/UI/icons/settings`), 12 quest icons (`Assets/UI/icons/quests`, ids in `Sprites.Quest`) and the 6 shards (`Assets/UI/icons/shards`, trimmed copies in `export`, ids in `BagSprites.MatTablet*`).
