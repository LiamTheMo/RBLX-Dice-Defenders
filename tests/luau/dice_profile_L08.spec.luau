-- L08 Overgrowth profile: schema (every phase, every density), ordered timelines, one-shots under the A6 limits,
-- pulse text from the server value (never the sheet's literal), emitter-only, held layers, degrade flags.
-- NOT covered (Studio): the real look, leaf-chip read at phone size, seedling stem/leaves layout, bloom petals,
-- bright-ground read, vine density on the die.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
local L08 = require(Effects.Dice.Profiles.L08)

local PHASES = {
	launch = L08.launch,
	impact = L08.impact,
	impact_heavy = L08.impact_heavy,
	impact_boss = L08.impact_boss,
	summon = L08.summon,
	proc = L08.proc,
	status = L08.status,
	accent = L08.accent,
	merge = L08.merge,
}

local function maxLife(layer: any): number
	local life = layer.lifetime
	return if type(life) == "table" then life[2] else life
end

test("L08 travel and every phase validate, also across vine densities", function()
	expectEq(Layers.validateTravel(L08.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	for _, d in { -1, 0, 0.25, 0.5, 1, 2 } do
		expectEq(Loop.validate(L08.statusFor(d)), nil, "density " .. d)
	end
end)

test("L08 timelines ordered; one-shots end by 1.2 s (merge 1.8 s); launch anticipation within 200 ms", function()
	for name, phase in PHASES do
		for i = 2, #phase.timeline do
			expect(phase.timeline[i].t >= phase.timeline[i - 1].t, name .. " non-decreasing")
		end
	end
	for name, phase in { launch = L08.launch, impact = L08.impact, proc = L08.proc, merge = L08.merge } do
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			local limit = if name == "merge" then 1800 else 1200
			local length = if layer.kind == "emitter" then maxLife(layer) * 1000 else layer.dur or 0
			expect(e.t + length <= limit, name .. "." .. e.layer .. " done in time")
		end
	end
	expect(L08.launch.timeline[#L08.launch.timeline].t <= 200, "flare inside the 0.20 s charge")
	expect(L08.impact.layers.core.lifetime <= 0.1, "impact flash 1-3 frames")
end)

test("L08 pulse text comes from the server value, never the sheet literal", function()
	expectEq(L08.growthText(0.02), "+2%", "base class")
	expectEq(L08.growthText(0.021), "+2.1%", "class ramp +0.001")
	expectEq(L08.growthText(0.035), "+3.5%", "higher class")
	expectEq(L08.growthText(0.021, true), "MAX", "at the cap")
	expectEq(L08.growthText(nil), nil, "no value, no text")
	expectEq(L08.growthText(0), nil, "no growth, no text")
	local fmt = L08.proc.layers.label.format
	expectEq(fmt({ perWave = 0.023 }), "+2.3%", "format uses ctx")
	expectEq(fmt({ perWave = 0.02, capped = true }), "MAX", "capped from ctx")
	expectEq(fmt({}), nil, "no ctx value")
end)

test("L08 vine density follows the server multiplier, ease-out, clamped", function()
	expectEq(L08.density(1), 0, "wave 0")
	expectEq(L08.density(3), 1, "capped")
	expectEq(L08.density(99), 1, "over cap clamps")
	expectEq(L08.density(nil), 0, "no value")
	expect(L08.density(1.8) > 0.6, "ease-out shows early waves")
	expectEq(L08.density(2, 4), 1 - 0.75 * 0.75, "live max from the server")
	local lo, hi = L08.statusFor(0), L08.statusFor(1)
	expect(hi.layers.leaves.rate > lo.layers.leaves.rate, "more waves, more leaves")
	expect(hi.layers.leaves.rate <= 100, "rate cap")
end)

test("L08 is emitter-only; held layers carry a rate window", function()
	expectEq(L08.travel.trail, nil, "no Trail object")
	for name, phase in PHASES do
		for lname, layer in phase.layers do
			expect(layer.kind == "emitter" or layer.kind == "highlight" or layer.kind == "text", name .. "." .. lname)
			if layer.hold then
				expectEq(layer.kind, "emitter", lname .. " held emitter")
				expect(layer.window ~= nil, lname .. " has a window")
			end
		end
	end
	for _, name in { "status", "accent" } do
		for lname, layer in (PHASES :: any)[name].layers do
			expectEq(layer.hold, true, name .. "." .. lname .. " held until cancel")
		end
	end
end)

test(
	"L08 colours: green family only, yellow only on the bloom centre; transparency ends at 1 with <= 4 keys",
	function()
		local YELLOW = Color3.fromHex("F3F67A")
		for name, phase in PHASES do
			for lname, layer in phase.layers do
				if layer.kind == "emitter" then
					local tr = layer.transparency
					expectEq(tr[#tr][2], 1, name .. "." .. lname .. " ends transparent")
					expect(#tr <= 4, lname .. " <= 4 keys")
					local c = layer.color
					if type(c) == "table" and type(c[1]) == "table" then
						for _, key in c do
							local yellow = key[2] == YELLOW
							expect(
								not yellow or (name == "merge" and lname == "centre"),
								lname .. " yellow only on the centre"
							)
						end
					end
				end
			end
		end
	end
)

test("L08 degrade flags", function()
	expectEq(L08.impact.layers.core.flash, true, "hit kept readable")
	expectEq(L08.impact.layers.smoke.low, "skip", "smoke skipped on Low")
	expectEq(L08.impact.layers.chips.low, "halve", "chips halved on Low")
	expectEq(L08.launch.layers.gather.low, "skip", "gather skipped on Low")
	expectEq(L08.proc.layers.motes.spark, true, "motes dropped when reduced")
	expectEq(L08.accent.layers.bud.spark, true, "bud dropped when reduced")
	expectEq(L08.status.layers.leaves.low, "halve", "vine leaves halved on Low")
end)
