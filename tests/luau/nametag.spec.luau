-- Overhead player tag rules (Shared/NameTagLogic).

local NameTagLogic = require(game:GetService("ReplicatedStorage").Shared.NameTagLogic)

test("levelText formats and clamps", function()
	expectEq(NameTagLogic.levelText(36), "Level 36")
	expectEq(NameTagLogic.levelText(nil), "Level 1")
	expectEq(NameTagLogic.levelText(0), "Level 1")
	expectEq(NameTagLogic.levelText(12.7), "Level 12")
end)

test("nameText uses DisplayName, falls back to Name, truncates long names", function()
	expectEq(NameTagLogic.nameText("Orange", "orange123"), "Orange")
	expectEq(NameTagLogic.nameText("", "orange123"), "orange123")
	expectEq(NameTagLogic.nameText(string.rep("a", 30), "x"), string.rep("a", 20) .. "...")
end)

test("visibleSet keeps the nearest within range and caps the count", function()
	local keep = NameTagLogic.visibleSet({ 10, 500, 5 })
	expectEq(keep[1], true)
	expectEq(keep[2], nil)
	expectEq(keep[3], true)
	local many = {}
	for i = 1, NameTagLogic.MAX_TAGS + 5 do
		many[i] = i
	end
	local n = 0
	for _ in NameTagLogic.visibleSet(many) do
		n += 1
	end
	expectEq(n, NameTagLogic.MAX_TAGS)
	expectEq(NameTagLogic.visibleSet(many)[NameTagLogic.MAX_TAGS + 1], nil)
end)

test("title line: equipped id gives its text and rarity colour; none or unknown is empty", function()
	expectEq(NameTagLogic.titleText("T13"), "Tide Turner")
	expectEq(NameTagLogic.titleText(""), "")
	expectEq(NameTagLogic.titleText(nil), "")
	expectEq(NameTagLogic.titleText("nope"), "")
	expectEq(
		NameTagLogic.titleColor("T13"),
		require(game:GetService("ReplicatedStorage").Shared.TitleDefs).ById.T13.color
	)
	expectEq(NameTagLogic.titleColor(nil), NameTagLogic.Style.NameColor)
	expectEq(NameTagLogic.TITLE_ATTRIBUTE, "Title")
	local s = NameTagLogic.Style
	expectEq(s.TitleHeight + s.LevelHeight + 22, s.Size.Y, "the three lines fill the tag")
end)

test("chat bubbles start above the tag, or just above the head while tags are off", function()
	local s = NameTagLogic.Style
	local start = NameTagLogic.bubbleOffset(true) + NameTagLogic.BUBBLE_LIFT
	expect(start >= s.StudsOffset.Y + s.StudSize.Y / 2, "clear of the tag's top edge")
	expectEq(NameTagLogic.bubbleOffset(false), 0, "no gap left by a hidden tag")
end)
