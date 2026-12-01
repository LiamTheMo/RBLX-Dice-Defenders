-- Roll reveal popup logic: grid fits 1 / 10 / 50 dice at phone and desktop sizes, stagger budget, click state machine.

local Logic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Roll.RollRevealLogic)

test("layout fits the area for 1, 10 and 50 dice", function()
	for _, size in { { 800, 255 }, { 591, 246 }, { 1000, 480 } } do
		for _, n in { 1, 10, 50 } do
			local l = Logic.Layout(n, size[1], size[2], Logic.GapFor(size[2] + 130))
			expect(l.GridW <= size[1] and l.GridH <= size[2], `{n} dice fit {size[1]}x{size[2]}`)
			expect(l.Cols * l.Rows >= n and l.Cell >= Logic.MIN_CELL - 4, "enough square cells, not tiny")
			expect(not l.Scroll, `{n} dice need no scroll at {size[1]}x{size[2]}`)
		end
	end
end)

test("gap scales with the viewport and stays visible", function()
	expectEq(Logic.GapFor(375), 7)
	expectEq(Logic.GapFor(390), 8)
	expectEq(Logic.GapFor(1080), Logic.GAP)
	expect(Logic.GAP >= 12, "desktop gap")
end)

test("sort: descending rarity, ties by id then original order", function()
	local src = {
		{ Id = "b", Rarity = "Common", n = 1 },
		{ Id = "a", Rarity = "Secret", n = 2 },
		{ Id = "c", Rarity = "Epic", n = 3 },
		{ Id = "b", Rarity = "Common", n = 4 },
		{ Id = "a", Rarity = "Common", n = 5 },
		{ Id = "m", Rarity = "Mythic", n = 6 },
		{ Id = "l", Rarity = "Legendary", n = 7 },
		{ Id = "r", Rarity = "Rare", n = 8 },
	}
	local out = Logic.Sort(src)
	local order = {}
	for _, r in out do
		table.insert(order, r.n)
	end
	expectEq(table.concat(order, ","), "2,6,7,3,8,5,1,4")
	expectEq(src[1].n, 1) -- input untouched
end)

test("too small an area scrolls at the minimum cell", function()
	local l = Logic.Layout(50, 300, 120)
	expect(l.Scroll and l.Cell == Logic.MIN_CELL and l.GridH == 120, "scrolls")
end)

test("stagger: 50 dice finish in about 2.5 s, 10 dice at 0.09", function()
	expectNear(Logic.Delay(50) * 50, 2.5, 0.01)
	expectEq(Logic.Delay(10), Logic.STEP)
	expectEq(Logic.Delay(1), Logic.STEP)
end)

test("clicks: ignore early, first click skips, second closes", function()
	local s = Logic.new(10, 100)
	expectEq(s:Revealed(100), 1)
	expectEq(s:Click(100.05), "ignore")
	expectEq(s:Revealed(100.3), 4)
	expectEq(s:Click(100.3), "skip")
	expectEq(s:Revealed(100.31), 10)
	expectEq(s:Click(100.4), "close")
end)

test("a click after the stagger ended closes at once; reduced motion shows all", function()
	local s = Logic.new(10, 0)
	expectEq(s:Click(5), "close")
	local r = Logic.new(10, 0, true)
	expectEq(r:Revealed(0), 10)
	expectEq(r:Click(0.2), "close")
end)
