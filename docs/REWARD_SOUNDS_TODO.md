# Reward reveal sounds

The reward show in `RewardReveal.luau` plays after a claim, code, purchase or run. The approved bank `140331578259705` contains 20 regions. `GameFeedbackAudioAssets.luau` maps them and `UiSounds.Reveal` plays them through the player's master and sound effect settings. The quick scatter and collection effects have separate cues.

The card owns each of its sounds. A press during a charge lands the card immediately. Presses during the 90 ms drop wait for impact before another advance can be accepted. Advancing, skipping and leaving the show stop the card's remaining effects. Reduced motion shows the final value at once and plays just the impact layers. Potions in inventory use `PotionRoll` or `PotionShard`, shards use `Tablet*` and other materials carry the catalog's `Material` kind.

Run `python -B tools/audio/render_rewards.py` to rebuild the WAV and manifest in `Assets/SFX/rewards` from the three generated effects reels. The editor trims, filters, retimes and layers those recordings. It measures each region and 96 full-volume card combinations with 4× peak oversampling. The digest in `uploads.json` identifies the approved WAV. Use `python -B tests/luau/run.py reward_audio rewardreveal rewards show_audio` for the region, timing and routing tests.

## Format

- 44.1 kHz WAV, mono. Peak at or below -3 dBTP. Leave 200 ms of silence between sounds when they share one file.
- The attack starts at 0 ms with no silence in front, so it lands on the picture.
- Same family as the rest of the game: lacquered dice clicks, glass harmonics, D major pentatonic.
- A player can claim ten rewards in a row and hear these every day: punchy and short, no harsh highs, no long tails on the ordinary ones.
- No voices and no recognizable anime samples.

## What happens on screen

Seconds, counted from the impact.

| Time | Ordinary reward | Legendary, Mythic, Secret |
| ---: | --- | --- |
| before | Nothing, it drops straight away | Light streaks are sucked into a growing orb: 0.35 s Legendary, 0.45 s Mythic, 0.60 s Secret |
| -0.09 | Icon falls toward the screen | The same, from further out |
| **0.00** | **Impact:** squash, shake, one shockwave, streaks | **Impact:** bigger shake, two shockwaves, confetti |
| 0.00 to 0.32 | Number ticks up, about 5 ticks | The same (only for amounts of 10 or more) |
| 0.24 | | The rarity name stamps in with a second shake |
| 0.32 | Number punches to its final value | The same |
| 0.6 to 1.5 | Card is flung up and the next one falls | Stays 0.8 s longer |

## 1. Every reward

| # | Name | Length | When | Sound |
| --- | --- | ---: | --- | --- |
| 1 | RevealSlam (3 takes) | 0.30 | 0.00 | Heavy lacquered die smacked flat on a wooden table: hard click on top, short round thump underneath, dry. The three takes differ slightly |
| 2 | RevealWhoosh | 0.14 | -0.09 | Very short air rush going down in pitch, cut off dead by the slam |
| 3 | RevealTick | 0.04 | every 0.055 while counting | Tiny crisp ratchet click. The game raises its pitch with each tick |
| 4 | RevealTotal | 0.25 | 0.32 | Bright two-note ding, up a fifth, with a small snap in front: the number locks in |

## 2. What the reward is made of

Quiet layer on top of the slam, at 0.00, so each reward is recognizable with closed eyes.

| # | Name | Length | Sound |
| --- | --- | ---: | --- |
| 5 | RevealCoin | 0.45 | Fat handful of gold coins dropped at once, two or three bounce |
| 6 | RevealGem | 0.45 | Large cut gem hit with a glass mallet, clean high ring with a small sparkle |
| 7 | RevealCrystal | 0.50 | Trait Crystal: softer, magical chime with a short upward shimmer |
| 8 | RevealXp | 0.40 | Warm rising three-note blip, like a small level up |
| 9 | RevealItem | 0.45 | Shard or material: stone and crystal chunk landing, low crack with a glassy edge |
| 10 | RevealPotion | 0.45 | Thick glass bottle set down, cork squeak, one liquid glug |
| 11 | RevealDie | 0.50 | A die rattles twice and lands with a confident clack |

## 3. Legendary, Mythic and Secret

The charge ends exactly on the impact: one steady rise that is loudest at the end, then stops dead. If the player presses early, the slam lands early and covers it.

| # | Name | Length | When | Sound |
| --- | --- | ---: | --- | --- |
| 12 | RevealChargeLegendary | 0.44 | from the first light to the impact | Golden shimmer sucked inward, reversed cymbal, quick rise |
| 13 | RevealChargeMythic | 0.54 | the same | Reversed glass and choir-like air, faster pulses toward the end |
| 14 | RevealChargeSecret | 0.69 | the same | Everything is pulled into silence: low drone bending up, two heartbeats, a gasp of nothing for the last 0.05 s |
| 15 | RevealSlamLegendary | 1.20 | 0.00 | Deep drum hit with a bright brass and bell D major chord, coins of light scattering, tail gone by the end |
| 16 | RevealSlamMythic | 1.50 | 0.00 | Bigger: sub drop, glass exploding outward, wide shining chord with a falling sparkle tail |
| 17 | RevealSlamSecret | 1.80 | 0.00 | The biggest hit in any menu: taiko and sub boom, metal tearing, low brass, embers crackling out. Dark, not cheerful |
| 18 | RevealStamp | 0.35 | 0.24 | A heavy seal pressed into metal, one hard clank with a short ring. Must cut through the slam's tail |
