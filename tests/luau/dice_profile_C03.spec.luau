-- C03 Hammer profile (R-044 emitter style): schema, timeline order, checklist limits, texts from server values.
-- NOT covered (needs a Studio playtest): the real look, ring orientation (VelocityPerpendicular), the floating label,
-- phone and reduced-motion appearance, travel glow/trail.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Loop = require(Effects.Dice.Loop)
-- The live C03 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local C03 = require(game:GetService("ServerStorage").TestSupport.LegacyC03)

local function layerMs(layer: any): number
	return layer.lifetime and (if type(layer.lifetime) == "table" then layer.lifetime[2] else layer.lifetime) * 1000
		or layer.dur
end

test("C03 schema valid", function()
	expectEq(Dice.validate("C03", C03), nil, "valid profile")
	for _, phase in { C03.launch, C03.impact, C03.proc } do
		expectEq(Loop.validate(phase), nil, "phase")
	end
end)

test("C03 timelines ordered, one-shot <= 1.2 s, no mesh layers (emitter style)", function()
	for _, phase in { C03.launch, C03.impact, C03.proc } do
		local last = 0
		for _, e in phase.timeline do
			expect(e.t >= last, "non-decreasing")
			last = e.t
			local layer = phase.layers[e.layer]
			expectEq(layer.kind == "mesh", false, e.layer .. " is not a mesh")
			expect(e.t + layerMs(layer) <= 1200, e.layer .. " gone by 1.2 s")
		end
	end
	local flash = C03.impact.layers.core
	expect(flash.lifetime <= 0.1, "impact flash is 1-3 frames")
end)

test("C03 popup text comes from the server multiplier, never the sheet's 12", function()
	expectEq(C03.bonusText(1.12), "+12%", "class 1")
	expectEq(C03.bonusText(1.2), "+20%", "higher class")
	expectEq(C03.bonusText(1), nil, "no bonus")
	expectEq(C03.bonusText(nil), nil, "not armored")
	expectEq(C03.impact.layers.bonus.format({ vsMult = 1.16 }), "+16%", "format uses ctx")
	expectEq(C03.impact.layers.bonus.format({}), nil, "no ctx value, no text")
	expectEq(C03.proc.layers.arrow.kind, "emitter", "proc has no literal text")
end)

test("C03 Low-tier / reduced-motion variants are declared", function()
	local L = C03.impact.layers
	expectEq(L.embers.low, "skip", "embers skipped on Low")
	expectEq(L.embers.spark, true, "embers dropped when reduced")
	expectEq(L.ring.low, "skip", "ring skipped on Low")
	expectEq(L.dust.low, "skip", "dust skipped on Low")
	expectEq(L.core.flash, true, "core opacity capped when reduced")
	expectEq(L.ring.flash, true, "ring opacity capped when reduced")
	expectEq(C03.launch.layers.ticks.spark, true, "ticks dropped when reduced")
end)

test("C03 checklist: <= 4 keypoints, transparency ends at 1, near-zero final size, travel valid", function()
	for _, phase in { C03.launch, C03.impact, C03.proc } do
		for name, layer in phase.layers do
			if layer.kind == "emitter" then
				for _, field in { "size", "transparency" } do
					expect(#layer[field] <= 4, name .. " " .. field .. " keypoints")
				end
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, name .. " transparency ends at 1")
				if layer.size[#layer.size][2] > 0.3 then
					expectEq(layer.size[#layer.size][2], 0, name .. " final size")
				end
			end
		end
	end
	expectEq(Dice.Layers.validateTravel(C03.travel), nil, "travel")
end)
