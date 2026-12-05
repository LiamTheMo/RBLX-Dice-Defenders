-- L10 Prism profile: schema, ordered timelines, R-005 moderation (no rainbow/triangle/mesh), beams and lock follow the
-- server Pr.cells / Pr.lk. NOT covered (Studio): look, beam gradient read, crystal read, phone read, bright ground.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live L10 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local L10 = require(game:GetService("ServerStorage").TestSupport.LegacyL10)

local PHASES = {
	launch = L10.launch,
	impact = L10.impact,
	charge = L10.charge,
	fan = L10.fan,
	proc = L10.proc,
	status = L10.status,
	accent = L10.accent,
	merge = L10.merge,
}

test("L10 schema valid", function()
	expectEq(Layers.validateTravel(L10.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	expectEq(Dice.validate("L10", L10 :: any), nil, "profile")
end)

test("L10 timelines ordered and short; no mesh layers", function()
	for name, phase in PHASES do
		if name ~= "status" and name ~= "accent" then
			local limit = if name == "merge" then 1800 else 1200
			for i, e in phase.timeline do
				expect(i == 1 or e.t >= phase.timeline[i - 1].t, name .. " non-decreasing")
				expect(e.t + Layers.duration(phase.layers[e.layer]) <= limit, name .. "." .. e.layer .. " ends in time")
			end
		end
		for lname, layer in phase.layers do
			expect(layer.kind ~= "mesh", name .. "." .. lname .. " no mesh")
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, name .. "." .. lname .. " ends transparent")
				expect(#tr <= 4, name .. "." .. lname .. " <= 4 keys")
			end
		end
	end
	for _, e in L10.travel.emitters do
		expectEq(e.kind, "emitter", "travel emitter")
	end
	expectEq(L10.travel.core, nil, "no neon core fallback")
end)

local function hex(c: Color3): string
	return ("%02x%02x%02x"):format(
		math.floor(c.R * 255 + 0.5),
		math.floor(c.G * 255 + 0.5),
		math.floor(c.B * 255 + 0.5)
	)
end

test("L10 moderation R-005: gradient beams, no rainbow, no triangle, no stripes", function()
	local hues = {}
	for _, name in { "bloom", "edge", "core" } do
		local b = L10.fan.layers[name]
		expectEq(b.kind, "beam", name)
		expect(b.dur <= L10.FAN_MS, name .. " lasts the 150 ms fan")
		hues[hex(b.color)] = true
	end
	expectEq(hex(L10.fan.layers.bloom.color), "7c4dff", "violet bloom")
	expectEq(hex(L10.fan.layers.core.color), "ffffff", "white core")
	expectEq(hex(L10.fan.layers.edge.color), "ff8af4", "pink edge")
	local allowed = { ["c9a8ff"] = true, ["ff8af4"] = true, ["7c4dff"] = true, ["ffffff"] = true, ["2a1766"] = true }
	local function check(label: string, layer: any)
		local c = layer.color
		if c.R ~= nil then
			expect(allowed[hex(c)], label .. " palette")
		else
			for _, key in c do
				expect(allowed[hex(key[2])], label .. " palette")
			end
		end
	end
	for name, phase in PHASES do
		for lname, layer in phase.layers do
			check(name .. "." .. lname, layer)
			local tex = layer.texture
			expect(tex == nil or tex ~= "arrow" and tex ~= "stripe" and tex ~= "triangle", lname .. " texture")
		end
	end
	for i, e in L10.travel.emitters do
		check("travel" .. i, e)
	end
	-- the one ring-shaped layer set is a flat ring, never a fan: no accent layer uses a flat orientation
	for lname, layer in L10.accent.layers do
		expect(layer.orientation ~= "VelocityPerpendicular", lname .. " accent not flat")
	end
	expectEq(L10.merge.layers.rays.burst, 16, "round rays")
end)

test("L10 cells and lock follow the server markers", function()
	expectEq(#L10.cells({ cells = { 1, 2 } }), 2, "two cells")
	expectEq(#L10.cells({ cells = { 1, 2, 3, 4, 5 } }), 5, "five cells, no fixed cross")
	expectEq(#L10.cells({}), 0, "no cells")
	expectEq(#L10.cells(nil), 0, "no marker")
	expectEq(L10.lockMs({ t = 100, lk = { 3, 110 } }), 10000, "10 s lock from the marker")
	expectEq(L10.lockMs({ t = 100, lk = { 3, 104.5 } }), 4500, "server decides length")
	expectEq(L10.lockMs({ t = 100 }), nil, "no lock, no cue")
	expectEq(L10.lockMs({ t = 100, lk = { 3, 99 } }), nil, "expired")
	expectEq(L10.lockText(10000), "10 s", "text from ms")
	expectEq(L10.lockText(4500), "5 s", "text rounds")
	expectEq(L10.lockText(nil), nil, "no text")
	expectEq(L10.status.layers.label.format({ lockMs = 7000 }), "7 s", "label uses ctx")
	expectEq(L10.status.layers.label.format({}), nil, "no ctx no label")
end)

test("L10 hold layers, degrade flags", function()
	for _, phase in { L10.status, L10.accent } do
		for name, layer in phase.layers do
			if layer.kind == "emitter" then
				expectEq(layer.hold, true, name .. " held")
				expect(layer.window ~= nil, name .. " window")
			end
		end
	end
	expectEq(L10.launch.layers.gather.low, "skip", "gather skipped on Low")
	expectEq(L10.fan.layers.bloom.low, "skip", "bloom beam skipped on Low")
	expectEq(L10.impact.layers.smoke.low, "skip", "smoke skipped on Low")
	expectEq(L10.impact.layers.rays.spark, true, "rays drop under reduced motion")
	expectEq(L10.proc.layers.flash.flash, true, "flash kept readable")
	expectEq(L10.charge.layers.gather.low, "halve", "charge motes halved on Low")
end)
