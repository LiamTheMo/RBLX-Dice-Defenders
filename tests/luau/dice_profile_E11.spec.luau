-- E11 Reaper profile: schema, ordered timelines, ms budgets, server-derived chunk text and ghost, open-arc and
-- diagonal-streak recipes, no star textures, status ring by Reap. NOT covered (Studio): the real look, arc readability,
-- ring plate flat on the ground, hold layers on a live handle, phone and reduced-motion read.

-- The headless prelude does not stub Vector2 (the arc fans use it); a plain {X, Y} table is enough here.
Vector2 = Vector2 or {
	new = function(x: number, y: number)
		return { X = x, Y = y }
	end,
}

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live E11 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local E11 = require(game:GetService("ServerStorage").TestSupport.LegacyE11)

local PHASES = {
	launch = E11.launch,
	windup = E11.windup,
	impact = E11.impact,
	proc = E11.proc,
	status = E11.status,
	merge = E11.merge,
}

local function maxLife(layer: any): number
	local life = layer.lifetime
	return if type(life) == "table" then life[2] else life
end

test("E11 travel, every phase and every status step validate", function()
	expectEq(Layers.validateTravel(E11.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	for reap = 0, 4 do
		expectEq(Loop.validate(E11.statusFor(reap)), nil, "status " .. reap)
	end
end)

test("E11 timelines ordered; one-shots under 1.2 s (merge under 1.8 s); impact streak 1-3 frames", function()
	for name, phase in PHASES do
		for i = 2, #phase.timeline do
			expect(phase.timeline[i].t >= phase.timeline[i - 1].t, name .. " non-decreasing")
		end
		if name ~= "status" then
			local cap = if name == "merge" then 1800 else 1200
			for _, e in phase.timeline do
				local layer = phase.layers[e.layer]
				if layer.kind == "emitter" then
					expect(e.t + maxLife(layer) * 1000 < cap, name .. "." .. e.layer .. " done in time")
				end
			end
		end
	end
	expect(E11.impact.layers.streak.lifetime <= 0.1, "streak flash 1-3 frames")
	expect(E11.launch.timeline[2].t <= 100, "launch anticipation <= 100 ms")
	expectEq(E11.WINDUP_MS, 250, "sheet wind-up")
end)

test("E11 shapes: no star texture, no mesh, diagonal streak, open unequal arcs, 5 same-way swirl", function()
	expectEq(E11.travel.trail, nil, "no trail object")
	for name, phase in PHASES do
		for lname, layer in phase.layers do
			expect(layer.kind ~= "mesh", name .. "." .. lname .. " not a mesh")
			expect(layer.texture ~= "sparkles" and layer.texture ~= "star", name .. "." .. lname .. " no star texture")
		end
	end
	local streak = E11.impact.layers.streak
	expect(streak.rotation[1] >= 20 and streak.rotation[2] <= 70, "diagonal, not axis-aligned")
	expect(streak.squash < -0.8, "swoosh is a stretched quad")
	expect(streak.orientation ~= "VelocityParallel", "angle comes from rotation")
	local sweep, inner = E11.proc.layers.sweep, E11.proc.layers.inner
	expectEq(sweep.spread.Y, 0, "outer arc fans in one plane")
	expectEq(inner.spread.Y, 0, "inner arc fans in one plane")
	expect(sweep.spread.X ~= inner.spread.X, "arc widths differ")
	expect(maxLife(sweep) ~= maxLife(inner), "arc ends do not match")
	local swirl = E11.merge.layers.swirl
	expectEq(swirl.burst, 5, "5 rings")
	expect(swirl.rotSpeed[1] > 0 and swirl.rotSpeed[2] > 0, "all curl one way")
	expectEq(swirl.rotation[2] - swirl.rotation[1], 360, "random start, no fixed 4-fold")
end)

test("E11 chunk text and HP ghost come from the server values", function()
	expectEq(E11.chunkFraction(30, 1000), 0.03, "chunk / maxHp")
	expectEq(E11.chunkFraction(nil, 1000), 0, "no chunk")
	expectEq(E11.chunkFraction(50, 0), 0, "no max hp")
	expectEq(E11.chunkFraction(5000, 1000), 1, "clamped")
	expectEq(E11.chunkText(0.03), "-3%", "class 5")
	expectEq(E11.chunkText(0.036), "-3.6%", "class ramp")
	expectEq(E11.chunkText(0.0075), "-0.8%", "boss quarter")
	expectEq(E11.chunkText(0), nil, "no chunk, no text")
	local fmt = E11.proc.layers.chunk.format
	expectEq(fmt({ chunkFrac = 0.052 }), "-5.2%", "text uses ctx")
	expectEq(fmt({}), nil, "no ctx value, no text")
	local ghost = E11.ghostFor(60, 1000, false) :: any
	expectEq(ghost.fraction, 0.06, "ghost width from server")
	expectEq(ghost.drainMs, 400, "sheet drain")
	expectEq((E11.ghostFor(60, 1000, true) :: any).drainMs, 150, "reduced motion flashes 150 ms")
	expectEq(E11.ghostFor(0, 1000, false), nil, "no chunk, no ghost")
end)

test("E11 status ring follows Reap; plate holds; motes grow with n", function()
	expectEq(E11.statusFor(0).layers.lit, nil, "idle ring has no lit motes")
	expect(E11.statusFor(4).layers.lit.rate > E11.statusFor(1).layers.lit.rate, "more lit, more motes")
	expectEq(E11.statusFor(9).layers.lit.rate, E11.statusFor(4).layers.lit.rate, "clamped to 4")
	for reap = 0, 4 do
		for name, layer in E11.statusFor(reap).layers do
			if layer.hold then
				expectEq(layer.window[1], 0, name .. " window starts at 0")
			end
		end
	end
	expect(E11.statusFor(4).layers.plate.color[1][2] ~= E11.statusFor(0).layers.plate.color[1][2], "plate lights up")
end)

test("E11 degrade flags; transparency ends at 1 with <= 4 keys; no literal percent", function()
	for _, phase in PHASES do
		for lname, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, lname .. " ends transparent")
				expect(#tr <= 4, lname .. " <= 4 keys")
			end
		end
	end
	expectEq(E11.impact.layers.streak.flash, true, "streak kept readable")
	expectEq(E11.proc.layers.sweep.spark, true, "sweep dropped when reduced")
	expectEq(E11.impact.layers.glow.low, "skip", "glow skipped on Low")
	expectEq(E11.launch.layers.gather.low, "skip", "gather skipped on Low")
end)
