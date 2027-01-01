-- Seam Shifter (W4B3, kit SeamShifter): great clay hands, laughing souls, seams sewn round dice, blue soul fire. Props: tools/dice_props/SEA.py.
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local SOUL, CLAY = hex("4FE3EC"), hex("9A8BD0")
local K = require(script.Parent.BossFxKit)(
	"SeamShifterFx",
	{ pale = hex("DDFCFF"), main = SOUL, deep = hex("5A4E9A"), rock = hex("8A80B4") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local keys, back = Motion.keys, Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, hex("E8FEFF") }, { 0.4, SOUL }, { 1, hex("6E5FC0") } }
local CLODS = { "SeaCube", "SeaShard", "SeaSpark" }

-- Where a hand of clay comes down.
local function strike(target, k)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", SOUL, 13 * k, 0.35)
	K.fling(target + up, CLODS, 7, 9, 13, 0.75 * k)
	K.play({ K.embers(12, 18, 1, BITS), K.dust(4, 3) }, target + up * 2)
end

-- A seam sewn round a die for a while, soul fire licking out of it.
local function sew(target, seconds, delay, cell, id)
	K.held(seconds, delay, cell, id, function(s)
		local seam, fire = s:prop("SeaStitch"), s:orbit("SeaFlame", 4)
		return function(t, grown, left)
			local time, size = if still() then 0 else t, back(grown) * math.max(left, 0.01)
			seam(
				CFrame.new(target + up * K.DIE_MIDDLE),
				{ s = (1.6 - 0.6 * snap(t / 0.25)) * 0.98, sy = 1 + 0.06 * math.sin(time * 5), yaw = 1.6 * (1 - grown) },
				math.min(grown * 3, left)
			)
			fire(CFrame.new(target), 3.2, 0.6, { s = 0.62 * size, sy = 1 + 0.18 * math.sin(time * 9 + cell) }, 1)
		end
	end)
end

-- 1. Soul Twist: a hand of clay as big as the board reaches down on each die, turns it like a doorknob and sews it up --------------------------------------

local TWIST = 0.26 -- the second beat of the clip

local function twistWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, hands = K.tall(rig), { s:prop("SeaHand"), s:prop("SeaHand") }
		local fire = s:orbit("SeaFlame", 7)
		s:emit({ K.motes(BITS, 20, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			local grown = back(math.clamp((u - 0.08) / 0.5, 0, 1))
			for i, put in hands do -- they grow out of the floor behind his shoulders and flex
				local side = 2 * i - 3
				put(K.view(pos + (Vector3.xAxis * side * 7.4 + up * (-8 + 10 * grown) - Vector3.zAxis * 2.5) * k), {
					s = 0.92 * k,
					roll = -0.16 * side + 0.05 * math.sin(time * 9 + i),
					lean = -0.3 * snap((u - 0.8) / 0.2),
				}, u * 6)
			end
			fire(
				CFrame.new(pos),
				(7.6 - 1.6 * u) * k,
				time * 0.8,
				{ s = (0.7 + 0.4 * u) * k, sy = 1 + 0.2 * math.sin(time * 13) },
				u * 4
			)
		end
	end)
end

local function twistCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	K.wave(floor(info.Position), "RingThick", CLAY, 26 * k, 0.45)
	K.play({ K.embers(20, 26, 1.1, BITS), K.glow(SOUL, 15) }, K.hand(rig, "R"))
	local done = {}
	for _, also in K.each("SoulTwist", data) do
		for i, cell in also.Cells or {} do
			if not done[cell] then
				done[cell] = true
				local target = K.cell(info, cell)
				local wait = 0.03 * ((i - 1) // 2)
				scene(wait + 1, function(s) -- fingers down, cuff up: press, turn, let go
					local hand = s:prop("SeaHand")
					return function(t)
						local u = t - wait
						local down, turned = snap(u / 0.13), snap((u - TWIST) / 0.16)
						local gone = snap((u - 0.62) / 0.36)
						local y = K.DIE_TOP + 24 - 19.4 * down + 1.2 * turned * (1 - turned) * 4 + 20 * gone
						hand(
							CFrame.new(target + up * y) * CFrame.Angles(math.pi, 0, 0),
							{ s = 0.66, yaw = 0.3 * i + 2.6 * turned, sy = 1 - 0.14 * down * (1 - turned) },
							if u > 0 then (1 - gone) * 4 else 0
						)
					end
				end)
				sew(target, 2.4, wait + TWIST, cell)
				K.later(wait + 0.12, function()
					strike(target, 1)
				end)
				K.later(wait + TWIST + 0.1, function()
					K.wave(target, "RingThin", CLAY, 11, 0.35)
					K.play({ K.embers(9, 15, 0.9, BITS) }, target + up * K.DIE_MIDDLE)
				end)
			end
		end
		if also.Op == "Swap" then
			local cells = also.Cells or {}
			for i = 1, #cells - 1, 2 do -- the souls of two dice change houses
				local a, b = K.cell(info, cells[i]), K.cell(info, cells[i + 1])
				scene(TWIST + 0.75, function(s)
					local ghosts = { s:prop("SeaGhost"), s:prop("SeaGhost") }
					return function(t)
						local u = math.clamp((t - TWIST) / 0.6, 0, 1)
						for n, put in ghosts do
							local from, to = if n == 1 then a else b, if n == 1 then b else a
							local function at(v)
								return from:Lerp(to, v) + up * (K.DIE_TOP + (10 + 4 * n) * v * (1 - v))
							end
							put(
								CFrame.lookAt(at(u), at(u + 0.05)),
								{ s = 0.6, roll = 0.3 * math.sin(t * 14) },
								math.min(u * 8, (1 - u) * 8)
							)
						end
					end
				end)
			end
		end
	end
end

-- 2. Soul Surge: he pours himself down the road as a wave of clay with laughing souls in it ------------------------------------------------------------

local function surgeWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, ghosts, cubes = K.tall(rig), s:orbit("SeaGhost", 4), s:orbit("SeaCube", 7)
		local arcs = s:orbit("SeaCrescent", 3)
		s:emit({ K.motes(BITS, 20, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			ghosts(
				CFrame.new(pos + up * (2 + 5 * u) * k) * CFrame.Angles(0.15, 0, 0.1),
				(10.5 - 6 * u * u) * k,
				-(2 * time + 4 * time * time),
				{ s = (0.8 - 0.35 * u) * k, yaw = math.pi / 2 },
				u * 5
			)
			cubes(
				CFrame.new(pos + up * (0.6 + 4 * u * u) * k),
				(8 - 4 * u) * k,
				2 * time + 3 * time * time,
				{ s = 0.9 * k, lean = time * 4 },
				u * 4
			)
			arcs(CFrame.new(pos), 0, time * 3, { s = (1.25 - 0.45 * u) * k, sy = 1 + u }, u * 4)
		end
	end)
end

local function surgeCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	if not (data.From and data.Distance) then
		return
	end
	local function road(u)
		return floor(Layout.PositionAt(data.From + (data.Distance - data.From) * u, info.Seat, info.Arena))
	end
	local LAND, COUNT = 0.38, if K.low() then 4 else 6
	for i = 0, COUNT - 1 do -- the clay it leaves behind it sinks away one crest after the other
		local u = i / COUNT
		local at, ahead = road(u), road(math.min(u + 0.06, 1))
		local way = if (ahead - at).Magnitude > 0.05 then CFrame.lookAt(at, ahead) else K.stance(rig, at)
		K.prop(
			way,
			"SeaWave",
			keys({
				{ 0, { y = -5, sy = 0.4 } },
				{ 0.22, { y = 0, sy = 1.25 }, "back" },
				{ 0.5, { sy = 1 } },
				{ 1, { y = -6, sy = 0.7 }, "in" },
			}, 0.05, 0.95),
			1.05,
			{ k = 0.92 * k, delay = 0, real = true }
		)
		after(LAND * u, function()
			K.play({ K.embers(8, 16, 1, BITS) }, at + up * 4)
		end)
	end
	for i = 1, 2 do -- souls run with him on both sides
		scene(LAND + 0.45, function(s)
			local ghost = s:prop("SeaGhost")
			return function(t)
				local u = math.min(t / (LAND + 0.1), 1)
				local at, ahead = road(u), road(math.min(u + 0.08, 1))
				local way = if (ahead - at).Magnitude > 0.05 then CFrame.lookAt(at, ahead) else K.stance(rig, at)
				ghost(
					way * CFrame.new((2 * i - 3) * 6 * k, (4 + 2 * math.sin(t * 9 + i)) * k, 0),
					{ s = 0.8 * k, roll = 0.3 * math.sin(t * 11) },
					(LAND + 0.45 - t) * 5
				)
			end
		end, true)
	end
	K.play({ K.glow(SOUL, 15), K.dust(6, 5) }, road(0) + up * 3)
	after(LAND, function()
		local to = road(1)
		K.crater(to, 15 * k, 5, SOUL, 1.2)
		K.wave(to, "RingThick", SOUL, 28 * k, 0.5)
		K.fling(to + up, CLODS, 12, 13, 15, 0.95 * k)
		K.play({ K.embers(20, 26, 1.2, BITS), K.dust(7, 6) }, to + up)
		for _, also in K.each("SoulSurge", data) do
			if also.Op == "Haste" then
				for i, e in K.near(info.Seat, to, also.Radius or 16) do
					K.wear(e, also.Seconds or 5, "SeaFlame", {
						k = 0.75,
						back = 1.4,
						bits = if i <= 6 then { K.motes(BITS, 6, 0.7, 0.9) } else nil,
						pose = function(t)
							return { lean = 0.55, sy = 1 + 0.2 * math.sin(t * 17), yaw = 0.3 * math.sin(t * 6) }
						end,
					})
				end
			end
		end
	end)
end

-- 3. Stitched Idol: he kneads three souls into one laughing idol and claps it down; it holds two dice sewn up in clay fingers ----------------------------------

local function idolWindup(info, _, rig, seconds)
	return scene(seconds + 0.04, function(s)
		local k, idol, cubes, ghosts = K.tall(rig), s:prop("SeaIdol"), s:orbit("SeaCube", 8), s:orbit("SeaGhost", 3)
		s:emit({ K.motes(BITS, 18, 0.9) }, floor(info.Position) + up * 6)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			local middle = (K.hand(rig, "L") + K.hand(rig, "R")) / 2
			local made = snap((u - 0.3) / 0.5)
			idol(K.view(middle + up * (0.4 - 4.8 * 0.34 * made) * k), {
				s = (0.06 + 0.32 * made) * k,
				sx = 1 + 0.18 * math.sin(time * 26) * (1 - made),
				sy = 1 - 0.18 * math.sin(time * 26) * (1 - made),
				yaw = 6 * (1 - made),
			}, (u - 0.2) * 8)
			cubes(
				CFrame.new(middle) * CFrame.Angles(0.3, 0, 0.2),
				(6 * (1 - u) + 1.8) * k,
				3 * time + 4 * time * time,
				{ s = 0.75 * k, lean = time * 5 },
				u * 5
			)
			ghosts(
				CFrame.new(pos + up * 5 * k),
				(8.5 - 3 * u) * k,
				-2.2 * time,
				{ s = 0.55 * k, yaw = math.pi / 2 },
				u * 4
			)
		end
	end)
end

local function idolCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos, FLIGHT = floor(info.Position), 0.34
	local from = K.hand(rig, "R")
	K.wave(pos, "RingThin", SOUL, 26 * k, 0.45)
	K.play({ K.embers(18, 24, 1.1, BITS), K.glow(SOUL, 14) }, from)
	for i, cell in data.Cells or {} do
		local target, wait = K.cell(info, cell), 0.1 * (i - 1)
		scene(wait + FLIGHT, function(s)
			local ghost = s:prop("SeaGhost")
			local function at(u)
				return from:Lerp(target + up * K.DIE_TOP, u) + up * 22 * u * (1 - u)
			end
			return function(t)
				local u = math.clamp((t - wait) / FLIGHT, 0, 1)
				ghost(CFrame.lookAt(at(u), at(u + 0.05)), { s = 0.75, roll = t * 5 }, if u > 0 then 1 else 0)
			end
		end)
		K.held(data.Seconds or 9, wait + FLIGHT, cell, data.ObjectId, function(s)
			local grip = s:prop("SeaGrip")
			return function(t, grown, left)
				local squeeze = if still() then 0 else 0.03 * math.sin(t * 3 + i)
				grip(
					K.view(target - up * 7 * ((1 - snap(t / 0.25)) + (1 - left))),
					{ s = 0.84, sx = 1 - squeeze, sz = 1 - squeeze, sy = 1 + squeeze },
					if grown > 0 then 1 else 0
				)
			end
		end)
		sew(target, data.Seconds or 9, wait + FLIGHT + 0.12, cell, data.ObjectId)
		K.later(wait + FLIGHT, function()
			strike(target, 1.05)
		end)
	end
end

-- 4. True Form: a stitched cocoon shuts round him and cracks with light for three seconds, then bursts ------------------------------------------------------

local function formWindup(info, _, rig, seconds)
	return scene(seconds + 0.02, function(s)
		local k, shell, arcs = K.tall(rig), s:prop("SeaCocoon"), s:orbit("SeaCrescent", 4)
		local fire, seams = s:orbit("SeaFlame", 8), s:orbit("SeaSeam", 6)
		s:emit({ K.motes(BITS, 26, 1.1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			local shut = snap((u - 0.14) / 0.4)
			local beat = math.max(0, math.sin(time * (4 + 6 * u))) ^ 6 * (0.03 + 0.06 * u) -- the heart in it beats faster
			shell(K.view(pos + up * (-9 + 9 * shut) * k), {
				s = 1.36 * k,
				sx = 1 + beat,
				sz = 1 + beat,
				sy = 1 - 0.5 * beat,
				roll = 0.02 * math.sin(time * 40) * u,
			}, (u - 0.1) * 10)
			arcs(
				CFrame.new(pos + up * (0.2 + 4 * u) * k),
				0,
				1.6 * time,
				{ s = (1.35 - 0.1 * u) * k, sy = 1.2 },
				math.min(u * 6, (1 - u) * 8)
			)
			fire(
				CFrame.new(pos),
				7.6 * k,
				-0.5 * time,
				{ s = (0.6 + 0.6 * u) * k, sy = 1 + 0.2 * math.sin(time * 12) },
				u * 4
			)
			seams(
				CFrame.new(pos + up * (8 + 0.6 * math.sin(time * 3)) * k),
				(8.6 - 1.4 * u) * k,
				1.2 * time,
				{ s = 0.7 * k, roll = 0.6 },
				u * 4
			)
		end
	end)
end

local function formCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	K.crater(pos, 19 * k, 6, SOUL, 1.6)
	K.wave(pos, "RingThick", SOUL, 40 * k, 0.6)
	K.wave(pos, "RingThin", CLAY, 52 * k, 0.75, 0.08)
	K.fling(pos + up * 6, { "SeaCube", "SeaShard", "SeaSeam", "SeaCube" }, 24, 18, 17, 1.2 * k, nil, 1.3)
	K.play({ K.embers(36, 36, 1.5, BITS), K.glow(SOUL, 28, 0.7), K.dust(9, 7) }, pos + up * 7)
	scene(1.5, function(s) -- wings of hands spread for a breath
		local wings = s:prop("SeaWings")
		return function(t, u)
			local open = back(math.min(t / 0.25, 1))
			wings(K.view(floor(rig.model:GetPivot().Position) + (up * 8.4 - Vector3.zAxis * 1.6) * k), {
				s = 0.86 * k,
				sx = math.max(open, 0.05),
				roll = 0.04 * math.sin(t * 8),
				sy = 1 + 0.12 * math.sin(t * 7),
			}, (1 - u) * 5)
		end
	end)
	for _, also in K.each("TrueForm", data) do
		if also.Op == "Heal" or also.Op == "Ward" then
			local ward = also.Op == "Ward"
			local list = K.near(info.Seat, pos, also.Radius or 16)
			if ward then
				table.insert(list, 1, K.enemy(info.Id))
			end
			for i, e in list do
				local boss = e.kind == "Boss"
				K.wear(e, if ward then also.Seconds or 5 else 1.4, if ward then "SeaStitch" else "SeaFlame", {
					k = if boss then 1.9 * k else if ward then 0.6 else 1,
					y = if boss then 5.4 * k else if ward then 2.2 else 0,
					bits = if i <= 6 then { K.motes(BITS, if boss then 12 else 6, 0.8, 1) } else nil,
					pose = function(t)
						return if ward
							then { yaw = t * 1.8, sy = 1 + 0.1 * math.sin(t * 5) }
							else { sy = 1 + 0.4 * math.sin(t * 9), yaw = t * 4 }
					end,
				})
			end
		end
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Tusks of clay turn on the floor round him, soul fire and loose stitches in the air; a ghost joins at the second phase, the wings of hands at the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local arcs, fire, seams =
			s:orbit("SeaCrescent", 3), s:orbit("SeaFlame", 3 + phase), s:orbit("SeaSeam", 2 + phase)
		local ghosts = if phase >= 2 then s:orbit("SeaGhost", phase) else nil
		local wings = if phase == 3 then s:prop("SeaWings") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			arcs(CFrame.new(pos), 0, -time * 0.5, { s = 0.98 * k * back(math.min(t / 0.5, 1)) }, 1)
			fire(
				CFrame.new(pos),
				7.4 * k,
				time * 0.35,
				{ s = 0.62 * k, sy = 1 + 0.18 * math.sin(time * 8), yaw = time },
				t * 3
			)
			seams(
				CFrame.new(pos + up * (6.4 + 0.5 * math.sin(time * 1.2)) * k) * CFrame.Angles(0.2, 0, 0.12),
				7 * k,
				time * 0.6,
				{ s = 0.5 * k, roll = 0.5 * math.sin(time * 1.5), y = 0.5 * math.sin(time * 2) },
				t * 3
			)
			if ghosts then
				ghosts(
					CFrame.new(pos + up * (9.4 + 0.6 * math.sin(time * 1.7)) * k),
					8 * k,
					-time * 0.9,
					{ s = 0.5 * k, yaw = -math.pi / 2, roll = 0.15 * math.sin(time * 3) },
					t * 3
				)
			end
			if wings then
				wings(K.view(pos + (up * 8.6 - Vector3.zAxis * 1.8) * k), {
					s = 0.62 * k,
					sx = back(math.min(t / 0.6, 1)),
					roll = 0.03 * math.sin(time * 1.6),
					sy = 1 + 0.05 * math.sin(time * 2.2),
				}, 1)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(2.1, function(s) -- he unpicks the air and climbs through
		local lips, seams = s:prop("SeaLips"), s:orbit("SeaSeam", 6)
		return function(t)
			local cut, open, shut = snap(t / 0.3), back(math.clamp((t - 0.45) / 0.25, 0, 1)), snap((t - 1.5) / 0.5)
			local at = K.view(pos - Vector3.zAxis * 3.2 * k)
			lips(
				at,
				{ s = 1.1 * k, sy = math.max(cut, 0.02), sx = math.max((0.12 + 0.88 * open) * (1 - shut), 0.02) },
				(2.05 - t) * 8
			)
			seams(
				at * CFrame.new(0, 8 * k, 0) * CFrame.Angles(math.pi / 2, 0, 0),
				(6 + 5 * open) * k,
				1.4 * t,
				{ s = 0.7 * k, lean = -math.pi / 2 },
				open * (1 - shut) * 3
			)
		end
	end, true)
	after(0.5, function()
		K.play({ K.embers(22, 28, 1.2, BITS), K.glow(SOUL, 20, 0.5) }, pos + up * 8)
		K.fling(pos + up * 7, { "SeaSeam", "SeaSpark" }, 10, 13, 8, 0.8 * k)
	end)
	after(1.1, function()
		K.crater(pos, 17 * k, 5, SOUL, 1.5)
		K.wave(pos, "RingThick", SOUL, 30 * k, 0.55)
		K.fling(pos + up, CLODS, 14, 13, 14, 1.05 * k)
		K.play({ K.embers(22, 26, 1.2, BITS), K.dust(9, 7) }, pos + up * 2)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.6, function(s) -- two hands as big as he is tear out of his back, more out of the floor
		local wings, hands = s:prop("SeaWings"), s:orbit("SeaHand", 6)
		return function(t, u)
			local open = back(math.min(t / 0.35, 1))
			wings(
				K.view(pos + (up * 8.8 - Vector3.zAxis * 1.5) * k),
				{ s = (0.74 + 0.1 * phase) * k, sx = math.max(open, 0.04), sy = 1 + 0.1 * math.sin(t * 9) },
				(1 - u) * 5
			)
			hands(
				CFrame.new(pos + up * (-10 + 9.5 * snap(t / 0.3) - 11 * u ^ 3) * k),
				8.6 * k,
				0.5,
				{ s = 0.62 * k, lean = -0.25 },
				1
			)
		end
	end, true)
	K.fling(pos + up * 6, { "SeaCube", "SeaSeam", "SeaSpark" }, 18, 16, 17, 1.05 * k)
	K.crater(pos, 17 * k, 4, SOUL, 1.5)
	K.wave(pos, "RingThick", SOUL, 34 * k, 0.6)
	K.play({ K.embers(32, 34, 1.4, BITS), K.glow(SOUL, 22, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(SOUL, 16, 0.6), K.embers(16, 22, 1.1, BITS) }, pos + up * 8)
	scene(1.7, function(s) -- the souls he wore leave him
		local ghosts, seams = s:orbit("SeaGhost", 5), s:orbit("SeaSeam", 6)
		return function(t, u)
			ghosts(
				CFrame.new(pos + up * (4 + 14 * u) * k),
				(2 + 5 * u) * k,
				4 * t,
				{ s = 0.7 * k, yaw = math.pi / 2, pitch = 0.6 },
				math.min(t * 5, (1 - u) * 4)
			)
			seams(
				CFrame.new(pos + up * 6 * k),
				(3 + 9 * snap(u)) * k,
				-2 * t,
				{ s = 0.75 * k, roll = t * 4 },
				(1 - u) * 4
			)
		end
	end, true)
	after(1.05, function()
		K.crater(pos, 18 * k, 5, SOUL, 1.8)
		K.fling(pos + up * 5, { "SeaCube", "SeaCube", "SeaShard", "SeaSeam" }, 30, 16, 17, 1.25 * k, nil, 1.6)
		K.wave(pos, "RingThick", SOUL, 36 * k, 0.6)
		K.wave(pos, "RingThin", CLAY, 46 * k, 0.75, 0.08)
		K.play({ K.embers(38, 36, 1.5, BITS), K.dust(10, 8), K.glow(SOUL, 28, 0.8) }, pos + up * 5)
		scene(1.6, function(s)
			local fire = s:orbit("SeaFlame", 8)
			return function(t, u)
				fire(
					CFrame.new(pos),
					(2 + 5 * snap(u)) * k,
					t,
					{ s = 1.1 * k * (1 - u), sy = 1.2 + 0.3 * math.sin(t * 14) },
					1
				)
			end
		end, true)
	end)
end

local function idolLook(s, foot)
	s:emit({ K.motes(BITS, 10, 0.9) }, foot + up)
	local fire, ghosts = s:orbit("SeaFlame", 5), s:orbit("SeaGhost", 2)
	return function(t, pulse)
		local time = if still() then 0 else t
		fire(CFrame.new(foot), 3.9, time * 0.4, { s = 0.6 * pulse, sy = 1 + 0.2 * math.sin(time * 9) }, t * 3)
		ghosts(
			CFrame.new(foot + up * (6 + 0.6 * math.sin(time * 2))),
			4.6,
			-time * 1.4,
			{ s = 0.35, yaw = -math.pi / 2 },
			t * 3
		)
	end
end

return K.Module({
	Windup = { SoulTwist = twistWindup, SoulSurge = surgeWindup, StitchedIdol = idolWindup, TrueForm = formWindup },
	Cast = { SoulTwist = twistCast, SoulSurge = surgeCast, StitchedIdol = idolCast, TrueForm = formCast },
	Ahead = 6, -- the server's spot is inside a boss this size
	Top = { SoulIdol = 6.6, SoulCocoon = 6.2 },
	Looks = {
		SoulIdol = K.stand("SeaIdol", {
			k = 0.9,
			every = 0.9,
			motion = function(u) -- it shakes with laughter
				return { roll = 0.05 * math.sin(tau * u), sy = 1 + 0.035 * math.sin(tau * u * 2) }
			end,
			more = idolLook,
		}),
		SoulCocoon = K.stand("SeaCocoon", {
			k = 0.72,
			every = 1.1,
			motion = function(u)
				local beat = math.max(0, math.sin(tau * u)) ^ 4
				return { sx = 1 + 0.07 * beat, sz = 1 + 0.07 * beat, sy = 1 - 0.04 * beat }
			end,
			more = idolLook,
		}),
	},
	Shards = {
		SoulIdol = { "SeaCube", WHITE, 0.9 },
		SoulCocoon = { "SeaShard", WHITE, 1.1 },
	},
	Expire = {
		SoulIdol = function(foot) -- nobody broke it: something big steps out of it
			strike(foot, 1.5)
			K.fling(foot + up * 4, { "SeaCube", "SeaSeam" }, 14, 12, 14, 1.1)
			K.play({ K.glow(SOUL, 16), K.embers(20, 24, 1.2, BITS) }, foot + up * 4)
		end,
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.5, [3] = 0.78 },
	Phase = phaseUp,
	Death = death,
})
