-- Highway Hag (W3B1, kit HighwayHag): coin wheels on fire, locks of her hair, a toll lantern, the mouth of a road tunnel. Props: tools/dice_props/HAG.py.
-- Her clips carry the camera feel of her own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local FIRE, GOLD, HAIR = hex("FF8129"), hex("FFC04A"), hex("F4E8E4")
local K = require(script.Parent.BossFxKit)(
	"HighwayHagFx",
	{ pale = hex("FFF1C4"), main = FIRE, deep = hex("B2301E"), rock = hex("7A6A78") }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back, hover = Motion.keys, Motion.back, Motion.hover
local up, tau = Vector3.yAxis, math.pi * 2
local LID = math.pi / 2 -- lean that lays a coin flat, face up

local function handOf(rig, side, k)
	return RigJoint.Position(rig, "Hand_" .. side) or floor(rig.model:GetPivot().Position) + up * 2 * k
end

local function cellAt(info, cell, arena)
	return floor(Layout.CellPosition(cell, info.Seat, arena or info.Arena))
end

-- The burst of light and broken road where a palm lands.
local function slap(pos, k, stones)
	prop(
		CFrame.new(pos + up * 0.3),
		"HagFlare",
		keys(
			{ { 0, { s = 0.3 } }, { 0.3, { s = 1, yaw = 0.3 }, "out" }, { 1, { s = 1.05, yaw = 0.4, sy = 0.4 }, "in" } },
			0.02,
			0.45
		),
		0.5,
		{ k = k }
	)
	K.crater(pos, 13 * k, 3, FIRE, 1.3)
	K.fling(pos + up, { "HagRock", "HagGem" }, stones, 12, 15, 0.8 * k)
	K.play({ K.embers(16, 24, 1.2), K.dust(6, 5) }, pos + up)
end

-- 1. Highway Dash: two coin wheels catch fire beside her and she tears up the road on them -----------------------------------------------------

local function dashWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, wheels = K.tall(rig), { s:prop("HagWheel"), s:prop("HagWheel") }
		local streaks = { s:prop("HagStreak"), s:prop("HagStreak") }
		s:emit({ K.motes({ { 0, GOLD }, { 1, FIRE } }, 24, 1.1) }, floor(info.Position) + up)
		return function(t, u)
			local at = K.stance(rig, floor(info.Position))
			local grown = back(math.min(t / 0.35, 1))
			for i, put in wheels do -- they rev on the spot, then bite
				local side = if i == 1 then 1 else -1
				put(
					at * CFrame.new(side * 5.4 * k, 2.4 * k * grown + 0.12 * math.sin(t * 50 + i), -1.5 * k),
					{ s = 0.95 * k * grown, pitch = if still() then 0 else -(4 * t + 12 * t * t) },
					1
				)
				streaks[i](
					at * CFrame.new(side * 5.4 * k, 0, 1.2 * k),
					{ s = 0.8 * k * math.max(snap(u), 0.01), sz = 0.3 + 0.9 * u, sy = 1 + 0.12 * math.sin(t * 34 + i) },
					u * 3
				)
			end
		end
	end)
end

local function dashCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	if not (data.From and data.Distance) then
		return
	end
	local function road(u)
		return floor(Layout.PositionAt(data.From + (data.Distance - data.From) * u, info.Seat, info.Arena))
	end
	local COUNT, RUN = if K.low() then 3 else 6, 0.42
	for i = 1, COUNT do -- the fire she leaves, corners included
		local a, b = road((i - 1) / COUNT), road(i / COUNT)
		if (b - a).Magnitude > 0.1 then
			prop(
				CFrame.lookAt(b, a) * CFrame.Angles(0, math.pi, 0),
				"HagStreak",
				keys({
					{ 0, { s = 0.3, sy = 0.4 } },
					{ 0.14, { s = 1.05, sy = 1.2 }, "out" },
					{ 0.6, { s = 1, sy = 0.9 } },
					{ 1, { s = 0.8, sy = 0.15 }, "in" },
				}, 0.02, 0.8),
				1.15,
				{ k = 0.95 * k, delay = RUN * i / COUNT }
			)
			after(RUN * i / COUNT / Clock.Mult(), function()
				K.play({ K.embers(8, 18, 1.1), K.dust(4, 3) }, b + up)
			end)
		end
	end
	scene(RUN + 0.7, function(s) -- the wheels run ahead of her and roll out
		local wheels = { s:prop("HagWheel"), s:prop("HagWheel") }
		return function(t)
			local u = math.clamp(t / RUN, 0, 1)
			local at, ahead = road(u), road(math.min(u + 0.06, 1))
			local over = snap((t - RUN) / 0.7)
			local way = if (ahead - at).Magnitude > 0.05 then CFrame.lookAt(at, ahead) else K.stance(rig, at)
			for i, put in wheels do
				local side = if i == 1 then 1 else -1
				put(
					way
						* CFrame.new(side * (5.4 + 2 * over) * k, 2.4 * k, -(2 + 6 * over) * k)
						* CFrame.Angles(0, 0, side * 1.2 * over),
					{ s = 0.95 * k, pitch = -t * 22 },
					(RUN + 0.7 - t) * 4
				)
			end
		end
	end)
	slap(road(0), k, 6)
	for _, also in data.Also or {} do
		if also.Op == "Haste" then -- her fire catches on whoever runs near her
			for _, e in K.near(info.Seat, road(1), also.Radius or 18) do
				K.wear(e, also.Seconds or 5, "HagStreak", {
					k = 0.34,
					back = 0.8,
					bits = { K.motes({ { 0, GOLD }, { 1, FIRE } }, 7, 0.8, 1) },
					pose = function(t)
						return { sy = 1 + 0.2 * math.sin(t * 17) }
					end,
				})
			end
		end
	end
	after(RUN / Clock.Mult(), function()
		slap(road(1), k, 8)
		K.wave(road(1), "RingThick", FIRE, 26 * k, 0.5)
	end)
end

-- 2. Hair Snare: the mane is thrown at three dice and ties itself round them; the first knot can be broken --------------------------------------

local function hairWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, count = K.tall(rig), if K.low() then 3 else 5
		local strands = {}
		for i = 1, count do
			strands[i] = s:prop("HagStrand")
		end
		s:emit({ K.motes(HAIR, 16, 1) }, floor(info.Position) + up * 5)
		return function(t, u)
			local head = K.headOf(rig, floor(info.Position)) + up * 1.5 * k
			local turn = if still() then 0 else 10 * u * u
			for i, put in strands do -- they stream out of the swinging mane, longer and longer
				local a = tau * i / count + turn
				put(
					CFrame.new(head) * CFrame.Angles(0, a, 0) * CFrame.Angles(0.25 + 0.3 * math.sin(a), 0, 0),
					{ s = 0.75 * k, sz = 0.2 + 0.85 * snap(u), roll = 0.4 * math.sin(t * 9 + i) },
					t * 5
				)
			end
		end
	end)
end

local function hairCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local from, REACH = K.headOf(rig, floor(info.Position)) + up * k, 0.2
	K.play({ K.embers(12, 20, 1, HAIR) }, from)
	for i, cell in data.Cells or {} do
		local target, wait = cellAt(info, cell), 0.06 * (i - 1)
		local tip = target + up * K.DIE_MIDDLE
		scene(wait + 0.75, function(s)
			local put = s:prop("HagStrand")
			return function(t)
				local u = t - wait
				local out = if u < REACH then snap(u / REACH) else 1 - 0.9 * snap((u - REACH - 0.18) / 0.35)
				local start = if u > REACH + 0.18 then tip:Lerp(from, 0.1) else from -- it tears off and is pulled in by the knot
				local span = (tip - start).Magnitude
				put(
					if u > REACH + 0.18
						then CFrame.lookAt(tip + (from - tip).Unit * span * out, tip)
						else CFrame.lookAt(from, tip),
					{ sx = 1.1, sz = math.max(span * out / 9, 0.02), roll = 0.25 * math.sin(t * 30) },
					if u > 0 then (0.72 - u) * 6 else 0
				)
			end
		end)
		K.hold(CFrame.new(target) * CFrame.Angles(0, math.pi + 0.5 * (i - 2), 0), "HagLoop", data.Seconds or 9, {
			k = 0.94,
			delay = wait + REACH,
			cell = cell,
			id = data.ObjectId,
			every = 1.6,
			motion = function(u) -- it tightens in pulls
				local pull = math.max(0, math.sin(tau * u)) ^ 4
				return { sx = 1 - 0.05 * pull, sz = 1 - 0.05 * pull, sy = 1 + 0.1 * pull }
			end,
		})
		after((wait + REACH) / Clock.Mult(), function()
			K.feel("Shake", 0.14)
			K.wave(target, "RingThin", HAIR, 12, 0.4)
			K.fling(target + up, "HagTuft", 4, 8, 11, 0.32)
			K.play({ K.dust(4, 3), K.embers(8, 14, 0.9, HAIR) }, target + up)
		end)
	end
end

-- 3. Ember Toll: a coin turns over her open hand until the fist closes; two dice burn beside the toll lantern until the fare is due ----------------

local function tollWindup(info, _, rig, seconds)
	return scene(seconds + 0.05, function(s)
		local k, coin, gems = K.tall(rig), s:prop("HagCoin"), s:orbit("HagGem", 6)
		s:emit({ K.motes({ { 0, GOLD }, { 1, FIRE } }, 18, 0.9) }, floor(info.Position) + up * 3)
		return function(t, u)
			local grip = snap((u - 0.62) / 0.16) -- the fist closes on it
			local at = handOf(rig, "R", k) + (up * 2.6 + Vector3.zAxis * 1.2) * k * (1 - grip)
			coin(
				K.view(at),
				{ s = 0.62 * k * back(math.min(t / 0.35, 1)) * (1 - 0.95 * grip), yaw = if still() then 0 else t * 7 },
				(1 - grip) * 6
			)
			gems(
				CFrame.new(at) * CFrame.Angles(0.35, 0, 0.2),
				(4.6 - 3.8 * u) * k,
				if still() then 0 else 3 * t + 5 * t * t,
				{ s = 0.8 * k },
				t * 4
			)
		end
	end)
end

local function tollCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local fist, FLIGHT = floor(handOf(rig, "R", k)), 0.36
	slap(fist, 1.1 * k, 7)
	K.wave(fist, "RingThick", FIRE, 24 * k, 0.45)
	for i, cell in data.Cells or {} do
		local target, wait = cellAt(info, cell), 0.09 * (i - 1)
		scene(wait + FLIGHT, function(s)
			local put = s:prop("HagCoin")
			return function(t)
				local u = math.clamp((t - wait) / FLIGHT, 0, 1)
				put(
					K.view(fist:Lerp(target + up * K.DIE_TOP, u) + up * 34 * u * (1 - u)),
					{ yaw = t * 16, s = 0.62 },
					if u > 0 then 1 else 0
				)
			end
		end)
		local seconds = data.Seconds or data.Delay or 7
		K.hold(K.view(target), "HagFire", seconds, {
			k = 0.86,
			delay = wait + FLIGHT,
			cell = cell,
			id = data.ObjectId,
			every = 0.7,
			motion = function(u)
				local a = tau * u
				return {
					sy = 1 + 0.1 * math.sin(a) + 0.05 * math.sin(3 * a),
					sx = 1 - 0.03 * math.sin(a),
					sz = 1 - 0.03 * math.sin(a),
				}
			end,
		})
		K.hold(K.view(target + up * (K.DIE_TOP + 4.4)), "HagGem", seconds, {
			k = 1.15,
			delay = wait + FLIGHT + 0.1,
			cell = cell,
			id = data.ObjectId,
			every = 2,
			motion = hover({}, { laps = 1, bob = 0.35 }),
		})
		after((wait + FLIGHT) / Clock.Mult(), function()
			K.feel("Shake", 0.16)
			K.wave(target, "RingThin", FIRE, 14, 0.4)
			K.play({ K.embers(18, 24, 1.2), K.glow(FIRE, 12) }, target + up * 2)
		end)
	end
end

-- The fare falls due: the fire takes the die and leaves a coin.
local function toll(record, arena)
	local info = record.Info
	if record.Ability ~= "EmberToll" or info.Op ~= "strike" then
		return
	end
	for _, cell in info.Cells or {} do
		local target = cellAt(info, cell, arena)
		K.release(cell, 0.12)
		K.feel("Play", "SlamLight")
		prop(
			K.view(target),
			"HagFire",
			keys(
				{ { 0, { s = 0.9 } }, { 0.22, { s = 1.15, sy = 1.7 }, "out" }, { 1, { s = 0.9, sy = 0.1 }, "in" } },
				0.01,
				0.75
			),
			0.7
		)
		prop(
			K.view(target + up * (K.DIE_TOP + 2)),
			"HagCoin",
			keys({
				{ 0, { s = 0.2 } },
				{ 0.25, { y = 5, s = 0.75, yaw = 6 }, "out" },
				{ 1, { y = 7.5, s = 0.6, yaw = 14 }, "line" },
			}, 0.02, 0.75),
			0.85
		)
		K.crater(target, 11, 3, FIRE, 1.2)
		K.fling(target + up * K.DIE_TOP, "HagGem", 8, 11, 15, 0.7)
		K.wave(target, "RingThick", FIRE, 15, 0.4)
		K.play({ K.embers(24, 28, 1.3), K.glow(GOLD, 14) }, target + up * K.DIE_TOP)
	end
end

-- 4. Tunnel Howl: she digs until the road tunnel stands behind her; what she howls into it comes out over the board ---------------------------------

local function tunnelWindup(info, _, rig, seconds)
	return scene(seconds + 0.9, function(s)
		local k, mouth = K.tall(rig), s:prop("HagTunnel")
		local swirls, dirt = { s:prop("HagSwirl"), s:prop("HagSwirl") }, s:orbit("HagRock", 8)
		local pos = floor(info.Position)
		s:emit({ K.motes({ { 0, GOLD }, { 1, FIRE } }, 22, 1.2), K.dust(5, 6) }, pos + up)
		return function(t, u)
			local rise = snap(u * 1.5) -- it climbs in jerks, one with every pull of her hands
			local jerk = if still() then 0 else 0.25 * math.abs(math.sin(t * (6 + 4 * u))) * (1 - rise)
			local howl = snap((t - seconds) / 0.25)
			mouth(
				K.view(pos - Vector3.zAxis * 5.5 * k),
				{ y = -11 * k * (1 - rise) + jerk, s = 1.12 * k * (1 + 0.06 * howl) },
				t * 5
			)
			for i, put in swirls do
				local dir = if i == 1 then -1 else 1
				put(CFrame.new(pos + up * (0.1 + 0.35 * i) + Vector3.zAxis * 2 * k), {
					s = (0.35 + 0.75 * u + 0.5 * howl) * (if i == 1 then 1 else 0.55) * k,
					yaw = if still() then 0 else dir * (1.5 * t + 1.6 * t * t),
				}, u * 3)
			end
			dirt(
				CFrame.new(pos + up * (1 + 2 * math.abs(math.sin(t * 5)))),
				(7 - 1.5 * u) * k,
				if still() then 0 else t * 1.4,
				{ s = 0.7 * k, lean = t * 3 },
				t * 3
			)
		end
	end)
end

local function tunnelCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	for i = 0, 2 do -- the howl: bands of the swirl run out over the floor
		prop(
			CFrame.new(pos + up * (0.5 + 0.3 * i)),
			"HagSwirl",
			keys({ { 0, { s = 0.5 } }, { 1, { s = 2.3 - 0.3 * i, yaw = 2.6 + i }, "out" } }, 0.05, 0.45),
			0.8,
			{ k = k, delay = 0.11 * i }
		)
	end
	K.wave(pos, "RingThick", GOLD, 40 * k, 0.6)
	K.fling(pos + up * 3, { "HagRock", "HagGem", "HagTuft" }, 14, 16, 17, 0.7 * k)
	K.play({ K.embers(30, 34, 1.4), K.glow(GOLD, 24, 0.6), K.dust(9, 7) }, pos + up * 4)
	for _, also in K.each("TunnelHowl", data) do
		if also.Op == "Silence" then
			for i, cell in also.Cells or {} do -- a coin lands on the die like a lid
				local target = cellAt(info, cell)
				K.hold(K.view(target + up * (K.DIE_TOP + 0.35)), "HagCoin", also.Seconds or 5, {
					k = 0.86,
					drop = 26,
					delay = 0.16 + 0.08 * i,
					cell = cell,
					motion = function()
						return { lean = LID }
					end,
				})
				after((0.46 + 0.08 * i) / Clock.Mult(), function()
					K.feel("Shake", 0.14)
					K.wave(target, "RingThin", GOLD, 12, 0.35)
					K.fling(target + up * K.DIE_TOP, "HagGem", 5, 9, 11, 0.5)
					K.play({ K.embers(10, 16, 1), K.dust(3, 3) }, target + up * K.DIE_TOP)
				end)
			end
		end
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Coins and embers circle her; the fire on the floor is there from the second phase, her raised mane at the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes({ { 0, GOLD }, { 1, FIRE } }, 4 + 4 * phase, 1) }, Vector3.zero, host)
		local coins, gems = s:orbit("HagCoin", 2 + phase), s:orbit("HagGem", 3 + phase)
		local fire = if phase >= 2 then s:prop("HagSwirl") else nil
		local mane = if phase == 3 then s:prop("HagMane") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position) -- not e.part: the dash slides the model
			host.CFrame = CFrame.new(pos + up)
			coins(
				CFrame.new(pos + up * (7 + 0.4 * math.sin(time * 1.6)) * k) * CFrame.Angles(0.2, 0, 0.12),
				8.4 * k,
				time * 0.7,
				{ s = 0.36 * k, yaw = time * 2.4 },
				t * 3
			)
			gems(
				CFrame.new(pos + up * (4 + 0.4 * math.sin(time * 1.3)) * k) * CFrame.Angles(-0.16, 0, 0.1),
				8 * k,
				-time * 0.9,
				{ s = 0.75 * k, y = 0.6 * math.sin(time * 2.2) },
				t * 3
			)
			if fire then
				fire(CFrame.new(pos + up * 0.15), { s = 1.05 * k, yaw = -time * 1.1 }, t * 3)
			end
			if mane then
				mane(
					K.view((RigJoint.Position(rig, "Chest") or pos + up * 5 * k) + (up * 1.2 - Vector3.zAxis * 3.4) * k),
					{ s = (0.72 + 0.02 * math.sin(time * 3)) * k * back(math.min(t / 0.6, 1)) },
					t * 3
				)
			end
		end
	end)
end

local function banners(pos, k, seconds)
	for _, side in { 1, -1 } do
		prop(
			K.view(pos + Vector3.new(side * 9.5, 0, -3.5) * k) * CFrame.Angles(0, 0, side * 0.12),
			"HagBanner",
			keys({
				{ 0, { y = 22, roll = side * 0.5 } },
				{ 0.12, { y = -0.6, roll = 0 }, "in" },
				{ 0.2, { roll = side * 0.1 } },
				{ 0.3, { roll = 0 } },
				{ 0.82, { y = -0.6 } },
				{ 1, { y = -11 }, "in" },
			}, 0.01, 0.97),
			seconds,
			{ k = 1.05 * k, real = true, delay = if side > 0 then 0 else 0.08 }
		)
	end
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	after(0.28, function() -- she drops on all fours and the road breaks
		prop(
			K.view(pos),
			"HagRoad",
			keys({
				{ 0, { y = -2.5, s = 0.8 } },
				{ 0.1, { y = 0.5, s = 1.05 }, "back" },
				{ 0.16, { y = 0, s = 1 } },
				{ 0.8, { y = 0 } },
				{ 1, { y = -3.4 }, "in" },
			}, 0.02, 0.98),
			2.4,
			{ k = 1.05 * k, real = true }
		)
		for _, side in { 1, -1 } do
			slap(pos + Vector3.new(side * 4, 0, 3) * k, k, 5)
		end
		K.wave(pos, "RingThick", FIRE, 32 * k, 0.55)
		banners(pos, k, 2.3)
	end)
	after(1.2, function() -- the first roar
		K.wave(pos, "RingThick", GOLD, 34 * k, 0.6)
		K.wave(pos, "RingThin", HAIR, 44 * k, 0.7, 0.1)
		K.play({ K.embers(24, 28, 1.3), K.glow(FIRE, 20, 0.5) }, pos + up * 6)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.6, function(s) -- her hair stands up like a fan and burns at both ends
		local mane, ring = s:prop("HagMane"), s:orbit("HagGem", 7)
		return function(t, u)
			local open = back(math.min(t / 0.4, 1))
			mane(
				K.view(pos + (up * 6.4 - Vector3.zAxis * 3.8) * k),
				{ s = (1 + 0.1 * phase) * k * math.max(open, 0.01), sx = 0.35 + 0.65 * open },
				(1 - u) * 5
			)
			ring(
				K.view(pos + (up * 7 - Vector3.zAxis * 3) * k) * CFrame.Angles(math.pi / 2, 0, 0),
				(7 + 6 * snap(u)) * k,
				t,
				{ s = 1.2 * k, lean = -math.pi / 2 },
				(1 - u) * 4
			)
		end
	end, true)
	if phase == 2 then
		slap(pos + Vector3.new(4, 0, 3) * k, 1.1 * k, 7)
	else
		banners(pos, k, 1.65)
	end
	K.fling(pos + up * 5, { "HagTuft", "HagGem" }, 12, 15, 16, 0.5 * k)
	K.wave(pos, "RingThick", FIRE, 32 * k, 0.6)
	K.play({ K.embers(30, 34, 1.4), K.glow(FIRE, 22, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(FIRE, 16, 0.6), K.embers(16, 22, 1.1) }, pos + up * 6)
	K.fling(pos + up * 7, "HagTuft", 7, 11, 12, 0.6 * k, nil, 1.3)
	after(1.1, function() -- she goes down: the lantern's head, her coins and her hair fly off
		scene(1.7, function(s)
			local lamp = s:prop("HagLamp")
			return function(t, u)
				local y = math.max(3 + 15 * t - 22 * t * t, 1.4)
				lamp(
					K.view(pos + Vector3.new(6 * snap(u), y, 3 * snap(u)) * k),
					{ roll = -3.4 * snap(u * 1.2), yaw = 0.8 * t, s = 0.95 * k },
					(1 - u) * 5
				)
			end
		end)
		K.fling(pos + up * 2, "HagCoin", 7, 13, 17, 0.4 * k, nil, 1.5)
		K.fling(pos + up * 3, { "HagTuft", "HagRock", "HagGem" }, 18, 16, 19, 0.75 * k, nil, 1.6)
		K.crater(pos, 19 * k, 5, FIRE, 1.9)
		K.wave(pos, "RingThick", GOLD, 34 * k, 0.6)
		K.play({ K.embers(34, 34, 1.5), K.dust(10, 9), K.glow(GOLD, 24, 0.7) }, pos + up * 3)
	end)
end

return K.Module({
	Windup = { HighwayDash = dashWindup, HairSnare = hairWindup, EmberToll = tollWindup, TunnelHowl = tunnelWindup },
	Cast = { HighwayDash = dashCast, HairSnare = hairCast, EmberToll = tollCast, TunnelHowl = tunnelCast },
	Fade = { TunnelHowl = 0.8 },
	State = toll,
	Ahead = 5, -- the server's spot is inside a boss this size
	Top = { HairKnot = 3, TollLantern = 8, SpiralCoin = 3.6 },
	Looks = {
		HairKnot = K.stand("HagBow", { k = 0.72, every = 2.4, motion = hover({}, { rock = 0.06 }) }),
		TollLantern = K.stand("HagLantern", {
			k = 0.92,
			more = function(s, foot)
				s:emit({ K.motes({ { 0, GOLD }, { 1, FIRE } }, 8, 0.9) }, foot + up * 7)
				local gems = s:orbit("HagGem", 3)
				return function(t)
					gems(
						CFrame.new(foot + up * 6),
						3.8,
						if still() then 0 else t * 1.6,
						{ s = 0.7, y = 0.4 * math.sin(t * 2) },
						t * 3
					)
				end
			end,
		}),
		SpiralCoin = K.stand(
			"HagCoin",
			{ k = 1.05, every = 3.2, motion = hover({ y = 3.4 }, { turn = 0.5, bob = 0.3 }) }
		),
	},
	Shards = {
		HairKnot = { "HagTuft", WHITE, 0.4 },
		TollLantern = { "HagRock", WHITE, 0.9 },
		SpiralCoin = { "HagGem", WHITE, 1 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.5, [3] = 0.76 },
	Phase = phaseUp,
	Death = death,
})
