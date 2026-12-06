-- L11 Vault profile: schema, ordered timelines, texts from server values (never +5% / -15% literals), 3-spoke wheel,
-- no mesh layers, no hit ring, degrade flags. NOT covered (Studio): look, wheel read, bright ground.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live L11 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local L11 = require(game:GetService("ServerStorage").TestSupport.LegacyL11)

local PHASES = {
	launch = L11.launch,
	impact = L11.impact,
	proc = L11.proc,
	status = L11.status,
	tag = L11.tag,
	merge = L11.merge,
	accent = L11.accent,
}

test("L11 schema valid", function()
	expectEq(Layers.validateTravel(L11.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	expectEq(Dice.validate("L11", L11 :: any), nil, "profile")
end)

test("L11 timelines ordered and short", function()
	for name, phase in PHASES do
		local held = name == "status" or name == "accent"
		local limit = if name == "merge" then 1800 elseif held then 12500 else 1200
		for i, e in phase.timeline do
			expect(i == 1 or e.t >= phase.timeline[i - 1].t, name .. " non-decreasing")
			expect(e.t + Layers.duration(phase.layers[e.layer]) <= limit, name .. "." .. e.layer .. " ends in time")
			expect(phase.layers[e.layer].kind ~= "mesh", name .. "." .. e.layer .. " not a mesh")
		end
	end
	expect(L11.launch.timeline[2].t <= 100, "anticipation <= 100 ms")
	expect(L11.impact.layers.flash.lifetime <= 0.1, "flash 1-3 frames")
	expect(L11.merge.timeline[#L11.merge.timeline].t <= 200, "merge flash early")
end)

test("L11 texts come from server values", function()
	expectEq(L11.proc.layers.label.format({ paid = 3 }), "+3", "server Va")
	expectEq(L11.proc.layers.label.format({ paid = 17 }), "+17", "any server value")
	expectEq(L11.proc.layers.label.format({}), nil, "no payout, no label")
	expectEq(L11.interestText(0), nil, "zero")
	expectEq(L11.tag.layers.label.format({ discount = 0.15 }), "-15%", "server discount")
	expectEq(L11.tag.layers.label.format({ discount = 0.2 }), "-20%", "tracks the server")
	expectEq(L11.tag.layers.label.format({}), nil, "no discount, no label")
	expectEq(L11.discountText(0), nil, "zero discount")
end)

test("L11 wheel has exactly 3 spokes, unequal, never a 4-fold cross", function()
	local arms, dirs, speeds = 0, {}, {}
	for name, layer in L11.accent.layers do
		if name:match("^arm") then
			arms += 1
			expect(dirs[layer.emissionDirection] == nil, name .. " own direction")
			dirs[layer.emissionDirection] = true
			expect(speeds[layer.speed] == nil, name .. " own length")
			speeds[layer.speed] = true
		end
	end
	expectEq(arms, 3, "three spokes")
	expect(dirs.Front and dirs.Left and dirs.Right and not dirs.Back, "T junction, no 4th arm")
end)

test("L11 hit has no ground ring; degrade flags; transparency ends at 1", function()
	for name, layer in L11.impact.layers do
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
	for _, phase in { L11.status, L11.accent } do
		for name, layer in phase.layers do
			expectEq(layer.hold, true, name .. " held")
		end
	end
	expectEq(L11.merge.layers.coins.burst, 8, "8 merge coins")
	expectEq(L11.impact.layers.smoke.low, "skip", "smoke skipped on Low")
	expectEq(L11.impact.layers.flash.flash, true, "flash kept readable")
	expectEq(L11.BUFF_PERIOD_S, 2.0, "buff period stated")
end)
