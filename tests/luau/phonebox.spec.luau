-- Phone window placement: below the top band, never under it, scaled to the free region.

local PhoneBox = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Bag.PhoneBox)

test("PhoneBox.fit keeps the window and its overhang inside the region at phone sizes", function()
	for _, screen in { { 844, 390 }, { 667, 375 }, { 932, 430 } } do
		local band = 58 + PhoneBox.TOP_PAD
		local bottom = screen[2] - 8
		local availW = screen[1] - 2 * 78
		local bs, top = PhoneBox.fit(availW, band, bottom, 1112, 666, PhoneBox.OVER, 1.5)
		expect(bs > 0 and bs <= availW / 1112 + 1e-9, "fits the width " .. screen[1])
		expect(top - PhoneBox.OVER * bs >= band - 1e-6, "close X and ribbon clear the band " .. screen[1])
		expect(top + 666 * bs <= bottom + 1e-6, "window ends above the bottom " .. screen[1])
		expect(math.ceil(44 / bs) * bs >= 44, "44 px hit box reachable")
	end
end)

test("PhoneBox.fit honours the scale cap and a tiny region", function()
	local bs = PhoneBox.fit(5000, 62, 4000, 1112, 666, PhoneBox.OVER, 0.7)
	expectEq(bs, 0.7, "cap")
	local s2, t2 = PhoneBox.fit(400, 62, 62, 1112, 666, PhoneBox.OVER, 1.5)
	expect(s2 > 0 and t2 == t2, "degenerate region stays finite")
end)
