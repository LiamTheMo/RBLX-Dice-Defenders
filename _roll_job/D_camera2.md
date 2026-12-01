# D_camera2: framing with scaled ring reach (2026-11-30)
FOV is vertical, so the vertical fit is the same at 16:9 and 844x390; horizontal is easier. Fit: asin(19.25/dist) + off <= 27.5.
Poses (d, aimY): W 52/-4 (26.4), E 47/-2 (27.0), M 44/0, M39 43.6/0, M38 43.2/0 (all <= 27.2), MS 46/1.5. Old M 40/-1 was 30.3 deg.
Push: end d 10.5 (was 9), FOV 34 (was 45). Die corners reach 7.96 x 1.1 = 8.76: gap 1.74 (test requires > 0.5).
Face fill: face plane at 5.5 (5 x 1.1), dist 5.0, half-height 1.53, half-width at 2.78 = 4.25 < flat face 4.46 (4.05 x 1.1).
Files: RollCutsceneData.luau (Camera), rollcutscene.spec.luau (pose positions, push test, REACH 19.25), design.json.
Studio (main place, play, numeric, then stopped, nothing saved): Legendary 2.6/3.0/3.7 and Mythic 2.0/5.0/5.45 sums 26.7-27.15 < 27.5
(sphere bound, conservative); push end dist 10.57 to die centre, FOV 34.0 at tau 6.5; die Dscreen 0.49-0.50 centred.
Gates: run.py 115/115, StyLua --check ok, selene 0/0.
