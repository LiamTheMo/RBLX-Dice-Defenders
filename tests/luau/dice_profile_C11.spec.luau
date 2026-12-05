-- C11 Blast profile: schema, ordered timelines, ring radius/cap/Low halving, equal-arm stars. NOT covered (Studio): the
-- real look, ring size on the ground and on a phone, orb flight against the server Flight stamp, reduced-motion look.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live C11 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local C11 = require(game:GetService("ServerStorage").TestSupport.LegacyC11)

test("C11 profile validates against the framework", function()
	expectEq(Layers.validateTravel(C11.travel), nil, "travel valid")
	for _, phase in { C11.launch, C11.impact, C11.impactLite, C11.merge } do
		expectEq(Loop.validate(phase), nil, "phase valid")
	end
	expectEq(Dice.validate("C11", C11), nil, "profile valid")
end)

test("C11 timelines are ordered and every one-shot is over by +1 s", function()
	for _, phase in { C11.launch, C11.impact, C11.impactLite, C11.merge } do
		local last = 0
		for _, e in phase.timeline do
			expect(e.t >= last, "non-decreasing")
			last = e.t
			expect(e.t + Layers.duration(phase.layers[e.layer]) < 1000, "under 1 s")
		end
	end
	expectEq(#Loop.plan(C11.impact, 0), 6, "impact layers live at age 0")
	expectEq(#Loop.plan(C11.impactLite, 0), 4, "lite layers live at age 0")
	expectEq(#Loop.plan(C11.impact, 800), 0, "impact over")
end)

test("C11 ring is radius 8 and the lite phase drops ring and marker", function()
	local ring = C11.impact.layers.ring
	expectEq(ring.size[3][2], 16, "diameter 16 = radius 8")
	expectEq(C11.RING_RADIUS, 8, "constant")
	expect(ring.lifetime >= 0.18, "ring expands over the sheet's 180 ms")
	expect(C11.impactLite.layers.ring == nil and C11.impactLite.layers.marker == nil, "lite has no ring")
	expect(C11.impact.layers.marker.low == "skip", "marker skipped on Low")
	expect(C11.impact.layers.ring.low == nil, "ring never skipped")
end)

test("C11 stars have equal arms: fixed rotation, concentric, inner smaller", function()
	local a, b = C11.impact.layers.starOuter, C11.impact.layers.starInner
	expectEq(a.rotation, 0, "outer point up")
	expectEq(b.rotation, 0, "inner same orientation")
	expect(b.size[2][2] < a.size[2][2], "inner star smaller")
end)

test("C11 ring cap: 6 per second, 3 on Low, window slides", function()
	local gate = C11.newRingGate()
	local n = 0
	for i = 1, 10 do
		if gate(i * 0.05, false) then
			n += 1
		end
	end
	expectEq(n, 6, "cap 6 per second")
	expect(gate(1.5, false), "window slid, ring allowed again")
	local low = C11.newRingGate()
	n = 0
	for i = 1, 10 do
		if low(i * 0.05, true) then
			n += 1
		end
	end
	expectEq(n, 3, "Low halves the cap")
	expectEq(C11.impactPhase(0, false), "impact", "phase picker")
end)

test("C11 is emitter-only with no text layers", function()
	expectEq(#C11.travel.emitters, 3, "glow, core, streak")
	for _, l in C11.travel.emitters do
		expectEq(l.kind, "emitter", "emitter only")
	end
	for _, phase in { C11.launch, C11.impact, C11.merge } do
		for _, l in phase.layers do
			expectEq(l.kind, "emitter", "no mesh or text layers")
		end
	end
end)
