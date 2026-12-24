-- King Ant (W1B1, kit HiveSovereign): lilac wind, chitin shells, lime brood, red crystal and amber hive light. Props: tools/dice_props/KAN.py.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local LILAC, LIME, RED, AMBER, ROCK = hex("9B7BE0"), hex("A8EE3A"), hex("FF3350"), hex("FFAE34"), hex("40365A")
local K = require(script.Parent.BossFxKit)(
	"KingAntFx",
	{ pale = hex("E4D4FF"), main = LILAC, deep = hex("4A3A78"), rock = ROCK }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back, motes = Motion.keys, Motion.back, K.motes
local up, tau = Vector3.yAxis, math.pi * 2

local LIME_BITS = { { 0, hex("EEFFC0") }, { 0.4, LIME }, { 1, hex("3F8A1C") } }
local RED_BITS = { { 0, hex("FFD0D0") }, { 0.4, RED }, { 1, hex("7A1030") } }
local AMBER_BITS = { { 0, hex("FFF3C8") }, { 0.4, AMBER }, { 1, hex("A8480C") } }

local function chestOf(rig)
	return RigJoint.Position(rig, "Thorax") or floor(rig.model:GetPivot().Position) + up * 7.5
end

-- Four-bladed wings hinged at the shoulders: put(open 0..1, sweep in rad, size).
local function wings(s, rig)
	local right, left = s:prop("AntWingR"), s:prop("AntWingL")
	return function(open, sweep, k)
		local at = K.stance(rig, chestOf(rig)) * CFrame.new(0, 0.9 * k, 1.1 * k)
		local size, turn = k * (0.25 + 0.75 * open), sweep + 1.25 * (1 - open)
		right(at, { yaw = turn, s = size }, open * 3)
		left(at, { yaw = -turn, s = size }, open * 3)
	end
end

-- A bitten-shut pair of jaws: put(cf, size, open 0..1, visibility).
local function jaws(s)
	local upper, lower = s:prop("AntJawU"), s:prop("AntJawL")
	return function(cf, k, open, shown)
		upper(cf, { y = (0.1 + 1.7 * open) * k, lean = 0.62 * open, s = k }, shown)
		lower(cf, { y = (-0.1 - 1.7 * open) * k, lean = -0.42 * open, s = k }, shown)
	end
end

-- Wind crescents that leave a point in `count` directions.
local function gustRing(pos, count, k)
	for i = 1, if K.low() then math.ceil(count / 2) else count do
		prop(
			CFrame.new(pos + up * 0.6) * CFrame.Angles(0, tau * i / count, 0),
			"AntGust",
			keys({ { 0, { z = 1, s = 0.5 } }, { 1, { z = -9, s = 1.5 } } }, 0.1, 0.5),
			0.8,
			{ k = k }
		)
	end
end

-- 1. Wing Gale: the wings snap open and beat, crescents roll over the board and carry two pairs of dice round each other ---------------

local function galeWindup(_, _, rig, seconds)
	return scene(seconds + 1.5, function(s)
		local put = wings(s, rig)
		local k = K.tall(rig)
		s:emit({
			K.layer("ThinStreak", {
				rate = 22,
				window = { 0.2, seconds },
				color = LILAC,
				lifetime = { 0.3, 0.5 },
				speed = { 16, 24 },
				shape = "Sphere",
				shapeStyle = "Surface",
				shapeInOut = "Inward",
				shapeRadius = 11,
				orientation = "VelocityParallel",
				size = { { 0, 0.4 }, { 0.4, 2.4 }, { 1, 0.3 } },
				spark = true,
			}),
		}, chestOf(rig))
		return function(t, u)
			local beat = if still() then 0 else math.sin(t * (9 + 16 * u)) * (0.12 + 0.3 * u)
			local clap = if s.fade then math.min(1, (t - s.fadeAt) / 0.16) else 0
			put(back(math.min(t / 0.4, 1)), 0.35 + beat * (1 - clap) - 1.15 * clap, 1.25 * k)
		end
	end)
end

local function galeCast(info)
	local data = info.Info or {}
	local pos, board = floor(info.Position), floor(Layout.CellPosition(8, info.Seat, info.Arena))
	local way = board - pos
	local length = way.Magnitude + 9
	K.feel("Shake", 0.3)
	K.play({ K.dust(8, 8), K.embers(14, 30, 1.2) }, pos + up)
	for i, side in { 0, -6, 6 } do -- three crescents, each a little wider than the last
		local at = CFrame.lookAt(pos, pos + way) * CFrame.new(side, 0.7, 0)
		prop(
			at,
			"AntGust",
			keys(
				{ { 0, { z = -3, s = 0.7, yaw = side * 0.05 } }, { 1, { z = -length, s = 1.8, yaw = 0 }, "line" } },
				0.1,
				0.72
			),
			0.85,
			{ delay = 0.12 * (i - 1) }
		)
	end
	for _, also in data.Also or {} do
		if also.Op == "Swap" then
			local cells = also.Cells or {}
			for i = 1, #cells - 1, 2 do
				local a = floor(Layout.CellPosition(cells[i], info.Seat, info.Arena))
				local b = floor(Layout.CellPosition(cells[i + 1], info.Seat, info.Arena))
				local span = b - a
				for half = 0, 1 do -- one crescent carries each die half a turn round the middle
					prop(
						CFrame.lookAt((a + b) / 2 + up * 0.5, b + up * 0.5) * CFrame.Angles(0, math.pi * half, 0),
						"AntGust",
						keys({ { 0, { yaw = 0 } }, { 1, { yaw = math.pi }, "inout" } }, 0.1, 0.75),
						0.95,
						{ k = math.max(span.Magnitude / 10, 0.7), delay = 0.4 }
					)
				end
			end
		end
	end
	for _, cell in data.Cells or {} do
		K.hold(
			CFrame.new(floor(Layout.CellPosition(cell, info.Seat, info.Arena))),
			"AntSpiral",
			data.Seconds or 4,
			{ k = 0.84, cell = cell, every = 1.6, motion = Motion.hover({ sy = 0.8 }, { laps = -1 }) }
		)
	end
end

-- 2. Brood Sac: lime brood runs from both claws into the floor and a ribbed egg swells up on chitin legs --------------------------------

local function broodWindup(info, _, rig, seconds)
	local spot = K.stance(rig, floor(info.Position)) * CFrame.new(0, 0.6, -9.5)
	return scene(seconds + 1, function(s)
		local flows = { s:stream("AntBlob", 5), s:stream("AntBlob", 5) }
		local pile = s:prop("AntBlob")
		return function(t, u)
			for i, bone in { "Claw_L", "Claw_R" } do
				local hand = RigJoint.Position(rig, bone) or chestOf(rig)
				flows[i](hand, spot.Position, 2.5, t, 1.1, t * 5)
			end
			pile(spot, { yaw = t * 2, s = 0.5 + 3.6 * u, sy = 0.6 + 0.08 * math.sin(t * 14) })
		end
	end)
end

local function broodCast(info, rig)
	local spot = (K.stance(rig, floor(info.Position)) * CFrame.new(0, 0.4, -9.5)).Position
	K.feel("Shake", 0.2)
	K.fling(spot, "AntBlob", 9, 11, 16, 1)
	K.play({ K.embers(16, 18, 1.1, LIME_BITS), K.glow(LIME, 13) }, spot + up * 2)
end

local function hatch(foot)
	K.feel("Shake", 0.3)
	K.fling(foot + up * 3, "AntShell", 10, 13, 15, 1.3)
	K.fling(foot + up * 2, "AntBlob", 7, 8, 18, 0.9)
	K.play({ K.embers(20, 22, 1.2, LIME_BITS), K.glow(LIME, 15) }, foot + up * 3)
end

-- 3. Chrysalis: armour plates fold together into a cocoon that feeds the boss -----------------------------------------------------------

local function chrysalisWindup(info, _, rig, seconds)
	local spot = K.stance(rig, floor(info.Position)) * CFrame.new(0, 0, -9.5)
	return scene(seconds + 1, function(s)
		local low, high, seam = s:orbit("AntPlate", 6), s:orbit("AntPlate", 5), s:prop("AntFlare")
		return function(t, u)
			local spin, r = if still() then 0 else t * 3.4, 8 - 5.6 * u ^ 2
			low(spot * CFrame.new(0, 2 + 0.4 * math.sin(t * 5), 0), r, spin, { s = 1.05, roll = t * 2 }, t * 5)
			high(
				spot * CFrame.new(0, 5.4 - 0.4 * math.sin(t * 5), 0),
				r * 0.85,
				-spin,
				{ s = 0.9, roll = -t * 2 },
				t * 5
			)
			seam(K.view((spot * CFrame.new(0, 3.6, 0)).Position), { roll = spin * 0.3, s = 0.15 + 0.5 * u }, u * 1.5)
		end
	end)
end

local function chrysalisCast(info, rig)
	local spot = (K.stance(rig, floor(info.Position)) * CFrame.new(0, 0, -9.5)).Position
	K.feel("Shake", 0.25)
	K.crater(spot, 13, 7, AMBER)
	K.play({ K.embers(16, 20, 1.1, AMBER_BITS), K.glow(AMBER, 14), K.dust(6, 6) }, spot + up * 3)
end

-- 4. Updraft: a spiral of wind winds up the boss, then one lifts every ant of the lane ---------------------------------------------------

local lifted = {}

local function updraftWindup(info, _, rig, seconds)
	return scene(seconds + 1.5, function(s)
		local k, spiral, put = K.tall(rig), s:prop("AntSpiral"), wings(s, rig)
		return function(t, u)
			local pos = floor(info.Position)
			spiral(
				CFrame.new(pos),
				{ yaw = if still() then 0 else -t * (4 + 5 * u), s = (1 + 0.75 * snap(u)) * k, sy = 0.35 + 0.7 * u }
			)
			put(snap(t / 0.35), 0.5 + (if still() then 0 else 0.35 * math.sin(t * 11)), 0.95 * k)
		end
	end)
end

local function lift(e, seconds)
	if lifted[e] then
		return
	end
	lifted[e] = K.ride(e, seconds + 0.6, function(s)
		local spiral = s:prop("AntSpiral")
		return function(t, _, at)
			if t >= seconds then
				s:finish(0.14)
			end
			local height = (2.6 * back(math.min(t / 0.4, 1)) + 0.25 * math.sin(t * 5)) * s.out
			local ended = s.out <= 0 or not (e.part and e.part.Parent)
			e.hover = if ended then nil else height -- EnemyView adds it to the ant's height
			spiral(
				CFrame.new(floor(at)),
				{ yaw = if still() then 0 else -t * 5, s = 0.62 * snap(t / 0.25), sy = 1 + 0.08 * math.sin(t * 5) }
			)
			if ended and lifted[e] then
				lifted[e] = nil
				K.play({ K.dust(4, 4), K.embers(6, 14, 0.8) }, floor(at))
			end
		end
	end)
end

local function updraftCast(info, rig)
	local data = info.Info or {}
	local pos = floor(info.Position)
	K.feel("Shake", 0.2)
	gustRing(pos, 5, K.tall(rig))
	K.play({ K.dust(8, 8), K.embers(16, 26, 1.1) }, pos + up)
	for _, id in data.Ids or {} do
		local e = K.enemy(id)
		if e and e.kind ~= "Boss" then
			lift(e, data.Seconds or 2)
		end
	end
end

-- 5. Devour: a chitin maw gapes in front of him, small ones snap shut on the ants and their red life flies back ---------------------------

local function devourWindup(info, _, rig, seconds)
	return scene(seconds + 1, function(s)
		local maw, k = jaws(s), K.tall(rig)
		return function(t, u)
			local at = (K.stance(rig, floor(info.Position)) * CFrame.new(0, 5 * k, -8 * k)).Position
			local bite = if s.fade then math.min(1, (t - s.fadeAt) / 0.12) else 0
			local shake = if still() then 0 else 0.05 * math.sin(t * 34) * u
			maw(
				K.view(at) * CFrame.Angles(0, 0.35, shake),
				0.95 * k * back(math.min(t / 0.4, 1)),
				(0.35 + 0.65 * snap(u)) * (1 - bite),
				4 * s.out
			)
		end
	end)
end

local function devourCast(info, rig)
	local data = info.Info or {}
	local pos, k = floor(info.Position), K.tall(rig)
	local spots = {}
	for i, id in data.Ids or {} do
		local e = K.enemy(id)
		if e and i <= 6 then
			table.insert(spots, e.part.Position)
		end
	end
	K.feel("Shake", 0.35)
	K.play(
		{ K.embers(18, 24, 1.2, RED_BITS), K.glow(RED, 12) },
		(K.stance(rig, pos) * CFrame.new(0, 5 * k, -8 * k)).Position
	)
	for i, spot in spots do
		local wait = 0.05 * i
		scene(1.7 + wait, function(s)
			local maw, gems = jaws(s), s:stream("AntGem", 4)
			local bitten = false
			return function(time)
				local t = math.max(time - wait, 0)
				local open = 1 - math.clamp((t - 0.12) / 0.1, 0, 1) ^ 2
				maw(K.view(spot + up * 0.6), 0.52 * snap(t / 0.1), open, 3 * (0.95 - t))
				if open <= 0 and not bitten then
					bitten = true
					K.play({ K.embers(10, 16, 0.9, RED_BITS) }, spot + up)
				end
				gems(spot + up, chestOf(rig), 3, t, 0.95, math.min((t - 0.2) * 5, (1.7 - t) * 4))
			end
		end)
	end
	after(0.5, function() -- the shell he grows from it
		scene(1.8, function(s)
			local ring = s:orbit("AntPlate", 8)
			return function(t, u)
				ring(
					CFrame.new(pos + up * 5 * k),
					(8 - 3.4 * snap(t / 0.4)) * k,
					if still() then 0 else t * 2.2,
					{ s = 1.15 * k, lean = -0.2 },
					math.min(t * 6, 4 * (1 - u))
				)
			end
		end)
	end)
end

-- 6. Hive Frenzy: red crystal tears out of the floor behind his dash and the swarm runs with it ------------------------------------------

local function frenzyWindup(info, _, rig, seconds)
	return scene(seconds + 0.5, function(s)
		local k = K.tall(rig)
		local puts = { s:prop("AntSpikes"), s:prop("AntSpikes"), s:prop("AntSpikes") }
		s:emit({ motes(RED_BITS, 22, 1.1, 1) }, floor(info.Position) + up * 2)
		return function(_, u)
			local at = K.stance(rig, floor(info.Position))
			for i, put in puts do
				local grown = back(math.clamp((u - 0.2 * (i - 1)) / 0.35, 0, 1))
				put(
					at * CFrame.Angles(0, (i - 2) * 1.15, 0) * CFrame.new(0, -5.4 * (1 - grown), 4.6 * k),
					{ s = 0.6 * k }
				)
			end
		end
	end)
end

local function haste(e, seconds)
	K.wear(e, seconds, "AntSpikes", {
		k = 0.3,
		back = 1.9,
		bits = { motes(RED_BITS, 9, 0.8, 1) },
		pose = function(t)
			return { sy = 0.85 + 0.2 * math.sin(t * 13) }
		end,
	})
end

local function frenzyCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	K.feel("Play", "RushImpact")
	if data.From and data.Distance then
		local from, distance = data.From, data.Distance - data.From
		local COUNT = if K.low() then 4 else 7
		for i = 1, COUNT do
			local a = floor(Layout.PositionAt(from + distance * (i - 1) / COUNT, info.Seat, info.Arena))
			local b = floor(Layout.PositionAt(from + distance * i / COUNT, info.Seat, info.Arena))
			prop(
				CFrame.lookAt(a, b) * CFrame.Angles(0, if i % 2 == 0 then 0.35 else -0.35, 0),
				"AntSpikes",
				keys({
					{ 0, { y = -5, s = 1 } },
					{ 0.12, { y = 0 }, "back" },
					{ 0.7, { y = 0 } },
					{ 1, { y = -6 }, "in" },
				}, 0.02, 0.97),
				1.7,
				{ k = (0.65 + 0.07 * i) * k, delay = 0.045 * i }
			)
		end
		pos = floor(Layout.PositionAt(data.Distance, info.Seat, info.Arena))
	end
	after(0.3 / Clock.Mult(), function() -- he brakes
		K.crater(pos, 15, 9, RED)
		K.play({ K.embers(20, 28, 1.2, RED_BITS), K.dust(8, 7) }, pos + up)
	end)
	local seconds = 6
	for _, also in data.Also or {} do
		if also.Op == "Haste" and also.Seconds then
			seconds = also.Seconds
		end
	end
	for i, e in K.lane(info.Seat, if K.low() then 5 else 10) do
		after(0.03 * i, function()
			haste(e, seconds)
		end)
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------

-- Loose armour plates circle him; at the second phase the wings stay out, at the third the horned crown rises behind them.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k = K.tall(rig)
		local host = K.hidden()
		table.insert(s.hosts, host)
		s:emit({ motes(if phase >= 3 then RED_BITS else AMBER_BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local ring = s:orbit("AntPlate", 3 + phase)
		local put = if phase >= 2 then wings(s, rig) else nil
		local crown = if phase >= 3 then s:prop("AntCrown") else nil
		return function(t)
			local time = if still() then 0 else t
			local pos = floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up * 2)
			ring(
				CFrame.new(pos + up * (3 + 0.4 * math.sin(time * 1.6)) * k) * CFrame.Angles(0.12, 0, 0),
				6.4 * k,
				time * 0.7,
				{ s = 0.62 * k, roll = math.sin(time) * 0.4 },
				t * 3
			)
			if put then
				put(back(math.min(t / 0.5, 1)), 0.45 + 0.1 * math.sin(time * 2.6), 0.95 * k)
			end
			if crown then
				crown(
					K.stance(rig, chestOf(rig)) * CFrame.new(0, 0.6 * k, 2 * k),
					{ s = 0.92 * k * back(math.min(t / 0.6, 1)), y = 0.15 * math.sin(time * 2) }
				)
			end
		end
	end)
end

local function flare(pos, size, seconds)
	prop(K.view(pos), "AntFlare", Motion.pop(0, 1, { lean = 0.4, turn = 0 }), seconds, { k = size, real = true })
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.crater(pos, 16, 6, AMBER, 2.6)
	after(0.8, function() -- the hive breaks through the floor round him
		prop(
			K.view(pos),
			"AntHive",
			keys(
				{ { 0, { y = -5, s = 1 } }, { 0.12, { y = 0 }, "back" }, { 0.8, { y = 0 } }, { 1, { y = -5.5 }, "in" } },
				0.02,
				0.98
			),
			3,
			{ k = 0.95 * k, real = true }
		)
		K.feel("Play", "SlamHeavy")
		K.fling(pos + up, { "AntPlate" }, 12, 15, 20, 1, nil, 1.3)
		K.play({ K.embers(26, 26, 1.3, AMBER_BITS), K.glow(AMBER, 20, 0.6), K.dust(9, 9) }, pos + up * 2)
	end)
	after(1.6, function() -- the first roar
		gustRing(pos, 6, 1.2 * k)
		K.feel("Shake", 0.3)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	local color, bits = if phase >= 3 then RED else AMBER, if phase >= 3 then RED_BITS else AMBER_BITS
	K.feel("Play", "PhaseChange")
	flare(chestOf(e.rig), 1.35 * k, 0.8)
	K.crater(pos, 17, 8, color)
	K.fling(pos + up * 5, "AntPlate", 10, 15, 16, 1, WHITE, 1.2)
	K.play({ K.embers(26, 30, 1.3, bits), K.glow(color, 18, 0.5) }, pos + up * 6)
	gustRing(pos, 6, 1.25 * k)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	local chest = chestOf(e.rig)
	K.feel("Play", "BossDeath")
	flare(chest, 1.1 * k, 1.3)
	K.play({ K.glow(AMBER, 16, 0.7), K.embers(22, 20, 1.2, AMBER_BITS) }, chest)
	after(0.55, function() -- the armour bursts off the light
		flare(chest, 1.8 * k, 0.9)
		K.fling(chest, "AntPlate", 16, 17, 15, 1.35, nil, 1.6)
		K.fling(chest, "AntGem", 6, 10, 20, 0.9, nil, 1.6)
		K.crater(pos, 18, 8, AMBER, 1.8)
		K.play({ K.embers(30, 34, 1.4, AMBER_BITS), K.dust(9, 8), K.glow(AMBER, 24, 0.6) }, pos + up * 5)
	end)
end

local function breathe(k)
	return function(u)
		local w = math.sin(tau * u)
		return { s = 1 + k * w, sy = 1 + k * w }
	end
end

return K.Module({
	Windup = {
		WingGale = galeWindup,
		BroodSac = broodWindup,
		Chrysalis = chrysalisWindup,
		Updraft = updraftWindup,
		Devour = devourWindup,
		HiveFrenzy = frenzyWindup,
	},
	Cast = {
		WingGale = galeCast,
		BroodSac = broodCast,
		Chrysalis = chrysalisCast,
		Updraft = updraftCast,
		Devour = devourCast,
		HiveFrenzy = frenzyCast,
	},
	Fade = { WingGale = 0.55, Updraft = 0.4, Devour = 0.45, HiveFrenzy = 0.3 },
	State = function(record)
		local e = K.enemy(record.Id)
		if record.Ability == "Updraft" and record.Info.Op == "ward_end" and lifted[e] then
			lifted[e]:finish(0.14)
		end
	end,
	Ahead = 5, -- the server's spot is inside a boss this size
	Top = { EggSac = 4, Chrysalis = 7.5 },
	Looks = {
		EggSac = K.stand("AntSac", {
			k = 1.2,
			every = 1.1,
			motion = breathe(0.025),
			more = function(s, foot)
				s:emit({ motes(LIME_BITS, 6, 0.9) }, foot + up * 5.5)
			end,
		}),
		Chrysalis = K.stand("AntChrysalis", {
			k = 1,
			every = 2.2,
			motion = breathe(0.015),
			more = function(s, foot) -- it feeds him while it stands
				local flow = s:stream("AntBlob", 6)
				s:emit({ motes(AMBER_BITS, 5, 0.9) }, foot + up * 3)
				return function(t)
					local boss = K.enemy(s.boss)
					if boss then
						flow(foot + up * 6.5, chestOf(boss.rig), 3, t, 1, t)
					end
				end
			end,
		}),
	},
	Expire = { EggSac = hatch },
	Shards = { EggSac = { "AntShell", WHITE, 1.4 }, Chrysalis = { "AntPlate", WHITE, 1.1 } },
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.25, [3] = 0.25 },
	Phase = phaseUp,
	Death = death,
})
