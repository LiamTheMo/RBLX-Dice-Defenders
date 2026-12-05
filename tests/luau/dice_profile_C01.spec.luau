-- C01 Pebble profile (emitter-style rework): schema, ordered timelines, ms budgets, texts from server values,
-- no mesh layers. NOT covered (needs a Studio playtest): the real look of the squashed-dot cross, dust on bright
-- ground, the floating label, phone and reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Loop = require(Effects.Dice.Loop)
-- The live C01 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local C01 = require(game:GetService("ServerStorage").TestSupport.LegacyC01)

local PHASES = { launch = C01.launch, impact = C01.impact, proc = C01.proc }

test("C01 schema valid", function()
	expectEq(Dice.validate("C01", C01), nil, "valid profile")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
end)

test("C01 timelines ordered, one-shot <= 1.2 s, impact flash <= 3 frames, no mesh layers", function()
	for name, phase in PHASES do
		local last = 0
		for _, e in phase.timeline do
			expect(e.t >= last, name .. " non-decreasing")
			last = e.t
			local layer = phase.layers[e.layer]
			expect(layer.kind ~= "mesh", name .. "." .. e.layer .. " is not a mesh layer")
			local life = layer.lifetime
			local maxLife = if type(life) == "table" then life[2] elseif type(life) == "number" then life else 0
			local dur = if layer.kind == "emitter" then maxLife * 1000 else layer.dur
			expect(e.t + dur <= 1200, e.layer .. " ends by 1.2 s")
		end
	end
	expect(C01.impact.layers.core.lifetime <= 0.05 + 0.011, "core flash within 3 frames")
end)

test("C01 bonus text comes from the server multiplier, never the sheet's 5", function()
	expectEq(C01.bonusText(1.05), "+5%", "sheet value reproduced from server value")
	expectEq(C01.bonusText(1.08), "+8%", "other value")
	expectEq(C01.bonusText(1), nil, "no bonus")
	expectEq(C01.bonusText(nil), nil, "no value")
	expectEq(C01.proc.layers.bonus.format({ vsMult = 1.1 }), "+10%", "format uses ctx")
	expectEq(C01.proc.layers.bonus.format({}), nil, "no ctx value, no text")
end)

test("C01 Low-tier / reduced-motion variants and curves", function()
	expectEq(C01.impact.layers.chips.spark, true, "chips dropped when reduced")
	expectEq(C01.impact.layers.dust.low, "skip", "dust skipped on Low")
	expectEq(C01.impact.layers.crossA.flash, true, "cross opacity capped when reduced")
	for _, phase in PHASES do
		for name, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, name .. " transparency ends at 1")
				expect(#tr <= 4 and #layer.size <= 4, name .. " <= 4 keypoints")
			end
		end
	end
end)
