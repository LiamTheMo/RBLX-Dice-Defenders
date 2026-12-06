-- R01 Frost profile: schema, ordered timelines, status/freeze lengths from server values. NOT covered (Studio):
-- looks, snowflake anchor, Highlight shell on real enemies, phone/reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live R01 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local R01 = require(game:GetService("ServerStorage").TestSupport.LegacyR01)

test("R01 profile validates against the framework", function()
	expectEq(Dice.validate("R01", R01), nil, "valid")
	expectEq(Layers.validateTravel(R01.travel), nil, "travel valid")
end)

test("R01 timelines are ordered and plan to nothing once over", function()
	for _, phase in { R01.launch, R01.impact, R01.proc, R01.status } do
		local last = 0
		for _, e in phase.timeline do
			expect(e.t >= last, "non-decreasing")
			last = e.t
		end
	end
	expectEq(#Loop.plan(R01.impact, 0), 5, "all impact layers at age 0")
	expectEq(#Loop.plan(R01.impact, 700), 0, "impact over by 700 ms")
	expectEq(#Loop.plan(R01.proc, 0), 5, "all freeze layers at age 0")
	expectEq(#Loop.plan(R01.proc, 1300), 0, "freeze cue over by 1.3 s")
	local ctx = { statusMs = R01.statusMs(2.5) }
	expectEq(#Loop.plan(R01.status, 2400, ctx), 1, "slow mark still up at 2.4 s")
	expectEq(#Loop.plan(R01.status, 5000, ctx), 0, "slow mark gone")
end)

test("R01 durations follow server values with the sheet fallbacks", function()
	expectEq(R01.statusMs(nil), 2500, "slow fallback")
	expectEq(R01.statusMs(1), 1000, "follows SlowUntil")
	expectEq(R01.statusMs(99), 10000, "clamped")
	expectEq(R01.freezeMs(nil), 600, "freeze fallback")
	expectEq(R01.freezeMs(0.4), 400, "follows the server")
	expectEq(R01.freezeMs(9), 2000, "clamped")
end)

test("R01 shows no literal numbers: no text layer", function()
	for _, phase in { R01.launch, R01.impact, R01.proc, R01.status } do
		for _, layer in phase.layers do
			expect(layer.kind ~= "text", "no sheet literal text")
		end
	end
end)

test("R01 one-shots are emitter/highlight only, end by 1.2 s; flash within 3 frames; glow 300 ms", function()
	for _, phase in { R01.launch, R01.impact, R01.proc } do
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			expect(layer.kind == "emitter" or layer.kind == "highlight", e.layer .. " no mesh")
			local life = if layer.kind == "highlight"
				then layer.dur / 1000
				else (if type(layer.lifetime) == "table" then layer.lifetime[2] else layer.lifetime)
			expect(e.t + life * 1000 <= 1200, e.layer .. " ends by 1.2 s")
		end
	end
	expect(R01.impact.layers.core.lifetime <= 0.05 + 0.011, "core flash within 3 frames")
	expectEq(R01.impact.layers.glow.lifetime, 0.3, "glow gone at 300 ms")
	expectEq(R01.proc.layers.shell.dur, 600, "shell lasts the 0.6 s freeze")
	expectEq(R01.status.layers.snowflake.kind, "status", "slow mark anchored on the enemy")
end)
