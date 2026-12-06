-- C05 Longshot profile (emitter rework, R-044): schema, timeline order, one-shot length, no text, hue shift.
-- NOT covered (needs a Studio playtest): the look, ring flatness (VelocityPerpendicular), flight pairing, phone read.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live C05 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local C05 = require(game:GetService("ServerStorage").TestSupport.LegacyC05)

local PHASES = { C05.pre, C05.launch, C05.impact }

test("C05 profile: schema valid, ids match", function()
	expectEq(Dice.validate("C05", C05), nil, "valid")
	for _, phase in PHASES do
		expectEq(Loop.validate(phase), nil, "phase valid")
	end
end)

test("C05 timelines ordered, all emitters, each done before 1.2 s, impact flash is 1-3 frames", function()
	for _, phase in PHASES do
		for i = 2, #phase.timeline do
			expect(phase.timeline[i].t >= phase.timeline[i - 1].t, "non-decreasing")
		end
		for _, entry in phase.timeline do
			local layer = phase.layers[entry.layer]
			expect(layer.kind == "emitter", entry.layer .. " is an emitter (R-044)")
			local life = layer.lifetime
			local maxLife = if type(life) == "table" then life[2] else life
			expect(entry.t + maxLife * 1000 < 1200, entry.layer .. " done before 1.2 s")
		end
	end
	expect(C05.impact.layers.core.lifetime <= 0.06, "impact flash 1-3 frames")
end)

test("C05 shows no text (sheet has none; server slow is not displayed)", function()
	for _, phase in PHASES do
		for _, layer in phase.layers do
			expect(layer.kind ~= "text", "no text layer")
		end
	end
end)

test("C05 travel: white core 0.25 inside lime glow 0.5, short faint trail; pre is one marker", function()
	local t = C05.travel
	expectEq(Layers.validateTravel(t), nil, "valid")
	expect(t.core.size == 0.25 and t.glow.size == 0.5, "sheet sizes")
	expect(t.trail ~= nil and t.trail.lifetime <= 0.3, "short smear")
	expectEq(t.speed, 165, "ProjectileFlight.Speed.C05")
	expectEq(#Loop.plan(C05.pre, 0), 1, "one marker")
end)

test("C05 hue shifts over life; transparency ends at 1 with <= 4 keys (A6 checklist 8, 9)", function()
	for _, name in { "glow", "sparks", "ring" } do
		expect(type(C05.impact.layers[name].color) == "table", name .. " colour sequence")
	end
	for _, phase in PHASES do
		for name, layer in phase.layers do
			local tr = layer.transparency
			expectEq(tr[#tr][2], 1, name .. " ends transparent")
			expect(#tr <= 4, name .. " <= 4 keys")
		end
	end
end)

test("C05 Low tier / reduced motion flags set on the optional layers", function()
	expectEq(C05.impact.layers.embers.low, "skip", "embers skipped on Low")
	expectEq(C05.impact.layers.sparks.spark, true, "sparks dropped when reduced")
	expectEq(C05.impact.layers.core.flash, true, "flash kept readable when reduced")
end)
