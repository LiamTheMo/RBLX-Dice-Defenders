-- R03 Volley profile: schema, ordered timelines, sheet hit stages (0/+100/+300, no ring), bolt count from server
-- records (lanePlan for any n), no literal text, no mesh layers. NOT covered (needs a Studio playtest): arrow read,
-- flare spike look, overlap of 5 bolts, bright-ground, phone and reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live R03 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local R03 = require(game:GetService("ServerStorage").TestSupport.LegacyR03)

local PHASES = { launch = R03.launch, impact = R03.impact }

test("R03 schema valid", function()
	expectEq(Dice.validate("R03", R03), nil, "valid profile")
	expectEq(Layers.validateTravel(R03.travel), nil, "travel valid")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
end)

test("R03 timelines ordered, one-shot <= 1.2 s, emitter-only, no text, no ring", function()
	for name, phase in PHASES do
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			expectEq(layer.kind, "emitter", name .. "." .. e.layer .. " emitter-only (R-044)")
			expect(e.t + Layers.duration(layer) <= 1200, e.layer .. " ends by 1.2 s")
			expect(layer.texture ~= "shockwave", e.layer .. " no ground ring (R-018)")
		end
	end
end)

test("R03 hit stages: star at 0, expand glow +100, halo +300, gone by 700", function()
	local at = {}
	for _, e in R03.impact.timeline do
		at[e.layer] = e.t
	end
	expectEq(at.core, 0, "hit")
	expectEq(at.spikes, 0, "star spikes")
	expectEq(at.glow, 100, "expand")
	expectEq(at.halo, 300, "halo")
	expectEq(#Loop.plan(R03.impact, 0), 5, "all five at age 0")
	expectEq(#Loop.plan(R03.impact, 200), 2, "star layers over, glow live, halo pending")
	expectEq(#Loop.plan(R03.impact, 700), 0, "over by 700")
	expect(R03.impact.layers.core.lifetime <= 0.1, "brightest frame is short")
end)

test("R03 bolt count follows the server records, never a literal 3", function()
	for _, n in { 1, 3, 4, 5 } do
		local lanes = R03.lanePlan(n)
		expectEq(#lanes, n, "lanes for " .. n)
		expect(math.abs(lanes[1] + lanes[n]) < 1e-9, "centred for " .. n)
		for i = 2, n do
			expect(math.abs(lanes[i] - lanes[i - 1] - 1) < 1e-9, "one lane step apart")
		end
	end
	expectEq(#R03.lanePlan(0), 0, "no record, no bolt")
	expectEq(#R03.lanePlan(nil), 0, "nil gives none")
	expectEq(#R03.lanePlan(99), 12, "capped")
end)

test("R03 Low / reduced-motion flags and curves", function()
	expectEq(R03.impact.layers.spikes.spark, true, "spikes dropped when reduced")
	expectEq(R03.impact.layers.rays.low, "skip", "rays skipped on Low")
	expectEq(R03.impact.layers.halo.low, "skip", "halo skipped on Low")
	expectEq(R03.launch.layers.gather.low, "skip", "gather skipped on Low")
	for _, phase in { R03.launch, R03.impact } do
		for name, layer in phase.layers do
			local tr = layer.transparency
			expectEq(tr[#tr][2], 1, name .. " transparency ends at 1")
			expect(#tr <= 4 and #layer.size <= 4, name .. " <= 4 keypoints")
		end
	end
	for i, e in R03.travel.emitters do
		local tr = e.transparency
		expectEq(tr[#tr][2], 1, "travel " .. i .. " transparency ends at 1")
	end
end)
