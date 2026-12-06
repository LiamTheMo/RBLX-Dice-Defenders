-- E02 Mirror profile: schema, ordered timelines, three soft hit stages, copy glow + beam, old spiky cues gone.
-- NOT covered (Studio): soft ring look, copy shell on the die, beam straightness, source-die choice, phone read.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live E02 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local E02 = require(game:GetService("ServerStorage").TestSupport.LegacyE02)

local PHASES = { launch = E02.launch, impact = E02.impact, proc = E02.proc }

test("E02 schema valid (travel, every phase)", function()
	expectEq(Dice.validate("E02", E02), nil, "valid profile")
	expectEq(Layers.validateTravel(E02.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
end)

test("E02 timelines ordered; one-shots end by 1.2 s", function()
	for name, phase in PHASES do
		local last = 0
		for _, e in phase.timeline do
			expect(e.t >= last, name .. " non-decreasing")
			last = e.t
			expect(e.t + Layers.duration(phase.layers[e.layer]) <= 1200, e.layer .. " ends in time")
		end
	end
	expectEq(#Loop.plan(E02.impact, 700), 0, "hit over by 700 ms")
	expectEq(#Loop.plan(E02.proc, 900), 0, "copy over by 900 ms")
end)

test("E02 hit: three soft stages at 0 / +100 / +300 ms, brightest first, no old spiky cues", function()
	local at = {}
	for _, e in E02.impact.timeline do
		at[e.layer] = e.t
	end
	expectEq(at.flash, 0, "stage 1")
	expectEq(at.ring, 100, "stage 2")
	expectEq(at.faint, 300, "stage 3")
	expect(E02.impact.layers.flash.lifetime <= 0.1, "stage 1 within 100 ms")
	for _, phase in PHASES do
		for name, layer in phase.layers do
			expect(layer.kind ~= "mesh", name .. " no mesh")
			expect(layer.texture ~= "flare" and layer.mesh ~= "Fx_Star4", name .. " no spikes")
		end
	end
	for _, name in { "shard", "glint", "star" } do
		expectEq(E02.impact.layers[name], nil, name .. " dropped")
	end
end)

test("E02 copy: glow shell on the die plus a link beam from the source die; no text", function()
	expectEq(E02.proc.layers.shell.kind, "emitter", "copy glow")
	expectEq(E02.proc.layers.beamGlow.kind, "beam", "link beam")
	expectEq(#Loop.plan(E02.proc, 0), 5, "all copy layers at age 0")
	for _, phase in PHASES do
		for name, layer in phase.layers do
			expect(layer.kind ~= "text", name .. " no sheet literal")
		end
	end
end)

test("E02 degrade flags; transparency ends at 1 with <= 4 keys", function()
	expectEq(E02.impact.layers.lift.low, "skip", "highlight skipped on Low")
	expectEq(E02.impact.layers.flecks.spark, true, "flecks dropped when reduced")
	for _, phase in PHASES do
		for name, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, name .. " ends transparent")
				expect(#tr <= 4 and #layer.size <= 4, name .. " <= 4 keys")
			end
		end
	end
end)
