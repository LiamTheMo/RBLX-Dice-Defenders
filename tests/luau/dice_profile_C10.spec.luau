-- C10 Shackle profile: schema, ordered timelines, root cue fitted inside the server 1.5 s, no green hit, chance text
-- from ctx. NOT covered (Studio): look, flat ring orientation, timer read, mark persistence/cancel, phone read.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live C10 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local C10 = require(game:GetService("ServerStorage").TestSupport.LegacyC10)

local PHASES = { launch = C10.launch, impact = C10.impact, proc = C10.proc, status = C10.status, merge = C10.merge }

local function maxLife(layer: any): number
	local life = layer.lifetime
	return if type(life) == "table" then life[2] else life
end

test("C10 profile and every phase validate", function()
	expectEq(Dice.validate("C10", C10), nil, "valid")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	expectEq(Layers.validateTravel(C10.travel), nil, "travel")
end)

test("C10 timelines ordered; one-shots under 1.2 s; impact flash 1-3 frames", function()
	for name, phase in PHASES do
		for i = 2, #phase.timeline do
			expect(phase.timeline[i].t >= phase.timeline[i - 1].t, name .. " non-decreasing")
		end
	end
	for _, phase in { C10.launch, C10.impact, C10.merge } do
		for _, e in phase.timeline do
			local layer = phase.layers[e.layer]
			if layer.kind == "emitter" then
				expect(e.t + maxLife(layer) * 1000 < 1200, e.layer .. " done before 1.2 s")
			end
		end
	end
	expect(C10.impact.layers.core.lifetime <= 0.1, "flash 1-3 frames")
end)

test("C10 root cue fits inside the server root duration 1.5 s and is never extended", function()
	for _, name in { "wrapRing", "wrapGlow", "wrapLinks", "snapLinks", "snapFlash" } do
		local layer = C10.proc.layers[name]
		local start = 0
		for _, e in C10.proc.timeline do
			if e.layer == name then
				start = e.t
			end
		end
		expect(start + maxLife(layer) * 1000 <= 1500, name .. " ends by 1500")
	end
	expectEq(C10.proc.layers.wrapRing.lifetime, 0.15, "wrap 0.15 s")
	for _, e in C10.proc.timeline do
		if e.layer == "snapLinks" then
			expectEq(e.t, 1300, "snap starts at 1300")
		end
	end
	for _, layer in C10.status.layers do
		expect(layer.window[1] >= 0.15 and layer.window[2] <= 1.3, "hold window 150-1300")
		expect(layer.window[2] + maxLife(layer) <= 1.5 + 1e-6, "hold particles gone by 1500")
	end
	expectEq(C10.proc.layers.mark.hold, true, "mark persists until cancel")
end)

test("C10 hit spark is grey/white, never green", function()
	for name, layer in C10.impact.layers do
		if layer.kind == "emitter" then
			local c = layer.color
			local keys = if type(c) == "table" then c else { { 0, c } }
			for _, key in keys do
				local col = key[2]
				expect(math.abs(col.R - col.G) < 0.02 and math.abs(col.G - col.B) < 0.1, name .. " neutral")
			end
		end
	end
end)

test("C10 chance text comes from the server value; nothing without it", function()
	local fmt = C10.proc.layers.chance.format
	expectEq(fmt({ rootChance = 0.08 }), "8%", "server 0.08")
	expectEq(fmt({ rootChance = 0.105 }), "11%", "class bonus value")
	expectEq(fmt({}), nil, "no value, no text")
end)

test("C10 degrade flags, no mesh layers, transparency ends at 1 with <= 4 keys", function()
	expectEq(C10.proc.layers.snapLinks.spark, true, "snap dropped when reduced")
	expectEq(C10.impact.layers.core.flash, true, "flash kept readable")
	expectEq(C10.impact.layers.glow.low, "skip", "glow skipped on Low")
	for _, phase in PHASES do
		for lname, layer in phase.layers do
			expect(layer.kind ~= "mesh", lname .. " not a mesh")
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, lname .. " ends transparent")
				expect(#tr <= 4, lname .. " <= 4 keys")
			end
		end
	end
end)
