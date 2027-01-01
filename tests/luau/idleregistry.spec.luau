-- IdleRegistry: ONE persistent idle per die key (docs/DICE_IDLE_PERSISTENT.md): idempotent Create, seamless swap on a changed
-- sig / anchor, Remove on every reason, no duplicates after N resyncs, leak count 0 after a wipe; plus the steady-layer predicate.
local Dice = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects.Dice
local IdleRegistry = require(Dice.IdleRegistry)

-- A start function that counts live handles (started - cancelled).
local function rig()
	local r = { started = 0, cancelled = 0, order = {} }
	function r.start(tag: string)
		return function()
			r.started += 1
			table.insert(r.order, "start:" .. tag)
			return function()
				r.cancelled += 1
				table.insert(r.order, "cancel:" .. tag)
			end
		end
	end
	function r.live()
		return r.started - r.cancelled
	end
	return r
end

test("Create is idempotent: the same key and sig starts once, however many resyncs", function()
	local reg, r = IdleRegistry.new(), rig()
	for _ = 1, 50 do
		reg.Create("1:3", "C01|Full", r.start("a"), "anchorA")
	end
	expectEq(r.started, 1, "one idle started after 50 resyncs")
	expectEq(r.live(), 1, "one live handle")
	expectEq(reg.Stats().live, 1, "one registry entry")
end)

test(
	"a changed sig (tier / quality) or anchor swaps once: the new idle is up before the old one is cancelled",
	function()
		local reg, r = IdleRegistry.new(), rig()
		reg.Create("1:3", "C01|Full", r.start("full"), "a")
		reg.Create("1:3", "C01|Low", r.start("low"), "a")
		reg.Create("1:3", "C01|Low", r.start("low2"), "a")
		expectEq(r.started, 2, "one rebuild for the quality change, none for the repeat")
		expectEq(r.order[2], "start:low", "new first")
		expectEq(r.order[3], "cancel:full", "old second")
		reg.Create("1:3", "C01|Low", r.start("moved"), "b") -- the die's anchor part was rebuilt
		expectEq(r.live(), 1, "still one live idle")
		expectEq(reg.Stats().reasons.swap, 2, "two swaps counted")
	end
)

test("Remove on every reason cancels the handle once and is idempotent", function()
	local reg, r = IdleRegistry.new(), rig()
	local reasons =
		{ "sell", "merge", "wipe", "swap", "resync", "clear", "match_end", "leave", "reset", "quality", "moved_out" }
	for i, reason in reasons do
		local key = "1:" .. i
		reg.Create(key, "C01|Full", r.start(key))
		expect(reg.Remove(key, reason), "removed for " .. reason)
		expect(not reg.Remove(key, reason), "second remove is a no-op for " .. reason)
		expect(not reg.Has(key), "gone after " .. reason)
		expectEq(reg.Stats().reasons[reason], 1, "reason counted: " .. reason)
	end
	expectEq(r.live(), 0, "no handle left running")
	expectEq(reg.Stats().leaks, 0, "no leaks")
end)

test("a merge consumes two dice and rebuilds the survivor: no duplicate, leak count 0", function()
	local reg, r = IdleRegistry.new(), rig()
	reg.Create("1:1", "C01|Full", r.start("a"))
	reg.Create("1:2", "C01|Full", r.start("b"))
	reg.Remove("1:1", "merge")
	reg.Remove("1:2", "merge")
	reg.Create("1:2", "C02|Full", r.start("c")) -- the merged die is another type
	expectEq(reg.Stats().live, 1, "one idle for the merged die")
	expectEq(r.live(), 1, "one running")
	reg.RemoveAll("match_end")
	expectEq(r.live(), 0, "nothing running after the match")
end)

test("boss wipe of the whole board leaves zero idles and zero leaks", function()
	local reg, r = IdleRegistry.new(), rig()
	for cell = 1, 15 do
		reg.Create("1:" .. cell, "L01|Full", r.start(tostring(cell)))
	end
	expectEq(reg.Stats().live, 15, "15 dice idle")
	expectEq(reg.RemoveAll("wipe"), 15, "wipe removes all 15")
	expectEq(reg.RemoveAll("wipe"), 0, "RemoveAll is idempotent")
	local st = reg.Stats()
	expectEq(st.live, 0, "no entries")
	expectEq(st.outstanding, 0, "no outstanding handles")
	expectEq(st.leaks, 0, "no leaks")
	expectEq(r.live(), 0, "no handle running")
end)

test("a refused start keeps the entry and Step retries it; no double start once it plays", function()
	local now = 0
	local reg = IdleRegistry.new(function()
		return now
	end)
	local attempts, cancelled = 0, 0
	local function start()
		attempts += 1
		if attempts < 3 then
			return nil -- pool / budget refused
		end
		return function()
			cancelled += 1
		end
	end
	reg.Create("1:1", "C01|Full", start)
	expectEq(attempts, 1, "first try")
	reg.Create("1:1", "C01|Full", start)
	expectEq(attempts, 1, "a resync does not retry before the delay")
	now = 2.5
	reg.Step(now)
	expectEq(attempts, 2, "retry after RETRY_S")
	now = 5
	reg.Step(now)
	expectEq(attempts, 3, "second retry plays")
	now = 100
	reg.Step(now)
	expectEq(attempts, 3, "a playing idle is never restarted by Step (no periodic restart)")
	reg.Remove("1:1", "sell")
	expectEq(cancelled, 1, "cancelled once")
	expectEq(reg.Stats().leaks, 0, "no leaks")
end)

test("isSteady: decal-type layers are one steady element, streams stay rate based", function()
	local ring = { kind = "emitter", role = "RING", rate = 0.6, lifetime = 2, speed = 0.01 }
	expect(IdleRegistry.isSteady(ring), "ground ring")
	expect(IdleRegistry.isSteady({ kind = "emitter", role = "GLOW", rate = 1.5, lifetime = 2 }), "pool glow")
	expect(
		IdleRegistry.isSteady({ kind = "emitter", role = "CORE", rate = 1.5, lifetime = 2, speed_range = { 0, 0 } }),
		"core halo"
	)
	expect(
		not IdleRegistry.isSteady({ kind = "emitter", role = "SPARKS", rate = 1, lifetime = 2 }),
		"motes are a stream"
	)
	expect(
		not IdleRegistry.isSteady({ kind = "emitter", role = "SMOKE-DUST", rate = 1, lifetime = 2 }),
		"smoke is a stream"
	)
	expect(
		not IdleRegistry.isSteady({ kind = "emitter", role = "GLOW", rate = 1.5, lifetime = 2, speed = 1.2 }),
		"drifting glow"
	)
	expect(
		not IdleRegistry.isSteady({ kind = "emitter", role = "CORE", rate = 8, lifetime = 0.8, speed = 2 }),
		"flames"
	)
	expect(not IdleRegistry.isSteady({ kind = "emitter", role = "RING", rate = 4, lifetime = 2 }), "dense ring stream")
	expect(not IdleRegistry.isSteady({ kind = "emitter", role = "RING", count = 1, lifetime = 2 }), "burst-only layer")
	expect(not IdleRegistry.isSteady({ kind = "mesh", role = "RING", rate = 1 }), "mesh layers are not particles")
end)

test("the steady cycle is seamless: the re-emit lands inside the fade-out of the previous particle", function()
	local life, period, fade = IdleRegistry.STEADY_LIFE_S, IdleRegistry.STEADY_PERIOD_S, IdleRegistry.STEADY_FADE
	expect(math.abs(period - (1 - fade) * life) < 1e-6, "period = (1 - fade) x life")
	expect(period < life, "the new particle starts before the old one ends")
end)
