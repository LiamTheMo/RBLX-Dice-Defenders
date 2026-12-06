-- Vault badge anchoring (pure BadgeAnchor): follows the strip tiles, hides when the strip is off screen.
local BadgeAnchor =
	require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.NewDice.BadgeAnchor)

test("badge sits on the top-right of the tile row and follows a resize", function()
	local tiles = { { 100, 500, 80, 100 }, { 190, 500, 80, 100 } }
	local p = BadgeAnchor.place(tiles, { 100, 500, 170, 100 }, { 1672, 800 })
	expect(p ~= nil and p[1] == 270 - 18 and p[2] == 506, "right end of the last tile, top of the row")
	local q = BadgeAnchor.place({ { 50, 300, 40, 50 } }, nil, { 844, 390 })
	expect(q ~= nil and q[1] == 90 - 18 and q[2] == 306, "re-anchors after the HUD rescales")
end)

test("badge hides without tiles, strip, or when off screen", function()
	expect(BadgeAnchor.place({}, nil, { 800, 600 }) == nil, "no strip")
	expect(BadgeAnchor.place({}, { 0, 0, 0, 0 }, { 800, 600 }) == nil, "empty strip")
	expect(BadgeAnchor.place({ { 900, 10, 50, 50 } }, nil, { 800, 600 }) == nil, "off screen")
	expect(BadgeAnchor.place({}, { 10, 20, 100, 50 }, { 800, 600 }) ~= nil, "strip fallback")
end)

test("toRoot converts Hud space to an IgnoreGuiInset root (58 px top bar)", function()
	local q = BadgeAnchor.toRoot(756, 34 - 58, { 0, -58 }) -- Hud-space MP point: root-local y is the screen y
	expect(q[1] == 756 and q[2] == 34, "meter lands at screen y 34, not -24")
	local z = BadgeAnchor.toRoot(10, 20, { 0, 0 })
	expect(z[1] == 10 and z[2] == 20, "no inset: unchanged")
end)
