-- E13 Mint profile: schema, ordered timelines, server period and Mp text (never a sheet literal), no ground ring on hit,
-- no mesh layers. NOT covered (Studio): look, ring read on the top face.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live E13 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local E13 = require(game:GetService("ServerStorage").TestSupport.LegacyE13)

local PHASES = { launch = E13.launch, impact = E13.impact, proc = E13.proc, status = E13.status, merge = E13.merge }

test("E13 schema valid", function()
	expectEq(Layers.validateTravel(E13.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	for _, class in { 0, 11, 15 } do
		expectEq(Loop.validate(E13.statusPhase(E13.periodSeconds(class))), nil, "status " .. class)
	end
	expectEq(Dice.validate("E13", E13 :: any), nil, "profile")
end)

test("E13 timelines ordered and short", function()
	for name, phase in PHASES do
		-- status: hold safety stop (10 s) + lifetime + offset
		local limit = if name == "merge" then 1800 elseif name == "status" then 11000 else 1200
		for i, e in phase.timeline do
			expect(i == 1 or e.t >= phase.timeline[i - 1].t, name .. " non-decreasing")
			expect(e.t + Layers.duration(phase.layers[e.layer]) <= limit, name .. "." .. e.layer .. " ends in time")
			expect(phase.layers[e.layer].kind ~= "mesh", name .. "." .. e.layer .. " not a mesh")
		end
	end
	expect(E13.launch.timeline[2].t <= 100, "anticipation <= 100 ms")
	expect(E13.impact.layers.flash.lifetime <= 0.1, "flash 1-3 frames")
end)

test("E13 period comes from the server class steps", function()
	expectEq(E13.periodSeconds(0), 10, "base")
	expectEq(E13.periodSeconds(10), 10, "class 10")
	expectEq(E13.periodSeconds(11), 9, "class 11")
	expectEq(E13.periodSeconds(14), 9, "class 14")
	expectEq(E13.periodSeconds(15), 8, "class 15")
	local fill = E13.statusPhase(8).layers.fill
	expectEq(fill.window[2], 8, "fill window = period")
	expectEq(fill.tween.Rate[2][1], 8, "tween ends at period")
end)

test("E13 +MP text uses the server Mp", function()
	local fmt = E13.proc.layers.label.format
	expectEq(fmt({ mp = 10 }), "+10 MP", "marker Mp")
	expectEq(fmt({ mp = 14 }), "+14 MP", "any server value")
	expectEq(fmt({}), nil, "no Mp, no label")
	expectEq(E13.mpText(0), nil, "zero")
end)

test("E13 hit has no ground ring; degrade flags; transparency ends at 1", function()
	for name, layer in E13.impact.layers do
		expect(layer.orientation ~= "VelocityPerpendicular", name .. " not flat")
		expect(layer.texture ~= "shockwave" and layer.texture ~= "vortex", name .. " not a ring")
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
	for name, layer in E13.status.layers do
		expectEq(layer.hold, true, name .. " held")
	end
	expectEq(E13.impact.layers.smoke.low, "skip", "smoke skipped on Low")
	expectEq(E13.impact.layers.flash.flash, true, "flash kept readable")
end)
