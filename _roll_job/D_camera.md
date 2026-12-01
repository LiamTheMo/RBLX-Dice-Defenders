# D camera fix
Cause: station mesh pivots carry arbitrary import rotations (Die 24,-11,-139; RingGoldA 143,-76,151), so L = ringPivot * dieRot * Ry(pi) was tilted. RingGoldA pivot is also offset (y 38.38, z -0.6) vs RingGoldB/Purple (0,38.96,0).
Fix (RollCutscene.luau buildRig): L = CFrame.new(RingGoldB|Purple|GoldA pivot pos) * Ry(pi) (yaw only, +Y up, +Z toward stairs/-Z world). Ring capRot/n0 and die dieP0 are derived relative to L, so they stay consistent.
Verified in play (Client): Legendary 0.6/1.1/1.5/1.8/3.0/4.5/5.0, Common 1.2: camera at (0,46.3,-39..-46) looking (0,-0.17,0.98), die rig at (0,40.46,0) = screen (0.50,0.45-0.50), rings centred, push end cam (0,42,-8.86) FOV 45 die (0.5,0.5). Screenshot at Legendary 0.7: die and all rings in frame, platform beneath.
Note: die rest Y is hover-dependent (39.4-40.5), the rig clone now matches the original.
