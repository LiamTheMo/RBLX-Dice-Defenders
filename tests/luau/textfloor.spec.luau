-- Phone text floor: grow toward the readable real-px floor only while the label still fits.

local TextFloor = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Bag.TextFloor)

test("TextFloor.size reaches the floor when it fits and never shrinks below base", function()
	expectEq(
		TextFloor.size(14, 0.5, 10, function()
			return true
		end),
		20,
		"10 px / 0.5"
	)
	expectEq(
		TextFloor.size(14, 0.5, 10, function(s)
			return s <= 17
		end),
		17,
		"largest that fits"
	)
	expectEq(
		TextFloor.size(14, 0.5, 10, function()
			return false
		end),
		14,
		"no room keeps base"
	)
	expectEq(
		TextFloor.size(22, 1, 10, function()
			return true
		end),
		22,
		"already above the floor"
	)
	expectEq(
		TextFloor.size(6, 0.2, 10, function()
			return true
		end),
		12,
		"growth capped at 2 x base"
	)
end)

test("TextFloor.hides drops only wordy, non-button, too-small or cut-off labels", function()
	expect(TextFloor.hides("Hammer", 6, false, false), "tiny word hides")
	expect(TextFloor.hides("Hammer", 12, true, false), "cut-off word hides")
	expect(not TextFloor.hides("Hammer", 12, false, false), "readable word stays")
	expect(not TextFloor.hides("x1800", 5, false, false), "numbers stay")
	expect(not TextFloor.hides("Lvl 3", 5, false, false), "level numbers stay")
	expect(not TextFloor.hides("UPGRADE", 5, true, true), "button text stays")
end)

test("TextFloor.hides ignores rich-text tags (the Roll pity number stays)", function()
	expect(not TextFloor.hides('<font color="#ffcc00">8</font> / 1500', 5, false, false), "number with markup stays")
	expect(TextFloor.hides('<font color="#ffcc00">Pity</font>', 5, false, false), "word with markup hides")
end)
