-- C06 Chill profile: schema, ordered timeline, status length from server value. NOT covered (Studio): looks,
-- snowflake anchor above the enemy, camera facing, phone/reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live C06 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local C06 = require(game:GetService("ServerStorage").TestSupport.LegacyC06)

test("C06 profile validates against the framework", function()
	expectEq(Dice.validate("C06", C06), nil, "valid")
end)

test("C06 timelines are ordered and plan to nothing once everything is over", function()
	for _, phase in { C06.launch, C06.impact, C06.status } do
		local last = 0
		for _, e in phase.timeline do
			expect(e.t >= last, "non-decreasing")
			last = e.t
		end
	end
	expectEq(#Loop.plan(C06.impact, 0), 6, "all six layers planned at age 0")
	expectEq(#Loop.plan(C06.impact, 700), 0, "impact is over by 600 ms")
	local ctx = { statusMs = C06.statusMs(1.5) }
	expectEq(#Loop.plan(C06.status, 0, ctx), 1, "status mark at age 0")
	expectEq(#Loop.plan(C06.status, 1400, ctx), 1, "status outlives the impact")
	expectEq(#Loop.plan(C06.status, 5000, ctx), 0, "all over")
end)

test("C06 status duration follows the server value, with the sheet's 1.5 s fallback", function()
	expectEq(C06.statusMs(nil), 1500, "fallback")
	expectEq(C06.statusMs(1.5), 1500, "server 1.5")
	expectEq(C06.statusMs(1), 1000, "follows the server")
	expectEq(C06.statusMs(9), 2000, "clamped to the layer cap")
end)

test("C06 shows no literal numbers: no text layer", function()
	for _, phase in { C06.launch, C06.impact, C06.status } do
		for _, layer in phase.layers do
			expect(layer.kind ~= "text", "no sheet literal text")
		end
	end
end)

test("C06 travel: white core, cyan glow, faint streak; status is an enemy-anchored layer", function()
	local t = C06.travel
	expectEq(Layers.validateTravel(t), nil, "valid")
	expect(t.core.size == 0.25 and t.glow.size == 0.5 and t.trail ~= nil, "sheet core/glow sizes plus streak")
	expectEq(t.speed, 150, "ProjectileFlight.Speed.C06")
	expectEq(Loop.validate(C06.status), nil, "status phase valid")
	expectEq(C06.status.layers.snowflake.kind, "status", "anchored above the enemy")
end)

test("C06 launch and impact are emitter-only, one-shot <= 1.2 s, flash <= 3 frames, glow 300 ms", function()
	for _, phase in { C06.launch, C06.impact } do
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			expectEq(layer.kind, "emitter", e.layer .. " is an emitter")
			local life = layer.lifetime
			local maxLife = if type(life) == "table" then life[2] else life
			expect(e.t + maxLife * 1000 <= 1200, e.layer .. " ends by 1.2 s")
		end
	end
	expect(C06.impact.layers.core.lifetime <= 0.05 + 0.011, "core flash within 3 frames")
	expectEq(C06.impact.layers.glow.lifetime, 0.3, "glow gone at 300 ms")
end)
