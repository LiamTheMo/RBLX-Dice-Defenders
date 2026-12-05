-- E12 Tether profile: schema, ordered timelines, ms constants, server-share text (never a literal 30%), 2-member
-- sets, no ground ring on hit, no mesh layers. NOT covered (Studio): look, chevron direction, ring above stem, hex read.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live E12 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local E12 = require(game:GetService("ServerStorage").TestSupport.LegacyE12)

local PHASES = {
	launch = E12.launch,
	impact = E12.impact,
	status = E12.status,
	form = E12.form,
	pulse = E12.pulse,
	fade = E12.fade,
	merge = E12.merge,
}

test("E12 schema valid", function()
	expectEq(Layers.validateTravel(E12.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	expectEq(Dice.validate("E12", E12 :: any), nil, "profile")
end)

test("E12 timelines ordered and short; brief timings", function()
	expectEq(E12.FORM_MS, 200, "form")
	expectEq(E12.PULSE_MS, 120, "pulse")
	expectEq(E12.FADE_MS, 200, "fade")
	expectEq(E12.REPICK_MS, 200, "repick")
	for name, phase in PHASES do
		local limit = if name == "merge" then 1800 elseif name == "form" or name == "status" then 11000 else 1200
		for i, e in phase.timeline do
			expect(i == 1 or e.t >= phase.timeline[i - 1].t, name .. " non-decreasing")
			expect(e.t + Layers.duration(phase.layers[e.layer]) <= limit, name .. "." .. e.layer .. " ends in time")
			expect(phase.layers[e.layer].kind ~= "mesh", name .. "." .. e.layer .. " not a mesh")
		end
	end
	expect(E12.pulse.layers.swell.dur == 120 and E12.fade.layers.dashes.dur == 200, "pulse/fade beams")
	expectEq(E12.form.layers.core.width[2][1], 200, "thread forms in 200 ms")
	expect(E12.impact.layers.flash.lifetime <= 0.1, "flash 1-3 frames")
	expect(E12.launch.timeline[2].t <= 100, "anticipation <= 100 ms")
end)

test("E12 hit has no ground ring", function()
	for name, layer in E12.impact.layers do
		expect(layer.orientation ~= "VelocityPerpendicular", name .. " not flat")
		expect(layer.texture ~= "shockwave" and layer.texture ~= "vortex", name .. " not a ring")
	end
end)

test("E12 pulse text comes from the server share, halved on Brutes, nothing for Bosses", function()
	expectEq(E12.shareFraction(0.30, 0, false), 0.30, "class 0")
	expect(math.abs(E12.shareFraction(0.30, 4, false) - 0.34) < 1e-9, "class 4")
	expect(math.abs(E12.shareFraction(0.30, 4, true) - 0.17) < 1e-9, "brute half")
	local fmt = E12.pulse.layers.label.format
	expectEq(fmt({ share = 0.34 }), "34%", "ctx.share")
	expectEq(fmt({ share = 0.17 }), "17%", "brute")
	expectEq(fmt({ share = 0.5 }), "50%", "any server value")
	expectEq(fmt({}), nil, "no share, no label")
	expectEq(E12.pulseText(0), nil, "zero share")
	expect(E12.shouldPulse(0.3, false) and not E12.shouldPulse(0.3, true) and not E12.shouldPulse(nil, false), "gate")
end)

test("E12 sets of 2 draw one thread, 3 draw a triangle", function()
	expectEq(#E12.edges(2), 1, "single thread")
	expectEq(#E12.edges(3), 3, "triangle")
	expectEq(#E12.edges(1), 0, "no set")
end)

test("E12 marks are hold layers; degrade flags; transparency ends at 1", function()
	for name, layer in E12.status.layers do
		expectEq(layer.hold, true, name .. " held")
		expectEq(layer.lockedToPart, true, name .. " rides the enemy")
	end
	for pname, phase in PHASES do
		for lname, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, pname .. "." .. lname .. " ends transparent")
				expect(#tr <= 4, pname .. "." .. lname .. " <= 4 keys")
			end
		end
	end
	expectEq(E12.impact.layers.smoke.low, "skip", "smoke skipped on Low")
	expectEq(E12.form.layers.bloom.low, "skip", "bloom skipped on Low")
	expectEq(E12.impact.layers.flash.flash, true, "flash kept readable")
end)
