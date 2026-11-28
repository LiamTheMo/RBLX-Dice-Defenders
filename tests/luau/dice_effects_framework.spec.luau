-- Effects/Dice framework (stage P): profile schema, timeline ordering and late-start planning, pool accounting with a
-- fake host. NOT covered here (needs a Studio playtest in the Test Place): real ParticleEmitter/MeshPart/Beam/Trail/Highlight
-- instances (and that the engine honours Shape/EmissionDirection/LockedToPart), the carrier part, the C01 look, camera facing, the floating "+5%" label, phone and reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local FxCore = require(Effects.FxCore)
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)

local AT = {} -- stands in for a CFrame

-- Fake host: emitters, mesh parts, one shared loop, all from the same FxCore pool/scheduler the game uses.
local function fakeHost(phone)
	local host = { texts = {}, loop = nil, made = {} }
	local function newPool(max)
		return FxCore.newPool(function()
			return { Size = Vector3.new(1, 1, 1), Transparency = 1, Parent = {}, Enabled = false, Rate = 0, att = {} }
		end, function(e)
			e.Parent = nil
			e.att.Parent = nil
			e.Enabled = false
			e.Rate = 0
		end, max)
	end
	host.emitters = newPool(FxCore.EMITTER_POOL_MAX)
	host.parts = newPool(8)
	host.trails = newPool(8)
	host.carriers = newPool(4)
	host.highlights = newPool(40)
	host.sched = FxCore.newScheduler(function(step)
		host.loop = step
		return function()
			host.loop = nil
		end
	end, FxCore.GLOBAL_CAP)
	function host.Emitter(_, props)
		local e = host.emitters.borrow()
		if e then
			e.Emitted = 0
			table.insert(host.made, e)
			for k, v in props do
				e[k] = v
			end
		end
		return e
	end
	function host.SetEmitter(e, name, v)
		e[name] = v
	end
	function host.Emit(e, n)
		e.Emitted += n
	end
	function host.ReleaseEmitter(e)
		host.emitters.release(e)
	end
	function host.Part(_, props)
		local p = host.parts.borrow()
		if p then
			p.Color = props.Color
		end
		return p
	end
	function host.Carrier()
		host.lastCarrier = host.carriers.borrow()
		return host.lastCarrier
	end
	function host.ReleaseCarrier(p)
		host.carriers.release(p)
	end
	function host.Highlight()
		host.lastHighlight = host.highlights.borrow()
		return host.lastHighlight
	end
	function host.ReleaseHighlight(hl)
		host.highlights.release(hl)
	end
	function host.Release(p)
		host.parts.release(p)
	end
	function host.FaceCamera(cf)
		return cf
	end
	function host.CFrameAt(p)
		return p
	end
	function host.Trail()
		return host.trails.borrow()
	end
	function host.ReleaseTrail(t)
		host.trails.release(t)
	end
	function host.Text(s, color, _, dur)
		table.insert(host.texts, { s = s, dur = dur })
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

test("registry: every profile validates, ids match the registry key", function()
	local n = 0
	for id, profile in Dice.profiles do
		n += 1
		expectEq(Dice.validate(id, profile), nil, id .. " valid")
	end
	expect(n >= 1, "at least the pilot")
	expect(Dice.Get("C01") ~= nil and Dice.Get("C99") == nil, "Get")
end)

test("dual lookup: C01 resolves to the new profile, an unmigrated die to the old style, junk to nil", function()
	expectEq((Dice.Lookup("C01")), "new", "C01 new")
	Dice.legacySources = { -- the headless runner cannot load ProjectileStyles
		function()
			return { C09 = { name = "old" } }
		end,
	}
	expectEq((Dice.Lookup("C06")), "new", "C06 registered")
	expectEq((Dice.Lookup("C09")), "old", "C09 still on the old styles")
	expectEq((Dice.Lookup("Z99")), nil, "unknown")
	local handled = Dice.Play("C09", "impact", ctx())
	expectEq(handled, false, "unmigrated die: caller uses the old path")
end)

test("schema rejects bad layers, bad ids, unordered timelines", function()
	local function phase(layer, tl)
		return { layers = { a = layer }, timeline = tl or { { t = 0, layer = "a" } } }
	end
	local mesh = { kind = "mesh", mesh = "Fx_Star4", dur = 100, size = { { 0, 1 }, { 100, 2 } } }
	expectEq(Loop.validate(phase(mesh)), nil, "good mesh")
	expect(Loop.validate(phase({ kind = "mesh", mesh = "Nope", dur = 100, size = 1 })) ~= nil, "unknown mesh")
	expect(Loop.validate(phase({ kind = "mesh", mesh = "Fx_Star4", dur = 0, size = 1 })) ~= nil, "zero dur")
	expect(Loop.validate(phase({ kind = "blob" })) ~= nil, "unknown kind")
	expect(Loop.validate(phase({ kind = "emitter", texture = "http://x" })) ~= nil, "non built-in texture")
	expect(Loop.validate(phase({ kind = "text" })) ~= nil, "text needs format")
	expect(Loop.validate(phase(mesh, { { t = 0, layer = "zzz" } })) ~= nil, "unknown layer ref")
	expect(Loop.validate(phase(mesh, { { t = 50, layer = "a" }, { t = 10, layer = "a" } })) ~= nil, "unordered")
	local profile = { id = "C02", name = "x", impact = phase(mesh) }
	expect(Dice.validate("C01", profile) ~= nil, "id/key mismatch")
	expect(Dice.validate("x1", { id = "x1", name = "x", impact = phase(mesh) }) ~= nil, "bad id regex")
	expect(Dice.validate("C01", { id = "C01", name = "x" }) ~= nil, "no phase")
end)

test("plan: late start shifts fire times earlier and drops finished layers", function()
	local impact = Dice.Get("C01").impact
	local full = Loop.plan(impact, 0)
	expectEq(#full, 6, "all six emitter layers at age 0")
	for i = 2, #full do
		expect(full[i].t >= full[i - 1].t, "non-decreasing")
	end
	local late = Loop.plan(impact, 100)
	expectEq(#late, 5, "60 ms core flash already over at age 100; cross/halo/chips/dust still live")
	expect(late[1].t == 0, "fire time clamps at 0")
	expectEq(#Loop.plan(impact, 5000), 0, "everything over")
	local shifted = Loop.plan({
		layers = { a = { kind = "mesh", mesh = "Fx_Star4", dur = 100, size = 1 } },
		timeline = { { t = 150, layer = "a" } },
	}, 100)
	expectEq(shifted[1].t, 50, "t - age")
end)

test("C01 bonus text comes from the server multiplier only", function()
	local C01 = Dice.Get("C01")
	expectEq(C01.bonusText(1.05), "+5%", "Config vsKind 1.05")
	expectEq(C01.bonusText(1.2), "+20%", "follows the server value")
	expectEq(C01.bonusText(1), nil, "no bonus, no text")
	expectEq(C01.bonusText(nil), nil, "no value, no text")
end)

test("C01 reworked: launch/impact are emitter-only, the label lives in proc", function()
	local C01 = Dice.Get("C01")
	for _, phase in { C01.launch, C01.impact } do
		for name, layer in phase.layers do
			expectEq(layer.kind, "emitter", name .. " kind")
		end
	end
	expectEq(C01.proc.layers.bonus.kind, "text", "label in proc")
end)

test("C01 impact: pool accounting returns to baseline, repeated plays create nothing new", function()
	local host = fakeHost()
	local impact = Dice.Get("C01").impact
	local cancel = Loop.run(impact, ctx(), host)
	expect(cancel ~= nil, "playing")
	expectEq(host.emitters.live(), 6, "six emitter layers borrowed")
	expectEq(host.parts.live(), 0, "no mesh parts")
	host.advance(1, 0.02)
	expectEq(host.emitters.live(), 0, "emitters returned")
	expectEq(host.sched.live(), 0, "loop idle")
	local totalE = host.emitters.total()
	for _ = 1, 20 do
		Loop.run(impact, ctx(), host)
		host.advance(1, 0.02)
	end
	expectEq(host.emitters.total(), totalE, "emitter pool did not grow")
	expectEq(host.emitters.live(), 0, "baseline")
end)

test("C01 proc: label text from the server multiplier, motes borrowed and returned", function()
	local host = fakeHost()
	Loop.run(Dice.Get("C01").proc, ctx({ vsMult = 1.05 }), host)
	expectEq(host.emitters.live(), 1, "motes")
	host.advance(0.1, 0.01)
	expectEq(#host.texts, 1, "one label")
	expectEq(host.texts[1].s, "+5%", "label text")
	host.advance(1, 0.02)
	expectEq(host.emitters.live(), 0, "returned")
end)

test("cancel mid-flight releases everything at once", function()
	local host = fakeHost()
	local cancel = Loop.run(Dice.Get("C01").impact, ctx(), host)
	host.advance(0.05, 0.01)
	expect(host.emitters.live() > 0, "something live")
	cancel()
	expectEq(host.emitters.live(), 0, "emitters back")
	expectEq(host.sched.live(), 0, "loop idle")
end)

test("late start skips the expired flash: five layers are borrowed at age 100", function()
	local host = fakeHost()
	Loop.run(Dice.Get("C01").impact, ctx({ ageMs = 100 }), host)
	expectEq(host.emitters.live(), 5, "core flash dropped")
	host.advance(1, 0.02)
	expectEq(host.emitters.live(), 0, "returned")
end)

test("Low tier and reduced motion scale through FxCore.scaleCount", function()
	local launch = Dice.Get("C01").launch
	local high = fakeHost(false)
	Loop.run(launch, ctx(), high)
	expectEq(high.emitters.live(), 2, "gather + ticks on High")
	high.advance(1, 0.05)
	local low = fakeHost(true)
	expectEq(Loop.run(launch, ctx(), low), nil, "both launch layers are low=skip: nothing on a phone")
	expectEq(low.emitters.live(), 0, "none borrowed")
	local reducedHost = fakeHost(false)
	Loop.run(Dice.Get("C01").impact, ctx({ reducedMotion = true }), reducedHost)
	expectEq(reducedHost.emitters.live(), 3, "core + two cross arms: halo is low=skip, chips/dust are spark")
	reducedHost.advance(1, 0.02)
	expectEq(reducedHost.emitters.live(), 0, "returned")
end)

test("mesh part pool cap: a failed borrow drops the layer, never errors, nothing leaks", function()
	local host = fakeHost()
	local held = {}
	for _ = 1, 8 do
		table.insert(held, host.parts.borrow())
	end
	local phase = {
		layers = {
			ring = { kind = "mesh", mesh = "Fx_Ring", dur = 100, size = 1 },
			text = {
				kind = "text",
				dur = 100,
				format = function()
					return "x"
				end,
			},
		},
		timeline = { { t = 0, layer = "ring" }, { t = 0, layer = "text" } },
	}
	local cancel = Loop.run(phase, ctx(), host)
	host.advance(0.2, 0.02)
	expect(cancel ~= nil, "text still ran")
	expectEq(#host.texts, 1, "label shown")
	expectEq(host.parts.live(), 8, "only the externally held parts remain")
	for _, p in held do
		host.parts.release(p)
	end
end)

test("registry holds C01..C08; extra phases validate, bad ones are rejected", function()
	for i = 1, 8 do
		expect(Dice.Get(("C0%d"):format(i)) ~= nil, "C0" .. i)
	end
	local mesh = { kind = "mesh", mesh = "Fx_Star4", dur = 100, size = 1 }
	local phase = { layers = { a = mesh }, timeline = { { t = 0, layer = "a" } } }
	for _, name in { "pre", "proc", "status", "merge" } do
		expectEq(Dice.validate("C01", { id = "C01", name = "x", [name] = phase }), nil, name .. " phase validates")
	end
	expect(Dice.validate("C01", { id = "C01", name = "x", bogus = phase }) ~= nil, "unknown phase name is not a phase")
	local travel = { speed = 100, core = { color = AT, size = 0.5 } }
	expectEq(Dice.validate("C01", { id = "C01", name = "x", travel = travel }), nil, "travel alone is enough")
	expect(Dice.validate("C01", { id = "C01", name = "x", travel = { speed = 0, core = travel.core } }) ~= nil, "speed")
	expect(Dice.validate("C01", { id = "C01", name = "x", travel = { speed = 1 } }) ~= nil, "core or emitters required")
	expect(
		Dice.validate("C01", { id = "C01", name = "x", travel = { speed = 1, core = travel.core, fadeIn = 2 } }) ~= nil,
		"fadeIn"
	)
	expect(Layers.validate({ kind = "mesh", mesh = "Fx_Ring", dur = 100, size = 1, flat = 1 }) ~= nil, "flat boolean")
	expectEq(Layers.validate({ kind = "mesh", mesh = "Fx_Ring", dur = 100, size = 1, flat = true }), nil, "flat ok")
	expect(Layers.validate({ kind = "status", mesh = "Fx_Star6", size = 1 }) ~= nil, "status needs offset")
end)

test("flat mesh sits on ctx.groundCf and ignores the camera", function()
	local host = fakeHost()
	local ground = { ground = true }
	local seen
	function host.Part(_, props)
		seen = props.CFrame
		return host.parts.borrow()
	end
	function host.FaceCamera()
		error("flat layers must not face the camera")
	end
	local phase = {
		layers = { ring = { kind = "mesh", mesh = "Fx_Ring", dur = 100, size = 1, flat = true } },
		timeline = { { t = 0, layer = "ring" } },
	}
	Loop.run(phase, ctx({ groundCf = ground }), host)
	host.advance(0.01, 0.01)
	expect(seen == ground, "ground cframe used")
	host.advance(1, 0.02)
	expectEq(host.parts.live(), 0, "returned")
end)

test("emitter shape levers: validated, applied after borrow, reset on release", function()
	local host = fakeHost()
	local base = { kind = "emitter", texture = "dot", burst = 1, lifetime = 0.2 }
	local function with(extra)
		local l = table.clone(base)
		for k, v in extra do
			l[k] = v
		end
		return l
	end
	local all = {
		shape = "Disc",
		shapeStyle = "Surface",
		shapeInOut = "Inward",
		shapePartial = 0.9,
		emissionDirection = "Bottom",
		lockedToPart = true,
		velocityInheritance = 0.5,
	}
	expectEq(Layers.validate(with(all)), nil, "all levers ok")
	expect(Layers.validate(with({ shape = "Cone" })) ~= nil, "bad shape")
	expect(Layers.validate(with({ shapeStyle = "Edge" })) ~= nil, "bad style")
	expect(Layers.validate(with({ shapeInOut = "Both" })) ~= nil, "bad inout")
	expect(Layers.validate(with({ emissionDirection = "Up" })) ~= nil, "bad direction")
	expect(Layers.validate(with({ shapePartial = 2 })) ~= nil, "partial range")
	expect(Layers.validate(with({ velocityInheritance = -1 })) ~= nil, "inheritance range")
	expect(Layers.validate(with({ lockedToPart = "yes" })) ~= nil, "locked boolean")
	expect(Layers.validate(with({ hold = 1 })) ~= nil, "hold boolean")

	local phase = {
		layers = { ring = with(all), plain = base },
		timeline = { { t = 0, layer = "ring" }, { t = 0, layer = "plain" } },
	}
	expectEq(Loop.validate(phase), nil, "phase valid")
	Loop.run(phase, ctx(), host)
	local ring, plain = host.made[1], host.made[2]
	expectEq(ring.Shape, Enum.ParticleEmitterShape.Disc, "Shape")
	expectEq(ring.ShapeStyle, Enum.ParticleEmitterShapeStyle.Surface, "ShapeStyle")
	expectEq(ring.ShapeInOut, Enum.ParticleEmitterShapeInOut.Inward, "ShapeInOut")
	expectEq(ring.ShapePartial, 0.9, "ShapePartial")
	expectEq(ring.EmissionDirection, Enum.NormalId.Bottom, "EmissionDirection")
	expectEq(ring.LockedToPart, true, "LockedToPart")
	expectEq(ring.VelocityInheritance, 0.5, "VelocityInheritance")
	expectEq(plain.Shape, nil, "levers not set stay untouched")
	host.advance(1, 0.02)
	expectEq(ring.Shape, Enum.ParticleEmitterShape.Box, "Shape restored for the pool")
	expectEq(ring.ShapeInOut, Enum.ParticleEmitterShapeInOut.Outward, "ShapeInOut restored")
	expectEq(ring.ShapePartial, 1, "ShapePartial restored")
	expectEq(ring.EmissionDirection, Enum.NormalId.Top, "EmissionDirection restored")
	expectEq(ring.LockedToPart, false, "LockedToPart restored")
	expectEq(ring.VelocityInheritance, 0, "VelocityInheritance restored")
end)

test("hold layers persist until cancelled; without a cancel the safety stop ends them", function()
	local host = fakeHost()
	local phase = {
		layers = {
			motes = { kind = "emitter", texture = "dot", rate = 10, window = { 0, 0.5 }, lifetime = 0.3, hold = true },
			ring = {
				kind = "mesh",
				mesh = "Fx_Ring",
				dur = 400,
				size = { { 0, 1 }, { 400, 2 } },
				flat = true,
				hold = true,
			},
		},
		timeline = { { t = 0, layer = "motes" }, { t = 0, layer = "ring" } },
	}
	expectEq(Loop.validate(phase), nil, "valid")
	expectEq(Layers.duration(phase.layers.ring), 10000, "mesh hold lasts the safety window")
	expect(Layers.duration(phase.layers.motes) > 9000, "emitter hold window extended")
	local cancel = Loop.run(phase, ctx(), host)
	host.advance(3, 0.05)
	expectEq(host.emitters.live(), 1, "motes still up after 3 s")
	expectEq(host.parts.live(), 1, "ring still up after 3 s")
	cancel()
	expectEq(host.emitters.live() + host.parts.live(), 0, "cancel released both")
	expectEq(host.sched.live(), 0, "loop idle")
	Loop.run(phase, ctx(), host)
	host.advance(12, 0.1)
	expectEq(host.emitters.live() + host.parts.live(), 0, "safety stop returned them")
	expectEq(host.sched.live(), 0, "idle")
	expectEq(Layers.duration({ kind = "mesh", mesh = "Fx_Ring", dur = 400, size = 1 }), 400, "non-hold unchanged")
	expect(Layers.validate({ kind = "beam", width = 1, dur = 100, hold = true }) ~= nil, "hold only on emitter/mesh")
end)

test("status layer: lifetime from ctx.statusMs, follows the enemy, ends when the enemy leaves", function()
	local host = fakeHost()
	local status = Dice.Get("C06").status
	local enemy = { Position = Vector3.new(1, 2, 3), Parent = {} }
	Loop.run(status, ctx({ enemy = enemy, statusMs = 600 }), host)
	host.advance(0.3, 0.01)
	expectEq(host.parts.live(), 1, "mark up")
	host.advance(0.4, 0.01)
	expectEq(host.parts.live(), 0, "gone after statusMs")
	Loop.run(status, ctx({ enemy = enemy, statusMs = 5000 }), host)
	host.advance(0.2, 0.01)
	enemy.Parent = nil
	host.advance(0.05, 0.01)
	expectEq(host.parts.live(), 0, "enemy removed: mark released")
	expectEq(host.sched.live(), 0, "loop idle")
	expectEq(#Loop.plan(status, 1400, { statusMs = 1500 }), 1, "still live at 1.4 s of 1.5 s")
	expectEq(#Loop.plan(status, 1600, { statusMs = 1500 }), 0, "over")
end)

local function flash(extra)
	local l = { kind = "highlight", dur = 100, color = AT, fill = { { 0, 0.35 }, { 100, 1 } } }
	for k, v in extra or {} do
		l[k] = v
	end
	return { layers = { f = l }, timeline = { { t = 0, layer = "f" } } }
end

test("highlight flash: validated, tweens, one pooled Highlight shared per enemy, returned at the end", function()
	expect(Layers.validate({ kind = "highlight", dur = 100 }) ~= nil, "needs a colour")
	expectEq(Layers.validate({ kind = "highlight", dur = 100, color = AT, fill = 1 }), nil, "number keys ok")
	expect(Layers.validate({ kind = "highlight", dur = 100, color = AT, outline = {} }) ~= nil, "bad outline keys")
	expect(Layers.validate({ kind = "highlight", color = AT }) ~= nil, "needs dur")
	local host = fakeHost()
	local enemy = { Parent = {} }
	Loop.run(flash(), ctx({ enemy = enemy }), host)
	host.advance(0.04, 0.02)
	local hl = host.lastHighlight
	expectEq(hl.Adornee, enemy, "adornee")
	expectEq(hl.Enabled, true, "enabled")
	expect(hl.FillTransparency > 0.35 and hl.FillTransparency < 1, "fill tweening")
	expectEq(Layers.activeHighlights(), 1, "one active")
	Loop.run(flash(), ctx({ enemy = enemy }), host) -- second hit on the same enemy
	host.advance(0.02, 0.02)
	expectEq(host.highlights.live(), 1, "same enemy reuses the Highlight")
	host.advance(0.06, 0.02) -- first flash over, second still running
	expectEq(host.highlights.live(), 1, "still held by the newer flash")
	host.advance(0.2, 0.02)
	expectEq(host.highlights.live(), 0, "returned")
	expectEq(Layers.activeHighlights(), 0, "none active")
	expectEq(host.sched.live(), 0, "loop idle")
	Loop.run(flash(), ctx(), host) -- no enemy
	host.advance(0.2, 0.02)
	expectEq(host.highlights.live(), 0, "no enemy: nothing borrowed")
end)

test("highlight flash: global cap, reduced motion opacity, enemy removal, cancel, Low skip", function()
	local host = fakeHost()
	for _ = 1, Layers.MAX_HIGHLIGHTS + 4 do
		Loop.run(flash(), ctx({ enemy = { Parent = {} } }), host)
	end
	host.advance(0.02, 0.02)
	expectEq(host.highlights.live(), Layers.MAX_HIGHLIGHTS, "capped at MAX_HIGHLIGHTS")
	expect(Layers.MAX_HIGHLIGHTS <= 255, "under the engine display cap of 255")
	host.advance(0.3, 0.02)
	expectEq(host.highlights.live(), 0, "all returned")
	local r = fakeHost()
	local faint = flash({ flash = true, fill = { { 0, 0.1 }, { 100, 1 } } })
	Loop.run(faint, ctx({ enemy = { Parent = {} }, reducedMotion = true }), r)
	r.advance(0.02, 0.02)
	expect(r.lastHighlight.FillTransparency >= 0.4, "reduced motion keeps the fill faint")
	r.advance(0.3, 0.02)
	local enemy = { Parent = {} }
	Loop.run(flash({ dur = 1000 }), ctx({ enemy = enemy }), r)
	r.advance(0.05, 0.02)
	enemy.Parent = nil
	r.advance(0.05, 0.02)
	expectEq(r.highlights.live(), 0, "enemy removed: released")
	local cancel = Loop.run(flash({ dur = 1000 }), ctx({ enemy = { Parent = {} } }), r)
	r.advance(0.05, 0.02)
	cancel()
	expectEq(r.highlights.live(), 0, "cancel released")
	expectEq(Layers.activeHighlights(), 0, "none active")
	local low = fakeHost(true)
	Loop.run(flash({ low = "skip" }), ctx({ enemy = { Parent = {} } }), low)
	low.advance(0.05, 0.02)
	expectEq(low.highlights.live(), 0, "low=skip drops it on a phone")
end)

test("travel: neon profiles fly on the server stamp, pools return, cancel releases, Low drops the trail", function()
	local from, to = Vector3.new(0, 0, 0), Vector3.new(40, 0, 0)
	for _, id in { "C04", "C05", "C06" } do
		local host = fakeHost()
		local travel = Dice.Get(id).travel
		local parts = 1 + (if travel.glow then 1 else 0)
		local trails = if travel.trail then 1 else 0
		local cancel = Loop.runTravel(travel, ctx({ from = from, to = to, flight = 0.25 }), host)
		expect(cancel ~= nil, id .. " flying")
		expectEq(host.parts.live(), parts, id .. " core (+ glow)")
		expectEq(host.trails.live(), trails, id .. " trail")
		host.advance(0.2, 0.02)
		expectEq(host.parts.live(), parts, id .. " still flying at 200 ms of 250")
		host.advance(0.1, 0.02)
		expectEq(host.parts.live() + host.trails.live(), 0, id .. " landed and released")
		expectEq(host.sched.live(), 0, id .. " loop idle")
		local c2 = Loop.runTravel(travel, ctx({ from = from, to = to }), host) -- no stamp: distance / speed
		host.advance(0.05, 0.01)
		expectEq(host.parts.live(), parts, id .. " flying from speed")
		c2()
		expectEq(host.parts.live() + host.trails.live(), 0, id .. " cancel released")
	end
	local low = fakeHost(true)
	Loop.runTravel(Dice.Get("C06").travel, ctx({ from = from, to = to, flight = 0.25 }), low)
	expectEq(low.parts.live(), 2, "glow stays on Low (it is the colour)")
	expectEq(low.trails.live(), 0, "trail skipped on Low")
	expectEq(Loop.runTravel(Dice.Get("C06").travel, ctx({ to = to }), low), nil, "no origin: nothing borrowed")
end)

test("travel emitters: carrier + emitter layers ride the shot, no neon mesh, everything returns", function()
	local from, to = Vector3.new(0, 0, 0), Vector3.new(40, 0, 0)
	local travel = {
		speed = 100,
		emitters = {
			{ kind = "emitter", texture = "implosion", rate = 20, lifetime = 0.3, size = 1, lockedToPart = true },
			{ kind = "emitter", texture = "dot", rate = 30, lifetime = 0.4, size = 0.2, low = "skip" },
		},
		core = { color = AT, size = 0.5 },
	}
	expectEq(Layers.validateTravel(travel), nil, "valid with a neon fallback")
	expectEq(Layers.validateTravel({ speed = 100, emitters = travel.emitters }), nil, "emitters alone are enough")
	local function bad(emitters)
		return Layers.validateTravel({ speed = 100, emitters = emitters }) ~= nil
	end
	expect(bad({}), "empty emitters")
	expect(bad({ { kind = "mesh", mesh = "Fx_Orb", dur = 1, size = 1 } }), "emitters must be emitter layers")
	expect(bad({ { kind = "emitter", texture = "http://x", rate = 1 } }), "built-in textures only")
	expect(bad({ { kind = "emitter", texture = "dot", lifetime = 0.3 } }), "needs rate or burst")
	expect(Layers.validateTravel({ speed = 100 }) ~= nil, "needs core or emitters")
	local host = fakeHost()
	local cancel = Loop.runTravel(travel, ctx({ from = from, to = to, flight = 0.25 }), host)
	expect(cancel ~= nil, "flying")
	expectEq(host.emitters.live(), 2, "core glow + ember layers")
	expectEq(host.parts.live(), 0, "no neon part")
	expectEq(host.carriers.live(), 1, "one carrier")
	local carrier = host.lastCarrier
	expect(host.made[1].att.Parent == carrier, "emitters ride the carrier")
	host.advance(0.1, 0.02)
	expect(carrier.CFrame.X > 10 and carrier.CFrame.X < 20, "carrier follows the projectile")
	host.advance(0.2, 0.02)
	expectEq(host.emitters.live() + host.carriers.live() + host.parts.live(), 0, "landed and released")
	expectEq(host.sched.live(), 0, "loop idle")
	local c2 = Loop.runTravel(travel, ctx({ from = from, to = to, flight = 0.25 }), host)
	host.advance(0.05, 0.01)
	c2()
	expectEq(host.emitters.live() + host.carriers.live(), 0, "cancel released")
	expectEq(host.sched.live(), 0, "idle after cancel")
	-- emitter pool exhausted: falls back to the neon core, carrier handed back
	local held = {}
	while true do
		local e = host.emitters.borrow()
		if e == nil then
			break
		end
		table.insert(held, e)
	end
	local c3 = Loop.runTravel(travel, ctx({ from = from, to = to, flight = 0.25 }), host)
	expect(c3 ~= nil, "still flies")
	expectEq(host.parts.live(), 1, "neon fallback core")
	expectEq(host.carriers.live(), 0, "carrier returned")
	c3()
	for _, e in held do
		host.emitters.release(e)
	end
	-- Low tier: the low=skip ember is dropped, the glow layer stays
	local low = fakeHost(true)
	Loop.runTravel(travel, ctx({ from = from, to = to, flight = 0.25 }), low)
	expectEq(low.emitters.live(), 1, "Low keeps the glow only")
	low.advance(1, 0.05)
	expectEq(low.emitters.live() + low.carriers.live(), 0, "returned")
end)

test("Dice.Play travel falls back (false) for a profile without travel", function()
	fakeHost()
	local profile = { id = "C01", name = "x", impact = Dice.Get("C01").impact }
	local saved = Dice.profiles.C01
	Dice.profiles.C01 = profile
	expectEq(
		(Dice.Play("C01", "travel", ctx({ from = Vector3.new(0, 0, 0), to = Vector3.new(1, 0, 0) }))),
		false,
		"old flight"
	)
	Dice.profiles.C01 = saved
end)
