-- M02 Eclipse profile (R-044 emitter-only, R-005 moderation): schema, cycle = server 0.4 + 5.0 + 0.5 + 9.1 = 15 s,
-- no mesh layers, no star/ray textures, smooth rings, popup text from server values. NOT covered (Studio): the real look,
-- flat ring orientation, rate-pulse phase (first particle at window open or +1 s), dim cloud overdraw, label placement,
-- phone and reduced-motion read, celestial ring tilt.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live M02 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local M02 = require(game:GetService("ServerStorage").TestSupport.LegacyM02)

local PHASES = {
	launch = M02.launch,
	impact = M02.impact,
	proc = M02.proc,
	pre = M02.pre,
	status = M02.status,
	statusBoss = M02.statusBoss,
	merge = M02.merge,
}
local BANNED = { sparkles = true, flare = true, star = true } -- star/ray textures: R-005 (no spokes, no star)

local function hex(c: any): string
	return ("%02X%02X%02X"):format(
		math.floor(c.R * 255 + 0.5),
		math.floor(c.G * 255 + 0.5),
		math.floor(c.B * 255 + 0.5)
	)
end

local function maxLife(layer: any): number
	local life = layer.lifetime
	return if type(life) == "table" then life[2] else life
end

test("M02 travel and every phase validate, also for other radii and windows", function()
	expectEq(Layers.validateTravel(M02.travel), nil, "travel")
	for name, phase in PHASES do
		expectEq(Loop.validate(phase), nil, name)
	end
	expectEq(Loop.validate(M02.eclipsePhase(M02.reducedRadius, 5)), nil, "reduced radius 6")
	expectEq(Loop.validate(M02.eclipsePhase(12, 8)), nil, "radius 12, window 8")
	expectEq(M02.travel.core, nil, "emitter-only travel: no neon core")
end)

test("M02 cycle matches the server: 0.4 + 5.0 + 0.5 + 9.1 = 15 s", function()
	expectEq(M02.telegraphMs + M02.windowMs + M02.fadeMs + M02.cooldownMs, 15000, "start to start")
	local p = M02.eclipsePhase(9, 5)
	expectEq(p.layers.rim.window[1], 0.4, "rim starts after the telegraph")
	expectEq(p.layers.drift.window[2], 5.4, "embers stop at the window end")
	-- everything has faded by window end + 500 ms (+ a frame)
	for name, layer in p.layers do
		local last = (layer.window and layer.window[2] or 0) + maxLife(layer)
		if layer.burst then
			last = math.max(last, 0.4 + maxLife(layer))
		end
		expect(last <= 5.4 + 1.05, name .. " gone shortly after the fade")
	end
	expectEq(p.layers.dim.window[2] + p.layers.dim.lifetime, 5.9, "dim cloud ends with the 500 ms fade")
	expectEq(M02.eclipsePhase(9, 3).layers.rim.window[2], 3.1, "window follows the server duration")
end)

test(
	"M02 corona is smooth: ring radius from the argument, flat, no star/ray textures anywhere, no mesh layer",
	function()
		expectEq(M02.eclipsePhase(9, 5).layers.rim.size[1][2], 18, "radius 9 = 18 across")
		expectEq(M02.eclipsePhase(6, 5).layers.expand.size[3][2], 12, "reduced radius 6 = 12 across")
		expectEq(M02.proc.layers.rim.orientation, "VelocityPerpendicular", "rim lies flat")
		expect(
			math.abs(M02.proc.layers.pulse.size[2][2] - M02.proc.layers.pulse.size[1][2] - 1.2) < 1e-6,
			"swell +0.6 radius"
		)
		expectEq(M02.proc.layers.dim.lightEmission, 0, "dim is a normal-blend soft cloud, not a glow")
		expectEq(M02.proc.layers.dim.texture, "darkSmoke", "soft cloud texture, never a hard disc")
		local all = { M02.travel.emitters }
		for name, phase in PHASES do
			local list = {}
			for lname, layer in phase.layers do
				expect(layer.kind ~= "mesh" and layer.kind ~= "status", name .. "." .. lname .. " emitter-only")
				table.insert(list, layer)
			end
			table.insert(all, list)
		end
		for _, list in all do
			for _, layer in list do
				if layer.kind == "emitter" then
					expect(BANNED[layer.texture] == nil, "no star/ray texture: " .. tostring(layer.texture))
				end
			end
		end
		expectEq(M02.travel.trail, nil, "comet is a world-space emitter")
	end
)

test(
	"M02 timelines ordered; hit flash 1-3 frames; launch anticipation; one-shots under 1.2 s, merge under 1.8 s",
	function()
		for name, phase in PHASES do
			for i = 2, #phase.timeline do
				expect(phase.timeline[i].t >= phase.timeline[i - 1].t, name .. " non-decreasing")
			end
		end
		for name, phase in { launch = M02.launch, impact = M02.impact, merge = M02.merge } do
			for _, e in phase.timeline do
				local layer = phase.layers[e.layer]
				if layer.kind == "emitter" then
					local limit = if name == "merge" then 1800 else 1200
					expect(e.t + maxLife(layer) * 1000 < limit, name .. "." .. e.layer .. " done in time")
				end
			end
		end
		expect(M02.impact.layers.core.lifetime <= 0.1, "impact flash 1-3 frames")
		expect(M02.merge.layers.core.lifetime <= 0.1, "merge core 1-3 frames")
		expect(M02.launch.timeline[2].t <= 100, "launch anticipation <= 100 ms")
		expectEq(M02.merge.layers.embers.burst, 16, "16 embers")
	end
)

test("M02 pre rings: held, ride the die, two sizes, opposite turns", function()
	expectEq(M02.pre.layers.ringA.size[1][2], 6.0, "ring A 6.0")
	expectEq(M02.pre.layers.ringB.size[1][2], 5.2, "ring B 5.2")
	expect(M02.pre.layers.ringA.rotSpeed * M02.pre.layers.ringB.rotSpeed < 0, "opposite directions")
	for name, layer in M02.pre.layers do
		expectEq(layer.hold, true, name .. " held until cancelled")
		expectEq(layer.lockedToPart, true, name .. " rides the die")
	end
end)

test("M02 popup text comes from the server bonus (class ramp, boss bonus), never +50% / +25% literals", function()
	expectEq(M02.bonusText(0.5), "+50%", "class base")
	expectEq(M02.bonusText(0.57), "+57%", "class ramp")
	expectEq(M02.bonusText(0.25), "+25%", "boss value passed in by the server")
	expectEq(M02.bonusText(nil), nil, "no value, no text")
	expectEq(M02.bonusText(0), nil, "no bonus, no text")
	expectEq(M02.status.layers.label.format({ bonus = 0.58 }), "+58%", "format uses ctx")
	expectEq(M02.statusBoss.layers.label.format({ bonus = 0.28 }), "+28%", "boss format uses ctx")
	expectEq(M02.status.layers.label.format({}), nil, "no ctx value")
	expect(M02.statusBoss.layers.glow.transparency[1][2] > M02.status.layers.glow.transparency[1][2], "boss dimmer")
end)

test("M02 degrade flags; transparency ends at 1 with <= 4 keys; palette is gold/orange/navy only", function()
	local function check(name: string, layer: any)
		if layer.kind == "emitter" then
			local tr = layer.transparency
			expectEq(tr[#tr][2], 1, name .. " ends transparent")
			expect(#tr <= 4, name .. " <= 4 keys")
		end
	end
	for name, phase in PHASES do
		for lname, layer in phase.layers do
			check(name .. "." .. lname, layer)
		end
	end
	for i, layer in M02.travel.emitters do
		check("travel." .. i, layer)
	end
	expectEq(M02.impact.layers.core.flash, true, "hit kept readable")
	expectEq(M02.impact.layers.flecks.spark, true, "flecks dropped when reduced")
	expectEq(M02.proc.layers.drift.spark, true, "embers dropped when reduced")
	expectEq(M02.proc.layers.dim.low, "skip", "dim skipped on Low")
	expectEq(M02.proc.layers.halo.low, "skip", "halo skipped on Low")
	expectEq(M02.launch.layers.gather.low, "skip", "gather skipped on Low")
	expectEq(hex(M02.proc.layers.rim.color[1][2]), "FCD446", "rim starts at sheet yellow")
	expectEq(hex(M02.proc.layers.rim.color[2][2]), "F5C542", "rim mid is sheet gold")
	expectEq(hex(M02.proc.layers.halo.color[2][2]), "FF9F1C", "halo mid is sheet orange")
end)
