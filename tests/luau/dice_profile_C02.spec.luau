-- C02 Needle profile (stage P): schema, timeline order, texts from server values, pool baseline. The profile is
-- required directly (the registry line in Dice/init.luau belongs to the framework owner). NOT covered (Studio):
-- the glow/spark look, claw streaks, label placement, phone and reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The live C02 is schema 2 (dicevfxprofiles.spec); this keeps the old emitter-style profile as a fixture.
local C02 = require(game:GetService("ServerStorage").TestSupport.LegacyC02)

local AT = {}

local function newHost(phone)
	local FxCore = require(Effects.FxCore)
	local host = { texts = {}, loop = nil }
	local function pool(max)
		return FxCore.newPool(function()
			return { Size = Vector3.new(1, 1, 1), Transparency = 1, Parent = {}, Enabled = false, Rate = 0 }
		end, function(e)
			e.Parent = nil
			e.Enabled = false
			e.Rate = 0
		end, max)
	end
	host.emitters = pool(FxCore.EMITTER_POOL_MAX)
	host.parts = pool(8)
	host.sched = FxCore.newScheduler(function(step)
		host.loop = step
		return function()
			host.loop = nil
		end
	end, FxCore.GLOBAL_CAP)
	function host.Emitter(_, props)
		local e = host.emitters.borrow()
		if e then
			for k, v in props do
				e[k] = v
			end
		end
		return e
	end
	function host.SetEmitter(e, name, v)
		e[name] = v
	end
	function host.Emit() end
	function host.ReleaseEmitter(e)
		host.emitters.release(e)
	end
	function host.Part()
		return host.parts.borrow()
	end
	function host.Release(p)
		host.parts.release(p)
	end
	function host.FaceCamera(cf)
		return cf
	end
	function host.Text(s)
		table.insert(host.texts, s)
	end
	function host.Tier(reduced)
		return FxCore.tier(reduced, phone == true)
	end
	function host.Limiter(max)
		return FxCore.newLimiter(max)
	end
	function host.Run(update, onEnd, limiter)
		return host.sched.run(update, onEnd, limiter)
	end
	function host.advance(seconds, dt)
		for _ = 1, math.ceil(seconds / dt) do
			if host.loop then
				host.loop(dt)
			end
		end
	end
	Layers.setHost(host)
	return host
end

local function ctx(extra)
	local c = { cf = AT, dieSize = 4, parent = {}, reducedMotion = false }
	for k, v in extra or {} do
		c[k] = v
	end
	return c
end

test("C02 schema: all phases validate, profile passes the registry check", function()
	for _, name in { "launch", "impact", "proc" } do
		expectEq(Loop.validate((C02 :: any)[name]), nil, name)
	end
	expectEq(Layers.validateTravel(C02.travel), nil, "travel")
	expectEq(Dice.validate("C02", C02), nil, "profile")
end)

test("C02 is emitter-only: no mesh layers, timelines ordered, impact gone by 600 ms", function()
	for name, phase in { launch = C02.launch, impact = C02.impact, proc = C02.proc } do
		local last = 0
		for _, entry in phase.timeline do
			local layer = phase.layers[entry.layer]
			expect(layer.kind == "emitter" or layer.kind == "text", name .. ": no mesh/beam layers")
			expect(entry.t >= last, "non-decreasing")
			last = entry.t
			expect(entry.t + Layers.duration(layer) <= 600 + 1, name .. " ends by 600 ms")
		end
	end
	expect(C02.proc.layers.rays ~= nil and C02.impact.layers.rays == nil, "rays only on the proc")
	expect(C02.proc.layers.claws ~= nil and C02.impact.layers.claws == nil, "claws only on the proc")
	expect(C02.impact.layers.flash.lifetime <= 0.1, "core flash is 1-3 frames to 100 ms")
	for _, phase in { C02.launch, C02.impact, C02.proc } do
		for _, layer in phase.layers do
			if layer.kind == "emitter" then
				local keys = layer.transparency
				expectEq(keys[#keys][2], 1, "transparency ends at 1")
			end
		end
	end
end)

test("C02 proc text comes from the server value only", function()
	expectEq(C02.procText(75), "+75", "server flat")
	expectEq(C02.procText(112.4), "+112", "class-scaled value")
	expectEq(C02.procText(nil), nil, "no value, no text")
	expectEq(C02.procText(0), nil, "zero, no text")
	local host = newHost()
	Loop.run(C02.proc, ctx({ procFlat = 90 }), host)
	host.advance(0.1, 0.01) -- the label fires with the impact at +60 ms
	expectEq(host.texts[1], "+90", "label built from ctx")
	host.advance(1, 0.02)
	local quiet = newHost()
	Loop.run(C02.proc, ctx(), quiet)
	quiet.advance(1, 0.02)
	expectEq(#quiet.texts, 0, "no value: no label")
end)

test("C02 pools return to baseline, cancel releases, Low tier keeps the core glow", function()
	local host = newHost()
	for _, phase in { C02.impact, C02.proc } do
		local t1, t2 = host.emitters.total(), host.parts.total()
		for _ = 1, 10 do
			Loop.run(phase, ctx(), host)
			host.advance(1, 0.02)
		end
		expectEq(host.emitters.live() + host.parts.live() + host.sched.live(), 0, "baseline")
		expect(host.emitters.total() <= math.max(t1, 6) and host.parts.total() <= math.max(t2, 1), "pools did not grow")
	end
	local cancel = Loop.run(C02.proc, ctx(), host)
	host.advance(0.05, 0.01)
	expect(host.emitters.live() > 0, "emitters live")
	cancel()
	expectEq(host.emitters.live() + host.parts.live() + host.sched.live(), 0, "cancel released all")
	local low = newHost(true)
	Loop.run(C02.impact, ctx(), low)
	expectEq(low.emitters.live(), 3, "Low: flash, glow, sparks (dust skipped)")
	low.advance(1, 0.02)
	local reduced = newHost()
	Loop.run(C02.proc, ctx({ reducedMotion = true }), reduced)
	reduced.advance(0.01, 0.01)
	expectEq(reduced.emitters.live(), 3, "reduced motion: charge, flash, glow kept; sparks, claws, rays dropped")
	reduced.advance(1, 0.02)
end)
