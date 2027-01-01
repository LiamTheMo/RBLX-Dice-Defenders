# World 3 boss sounds to make

For the Highway Hag, Crimson Acrobat and Void Seer. All three currently borrow sounds from older bosses.

43 sounds: 33 replace a borrowed sound under the same name (new asset id and times in `CombatAudioAssets.luau`, no other code), and 10 are new moments that need a small hook first (marked **new**).

## Format

- 44.1 kHz WAV, mono. Peak at or below -3 dBTP, like the other boss banks.
- The attack starts at 0 ms with no silence in front, so it lands on the picture. Leave 200 ms of silence between sounds when they share one file.
- The game plays a **warning** faster or slower so it fills the wait before the hit: keep it one steady rise that survives a pitch change, and end it at its peak. It stops at once when the ability is cancelled.
- The **cast** and the **hit** play together at the moment of impact. Keep the cast's body in the middle and highs and leave the low thump to the hit.
- No voices with words and no recognizable anime samples. Screams and laughs should sound like creatures or instruments.

## 1. Highway Hag

Road yokai on all fours: fire, dry hair, gold coins, an empty tunnel. Dry wood, crackling flame, temple bell, wind in a tunnel.

| # | Name | Length | When | Sound |
| --- | --- | ---: | --- | --- |
| 1 | BossSpawnHighwayHag | 2.36 | Entrance | Falls from above, heavy four-limbed landing at 0.30, coins rattle, rasping shriek from 1.20 to 1.65 |
| 2 | RiseHighwayHag | 1.40 | Warning of Dash, Snare and Toll | Flame catching and growing, nails scraping on asphalt |
| 3 | LongRiseHighwayHag | 3.50 | Warning of Tunnel Howl | Long breath drawn in through a tunnel, a coin spinning faster and faster |
| 4 | CastHighwayDash | 1.32 | Highway Dash | Two burning coin wheels tear up the road beside her: a burst like an engine backfiring, spokes whirring, skid from 0.35 |
| 5 | CastHairSnare | 1.32 | Hair Snare | Huge whip of hair, then three dry ropes pulled tight around the dice |
| 6 | CastEmberToll | 1.32 | Ember Toll | Her fist closes on a spinning coin, a cracked temple bell tolls once, embers hiss at the toll lantern |
| 7 | CastTunnelHowl | 1.32 | Tunnel Howl | The howl: three hollow rings rolling out with a tunnel echo |
| 8 | BossContactHighwayHag | 0.42 | Hit of every ability | Low thump with charred wood cracking |
| 9 | BossBlockHighwayHag | 0.38 | Player hits a knot, lantern or coin | Dull knock on tied hair and old metal |
| 10 | BossBreakHighwayHag | 0.84 | The object breaks | Rope snaps, lantern glass bursts, coins scatter |
| 11 | BossDeathHighwayHag | 1.83 | Death | Fading rasp, heavy fall at 1.10, the flames go out in one breath |
| 12 | HighwayHagPhase2 | 1.20 | Health drops to 66% (**new**) | Hand smacks the road at 0.50, flames flare up |
| 13 | HighwayHagPhase3 | 1.50 | Health drops to 33% (**new**) | Short breath in, then an angry shriek at 0.76 |
| 14 | HairKnotTighten | 0.60 | Hair knot left unbroken for 9 s (**new**) | Knot cinches and creaks, a soft downward chime for the lost pips |
| 15 | EmberTollCollect | 0.70 | Toll left unpaid for 7 s (**new**) | Two coins drop into a box, a brand sizzles |

## 2. Crimson Acrobat

Elegant circus ghost: silk ribbons, music box, velvet curtains. Playful first, then too much.

| # | Name | Length | When | Sound |
| --- | --- | ---: | --- | --- |
| 16 | BossSpawnCrimsonAcrobat | 2.36 | Entrance | Silk spinning down from above, light toe landing at 0.36, music box phrase under the curtsey at 1.20 |
| 17 | RiseCrimsonAcrobat | 1.40 | Warning of Pirouette, Vault and Hat Trick | Snare roll with ribbons swirling faster |
| 18 | LongRiseCrimsonAcrobat | 3.50 | Warning of Grand Finale | Music box waltz speeding up over a growing drum roll, spinning silk |
| 19 | CastCrimsonPirouette | 1.32 | Crimson Pirouette | A long ribbon slices down like a blade, silk flutter, two light taps for the swapped dice |
| 20 | CastTrapezeVault | 1.32 | Trapeze Vault | A trapeze bar swings and lets go, air rushing through three hoops, landing with a cymbal tap at 0.46 |
| 21 | CastHatTrick | 1.32 | Hat Trick | Spinning throw of a wide hat, then a stage magic poof as the dice vanish |
| 22 | CastGrandFinale | 1.32 | Grand Finale | A spotlight clunks on over a sweeping bow, crooked brass and glass chord, four ribbons pulled tight round the dice |
| 23 | BossContactCrimsonAcrobat | 0.42 | Hit of every ability | Tight stage drum with a snap of silk |
| 24 | BossBlockCrimsonAcrobat | 0.38 | Player hits the hat or brooch | Soft velvet thud with a small gold ting |
| 25 | BossBreakCrimsonAcrobat | 0.84 | The object breaks | Fabric tears, gem shatters, a glassy flourish |
| 26 | BossDeathCrimsonAcrobat | 1.83 | Death | The music box slows and goes out of tune, soft collapse into silk at 1.10, one last wrong note |
| 27 | CrimsonAcrobatPhase2 | 1.20 | Health drops to 66% (**new**) | Quick spin that stops on a sharp castanet pose at 0.50 |
| 28 | CrimsonAcrobatPhase3 | 1.50 | Health drops to 33% (**new**) | Crouch and hush, then a high violin-like scream at 0.76 |
| 29 | PhantomHatVanish | 0.70 | Hat left unbroken for 9 s (**new**) | Hat snaps shut with a short mocking chime, falling pitch for the lost pips |

## 3. Void Seer

Calm martial artist who bends space: deep sub notes, reversed air, glassy threads. Few sounds, very controlled.

| # | Name | Length | When | Sound |
| --- | --- | ---: | --- | --- |
| 30 | BossSpawnVoidSeer | 2.36 | Entrance | Space rips open, one firm step at 0.46, a deep pulse at 1.20 as he crosses his arms |
| 31 | RiseVoidSeer | 1.40 | Warning of Palm, Echo Step and Fate Spiral | Air pulled inward and played backwards, low hum tightening |
| 32 | LongRiseVoidSeer | 3.50 | Warning of Singularity | A black star growing: sinking sub drone, dust and glass drawn in, all sound thinning near the end |
| 33 | CastVoidPalm | 1.32 | Void Palm | One huge palm strike of compressed air, then a hollow row of silence closing behind it |
| 34 | CastEchoStep | 1.32 | Echo Step | He blinks away in a glassy zip with fading copies left along the road, stops at 0.35 |
| 35 | CastFateSpiral | 1.32 | Fate Spiral | Threads fly out and pluck like strings, an eye opens with a wet glass shimmer |
| 36 | CastSingularity | 1.32 | Singularity | Black hole collapse: a beat of nothing, deep implosion, then dice whirl past the ear |
| 37 | BossContactVoidSeer | 0.42 | Hit of every ability | Short sub punch with a tight electric edge |
| 38 | BossBlockVoidSeer | 0.38 | Player hits the eye or core | Muted hit on thick glass |
| 39 | BossBreakVoidSeer | 0.84 | The object breaks | Glass eye bursts, threads snap one after another, the pull lets go |
| 40 | BossDeathVoidSeer | 1.83 | Death | His hum breaks up, kneels at 0.70, falls at 1.10, the rift zips closed |
| 41 | VoidSeerPhase2 | 1.20 | Health drops to 66% (**new**) | Energy bursts from both fists at 0.50 |
| 42 | VoidSeerPhase3 | 1.50 | Health drops to 33% (**new**) | He lifts off the ground, a rising chord opens at 0.76 |
| 43 | FateStrike | 0.70 | Fate mark left unbroken for 6 s (**new**) | A thread snaps tight and a small dark bolt lands on each marked die |

## Order

If you make them in batches: the 12 casts first, since players hear them most, then the entrances and deaths, then the warnings, then the rest.

After a bank is uploaded, set the id and times for each name in [CombatAudioAssets](../src/client/Controllers/Effects/CombatAudioAssets.luau).
