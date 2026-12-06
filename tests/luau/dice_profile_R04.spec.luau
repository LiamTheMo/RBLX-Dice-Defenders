-- R04 Venom profile: schema, ordered timelines, 8-spike splat, stack-count bubbles, spread phase, Low flags, no text,
-- emitter-only layers. NOT covered (needs a Studio playtest): splat read, bubble look over the Grunt, streak shape,
-- bright-ground, phone and reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live R04 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local R04 = require(game:GetService("ServerStorage").TestSupport.LegacyR04)

local PHASES = { launch = R04.launch, impact = R04.impact, proc = R04.proc, status = R04.status }

test("R04 schema valid", function()
	expectEq(Dice.validate("R04", R04), nil, "valid profile")
	expectEq(Layers.validateTravel(R04.travel), nil, "travel valid")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	for n = 0, 6 do
		expectEq(Loop.validate(R04.statusFor(n)), nil, "statusFor " .. n)
	end
end)

test("R04 timelines ordered, one-shots <= 1.2 s, no text or mesh", function()
	for name, phase in PHASES do
		local last = -1
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			expect(e.t >= last, name .. " ordered")
			last = e.t
			expect(layer.kind ~= "text" and layer.kind ~= "mesh", name .. "." .. e.layer .. " no text/mesh")
			if name ~= "status" then
				expect(e.t + Layers.duration(layer) <= 1200, e.layer .. " ends by 1.2 s")
			end
		end
	end
	for _, layer in R04.impact.layers do
		expectEq(layer.kind, "emitter", "impact is emitter-only (R-044)")
	end
end)

test("R04 hit stages: splat at 0 with 8 spikes, cloud +100, mist +300, gone by 700", function()
	local at = {}
	for _, e in R04.impact.timeline do
		at[e.layer] = e.t
	end
	expectEq(at.splat, 0, "hit")
	expectEq(R04.impact.layers.splat.burst, 8, "8 spikes")
	expectEq(at.cloud, 100, "expand")
	expectEq(at.mist, 300, "gone")
	expect(R04.impact.layers.core.lifetime <= 0.12, "brightest frame is short")
	expectEq(#Loop.plan(R04.impact, 700), 0, "over by 700")
end)

test("R04 bubbles follow the server stack count", function()
	expectEq(R04.bubbleCount(nil), 0, "nil")
	expectEq(R04.bubbleCount(0), 0, "zero")
	expectEq(R04.bubbleCount(3), 3, "three")
	expectEq(R04.bubbleCount(7), 4, "capped at the sheet cluster")
	local function bubbles(s)
		local n = 0
		for name, layer in R04.statusFor(s).layers do
			if name:sub(1, 6) == "bubble" then
				expect(layer.hold == true, name .. " is a hold layer")
				n += 1
			end
		end
		return n
	end
	expectEq(bubbles(1), 1, "1 stack")
	expectEq(bubbles(2), 2, "2 stacks")
	expectEq(bubbles(4), 4, "4 stacks")
	expectEq(bubbles(9), 4, "more stacks, still 4")
	expectEq(bubbles(nil), 1, "at least one")
end)

test("R04 spread phase: puff, two-ribbon streak, drips", function()
	expectEq(R04.proc.layers.streakGlow.kind, "beam", "streak is a beam")
	expectEq(R04.proc.layers.streakCore.kind, "beam", "streak core")
	expectEq(#Loop.plan(R04.proc, 0), 5, "all five pending at age 0")
	expectEq(#Loop.plan(R04.proc, 400), 2, "only the streak beams outlive the burst layers")
	expectEq(#Loop.plan(R04.proc, 500), 0, "over by 500")
end)

test("R04 Low / reduced-motion flags and curves", function()
	expectEq(R04.impact.layers.droplets.spark, true, "droplets dropped when reduced")
	expectEq(R04.impact.layers.mist.low, "skip", "mist skipped on Low")
	expectEq(R04.launch.layers.gather.low, "skip", "gather skipped on Low")
	expectEq(R04.impact.layers.splat.low, "halve", "splat halved on Low")
	for _, phase in { R04.launch, R04.impact, R04.proc, R04.statusFor(4) } do
		for name, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, name .. " transparency ends at 1")
				expect(#tr <= 4 and #layer.size <= 4, name .. " <= 4 keypoints")
			end
		end
	end
end)
