-- R02 Arc profile: schema, ordered timelines, three hit stages, chain plan from server ChainDistances, no literal
-- text, no mesh layers. NOT covered (needs a Studio playtest): ray crack look, beam shape, chained hit placement,
-- bright-ground, phone and reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live R02 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local R02 = require(game:GetService("ServerStorage").TestSupport.LegacyR02)

local PHASES = { launch = R02.launch, impact = R02.impact, proc = R02.proc }

test("R02 schema valid", function()
	expectEq(Dice.validate("R02", R02), nil, "valid profile")
	expectEq(Layers.validateTravel(R02.travel), nil, "travel valid")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
end)

test("R02 timelines ordered, one-shot <= 1.2 s, no text, impact emitter-only", function()
	for name, phase in PHASES do
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			expect(layer.kind ~= "text" and layer.kind ~= "mesh", name .. "." .. e.layer .. " no text/mesh")
			expect(e.t + Layers.duration(layer) <= 1200, e.layer .. " ends by 1.2 s")
		end
	end
	for _, layer in R02.impact.layers do
		expectEq(layer.kind, "emitter", "impact is emitter-only (R-044)")
	end
end)

test("R02 hit stages: cracked orb at 0, expand at +100, ghost at +300, all gone by 600", function()
	local at = {}
	for _, e in R02.impact.timeline do
		at[e.layer] = e.t
	end
	expectEq(at.orb, 0, "hit")
	expectEq(at.burst, 100, "expand")
	expectEq(at.spikes, 100, "expand spikes")
	expectEq(at.ghost, 300, "fade ghost")
	expectEq(#Loop.plan(R02.impact, 0), 6, "all six at age 0")
	expectEq(#Loop.plan(R02.impact, 200), 4, "orb and crack over, rest live")
	expectEq(#Loop.plan(R02.impact, 600), 0, "over by 600")
	expect(R02.impact.layers.orb.lifetime <= 0.12, "brightest frame is short")
end)

test("R02 chain plan follows server ChainDistances (front, then up to 2 behind)", function()
	expectEq(#R02.chainPlan(nil), 0, "no record, no beams")
	expectEq(#R02.chainPlan({}), 0, "front hit only")
	expectEq(#R02.chainPlan({ 12 }), 1, "one behind")
	expectEq(#R02.chainPlan({ 12, 9 }), 2, "two behind")
	expectEq(#R02.chainPlan({ 12, 9, 5 }), 2, "capped at the cascade of 3 hits")
	local plan = R02.chainPlan({ 12, 9 })
	expect(plan[2].delayMs > plan[1].delayMs, "segments in order")
	expect(plan[2].hitScale < plan[1].hitScale, "later hits smaller")
	local c = R02.hitCtx({ dieSize = 4, ageMs = 5 }, "cf" :: any, 0.5)
	expectEq(c.cf, "cf", "target position")
	expect(math.abs(c.dieSize - 2) < 1e-6, "scaled")
	expectEq(#Loop.plan(R02.proc, 0), 3, "two beams + fork at age 0")
	expectEq(#Loop.plan(R02.proc, 300), 0, "beam gone by 200 ms")
end)

test("R02 Low / reduced-motion flags and curves", function()
	expectEq(R02.impact.layers.spikes.spark, true, "spikes dropped when reduced")
	expectEq(R02.impact.layers.ghostCrack.low, "skip", "ghost rays skipped on Low")
	expectEq(R02.launch.layers.gather.low, "skip", "gather skipped on Low")
	for _, phase in { R02.launch, R02.impact, R02.proc } do
		for name, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, name .. " transparency ends at 1")
				expect(#tr <= 4 and #layer.size <= 4, name .. " <= 4 keypoints")
			end
		end
	end
end)
