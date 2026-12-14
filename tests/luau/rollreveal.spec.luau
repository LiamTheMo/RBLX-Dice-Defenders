-- Roll reveal popup logic: grid fits 1 / 10 / 50 dice at phone and desktop sizes, stagger budget, click state machine.

local Logic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Roll.RollRevealLogic)

test("layout: always 8 columns, the cell comes from the width, extra rows scroll", function()
	for _, size in { { 745, 248 }, { 578, 234 }, { 1000, 480 } } do
		local gap = Logic.GapFor(size[2] + 130)
		local one = Logic.Layout(1, size[1], size[2], gap)
		local fifty = Logic.Layout(50, size[1], size[2], gap)
		expect(one.Cols == 8 and fifty.Cols == 8, "8 columns")
		expectEq(one.Cell, fifty.Cell, "one die is as big as one of 50")
		expect(one.GridW == one.Cell and fifty.GridW <= size[1], "one die is one cell wide; 50 fit the width")
		expect(Logic.Layout(3, size[1], size[2], gap).GridW == 3 * one.Cell + 2 * gap, "3 dice: 3 cells across")
		expect(Logic.Layout(8, size[1], size[2], gap).GridW == fifty.GridW, "8 or more: full width")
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

test("stagger: 50 dice finish in about 1.667 s, 10 dice at 0.06", function()
	expectNear(Logic.Delay(50) * 50, 1.667, 0.01)
	expectEq(Logic.Delay(10), Logic.STEP)
	expectEq(Logic.Delay(1), Logic.STEP)
end)

test("clicks: ignored until every cell is shown, then close", function()
	local s = Logic.new(10, 100)
	expectEq(s:Revealed(100), 1)
	expectEq(s:Click(100.05), "ignore")
	expectEq(s:Revealed(100.27), 5)
	expectEq(s:Click(100.27), "ignore")
	expectEq(s:Revealed(100.28), 5)
	expectEq(s:Click(100 + 10 * Logic.Delay(10)), "close")
end)

test("a click after the stagger ended closes at once; reduced motion shows all", function()
	local s = Logic.new(10, 0)
	expectEq(s:Click(5), "close")
	local r = Logic.new(10, 0, true)
	expectEq(r:Revealed(0), 10)
	expectEq(r:Click(0.2), "close")
end)

test("stack: duplicates share one cell with a Count, NEW survives, order is kept", function()
	local out = Logic.Stack({
		{ Id = "a", Rarity = "Epic" },
		{ Id = "b", Rarity = "Common" },
		{ Id = "a", Rarity = "Epic", New = true },
		{ Id = "a", Rarity = "Epic" },
	})
	expect(#out == 2 and out[1].Id == "a" and out[2].Id == "b", "two cells, first-seen order")
	expect(out[1].Count == 3 and out[2].Count == 1, "counts")
	expect(out[1].New == true and not out[2].New, "NEW if any copy is new")
end)

local FxLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.RewardFxLogic)
test("reward icons: logarithmic in the amount, never thousands", function()
	expectEq(FxLogic.count(nil), FxLogic.MIN, "no amount")
	expectEq(FxLogic.count(0), FxLogic.MIN, "zero")
	expect(FxLogic.count(25) < FxLogic.count(1000), "more reward, more icons")
	expect(
		FxLogic.count(8000) <= 35 and FxLogic.count(8000) > FxLogic.count(100),
		"8,000 gems is about 30 icons, not 8,000"
	)
	expectEq(FxLogic.count(1e9), FxLogic.MAX, "capped")
end)
