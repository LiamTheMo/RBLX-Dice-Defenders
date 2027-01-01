# Game feel playbook for boss abilities

Status 2026-12-16: research doc, no code changed. Goal: make every boss ability (King Ant, Mage Orc, Crimson Knight first) feel alive: readable before it lands, heavy when it lands, satisfying to survive. Numbers marked (src) come from a fetched source; (std) are common industry practice I could not tie to one page; (tune) are my starting values to be tuned in Studio on a phone-size viewport. Treat every number as a starting point, not a law.

## 0. What the game already has (plug-in points)

- `Effects/BossFx.luau`: hooks `Windup / Cast / Impact`, routed to `Effects/Boss/*Fx` by `BossFxRegistry`; `reduced()` reads `SettingsLogic.get("reducedMotion")`, `low()` uses `Fx.Tier`, `count(full)` halves particles on phones and zeroes them in reduced motion (`BossFxData.Count`). New abilities should add beats here, not new loops.
- `Effects/EmitterLayers.luau`: data-driven pooled ParticleEmitter layers (burst <= 40, rate <= 100, lifetime <= 2, `spark` dropped and `flash` softened under reduced motion). Use it for every burst below.
- `Effects/BossObjectFx.luau`: breakable object visuals; hang break beats on `info.Mk` keys (e.g. `B.FrostSeal.break`).
- `BossAbilityPlayer` + `BossAbilityData`: baked boss clips; `CastAt` / `ClipSeconds` per ability in `BossAbilityLib` define the telegraph and hold. The anatomy in section 2 maps onto these two numbers.
- **Implemented since (section 8): Effects/Feel.luau. Originally missing: there was no camera shake, hit stop, FOV punch, screen flash or world-debris module.** `SettingsDefs` has a `screenShake` toggle (default false, `noEffectYet = true`) and `reducedMotion`. Recommended new shared client module `Effects/Feel.luau` with: `Feel.Shake(trauma)`, `Feel.Punch(fov, secs)`, `Feel.Freeze(ms)`, `Feel.Flash(color, alpha, ms)`, `Feel.Dust/Debris` helpers. Everything routes through the two settings (section 5), so abilities never check settings themselves.
- Server stays authoritative; all of this is client-side and cosmetic, keyed off the existing ability beats.

## 1. The 12 core feel principles (with numbers)

1. **Anticipation sells the hit.** Disney's anticipation: the swing is preceded by a counter-move. Pull the boss back/down 150-400 ms (small attack) or 400-900 ms (heavy) before the strike, ease-out into the pose (Quad/Back Out), then snap forward in 60-120 ms. The strike must be much faster than the windup (ratio 4:1 to 8:1).
2. **Telegraph ladder (src: gamineai telegraph audit).** Windup by punishment: low 450-650 ms, medium 650-900 ms, high 900 ms+. Keep one primary shape per attack (line, cone, circle, point pulse, path), 3-5 shape families per fight, and keep colour meaning stable across phases (escalate with saturation/pulse rate, not hue). Never make a big-damage attack have a faster, fainter tell than a small one.
3. **Multi-channel tells.** Animation + sound + VFX + (UI) all announce the attack (src: gamedeveloper "enemy attacks and telegraphing"). Projectile tell = particles gather, sound builds, bright flash, then fire. In this game the ground marker is the primary tell (top-down camera, phone), the boss pose second, audio third.
4. **Squash and stretch / scale pop curve.** Impacts and spawns scale with an overshoot: 0.8 -> 1.25 -> 1.0 over 160-220 ms (Back Out, overshoot 1.7) (tune). Boss on landing: squash Y to 0.88 and X/Z to 1.08 for 80 ms, rebound to 1.04 Y for 100 ms, settle 120 ms. Shockwave rings scale 0 -> full in 250-400 ms with Quad Out while transparency 0.2 -> 1.
5. **Follow-through and overlap.** After the strike, the weapon/body part keeps moving 80-200 ms and settles with a small bounce; cape, wings, tail, props lag by 2-5 frames relative to the root. Never stop everything on the same frame.
6. **Arcs and easing.** Slashes and limb motion follow arcs, never straight lines. Standard easing: windup Quad/Cubic Out (slow settle), strike Linear/Quad In (accelerating, fast), recoil Back/Elastic Out, fades Quad In. In Roblox: `Enum.EasingStyle.Back` (overshoot), `Quart`/`Expo` for snaps, `Elastic` sparingly (cosmetic bounce, <= 300 ms).
7. **Hit stop (src: guide ranges 2-4 frames light, 5-8 medium, 8-12 heavy/parry, 12-20 boss slam/finisher; > 20 feels like a bug).** At 60 fps a frame is 16.7 ms. Starting values: boss heavy landing 80-120 ms (5-7 frames), parry/counter 100-160 ms, phase-transition stagger 200-300 ms, big meteor impact 60-100 ms. Freeze both sides (a freeze on only the victim reads as a hiccup, src). Cap any single freeze at 300 ms and never chain more than one per 400 ms. In Roblox this is a client-only freeze: pause the boss animation tracks (`AdjustSpeed(0)`), the VFX tweens and the particle `TimeScale`/emission for the duration, never the server sim or the HUD.
8. **Screen shake = trauma model (src: Eiserloh GDC 2016 "Juicing Your Cameras With Math", secondary sources).** Keep a `trauma` value 0-1; each event adds to it (clamped to 1); shake magnitude = `trauma^2` (or ^3 for a tighter feel) so small hits are barely felt and big ones explode; trauma decays linearly (about 0.5-1.5 per second; src example 0.5/s). Offset comes from smooth noise (`math.noise(seed, t * freq)`), not `math.random` each frame. Starting amplitudes at max trauma: 0.9 stud camera translation, 2.5 degrees roll, frequency 14-22 Hz for impacts, 6-10 Hz for rumbles (tune; top-down camera tolerates less roll than first person, prefer translation + tiny roll).
9. **Pre-impact calm, post-impact explosion (src: telegraph audit, "camera shake limited during pre-impact windows, increases after impact resolves").** No shake during telegraph except a low rumble <= trauma 0.15; the spike lands on the impact frame, not before. Silence/duck audio 60-120 ms before a huge hit, then hit.
10. **Layered impact.** One hit is 5+ simultaneous channels on the same frame: shake, hit stop, flash/vignette, particles (dust ring + sparks + debris), sound (3 layers, section 3), plus a world change (crack, pop-up blocks). Fewer than 3 channels reads weak; do not give small attacks the full stack or big ones lose meaning (hierarchy: small = 2 channels, medium = 4, heavy = 6, phase change = all).
11. **Exaggerate in time, not in clutter.** Burst early and heavy (peak in the first 100 ms), then taper: speed curve of debris = high initial speed + `Drag` 2-4 + gravity (`Acceleration` y -40 to -70) so chunks arc up and thud down. Aftermath (dust, embers, cracks) outlives the impact by 0.8-2 s and gives the player the "this really happened" read.
12. **Readability beats spectacle in a TD.** Player eyes are on the board/dice. Hostile zones must be visible at a glance on a phone: high contrast ring/fill, silhouette change, pulse that speeds up towards impact. Decorative VFX must never cover the telegraph, dice, or HUD, and stay under budget (section 5). If an effect fights the telegraph, cut the effect.

### Easing and timing cheat sheet

| Beat | Duration | Easing |
|---|---|---|
| Telegraph fill (ground marker 0 -> 100%) | the windup (0.6-1.6 s) | Linear (the fill is information, so no easing) |
| Anticipation pose | 150-900 ms | Quad/Cubic Out |
| Strike | 60-150 ms | Quad In / Expo Out |
| Impact flash | 60-120 ms | Quad Out fade |
| Shockwave ring | 250-450 ms | Quad Out / Expo Out |
| Squash/stretch recover | 200-350 ms | Back Out, Elastic Out |
| Dust/smoke life | 0.8-1.6 s | Drag 2-4, fade last 40% |
| Debris chunk | 0.5-1.0 s up+down | gravity, then 150 ms scale-to-0 |
| Crack decal | fade in 80 ms, hold, fade 1.2-3 s | Linear |

## 2. Ability anatomy: telegraph, windup, strike, impact, aftermath, recovery

Mapping to data: `CastAt` = end of windup (when the effect resolves), `ClipSeconds` = whole hold. Times are from cast start.

| Phase | Purpose | 1-2 s ability (light/medium, `ClipSeconds` ~1.8) | 3-4 s heavy (object / cancel abilities, `ClipSeconds` 3-4.8) |
|---|---|---|---|
| 1. Telegraph | Tell the player WHERE and WHEN; starts the instant the cast begins | 0 - 1.0 s: ground marker appears in 120 ms, fills linear to the strike; low sound cue at 0 | 0 - 2.4 s: marker + persistent ring, a "charge" loop that rises in pitch, UI hit counter on any cancel object |
| 2. Windup / anticipation | Boss pose telegraph, gather energy | 0.1 - 1.0 s: pull-back 350-600 ms, rim glow ramps, particles inhale (Acceleration towards boss), trauma <= 0.1 | 0.3 - 2.6 s: 2-stage (crouch 700 ms, rear/raise 900 ms), last 250 ms freeze-hold ("held breath") and audio dip |
| 3. Strike | The fast committed motion | 1.0 - 1.12 s (80-120 ms) | 2.6 - 2.75 s (100-150 ms) |
| 4. Impact | The single frame everything fires | 1.1 s: hit stop 60-100 ms, trauma +0.5-0.6, flash 80 ms, ring + debris + sound layers | 2.7 s: hit stop 100-140 ms, trauma +0.8-1.0, FOV punch 4-6 deg, vignette flash, ground change |
| 5. Aftermath | Make the consequence persist | 1.2 - 2.0 s: dust settling, ember/debris landing, crack decals, affected dice show their status (section 3 curse/silence) | 2.8 - 4.2 s: persistent zone/crater, smoke columns, residual light pulses, camera trauma decays |
| 6. Recovery | Boss vulnerable/readable, hands control back | last 0.3-0.5 s: boss eases to idle (Quad Out), walk resumes | last 0.6-1.0 s: visible exhale / stuck-in-ground pose, stagger shake; this is the "punish window" for object-break rewards |

Rules: every ability gets all six phases (even a trivial one gets a 0.4 s telegraph); the marker is anchored to the gameplay event (`CastAt`), not hand-timed; boss `Impact` hook fires exactly at `CastAt` so the visuals never land after the server effect. Anything that the player can cancel (breakable objects) must be visible through the whole telegraph and must not be hidden by effects.

## 3. Recipe cards (per ability type)

Each card: telegraph, shake (trauma add / duration), particles, world change, audio, camera, UI. Counts are for desktop; phone = half (`count()`), reduced motion = no spark/shake/debris, keep the marker and one soft flash.

### 3.1 Ground slam with rock/block pop-up ring
- **Telegraph:** filled circle decal under the target radius, outline brightens and thickens as it fills; 0.9-1.4 s. Boss rears up with raised arms.
- **Strike/impact:** boss drops (squash 0.88 Y, 80 ms); hit stop 90-120 ms.
- **Shake:** trauma +0.7 (max-trauma amplitude 0.9 stud, 18 Hz, decay 1.2/s), lasting ~0.7 s; plus a 150 ms FOV punch -3 deg (zoom in) then ease back with Back Out.
- **Particles:** dust ring burst (24 particles, `Speed 18-26`, `Drag 3`, flat `SpreadAngle 0,360` on a horizontal emission plane or `Shape Disc`), sparks 12 (`spark=true`), debris chips 14 (parts, below), lingering dust 0.8-1.2 s.
- **Physical world change:** 8-12 blocks/rock wedges arranged in 1-2 rings at radius 60% and 100% of the AoE; each pops out of the ground by tween (Position y -size to +size*0.5, 140-220 ms Back Out, ring delay 30-50 ms per index so it travels outward like a wave), rotates a random 8-20 degrees, holds 0.6-1.0 s, then sinks/fades over 300 ms. Crack decal (a few flat Parts with a crack texture or `Decal`) radiating from centre fades over 2-3 s. Optionally knock nearby real floor tiles 0.3 stud up and settle (tween only, no physics).
- **Audio:** 3 layers within 20 ms: sub-bass thump (60-80 Hz, 250 ms), mid crack/rock (200 ms), high debris/skitter tail (600 ms); 80 ms silence-dip before it for heavy slams; whoosh rising during the pull-back.
- **UI:** hit marker/flash on affected board cells (see 3.8), damage numbers staged 100 ms after impact, not on the freeze frame.

### 3.2 Sweeping blade arc
- **Telegraph:** cone/fan decal in the swing direction (0.5-0.9 s), edge-lit.
- **Windup:** blade pulled back along an arc 350-500 ms, trail starts thin.
- **Strike:** 80-120 ms; arc is a crescent mesh or a Trail (`Lifetime 0.18-0.25`, `LightEmission 1`, width 0.6 -> 0, `Transparency` 0.1 -> 1) plus 1-3 ParticleEmitter flipbook slashes (VelocityParallel, see VFX_LIBRARY_STUDY section 2.1).
- **Impact:** 3-6 spark burst at the contact point, thin shockwave line along the arc, hit stop 50-80 ms, trauma +0.35, directional kick (shake biased along the swing direction for the first 80 ms, then noise).
- **World:** scuff/slash decal scar on floor 1-2 s; light dust 6.
- **Audio:** whoosh with pitch rising during pull, sharp "shing" layer + low body hit.
- **Camera:** none beyond the kick; avoid FOV changes on fast repeating arcs.

### 3.3 Dash / rush with afterimages
- **Telegraph:** path lane decal (rectangle from boss to end point) with moving chevrons, 0.7-1.0 s; boss crouches and lowers weapon.
- **Strike:** dash in 180-300 ms with Expo Out, speed lines (stretched `VelocityParallel` particles 4-8 behind), 5-7 afterimages: clone/ghost the boss silhouette (a few neon low-transparency Parts or a Highlight) every 40-50 ms, each fading 0.25 s, tinted boss colour.
- **Dust trail:** continuous dust 40/s behind boss while dashing; footfall dust kick at start (burst 10).
- **Impact at the end:** brake slide (dust cone 14 forward), hit stop 70 ms on contact, trauma +0.5, slight camera push toward the boss (FOV -2 deg, 150 ms).
- **Audio:** rising whoosh, doppler-like pitch up (PitchShift 0.9 -> 1.2), impact thud.
- **Recovery:** boss slides 0.2 s and stands; vulnerable pose cue.

### 3.4 Projectile / meteor with ground marker
- **Telegraph:** ground marker (circle + inner point-pulse) placed at the impact point; marker fills over the fall time; shadow decal grows as the meteor approaches (scale 0.3 -> 1.0). Meteor trail visible high up (comet streak) so players see it coming; fall 0.8-1.4 s with Quad In (accelerating).
- **Windup (caster):** ring of runes, particles gather in the staff 400-700 ms, sound builds.
- **Impact:** flash (screen white overlay 0.35 alpha, 70 ms, then fade 200 ms; reduced-motion: 0.2 max), hit stop 60-100 ms, trauma +0.8, FOV punch 5 deg; fireball burst 30 particles, ring 0 -> R in 300 ms, 10-14 debris chunks thrown with gravity, crater decal (dark disc with glowing cracks) fading 2-3 s, embers rising 1.5 s.
- **Audio:** descending-then-rising whistle ending in 80 ms silence, then 3-layer boom with long low tail.
- **UI:** damage/effect on the affected cells immediately after the freeze frame.

### 3.5 Persistent area zone (fire, poison, gravity)
- **Telegraph:** outline appears 0.8 s before the fill; warning pulse 2 Hz speeding to 4 Hz.
- **Active:** low-density continuous emitters (fire licks `Rate 30-60`, embers 15, smoke 10), looping low-volume sound at the zone edge, warm `PointLight` (range 14, brightness 1.2-1.8) pulsing 0.6 Hz sinus +/- 15%. Edge ring brighter than interior so the footprint reads.
- **Aftermath:** zone shrinks/dims in the last 1.5 s (a countdown cue), scorch decal remains 3 s.
- **Shake:** none during the zone; initial ignite trauma +0.25 only.

### 3.6 Shield dome (boss or ally shield)
- **Cast:** dome mesh (Neon, `Transparency` 0.7, ForceField or fresnel-like texture) grows 0.2 -> 1.0 in 300 ms (Back Out), hex/triangle texture scrolling slowly (offset 0.2 stud/s), base ring on floor.
- **Hit feedback:** every damage tick ripples a bright spot (a brief `Transparency` 0.7 -> 0.35 -> 0.7 in 100 ms plus 4 spark burst at hit point); on break: dome shatters into 10-16 triangular shards flying out with gravity, glass-like sound, trauma +0.3, 80 ms hit stop.
- **Audio:** rising chime on cast, hum loop, crack/shatter layered on break.

### 3.7 Heal aura / buff
- **Cast:** ground ring in the buff colour expands 0 -> R in 400 ms; rising motes 20 with `Acceleration (0, 4, 0)`, soft green/gold light pulse (0.4 s), small scale pop on the healed unit (1.0 -> 1.12 -> 1.0 in 200 ms).
- **Feedback:** floating `+` text/number rising 1.5 studs fading 700 ms; no shake, no hit stop (heals must feel gentle and clearly different from damage).
- **Audio:** soft rising arpeggio 3 notes, pitch +2 semitones per stacking cast.

### 3.8 Summon: erupt from ground / egg hatch / portal
- **Erupt:** marker small circle 0.5-0.8 s; ground cracks (decal), then burst: dirt chunks 8-12 flying up, dust cone 20, unit tween rises from y -3 to 0 (Back Out, 250 ms) while squash/stretch 1.2 Y -> 1.0; trauma +0.3 per eruption (cap trauma 0.5 when multiple spawn in 0.5 s to avoid stacking).
- **Egg hatch:** egg wobbles (roll +/- 8 deg, 3-4 wobbles, speeding up over 0.8 s), shell cracks appear as decals/light leaks, hatch: shell shards 6-8 flying, goo/dust puff 12, creature scale pop 0.5 -> 1.15 -> 1.0 in 220 ms. Wobble speed IS the telegraph.
- **Portal:** swirling ring (existing `PortalFx`), pulls particles inward 400 ms, flash 60 ms, units emerge with scale pop; portal stays while breakable, with the "Hits n/m" counter.
- **Audio:** low rumble + crack for erupt; tapping then crunch for eggs; whoosh + chime for portals; each unit gets a tiny spawn blip.

### 3.9 Curse / silence on dice (UI-side feedback on a board cell)
Boss effects hit the board, so the feel lives on the cell/die, not the world.
- **Cast hit:** a dark/violet projectile or beam travels 250-350 ms from boss to the cell, lands with a 80 ms cell flash, a small shake of the die only (positional jitter +/- 0.08 stud at 30 Hz for 250 ms, not camera shake), desaturate the die (`SurfaceAppearance`/colour tween to 35% saturation over 200 ms).
- **Persistent:** a lock/chain/rune overlay pops in with scale pop (0 -> 1.15 -> 1.0, 180 ms), slow pulse 1 Hz, a visible countdown ring (fills down). Sound: muted "clunk" + low drone while silenced.
- **Release:** overlay shatters/dissolves up (6 shards), die re-saturates with a bright pop + small light pulse + rising chime; gives positive closure.
- **Phone:** overlay must be >= 40% of cell width and high contrast; no camera shake for this effect (it is the board, not the world).

### 3.10 Parry / counter flash
- **Parry stance (telegraph):** boss plants blade, blade glows, faint ring around boss, counter-ready hum.
- **Parry triggers:** hit stop 120-160 ms on the blocked attack, bright white-blue ring flash (radius 0 -> 5 studs in 120 ms), 8 sharp sparks, trauma +0.5, a "ting" metallic hit + glassy ring; the incoming attacker/projectile flashes white for 60 ms (outline flash/Highlight pulse).
- **Counter:** after the freeze, a fast riposte with a slash arc (card 3.2), screen-edge white vignette 100 ms.
- **UI:** a "PARRIED" tag popping with scale pop and fading in 600 ms so the player understands why damage did not land.

### 3.11 Phase transition (stagger, roar, slow-mo, arena change)
- **Beat order (about 2.5-3.5 s):** (1) boss takes the HP-threshold hit, freeze 200-300 ms, flash; (2) stagger: boss rears back, `Humanoid`-less pose with big squash/stretch, trauma 0.8 with a low rumble; (3) slow-mo 0.3x time scale for 400-600 ms (client-side presentation only, not server sim; slow animations/particles via speed multiplier) while the camera pushes in (FOV -6 deg over 500 ms Quad Out); (4) roar: radial shock ring from the boss out to the arena edge in 700 ms, dust sweeps, trauma 1.0 for 0.4 s, sustained lower rumble decaying over 1.5 s, audio: 100 ms silence then roar layered with low-frequency boom; (5) arena change: floor tint shifts to the phase colour over 800 ms (floor accent parts, a `ColorCorrection` tint +0.1 saturation/contrast, ambient light colour tween), new ambient particles start (embers, motes), boss aura/colour intensifies; (6) hand back control with a clear "phase 2" banner.
- Reduced motion: skip slow-mo and shake, keep the colour change and ring.

## 4. The three World 1 bosses: signature moments

### 4.1 King Ant (HiveSovereign): heavy insect, scale and weight
Identity: huge, armoured, wings, the hive. Make it feel enormous and skittery.
- **Landing slam (hover -> land):** wings beat up (wing flap particles: dust pushed outward ring while hovering 0.8 s, `Wind` lines `VelocityParallel`), then dives; on landing: ground slam card 3.1 with pop-up blocks in two rings, dust blown outward by wings (a second smaller dust ring 150 ms later, as if the wing downdraft), hit stop 100 ms, trauma +0.8. Wings fold in with overlap (lag 80 ms behind body). The existing "wing gusts" ability: telegraph as 3-4 expanding crescent wind arcs along the lane, leaves/dust swept, trauma +0.2 per gust with directional bias (not roll).
- **Regeneration cocoon:** silk threads spiral in over 0.8 s, cocoon scale pop on close (0 -> 1.1 -> 1.0), pulsing green-gold light at 1 Hz, tiny rhythmic shake of the cocoon (not the camera), every heal tick a small `+` mote burst; break = chitin shards + goo burst + hit stop 80 ms, cancel object visible throughout.
- **Egg sac hatch:** card 3.8, sacs wobble with accelerating wobble; hatch sprays membrane goo; spawned ants scale pop and skitter out 0.2 s apart (stagger, so the spawn reads as a stream).
- **Ant swarm erupting:** 6-10 small dirt mounds rise along the lane at 40 ms intervals (wave), cracks and dirt puffs, ants burst out with stretch; total trauma capped 0.5 despite many events. Mood: low insect chittering rising in volume with the number of ants.
- **Phase change:** King Ant rears and screeches, wings buzz fast (blur = stretched particles), the arena floor gets hive-coloured acidic tint; dust ring sweeps edge to edge.
- **Black wing bug note (art, not feel):** wings are fully black in game instead of translucent (owner report). Likely Transparency set on a MeshPart with no alpha-capable `TextureID`, or `Transparency` overridden to 0 by the tint/aura code; check `LocalTransparencyModifier`/material rather than the model. Not investigated here.

### 4.2 Mage Orc (HexWarlord): magic, gravity, fire, ritual
Identity: a heavy caster; effects should be dark violet and ember orange with strong lights.
- **Gravity rune:** floor sigil draws (stroke animation: sections fade in clockwise over the windup, 0.8-1.2 s), then pulls: debris (pebbles, ash, ember motes, loose floor flakes) accelerates inward (`Acceleration` towards centre is not directly possible per particle, so use a ring of emitters facing inward with `EmissionDirection` Back, `Drag` 0 and short life, or tween-only Parts drawn inward 400-600 ms Quad In), the camera FOV breathes -2 deg inward on pull, a low rising hum; release: outward shockwave (Expo Out ring 300 ms), debris thrown back out, trauma +0.5, hit stop 70 ms. Affected dice slide/jitter toward the rune centre cosmetically.
- **Fire zone:** card 3.5 with purple-orange flames, a warm pulsing light, ember updraft; circle outline thickens at edge so safe space is clear.
- **Meteor strike:** card 3.4: sky streak, a growing shadow, ground marker fills; impact flash and hit stop 80 ms, crater decal and rising embers; 2-3 meteors staggered 250 ms apart get trauma +0.5 each but camera shake clamped at 0.9 overall.
- **Ritual totem:** totem rises from the ground (erupt card 3.8, Back Out 300 ms) with rune lines lighting bottom to top over 500 ms; an energy tether beam (Beam) to the boss that pulses with each ritual tick; the totem is breakable, so give it a visible "Hits n/m" and a hurt flash (white 50 ms, shake of the object only) per hit; break: arc of violet sparks, shards, light flash, boss staggers 0.3 s (freeze 100 ms).
- **Phase change:** orc slams staff, runes across the arena floor flare (staggered 40 ms per rune), ambient violet tint, slow-mo 0.3 s.

### 4.3 Crimson Knight (blade arcs, dash, parry, vow seal): speed, precision, drama
Identity: fast, crisp, red/black; contrast quick moves with deliberate freeze frames.
- **Blade arcs:** card 3.2 with a double slash (X pattern), the second arc 120 ms after the first with a slight camera kick on each; crimson crescent trails persisting 200 ms, tiny blood-red petal/spark flecks.
- **Dash rush:** card 3.3 with 5-7 crimson afterimages, a red speed-line streak, brake slide with sparks off the blade dragged on the floor; contact: slash arc at the end plus flash.
- **Parry stance:** card 3.10: boss holds, hum rising; when the player's hit lands the parry: a hard freeze 140-160 ms, white ring, "ting", the player's projectile/hit marker flashes and is shown reflected; following riposte arc. This is the signature "game-feel" moment, so spend the extra budget here (the one place a screen-edge white vignette is allowed in this fight).
- **Vow seal:** a sigil stamps on the board cell/dice (card 3.9): the knight kneels, sword plants in the ground (small shock ring + trauma +0.3), threads of red light travel to chosen cells, seal stamps with a scale pop and a bell-like toll (one tonal low note, slowly decaying); breaking the seal object plays a glassy crack, red petals dissolve upward.
- **Phase change:** knight is staggered to one knee, a long hold (freeze 250 ms), then rises with a burst of red light, a single slow-motion slash that cuts the arena floor (a long crack decal across the board), and the ambience goes from cold to deep red.

## 5. Implementation notes for Roblox

### Camera shake
- Use one module, one `RenderStepped` (or `BindToRenderStep` at `Enum.RenderPriority.Camera.Value + 1`) after the game camera sets its CFrame; apply as `camera.CFrame = camera.CFrame * offset` each frame (src: DevForum threads; common bug: another script overwriting the CFrame the same frame, so bind after it, and never accumulate offsets frame to frame; compute offset from base each frame).
- Trauma model in Luau sketch (not committed code): `trauma = math.max(0, trauma - decay * dt)`; `s = trauma^2`; `offset = CFrame.new(noise(1,t*f), noise(2,t*f), 0) * amp * s * CFrame.Angles(0, 0, math.rad(roll * noise(3,t*f) * s))`; `math.noise(seed, t*f)` returns smooth values roughly -0.5..0.5, so scale by 2. Sleitnick's open-source `RbxCameraShaker` (port of Unity EZ Camera Shake) offers `Bump`, `Explosion`, `Earthquake`, `Vibration` presets with `ShakeOnce(magnitude, roughness, fadeIn, fadeOut, posInfluence, rotInfluence)`; useful as a reference or drop-in if a dependency is acceptable (numeric presets not verified, read its source).
- Top-down camera: use mostly translation (0.2-0.9 stud) and a small roll (0-2.5 deg); FOV punch via a camera `FieldOfView` tween (additive on top of the base, restored with Back Out).
- Keep a per-frame cap: total trauma clamp 1.0, at most 1 new impulse per 60 ms from the same source.

### TweenService and timing
- Use `TweenService` with `Back Out` for pops/rebounds, `Quad`/`Cubic` Out for settles, `Expo`/`Quart` Out for ring expansion. For per-frame effects use a shared Heartbeat driver that already exists (`Fx` loop in `EmitterLayers`), rather than a loop per effect.
- Hit stop: client-only; pause by setting animation track speed 0 and recording the freeze end time; resume tracks and shift pending tweens/emission timers by the pause length (tweens cannot be paused individually in a tidy way: either run effects off a shared "effect clock" that you can freeze, or cancel and recreate). Prefer the shared effect clock approach (`FxCore`) so freezing one variable pauses all VFX.

### Particles and VFX
- `ParticleEmitter:Emit(n)` for bursts with `Rate = 0`. Docs (src): one emitter up to 400/s desktop, 100/s mobile; large particles cost GPU fill rate; Drag = seconds to lose half speed via exponential decay; Acceleration studs/s^2 world axes; SpreadAngle varies around `EmissionDirection`; changing `Speed` does not alter already-emitted particles but `Drag`, `Acceleration` and `VelocityInheritance` do.
- Dust ring: `Shape Disc`/horizontal `Orientation` flat (or a Part-based ring), 20-30 particles, `Speed 15-25`, `Drag 3`, `Size` 1 -> 3, `Transparency` 0.4 -> 1, 0.8-1.4 s life, `LightEmission 0` (non-additive, darker than the floor).
- Debris chunks: Parts (WedgeParts/blocks, 0.4-1.2 stud, floor colour), tween-only (position arc computed by `p0 + v*t + 0.5*g*t^2`, rotation spin) unless physics is needed; `Anchored = true`, `CanCollide = false`, `CanQuery = false`, `CanTouch = false`, `CastShadow = false`. 8-16 per impact on desktop, 5-8 on phones, zero in reduced motion.
- Pop-up blocks: reuse a small pool (24-32 Parts) of the arena floor material; tween Position (Back Out) and `Transparency`/`Size` to 0; put them in a `workspace` effects folder parented under `BossFx`'s `root()` for cleanup.
- Cracks/scars: a flat `Part` with a `Decal` or `SurfaceGui` image (0.05 stud above the floor, `CastShadow false`) fading via `Transparency`/`ImageTransparency`; or `Beam`/flat mesh cracks. `Decal`s on thin parts avoid z-fighting if you lift them 0.03-0.08 stud.
- Beams for tethers/trails: `Beam` (`Segments 10`, `FaceCamera true` on top-down), `Trail` with `Lifetime 0.18-0.3` for blades; trails need two Attachments on the moving part.
- Light pulses: `PointLight`/`SpotLight` tweened `Brightness` 0 -> 2 -> 0 in 120-250 ms, `Range` 12-20; use sparingly (dynamic lights cost, cap 2-3 per boss fight).
- Screen flash and vignette: a full-screen `ScreenGui` frame (`IgnoreGuiInset true`, `DisplayOrder` just above the world HUD, below menus) with `BackgroundColor3` + `BackgroundTransparency` tween 0.65 -> 1 over 120-250 ms; vignette = a radial `ImageLabel` at the edges. Do not use `ColorCorrection`/`Bloom` pulses on mobile unless Tier is high; if used, tween `Brightness` +0.2/`Contrast` +0.1 for 120 ms and restore.
- Outline flash on hit: a `Highlight` (FillTransparency 0 -> 1, white, 60-80 ms) on the hit target instead of editing materials; limited to 31 simultaneous Highlights engine-wide, so enable only on the one hit target.
- Fade-outs: `LocalTransparencyModifier` on MeshParts/Parts for client-only fades without replicating.
- Audio: `SoundService` sounds layered (sub boom, body crack, debris tail) played via a small `SoundGroup`; `PitchShiftSoundEffect` or `PlaybackSpeed` jitter +/- 5% per play so repeats do not sound identical; ducking: `SoundGroup.Volume` tween music to 0.5 for 300 ms around heavy impacts; 60-120 ms audio dip (volume to 0.3) before the biggest hit, then the full hit. Keep a voice cap (<= 8 effect sounds at once).
- Pooling: pool Parts, Sounds, Attachments, ParticleEmitters (the project already pools emitters via `FxLib`); never `Instance.new` in the strike frame; pre-warm pools at cast start (the telegraph window has time).

### Budgets (phone first)
Concrete caps in the repo today: cutscene <= 150 live particles per event, <= 8 emitters alive together, 60-100 live particles peak (`BOSS_VFX.md` section 4); `EmitterLayers` burst <= 40, rate <= 100. Add for boss abilities (tune): <= 12 debris/pop-up Parts on desktop, 6 on phones; <= 2 dynamic lights; <= 120 live particles per ability, 60 on phones; total effect Parts alive <= 60; effect lifetime <= 4 s except persistent zones, which use low-rate emitters. Measure on a phone-sized emulated device; if frame time rises above 16 ms in an ability, cut particle count before cutting the telegraph.

### Accessibility and settings
- **Wire the existing `screenShake` toggle** (currently `noEffectYet`, default false: flip default to true once implemented, or add a 0-100 `shakeIntensity` slider multiplying trauma). Camera shake and FOV punch obey it; hit stop obeys a separate "Hit stop" option or reduced motion.
- **Reduced motion (`reducedMotion`)**: no shake, no FOV punch, no slow-mo, no hit stop, no screen flash > 0.2 alpha, no spinning/orbiting; keep telegraph markers (they are gameplay info), soft colour changes and static impacts. Matches the repo's convention (`spark` dropped, `flash` transparency >= 0.4).
- **Strobing limits (WCAG 2.3.1 / Harding, general guidance):** no more than 3 flashes per second of large bright areas; the biggest flash must be one event, not a repeated strobe; avoid red-saturated full-screen flashes; the phase-change flash is a single 70-120 ms event with a >= 400 ms gap before the next. Never flash at 4+ Hz on rune pulses; keep the warning pulse <= 2-3 Hz.
- **Readability and colour blindness:** telegraph shape and motion must read without colour (outline thickness, pulse speed, icon); give lethal vs harmless zones different shapes as well as hues.
- **Audio:** every sound cue also has a visual cue and vice versa; low-frequency booms stay under -6 dBFS and are short to avoid fatiguing headphones.
- **Performance tier (`Fx.Tier`)**: Low tier on phones: halve counts, skip decorative layers (`low = "skip"`), no dynamic lights, single dust ring, no afterimages beyond 3.

## 6. Reading list

Verified fetched or surfaced in search this session:
- Game Developer, Enemy attacks and telegraphing: https://gamedeveloper.com/design/enemy-attacks-and-telegraphing
- Game Developer, Designing for difficulty readability in ARPGs: https://www.gamedeveloper.com/game-platforms/designing-for-difficulty-readability-in-arpgs
- Game Developer, Boss design tips from a combat designer: https://gamedeveloper.com/design/opinion-boss-design---tips-from-a-combat-designer
- Telegraph shape language and timing ladder for top-down bosses: https://gamineai.com/blog/enemy-telegraph-shape-language-top-down-boss-fights-fast-visual-consistency-audit-2026
- Eiserloh, Math for Game Programmers: Juicing Your Cameras With Math (GDC 2016): https://gdcvault.com/play/1023146/Math-for-Game-Programmers-Juicing (the page was not readable in full; summary via Game Developer write-up https://gamedeveloper.com/programming/video-sprucing-up-cameras-with-math)
- Bevy 2D screen shake example (trauma + Perlin implementation): https://bevy.org/examples/camera/2d-screen-shake/
- Jonasson and Purho, Juice it or lose it: https://www.youtube.com/watch/Fy0aCDmgnxg
- Nijman (Vlambeer), The Art of Screenshake: search YouTube "Art of Screenshake Jan Willem Nijman" (not fetched)
- Hit stop guide (frame ranges): https://gamejuice.pages.dev/articles/hit-stop-frame-trick and https://critpoints.net/2017/05/17/hitstophitfreezehitlaghitpausehitshit/
- Sakurai on hitstop: https://mynintendonews.com/2015/11/12/sakurai-talks-about-the-term-hitstop-used-in-fighting-games/
- Roblox ParticleEmitter docs: https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter and https://create.roblox.com/docs/effects/particle-emitters
- RbxCameraShaker (Sleitnick): https://github.com/Sleitnick/RbxCameraShaker
- DevForum camera shake threads: https://devforum.roblox.com/t/ez-camera-shake-ported-to-roblox/98482 , https://devforum.roblox.com/t/how-to-make-smooth-adjustable-screen-shake-using-mathnoise/2177926
- Game feel overview: https://en.wikipedia.org/wiki/Game_feel
- Squeezing more juice out of your game design: https://gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design-

Not fetched (listed for the owner; known to exist, not verified this session): Steve Swink, *Game Feel* (book); Disney's *The Illusion of Life* (12 principles); GDC talks on Hades and Dead Cells combat feel; the Hollow Knight, Dark Souls and Genshin boss analyses; Path of Exile ground-slam visuals.

## 8. Implemented API (2026-12-16, headless-specced, not run in Studio)

`src/client/Controllers/Effects/Feel.luau` (client only) with pure rules in `FeelLogic.luau` (`tests/luau/feel.spec.luau`). `require(Effects.Feel)`; nothing to register. One RenderStepped binding (priority Camera + 1) is created on first use, kept while anything runs and unbound when idle; `Feel.Clear()` resets everything (call it at match end).

```lua
Feel.Shake(trauma: number, opts: { Decay: number?, Freq: number?, Dir: Vector3?, Roll: boolean? }?)  -- adds 0..1 (cap 1), magnitude trauma^2, 0.9 stud, 18 Hz, decay 1.2/s
Feel.HitStop(frames: number)             -- 60 fps frames, visual freeze of Feel.Clock, never stacks, cap 300 ms
Feel.Punch(fovDelta: number, ms: number) -- degrees, negative = zoom in, Back Out return
Feel.Flash(color: Color3, alpha: number, ms: number)
Feel.Vignette(color: Color3, alpha: number, inMs: number, holdMs: number, outMs: number)
Feel.Slowmo(scale: number, ms: number)   -- presentation only, scale >= 0.1, <= 1.5 s
Feel.Debris(worldCFrame: CFrame, opts: { Count, Radius, Rings?, Height?, Color: Color3, Size?, Material?, Pop? })
Feel.Crack(worldCFrame: CFrame, size: number, ms: number)
Feel.DustRing(worldCFrame: CFrame, radius: number, ms: number)       -- EmitterLayers smoke burst
Feel.Play(name: string, worldCFrame: CFrame?, scale: number?, color: Color3?)
Feel.Preset   -- recipe data: SlamLight, SlamHeavy, PhaseChange, ParryFreeze, RushImpact, MeteorImpact, BossDeath, Roar
Feel.Now(): number   -- the effect clock (frozen by hit stop, scaled by slow-mo); Feel.Rate(): 0 | slow-mo scale | 1; Feel.Clock = its state (read only)
Feel.Clear()
```

Settings (read live, effects never check them): `screenShake` off -> no Shake, no Punch; `reducedMotion` -> no HitStop / Slowmo / Debris / Punch, shake halved, flash alpha capped at 0.2. Flash and Vignette share one cap of 3 per second for the whole game. `screenShake` is now live in `SettingsDefs` (default true, `noEffectYet = false`). Debris: pooled tween-only Parts under `workspace.FeelFx`, 12 on desktop / 6 on phones (`TouchEnabled` without keyboard or mouse), Back Out pop 180 ms, ring delay 40 ms, hold 0.8 s, sink 0.3 s; Crack: 5 / 3 flat dark wedges (kept in reduced motion). Camera: base re-read whenever the camera differs from what Feel wrote last frame, so offsets never accumulate and the game camera (CameraController writes only on change) is handed back exactly when the shake ends. The flash overlay is `PlayerGui.FeelFx` (DisplayOrder 10, no image assets: a full frame plus four gradient edge strips).

Unverified: Studio behaviour of the camera hand-back, the Disc-shaped DustRing orientation (the emitter is placed with up = world up), flash look on phones, and phone detection.

Boss clip system: see `docs/BOSS_CLIPS.md`.
