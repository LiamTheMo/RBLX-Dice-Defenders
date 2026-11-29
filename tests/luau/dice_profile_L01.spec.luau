-- L01 Chrono profile (R-023 server wins): schema, ordered timelines, rift radius from the event, slow label from the
-- server value, held status = server 4 s, no arrow/mesh in one-shots. NOT covered (Studio): the real look, flat ring
-- orientation, status dial over the enemy, label placement, phone and reduced-motion read.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
local L01 = require(Effects.Dice.Profiles.L01)

local PHASES = { launch = L01.launch, impact = L01.impact, proc = L01.proc, status = L01.status, rewind = L01.rewind }

local function maxLife(layer: any): number
	local life = layer.lifetime
	return if type(life) == "table" then life[2] else life
end

test("L01 travel and every phase validate, also for other rift radii", function()
	expectEq(Layers.validateTravel(L01.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	expectEq(Loop.validate(L01.riftPhase(8)), nil, "radius 8")
	expectEq(Loop.validate(L01.riftPhase(24)), nil, "radius 24")
end)

test("L01 timelines ordered; one-shots under 1.2 s; hit diamond 1-3 frames; launch anticipation", function()
	for name, phase in PHASES do
		for i = 2, #phase.timeline do
			expect(phase.timeline[i].t >= phase.timeline[i - 1].t, name .. " non-decreasing")
		end
	end
	for _, phase in { L01.launch, L01.impact, L01.proc, L01.rewind } do
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			if layer.kind == "emitter" then
				expect(e.t + maxLife(layer) * 1000 < 1200, e.layer .. " done before 1.2 s")
			end
		end
	end
	expect(L01.impact.layers.hit.lifetime <= 0.1, "flash 1-3 frames")
	expect(L01.launch.timeline[2].t <= 100, "launch anticipation <= 100 ms")
	expect(L01.impact.layers.grow.lifetime * 1000 + 40 <= 400, "ghost gone near +300 ms")
end)

test("L01 rift ring follows the event radius and lies flat; proc is the default 18", function()
	expectEq(L01.riftPhase(18).layers.ring.size[2][2], 36, "radius 18 = 36 studs across")
	expectEq(L01.riftPhase(6).layers.ring.size[2][2], 12, "radius 6")
	expectEq(L01.proc.layers.ring.size[2][2], 2 * L01.riftRadius, "default proc is the server radius")
	expectEq(L01.proc.layers.ring.orientation, "VelocityPerpendicular", "flat on the ground")
end)

test("L01 slow label comes from the server value (normal 0.60, boss 0.30), never a sheet literal", function()
	expectEq(L01.slowText(0.6), "-60%", "normal")
	expectEq(L01.slowText(0.3), "-30%", "boss")
	expectEq(L01.slowText(nil), nil, "no value, no text")
	expectEq(L01.slowText(0), nil, "no slow, no text")
	expectEq(L01.status.layers.label.format({ slow = 0.45 }), "-45%", "format uses ctx")
	expectEq(L01.status.layers.label.format({}), nil, "no ctx value")
end)

test("L01 status holds the server 4 s; one-shots have no mesh or text", function()
	for name, layer in L01.status.layers do
		if layer.kind == "emitter" then
			expectEq(layer.hold, true, name .. " held")
			expectEq(layer.window[2], 4, name .. " window = server duration")
			expectEq(layer.lockedToPart, true, name .. " rides the enemy")
		end
	end
	for name, phase in { launch = L01.launch, impact = L01.impact, proc = L01.proc, rewind = L01.rewind } do
		for lname, layer in phase.layers do
			expect(layer.kind ~= "mesh" and layer.kind ~= "text", name .. "." .. lname .. " emitter-style, no text")
		end
	end
	expectEq(L01.travel.trail, nil, "streaks are world-space particles")
end)

test("L01 degrade flags; transparency ends at 1 with <= 4 keys", function()
	for name, phase in PHASES do
		for lname, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, name .. "." .. lname .. " ends transparent")
				expect(#tr <= 4, lname .. " <= 4 keys")
			end
		end
	end
	expectEq(L01.impact.layers.hit.flash, true, "hit kept readable")
	expectEq(L01.impact.layers.sparks.spark, true, "sparks dropped when reduced")
	expectEq(L01.impact.layers.smoke.low, "skip", "smoke skipped on Low")
	expectEq(L01.launch.layers.gather.low, "skip", "gather skipped on Low")
end)
