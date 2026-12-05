-- L09 Nexus profile: schema, ordered short timelines, brief timings, closed 6-ring strands only (no chords), ripple
-- schedule, server-share popup text (never a literal percent), emitter-only (no mesh), degrade flags. NOT covered
-- (Studio): look, aura plate read, highlight pulse, beam colour on bright ground, phone and reduced-motion read.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live L09 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local L09 = require(game:GetService("ServerStorage").TestSupport.LegacyL09)

local PHASES = {
	launch = L09.launch,
	impact = L09.impact,
	status = L09.status,
	merge = L09.merge,
	form = L09.form,
	formThin = L09.formThin,
	relink = L09.relink,
	ripple = L09.ripple,
	fade = L09.fade,
	aura = L09.aura,
	unlink = L09.unlink,
	bounce = L09.bounce,
}

test("L09 schema valid", function()
	expectEq(Layers.validateTravel(L09.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	expectEq(Dice.validate("L09", L09 :: any), nil, "profile")
end)

test("L09 timelines ordered and short; brief timings; no mesh", function()
	expectEq(L09.LINK_MS, 300, "link forms in 0.30 s")
	expectEq(L09.RIPPLE_STEP_MS, 150, "ripple per strand")
	expectEq(L09.RIPPLE_DELAY_MS, 300, "ripple starts 0.30 s after the link forms")
	expectEq(L09.RELINK_MS, 250, "re-link")
	expectEq(L09.form.layers.core.width[3][1], 300, "strand grows in 300 ms")
	expectEq(L09.relink.layers.core.width[3][1], 250, "relink grows in 250 ms")
	for name, phase in PHASES do
		local sustained = name == "status" or name == "aura" or name == "form" or name == "formThin" or name == "relink"
		local limit = if name == "merge" then 1800 else 1200
		for i, e in phase.timeline do
			local layer = phase.layers[e.layer]
			expect(i == 1 or e.t >= phase.timeline[i - 1].t, name .. " non-decreasing")
			expect(layer.kind ~= "mesh" and layer.kind ~= "status", name .. "." .. e.layer .. " emitter-style only")
			if not sustained then -- held / refreshed layers last until the caller ends them
				expect(e.t + Layers.duration(layer) <= limit, name .. "." .. e.layer .. " ends in time")
			end
		end
	end
	expect(L09.impact.layers.head.lifetime <= 0.1, "flash 1-3 frames")
	expect(L09.launch.timeline[2].t <= 100, "anticipation <= 100 ms")
end)

test("L09 strands are a closed ring of neighbours, never chords or a star polygon", function()
	for n = 3, 6 do
		local edges = L09.edges(n)
		expectEq(#edges, n, "ring of " .. n)
		for i, e in edges do
			expectEq(e[1], i, "from " .. i)
			expectEq(e[2], i % n + 1, "to the next member only")
		end
	end
	expectEq(#L09.edges(2), 1, "two members, one strand")
	expectEq(#L09.edges(1), 0, "one member, none")
	expectEq(#L09.edges(9), 6, "capped at 6 links")
end)

test("L09 ripple runs strand by strand 150 ms apart, delayed 300 ms only on formation", function()
	local formed = L09.rippleSchedule(6, true)
	local old = L09.rippleSchedule(6, false)
	expectEq(#formed, 6, "six strands")
	expectEq(formed[1].t, 300, "first after 0.30 s")
	expectEq(formed[6].t, 300 + 5 * 150, "last")
	expectEq(old[1].t, 0, "existing web ripples at hit time")
	expectEq(old[2].t, 150, "step")
end)

test("L09 popup text comes from the server share, never a literal 15%", function()
	expect(math.abs(L09.shareFraction(0.15, 6, nil) - 0.15) < 1e-9, "class 6: base")
	expect(math.abs(L09.shareFraction(0.15, 7, nil) - 0.16) < 1e-9, "class 7: +0.01")
	expect(math.abs(L09.shareFraction(0.15, 10, nil) - 0.19) < 1e-9, "class 10")
	expect(math.abs(L09.shareFraction(0.15, 10, 0.5) - 0.095) < 1e-9, "brute half")
	local fmt = L09.ripple.layers.label.format
	expectEq(fmt({ share = 0.16 }), "16%", "ctx.share")
	expectEq(fmt({ share = 0.33 }), "33%", "any server value")
	expectEq(fmt({}), nil, "no share, no label")
	expectEq(L09.shareText(0), nil, "zero share")
	expect(
		L09.shouldRipple(0.15, false) and not L09.shouldRipple(0.15, true) and not L09.shouldRipple(nil, false),
		"gate"
	)
end)

test("L09 degrade flags, thin Brute strand, hold layers, transparency ends at 1", function()
	for pname, phase in PHASES do
		for lname, layer in phase.layers do
			if layer.kind == "emitter" then
				local tr = layer.transparency
				expectEq(tr[#tr][2], 1, pname .. "." .. lname .. " ends transparent")
				expect(#tr <= 4, pname .. "." .. lname .. " <= 4 keys")
			end
		end
	end
	for name, layer in L09.aura.layers do
		expectEq(layer.hold, true, name .. " held")
	end
	expectEq(L09.status.layers.node.hold, true, "status node held")
	expectEq(L09.status.layers.outline.dur, 2000, "highlight at the 2 s engine cap")
	expect(L09.formThin.layers.edge.width[3][2] < L09.form.layers.edge.width[3][2], "Brute strand thinner")
	expectEq(L09.impact.layers.smoke.low, "skip", "smoke skipped on Low")
	expectEq(L09.form.layers.bloom.low, "skip", "bloom skipped on Low")
	expectEq(L09.impact.layers.head.flash, true, "flash kept readable")
end)
