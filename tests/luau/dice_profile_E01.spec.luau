-- E01 Emberstorm profile: schema, ordered timelines, ms budgets, no trail, 5-arm swirl, detonation radius from the
-- event, burn hold layers, no literal texts. NOT covered (Studio): the real look, flat ring and Disc outward
-- orientation, burn flame riding the enemy, phone and reduced-motion read.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live E01 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local E01 = require(game:GetService("ServerStorage").TestSupport.LegacyE01)

local PHASES = { launch = E01.launch, impact = E01.impact, proc = E01.proc, status = E01.status }

local function maxLife(layer: any): number
	local life = layer.lifetime
	return if type(life) == "table" then life[2] else life
end

test("E01 travel and every phase validate, also for other detonation radii", function()
	expectEq(Layers.validateTravel(E01.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	expectEq(Loop.validate(E01.detonationPhase(6)), nil, "radius 6")
	expectEq(Loop.validate(E01.detonationPhase(14)), nil, "radius 14")
end)

test("E01 timelines ordered; one-shots under 1.2 s; hit star 1-3 frames", function()
	for name, phase in PHASES do
		for i = 2, #phase.timeline do
			expect(phase.timeline[i].t >= phase.timeline[i - 1].t, name .. " non-decreasing")
		end
	end
	for _, phase in { E01.launch, E01.impact, E01.proc } do
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			if layer.kind == "emitter" then
				expect(e.t + maxLife(layer) * 1000 < 1200, e.layer .. " done before 1.2 s")
			end
		end
	end
	expect(E01.impact.layers.star.lifetime <= 0.1, "flash 1-3 frames")
	expect(E01.launch.timeline[2].t <= 100, "launch anticipation <= 100 ms")
end)

test("E01 has no trail and no mesh layers; swirl is 5 same-way puffs", function()
	expectEq(E01.travel.trail, nil, "sheet: no trail object")
	for name, phase in PHASES do
		for lname, layer in phase.layers do
			expect(layer.kind ~= "mesh", name .. "." .. lname .. " not a mesh")
			expect(layer.burst ~= 4 or layer.texture ~= "fire", lname .. " no 4-burst fire swirl")
		end
	end
	local swirl = E01.launch.layers.swirl
	expectEq(swirl.burst, 5, "5 arms")
	expect(swirl.rotSpeed[1] > 0 and swirl.rotSpeed[2] > 0, "all curl one way")
	expectEq(swirl.rotation[2] - swirl.rotation[1], 360, "random start, no fixed 4-hook")
end)

test("E01 detonation ring follows the event radius and lies flat", function()
	expectEq(E01.detonationPhase(10).layers.ring.size[2][2], 20, "radius 10 = 20 studs across")
	expectEq(E01.detonationPhase(6).layers.ring.size[2][2], 12, "radius 6")
	expectEq(E01.proc.layers.ring.size[3][2], 20, "default proc is radius 10")
	expectEq(E01.proc.layers.ring.orientation, "VelocityPerpendicular", "flat on the ground")
end)

test("E01 burn is a hold status over the server 3 s, cancelled by the caller", function()
	for name, layer in E01.status.layers do
		expectEq(layer.hold, true, name .. " held")
		expectEq(layer.window[2], 3, name .. " window = server burn 3 s")
		expectEq(layer.lockedToPart, true, name .. " rides the enemy")
	end
end)

test("E01 has no literal text; degrade flags; transparency ends at 1 with <= 4 keys", function()
	for _, phase in PHASES do
		for lname, layer in phase.layers do
			expect(layer.kind ~= "text", lname .. " no text layer")
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, lname .. " ends transparent")
				expect(#tr <= 4, lname .. " <= 4 keys")
			end
		end
	end
	expectEq(E01.impact.layers.star.flash, true, "star kept readable")
	expectEq(E01.impact.layers.spikes.spark, true, "spikes dropped when reduced")
	expectEq(E01.impact.layers.smoke.low, "skip", "smoke skipped on Low")
	expectEq(E01.launch.layers.gather.low, "skip", "gather skipped on Low")
end)
