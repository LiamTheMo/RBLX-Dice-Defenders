-- S02 Doomsday profile: schema, ordered timelines, server-value texts (never a literal 10), navy/silver/cyan/violet palette
-- (no red/gold), no mesh layers, uneven ticks/rays, period from the server. NOT covered (Studio): ring and tick reads on the
-- lane, sigil unevenness, bright-ground, phone size, ColorCorrection tint and HP-bar drain (gui path).

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live S02 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local S02 = require(game:GetService("ServerStorage").TestSupport.LegacyS02)

local PHASES = {
	launch = S02.launch,
	impact = S02.impact,
	telegraph = S02.telegraph,
	proc = S02.proc,
	drain = S02.drain,
	status = S02.status,
	merge = S02.merge,
}

test("S02 schema valid", function()
	expectEq(Layers.validateTravel(S02.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	for q = 0, 4 do
		expectEq(Loop.validate(S02.statusPhase(q)), nil, "status q" .. q)
	end
	expectEq(Dice.validate("S02", S02 :: any), nil, "profile")
end)

test("S02 timelines ordered and short, no mesh layers", function()
	for name, phase in PHASES do
		local limit = if name == "merge" then 1800 elseif name == "status" then 11000 else 1200
		for i, e in phase.timeline do
			local layer = phase.layers[e.layer]
			expect(i == 1 or e.t >= phase.timeline[i - 1].t, name .. " non-decreasing")
			expect(e.t + Layers.duration(layer) <= limit, name .. "." .. e.layer .. " ends in time")
			expect(layer.kind ~= "mesh", name .. "." .. e.layer .. " not a mesh")
		end
	end
	expect(S02.launch.timeline[2].t <= 100, "anticipation <= 100 ms")
	expect(S02.impact.layers.flash.lifetime <= 0.1, "flash 1-3 frames")
	expect(S02.proc.layers.flash.lifetime <= 0.1, "strike flash 1-3 frames")
end)

test("S02 texts and period come from server values", function()
	local fmt = S02.proc.layers.label.format
	expectEq(fmt({ pct = 0.10 }), "-10%", "base chunk")
	expectEq(fmt({ pct = 0.105 }), "-10.5%", "class ramp")
	expectEq(fmt({}), nil, "no value, no label")
	expectEq(S02.pctText(0), nil, "zero")
	expectEq(S02.periodSeconds(30), 30, "server period")
	expectEq(S02.periodSeconds(nil), 30, "fallback")
	expectEq(S02.periodSeconds(25), 25, "server wins")
	expectEq(S02.quarter(0, 30), 0, "q0")
	expectEq(S02.quarter(7.5, 30), 1, "q1")
	expectEq(S02.quarter(29, 30), 3, "q3")
	expectEq(S02.quarter(99, 30), 4, "clamped")
end)

test("S02 palette has no red or gold", function()
	for pname, phase in PHASES do
		for lname, layer in phase.layers do
			if layer.kind == "emitter" then
				for _, key in layer.color do
					local c: Color3 = key[2]
					expect(not (c.R > 0.5 and c.R > c.B + 0.1), pname .. "." .. lname .. " not red/gold")
				end
			end
		end
	end
end)

test("S02 uneven ticks and rays, degrade flags, transparency ends at 1", function()
	local I = S02.impact.layers
	expect(I.spikesA.burst + I.spikesB.burst >= 10 and I.spikesA.burst ~= I.spikesB.burst, "uneven starburst")
	local M = S02.merge.layers
	expect(M.raysA.burst ~= M.raysB.burst and M.raysB.burst ~= M.raysC.burst, "uneven merge rays")
	expect(M.raysA.burst + M.raysB.burst + M.raysC.burst ~= 12, "not 12 spokes")
	local T = S02.telegraph.layers
	expect(T.ticksLong.rate ~= T.ticksShort.rate, "two unequal tick rates")
	for pname, phase in PHASES do
		for lname, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, pname .. "." .. lname .. " ends transparent")
				expect(#tr <= 4, pname .. "." .. lname .. " <= 4 keys")
			end
		end
	end
	for name, layer in S02.status.layers do
		expectEq(layer.hold, true, name .. " held")
		expect(layer.window[2] <= 10, name .. " within hold safety")
	end
	expectEq(S02.impact.layers.glow.low, "skip", "glow skipped on Low")
	expect(S02.statusPhase(4).layers.fill.rate > S02.statusPhase(0).layers.fill.rate, "fill follows quarter")
end)
