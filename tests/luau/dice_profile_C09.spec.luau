-- C09 Wager profile: schema, ordered timelines, bucket scaling, digit text from the server bucket, no literals.
-- NOT covered (Studio): coin/ring look, readability at 667x375, numeral size, bright-ground read, reduced motion.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live C09 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local C09 = require(game:GetService("ServerStorage").TestSupport.LegacyC09)

test("C09 profile validates against the framework, every bucket hit included", function()
	expectEq(Dice.validate("C09", C09), nil, "valid")
	expectEq(Layers.validateTravel(C09.travel), nil, "travel valid")
	expectEq(Loop.validate(C09.launch), nil, "launch valid")
	expectEq(Loop.validate(C09.merge), nil, "merge valid")
	for b = 1, 6 do
		expectEq(Loop.validate(C09.impactFor(b)), nil, "impact bucket " .. b)
	end
end)

test("C09 timelines are ordered and every one-shot is over inside the budget", function()
	local phases = { C09.launch, C09.merge }
	for b = 1, 6 do
		table.insert(phases, C09.impactFor(b))
	end
	for _, phase in phases do
		local last = 0
		for _, e in phase.timeline do
			expect(e.t >= last, "non-decreasing")
			last = e.t
			expect(e.t + Layers.duration(phase.layers[e.layer]) < 1200, "under 1.2 s")
		end
	end
	expectEq(#Loop.plan(C09.impactFor(6), 800), 0, "big hit over by +800 ms")
	expectEq(#Loop.plan(C09.merge, 700), 0, "merge over by +700 ms")
end)

test("C09 hit scales with the server bucket: rays 6..24, stars only from 5", function()
	local one, five, six = C09.impactFor(1), C09.impactFor(5), C09.impactFor(6)
	expectEq(one.layers.rays.burst, 6, "bucket 1 rays")
	expectEq(six.layers.rays.burst, 24, "bucket 6 rays")
	expect(one.layers.stars == nil and C09.impactFor(4).layers.stars == nil, "no stars below 5")
	expectEq(five.layers.stars.burst, 4, "bucket 5 stars")
	expectEq(six.layers.stars.burst, 8, "bucket 6 stars")
	expect(six.layers.glow.size[3][2] > one.layers.glow.size[3][2], "bigger glow on a high roll")
	expect(one.layers.core.lifetime <= 0.1, "flash is 1-3 frames")
	expect(one.layers.core.low == nil, "flash never skipped on Low")
	expectEq(Loop.plan(six, 0)[1].name, "core", "flash fires first")
end)

test("C09 numeral shows the server bucket digit, never a percent or sheet literal", function()
	local fmt = C09.impactFor(2).layers.digit.format
	for b = 1, 6 do
		expectEq(fmt({ bucket = b }), tostring(b), "digit " .. b)
	end
	expectEq(fmt({}), nil, "no bucket, no text")
	expectEq(fmt({ bucket = 0 }), nil, "out of range")
	expectEq(fmt({ bucket = 7 }), nil, "out of range")
	expectEq(fmt({ bucket = 2.5 }), nil, "non-integer")
	expectEq(fmt({ bucket = "3" }), nil, "wrong type")
end)

test("C09 uses emitters only (plus the numeral text), Low variants declared, re-roll after the shot", function()
	for _, phase in { C09.launch, C09.impactFor(6), C09.merge } do
		for _, e in phase.timeline do
			local kind = phase.layers[e.layer].kind
			expect(kind == "emitter" or kind == "text", "no mesh layers")
		end
	end
	expectEq(#C09.travel.emitters <= 6, true, "emitter budget")
	expectEq(C09.travel.core, nil, "no neon core")
	expect(C09.launch.layers.gather.low == "skip" and C09.launch.layers.sparks.low == "halve", "Low tier")
	local reroll
	for _, e in C09.launch.timeline do
		if e.layer == "reroll" then
			reroll = e.t
		end
	end
	expectEq(reroll, 500, "re-roll flicker at +500 ms")
	expectEq(C09.launch.layers.reroll.window[2], 0.12, "120 ms flicker")
end)
