-- S01 Wyvern profile: schema, ordered timelines, emitter-only, texts from server values, growth stages, uneven merge rays.
-- NOT covered (needs a Studio playtest): flame look and colour on the lane, stretched-streak (squash + velocity
-- inheritance) read on the projectile, lane carpet coverage per segment, bright-ground read, phone and reduced-motion
-- appearance, and the Wyrmfire tick / burn end (needs the additive server record Wf, fw_requests.md S01).

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live S01 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local S01 = require(game:GetService("ServerStorage").TestSupport.LegacyS01)

local PHASES = {
	launch = S01.launch,
	impact = S01.impact,
	pierce = S01.pierce,
	pre = S01.pre,
	proc = S01.proc,
	status = S01.status,
	burnEnd = S01.burnEnd,
	merge = S01.merge,
}

test("S01 schema valid (phases, travel, lane for every duration)", function()
	expectEq(Dice.validate("S01", S01), nil, "valid profile")
	expectEq(Layers.validateTravel(S01.travel), nil, "travel valid")
	for _, flight in { 0.1, 0.3, 0.8 } do
		expectEq(Layers.validateTravel(S01.travelFor(flight)), nil, "travel for flight " .. flight)
	end
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	for _, dur in { 0.5, 6, 99 } do
		expectEq(Loop.validate(S01.lanePhase(dur)), nil, "lane " .. dur)
	end
end)

test("S01 emitter-only; one-shots <= 1.2 s; merge <= 1.8 s; ordered", function()
	for name, phase in PHASES do
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			expect(layer.kind ~= "mesh" and layer.kind ~= "status", name .. "." .. e.layer .. " is not a mesh layer")
			local limit = if name == "merge" then 1800 else 1200
			expect(
				name == "status" or (e.t >= 0 and e.t + Layers.duration(layer) <= limit),
				name .. "." .. e.layer .. " ends in time"
			)
		end
	end
	expect(S01.merge.layers.disc.lifetime + 0.05 <= 0.7, "merge reads inside 700 ms")
end)

test("S01 travel: three growth stages overlap and cover the whole flight", function()
	for _, f in { 0.15, 0.3, 0.6 } do
		local e = S01.travelFor(f).emitters
		local dart, mid, long = e[1].window, e[2].window, e[3].window
		expectEq(dart[1], 0, "dart starts with the shot")
		expect(mid[1] < dart[2] and long[1] < mid[2], "stages overlap, no pop")
		expect(math.abs(long[2] - f) < 1e-9, "long flame lasts to the impact")
		expect(e[4].window[2] == f and e[5].window[2] == f, "embers and glow run the whole flight")
	end
	expect(S01.travel.emitters[3].size[2][2] > S01.travel.emitters[1].size[1][2], "long flame is longer than the dart")
	expectEq(S01.travel.emitters[1].texture, "flare", "dart is an emitter streak, not a mesh")
end)

test("S01 impact: flash brightest and first; ~10 spikes; gone by 300 ms; pierce is the smaller echo", function()
	local L = S01.impact.layers
	expect(L.flash.lifetime <= 0.12 and L.flash.transparency[1][2] == 0, "flash opaque on frame one")
	expectEq(L.spikes.burst, 10, "10 flame spikes")
	expect(
		L.spikes.lifetime[2] <= 0.3 and L.flash.lifetime < L.glow.lifetime,
		"flash is the shortest, spikes gone by 300 ms"
	)
	expectEq(S01.pierce.layers.spikes.burst, 8, "pierce hit has fewer spikes")
	expect(S01.pierce.layers.flash.size[2][2] < L.flash.size[2][2], "pierce hit is smaller than the target hit")
	for _, e in S01.pierce.timeline do
		expect(e.layer ~= "hit" and e.layer ~= "smoke", "pierce hit skips highlight and smoke")
	end
end)

test("S01 pierce count and timing follow the server value", function()
	expectEq(S01.pierceCount(3), 3, "base pierce")
	expectEq(S01.pierceCount(4), 4, "class 13")
	expectEq(S01.pierceCount(5), 5, "class 15")
	expectEq(S01.pierceCount(9), 5, "capped at the class ceiling")
	expectEq(S01.pierceCount(nil), 0, "no value, no pierce")
	expectEq(S01.pierceDelayMs(1), 80, "first pierce at +80 ms")
	expectEq(S01.pierceDelayMs(3), 240, "k * 80 ms")
end)

test("S01 Wyrmfire label uses server values; lane segments and burn end", function()
	expectEq(S01.burnText(0.004), "-0.4%/s", "base burn")
	expectEq(S01.burnText(0.0045), "-0.45%/s", "class ramp")
	expectEq(S01.burnText(nil), nil, "no value, no label")
	expectEq(S01.burnText(0), nil, "zero burns nothing")
	expectEq(S01.proc.layers.label.format({ pct = 0.005 }), "-0.5%/s", "label uses ctx.pct")
	expectEq(S01.proc.layers.label.format({}), nil, "no ctx value, no label")
	expectEq(S01.laneSegments(100, false), S01.MAX_SEGMENTS, "capped")
	expectEq(S01.laneSegments(0, false), 1, "at least one")
	expectEq(S01.laneSegments(100, true), 3, "Low halves, rounded up")
	for _, layer in S01.lanePhase(6).layers do
		expect(layer.hold == true and layer.window[2] == 6, "lane layers are hold with the server duration window")
	end
	expectEq(S01.lanePhase(6).layers.flame.window[2], 6, "window = server duration")
	expectEq(S01.lanePhase(99).layers.flame.window[2], 10, "clamped to the hold safety stop")
	for _, e in S01.burnEnd.timeline do
		expect(Layers.duration(S01.burnEnd.layers[e.layer]) <= 300, "burn end fades within 300 ms")
	end
end)

test("S01 merge rays are uneven, never 12 equal spokes; no symbols", function()
	local rays = S01.merge.layers.rays
	expectEq(rays.burst, 9, "9 rays")
	expect(rays.burst ~= 12, "not the 12-spoke sun wheel")
	expect(rays.speed[1] < rays.speed[2], "ray lengths vary")
	expect(rays.lifetime[1] < rays.lifetime[2], "ray lives vary")
	expectEq(rays.spread, 180, "random angles, no fixed spokes")
end)

test("S01 Low / reduced-motion flags and curves", function()
	expectEq(S01.launch.layers.gather.low, "skip", "gather skipped on Low")
	expectEq(S01.impact.layers.smoke.low, "skip", "smoke skipped on Low")
	expectEq(S01.impact.layers.spikes.spark, true, "spikes dropped when reduced")
	expectEq(S01.proc.layers.disc.flash, true, "flash kept >= 0.4 when reduced")
	local all = {}
	for _, phase in PHASES do
		for name, layer in phase.layers do
			all[name .. tostring(layer)] = layer
		end
	end
	for _, layer in S01.travel.emitters do
		all[tostring(layer)] = layer
	end
	for _, layer in all do
		if layer.kind == "emitter" then
			local tr = layer.transparency
			expectEq(tr[#tr][2], 1, layer.texture .. " transparency ends at 1")
			expect(#tr <= 4 and #layer.size <= 4, layer.texture .. " <= 4 keypoints")
			expect((layer.burst or 0) <= 40 and (layer.rate or 0) <= 100, layer.texture .. " within caps")
		end
	end
end)
