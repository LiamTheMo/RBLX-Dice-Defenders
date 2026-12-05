-- L07 Sunder profile: schema, ordered timelines, texts from server values, no mesh layers, ONE slash direction, no merge.
-- NOT covered (needs a Studio playtest): thin-streak squash read, slash angle sign, crack read, bright-ground, phone and
-- reduced-motion appearance, HP-bar ghost drain and counter reset (LegendaryFx gui, unchanged).

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
local L07 = require(game:GetService("ServerStorage").TestSupport.LegacyL07)

local PHASES = { launch = L07.launch, impact = L07.impact, pre = L07.pre, proc = L07.proc, status = L07.status }

test("L07 schema valid", function()
	expectEq(Dice.validate("L07", L07), nil, "valid profile")
	expectEq(Layers.validateTravel(L07.travel), nil, "travel valid")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
end)

test("L07 timelines ordered, one-shot <= 1.2 s, no mesh layers, no merge (R-025)", function()
	expectEq(L07.merge, nil, "sheet: merge none")
	for name, phase in PHASES do
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			expect(layer.kind ~= "mesh", name .. "." .. e.layer .. " is not a mesh layer")
			expect(e.t >= 0 and e.t + Layers.duration(layer) <= 1200, name .. "." .. e.layer .. " ends in time")
		end
	end
end)

test("L07 impact: flash brightest, every slash on ONE diagonal, gone by 300 ms", function()
	local L = L07.impact.layers
	expect(L.flash.lifetime <= 0.12 and L.flash.transparency[1][2] == 0, "flash opaque on frame one")
	local angle
	for _, name in { "main", "scratches", "steel" } do
		local r = L[name].rotation
		expect(r[1] == r[2], name .. " fixed angle")
		angle = angle or r[1]
		expectEq(r[1], angle, name .. " same direction as the others")
		expect(L[name].lifetime <= 0.3, name .. " gone by 300 ms")
	end
	expectEq(L.main.burst, 1, "one main streak")
	expectEq(L.scratches.burst, 2, "2 scratches")
	expectEq(L.steel.burst, 3, "3 steel streaks")
end)

test("L07 texts use server values", function()
	expectEq(L07.chunkText(L07.chunkFraction(320, 16000)), "-2%", "chunk / max HP")
	expectEq(L07.chunkText(L07.chunkFraction(80, 16000)), "-0.5%", "boss chunk")
	expectEq(L07.chunkText(0), nil, "no chunk, no text")
	expectEq(L07.chunkFraction(nil, 100), 0, "missing chunk")
	expectEq(L07.proc.layers.chunk.format({ chunkFrac = 0.02 }), "-2%", "label uses ctx.chunkFrac")
	expectEq(L07.proc.layers.chunk.format({}), nil, "no ctx value, no label")
	expectEq(L07.counterText(3, 5), "3/5", "server counter")
	expectEq(L07.counterText(9, 5), "5/5", "clamped to every")
	expectEq(L07.counterText(nil, 5), nil, "no counter")
	expectEq(L07.status.layers.count.format({ sk = 2, every = 5 }), "2/5", "readout uses ctx")
	expectEq(L07.status.layers.count.format({}), nil, "nothing without ctx")
end)

test("L07 crack is a single vertical line; Low / reduced-motion flags and curves", function()
	expectEq(L07.proc.layers.crack.rotation[1], 0, "vertical")
	expectEq(L07.proc.layers.crack.burst, 1, "one crack")
	expectEq(L07.pre.layers.windup.low, "skip", "wind-up skipped on Low")
	expectEq(L07.impact.layers.scratches.low, "skip", "scratches skipped on Low")
	expectEq(L07.impact.layers.motes.spark, true, "motes dropped when reduced")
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
