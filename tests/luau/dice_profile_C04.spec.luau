-- C04 Twinshot profile (stage P, R-044 emitter style). NOT covered here (needs a Studio playtest): the real
-- glow/spark look, violet colour read at 844x390 and on a bright tile, two hits at distinct targets, inward
-- gather motes (negative Speed), phone and reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
local FxCore = require(Effects.FxCore)
-- The live C04 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local C04 = require(game:GetService("ServerStorage").TestSupport.LegacyC04)

test("C04 schema valid and ordered", function()
	expectEq(Dice.validate("C04", C04), nil, "valid")
	for _, name in { "launch", "impact" } do
		local phase = (C04 :: any)[name]
		expectEq(Loop.validate(phase), nil, name)
		local last = 0
		for _, e in phase.timeline do
			expect(e.t >= last, name .. " ordered")
			last = e.t
		end
	end
end)

test("C04 is emitter-only apart from travel; transparency ends at 1", function()
	for _, phase in { C04.launch, C04.impact } do
		for name, layer in phase.layers do
			expectEq(layer.kind, "emitter", name .. " is an emitter")
			expectEq(Layers.validate(layer), nil, name)
			local tr = layer.transparency
			expectEq(tr[#tr][2], 1, name .. " fades to clear")
			expect(#tr <= 4 and #layer.size <= 4, name .. " keypoints")
		end
	end
end)

test("C04 timing: impact flash short, one-shot well under 1.2 s", function()
	expect(C04.impact.layers.core.lifetime <= 0.1, "flash 1-3 frames")
	for _, phase in { C04.launch, C04.impact } do
		for _, entry in phase.timeline do
			expect(Layers.duration(phase.layers[entry.layer]) + entry.t <= 1200, "end <= 1.2 s")
		end
	end
	expectEq(#Loop.plan(C04.impact, 0), 5, "five layers at age 0")
	expectEq(#Loop.plan(C04.impact, 1000), 0, "all over")
end)

test("C04 degrades: spark layers dropped when reduced, Low drops extras, flash layers flagged", function()
	local I = C04.impact.layers
	expectEq(FxCore.scaleCount("Low", true, I.sparks, 8), 0, "sparks off when reduced")
	expectEq(FxCore.scaleCount("Low", false, I.smoke, 3), 0, "smoke off on Low")
	expectEq(FxCore.scaleCount("Low", false, I.sparks, 8), 4, "sparks halve on Low")
	expectEq(FxCore.scaleCount("Low", true, I.core, 1), 1, "core flash always survives")
	expect(I.core.flash and I.halo.flash, "flash flags")
	expect(C04.launch.layers.gather.spark and C04.launch.layers.sparks.spark, "launch spark flags")
end)

test("C04 shows no text (nothing numeric on the sheet)", function()
	for _, phase in { C04.launch, C04.impact } do
		for name, layer in phase.layers do
			expect(layer.kind ~= "text", name .. " is not text")
		end
	end
end)

test("C04 travel: one tiny ivory orb, fades in, speed matches the server table, extras droppable on Low", function()
	local t = C04.travel
	expectEq(Layers.validateTravel(t), nil, "valid")
	expectEq(t.core.size, 0.45, "sheet core size")
	expect(t.fadeIn ~= nil, "fades in at the die")
	expectEq(t.speed, 155, "ProjectileFlight.Speed.C04")
	expect(t.trail.lifetime < 0.6, "tail shorter than the smear limit")
	expect(not Layers.allowed("Low", false, t.trail) and not Layers.allowed("Low", false, t.glow), "Low drops both")
end)
