-- S01 Wyvern travel through the same path routeShot uses: Wiring.Shot -> profile.travelFor(g.flight) -> Loop.runTravel
-- (default host wiring, fake engine host). A carrier with emitters must leave the muzzle, reach the target on the Flight
-- stamp, stay in the size band and put a visible amount of flame in the air. NOT covered: the real engine look.

local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local FxCore = require(Effects.FxCore)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
local Wiring = require(Effects.DiceWiring)

local function fakeHost()
	local host = { made = {}, loop = nil }
	local function pool(max)
		return FxCore.newPool(function()
			return { Size = Vector3.new(1, 1, 1), Transparency = 1, Parent = {}, Enabled = false, Rate = 0, att = {} }
		end, function(e)
			e.Parent, e.att.Parent, e.Enabled, e.Rate = nil, nil, false, 0
		end, max)
	end
	host.emitters, host.carriers = pool(FxCore.EMITTER_POOL_MAX), pool(4)
	host.sched = FxCore.newScheduler(function(step)
		host.loop = step
		return function()
			host.loop = nil
		end
	end, FxCore.GLOBAL_CAP)
	function host.Emitter(_, props)
		local e = host.emitters.borrow()
		if e then
			e.Emitted, e.enabledS = 0, 0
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
	function host.Carrier()
		host.lastCarrier = host.carriers.borrow()
		return host.lastCarrier
	end
	function host.ReleaseCarrier(p)
		host.carriers.release(p)
	end
	function host.Part()
		return nil
	end
	function host.CFrameAt(p)
		return p
	end
	function host.Trail()
		return nil
	end
	function host.Tier(reduced)
		return FxCore.tier(reduced, false)
	end
	function host.Limiter(max)
		return FxCore.newLimiter(max)
	end
	function host.Run(update, onEnd, limiter)
		return host.sched.run(update, onEnd, limiter)
	end
	Layers.setHost(host)
	return host
end

test("S01 shot: a carrier with emitters flies muzzle -> target over the Flight stamp, in the size band", function()
	local host = fakeHost()
	local muzzle = Vector3.new(0, Wiring.MuzzleLift(4, 3.4, 4), 0)
	local target = muzzle + Vector3.new(40, 0, 0)
	local flight = 0.27
	local profile: any = require(game:GetService("ServerStorage").TestSupport.LegacyS01)
	local travel = profile.travelFor(flight)
	expect(#travel.emitters >= 1, "travel has emitters")
	local k = Layers.travelScale(travel) * Layers.travelHead(travel) / Layers.TRAVEL_HEAD
	expect(k >= Layers.TRAVEL_BAND[1] - 1e-9 and k <= Layers.TRAVEL_BAND[2] + 1e-9, "head within TRAVEL_BAND")
	local cancel = Loop.runTravel(
		travel,
		{ from = muzzle, to = target, flight = flight, dieSize = 4, parent = {}, reducedMotion = false },
		host
	)
	expect(cancel ~= nil, "travel started")
	expectEq(host.carriers.live(), 1, "one carrier")
	local carrier = host.lastCarrier
	expectEq(#host.made, #travel.emitters, "every travel emitter was created")
	expectEq(carrier.CFrame.X, muzzle.X, "starts at the muzzle")
	local peak = 0
	local t = 0
	while host.loop and t < flight + 0.1 do
		host.loop(0.02)
		t += 0.02
		local live = 0
		for _, e in host.made do
			if e.Enabled then
				live += e.Rate
			end
		end
		peak = math.max(peak, live)
		if t > 0.09 and t < 0.11 then
			expect(carrier.CFrame.X > 10 and carrier.CFrame.X < 25, "mid flight")
		end
	end
	expect(peak > 0, "emitters were enabled while flying")
	expectEq(host.carriers.live() + host.emitters.live(), 0, "released at landing")
end)

test("S01 travel: the carrier is CFrame-driven (zero velocity), so no emitter may depend on velocity", function()
	local e = (require(game:GetService("ServerStorage").TestSupport.LegacyS01) :: any).travelFor(0.3).emitters
	for i, layer in e do
		expect(layer.orientation ~= "VelocityParallel", "emitter " .. i .. " has no velocity orientation")
		expect(layer.velocityInheritance == nil, "emitter " .. i .. " has no velocity inheritance")
	end
	for _, i in { 1, 2, 3 } do
		expect(e[i].lockedToPart == true, "flame stage " .. i .. " rides the carrier")
	end
end)
