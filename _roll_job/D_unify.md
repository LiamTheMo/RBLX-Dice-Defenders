# Reveal cell vs Bag dice cell (Studio client, desktop, 5 dice: S01 Secret, M01 Mythic, L01 Legendary, E13 Epic, C05 Common)

Bag cell = real `Parts.Grid(frame):SetKind("Dice"):SetItems(...)` card; reveal = `RollRevealView.Show`. Script compared every UIStroke
(Color/Thickness/Transparency/Mode), UIGradient keypoints+Rotation, UICorner, Frame BG, TextLabel Font/Colour/Align/Truncate, Image colour/ScaleType.

Result per rarity: ZERO differences in Face BG (white, gradient carries colour), Face gradient (base+6% white -> base+25% black, rot 90),
Face stroke (tone+15% white, 3, Border), SubTag pill gradient/stroke(1.5)/corner(999)/label font+colour+stroke(2), Title font/colour/stroke(2),
Icon ScaleType/ImageColor3. Only corner radius, text sizes and positions differ (size scaling, px(14)*sc).
Bag-only (intentionally not in reveal): Footer "Lv.", Qty "xN", SelRim selection ring.
Reveal-only: NEW tag (the Bag has no NEW tag; built with Parts.Pill "Gold" = Bag amber pill).
Secret/Mythic/Legendary: the Bag dice cell has no special rim/glow (GLOW sprites are used only by the detail panel, Parts.luau ~2092); same recipe for all rarities.
Panel: Chrome.panel Radius 18 (as QtyPopup), default PanelRim stroke 3 (accent stroke removed), title 34 / stroke 3 white (as QtyPopup); backdrop 0.35 vs QtyPopup 0.45 (kept).
Not captured: 844x390 phone screenshot (only desktop capture done).

Shared-module follow-up for owner: Bag/Parts.luau Parts.Grid buildCard lines ~849-871 (face/corner/gradient/stroke), ~963-977 (Title + SubTag pill) -> a shared DieCell module; reveal's `CELL` table in RollRevealView.luau mirrors these constants.
