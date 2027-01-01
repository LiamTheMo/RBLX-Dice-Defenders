# Dice visual rework progress

The roster contains 64 dice. Each rework needs to use its current model and moveset, follow the reference place's effect construction, and be checked at gameplay scale. A profile loading successfully does not establish visual parity.

| Die | Work in project | Verification still needed |
| --- | --- | --- |
| S04 Sanguine | Concept, revised ability layers and moving oath blades; actual server markers replayed, staged ultimate and throttled Evo 2 cue rendered | Full match, individual timing and mobile performance |
| C01 Manacite | Idle, projectile, impact and abilities revised; projectile starts at its crystal | Natural full-match verification of each beat |
| C02 Flurry | Model-based concept and revised profile; server markers and client effects checked | Higher-pip effects in a natural match |
| C03 Mauler | Concept, ridge-origin frost effects and move cues | Individual short-beat captures and natural-match verification |
| C04 Venomfang | Concept, fang-origin shots and victim beams | Individual short-beat captures and natural-match verification |
| C05 Deadeye | Concept, sight-origin shots, target mark and arrow cues | Individual short-beat captures and natural-match verification |
| C06 Ripple | Model-based concept, move routing, target-linked water ribbons and cleanup checked | Full match at each pip tier |
| C07 Voltnap | Model-specific concept, true projectile trail, gold idle arc and all five actual move markers replayed; gameplay-scale Full capture checked | Natural-match timing and individual short lightning peaks |
| C08 Feral | Model-specific concept, red and blue idle and flight trails, distinct claw hit and all four actual move markers replayed; gameplay-scale Full capture checked | Natural-match timing and individual short slash peaks |
| C09–C20 | Individual model-based concepts, restraint of idle auras, actual projectile trails and themed motifs. Every real server move marker replayed; grouped Full captures for all 12 and Low captures for C09–C12 | Individual short-hit timing, full-match pacing and exact concept silhouettes, particularly full Ribbonlash whip motion and Echo Fist punch body motion |
| R01 Verdict | Model-based concept and profile pass anchored to model chevrons; server markers and client effects checked | Individual short-lived beat captures and live match |
| R02 Bounty | Model-based concept, profile pass and boss bounty marker handling; server markers and client effects checked | Rendered effect in a live match |
| R03 Swarmer, R04 Gate Hound | Model-based concepts, revised profiles, victim-specific routes and staged gameplay-scale visuals checked | Brief attack transitions and full-match pacing |
| R05–R08 | Individual concepts, reworked profiles and routes; co-op zones, poison expiry and staged Full/Low cues checked | Brief attack transitions and full-match pacing |
| R09–R12 | Model-based concepts, profiles and move routes; actual server markers and staged Full/Low visuals checked | Brief attack transitions and full-match pacing |
| R13–R16 | Model-based concepts and profiles; actual server markers, beam origins, swapped cells and repeated strikes checked in Studio | Latest refinements render in preview; capture short peaks and compare mist and impact silhouettes against concepts, then check match pacing |
| E01 Umbra | Model-based concept, revised profile and actual die-model shadow doubles; marker and lifecycle checks in Studio | Short-lived beat captures and live match |
| E02, E03, L01, L02, M01 | Model-based profiles and individual concepts; all 31 server move records replayed to 48 client beats; tier checks in Studio | Full visual parity and natural-match timing |
| E04–E08 | Model-based concepts, profiles and move routes; server records and rendered ability cues checked in Studio | Natural-match timing, gameplay-scale visual comparison and performance |
| E09–E12, L03–L04 | Concepts and profiles authored and schema-validated; server markers replayed including Lunaris execute and E11 remold; staged gameplay-scale comparisons made | Individual short transition and natural-match timing checks |
| L05–L08 | Model-based concepts and profiles; corrected server markers replayed, identity textures and adjusted projectile trails rendered in Studio | Natural-match pacing and performance checks |
| M02–M04 | Model-based concepts and profiles; actual server moves replayed through client routes; identity textures and adjusted projectile trails rendered in Studio | Natural-match pacing and performance checks |
| S01–S03 | Model-based concepts and profiles; identity textures verified in actual emitters; server markers replayed and staged ultimates rendered | Projectile captures, natural-match pacing and performance checks |

The dice registry skips and reports an individual invalid profile so that one broken effect does not prevent all dice from loading. A fresh Studio match cleared stage 1 after the C03 profile validation issue was fixed. A later registry audit found all 64 profiles and valid routes for all 333 non-passive moves. Gameplay-scale staged comparisons have covered all dice, but short transitions and full natural-match timing have not all been individually verified; visual parity is not established by the structural checks.

All 20 Common dice were reviewed against individual concept sheets with their uploaded models at gameplay scale. Their actual server move records and all four basic visual phases replayed through the client. The Common particle budget audit checked 1,076 beat and tier combinations with maximum estimates of 30 Full and 9 Low. Full-quality grouped captures confirmed the major aura and colour cues. The very short attack and impact frames, complete ribbon motion, and stylized knuckle-punch animation still need individual natural-match captures. C10 and C16 have dedicated heart and knuckle textures uploaded under the game-owner group; both passed moderation and profile validation. Fresh Studio direct particle, Full and Low ability captures confirmed the pink heart and cream knuckle silhouettes, pips remained readable, and the fixture had zero enabled new-texture emitters after cleanup. Actual C10 Heartstring and C16 Echo / Afterglow server records replayed successfully through the new client profiles.

A Settings lookup error seen during preview was traced to a temporary detached diagnostic path (Client.Effects.Dice.Quality) and an AssistantCommand call. The normal Client.Controllers.Effects.Dice.Quality module resolved Client.Controllers.Settings.SettingsLogic successfully. No gameplay Settings regression was found.
