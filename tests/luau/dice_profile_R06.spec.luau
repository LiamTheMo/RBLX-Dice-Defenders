-- R06 Hex profile: schema, ordered timelines, stack-count marks from server values, soft merge flare, plain tick dots.
-- NOT covered (Studio): ring/dot look, circle stand-in vs hexagon, mark offsets on real enemies, phone appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live R06 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local R06 = require(game:GetService("ServerStorage").TestSupport.LegacyR06)

local PHASES = { launch = R06.launch, impact = R06.impact, status = R06.status, merge = R06.merge }

test("R06 schema valid (every phase, every stack/boss variant, travel)", function()
	expectEq(Dice.validate("R06", R06), nil, "valid profile")
	expectEq(Layers.validateTravel(R06.travel), nil, "travel valid")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	for n = 1, 3 do
		for _, boss in { false, true } do
			expectEq(Loop.validate(R06.statusFor(n, boss)), nil, "status " .. n)
		end
	end
end)

test("R06 timelines ordered; one-shots end by 1.2 s (merge 1.8 s); no text layer", function()
	for name, phase in PHASES do
		local last = 0
		for _, e in phase.timeline do
			expect(e.t >= last, name .. " non-decreasing")
			last = e.t
			local layer = phase.layers[e.layer]
			expect(layer.kind ~= "text", "no sheet literal text")
			if name ~= "status" then
				expect(
					e.t + Layers.duration(layer) <= (if name == "merge" then 1800 else 1200),
					e.layer .. " ends in time"
				)
			end
		end
	end
	expectEq(#Loop.plan(R06.impact, 0), 6, "all six stamp layers at age 0")
	expectEq(#Loop.plan(R06.impact, 700), 0, "stamp over by 700 ms")
	expectEq(#Loop.plan(R06.merge, 1200), 0, "merge over by 1.2 s")
end)

test("R06 marks follow the server stack count, boss marks are dimmer and larger", function()
	expectEq(R06.stacksOf(nil), 0, "no field")
	expectEq(R06.stacksOf(2), 2, "two")
	expectEq(R06.stacksOf(9), 3, "capped at 3")
	local ctx = { statusMs = 10000 }
	for n = 1, 3 do
		expectEq(#Loop.plan(R06.statusFor(n, false), 5000, ctx), n + 1, "ground ring + n marks live while it lasts")
	end
	local normal, boss = R06.statusFor(3, false), R06.statusFor(3, true)
	expect(boss.layers.mark1.color ~= normal.layers.mark1.color, "boss tint differs")
	expect(boss.layers.mark1.size > normal.layers.mark1.size, "boss marks larger")
	expect(boss.layers.mark1.color.R < normal.layers.mark1.color.R, "boss marks half-bright")
end)

test("R06 stamp: ~12 plain dots, impact emitter-only, flare is the brightest short frame", function()
	expectEq(R06.impact.layers.ticks.burst, 12, "12 ticks")
	expectEq(R06.impact.layers.ticks.texture, "dot", "plain dots, no glyph texture")
	expectEq(R06.merge.layers.dots.texture, "dot", "merge dots plain too")
	for _, layer in R06.impact.layers do
		expectEq(layer.kind, "emitter", "impact is emitter-only (R-044)")
	end
	expect(R06.impact.layers.flare.lifetime <= 0.1, "flare within 6 frames")
end)

test("R06 merge flare is soft: blurred glow texture, no rays/star quad, no Fx_Star6", function()
	expectEq(R06.merge.layers.flare.texture, "implosion", "soft round glow")
	for _, phase in PHASES do
		for _, layer in phase.layers do
			expect(layer.mesh ~= "Fx_Star6" and layer.mesh ~= "Fx_Star8", "no star/ray meshes")
			if phase == R06.merge then
				expect(
					layer.texture ~= "sparkles" or layer == R06.merge.layers.motes,
					"merge: sparkles only as small motes"
				)
				expect(layer.texture ~= "flare", "no ray texture")
			end
		end
	end
end)

test("R06 Low / reduced-motion flags and curves", function()
	expectEq(R06.impact.layers.ground.low, "skip", "ground glow skipped on Low")
	expectEq(R06.launch.layers.gather.low, "skip", "gather skipped on Low")
	expectEq(R06.impact.layers.ticks.spark, true, "ticks dropped when reduced")
	for _, phase in { R06.launch, R06.impact, R06.merge, R06.status } do
		for name, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, name .. " transparency ends at 1")
				expect(#tr <= 4 and #layer.size <= 4, name .. " <= 4 keypoints")
			end
		end
	end
end)
