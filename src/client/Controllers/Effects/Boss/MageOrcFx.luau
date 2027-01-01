-- Mage Orc (W1B2, kit HexWarlord): violet hexagon stones, bone and wine-red banners, teal crystal, hellfire. Props: tools/dice_props/MAG.py.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local VIOLET, TEAL, FIRE, ROCK = hex("9B5CF0"), hex("2FE0C4"), hex("FF7A1E"), hex("4A3560")
local K = require(script.Parent.BossFxKit)(
	"MageOrcFx",
	{ pale = hex("E9D6FF"), main = VIOLET, deep = hex("4A1E90"), rock = ROCK }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back, hover = Motion.keys, Motion.back, Motion.hover
local up = Vector3.yAxis

local TEAL_BITS = { { 0, hex("E0FFF6") }, { 0.4, TEAL }, { 1, hex("0F6B5C") } }
local FIRE_BITS = { { 0, hex("FFF0B0") }, { 0.4, FIRE }, { 1, hex("8A1E08") } }

local function chestOf(rig)
	return RigJoint.Position(rig, "Chest") or floor(rig.model:GetPivot().Position) + up * 7
end

local function cellAt(info, cell)
	return floor(Layout.CellPosition(cell, info.Seat, info.Arena))
end

-- Rises out of the floor, stands, sinks again.
local function riseAndSink(depth)
	return keys(
		{ { 0, { y = -depth, s = 1 } }, { 0.14, { y = 0 }, "back" }, { 0.78, { y = 0 } }, { 1, { y = -depth }, "in" } },
		0.02,
		0.98
	)
end

-- 1. Gravity Hymn: a rune stone turns over him, then hexagon weights press on four dice and the stone lands on one of them ---------------

local function hymnWindup(info, _, rig, seconds)
	return scene(seconds + 1, function(s)
		local k, stone, ring = K.tall(rig), s:prop("MagSeal"), s:orbit("MagRock", 7)
		s:emit({
			K.layer("ThinStreak", {
				rate = 20,
				window = { 0.2, seconds },
				color = VIOLET,
				lifetime = { 0.35, 0.55 },
				speed = { 12, 18 },
				shape = "Sphere",
				shapeStyle = "Surface",
				shapeInOut = "Inward",
				shapeRadius = 9,
				orientation = "VelocityParallel",
				size = { { 0, 0.4 }, { 0.4, 2 }, { 1, 0.3 } },
				spark = true,
			}),
		}, floor(info.Position) + up * 15 * k)
		return function(t, u)
			local at = floor(info.Position) + up * (12.2 + 1.2 * snap(t / 0.4)) * k
			local lift = if s.fade then 9 * (1 - s.out) else 0
			stone(
				K.view(at + up * lift),
				{ yaw = if still() then 0 else 0.5 * math.sin(t * 3), s = 1.05 * k * back(math.min(t / 0.4, 1)) }
			)
			ring(
				CFrame.new(at + up * 2.8 * k),
				(6.5 - 2.6 * u) * k,
				if still() then 0 else t * 2.6,
				{ s = 0.55, pitch = t },
				t * 4
			)
		end
	end)
end

local function hymnCast(info, rig)
	local data = info.Info or {}
	local pos = floor(info.Position)
	K.feel("Shake", 0.25)
	K.play({ K.embers(16, 24, 1.2), K.glow(VIOLET, 14) }, pos + up * 13)
	local seconds = data.Seconds or 8
	local stone = K.objects[data.ObjectId]
	for i, cell in data.Cells or {} do
		local target = cellAt(info, cell)
		local wait = 0.07 * i
		if not (stone and stone.cell == cell) then
			K.hold(CFrame.new(target + up * (K.DIE_TOP + 0.1)), "MagWeight", seconds, {
				k = 0.86,
				drop = 13,
				delay = wait,
				id = data.ObjectId,
				cell = cell,
				every = 2.4,
				motion = hover({}, { bob = 0.12, beats = 1, turn = 0.12 }),
			})
		end
		after((wait + 0.3) / Clock.Mult(), function()
			K.wave(target, "RingThin", VIOLET, 9, 0.4)
			K.play({ K.embers(7, 14, 0.9), K.dust(3, 3) }, target + up * 0.4)
		end)
	end
	K.wave(pos, "RingThick", VIOLET, 20 * K.tall(rig), 0.5)
end

-- 2. Raider Call: a war horn sounds and a tusk gate rises for the raiders ----------------------------------------------------------------

local function callWindup(info, _, rig, seconds)
	return scene(seconds + 0.6, function(s)
		local k, horn = K.tall(rig), s:prop("MagHorn")
		local rings = { s:sprite("RingThin", hex("E6D6B2")), s:sprite("RingThin", hex("E6D6B2")) }
		return function(t, u)
			local mouth = K.stance(rig, floor(info.Position)) * CFrame.new(0, 10.5 * k, -2.4 * k)
			local shake = if still() or u < 0.45 then 0 else 0.05 * math.sin(t * 46)
			horn(
				mouth * CFrame.new(0, -0.9 * k, -2.2 * k) * CFrame.Angles(0, -math.pi / 2, 0), -- the bell points down the road
				{ x = 0.2, roll = 0.15 + shake, s = 1.05 * k * back(math.min(t / 0.35, 1)) }
			)
			for i, ring in rings do
				local v = if u < 0.45 then 0 else (t * 1.7 + i * 0.5) % 1
				local at = (mouth * CFrame.new(0, 3.2 * k, -(6 + 5 * v) * k)).Position
				ring(
					CFrame.lookAt(at, at + mouth.LookVector + up * 0.4) * K.FLAT,
					(3 + 6 * v) * k,
					if v > 0 then 1 - v else 0
				)
			end
		end
	end)
end

local function callCast(info, rig)
	local k = K.tall(rig)
	local at = (K.stance(rig, floor(info.Position)) * CFrame.new(0, 0, -9.5)).Position
	K.feel("Play", "SlamLight")
	K.crater(at, 13, 7, FIRE)
	K.play({ K.dust(8, 9), K.embers(16, 18, 1.1, FIRE_BITS) }, at + up)
	prop(K.view(at), "MagGate", riseAndSink(10), 2.8, { k = 0.88 * k })
	after(0.35 / Clock.Mult(), function()
		K.play({ K.glow(hex("FFB040"), 12, 0.8) }, at + up * 3 * k)
	end)
end

-- 3. Hellfire Meteor: four dice are ringed with molten rock; the core hangs over the route until it is broken or the fire lands ------------

local function meteorWindup(info, _, rig, seconds)
	return scene(seconds + 0.6, function(s)
		local k, rock, ring = K.tall(rig), s:prop("MagMeteor"), s:orbit("MagRock", 6)
		local host = K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(FIRE_BITS, 26, 1.2, 1) }, Vector3.zero, host)
		return function(t, u)
			local at = floor(info.Position) + up * (14 + 5 * u) * k
			host.CFrame = CFrame.new(at)
			rock(K.view(at), { yaw = if still() then 0 else t * 1.5, s = (0.25 + 0.5 * u) * k })
			ring(
				CFrame.new(at) * CFrame.Angles(0.3, 0, 0.2),
				(8 - 4 * u) * k,
				if still() then 0 else t * 4,
				{ s = 0.8, pitch = t * 3 },
				t * 4
			)
		end
	end)
end

local FALL = 0.42
local function meteorCast(info)
	local data = info.Info or {}
	local delay = data.Delay or 2.5
	K.feel("Shake", 0.25)
	for i, cell in data.Cells or {} do
		local target = cellAt(info, cell)
		K.hold(CFrame.new(target), "MagCrater", delay + 0.4, {
			k = 0.62,
			delay = 0.05 * i,
			id = data.ObjectId,
			cell = cell,
			motion = if i % 2 == 0 then hover({ yaw = 1 }, {}) else hover({}, {}),
		})
		K.play({ K.embers(7, 12, 0.9, FIRE_BITS) }, target + up)
		K.bind(
			data.ObjectId,
			scene(delay + 0.05, function(s) -- its own meteor, falling just before the strike
				local rock, mark = s:prop("MagMeteor"), s:sprite("DiamondSigil", FIRE)
				s.cell = cell
				return function(t)
					local u = math.clamp((t - delay + FALL) / FALL, 0, 1)
					local beat = if still() then 0.8 else 0.7 + 0.3 * math.sin(t * (6 + 5 * t))
					mark(CFrame.new(target + up * (K.DIE_TOP + 0.1)), 4.6 * snap(t / 0.2), beat)
					rock(
						K.view(target + up * (3 + 34 * (1 - u))) * CFrame.Angles(0, 0, -0.18),
						{ s = 0.5 },
						if u > 0 then 1 else 0
					)
				end
			end)
		)
	end
end

local function meteorLands(record, arena)
	local info = record.Info
	for _, cell in info.Cells or {} do
		local target = floor(Layout.CellPosition(cell, info.Seat, arena))
		K.release(cell, 0.12)
		K.feel("Shake", 0.3)
		K.crater(target, 10, 4, FIRE, 1.3)
		K.fling(target + up * 2, "MagRock", 7, 10, 18, 0.9)
		K.wave(target, "RingThick", FIRE, 12, 0.4)
		K.play({ K.embers(20, 24, 1.3, FIRE_BITS), K.glow(hex("FFB050"), 13), K.dust(5, 4) }, target + up * 2)
	end
end

-- 4. War Chant: rings of light run out from a bone totem; every ally it guards carries one with two crystals ------------------------------

local function chantWindup(info, _, rig, seconds)
	return scene(seconds + 0.8, function(s)
		local k, ring, shards = K.tall(rig), s:prop("MagChant"), s:orbit("MagShard", 6)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else t
			ring(CFrame.new(pos), { yaw = turn * 1.4, s = (0.3 + 0.75 * snap(u) + 0.6 * (1 - s.out)) * k })
			shards(
				CFrame.new(pos + up * (2 + 6 * u) * k),
				(6 - 1.5 * u) * k,
				turn * 3,
				{ s = 0.9 * k, roll = 0.2 },
				t * 4
			)
		end
	end)
end

local function guarded(e, seconds, id)
	local size = if e.kind == "Boss" then 1.05 * K.tall(e.rig) else 0.4
	K.bind(
		id,
		K.ride(e, seconds, function(s)
			local ring, shards = s:prop("MagChant"), s:orbit("MagShard", 2)
			return function(t, u, at)
				local turn, on = if still() then 0 else t, math.min(snap(t / 0.3), (1 - u) * 12)
				ring(CFrame.new(floor(at)), { yaw = turn * 1.2, s = size * math.max(on, 0.05) }, on)
				shards(CFrame.new(floor(at) + up * 6 * size), 7 * size, -turn * 2.4, { s = 0.35 + 0.5 * size }, on)
			end
		end)
	)
end

local function chantCast(info, rig)
	local data = info.Info or {}
	local pos, k = floor(info.Position), K.tall(rig)
	K.feel("Shake", 0.2)
	prop(CFrame.new(pos), "MagChant", Motion.spread(0.1, 0.8, 2.2, { turn = 1.2 }), 0.9, { k = k })
	K.play({ K.embers(18, 24, 1.2, TEAL_BITS), K.glow(TEAL, 14) }, pos + up * 5)
	for _, id in data.Ids or {} do
		local e = K.enemy(id)
		if e then
			guarded(e, data.Seconds or 8, data.ObjectId)
		end
	end
end

-- 5. Hex Barrier: hexagon stones rise round him and lock into a dome; allies beside him get one stone each ---------------------------------

local function barrierWindup(info, _, rig, seconds)
	return scene(seconds + 0.5, function(s)
		local k, low, high = K.tall(rig), s:orbit("MagDisc", 6), s:orbit("MagDisc", 5)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else t * 2.2
			local r = (11 - 3 * snap(u)) * k
			low(CFrame.new(pos + up * (-1 + 4 * snap(t / 0.4)) * k), r, turn, { s = 0.85 * k, lean = -1.25 * u }, 1)
			high(CFrame.new(pos + up * (-3 + 10 * snap(u)) * k), r * 0.75, -turn, { s = 0.75 * k, lean = -0.7 * u }, 1)
		end
	end)
end

local function barrierCast(info, rig)
	local pos, k = floor(info.Position), K.tall(rig)
	K.feel("Play", "SlamLight")
	K.wave(pos, "RingThick", VIOLET, 26 * k, 0.5)
	K.play({ K.embers(22, 26, 1.2), K.glow(VIOLET, 18, 0.5) }, pos + up * 6 * k)
	prop(
		CFrame.new(pos),
		"MagDome",
		keys({
			{ 0, { s = 1.35, yaw = -0.6 } },
			{ 0.09, { s = 1, yaw = 0 }, "in" },
			{ 0.13, { s = 1.05 } },
			{ 0.18, { s = 1 } },
			{ 1, { yaw = 0.7 }, "line" },
		}, 0.03, 0.88),
		3.6,
		{ k = 0.98 * k }
	)
	for _, e in K.lane(info.Seat, 6) do
		if (e.part.Position - info.Position).Magnitude < 22 then
			K.ride(e, 2.2, function(s)
				local stones = s:orbit("MagDisc", 3)
				return function(t, u, at)
					local on = math.min(snap(t / 0.25), (1 - u) * 6)
					stones(
						CFrame.new(at),
						2.9,
						if still() then 0 else t * 2,
						{ s = 0.42 * math.max(on, 0.05), lean = -1.5 },
						on
					)
				end
			end)
		end
	end
end

-- Standing look, entrance, phases, death -----------------------------------------------------------------------------------------------

-- Bone charms and crystals circle him; the third phase adds five floating rune stones.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(if phase == 3 then VIOLET else TEAL_BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local charms, shards = s:orbit("MagCharm", 3), s:orbit("MagShard", 3 + (if phase >= 2 then 3 else 0))
		local stones = if phase >= 3 then s:orbit("MagDisc", 5) else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up * 2)
			local ring = CFrame.new(pos + up * (4.6 + 0.35 * math.sin(time * 1.5)) * k) * CFrame.Angles(0.14, 0, 0)
			charms(ring, 6.6 * k, time * 0.6, { s = 0.75 * k, roll = 0.15 * math.sin(time * 2.2) }, t * 3)
			shards(ring, 6.6 * k, time * 0.6 + 0.52, { s = 0.62 * k, y = 0.4 * math.sin(time * 2) }, t * 3)
			if stones then
				stones(
					CFrame.new(pos + up * 11.5 * k),
					7.2 * k,
					-time * 0.45,
					{ s = 0.72 * k * back(math.min(t / 0.6, 1)), y = 0.5 * math.sin(time * 1.3) }
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.crater(pos, 15, 5, TEAL, 2.4)
	after(0.7, function() -- crystal and rock tear through the floor round him
		prop(K.view(pos), "MagPillars", riseAndSink(10), 3.2, { k = 0.95 * k, real = true })
		K.feel("Play", "SlamHeavy")
		K.fling(pos + up, { "MagRock", "MagShard" }, 14, 14, 20, 1.1, nil, 1.3)
		K.play({ K.embers(26, 28, 1.3, TEAL_BITS), K.glow(TEAL, 20, 0.6), K.dust(9, 9) }, pos + up * 2)
	end)
	after(1.7, function()
		prop(CFrame.new(pos), "MagChant", Motion.spread(0.1, 0.7, 2.1, { turn = 1 }), 0.9, { k = k, real = true })
		K.feel("Shake", 0.25)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.feel("Play", "PhaseChange")
	scene(1.5, function(s) -- a crown of rune stones is thrown open round him
		local stones = s:orbit("MagDisc", 3 + phase)
		return function(t, u)
			local open = snap(t / 0.45)
			stones(
				K.view(pos + up * 7.5 * k) * CFrame.Angles(math.pi / 2 - 0.35, 0, 0),
				(3 + 7 * open) * k,
				if still() then 0 else t * 1.4,
				{ s = 0.95 * k * back(math.min(t / 0.4, 1)) },
				(1 - u) * 4
			)
		end
	end, true)
	K.crater(pos, 16, 6, VIOLET)
	K.fling(pos + up * 6, "MagShard", 12, 16, 16, 0.9, nil, 1.2)
	K.wave(pos, "RingThick", VIOLET, 28 * k, 0.6)
	K.play({ K.embers(26, 30, 1.3), K.glow(VIOLET, 20, 0.5) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	local chest = chestOf(e.rig)
	K.feel("Play", "BossDeath")
	K.play({ K.glow(VIOLET, 16, 0.7), K.embers(22, 20, 1.2) }, chest)
	after(0.5, function() -- the rune stones crack in two and his crystals scatter
		for i, side in { -1, 1 } do
			for j, half in { "MagHalfL", "MagHalfR" } do
				local lean = if j == 1 then 1 else -1
				prop(
					K.view(pos + K.facing().RightVector * side * 7 * k),
					half,
					keys({
						{ 0, { x = 0, y = 9, s = 1 } },
						{ 0.35, { y = 0.9, x = lean * 0.3 }, "in" },
						{ 0.5, { x = lean * 1.3, y = 1.3, roll = lean * 0.5 } },
						{ 1, { x = lean * 1.5, y = 0.8, roll = lean * 0.75 }, "line" },
					}, 0.05, 0.8),
					2.2,
					{ k = 1.05 * k, delay = 0.1 * i, real = true }
				)
			end
		end
		K.fling(chest, "MagShard", 14, 15, 17, 1, nil, 1.6)
		K.fling(chest, "MagRock", 8, 12, 14, 1.1, nil, 1.4)
		K.crater(pos, 17, 6, VIOLET, 1.8)
		K.play({ K.embers(30, 32, 1.4, TEAL_BITS), K.dust(9, 8), K.glow(TEAL, 22, 0.6) }, pos + up * 5)
	end)
end

return K.Module({
	Windup = {
		GravityHymn = hymnWindup,
		RaiderCall = callWindup,
		HellfireMeteor = meteorWindup,
		WarChant = chantWindup,
		HexBarrier = barrierWindup,
	},
	Cast = {
		GravityHymn = hymnCast,
		RaiderCall = callCast,
		HellfireMeteor = meteorCast,
		WarChant = chantCast,
		HexBarrier = barrierCast,
	},
	Fade = { GravityHymn = 0.3, RaiderCall = 0.4, HellfireMeteor = 0.3, WarChant = 0.4, HexBarrier = 0.12 },
	State = function(record, arena)
		if record.Ability == "HellfireMeteor" and record.Info.Op == "strike" then
			meteorLands(record, arena)
		end
	end,
	Ahead = 5,
	Top = { MeteorCore = 5.5, RitualTotem = 8 },
	Looks = {
		GravityRune = K.stand("MagSeal", {
			k = 0.95,
			every = 2.4,
			motion = hover({ y = 0.35 }, { bob = 0.2, beats = 1, turn = 0.35 }),
			more = function(s, foot)
				local orbit = s:orbit("MagRock", 4)
				return function(t, pulse)
					orbit(
						CFrame.new(foot + up * 3),
						3.4,
						if still() then 0 else t * 1.6,
						{ s = 0.35 * pulse, pitch = t }
					)
				end
			end,
		}),
		MeteorCore = K.stand("MagMeteor", {
			k = 0.8,
			every = 1.2,
			motion = function(u)
				local w = math.sin(math.pi * 2 * u)
				return { y = 3.4 + 0.25 * w, sy = 1 + 0.06 * w, yaw = 0.15 * w }
			end,
			more = function(s, foot)
				local mark = s:prop("MagCrater")
				s:emit({ K.motes(FIRE_BITS, 16, 1.2, 1.2) }, foot + up * 5)
				return function(t)
					mark(CFrame.new(foot), { s = 0.75 * snap(t / 0.25) })
				end
			end,
		}),
		RitualTotem = K.stand("MagTotem", {
			k = 1,
			more = function(s, foot)
				local rings = { s:prop("MagChant"), s:prop("MagChant") }
				s:emit({ K.motes(TEAL_BITS, 7, 1) }, foot + up * 8)
				return function(t)
					for i, ring in rings do
						local u = if still() then 0.5 else (t * 0.35 + i * 0.5) % 1
						ring(CFrame.new(foot), { yaw = t * 0.6, s = 0.45 + 0.75 * u }, math.min(6 * u, 1.6 * (1 - u)))
					end
				end
			end,
		}),
	},
	Expire = {
		RitualTotem = function(foot)
			K.play({ K.embers(12, 14, 1, TEAL_BITS), K.dust(5, 5) }, foot + up * 3)
		end,
	},
	Shards = {
		GravityRune = { "MagRock", WHITE, 0.9 },
		MeteorCore = { "MagRock", WHITE, 1.5 },
		RitualTotem = { "MagShard", WHITE, 1.1 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.25, [3] = 0.25 },
	Phase = phaseUp,
	Death = death,
})
