-- C07 Spark profile: schema, ordered timelines, chain cue keys on ctx fields, no literal text. NOT covered
-- (Studio): glow look, arc shape/placement, second-enemy hit, phone and reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live C07 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local C07 = require(game:GetService("ServerStorage").TestSupport.LegacyC07)

test("C07 profile validates against the framework", function()
	expectEq(Dice.validate("C07", C07), nil, "valid")
end)

test("C07 timelines are ordered and plan to nothing once over", function()
	for _, phase in { C07.launch, C07.impact, C07.proc } do
		local last = 0
		for _, e in phase.timeline do
			expect(e.t >= last, "non-decreasing")
			last = e.t
		end
	end
	expectEq(#Loop.plan(C07.impact, 0), 4, "all four layers at age 0 (starts are waits, not skips)")
	expectEq(#Loop.plan(C07.impact, 200), 3, "glow, halo and sparks still live at +200 (core over)")
	expectEq(#Loop.plan(C07.impact, 400), 0, "over by 330 ms")
	expectEq(#Loop.plan(C07.proc, 0), 2, "arc + fork sparks at age 0")
	expectEq(#Loop.plan(C07.proc, 200), 0, "arc gone")
end)

test("C07 chain cue keys on the server boosted flag and a second target", function()
	expect(not C07.chainWanted({ boosted = true }), "no chainTo, no arc")
	expect(not C07.chainWanted({ chainTo = {} }), "not boosted, no arc")
	expect(C07.chainWanted({ boosted = true, chainTo = {} }), "boosted with a target")
	local extra = C07.extraHitCtx({ dieSize = 4, ageMs = 0, boosted = true }, "cf")
	expectEq(extra.cf, "cf", "second enemy position")
	expect(math.abs(extra.dieSize - 2.4) < 1e-6, "60% size")
end)

test("C07 shows no literal numbers and has a valid travel", function()
	for _, phase in { C07.launch, C07.impact, C07.proc } do
		for _, layer in phase.layers do
			expect(layer.kind ~= "text", "no sheet literal text")
		end
	end
	for _, phase in { C07.launch, C07.impact } do
		for _, layer in phase.layers do
			expectEq(layer.kind, "emitter", "impact/launch are emitter-only (R-044)")
		end
	end
	expectEq(Layers.validateTravel(C07.travel), nil, "travel valid")
	expectEq(C07.travel.speed, 160, "ProjectileFlight.Speed.C07")
end)
