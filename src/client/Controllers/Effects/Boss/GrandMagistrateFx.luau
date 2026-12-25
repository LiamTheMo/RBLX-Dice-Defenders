-- Grand Magistrate (RB3, raid "The Culling", kit GrandMagistrate): a giant gavel, wax seals, a balance for dice, an iron dock. Props: tools/dice_props/JUD.py.
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local GOLD, WAX, IVORY = hex("FFC24A"), hex("D8323C"), hex("FFF1CC")
local K = require(script.Parent.BossFxKit)(
	"GrandMagistrateFx",
	{ pale = IVORY, main = GOLD, deep = hex("9A5E0C"), rock = hex("3C3644") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local back = Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, hex("FFF8E2") }, { 0.4, GOLD }, { 1, hex("9A5E0C") } }
local SCRAPS = { "JudGold", "JudWood", "JudGold", "JudSpark" }

local function strike(target, k)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", GOLD, 14 * k, 0.35)
	K.fling(target + up, SCRAPS, 6, 10, 14, 0.7 * k)
	K.play({ K.embers(14, 22, 1, BITS), K.dust(4, 3) }, target + up * 2)
end

local function splash(target, k)
	K.prop(
		K.view(target),
		"JudBurst",
		Motion.keys({
			{ 0, { s = 0.3 * k } },
			{ 0.2, { s = 0.95 * k }, "back" },
			{ 0.65, { s = 0.9 * k } },
			{ 1, { s = 0.7 * k, y = -4 }, "in" },
		}, 0.02, 0.92),
		0.9
	)
end

-- Gold sparks that circle him upwards while he charges.
local function gather(s, count)
	local sparks = s:orbit("JudSpark", count)
	return function(pos, k, u, time, shown)
		sparks(
			CFrame.new(pos + up * (2 + 8 * u) * k),
			(8.6 - 2 * u) * k,
			2.2 * time,
			{ s = 1.2 * k, yaw = time * 3 },
			u * 4 * (shown or 1)
		)
	end
end

-- 1. Gavel Fall, his cut: a gavel of light swings up behind him and falls, on a square of dice or on each marked one -----------------------------------------

local function gavelWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, gavel, ring, sparks = K.tall(rig), s:prop("JudGavel"), s:prop("JudRing"), gather(s, 7)
		s:emit({ K.motes(BITS, 18, 1) }, floor(info.Position) + up * 6)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			gavel(K.view(pos + (up * (8 + 6 * snap(u)) - Vector3.zAxis * 3) * k), {
				s = 0.9 * k * math.max(back(math.clamp(u / 0.4, 0, 1)), 0.01),
				roll = 0.55 - 0.9 * u,
			}, u * 6)
			ring(CFrame.new(pos + up * 0.2), { s = (0.4 + 0.5 * snap(u)) * k, yaw = time }, u * 4)
			sparks(pos, k, u, time)
		end
	end)
end

local function gavelCast(info)
	local FALL = 0.14
	for _, also in K.each("GavelFall", info.Info or {}) do
		local cells = also.Cells or {}
		if #cells > 0 then
			local spots, middle, spread = {}, Vector3.zero, 0
			for i, cell in cells do
				spots[i] = K.cell(info, cell)
				middle += spots[i] / #cells
			end
			for _, at in spots do
				spread = math.max(spread, (at - middle).Magnitude)
			end
			local one = #cells > 1 and spread < 8 -- a square of neighbours: one gavel for all of them
			for i, at in if one then { middle } else spots do
				local k, wait = if one then 1.25 else 0.66, 0.1 * (i - 1)
				local top = at + up * K.DIE_TOP
				scene(wait + 1.15, function(s)
					local gavel, ring = s:prop("JudGavel"), s:prop("JudRing")
					return function(t)
						local u = t - wait
						local fall, gone = math.clamp(u / FALL, 0, 1), snap((u - 0.7) / 0.42)
						local hop = 0.1 * math.max(0, 1 - math.abs(u - FALL - 0.09) / 0.09)
						gavel(K.view(top + up * (24 * (1 - fall ^ 2) + 14 * gone)), {
							s = k,
							roll = 0.95 * (1 - fall ^ 2) + hop + 0.7 * gone,
						}, if u < 0 then 0 else (1 - gone) * 6)
						ring(
							CFrame.new(at + up * 0.2),
							{ s = k * (0.35 + 0.55 * snap((u - FALL) / 0.3)), yaw = u },
							if u < FALL then 0 else (1.05 - u) * 3
						)
					end
				end)
				K.later(wait + FALL, function()
					if not one then
						splash(at, 0.9)
						return
					end
					K.crater(at, 22 * k, 5, GOLD, 1.2)
					K.wave(at, "RingThick", GOLD, 26 * k, 0.4)
					K.play({ K.glow(GOLD, 20 * k) }, top)
					scene(1.05, function(s) -- slabs of gold light stand up round the blow
						local wedges = s:orbit("JudWedge", 8)
						return function(t, u)
							local out, gone = back(math.clamp(t / 0.18, 0, 1)), snap((u - 0.6) / 0.4)
							wedges(
								CFrame.new(at),
								(2.4 + 5.2 * out) * k,
								0.2,
								{ s = 1.15 * k, y = -4 * gone, lean = 0.2 * out },
								1
							)
						end
					end)
				end)
			end
			for _, at in spots do
				K.later(FALL, function()
					strike(at, if one then 0.8 else 1)
				end)
			end
		end
	end
end

-- 2. Verdict Seal: a stamp presses red wax on dice; when the time runs out the verdict falls ----------------------------------------------------------------------

local function sealWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, stamp, scrolls, sparks = K.tall(rig), s:prop("JudStamp"), s:orbit("JudScroll", 3), gather(s, 6)
		s:emit({ K.motes(BITS, 14, 1) }, floor(info.Position) + up * 6)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			stamp(
				K.view(pos + (up * (11 + 3 * snap(u)) - Vector3.zAxis) * k),
				{ s = 0.85 * k * math.max(back(math.clamp(u / 0.4, 0, 1)), 0.01), yaw = time * 2 },
				u * 6
			)
			scrolls(
				CFrame.new(pos + up * 6 * k),
				(8.6 - u) * k,
				1.3 * time,
				{ s = 0.72 * k * math.max(snap(u * 3), 0.01), lean = 0.1 },
				u * 4
			)
			sparks(pos, k, u, time)
		end
	end)
end

local function sealCast(info, rig)
	local data = info.Info or {}
	K.wave(floor(info.Position), "RingThick", GOLD, 26 * K.tall(rig), 0.45)
	for i, cell in data.Cells or {} do
		local top, wait = K.cell(info, cell) + up * K.DIE_TOP, 0.12 * (i - 1)
		scene(wait + 0.85, function(s)
			local stamp = s:prop("JudStamp")
			return function(t)
				local u = t - wait
				local fall, gone = math.clamp(u / 0.16, 0, 1), snap((u - 0.38) / 0.4)
				local press = 0.14 * math.max(0, 1 - math.abs(u - 0.22) / 0.08)
				stamp(
					K.view(top + up * (0.5 + 16 * (1 - fall ^ 2) + 13 * gone)),
					{ s = 0.95, sy = 1 - press, sx = 1 + press, sz = 1 + press },
					if u < 0 then 0 else (1 - gone) * 6
				)
			end
		end)
		K.held(data.Seconds or 6, wait + 0.16, cell, data.ObjectId, function(s)
			local ring = s:prop("JudRing")
			return function(t, grown, left)
				local pulse = if still() then 1 else 1 + 0.05 * math.sin(t * (4 + 2 * t))
				ring(
					CFrame.new(top - up * (K.DIE_TOP - 0.25)),
					{ s = 0.42 * back(grown) * pulse * math.max(left, 0.01), yaw = t },
					grown * 4
				)
			end
		end)
		K.later(wait + 0.16, function()
			strike(top - up * K.DIE_TOP, 0.8)
			K.fling(top, { "JudWax" }, 6, 7, 9, 0.6)
		end)
	end
end

-- The time ran out: the seals go off.
local function sealDue(record, arena)
	local info = record.Info
	if record.Ability ~= "VerdictSeal" or info.Op ~= "strike" then
		return
	end
	for _, cell in info.Cells or {} do
		local target = K.cell({ Seat = record.Seat, Arena = arena }, cell)
		K.release(cell)
		strike(target, 1.1)
		splash(target, 0.9)
		K.fling(target + up * K.DIE_TOP, { "JudWax" }, 9, 10, 14, 0.9)
		K.play({ K.glow(WAX, 12) }, target + up * K.DIE_TOP)
	end
end

-- 3. Scales of Law: a balance grows behind him and tips from side to side; the pans swap the dice --------------------------------------------------------------------

local function scalesWindup(info, _, rig, seconds)
	return scene(seconds + 0.4, function(s)
		local k, post, arm = K.tall(rig), s:prop("JudPost"), s:prop("JudArm")
		local pans, arrows = { s:prop("JudPan"), s:prop("JudPan") }, { s:prop("JudArrow"), s:prop("JudArrow") }
		local ring, sparks = s:prop("JudRing"), gather(s, 9)
		s:emit({ K.motes(BITS, 26, 1.1) }, floor(info.Position) + up)
		return function(t)
			local u, time = math.min(t / seconds, 1), if still() then 0 else t
			local gone = snap((t - seconds) / 0.4)
			local grown = back(math.clamp(u / 0.25, 0, 1))
			local size = k * 1.15 * math.max(grown, 0.01) * (1 - 0.6 * gone)
			local at = K.view(floor(info.Position) + (up * (-9 * gone) - Vector3.zAxis * 4.5) * k)
			local tip = 0.32 * math.sin(time * 3.2) * (1 - gone)
			post(at, { s = size }, u * 8)
			local pivot = at * CFrame.new(0, 14.6 * size, 0) * CFrame.Angles(0, 0, tip)
			arm(pivot, { s = size }, u * 8)
			for i, put in pans do
				local side = 2 * i - 3
				local hook = (pivot * CFrame.new(side * 7.2 * size, 0, 0)).Position
				put(K.view(hook), { s = size }, u * 8)
				-- the heavy side's arrow points down, the light one's up
				local down = tip * side < 0
				arrows[i](
					K.view(hook + up * (if down then 0.5 else -8.5) * size),
					{ s = 0.7 * size, roll = if down then math.pi else 0 },
					math.abs(tip) * 6 * u * (1 - gone)
				)
			end
			ring(
				CFrame.new(floor(info.Position) + up * 0.2),
				{ s = 0.95 * k * snap(u * 2), yaw = -time },
				(1 - gone) * 3
			)
			sparks(floor(info.Position), k, u, time, 1 - gone)
		end
	end)
end

local function scalesCast(info, rig)
	local k, pos = K.tall(rig), floor(info.Position)
	K.wave(pos, "RingThick", GOLD, 44 * k, 0.5)
	K.wave(pos, "RingThin", IVORY, 58 * k, 0.7, 0.08)
	K.play({ K.embers(34, 34, 1.4, BITS), K.glow(GOLD, 28, 0.6) }, pos + up * 9)
	for _, also in K.each("ScalesOfLaw", info.Info or {}) do
		local judged = also.Op == "Silence"
		for i, cell in also.Cells or {} do
			local foot, wait = K.cell(info, cell), 0.05 * i + (if judged then 0.1 else 0)
			local down = judged or i % 2 == 1
			scene(wait + 1.1, function(s) -- a pan under every die and an arrow over it
				local pan, arrow = s:prop("JudPan"), s:prop("JudArrow")
				return function(t)
					local u = math.clamp((t - wait) / 1.1, 0, 1)
					local grown, move = back(math.clamp(u / 0.25, 0, 1)), 3 * snap(u * 1.4)
					local at = foot + up * (if down then 2 - move * 0.6 else move * 0.7)
					pan(K.view(at + up * 6.2), { s = 1.08 * math.max(grown, 0.01) }, if u > 0 then (1 - u) * 5 else 0)
					arrow(
						K.view(at + up * (if down then 14 else 8)),
						{ s = 0.8 * math.max(grown, 0.01), roll = if down then math.pi else 0 },
						if u > 0 then (1 - u) * 5 else 0
					)
				end
			end)
			K.later(wait + 0.1, function()
				strike(foot, 0.8)
			end)
		end
	end
end

-- 4. Iron Dock: three raps of the gavel; bars with golden spears come up round dice and hold them ----------------------------------------------------------------------

local function dockWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, posts, ring, sparks = K.tall(rig), s:orbit("JudCage", 5), s:prop("JudRing"), gather(s, 6)
		s:emit({ K.motes(BITS, 18, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			local risen = snap((u - 0.1) / 0.7)
			posts(
				CFrame.new(pos),
				9.4 * k,
				0.3 * time,
				{ s = 0.62 * k, y = -5 * (1 - risen) * k, roll = 0.02 * math.sin(time * 40) * (1 - risen) },
				u * 8
			)
			ring(CFrame.new(pos + up * 0.2), { s = (0.5 + 0.55 * snap(u)) * k, yaw = time }, u * 4)
			sparks(pos, k, u, time)
		end
	end)
end

local function dockCast(info, rig)
	local data = info.Info or {}
	local seconds = data.Seconds or 9
	K.wave(floor(info.Position), "RingThick", GOLD, 32 * K.tall(rig), 0.5)
	for i, cell in data.Cells or {} do
		local foot, wait = K.cell(info, cell), 0.07 * (i - 1)
		K.held(seconds, wait, cell, data.ObjectId, function(s)
			local cage, ring = s:prop("JudCage"), s:prop("JudRing")
			return function(t, grown, left)
				local shake = if still() then 0 else 0.03 * math.sin(t * 46) * math.max(0, 1 - t / 0.5)
				cage(
					K.view(foot + up * (-7 * (1 - back(grown)) - 7 * (1 - left))),
					{ s = 0.95, roll = shake },
					grown * 8
				)
				ring(
					CFrame.new(foot + up * 0.15),
					{ s = 0.46 * (if still() then 1 else 1 + 0.04 * math.sin(t * 3)), yaw = t * 0.6 },
					grown * left * 0.9
				)
			end
		end)
		K.later(wait + 0.12, function()
			strike(foot, 0.8)
			K.crater(foot, 12, 4, GOLD, 1)
		end)
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Open scrolls circle him over a gold ring; seals join at the second phase, pages at the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local ring, scrolls, sparks = s:prop("JudRing"), s:orbit("JudScroll", 4), s:orbit("JudSpark", 3 + phase)
		local seals = if phase >= 2 then s:orbit("JudSeal", 4) else nil
		local pages = if phase == 3 then s:orbit("JudPage", 7) else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			local grown = math.max(back(math.min(t / 0.5, 1)), 0.01)
			ring(CFrame.new(pos + up * 0.2), { s = 0.86 * k * grown, yaw = time * 0.5 }, 1)
			scrolls(
				CFrame.new(pos + up * (6 + 0.5 * math.sin(time * 1.2)) * k),
				8 * k,
				time * 0.5,
				{ s = 0.66 * k * grown, roll = 0.08 * math.sin(time * 1.6) },
				t * 3
			)
			sparks(
				CFrame.new(pos + up * (9 + 0.5 * math.sin(time * 1.7)) * k),
				6 * k,
				-time * 0.7,
				{ s = 0.95 * k, y = 0.8 * math.sin(time * 2.1), yaw = time * 2 },
				t * 3
			)
			if seals then
				seals(
					CFrame.new(pos + up * (3 + 0.3 * math.sin(time * 2)) * k),
					8.4 * k,
					-time * 0.6 + 0.8,
					{ s = 0.42 * k * grown, lean = -1.2 },
					t * 3
				)
			end
			if pages then
				pages(
					CFrame.new(pos + up * 12 * k) * CFrame.Angles(0.12, 0, 0.1),
					6.4 * k,
					time * 1.3,
					{ s = 0.85 * k, pitch = time * 1.7, roll = time },
					t * 3
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(2.5, function(s) -- two rows of pillars rise: his court
		local pillars = {}
		for i = 1, 6 do
			pillars[i] = s:prop("JudPillar")
		end
		return function(t)
			for i, put in pillars do
				local side, depth = 2 * (i % 2) - 1, (i - 1) // 2
				local risen, gone = back(math.clamp((t - 0.1 * depth) / 0.4, 0, 1)), snap((t - 1.9) / 0.5)
				put(
					K.view(
						pos
							+ (
									Vector3.xAxis * side * (8 + 1.6 * depth)
									+ up * (-15 * (1 - risen) - 16 * gone)
									+ Vector3.zAxis * (4 - 6 * depth)
								)
								* k
					),
					{ s = 0.86 * k },
					1
				)
			end
		end
	end, true)
	after(1.14, function()
		K.crater(pos, 20 * k, 6, GOLD, 1.8)
		K.fling(pos + up, SCRAPS, 14, 15, 14, k)
		K.play({ K.embers(30, 32, 1.3, BITS), K.glow(GOLD, 26, 0.7), K.dust(10, 7) }, pos + up * 4)
		K.wave(pos, "RingThick", GOLD, 36 * k, 0.55)
		K.wave(pos, "RingThin", IVORY, 46 * k, 0.7, 0.08)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.8, function(s) -- five hooded judges stand up behind him with bowls of light
		local statues, ring = {}, s:prop("JudRing")
		for i = 1, 5 do
			statues[i] = s:prop("JudStatue")
		end
		return function(t, u)
			local gone = snap((u - 0.72) / 0.28)
			for i, put in statues do
				local a = math.rad(200 + 35 * (i - 1)) -- a half circle at his back
				local risen = back(math.clamp((t - 0.06 * math.abs(i - 3)) / 0.35, 0, 1))
				local at = pos + Vector3.new(math.cos(a) * 12, -15 * (1 - risen) - 16 * gone, math.sin(a) * 9) * k
				put(CFrame.lookAt(at, Vector3.new(pos.X, at.Y, pos.Z + 9 * k)), { s = (0.78 + 0.05 * phase) * k }, 1)
			end
			ring(CFrame.new(pos + up * 0.25), { s = (0.6 + 0.95 * snap(t / 0.4)) * k, yaw = t }, (1 - u) * 4)
		end
	end, true)
	K.crater(pos, 18 * k, 5, GOLD, 1.5)
	K.fling(pos + up * 5, SCRAPS, 16, 17, 17, k)
	K.wave(pos, "RingThick", GOLD, 38 * k, 0.6)
	K.play({ K.embers(34, 36, 1.4, BITS), K.glow(GOLD, 24, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(GOLD, 16, 0.6), K.embers(16, 22, 1.1, BITS) }, pos + up * 7)
	scene(1.9, function(s) -- his law book comes apart, page after page
		local groups = { s:orbit("JudPage", 8), s:orbit("JudPage", 8), s:orbit("JudPage", 7) }
		return function(t, u)
			for i, put in groups do
				local rise = (u * 1.4 + i * 0.3) % 1
				put(
					CFrame.new(pos + up * (2 + 15 * rise) * k),
					(2 + 7 * rise) * k,
					t * (1.4 + 0.5 * i),
					{ s = 1.2 * k, pitch = t * (3 + i), roll = t * 2 },
					math.min(t * 3, (1 - u) * 4)
				)
			end
		end
	end, true)
	after(1.45, function()
		K.crater(pos, 19 * k, 6, GOLD, 1.8)
		K.fling(pos + up * 5, { "JudGold", "JudWood", "JudPage", "JudWood" }, 26, 15, 20, 1.2 * k, nil, 1.6)
		K.wave(pos, "RingThick", GOLD, 38 * k, 0.6)
		K.wave(pos, "RingThin", IVORY, 48 * k, 0.75, 0.08)
		K.play({ K.embers(40, 38, 1.5, BITS), K.dust(10, 8), K.glow(GOLD, 28, 0.8) }, pos + up * 5)
	end)
end

return K.Module({
	Windup = { GavelFall = gavelWindup, VerdictSeal = sealWindup, ScalesOfLaw = scalesWindup, IronDock = dockWindup },
	Cast = { GavelFall = gavelCast, VerdictSeal = sealCast, ScalesOfLaw = scalesCast, IronDock = dockCast },
	Fade = { ScalesOfLaw = 0.4 },
	State = sealDue,
	Top = { WaxSeal = 5, JudgeScale = 6.8, IronDock = 6.4 },
	Looks = {
		WaxSeal = K.stand("JudSeal", {
			k = 0.8,
			every = 2.2,
			motion = function(u)
				return { y = 0.3 + 0.12 * math.sin(tau * u), lean = -0.35 }
			end,
			more = function(s, foot)
				local sparks = s:orbit("JudSpark", 4)
				return function(t, pulse)
					local time = if still() then 0 else t
					sparks(CFrame.new(foot + up * 2.6), 3 * pulse, time * 1.4, { s = 0.75, yaw = time * 2 }, t * 3)
				end
			end,
		}),
		JudgeScale = function(s)
			local post, arm = s:prop("JudPost"), s:prop("JudArm")
			local pans, ring = { s:prop("JudPan"), s:prop("JudPan") }, s:prop("JudRing")
			local at = K.view(s.foot)
			s:emit({ K.motes(BITS, 14, 1) }, s.foot + up * 6)
			return function(t, pulse)
				local time = if still() then 0 else t
				local size = 0.62 * math.max(back(math.min(t / 0.35, 1)), 0.01)
				local pose =
					{ s = size, sx = pulse, sy = 2 - pulse, sz = pulse, roll = (pulse - 1) * 0.7 * math.sin(t * 70) }
				post(at, pose)
				local pivot = at
					* CFrame.new(0, 14.6 * size * (2 - pulse), 0)
					* CFrame.Angles(0, 0, 0.3 * math.sin(time * 3.2))
				arm(pivot, { s = size })
				for i, put in pans do
					put(K.view((pivot * CFrame.new((2 * i - 3) * 7.2 * size, 0, 0)).Position), { s = size })
				end
				ring(CFrame.new(s.foot + up * 0.15), { s = 0.5 * pulse, yaw = time }, t * 3)
			end
		end,
		IronDock = K.stand("JudDock", {
			k = 0.95,
			every = 2.6,
			motion = function(u)
				return { roll = 0.02 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 10, 1) }, foot + up * 2)
				local ring = s:prop("JudRing")
				return function(t, pulse)
					local time = if still() then 0 else t
					ring(CFrame.new(foot + up * 0.15), { s = 0.5 * pulse, yaw = time * 0.8 }, t * 3)
				end
			end,
		}),
	},
	Shards = {
		WaxSeal = { "JudWax", WHITE, 1 },
		JudgeScale = { { "JudGold", "JudSpark", "JudWood" }, WHITE, 1.2 },
		IronDock = { { "JudGold", "JudWood" }, WHITE, 1.2 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.64, [3] = 0.74 },
	Phase = phaseUp,
	Death = death,
})
