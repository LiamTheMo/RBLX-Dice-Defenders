-- Roll reveal popup logic: grid fits 1 / 10 / 50 dice at phone and desktop sizes, stagger budget, click state machine.

local Logic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Roll.RollRevealLogic)

test("layout: always 8 columns, the cell comes from the width, extra rows scroll", function()
	for _, size in { { 745, 248 }, { 578, 234 }, { 1000, 480 } } do
		local gap = Logic.GapFor(size[2] + 130)
		local one = Logic.Layout(1, size[1], size[2], gap)
		local fifty = Logic.Layout(50, size[1], size[2], gap)
		expect(one.Cols == 8 and fifty.Cols == 8, "8 columns")
		expectEq(one.Cell, fifty.Cell, "one die is as big as one of 50")
		expect(one.GridW == fifty.GridW and fifty.GridW <= size[1], "same width, fits")
		expect(one.Cell == math.floor(math.min((size[1] - 7 * gap) / 8, Logic.MAX_CELL)), "cell from width")
		expect(one.Rows == 1 and not one.Scroll and one.GridH == one.Cell, "one die: one row")
		expect(fifty.Rows == 7 and fifty.GridH <= size[2], "50 dice: 7 rows, window never taller than maxH")
		expect(fifty.Scroll == (fifty.FullH > size[2]), "scrolls only when rows exceed the height")
		expect(not Logic.Layout(10, size[1], 480, gap).Scroll, "10 dice fit a tall area")
	end
	expect(Logic.Layout(9, 745, 300, 8).Rows == 2 and Logic.Layout(16, 745, 300, 8).Rows == 2, "rows = ceil(n / 8)")
end)

test("auto-scroll keeps the newest row visible; a drag is not a tap", function()
	expectEq(Logic.ScrollTo(0, 80, 8, 10, 180, 0), 0, "first row already visible")
	expectEq(Logic.ScrollTo(2, 80, 8, 10, 180, 0), 10 + 2 * 88 + 80 + 10 - 180, "third row scrolls into view")
	expectEq(Logic.ScrollTo(1, 80, 8, 10, 180, 40), 40, "no move when visible")
	expect(Logic.IsTap(3, 4) == true and Logic.IsTap(8, 0) == false and Logic.IsTap(0, -20) == false, "8 px threshold")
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
