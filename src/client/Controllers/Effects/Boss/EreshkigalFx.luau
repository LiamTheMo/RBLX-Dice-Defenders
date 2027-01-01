-- Ereshka (RB13, raid "The Black Flood", kit Ereshkigal): the queen below, behind die S11: a key that turns in every die of a column, owls that sit down on dice, seven
-- gates that close. Props: tools/dice_props/QOB.py, keys, owls and the breakable gate from
-- S11.py (the die's own); the picture they follow: Assets/Models/Dice/_overhaul_v3/uruk/RB13_Ereshkigal.png.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local COLD, SILVER, ASH, WINE = hex("6FE8F2"), hex("E6EAF2"), hex("A7A0B4"), hex("C2304E")
local K = require(script.Parent.BossFxKit)(
	"EreshkigalFx",
	{ pale = SILVER, main = COLD, deep = hex("2B4A5A"), rock = hex("57536A") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local back = Motion.back
local up = Vector3.yAxis

local BITS = { { 0, WHITE }, { 0.4, COLD }, { 1, hex("2B4A5A") } }
local ASHES = { { 0, hex("F2EFF7") }, { 0.4, ASH }, { 1, hex("3B3645") } }
local SCRAPS = { "GatSlate", "EreFeather", "GatSlate" }

local function strike(target, k)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", COLD, 14 * k, 0.35)
	K.fling(target + up, SCRAPS, 6, 11, 14, 0.6 * k)
	K.play({ K.embers(14, 22, 1, BITS), K.dust(4, 3) }, target + up * 2)
end

-- Her cloak as two wings behind her: step(root, k, spread 0..1, time, shown)
local function wings(s)
	local right, left = s:prop("GatWingR"), s:prop("GatWingL")
	return function(root, k, spread, time, shown)
		local beat = 0.12 * math.sin(time * 5)
		for side, put in { [1] = right, [-1] = left } do
			put(K.view(root), {
				s = k * (0.35 + 0.65 * spread),
				yaw = side * (1.25 * (1 - spread) + beat),
				roll = side * (0.2 - 0.3 * spread),
			}, shown)
		end
	end
end

-- A flying owl: on its way it leans into the curve and beats its wings.
local function flight(put, at, ahead, size, time, shown)
	local way = ahead - at
	put(
		if way.Magnitude > 0.05 then CFrame.lookAt(at, at + way) else K.view(at),
		{ s = size, sx = 1 - 0.16 * math.abs(math.sin(time * 9)), y = 0.5 * math.sin(time * 9) },
		shown
	)
end

-- 1. Seventh Key, her cut: she turns the staff in the air, and in every die of a column a key turns with it and stays there ---------------------------

local function keyWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, key, ring = K.tall(rig), s:prop("EreKey"), s:prop("QobRing")
		s:emit({ K.motes(BITS, 16, 1) }, floor(info.Position) + up * 6)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			-- the key of the seventh gate grows beside her and waits; it turns only at the very end
			local turned = back(math.clamp((u - 0.86) / 0.14, 0, 1))
			key(
				K.view(pos + (up * (6.5 + 1.5 * snap(u)) + Vector3.new(7, 0, 2)) * k),
				{ s = 1.7 * k * math.max(back(math.min(u / 0.4, 1)), 0.01), yaw = -1.3 + 1.5 * turned },
				u * 6
			)
			ring(
				CFrame.new(pos + up * 0.1),
				{ s = (0.6 + 0.5 * snap(u)) * k, sy = 1 + 0.5 * u, yaw = time * (0.4 + 2 * u) },
				u * 5
			)
		end
	end)
end

local KEY = 1.45 -- size of a key in a die
local KEY_FOOT = 2.35 -- its tip below its origin, at size 1

local function keyCast(info, rig)
	local data = info.Info or {}
	local FALL = 0.12
	K.wave(floor(info.Position), "RingThick", COLD, 32 * K.tall(rig), 0.45)
	for i, cell in data.Cells or {} do
		local at, wait = K.cell(info, cell), 0.09 * (i - 1)
		local rest = at + up * (K.DIE_TOP + KEY_FOOT * KEY - 1.3)
		K.held(data.Seconds or 5, wait, cell, data.ObjectId, function(s)
			local key, ring = s:prop("EreKey"), s:prop("QobRing")
			return function(t, _, left)
				local fall = math.clamp(t / FALL, 0, 1)
				local turn = back(math.clamp((t - FALL - 0.08) / 0.22, 0, 1)) * left
				key(
					K.view(rest + up * (22 * (1 - fall ^ 2) + 9 * (1 - left))),
					{ s = KEY, yaw = -1.3 + 1.5 * turn },
					if t <= 0 then 0 else left * 5
				)
				ring( -- pale fire stands round the die
					CFrame.new(at + up * 0.1),
					{
						s = 0.4 * math.max(back(math.clamp((t - FALL) / 0.3, 0, 1)) * left, 0.01),
						yaw = (if still() then 0 else 0.7 * t) + i,
					},
					if t < FALL then 0 else left * 5
				)
			end
		end)
		K.later(wait + FALL, function()
			strike(at, 1.1)
			K.crater(at, 13, 3, COLD, 1.1)
		end)
		K.later(wait + FALL + 0.2, function() -- the bolt snaps
			K.wave(at + up * K.DIE_TOP, "RingThin", SILVER, 9, 0.3)
			K.play({ K.glow(COLD, 12), K.embers(8, 14, 0.8, BITS) }, at + up * K.DIE_TOP)
		end)
	end
end

-- 2. Ash Owls: she opens the cloak and what slept under it flies out; an owl sits down on a die and keeps it quiet --------------------------------

local function owlsWindup(info, _, rig, seconds)
	return scene(seconds + 0.6, function(s)
		local k, spread, feathers, ring = K.tall(rig), wings(s), s:orbit("EreFeather", 9), s:prop("QobRing")
		s:emit({ K.motes(ASHES, 24, 1.1) }, floor(info.Position) + up * 5)
		return function(t)
			local u, time = math.min(t / seconds, 1), if still() then 0 else t
			local open, gone =
				back(math.clamp((t - seconds + 0.08) / 0.25, 0, 1)), math.clamp((t - seconds) / 0.6, 0, 1)
			local pos = floor(info.Position)
			spread(
				pos + (up * (7.5 + open) - Vector3.zAxis * 1.4) * k,
				0.62 * k,
				0.08 * u + 0.92 * open,
				time,
				(u * 5) * (1 - gone)
			)
			feathers( -- drawn in to her, then blown away
				CFrame.new(pos + up * (3 + 4 * u) * k),
				(11 - 6 * u + 12 * gone) * k,
				time * 2.6,
				{ s = 0.8 * k, pitch = 0.5 * math.sin(time * 4), yaw = math.pi / 2 },
				u * 4 * (1 - gone)
			)
			ring(
				CFrame.new(pos + up * 0.1),
				{ s = (1 + 0.6 * gone) * k, sy = 1 + 0.6 * u, yaw = -time },
				u * 5 * (1 - gone)
			)
		end
	end)
end

local OWL = 0.85

local function owlsCast(info, rig)
	local data = info.Info or {}
	local pos, k = floor(info.Position), K.tall(rig)
	local FLY = 0.5
	K.wave(pos, "RingThick", ASH, 42 * k, 0.55)
	K.fling(pos + up * 8 * k, { "EreFeather" }, 14, 16, 12, 0.6 * k)
	K.play({ K.embers(28, 34, 1.3, ASHES), K.glow(SILVER, 22, 0.5) }, pos + up * 8 * k)
	for i, cell in data.Cells or {} do
		local foot, wait = K.cell(info, cell), 0.09 * (i - 1)
		local from, top = pos + up * 8 * k, foot + up * (K.DIE_TOP + 1.1)
		local side = (if i % 2 == 0 then 1 else -1) * 7
		local function where(u) -- a wide curve that comes in from above
			local q = snap(u)
			return from:Lerp(top, q) + (up * 7 + Vector3.xAxis * side) * math.sin(math.pi * q)
		end
		K.held((data.Seconds or 5) + wait, wait, cell, data.ObjectId, function(s)
			local owl = s:prop("EreOwl")
			return function(t, _, left)
				local time = if still() then 0 else t
				local u = t / FLY
				if u < 1 then
					flight(
						owl,
						where(u),
						where(u + 0.06),
						OWL * (0.5 + 0.5 * snap(u * 3)),
						t,
						if t <= 0 then 0 else t * 12
					)
				else
					local fold = snap((t - FLY) / 0.25) -- wings half shut, the head turns with the whole bird
					owl(K.view(top + up * (9 * (1 - left) + 0.12 * math.sin(time * 3 + i))), {
						s = OWL,
						sx = 1 - 0.34 * fold + 0.03 * math.sin(time * 3 + i),
						pitch = -0.25 * fold,
						yaw = 0.35 * math.sin(math.floor(time * 0.9 + i) * 2.4) * fold * left,
					}, left * 5)
				end
			end
		end)
		K.later(wait + FLY, function()
			strike(foot, 0.9)
			K.play({ K.embers(10, 14, 0.9, ASHES) }, top)
		end)
	end
end

-- 3. Seven Gates: they rise round her, and at the blow of the staff every one of them shuts; so does a small one before each die she took, until the eighth is broken open ----

local function gatesWindup(info, _, rig, seconds)
	return scene(seconds + 0.9, function(s)
		local k, seven, ring = K.tall(rig), s:prop("QobSeven"), s:prop("QobRing")
		s:emit({ K.motes(BITS, 20, 1) }, floor(info.Position) + up)
		return function(t)
			local u, time = math.min(t / seconds, 1), if still() then 0 else t
			local pos, gone = floor(info.Position), snap((t - seconds - 0.35) / 0.5)
			local jolt = math.max(0, 1 - math.abs(t - seconds - 0.06) / 0.12) -- the slam
			seven(K.view(pos + up * (-14 * (1 - snap(u * 1.15)) - 14 * gone) * k), {
				s = 1.05 * k,
				sy = 1 - 0.08 * jolt,
				x = 0.2 * k * math.sin(time * 40) * (1 - u),
			}, u * 8 * (1 - gone))
			ring(CFrame.new(pos + up * 0.1), { s = (1.05 + 0.4 * gone) * k, yaw = time * 1.6 }, u * 5 * (1 - gone))
		end
	end)
end

local GATE = 0.86

local function gatesCast(info, rig)
	local data = info.Info or {}
	local pos, k = floor(info.Position), K.tall(rig)
	K.crater(pos, 24 * k, 7, COLD, 1.5)
	K.wave(pos, "RingThick", COLD, 40 * k, 0.5)
	K.wave(pos, "RingThin", WINE, 52 * k, 0.65, 0.08)
	for i, cell in data.Cells or {} do
		local foot, wait = K.cell(info, cell), 0.09 * (i - 1)
		local behind = foot - Vector3.zAxis * 2.5
		K.held((data.Seconds or 9) + wait, wait, cell, data.ObjectId, function(s)
			local arch = s:prop("QobLocked")
			return function(t, _, left)
				local rise = back(math.clamp(t / 0.3, 0, 1))
				local jolt = math.max(0, 1 - math.abs(t - 0.36) / 0.1)
				arch(
					K.view(behind - up * (7 * (1 - rise) + 7 * (1 - left))),
					{ s = GATE, sy = 1 - 0.12 * jolt },
					if t <= 0 then 0 else left * 5
				)
			end
		end)
		K.later(wait + 0.33, function() -- the leaves fall shut
			strike(foot, 0.85)
			K.play({ K.glow(COLD, 10) }, behind + up * 5)
		end)
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Six pale flames on a line of light round her; keys fly round her in the second phase, the moon stands behind her in the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(if phase >= 2 then ASHES else BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local ring = s:prop("QobRing")
		local keys = if phase == 2 then s:prop("QobSpiral") else nil
		local moon, storm =
			if phase >= 3 then s:prop("QobMoon") else nil, if phase >= 3 then s:prop("QobFeathers") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			local grown = math.max(back(math.min(t / 0.5, 1)), 0.01)
			ring(
				CFrame.new(pos + up * 0.1),
				{ s = 0.95 * k * grown, sy = 1 + 0.08 * math.sin(time * 5), yaw = time * 0.3 },
				1
			)
			if keys then
				keys(
					CFrame.new(pos + up * (0.4 + 0.3 * math.sin(time * 1.3)) * k),
					{ s = 0.95 * k * grown, yaw = time * 1.1 },
					t * 3
				)
			end
			if moon and storm then
				moon(
					K.view(pos + (up * (12.5 + 0.35 * math.sin(time * 1.2)) - Vector3.zAxis * 3.6) * k),
					{ s = 0.9 * k * grown, roll = 0.05 * math.sin(time * 0.9) },
					1
				)
				storm(
					K.view(pos + up * 0.5 * math.sin(time * 1.6) * k),
					{ s = 0.95 * k * grown, yaw = 0.45 * math.sin(time * 0.7), roll = 0.04 * math.sin(time * 1.9) },
					t * 3
				)
			end
		end
	end)
end

-- The doors of the house below, behind her: they come up, open on pale light, shut at `shut`, and sink again.
local function house(pos, k, seconds, delay, opened, shut)
	scene(seconds, function(s)
		local right, left, light = s:prop("QobDoorR"), s:prop("QobDoorL"), s:prop("QobLight")
		return function(t)
			local risen = back(math.clamp((t - delay) / 0.4, 0, 1))
			local gone = snap((t - seconds + 0.55) / 0.55)
			local open = back(math.clamp((t - opened) / 0.5, 0, 1)) * (1 - math.clamp((t - shut) / 0.12, 0, 1) ^ 2)
			local at = K.view(pos + (up * (-16 * (1 - risen) - 16 * gone) - Vector3.zAxis * 4.5) * k)
			for side, leaf in { [1] = right, [-1] = left } do
				leaf(at, { s = k, x = -side * 6.1 * k, yaw = side * 1.05 * open }, (t - delay) * 9)
			end
			light(K.view(pos + (up * 0.15 - Vector3.zAxis * 3) * k), { s = 1.15 * k, sz = math.max(open, 0.01) }, open)
		end
	end, true)
	after(shut + 0.12, function()
		K.feel("Shake", 0.3)
		K.wave(pos - Vector3.zAxis * 4 * k, "RingThick", SILVER, 30 * k, 0.45)
		K.play({ K.embers(18, 26, 1.1, BITS), K.dust(9, 6) }, pos + (up * 4 - Vector3.zAxis * 4) * k)
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	house(pos, k, 3.1, 0.05, 0.3, 1.9)
	scene(1.7, function(s) -- where she comes up pale fire runs out into its ring
		local ring = s:prop("QobRing")
		return function(t)
			local grown, gone = snap(t / 0.4), snap((t - 1.32) / 0.38)
			ring(
				CFrame.new(pos + up * 0.12),
				{ s = (0.25 + 0.55 * grown + 0.9 * gone) * k, sy = 1 + 0.8 * grown, yaw = t * 2.5 },
				t * 6 * (1 - gone)
			)
		end
	end, true)
	after(0.1, function()
		K.play({ K.glow(COLD, 20, 0.9), K.embers(16, 20, 1, ASHES) }, pos + up)
	end)
	after(1.32, function() -- one knock
		K.crater(pos, 24 * k, 7, COLD, 1.8)
		K.fling(pos + up, SCRAPS, 16, 15, 15, 0.8 * k)
		K.wave(pos, "RingThick", COLD, 42 * k, 0.55)
		K.wave(pos, "RingThin", SILVER, 54 * k, 0.7, 0.08)
		K.play({ K.embers(30, 32, 1.3, BITS), K.glow(COLD, 26, 0.7), K.dust(10, 7) }, pos + up * 4)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.7, function(s)
		local storm = s:prop("QobFeathers")
		local keys = if phase == 2 then s:prop("QobSpiral") else nil
		return function(t, u)
			local grown = back(math.min(t / 0.4, 1))
			storm(K.view(pos + up * 3 * u * k), { s = (0.5 + 1.1 * snap(u * 1.5)) * k, yaw = 0.6 * t }, (1 - u) * 4)
			if keys then
				keys(
					CFrame.new(pos),
					{ s = (0.4 + 0.9 * snap(u)) * k, sy = 0.4 + 0.7 * snap(u * 1.5), yaw = t * 5 },
					(1 - u) * 4
				)
			end
		end
	end, true)
	K.crater(pos, 22 * k, 6, COLD, 1.5)
	K.fling(pos + up * 5, SCRAPS, 16, 17, 17, 0.8 * k)
	K.wave(pos, "RingThick", if phase >= 3 then ASH else COLD, 40 * k, 0.6)
	K.play({ K.embers(34, 36, 1.4, if phase >= 3 then ASHES else BITS), K.glow(COLD, 26, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(COLD, 16, 0.6), K.embers(16, 22, 1.1, BITS) }, pos + up * 7)
	house(pos, k, 3.2, 0.45, 0.85, 2.1)
	scene(2.9, function(s) -- her cloak goes away in feathers; her key and her lantern stay on the floor
		local storm, key, lamp, ring = s:prop("QobFeathers"), s:prop("EreKey"), s:prop("QobLamp"), s:prop("QobRing")
		return function(t)
			local seen = math.min((2.9 - t) * 4, 1)
			local away = snap((t - 1.2) / 1.5)
			storm(
				K.view(pos + (up * 9 * away + Vector3.xAxis * 5 * away) * k),
				{ s = (0.45 + 0.6 * away) * k, yaw = 0.5 * math.sin(t * 2), roll = -0.35 * away },
				math.min((t - 1.1) * 5, 1) * (1 - away ^ 3) * 2
			)
			local fall = math.clamp((t - 0.55) / 0.35, 0, 1) ^ 2
			key(
				K.view(pos + Vector3.new(-5.5, 6 - 5.5 * fall, 4.5) * k),
				{ s = 1.5 * k, lean = 1.45 * fall, roll = 1.1 * fall },
				(t - 0.4) * 8 * seen
			)
			lamp(
				K.view(pos + Vector3.new(6, 8 * (1 - math.clamp((t - 0.7) / 0.35, 0, 1) ^ 2), 4.5) * k),
				{ s = 0.8 * k, roll = 0.1 * math.sin(t * 9) * math.max(0, 1 - (t - 1.05) / 0.8) },
				(t - 0.6) * 8 * seen
			)
			ring(
				CFrame.new(pos + up * 0.12),
				{ s = (0.95 - 0.5 * snap((t - 1.6) / 0.9)) * k, sy = 1 - 0.8 * snap((t - 1.6) / 0.9), yaw = t },
				t * 5 * seen
			)
		end
	end, true)
	after(1.7, function()
		K.crater(pos, 20 * k, 5, COLD, 1.6)
		K.wave(pos, "RingThick", COLD, 40 * k, 0.6)
		K.wave(pos, "RingThin", SILVER, 50 * k, 0.75, 0.08)
		K.play({ K.embers(36, 32, 1.4, BITS), K.dust(11, 8), K.glow(SILVER, 26, 0.8) }, pos + up * 3)
	end)
end

return K.Module({
	Windup = { KeyTurn = keyWindup, AshWings = owlsWindup, GateLock = gatesWindup },
	Cast = { KeyTurn = keyCast, AshWings = owlsCast, GateLock = gatesCast },
	Fade = { AshWings = 0.6, GateLock = 0.9 },
	Top = { GateLock = 9 },
	Looks = {
		GateLock = K.stand("QobLocked", { -- the eighth gate, the only one that can be forced
			k = 1.6,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 12, 1) }, foot + up * 6)
				local keys, ring = s:prop("EreKeys"), s:prop("QobRing")
				return function(t, pulse)
					local time = if still() then 0 else t
					ring(CFrame.new(foot + up * 0.1), { s = 0.62 * pulse, yaw = time * 0.5 }, t * 3)
					keys(
						CFrame.new(foot + up * (4.5 + 0.4 * math.sin(time * 1.4))),
						{ s = 1.35 * pulse, yaw = -time * 0.8 },
						t * 3
					)
				end
			end,
		}),
	},
	Shards = { GateLock = { { "GatSlate", "EreFeather" }, WHITE, 1.3 } },
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.64, [3] = 0.76 },
	Phase = phaseUp,
	Death = death,
})
