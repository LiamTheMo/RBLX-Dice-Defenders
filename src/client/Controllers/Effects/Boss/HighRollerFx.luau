-- High Roller (RB2, raid "The Culling", kit HighRoller): reel drums that drop on dice, gold tokens, lucky doors, green fire. Props: tools/dice_props/ROL.py.
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local GREEN, GOLD = hex("7CFF5A"), hex("FFC02E")
local K = require(script.Parent.BossFxKit)(
	"HighRollerFx",
	{ pale = hex("E6FFD2"), main = GREEN, deep = hex("1C8A34"), rock = hex("40333C") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local back = Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, hex("F2FFE6") }, { 0.4, GREEN }, { 1, hex("1C8A34") } }
local COINS = { { 0, hex("FFF4CF") }, { 0.4, GOLD }, { 1, hex("9A5E0C") } }
local DRUMS = { "RolDrum", "RolDrumStar", "RolDrumGem" }
local LOOT = { "RolCoin", "RolBlock", "RolCoin", "RolChip" }

-- Where something of his lands on a die.
local function strike(target, k)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", GREEN, 14 * k, 0.35)
	K.fling(target + up, LOOT, 7, 10, 14, 0.75 * k)
	K.play({ K.embers(14, 22, 1, BITS), K.dust(4, 3) }, target + up * 2)
end

-- A green crown of splinters that stands up round a die and sinks again.
local function splash(target, k)
	K.prop(
		K.view(target),
		"RolBurst",
		Motion.keys({
			{ 0, { s = 0.3 * k } },
			{ 0.2, { s = 0.95 * k }, "back" },
			{ 0.65, { s = 0.9 * k } },
			{ 1, { s = 0.7 * k, y = -4 }, "in" },
		}, 0.02, 0.92),
		0.9
	)
end

-- 1. Reel Drop, his cut: he pulls the lever, three drums spin over his head, and one falls on every marked die -------------------------------------------------

local function reelWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, drums, sparks = K.tall(rig), {}, s:orbit("RolSpark", 7)
		for i, key in DRUMS do
			drums[i] = s:prop(key)
		end
		s:emit({ K.motes(BITS, 18, 1) }, floor(info.Position) + up * 8)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			for i, put in drums do -- they stop one after the other, each on its picture
				local grown, stop = snap((u - 0.08 * i) / 0.3), 0.55 + 0.12 * i
				put(
					K.view(
						pos
							+ (
									Vector3.xAxis * (i - 2) * 6.6
									+ up * (12.6 + 0.4 * math.sin(time * 5 + i))
									- Vector3.zAxis * 2
								)
								* k
					),
					{ s = 0.72 * k * math.max(grown, 0.01), yaw = if u < stop then time * 16 else 0 },
					grown * 4
				)
			end
			sparks(
				CFrame.new(pos + up * (2 + 9 * u) * k),
				(9 - 2 * u) * k,
				2.6 * time,
				{ s = 1.1 * k, yaw = time * 4 },
				u * 4
			)
		end
	end)
end

local function reelCast(info)
	local data, hit = info.Info or {}, {}
	for _, also in K.each("ReelDrop", data) do
		for i, cell in also.Op == "Slash" and also.Cells or {} do
			if not hit[cell] then
				hit[cell] = true
				local target, wait = K.cell(info, cell), 0.07 * (i - 1)
				local FALL = 0.13
				scene(wait + 1.15, function(s)
					local drum, beam = s:prop(DRUMS[(cell + i) % 3 + 1]), s:prop("RolBeam")
					return function(t)
						local u = t - wait
						local fall, gone = math.clamp(u / FALL, 0, 1), snap((u - 0.72) / 0.4)
						local jolt = 0.12 * math.max(0, 1 - math.abs(u - FALL - 0.05) / 0.1)
						drum(K.view(target + up * (0.4 + 24 * (1 - fall ^ 2) + 18 * gone)), {
							s = 0.84,
							sx = 1 + jolt,
							sy = 1 - 1.6 * jolt,
							sz = 1 + jolt,
							yaw = (1 - fall) * 5 + gone * 6,
						}, if u < 0 then 0 else (1 - gone) * 6)
						beam(
							CFrame.new(target),
							{ s = 0.95, sy = 1 + 1.6 * gone },
							if u < FALL then 0 else 0.6 * (1 - gone)
						)
					end
				end)
				K.later(wait + FALL, function()
					strike(target, 1.1)
					splash(target, 1)
				end)
			end
		end
	end
end

-- 2. Token Rain: he flicks a coin; gold tokens fall flat on dice and pin them ------------------------------------------------------------------------------------

local function rainWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, token, coins = K.tall(rig), s:prop("RolToken"), s:orbit("RolCoin", 8)
		s:emit({ K.motes(COINS, 18, 1) }, floor(info.Position) + up * 6)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			token(
				K.view(pos + up * (9 + 8 * math.sin(math.pi * math.min(u, 0.9))) * k),
				{ s = 1.25 * k * snap(u * 3), pitch = time * 14 },
				u * 6
			)
			coins(
				CFrame.new(pos + up * (3 + 8 * u) * k) * CFrame.Angles(0.15, 0, 0.1),
				(8.5 - 2 * u) * k,
				3 * time,
				{ s = 1.1 * k, pitch = time * 6 },
				u * 4
			)
		end
	end)
end

local function rainCast(info, rig)
	local data = info.Info or {}
	local seconds = data.Seconds or 8
	K.wave(floor(info.Position), "RingThick", GOLD, 26 * K.tall(rig), 0.45)
	K.play({ K.embers(20, 26, 1.2, COINS), K.glow(GOLD, 16) }, K.hand(rig, "R"))
	for i, cell in data.Cells or {} do
		local target, wait = K.cell(info, cell) + up * K.DIE_TOP, 0.1 * (i - 1)
		K.held(seconds, wait, cell, data.ObjectId, function(s)
			local token, tail = s:prop("RolToken"), s:ribbon("SoftGlow", GREEN)
			return function(t, _, left)
				local fall = math.clamp(t / 0.22, 0, 1)
				local y = 26 * (1 - fall ^ 2)
				local press = 0.1 * math.max(0, 1 - math.abs(t - 0.27) / 0.08)
				token(
					K.view(target + up * y),
					{
						s = 0.95 * math.max(left, 0.01),
						sy = 1 - 2 * press,
						sx = 1 + press,
						sz = 1 + press,
						pitch = (1 - fall) * 9,
					},
					if t > 0 then left else 0
				)
				tail(target + up * (y + 1), target + up * (y + 11), 0, 2.6, 0.4, if t > 0 then (1 - fall) * 3 else 0)
			end
		end)
		K.later(wait + 0.22, function()
			strike(target - up * K.DIE_TOP, 0.9)
		end)
	end
end

-- 3. Jackpot Punch: the reels run round him while he winds up; his fist throws the floor open and the dice roll over --------------------------------------------------

local function punchWindup(info, _, rig, seconds)
	return scene(seconds + 0.12, function(s)
		local k, crown = K.tall(rig), s:prop("RolCrown")
		local drums, fire, sparks = {}, s:orbit("RolFlame", 9), s:orbit("RolSpark", 8)
		for i = 1, 6 do
			drums[i] = s:prop(DRUMS[(i - 1) % 3 + 1])
		end
		s:emit({ K.motes(BITS, 28, 1.1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			for i, put in drums do
				local a = tau * i / 6 + 1.1 * time + 2.2 * time * u
				local grown = back(math.clamp((u - 0.05 * i) / 0.18, 0, 1))
				put(
					K.view(
						pos + (Vector3.new(math.cos(a) * 10, 5.6 + 0.6 * math.sin(time * 3 + i), math.sin(a) * 7)) * k
					),
					{ s = 0.62 * k * math.max(grown, 0.01), yaw = time * (4 + 14 * u) },
					grown * 4
				)
			end
			fire(
				CFrame.new(pos),
				(7 - 1.6 * u) * k,
				-0.8 * time,
				{ s = (0.6 + 0.9 * u) * k, sy = 1 + 0.2 * math.sin(time * 13) },
				u * 4
			)
			crown(
				K.view(pos + (up * 13.4 - Vector3.zAxis) * k),
				{ s = (0.2 + 0.75 * snap((u - 0.3) / 0.6)) * k, sy = 1 + 0.08 * math.sin(time * 11) },
				(u - 0.3) * 5
			)
			local fall = time * 1.2 % 1 -- drawn into his fist
			sparks(
				CFrame.new(K.hand(rig, "R")),
				8 * (1 - fall) * k,
				time * 3,
				{ s = 1.1 * k },
				math.sin(math.pi * fall) * 2 * u
			)
		end
	end)
end

local function punchCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	K.crater(pos, 26 * k, 8, GREEN, 1.6)
	K.wave(pos, "RingThick", GREEN, 44 * k, 0.5)
	K.wave(pos, "RingThin", GOLD, 58 * k, 0.7, 0.08)
	K.fling(pos + up * 2, { "RolBlock", "RolChip", "RolCoin", "RolScrap" }, 24, 20, 18, 1.2 * k)
	K.play({ K.embers(38, 38, 1.5, BITS), K.glow(GREEN, 32, 0.6), K.dust(10, 7) }, pos + up * 3)
	scene(1.5, function(s) -- the floor stands open round his fist, gold and green in turn
		local gold, green = s:orbit("RolWedge", 7), s:orbit("RolWedgeGreen", 7)
		return function(t, u)
			local out, gone = back(math.clamp(t / 0.22, 0, 1)), snap((u - 0.65) / 0.35)
			local pose = { s = 1.7 * k, y = -4 * gone, lean = 0.25 * out }
			gold(CFrame.new(pos), (2.5 + 4 * out) * k, 0, pose, 1)
			green(CFrame.new(pos), (4 + 7.5 * out) * k, tau / 14, pose, 1)
		end
	end)
	local hit = {}
	for _, also in K.each("JackpotPunch", data) do
		for i, cell in also.Cells or {} do
			if not hit[cell] then
				hit[cell] = true
				local target = K.cell(info, cell)
				K.later(0.12 + 0.05 * i, function()
					strike(target, 0.9)
					splash(target, 0.9)
				end)
			end
		end
	end
end

-- 4. Lucky Doors: two golden doors swing shut at the ends of a row -------------------------------------------------------------------------------------------------

local function doorsWindup(info, _, rig, seconds)
	return scene(seconds + 0.2, function(s)
		local k, leaves = K.tall(rig), { s:prop("RolDoor"), s:prop("RolDoor") }
		local sparks = s:orbit("RolSpark", 8)
		s:emit({ K.motes(BITS, 20, 1) }, floor(info.Position) + up)
		return function(t)
			local u, time = math.min(t / seconds, 1), if still() then 0 else t
			local pos, gone = floor(info.Position), math.clamp((t - seconds) / 0.2, 0, 1)
			local risen, shut = back(math.clamp(u / 0.4, 0, 1)), snap((u - 0.6) / 0.35)
			for i, put in leaves do -- they stand behind him and swing shut at his back
				local side = 2 * i - 3
				local turn = if side < 0 then 0.9 * (1 - shut) else math.pi - 0.9 * (1 - shut)
				put(
					K.view(pos + (Vector3.xAxis * side * 7.2 + up * (-14 + 14 * risen) - Vector3.zAxis * 4) * k),
					{ s = 0.98 * k, yaw = turn },
					math.min(u * 8, (1 - gone) * 3)
				)
			end
			sparks(
				CFrame.new(pos + up * (1 + 7 * u) * k),
				(8.4 - 1.5 * u) * k,
				2 * time,
				{ s = 1.1 * k },
				u * 4 * (1 - gone)
			)
		end
	end)
end

local function doorsCast(info, rig)
	local data, cells = info.Info or {}, (info.Info or {}).Cells or {}
	K.wave(floor(info.Position), "RingThick", GOLD, 30 * K.tall(rig), 0.5)
	if #cells == 0 then
		return
	end
	local row, seconds = (cells[1] - 1) // 5, data.Seconds or 8
	local ends = { K.cell(info, row * 5 + 1), K.cell(info, row * 5 + 5) }
	K.held(seconds, 0, cells[1], data.ObjectId, function(s)
		local leaves = { s:prop("RolDoor"), s:prop("RolDoor") }
		return function(t, _, left)
			local risen, shut = back(math.clamp(t / 0.25, 0, 1)), Motion.back(math.clamp((t - 0.2) / 0.22, 0, 1))
			for i, put in leaves do
				local side = 2 * i - 3
				local open, closed = if side < 0 then -2.75 else -0.4, if side < 0 then -1.25 else -1.89
				put(
					K.view(ends[i] + Vector3.new(side * 3.9, -11 * (1 - risen) - 11 * (1 - left), -3.2)),
					{ s = 0.86, sy = 0.82, yaw = open + (closed - open) * shut },
					if t > 0 then 1 else 0
				)
			end
		end
	end)
	K.later(0.4, function()
		K.feel("Shake", 0.3)
		for i, at in ends do
			K.crater(at + Vector3.xAxis * (6 * i - 9), 12, 4, GREEN, 1.2)
			K.play({ K.embers(18, 26, 1.1, BITS), K.dust(5, 4) }, at + up * 2)
		end
	end)
	for i, cell in cells do
		local target = K.cell(info, cell)
		K.held(seconds, 0.35 + 0.05 * i, cell, data.ObjectId, function(s)
			local put = s:prop("RolBurst")
			return function(t, grown, left)
				local pulse = 1 + (if still() then 0 else 0.08 * math.sin(t * 4 + i))
				put(K.view(target), { s = 0.66 * back(grown) * math.max(left, 0.01), sy = pulse }, grown * 4)
			end
		end)
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Tokens and green sparks circle him over a green swoosh; fire joins at the second phase, a wheel of reels at the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local ring, tokens, sparks = s:prop("RolRing"), s:orbit("RolToken", 3 + phase), s:orbit("RolSpark", 3 + phase)
		local fire = if phase >= 2 then s:orbit("RolFlame", 3 + phase) else nil
		local drums = if phase == 3 then s:orbit("RolDrum", 4) else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			local grown = back(math.min(t / 0.5, 1))
			ring(CFrame.new(pos + up * 0.2), { s = 0.85 * k * grown, yaw = time * 1.2 }, 1)
			tokens(
				CFrame.new(pos + up * (4.4 + 0.4 * math.sin(time * 1.3)) * k) * CFrame.Angles(0.12, 0, 0.1),
				7.2 * k,
				time * 0.8,
				{ s = 0.5 * k, lean = -0.7, yaw = time },
				t * 3
			)
			sparks(
				CFrame.new(pos + up * (6.4 + 0.5 * math.sin(time * 1.7)) * k),
				6.4 * k,
				-time * 0.6,
				{ s = 0.95 * k, y = 0.8 * math.sin(time * 2.1), yaw = time * 2 },
				t * 3
			)
			if fire then
				fire(CFrame.new(pos), 6.6 * k, time * 0.35, { s = 0.66 * k, sy = 1 + 0.2 * math.sin(time * 10) }, t * 3)
			end
			if drums then
				drums(
					CFrame.new(pos + (up * 9 - Vector3.zAxis * 2) * k),
					9.6 * k,
					time * 0.5,
					{ s = 0.46 * k * grown, yaw = time * 2 },
					1
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(2.4, function(s) -- a golden double door opens and he walks out of the light
		local leaves, beam = { s:prop("RolDoor"), s:prop("RolDoor") }, s:prop("RolBeam")
		return function(t)
			local risen, open, gone =
				snap(t / 0.35), Motion.back(math.clamp((t - 0.45) / 0.4, 0, 1)), snap((t - 1.8) / 0.5)
			for i, put in leaves do
				local side = 2 * i - 3
				put(
					K.view(
						pos + (Vector3.xAxis * side * 7.4 + up * (-15 + 15 * risen - 16 * gone) - Vector3.zAxis * 3) * k
					),
					{ s = 1.05 * k, yaw = if side < 0 then -1.15 * open else math.pi + 1.15 * open },
					1
				)
			end
			beam(CFrame.new(pos - Vector3.zAxis * 5 * k), { s = 2.4 * k, sy = 0.9 }, 0.45 * open * (1 - gone))
		end
	end, true)
	after(0.5, function()
		K.crater(pos, 20 * k, 6, GREEN, 1.8)
		K.fling(pos + up, LOOT, 16, 15, 14, k)
		K.play({ K.embers(30, 32, 1.3, BITS), K.glow(GREEN, 26, 0.7), K.dust(10, 7) }, pos + up * 4)
		K.wave(pos, "RingThick", GREEN, 36 * k, 0.55)
		K.wave(pos, "RingThin", GOLD, 46 * k, 0.7, 0.08)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.7, function(s) -- a crown of green fire over a wheel of reels
		local crown, drums, fire = s:prop("RolCrown"), s:orbit("RolDrum", 5), s:orbit("RolFlame", 9)
		return function(t, u)
			local open = back(math.min(t / 0.35, 1))
			crown(
				K.view(pos + (up * 12.6 - Vector3.zAxis) * k),
				{ s = (0.9 + 0.1 * phase) * k * math.max(open, 0.01), sy = 1 + 0.12 * math.sin(t * 14) },
				(1 - u) * 5
			)
			drums(
				CFrame.new(pos + up * 6 * k),
				(4 + 7 * open) * k,
				2.4 * t,
				{ s = 0.62 * k * open, yaw = t * 9 },
				(1 - u) * 5
			)
			fire(
				CFrame.new(pos),
				(4 + 8 * snap(u * 1.5)) * k,
				t,
				{ s = 1.5 * k * (1 - u), sy = 1.2 + 0.2 * math.sin(t * 15) },
				1
			)
		end
	end, true)
	K.crater(pos, 18 * k, 5, GREEN, 1.5)
	K.fling(pos + up * 5, LOOT, 20, 17, 17, k)
	K.wave(pos, "RingThick", GREEN, 38 * k, 0.6)
	K.play({ K.embers(34, 36, 1.4, BITS), K.glow(GREEN, 24, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(GOLD, 16, 0.6), K.embers(16, 22, 1.1, COINS) }, pos + up * 7)
	scene(1.9, function(s) -- he runs out into coins
		local groups = { s:orbit("RolCoin", 9), s:orbit("RolBlock", 7), s:orbit("RolCoin", 8) }
		return function(t, u)
			for i, put in groups do
				local fall = (u * 1.8 + i * 0.29) % 1
				put(
					CFrame.new(pos + up * (12 * (1 - fall ^ 2) + 0.5) * k),
					(1.4 + 5 * fall) * k,
					t * (1.4 + 0.5 * i),
					{ s = 1.15 * k, lean = t * (5 + i), yaw = t * 3 },
					math.min(t * 3, (1 - u) * 4)
				)
			end
		end
	end, true)
	after(1.15, function()
		K.crater(pos, 19 * k, 6, GOLD, 1.8)
		K.fling(pos + up * 5, { "RolCoin", "RolToken", "RolCoin", "RolBlock" }, 30, 15, 22, 1.1 * k, nil, 1.6)
		K.wave(pos, "RingThick", GOLD, 38 * k, 0.6)
		K.wave(pos, "RingThin", GREEN, 48 * k, 0.75, 0.08)
		K.play({ K.embers(40, 38, 1.5, COINS), K.dust(10, 8), K.glow(GOLD, 28, 0.8) }, pos + up * 5)
	end)
end

return K.Module({
	Windup = { ReelDrop = reelWindup, TokenRain = rainWindup, JackpotPunch = punchWindup, LuckyDoors = doorsWindup },
	Cast = { ReelDrop = reelCast, TokenRain = rainCast, JackpotPunch = punchCast, LuckyDoors = doorsCast },
	Fade = { LuckyDoors = 0.2 },
	Top = { GoldToken = 5.4, JackpotCore = 6.6, LuckyDoor = 6.8 },
	Looks = {
		GoldToken = K.stand("RolToken", {
			k = 0.8,
			every = 2.4,
			motion = function(u)
				return { y = 3 + 0.25 * math.sin(tau * u), lean = -1.2, roll = tau * u }
			end,
			more = function(s, foot)
				local sparks = s:orbit("RolSpark", 4)
				return function(t, pulse)
					local time = if still() then 0 else t
					sparks(CFrame.new(foot + up * 3), 3 * pulse, time * 1.6, { s = 0.8, yaw = time * 2 }, t * 3)
				end
			end,
		}),
		JackpotCore = K.stand("RolReel", {
			k = 0.95,
			every = 0.6,
			motion = function(u)
				return { roll = 0.03 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 14, 1) }, foot + up * 6)
				local fire, coins = s:orbit("RolFlame", 4), s:orbit("RolCoin", 5)
				return function(t, pulse)
					local time = if still() then 0 else t
					fire(
						CFrame.new(foot),
						4.2,
						time * 0.6,
						{ s = 0.7 * pulse, sy = 1.1 + 0.25 * math.sin(time * 12) },
						t * 3
					)
					coins(CFrame.new(foot + up * 9.4), 3, -time * 2, { s = 0.7, pitch = time * 5 }, t * 3)
				end
			end,
		}),
		LuckyDoor = K.stand("RolGate", {
			k = 0.95,
			every = 2.8,
			motion = function(u)
				return { sy = 1 + 0.015 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 10, 1) }, foot + up * 2)
				local ring = s:prop("RolRing")
				return function(t, pulse)
					local time = if still() then 0 else t
					ring(CFrame.new(foot + up * 0.2), { s = 0.5 * pulse, yaw = time * 1.5 }, t * 3)
				end
			end,
		}),
	},
	Shards = {
		GoldToken = { "RolCoin", WHITE, 1.1 },
		JackpotCore = { { "RolBlock", "RolChip", "RolScrap" }, WHITE, 1.2 },
		LuckyDoor = { { "RolScrap", "RolBlock" }, WHITE, 1.2 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.68, [3] = 0.76 },
	Phase = phaseUp,
	Death = death,
})
