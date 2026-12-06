-- Dice VFX curves: named easings (end values, monotone shapes) and NumberSequence / ColorSequence key generators.
local Dice = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.Dice
local Curves = require(Dice.Curves)

test("every name has f(0) and f(1) as documented", function()
	local ends = {
		linear = { 0, 1 },
		linearOut = { 1, 0 },
		easeIn = { 0, 1 },
		easeOut = { 0, 1 },
		easeInOut = { 0, 1 },
		backOut = { 0, 1 },
		outCubic = { 0, 1 },
		outExpo = { 0, 1 },
		pulse = { 0, 0 },
		snap = { 1, 0 },
		decay = { 1, 0 },
		step = { 0, 1 },
	}
	for name, e in ends do
		expectNear(Curves.sample(name, 0), e[1], 1e-9, name .. " f(0)")
		expectNear(Curves.sample(name, 1), e[2], 1e-9, name .. " f(1)")
	end
	for _, alias in { "inQuad", "outQuad", "inOutQuad", "outBack" } do
		expect(Curves.has(alias), "CONVENTIONS ease name " .. alias)
	end
	expect(not Curves.has("bogus"), "unknown name")
end)

test("monotone where named, backOut overshoots, pulse peaks mid", function()
	for _, name in { "linear", "easeIn", "easeOut", "easeInOut", "outCubic", "outExpo" } do
		local prev = -1
		for i = 0, 40 do
			local v = Curves.sample(name, i / 40)
			expect(v >= prev - 1e-12, name .. " rises")
			prev = v
		end
	end
	for _, name in { "linearOut", "decay", "snap" } do
		local prev = 2
		for i = 0, 40 do
			local v = Curves.sample(name, i / 40)
			expect(v <= prev + 1e-12, name .. " falls")
			prev = v
		end
	end
	local peak = 0
	for i = 0, 40 do
		peak = math.max(peak, Curves.sample("backOut", i / 40))
	end
	expect(peak > 1.05 and peak < 1.2, "backOut overshoot " .. peak)
	expectNear(Curves.sample("pulse", 0.5), 1, 1e-9, "pulse peak")
	expectNear(Curves.sample("snap", 0.5), 1, 1e-9, "snap holds")
	expectNear(Curves.sample("easeOut", 0.5), 0.75, 1e-9, "easeOut midpoint")
end)

test("numberKeys: valid ends, strictly increasing, <= 20 keys, clamped", function()
	for _, name in Curves.NAMES do
		for _, n in { 2, 5, 8, 20, 50, 0 } do
			local keys = Curves.numberKeys(name, 0, 1, n)
			expect(Curves.validateKeys(keys) == nil, name .. " n=" .. n .. ": " .. tostring(Curves.validateKeys(keys)))
		end
	end
	expectEq(#Curves.numberKeys("snap", 0, 1, 12), 3, "snap is exactly 3 keys")
	expectEq(#Curves.numberKeys("easeOut", 0, 1, 99), 20, "n capped at 20")
	for _, k in Curves.numberKeys("backOut", 0, 1, 12, 0, 1) do
		expect(k.v >= 0 and k.v <= 1, "clamped")
	end
	local keys = Curves.numberKeys("linear", 2, 6, 5)
	expectNear(keys[1].v, 2, 1e-9, "starts at a")
	expectNear(keys[5].v, 6, 1e-9, "ends at b")
end)

test("validateKeys rejects bad lists", function()
	expect(Curves.validateKeys({ { t = 0, v = 0 } }) ~= nil, "one key")
	expect(Curves.validateKeys({ { t = 0.1, v = 0 }, { t = 1, v = 1 } }) ~= nil, "start not 0")
	expect(Curves.validateKeys({ { t = 0, v = 0 }, { t = 0.9, v = 1 } }) ~= nil, "end not 1")
	expect(
		Curves.validateKeys({ { t = 0, v = 0 }, { t = 0.5, v = 1 }, { t = 0.5, v = 1 }, { t = 1, v = 0 } }) ~= nil,
		"equal times"
	)
end)

test("colorKeys walks hot to cool and hexToRGB parses", function()
	local c = Curves.hexToRGB("#FF8000")
	expectNear(c.r, 1, 1e-9, "r")
	expectNear(c.g, 128 / 255, 1e-9, "g")
	local keys = Curves.colorKeys({ "#FFFFFF", "#FF0000", "#000000" }, "linear", 5)
	expect(Curves.validateKeys(keys :: any) == nil, "valid times")
	expectNear(keys[1].c.g, 1, 1e-9, "starts hot")
	expectNear(keys[3].c.r, 1, 1e-9, "middle = mid colour")
	expectNear(keys[3].c.g, 0, 1e-9, "middle g")
	expectNear(keys[5].c.r, 0, 1e-9, "ends cool")
	expectEq(#Curves.colorKeys({ "#123456" }, nil, 4), 4, "single colour still keys")
end)

test("sequences build through the Roblox datatypes", function()
	local made
	NumberSequenceKeypoint = {
		new = function(t, v)
			return { t = t, v = v }
		end,
	}
	NumberSequence = {
		new = function(pts)
			made = pts
			return { pts = pts }
		end,
	}
	ColorSequenceKeypoint = {
		new = function(t, c)
			return { t = t, c = c }
		end,
	}
	ColorSequence = {
		new = function(pts)
			return { pts = pts }
		end,
	}
	Curves.numberSequence("decay", 0, 1, 8, 0, 1)
	expectEq(#made, 8, "8 keypoints")
	expectEq(made[1].t, 0, "t starts 0")
	expectEq(made[8].t, 1, "t ends 1")
	local cs = Curves.colorSequence({ "#FFFFFF", "#0000FF" }, "easeOut", 6)
	expectEq(#cs.pts, 6, "color keypoints")
end)
