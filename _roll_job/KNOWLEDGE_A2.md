# A2: ring orbit + die colour sweep

## A. Ring motion (orbit_proto.py, numpy)
Ring point = C(t) + R(cos th u + sin th v). n(t) = precession of base normal n0 on a cone (half angle cone, period pper); C(t) = ellipse a1*cos(w)*screenX + a2*sin(w)*towardCamera (centre swings in front of / behind the die). Spin th = 2pi t/spin. Geometry is time-scale invariant, so speed x4 only shifts phases; checked 0.5,1,1.5,2,3,4 anyway.
Die = rounded box (half 5, bevel 0.95), tested in identity + 12 random orientations. Tube radius = half of larger section dim.
| ring | R | tube | cone | pper | ellipse (x, depth) | cper | spin | dir |
| GoldA | 15.2 | 1.15 | 65 | 12 | 3.0, 5.0 | 6 | 8 | + |
| GoldB | 12.4 | 0.95 | 45 | 6 | 1.5, 2.6 | 4 | 8 | + |
| Purple | 9.6 | 0.90 | 40 | 3 | 0, 0 (no offset: margin only 0.74) | - | 4 | - |
Worst clearance (2000 pts/ring/frame, 240 frames/period, all multipliers): GoldA 1.255, GoldB 1.134, Purple 0.735 (>= 0.6). Purple cannot take any centre offset; it only precesses. Common period 24 s base (Purple 12).
Camera 60 studs away (elevated ~15 deg): share of frames where the ring points inside the die silhouette are front vs behind: GoldA 31.5% / 31.7% (7 sign flips/24 s, centre depth flips 8), GoldB 26.8% / 26.8% (12 flips), Purple 13.5% / 9.2% (it is a through-centre ring so half is always in front and half behind; flip count is noisy). Rest of frames the ring is outside the silhouette.
Caveat: cone 65 on GoldA exceeds the baked 7 deg tilt by a lot; the ring is a mesh, so implement as CFrame on the Part each Heartbeat: CFrame.new(dieCentre + C) * rotation(n, u, v basis) * spin. Camera direction in prototype is a guess; re-run with the real cutscene camera vector (CAM in the file).

## B. Colour sweep on plain MeshPart 'Die' (+ 'DiePips' sibling)
Options:
1. Colour tween + emissive band: Die.Color tween (TweenService) plus a moving bright band. Plain MeshPart has no per-vertex UV control, so the band needs a light source: a Neon-material duplicate isn't banded. Cheap alone (colour only), band needs 2 or 3.
2. Per-face overlay shells: 6 slightly larger (scale 1.01) MeshPart clones is not per face; real per-face needs a SurfaceGui/Decal per face (Face enum works only on Parts, not MeshParts; MeshPart Decals use mesh UVs). Fragile on a bevelled tumbled mesh. Reject.
3. SurfaceAppearance / Decal gradient: needs the mesh UVs and an uploaded texture (group 33284082 upload OK); static, animate via ColorMap swap or Decal.Color3. Works but needs the die UV layout and asset iterations.
Recommend (works with plain MeshPart, no UV dependency): 
- Die.Color tweened per stage (TweenService, 0.25-0.4 s, Quad Out); Die.Material stays; DiePips unchanged (dark/neutral pips stay contrasting; if the stage colour is dark, tween DiePips.Color to white-ish, else near-black).
- Sweep band: a clone of Die named DieSweep, Size*1.015, Material Neon, Color = stage colour lightened, Transparency tweened 1 -> 0.55 -> 1, plus a SurfaceAppearance-free trick: put a ParticleEmitter or a PointLight (Range 14, Brightness 3) inside, parent Die, and tween Brightness 0 -> 3 -> 0 over the sweep time. For a travelling band, move a thin Neon Part (wedge or 0.4-thick disc, CanCollide false, CanQuery false) through the die along a camera axis with Transparency 0.4; clip not needed because it sits mostly inside the die opaque body and only the exposed slice reads as a band. 
- Also Highlight (Instance, FillTransparency 0.7, OutlineColor stage colour, DepthMode Occluded) on Die for a cheap emissive pulse: tween FillTransparency 1 -> 0.6 -> 1.
Cost: 1 tween + 1 clone + 1 Highlight; no new assets.
