-- Effects/Dice framework (stage P): profile schema, timeline ordering and late-start planning, pool accounting with a
-- fake host. NOT covered here (needs a Studio playtest in the Test Place): real ParticleEmitter/MeshPart/Beam/Trail/Highlight
-- instances (and that the engine honours Shape/EmissionDirection/LockedToPart), the carrier part, the C01 look, camera facing, the floating "+5%" label, phone and reduced-motion appearance.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local FxCore = require(Effects.FxCore)
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
-- The pre-schema-2 C01 (tests\luau\support\LegacyC01.luau): fixture for the emitter-style Loop tests below.
local LegacyC01 = require(game:GetService("ServerStorage").TestSupport.LegacyC01)
local LegacyC04 = require(game:GetService("ServerStorage").TestSupport.LegacyC04) -- live C04 is schema 2 (no travel table)
local LegacyC06 = require(game:GetService("ServerStorage").TestSupport.LegacyC06) -- same for C06
local LegacyC05 = require(game:GetService("ServerStorage").TestSupport.LegacyC05) -- same for C05

local AT = setmetatable({}, { -- stands in for a CFrame
	__mul = function(a, b)
		return { base = a, turned = b }
	end,
})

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
	host.beams = newPool(8)
	host.shapes = newPool(4)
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
	function host.Beam(_, _, props)
		local b = host.beams.borrow()
		if b then
			b.beam = {}
			for k, v in props do
				b.beam[k] = v
			end
		end
		return b
	end
	function host.ReleaseBeam(b)
		host.beams.release(b)
	end
	function host.ShapePart()
		return host.shapes.borrow()
	end
	function host.ReleaseShapePart(p)
		host.shapes.release(p)
	end
	function host.CFrameYaw(deg)
		return { yaw = deg }
	end
	function host.CFrameOffset(cf, x)
		return { from = cf, sideways = x }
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
			return { C12 = { name = "old" } }
		end,
	}
	expectEq((Dice.Lookup("C06")), "new", "C06 registered")
	expectEq((Dice.Lookup("C12")), "old", "C12 (unregistered) still on the old styles")
	expectEq((Dice.Lookup("Z99")), nil, "unknown")
	local handled = Dice.Play("C12", "impact", ctx())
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
	local impact = LegacyC01.impact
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
	local C01 = LegacyC01
	for _, phase in { C01.launch, C01.impact } do
		for name, layer in phase.layers do
			expectEq(layer.kind, "emitter", name .. " kind")
		end
	end
	expectEq(C01.proc.layers.bonus.kind, "text", "label in proc")
end)

test("C01 impact: pool accounting returns to baseline, repeated plays create nothing new", function()
	local host = fakeHost()
	local impact = LegacyC01.impact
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
	Loop.run(LegacyC01.proc, ctx({ vsMult = 1.05 }), host)
	expectEq(host.emitters.live(), 1, "motes")
	host.advance(0.1, 0.01)
	expectEq(#host.texts, 1, "one label")
	expectEq(host.texts[1].s, "+5%", "label text")
	host.advance(1, 0.02)
	expectEq(host.emitters.live(), 0, "returned")
end)

test("cancel mid-flight releases everything at once", function()
	local host = fakeHost()
	local cancel = Loop.run(LegacyC01.impact, ctx(), host)
	host.advance(0.05, 0.01)
	expect(host.emitters.live() > 0, "something live")
	cancel()
	expectEq(host.emitters.live(), 0, "emitters back")
	expectEq(host.sched.live(), 0, "loop idle")
end)

test("late start skips the expired flash: five layers are borrowed at age 100", function()
	local host = fakeHost()
	Loop.run(LegacyC01.impact, ctx({ ageMs = 100 }), host)
	expectEq(host.emitters.live(), 5, "core flash dropped")
	host.advance(1, 0.02)
	expectEq(host.emitters.live(), 0, "returned")
end)

test("Low tier and reduced motion scale through FxCore.scaleCount", function()
	local launch = LegacyC01.launch
	local high = fakeHost(false)
	Loop.run(launch, ctx(), high)
	expectEq(high.emitters.live(), 2, "gather + ticks on High")
	high.advance(1, 0.05)
	local low = fakeHost(true)
	expectEq(Loop.run(launch, ctx(), low), nil, "both launch layers are low=skip: nothing on a phone")
	expectEq(low.emitters.live(), 0, "none borrowed")
	local reducedHost = fakeHost(false)
	Loop.run(LegacyC01.impact, ctx({ reducedMotion = true }), reducedHost)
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

test("registry holds all 36 profiles; extra phases validate, bad ones are rejected", function()
	local ids = "C01 C02 C03 C04 C05 C06 C07 C08 C09 C10 C11 R01 R02 R03 R04 R05 R06 R07 E01 E02 E03 E11 E12 E13 E14"
		.. " L01 L02 L07 L08 L09 L10 L11 M01 M02 S01 S02"
	local n = 0
	for id in ids:gmatch("%S+") do
		n += 1
		expect(Dice.Get(id) ~= nil, id .. " registered")
	end
	expectEq(n, 36, "36 ids listed")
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

test("emitter flipbook: validated, applied, reset; absent = untouched", function()
	local host = fakeHost()
	local base = { kind = "emitter", texture = "dot", burst = 1, lifetime = 0.2 }
	local function with(fb)
		local l = table.clone(base)
		l.flipbook = fb
		return l
	end
	local good = { layout = "Grid2x2", mode = "PingPong", fps = 14 }
	expectEq(Layers.validate(with(good)), nil, "flipbook ok")
	expect(Layers.validate(with({ layout = "Grid3x3", mode = "Loop", fps = 12 })) ~= nil, "bad layout")
	expect(Layers.validate(with({ layout = "Grid2x2", mode = "Random", fps = 12 })) ~= nil, "bad mode")
	expect(Layers.validate(with({ layout = "Grid2x2", mode = "Loop", fps = 0 })) ~= nil, "fps range")
	expect(Layers.validate(with("Grid2x2")) ~= nil, "flipbook must be a table")
	local phase = {
		layers = { coin = with(good), plain = base },
		timeline = { { t = 0, layer = "coin" }, { t = 0, layer = "plain" } },
	}
	expectEq(Loop.validate(phase), nil, "phase valid")
	Loop.run(phase, ctx(), host)
	local coin, plain = host.made[1], host.made[2]
	expectEq(coin.FlipbookLayout, Enum.ParticleFlipbookLayout.Grid2x2, "FlipbookLayout")
	expectEq(coin.FlipbookMode, Enum.ParticleFlipbookMode.PingPong, "FlipbookMode")
	expectEq(coin.FlipbookFramerate.Min, 14, "FlipbookFramerate")
	expectEq(plain.FlipbookLayout, nil, "layers without the field stay untouched")
	host.advance(1, 0.02)
	expectEq(coin.FlipbookLayout, Enum.ParticleFlipbookLayout.None, "layout restored for the pool")
	expectEq(coin.FlipbookMode, Enum.ParticleFlipbookMode.Loop, "mode restored")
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
	expectEq(Layers.validate({ kind = "beam", width = 1, dur = 100, hold = true }), nil, "beam hold ok")
	expect(Layers.validate({ kind = "text", dur = 100, hold = true, format = tostring }) ~= nil, "no hold on text")
end)

test("status layer: lifetime from ctx.statusMs, follows the enemy, ends when the enemy leaves", function()
	local host = fakeHost()
	local status = LegacyC06.status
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
		local travel = (if id == "C04"
			then LegacyC04
			elseif id == "C06" then LegacyC06
			elseif id == "C05" then LegacyC05
			else Dice.Get(id)).travel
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
	Loop.runTravel(LegacyC06.travel, ctx({ from = from, to = to, flight = 0.25 }), low)
	expectEq(low.parts.live(), 2, "glow stays on Low (it is the colour)")
	expectEq(low.trails.live(), 0, "trail skipped on Low")
	expectEq(Loop.runTravel(LegacyC06.travel, ctx({ to = to }), low), nil, "no origin: nothing borrowed")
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
	local profile = { id = "C01", name = "x", impact = LegacyC01.impact }
	local saved = Dice.profiles.C01
	Dice.profiles.C01 = profile
	expectEq(
		(Dice.Play("C01", "travel", ctx({ from = Vector3.new(0, 0, 0), to = Vector3.new(1, 0, 0) }))),
		false,
		"old flight"
	)
	Dice.profiles.C01 = saved
end)

-- Framework extensions for the 36-profile batch --------------------------------------------------------------

local function mesh(extra)
	local l = { kind = "mesh", mesh = "Fx_Star4", dur = 100, size = 1 }
	for k, v in extra or {} do
		l[k] = v
	end
	return l
end

local function onePhase(layer)
	return { layers = { a = layer }, timeline = { { t = 0, layer = "a" } } }
end

test(
	"extra phases: registry allowlist and profile.phases validate; declared-but-missing and bad holdS are rejected",
	function()
		local phase = onePhase(mesh())
		for _, name in { "windup", "crit", "form", "pulse", "fade", "free", "accent", "charge", "fan", "telegraph" } do
			expectEq(Dice.validate("C01", { id = "C01", name = "x", [name] = phase }), nil, name)
		end
		for _, name in { "drain", "tag", "rewind", "aura", "relink", "ripple", "unlink", "bounce", "burnEnd", "lock" } do
			expectEq(Dice.validate("C01", { id = "C01", name = "x", [name] = phase }), nil, name)
		end
		-- an allowlisted name holding a broken phase is validated
		expect(
			Dice.validate("C01", { id = "C01", name = "x", pulse = onePhase({ kind = "blob" }) }) ~= nil,
			"bad extra phase"
		)
		-- a name outside the allowlist needs a declaration
		local custom = { id = "C01", name = "x", sparkle = onePhase({ kind = "blob" }), phases = { "sparkle" } }
		expect(Dice.validate("C01", custom) ~= nil, "declared phase is validated")
		custom.sparkle = phase
		expectEq(Dice.validate("C01", custom), nil, "declared phase ok")
		expect(Dice.validate("C01", { id = "C01", name = "x", impact = phase, phases = { "ghost" } }) ~= nil, "missing")
		expect(Dice.validate("C01", { id = "C01", name = "x", impact = phase, phases = { "travel" } }) ~= nil, "travel")
		expectEq(Dice.validate("C01", { id = "C01", name = "x", impact = phase, holdS = 35 }), nil, "holdS 35 ok")
		expect(Dice.validate("C01", { id = "C01", name = "x", impact = phase, holdS = 36 }) ~= nil, "holdS over 35")
		expect(Dice.validate("C01", { id = "C01", name = "x", impact = phase, holdS = 0 }) ~= nil, "holdS zero")
	end
)

test(
	"hold: beam and highlight layers persist until cancel, then the safety stop; holdS / ctx.holdS up to 35 s",
	function()
		local host = fakeHost()
		local beam = { kind = "beam", width = 1, dur = 300, hold = true }
		local hl = { kind = "highlight", dur = 300, color = AT, hold = true }
		expectEq(Layers.validate(beam), nil, "beam hold")
		expectEq(Layers.validate(hl), nil, "highlight hold")
		expect(Layers.validate({ kind = "beam", width = 1, dur = 300, holdS = 5 }) ~= nil, "holdS needs hold")
		expect(
			Layers.validate({ kind = "beam", width = 1, dur = 300, hold = true, holdS = 36 }) ~= nil,
			"holdS over cap"
		)
		expect(
			Layers.validate({ kind = "beam", width = 1, dur = 300, hold = true, holdS = "5" }) ~= nil,
			"holdS number"
		)
		local phase = {
			layers = { b = beam, h = hl },
			timeline = { { t = 0, layer = "b" }, { t = 0, layer = "h" } },
		}
		local c = ctx({ from = {}, to = {}, enemy = { Parent = {} } })
		local cancel = Loop.run(phase, c, host)
		host.advance(3, 0.05)
		expectEq(host.beams.live(), 1, "beam still up at 3 s (dur 0.3 s)")
		expectEq(Layers.activeHighlights(), 1, "highlight still up")
		cancel()
		expectEq(host.beams.live() + host.highlights.live(), 0, "cancel released")
		Loop.run(phase, c, host)
		host.advance(12, 0.1)
		expectEq(host.beams.live() + host.highlights.live(), 0, "10 s safety stop")
		expectEq(Layers.activeHighlights(), 0, "highlight count back to zero")
		-- per-layer window of 30 s and a per-ctx window of 20 s
		local long = {
			layers = { b = { kind = "beam", width = 1, dur = 300, hold = true, holdS = 30 } },
			timeline = { { t = 0, layer = "b" } },
		}
		Loop.run(long, c, host)
		host.advance(12, 0.1)
		expectEq(host.beams.live(), 1, "still held past the old 10 s stop")
		host.advance(19, 0.1)
		expectEq(host.beams.live(), 0, "ends at 30 s")
		local plain = { layers = { b = beam }, timeline = { { t = 0, layer = "b" } } }
		local c20 = ctx({ from = {}, to = {}, holdS = 20 })
		Loop.run(plain, c20, host)
		host.advance(15, 0.1)
		expectEq(host.beams.live(), 1, "ctx.holdS 20 s window")
		host.advance(6, 0.1)
		expectEq(host.beams.live(), 0, "ends at 20 s")
		expectEq(host.sched.live(), 0, "loop idle")
		-- emitter hold with a long window; duration / authoredDuration
		local em = {
			kind = "emitter",
			texture = "dot",
			rate = 10,
			window = { 0, 0.5 },
			lifetime = 0.3,
			hold = true,
			holdS = 35,
		}
		expectEq(Layers.validate(em), nil, "emitter holdS ok")
		expectEq(Layers.duration(em), 35300, "35 s window + lifetime")
		expectEq(Layers.duration(beam, { holdS = 25 }), 25000, "ctx window on a beam")
		expectEq(Layers.authoredDuration(em), 800, "authored span without the hold stretch")
		expectEq(Layers.authoredDuration(beam), 300, "authored dur")
		expectEq(#Loop.plan(onePhase(em), 30000), 1, "still live at 30 s with a 35 s hold")
		expectEq(#Loop.plan(onePhase(em), 36000), 0, "over after 35.3 s")
	end
)

test("Dice.Play passes profile.holdS to hold layers", function()
	local host = fakeHost()
	local phase = onePhase({ kind = "beam", width = 1, dur = 300, hold = true })
	local saved = Dice.profiles.C01
	Dice.profiles.C01 = { id = "C01", name = "x", status = phase, holdS = 25 }
	local handled, cancel = Dice.Play("C01", "status", ctx({ from = {}, to = {} }))
	expect(handled and cancel ~= nil, "plays")
	host.advance(20, 0.1)
	expectEq(host.beams.live(), 1, "held past 10 s by the profile window")
	host.advance(6, 0.1)
	expectEq(host.beams.live(), 0, "ends at 25 s")
	Dice.profiles.C01 = saved
end)

test("emitter yaw / arcStart / shapeRadius: validated, applied to the attachment, shape part returned", function()
	local base = { kind = "emitter", texture = "dot", burst = 4, lifetime = 0.3 }
	local function with(extra)
		local l = table.clone(base)
		for k, v in extra do
			l[k] = v
		end
		return l
	end
	expectEq(Layers.validate(with({ yaw = 90, arcStart = -120, shapeRadius = 8 })), nil, "ok")
	expect(Layers.validate(with({ yaw = "a" })) ~= nil, "yaw number")
	expect(Layers.validate(with({ arcStart = 400 })) ~= nil, "arcStart range")
	expect(Layers.validate(with({ shapeRadius = 0 })) ~= nil, "radius > 0")
	expect(Layers.validate(with({ shapeRadius = 100 })) ~= nil, "radius cap")
	local host = fakeHost()
	local phase = {
		layers = {
			plain = base,
			turned = with({ yaw = 30, arcStart = 120 }),
			disc = with({ shape = "Disc", shapeRadius = 8 }),
			both = with({ shapeRadius = 5, arcStart = 240 }),
		},
		timeline = {
			{ t = 0, layer = "plain" },
			{ t = 0, layer = "turned" },
			{ t = 0, layer = "disc" },
			{ t = 0, layer = "both" },
		},
	}
	expectEq(Loop.validate(phase), nil, "valid")
	local seen = {}
	local box = host.ShapePart
	function host.ShapePart()
		local p = box()
		table.insert(seen, p)
		return p
	end
	Loop.run(phase, ctx({ dieSize = 8 }), host)
	local plain, turned, disc = host.made[1], host.made[2], host.made[3]
	expectEq(plain.att.WorldCFrame, nil, "no yaw: attachment untouched")
	expectEq(turned.att.WorldCFrame.turned.yaw, 150, "yaw + arcStart summed")
	expectEq(#seen, 2, "two shape parts borrowed")
	expectEq(disc.att.Parent, seen[1], "disc attachment rides the shape part")
	expectEq(seen[1].Size.X, 32, "radius 8 studs x k 2 = 16, diameter 32")
	expectEq(seen[1].CFrame, AT, "no yaw: part at cf")
	expectEq(seen[2].CFrame.turned.yaw, 240, "arcStart turns the part")
	host.advance(2, 0.05)
	expectEq(host.shapes.live(), 0, "shape parts returned with the emitters")
	expectEq(host.emitters.live(), 0, "emitters returned")
end)

test("emitter cap: 6 entries validate and play, 7 are rejected; the extra never plays", function()
	local layers, tl = {}, {}
	for i = 1, 7 do
		layers["e" .. i] = { kind = "emitter", texture = "dot", burst = 1, lifetime = 0.2 }
		tl[i] = { t = 0, layer = "e" .. i }
	end
	local six, sixTl = {}, {}
	for i = 1, 6 do
		six["e" .. i] = layers["e" .. i]
		sixTl[i] = tl[i]
	end
	expectEq(Layers.MAX_EMITTERS, 6, "documented cap")
	expectEq(Loop.validate({ layers = six, timeline = sixTl }), nil, "six ok")
	expect(Loop.validate({ layers = layers, timeline = tl }) ~= nil, "seven rejected")
	local host = fakeHost()
	Loop.run({ layers = layers, timeline = tl }, ctx(), host) -- bypassing validate: run keeps the cap too
	expectEq(host.emitters.live(), 6, "run plays at most six")
	host.advance(1, 0.05)
	expectEq(host.emitters.live(), 0, "returned")
	local simple, stl = {}, {}
	for i = 1, 7 do
		simple["m" .. i] = mesh()
		stl[i] = { t = 0, layer = "m" .. i }
	end
	expect(Loop.validate({ layers = simple, timeline = stl }) ~= nil, "seven simple rejected")
end)

test("emitter status layer: validated, rides a pooled carrier on the enemy, sideways offset, returned", function()
	local em = { kind = "emitter", texture = "dot", rate = 20, lifetime = 0.3, lockedToPart = true }
	local layer = { kind = "status", offset = 2, offsetX = 1.5, emitters = { em } }
	expectEq(Layers.validate(layer), nil, "emitter mode needs no mesh")
	expect(Layers.validate({ kind = "status", emitters = { em } }) ~= nil, "offset required")
	expect(Layers.validate({ kind = "status", offset = 1, emitters = {} }) ~= nil, "needs emitters")
	expect(Layers.validate({ kind = "status", offset = 1, emitters = { { kind = "mesh" } } }) ~= nil, "emitter kind")
	local noRate = { { kind = "emitter", texture = "dot" } }
	expect(Layers.validate({ kind = "status", offset = 1, emitters = noRate }) ~= nil, "rate or burst")
	expect(Layers.validate({ kind = "status", offset = 1, offsetX = "a", emitters = { em } }) ~= nil, "offsetX number")
	local host = fakeHost()
	local enemy = { Position = Vector3.new(1, 2, 3), Parent = {} }
	local phase = onePhase(layer)
	Loop.run(phase, ctx({ enemy = enemy, statusMs = 600 }), host)
	host.advance(0.1, 0.01)
	local carrier = host.lastCarrier
	expectEq(carrier.CFrame.sideways, 1.5, "sideways offset applied")
	expectEq(carrier.CFrame.from.Y, 4, "above the enemy by offset")
	expectEq(host.emitters.live(), 1, "emitter up")
	enemy.Position = Vector3.new(5, 2, 3)
	host.advance(0.05, 0.01)
	expectEq(carrier.CFrame.from.X, 5, "re-anchored on the moving enemy")
	host.advance(0.6, 0.01)
	expectEq(host.carriers.live() + host.emitters.live(), 0, "gone after statusMs, all pooled objects back")
	Loop.run(phase, ctx({ enemy = enemy, statusMs = 5000 }), host)
	host.advance(0.2, 0.01)
	enemy.Parent = nil
	host.advance(0.05, 0.01)
	expectEq(host.carriers.live() + host.emitters.live(), 0, "enemy removed: released")
	expectEq(host.sched.live(), 0, "loop idle")
	-- a 30 s status (S02 countdown) is accepted; over 35 s clamps
	expectEq(Layers.duration(layer, { statusMs = 30000 }), 30000, "30 s status")
	expectEq(Layers.duration(layer, { statusMs = 90000 }), 35000, "clamped at 35 s")
	-- mesh mode honours offsetX too
	local meshStatus = { kind = "status", mesh = "Fx_Star6", size = 1, offset = 2, offsetX = -1 }
	expectEq(Layers.validate(meshStatus), nil, "mesh status offsetX")
	enemy.Parent = {}
	Loop.run(onePhase(meshStatus), ctx({ enemy = enemy, statusMs = 300 }), host)
	host.advance(0.1, 0.01)
	expectEq(host.parts.live(), 1, "mesh mark up")
	host.advance(0.4, 0.01)
	expectEq(host.parts.live(), 0, "mesh mark returned")
end)

test("beam accepts Vector3 ends through pooled carriers (Fx.Beam needs Instances)", function()
	local host = fakeHost()
	local ends = {}
	local made = host.Beam
	function host.Beam(a, b, props)
		ends = { a, b }
		return made(a, b, props)
	end
	local c = ctx({ from = vector.create(0, 0, 0), to = vector.create(5, 0, 0) })
	Loop.run(onePhase({ kind = "beam", width = 1, dur = 200 }), c, host)
	host.advance(0.02, 0.01)
	expectEq(host.beams.live(), 1, "beam up")
	expect(typeof(ends[1]) ~= "vector" and typeof(ends[2]) ~= "vector", "ends are carrier parts")
	expectEq(host.carriers.live(), 2, "two carriers borrowed")
	host.advance(0.4, 0.01)
	expectEq(host.beams.live(), 0, "beam returned")
	expectEq(host.carriers.live(), 0, "carriers returned")
end)

test("beam extras: curve, jagged bolt with forks, hold; validated, pooled and returned", function()
	local good = { kind = "beam", width = 1, dur = 200, curve = 3, jag = 1.5, forks = 2, segments = 10 }
	expectEq(Layers.validate(good), nil, "ok")
	for _, bad in { { curve = 99 }, { jag = 0 }, { jag = 9 }, { forks = 3 }, { forks = 0.5 }, { segments = 0 } } do
		local l = table.clone(good)
		for k, v in bad do
			l[k] = v
		end
		expect(Layers.validate(l) ~= nil, "rejects " .. tostring(next(bad)))
	end
	local host = fakeHost()
	local c = ctx({ from = {}, to = {} })
	Loop.run(onePhase({ kind = "beam", width = 1, dur = 200, curve = 2 }), c, host)
	host.advance(0.02, 0.01)
	expectEq(host.beams.live(), 1, "one beam")
	host.advance(0.4, 0.01)
	expectEq(host.beams.live(), 0, "returned")
	Loop.run(onePhase(good), c, host)
	host.advance(0.02, 0.01)
	expectEq(host.beams.live(), 3, "main beam + 2 forks")
	host.advance(0.4, 0.01)
	expectEq(host.beams.live(), 0, "all returned")
	-- jitter stays within curve +- jag and re-rolls
	local seen = {}
	local made = host.Beam
	function host.Beam(a, b, props)
		local h = made(a, b, props)
		table.insert(seen, h)
		return h
	end
	Loop.run(onePhase(good), c, host)
	local values, count = {}, 0
	for _ = 1, 3 do
		host.advance(0.06, 0.01)
		for _, handle in seen do
			local v = handle.beam.CurveSize0
			expect(v >= 3 - 1.5 and v <= 3 + 1.5, "within curve +- jag")
			if not values[v] then
				values[v] = true
				count += 1
			end
		end
	end
	expect(count > 3, "jitter re-rolls")
	expectEq(seen[1].beam.Segments, 10, "segments passed")
	host.advance(0.4, 0.01)
	-- reduced motion: no jitter, one beam
	seen = {}
	Loop.run(onePhase(good), ctx({ from = {}, to = {}, reducedMotion = true }), host)
	host.advance(0.05, 0.01)
	expectEq(#seen, 1, "reduced motion: no forks")
	expectEq(seen[1].beam.CurveSize0, 3, "reduced motion: steady curve")
	host.advance(0.4, 0.01)
	-- pool exhaustion keeps what was borrowed
	local tiny = fakeHost()
	tiny.beams = FxCore.newPool(function()
		return {}
	end, function() end, 2)
	Loop.run(onePhase(good), c, tiny)
	tiny.advance(0.02, 0.01)
	expectEq(tiny.beams.live(), 2, "main + one fork when the pool runs dry")
	tiny.advance(0.4, 0.01)
	expectEq(tiny.beams.live(), 0, "returned")
end)
