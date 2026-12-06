-- C08 Anvil profile: schema, ordered timelines, badge text from the server value. NOT covered (Studio): the real
-- look, slab stand-in mesh, ring on the ground, badge anchor over Brute/Boss, phone and reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live C08 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local C08 = require(game:GetService("ServerStorage").TestSupport.LegacyC08)

test("C08 profile validates against the framework", function()
	expectEq(Dice.validate("C08", C08), nil, "valid")
	expectEq(Layers.validateTravel(C08.travel), nil, "travel valid")
	expectEq(Loop.validate(C08.proc), nil, "proc valid")
	expectEq(Loop.validate(C08.status), nil, "status valid")
	expectEq(Loop.validate(C08.launch), nil, "launch valid")
	expectEq(Loop.validate(C08.merge), nil, "merge valid")
end)

test("C08 timelines are ordered and impact/proc are over by +800 ms", function()
	for _, phase in { C08.launch, C08.impact, C08.proc, C08.status, C08.merge } do
		local last = 0
		for _, e in phase.timeline do
			expect(e.t >= last, "non-decreasing")
			last = e.t
		end
	end
	expectEq(#Loop.plan(C08.impact, 0), 6, "impact layers live at age 0")
	expectEq(#Loop.plan(C08.proc, 0), 6, "heavy layers live at age 0")
	expectEq(#Loop.plan(C08.impact, 800), 0, "impact over")
	expectEq(#Loop.plan(C08.proc, 800), 0, "heavy over")
end)

test("C08 badge text comes from the server multiplier, never the sheet literal", function()
	expectEq(C08.badgeText(1.6), "x1.6", "class 1")
	expectEq(C08.badgeText(1.62), "x1.62", "class 2")
	expectEq(C08.badgeText(2), "x2", "whole number")
	expectEq(C08.badgeText(1), nil, "no bonus")
	expectEq(C08.badgeText(nil), nil, "not a Brute/Boss")
	expectEq(C08.status.layers.label.format({ vsMult = 1.64 }), "x1.64", "format uses ctx")
	expectEq(C08.status.layers.label.format({}), nil, "no ctx value, no text")
end)

test("C08 heavy hit is bigger than the standard hit; Low tier keeps ring and flash", function()
	local i, p = C08.impact.layers, C08.proc.layers
	expectEq(i.ring.size[3][2], 6, "standard ring 6 studs")
	expectEq(p.ring.size[3][2], 9, "heavy ring 9 studs")
	expect(p.sparks.burst == 2 * i.sparks.burst, "sparks doubled")
	expect(i.ring.low == nil and i.core.low == nil, "ring and flash never skipped")
	expect(i.dust.low == "skip" and i.sparks.low == "halve", "Low-tier variants declared")
end)

test("C08 uses emitters only (plus the status plate), under 1.2 s", function()
	for _, phase in { C08.launch, C08.impact, C08.proc, C08.merge } do
		for _, entry in phase.timeline do
			local layer = phase.layers[entry.layer]
			expectEq(layer.kind, "emitter", "emitter only")
			expect(entry.t + Layers.duration(layer) < 1200, "under 1.2 s")
		end
	end
	expectEq(C08.status.layers.plate.kind, "status", "plate is the one allowed mesh")
	expect(C08.impact.layers.core.lifetime <= 0.1, "flash is 1-3 frames")
end)
