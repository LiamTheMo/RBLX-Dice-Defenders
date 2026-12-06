-- L02 Forge profile: schema, ordered short timelines, sheet hit (diamond, glow, fade; no ring/trail/mesh),
-- server-keyed free-die cue (no literal 4th). NOT covered (Studio): anvil/diamond look, bright ground, phone read.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live L02 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local L02 = require(game:GetService("ServerStorage").TestSupport.LegacyL02)

local PHASES = { launch = L02.launch, impact = L02.impact, merge = L02.merge, free = L02.free }

test("L02 schema valid", function()
	expectEq(Layers.validateTravel(L02.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	expectEq(Dice.validate("L02", L02 :: any), nil, "profile")
end)

test("L02 timelines ordered and short; emitter-only", function()
	for name, phase in PHASES do
		local limit = if name == "merge" then 1800 else 1200
		for i, e in phase.timeline do
			expect(i == 1 or e.t >= phase.timeline[i - 1].t, name .. " non-decreasing")
			expect(e.t + Layers.duration(phase.layers[e.layer]) <= limit, name .. "." .. e.layer .. " ends in time")
		end
		for lname, layer in phase.layers do
			expectEq(layer.kind, "emitter", name .. "." .. lname)
			local tr = layer.transparency
			expectEq(tr[#tr][2], 1, name .. "." .. lname .. " ends transparent")
			expect(#tr <= 4, name .. "." .. lname .. " <= 4 keys")
		end
	end
	for _, e in L02.travel.emitters do
		expectEq(e.kind, "emitter", "travel emitter")
	end
	expectEq(L02.travel.core, nil, "no neon core fallback")
end)

test("L02 hit follows the sheet: diamond 0, glow 100, gone by 300; no ring, trail or anvil", function()
	local t = L02.impact.timeline
	expectEq(t[2].layer, "diamond", "diamond first lit")
	expectEq(t[2].t, 0, "diamond at 0")
	expectEq(L02.impact.layers.glow.burst, 1, "one soft glow")
	for _, e in t do
		expect(e.t + Layers.duration(L02.impact.layers[e.layer]) <= 300, e.layer .. " gone by 300")
	end
	expectEq(t[#t].t, 100, "glow phase at +100")
	for name, layer in L02.impact.layers do
		expect(layer.orientation ~= "VelocityPerpendicular", name .. " not flat")
		expect(
			layer.texture ~= "shockwave" and layer.texture ~= "vortex" and layer.texture ~= "square",
			name .. " no ring/anvil"
		)
		expect(layer.spark ~= true, name .. " no sparks on a hit")
	end
	expect(L02.impact.layers.diamond.lifetime <= 0.1, "diamond 1-3 frames")
	for _, e in L02.travel.emitters do
		expect(e.lockedToPart == true, "no trail: carried with the bolt")
	end
end)

test("L02 free-die cue mirrors the server rule from forge values", function()
	local c4 = { every = 4, gap = 5 }
	expect(L02.freeDieDue(4, c4, 100, nil, 3), "4th merge")
	expect(not L02.freeDieDue(3, c4, 100, nil, 3), "3rd merge")
	expect(not L02.freeDieDue(8, c4, 102, 100, 3), "inside gap")
	expect(L02.freeDieDue(8, c4, 105, 100, 3), "gap over")
	expect(not L02.freeDieDue(4, c4, 100, nil, 0), "board full")
	expect(L02.freeDieDue(6, { every = 3, gap = 5 }, 50, nil, 1), "class 11 every 3")
	expect(L02.freeDieDue(6, { every = 2, gap = 3 }, 50, 47, 1), "class 15 every 2, gap 3")
	expect(not L02.freeDieDue(4, nil, 100, nil, 3), "no cfg")
	expect(not L02.freeDieDue(4, { every = 0, gap = 5 }, 100, nil, 3), "bad every")
end)

test("L02 degrade flags", function()
	expectEq(L02.launch.layers.gather.low, "skip", "gather skipped on Low")
	expectEq(L02.impact.layers.under.low, "skip", "under skipped on Low")
	expectEq(L02.merge.layers.sparks.spark, true, "sparks drop under reduced motion")
	expectEq(L02.impact.layers.diamond.flash, true, "flash kept readable")
	expectEq(L02.merge.layers.motes.low, "skip", "motes skipped on Low")
end)
