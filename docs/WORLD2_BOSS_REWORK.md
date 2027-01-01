# World 2 boss ability rework

The current World 2 boss models are placeholders. These kits are attached to
their World 2 slots and do not change the World 4 kits that share their legacy
variant IDs. Concepts illustrate the effects rather than a finished future boss
model.

| Slot and inspiration | Ability | Gameplay and counterplay | Concept |
| --- | --- | --- | --- |
| W2B1, sickle and poison | Twin Reap | Two sickle strikes silence the highest-pip dice briefly. | `Assets/Models/Enemies/_v2/W2B1_CrescentLord/vfx_concepts/TwinReap.png` |
| | Venom Bloom | Slows three dice; breaking the seed frees them and grants MP. | `Assets/Models/Enemies/_v2/W2B1_CrescentLord/vfx_concepts/VenomBloom.png` |
| | Reaping Guard | A breakable knot sustains the boss's ward and regeneration. | `Assets/Models/Enemies/_v2/W2B1_CrescentLord/vfx_concepts/ReapingGuard.png` |
| | Crimson Gyre | A breakable windup cancels a row strike and poison slow. | `Assets/Models/Enemies/_v2/W2B1_CrescentLord/vfx_concepts/CrimsonGyre.png` |
| W2B2, martial shockwaves | Meridian Compass | Slows three dice; breaking the compass seal frees them. | `Assets/Concepts/W2B2/MeridianCompass.png` |
| | Pulse Step | A breakable core cancels a rush that speeds nearby enemies. | `Assets/Concepts/W2B2/PulseStep.png` |
| | Sky Hammer | Pressure strikes briefly silence three highest-pip dice. | `Assets/Concepts/W2B2/SkyHammer.png` |
| | Faultline Kick | Sweeping pressure swaps two pairs of dice. | `Assets/Concepts/W2B2/FaultlineKick.png` |
| W2B3, ice and lotus | Frost Fans | Icy fan cuts silence a selected board column. | `docs/concepts/W2B3/FrostFans.png` |
| | Frozen Lotus | A breakable lotus sustains slows on three dice. | `docs/concepts/W2B3/FrozenLotus.png` |
| | Rime Needles | Marks two dice; breaking the core prevents delayed pip loss. | `docs/concepts/W2B3/RimeNeedles.png` |
| | Winter Mirror | A breakable mirror sustains a reflecting ward on the boss. | `docs/concepts/W2B3/WinterMirror.png` |
| | Pale Garden | A breakable windup cancels a five-die silence. | `docs/concepts/W2B3/PaleGarden.png` |

All 13 abilities have dedicated server definitions and client effect handlers.
Studio testing covered the individual operations, object breaks and expiry,
client effect playback and quality/cleanup checks. The current test profile has
not unlocked World 2, so a fully natural encounter remains to be played.
