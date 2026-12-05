-- M01 Astral profile: schema, ordered timelines, emitter-only, crit label from the server Damage (never a literal 10x).
-- NOT covered (Studio): the real star/glow look, ray spread, label placement, phone and reduced-motion read.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live M01 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local M01 = require(game:GetService("ServerStorage").TestSupport.LegacyM01)

local PHASES = { launch = M01.launch, impact = M01.impact, crit = M01.crit }

local function maxLife(layer: any): number
	local life = layer.lifetime
	return if type(life) == "table" then life[2] else life
end

test("M01 travel and every phase validate", function()
	expectEq(Layers.validateTravel(M01.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
end)

test("M01 timelines ordered; one-shots under 1.2 s; hit 1-3 frames; ghost gone near +300 ms", function()
	for name, phase in PHASES do
		for i = 2, #phase.timeline do
			expect(phase.timeline[i].t >= phase.timeline[i - 1].t, name .. " non-decreasing")
		end
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			if layer.kind == "emitter" then
				expect(e.t + maxLife(layer) * 1000 < 1200, e.layer .. " done before 1.2 s")
			end
		end
	end
	expect(M01.impact.layers.hit.lifetime <= 0.1, "flash 1-3 frames")
	expect(M01.launch.timeline[2].t <= 100, "launch anticipation <= 100 ms")
	expect(M01.impact.layers.grow.lifetime * 1000 + 40 <= 400, "ghost gone near +300 ms")
end)

test("M01 is emitter-only (no mesh/beam/trail), old parts stay dropped, crit has >= 8 rays", function()
	for name, phase in PHASES do
		for lname, layer in phase.layers do
			expect(layer.kind ~= "mesh" and layer.kind ~= "beam" and layer.kind ~= "trail", name .. "." .. lname)
		end
	end
	expectEq(M01.travel.trail, nil, "no Trail object")
	expectEq(M01.travel.glow, nil, "no glow mesh")
	for _, old in { "ring", "ringRim", "constellation", "rayCrown", "orbit" } do
		for _, phase in PHASES do
			expectEq(phase.layers[old], nil, old .. " dropped")
		end
	end
	expect(M01.crit.layers.rays.burst >= 8, ">= 8 rays")
end)

test("M01 crit label comes from the server Damage, never a sheet literal", function()
	expectEq(M01.damageText(1234), "1,234", "thousands")
	expectEq(M01.damageText(130.4), "130", "rounds")
	expectEq(M01.damageText(nil), nil, "no value, no text")
	expectEq(M01.damageText(0), nil, "no damage, no text")
	expectEq(M01.crit.layers.label.format({ damage = 20250 }), "20,250", "format uses ctx")
	expectEq(M01.crit.layers.label.format({}), nil, "no ctx value")
	expectEq(M01.impact.layers.label, nil, "normal hit has no label")
end)

test("M01 degrade flags; transparency ends at 1 with <= 4 keys", function()
	for name, phase in PHASES do
		for lname, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, name .. "." .. lname .. " ends transparent")
				expect(#tr <= 4, lname .. " <= 4 keys")
			end
		end
	end
	expectEq(M01.impact.layers.hit.flash, true, "hit kept readable")
	expectEq(M01.crit.layers.rays.spark, true, "rays dropped when reduced")
	expectEq(M01.impact.layers.smoke.low, "skip", "smoke skipped on Low")
	expectEq(M01.launch.layers.gather.low, "skip", "gather skipped on Low")
end)
