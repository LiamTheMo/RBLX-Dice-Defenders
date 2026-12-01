# D_rings: ring revolve model (2026-11-30, Opus)

Owner: rings spin faster, and revolve around the die (they spun on their own normal, invisible for a circle).

## Model
- Ring centre = the die centre every frame (cutscene: `vec(diePos)`, the lifted die; idle: die pivot + hover). No sway.
- rotation(s) = AxisAngle(axis, rpm * 2pi/60 * s) * captured rotation; ring clock s keeps ds/dt = m(t) (Data.Ramp).
- Axes in L (through the die centre): GoldA (1, 0.25, 0) 13.9 deg out of its plane; GoldB (0.3, 1, 0.5) 0.0 deg;
  Purple (0.7, -0.15, 0.7) 4.3 deg (the suggested (0.5, 0.2, 1) was 30.5 deg out of plane, tip swing only 0.44 R).
- Rates per 1x: 12 / 15 / 20 RPM; peak (push start) Common m4.5 54/68/90 ... Mythic m13 156/195/260, Secret cut 179/224/299.
- Coplanar (normals within 20 deg) at m1: pairs 4.8 / 5.3 / 5.4 % of the time, longest run 0.48 s (shorter as m rises).
- Whoosh: tip (normalize(n0 x axis), farthest from the axis) depth along Data.DepthAxis crossing 0 upward = once per turn.
- Trails: carriers sit on the sweep tips (`tip` in the ring pivot frame) at world radius R * MESH_SCALE.

## Removed from Data.Rings
spin, cone, pper, amp, cper, ph, dir; Data.EllipseX / EllipseDepth -> Data.DepthAxis. Added axis, rpm, MESH_SCALE.
Logic: RingState removed; RingFrame(ring, s, centre); new RingAngle, RingNormal, RingTip, ClearanceAt; RingDepth(ring, s, n0).

## Clearance
- Analytic: a centred ring keeps every point at R from the die centre; the die fits its circumsphere (7.965 design).
  Gap = R - tube - 7.965: GoldA 6.085, GoldB 3.485, Purple 0.735 design (x1.1 = 0.809 world). Purple radius unchanged.
- rings_check.py numeric (96 ring angles x 100 random die orientations): equals analytic.
- Mesh-measured (Studio EditableMesh, world): die+pips rmax 8.761; ring min vertex radius GoldA 13.53, GoldB 11.77,
  Purple 9.578 -> sphere bound GoldA 4.768, GoldB 3.009, Purple 0.816 (orientation-independent, any frame).
- Spec: per-frame integration of every rarity incl. the Secret tail with the tumbling die, all >= 0.6; angle step per
  60 fps frame < 0.6 rad (Secret Purple 0.52).

## Studio (play, client require of PlayerScripts...RollCutscene, Play + Pause; nothing saved)
- Legendary tau 2.60 / 3.22, Mythic 2.00 / 5.00: every ring pivot offset from the die centre 0.0000; sphere bound as above;
  ring vertices split ~50/50 front/back of the die along the camera axis; vertex gap Purple 1.0 to 2.3.
- Trail carriers at r 16.72 / 13.64 / 10.56 = R x 1.1, 0.8 to 1.3 from the nearest ring vertex (on the tube centreline).
- Captures leg_2p6b, leg_3p2, myth_2p0: armillary look, rings centred, gold rings passing in front of the die.
- Another session was using the same Studio (play restarted under me, a real roll reveal appeared); the Mythic 5.0 capture
  was covered by that UI. A paused debug run aborts on the watchdog after ~14 s (pre-existing).

## Findings / open
- Station meshes are 1.1x (MeshPart Size / MeshSize): world ring A reach is 17.98 (torus) / 19.25 (mesh ornaments), not
  16.35. With full revolutions ring A reaches the whole sphere: at M / M39 / M38 (d 40/39/38, aimY -1) the top of ring A
  touches or leaves the 55 deg frame when it stands vertical (seen at Legendary 2.6, M38). The spec's framing test uses
  design units (passes, M38 27.1 deg). Fix needs a camera decision (e.g. M-family d >= 41 or aimY 0..+0.5); not changed.
- Push end at 9 studs vs world die circumradius 8.76 (spec asserts 9 > 7.96 + 0.5 in design units): pre-existing.
- RingGoldA pivot sits 0.83 off the die centre in the place; the cutscene and the new idle both put pivots on the die
  centre, so ring A is now centred (its bbox centre = pivot; vertex mean within 0.25 in plane).
- Idle script: L origin is now the Die pivot (was RingGoldA pivot with the die's import rotation, so the stamped L
  normals were in a tilted frame and GoldB/Purple sat 0.83 off). Studio copy not regenerated (studio_map not run).
