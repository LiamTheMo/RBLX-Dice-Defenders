-- E03 Gravity profile: schema, ordered timelines, 1.2 s smooth-spiral pull, no shards/text/4-arm arrangement, boss
-- badge, Low flags. NOT covered (Studio): spiral mesh turn count and smoothness, ring flatness, badge offset on a real
-- boss, phone and reduced-motion read.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live E03 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local E03 = require(game:GetService("ServerStorage").TestSupport.LegacyE03)

local PHASES = { launch = E03.launch, impact = E03.impact, proc = E03.proc, status = E03.status }

test("E03 schema valid (every phase and travel)", function()
	expectEq(Dice.validate("E03", E03), nil, "valid profile")
	expectEq(Layers.validateTravel(E03.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
end)

test("E03 timelines ordered; hit gone by +300 ms; pull lasts the 1.2 s client window", function()
	for name, phase in PHASES do
		for i = 2, #phase.timeline do
			expect(phase.timeline[i].t >= phase.timeline[i - 1].t, name .. " non-decreasing")
		end
	end
	for _, e in E03.impact.timeline do
		local layer = E03.impact.layers[e.layer]
		if layer.kind == "emitter" then
			expect(e.t + layer.lifetime * 1000 <= 300, e.layer .. " gone by +300 ms")
		end
	end
	expectEq(E03.proc.layers.vortex.dur, E03.pullFxMs, "vortex = PULL_FX 1.2 s")
	expectEq(E03.pullFxMs, 1200, "pull window")
	expect(E03.impact.layers.core.lifetime <= 0.1, "flash 1-3 frames")
	expect(E03.launch.timeline[2].t <= 100, "launch anticipation <= 100 ms")
end)

test("E03 pull is one smooth spiral: single rotation sign, no 4-way burst, no shards, no text", function()
	expect(E03.proc.layers.turn.rotSpeed > 0, "one turning direction")
	expectEq(E03.proc.layers.turn.burst, 1, "one ring, not arms")
	expectEq(E03.proc.layers.vortex.mesh, "Gravity_Vortex", "continuous spiral mesh")
	for name, phase in PHASES do
		for lname, layer in phase.layers do
			expect(layer.kind ~= "text", name .. "." .. lname .. " no text")
			expect(layer.burst ~= 4, lname .. " no 4-burst")
			expect(layer.mesh ~= "Fx_Diamond", lname .. " no hit shards")
			expect(layer.mesh ~= "Fx_Star4", lname .. " no 4-point star")
		end
	end
end)

test("E03 boss status is a stopwatch badge for the server slow window", function()
	expectEq(E03.status.layers.face.mesh, "Chrono_Ring", "clock face")
	expectEq(E03.status.layers.streaks.window[2] * 1000, E03.bossSlowMs, "streaks = bossSlowFor 1.5 s")
	expectEq(E03.bossSlowMs, 1500, "server slow")
end)

test("E03 transparency ends at 1 (<= 4 keys); Low and reduced-motion flags", function()
	for _, phase in PHASES do
		for lname, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, lname .. " ends transparent")
				expect(#tr <= 4, lname .. " <= 4 keys")
			end
		end
	end
	expectEq(E03.impact.layers.core.flash, true, "core flash kept readable")
	expectEq(E03.proc.layers.motes.spark, true, "motes dropped when reduced")
	expectEq(E03.launch.layers.gather.low, "skip", "gather skipped on Low")
	expectEq(E03.impact.layers.glow.low, "skip", "glow skipped on Low")
end)
