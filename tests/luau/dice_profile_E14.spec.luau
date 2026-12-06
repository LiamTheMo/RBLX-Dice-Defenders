-- E14 Surge profile: schema, ordered timelines, server cycle (idle 1600, not the sheet's 2000), one bolt, no ground ring
-- on hit, magenta telegraph, three unequal arcs, server-value buff text. NOT covered (Studio): zigzag read, arc offsets,
-- outline on a die, bright ground, phone and reduced-motion read.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live E14 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local E14 = require(game:GetService("ServerStorage").TestSupport.LegacyE14)

local PHASES = {
	launch = E14.launch,
	impact = E14.impact,
	pre = E14.pre,
	proc = E14.proc,
	status = E14.status,
	warn = E14.warn,
	merge = E14.merge,
}

local function maxLife(layer: any): number
	local life = layer.lifetime
	return if type(life) == "table" then life[2] else life
end

test("E14 schema valid", function()
	expectEq(Layers.validateTravel(E14.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	expectEq(Dice.validate("E14", E14 :: any), nil, "profile")
end)

test("E14 server cycle: 8 s with 1.6 s idle, strike after telegraph", function()
	expectEq(E14.CYCLE_MS, 8000, "cycle")
	expectEq(E14.TELEGRAPH_MS + E14.STRIKE_MS + E14.BUFF_MS + E14.IDLE_MS, E14.CYCLE_MS, "sums to the cycle")
	expectEq(E14.IDLE_MS, 1600, "idle")
	expectEq(E14.WARN_MS, 500, "warn")
	expectEq(E14.pre.layers.outline.dur, 300, "telegraph 0.3 s")
end)

test("E14 timelines ordered, one-shots under 1.2 s, no mesh", function()
	for name, phase in PHASES do
		for i, e in phase.timeline do
			expect(i == 1 or name == "warn" or e.t >= phase.timeline[i - 1].t, name .. " non-decreasing")
			local layer = phase.layers[e.layer]
			expect(layer.kind ~= "mesh", name .. "." .. e.layer .. " not a mesh")
			if name ~= "status" and layer.kind == "emitter" then
				expect(e.t + maxLife(layer) * 1000 < 1200, name .. "." .. e.layer .. " done in time")
			end
		end
	end
	expect(E14.launch.timeline[2].t <= 100, "anticipation <= 100 ms")
	expect(E14.impact.layers.flash.lifetime <= 0.1 and E14.proc.layers.flash.lifetime <= 0.1, "flash 1-3 frames")
end)

test("E14 one bolt: single core in flight, no ground ring on hit, teal not yellow", function()
	local cores = 0
	for _, e in E14.travel.emitters do
		if e.texture == "dot" then
			cores += 1
		end
	end
	expectEq(cores, 1, "one projectile core")
	expectEq(E14.travel.trail, nil, "no second ribbon")
	for name, layer in E14.impact.layers do
		expect(layer.orientation ~= "VelocityPerpendicular", name .. " not flat")
		expect(layer.texture ~= "shockwave" and layer.texture ~= "vortex", name .. " not a ring")
	end
	expect(E14.proc.layers.bolt.burst <= 6, "strike bolt is one streak burst")
	expectEq(
		E14.proc.layers.bolt.color[2][2],
		E14.travel.emitters[2].color[2][2],
		"bolt teal (R-005), same hue as the flight streak"
	)
end)

test("E14 telegraph is a magenta outline; buff ring is three unequal arcs", function()
	expectEq(E14.pre.layers.outline.color, E14.pre.layers.ring.color[2][2], "magenta outline matches its ring")
	local sweeps = {}
	for _, n in { "arcA", "arcB", "arcC" } do
		local l = E14.status.layers[n]
		expectEq(l.hold, true, n .. " held")
		table.insert(sweeps, l.shapePartial)
	end
	expect(sweeps[1] > sweeps[2] and sweeps[2] > sweeps[3] and sweeps[3] > 0, "unequal descending sweeps")
	expect(sweeps[1] + sweeps[2] + sweeps[3] < 1, "gaps remain")
end)

test("E14 buff text from the server speed", function()
	local fmt = E14.status.layers.label.format
	expectEq(fmt({ speed = 0.5 }), "+50%", "base")
	expectEq(fmt({ speed = 0.55 }), "+55%", "class steps")
	expectEq(fmt({}), nil, "no speed, no label")
	expectEq(E14.buffText(0), nil, "zero")
end)

test("E14 degrade flags; transparency ends at 1", function()
	for pname, phase in PHASES do
		for lname, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, pname .. "." .. lname .. " ends transparent")
				expect(#tr <= 4, pname .. "." .. lname .. " <= 4 keys")
			end
		end
	end
	expectEq(E14.impact.layers.smoke.low, "skip", "smoke skipped on Low")
	expectEq(E14.warn.layers.flicker.low, "skip", "flicker skipped on Low")
	expectEq(E14.warn.layers.fade.flash, true, "fade stays readable")
end)
