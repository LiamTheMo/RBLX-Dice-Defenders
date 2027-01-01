-- Scorpion Guard (RB6, raid "Walls of Uruk", kit ScorpionGuard): two stingers out of the sky, sacs of venom that burst on dice. Props: tools/dice_props/STG.py.
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)
local RigJoint = require(Effects.Parent.RigJoint)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local VENOM, BRONZE, PALE = hex("FFE23A"), hex("F2BE62"), hex("FFFBD2")
local K = require(script.Parent.BossFxKit)(
	"ScorpionGuardFx",
	{ pale = PALE, main = VENOM, deep = hex("A8780C"), rock = hex("A08050") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local back = Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, PALE }, { 0.4, VENOM }, { 1, hex("A8780C") } }
local SCRAPS = { "StgShell", "StgScrap", "StgDrop" }

local function strike(target, k)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", VENOM, 14 * k, 0.35)
	K.fling(target + up, SCRAPS, 7, 11, 14, 0.7 * k)
	K.play({ K.embers(14, 22, 1, BITS), K.dust(4, 3) }, target + up * 2)
end

local function splash(target, k)
	K.prop(
		K.view(target),
		"StgBurst",
		Motion.keys({
			{ 0, { s = 0.3 * k } },
			{ 0.16, { s = 0.95 * k }, "back" },
			{ 0.6, { s = 0.9 * k } },
			{ 1, { s = 0.75 * k, y = -4 }, "in" },
		}, 0.02, 0.92),
		0.85
	)
end

local function sting(rig)
	return RigJoint.Position(rig, "Tail5") or RigJoint.Position(rig, "Head") or rig.model:GetPivot().Position + up * 9
end

-- 1. Twin Sting, his cut: he strikes over his own head, and two stingers come down on every die of a column -------------------------------------------------

local function stingWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, ring, drops = K.tall(rig), s:prop("StgSwirl"), s:orbit("StgDrop", 6)
		s:emit({ K.motes(BITS, 16, 1) }, floor(info.Position) + up * 6)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			ring(CFrame.new(pos), { s = 0.95 * k, sy = 0.15 + 0.5 * snap(u), yaw = -time * 5 }, u * 5)
			drops(
				CFrame.new(sting(rig)),
				(4.4 - 2.6 * u) * k,
				time * 5,
				{ s = 0.75 * k * math.max(snap(u * 2), 0.01), pitch = time * 3 },
				u * 5
			)
		end
	end)
end

local function stingCast(info, rig)
	local FALL = 0.09
	K.wave(floor(info.Position), "RingThick", VENOM, 30 * K.tall(rig), 0.45)
	for i, cell in (info.Info or {}).Cells or {} do
		local at, wait = K.cell(info, cell), 0.09 * (i - 1)
		local top = at + up * K.DIE_TOP
		scene(wait + 0.85, function(s)
			local pair = { s:prop("StgTail"), s:prop("StgTail") }
			return function(t)
				for j, put in pair do
					local side = 2 * j - 3
					local u = t - wait - 0.07 * (j - 1)
					local fall, gone = math.clamp(u / FALL, 0, 1), snap((u - 0.36) / 0.36)
					put(
						K.view(top + Vector3.xAxis * side * 1.05 + up * (22 * (1 - fall ^ 2) + 20 * gone)),
						{ s = 0.62, roll = 0.2 * side, lean = 0.12 * (1 - fall) },
						if u < 0 then 0 else (1 - gone) * 5
					)
				end
			end
		end)
		K.later(wait + FALL, function()
			strike(at, 1.1)
			splash(at, 0.9)
			K.crater(at, 12, 3, VENOM, 1)
		end)
	end
end

-- 2. Venom Sac: his tail flicks sacs onto dice; whoever does not pop one in time sees it burst ----------------------------------------------------------------

local function sacWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, sac, ring = K.tall(rig), s:prop("StgSac"), s:prop("StgRing")
		s:emit({ K.motes(BITS, 18, 1) }, floor(info.Position) + up * 6)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			sac(
				K.view(sting(rig) - up * 1.4 * k),
				{ s = 0.75 * k * math.max(snap(u), 0.01) * (1 + 0.08 * math.sin(time * 18)), yaw = time * 2 },
				u * 6
			)
			ring(CFrame.new(pos + up * 0.1), { s = 1.05 * k, yaw = -time * 3 }, u * 5)
		end
	end)
end

local function sacCast(info, rig)
	local data = info.Info or {}
	local from = sting(rig)
	K.play({ K.embers(16, 24, 1, BITS), K.glow(VENOM, 14) }, from)
	for i, cell in data.Cells or {} do
		local foot, FLIGHT = K.cell(info, cell), 0.26 + 0.05 * i
		local top = foot + up * K.DIE_TOP
		scene(FLIGHT, function(s)
			local sac, tail = s:prop("StgSac"), s:ribbon("SoftGlow", VENOM)
			return function(t, u)
				local at = from:Lerp(top, u) + up * 26 * u * (1 - u)
				sac(CFrame.new(at), { s = 0.7, pitch = t * 9 }, 1)
				tail(from:Lerp(at, 0.55), at, 0.2, 0.3, 2.4, 0.8)
			end
		end)
		K.held(data.Seconds or 6, FLIGHT, cell, data.ObjectId, function(s)
			local pool, drops = s:prop("StgPool"), { s:prop("StgDrop"), s:prop("StgDrop"), s:prop("StgDrop") }
			return function(t, grown, left)
				pool(CFrame.new(foot + up * 0.05), { s = 0.95 * math.max(back(grown) * left, 0.01) }, grown * 4)
				for j, put in drops do -- it drips down the die, faster and faster
					local fall = ((if still() then 0 else t * (0.7 + 0.14 * t)) + j / 3) % 1
					local a = tau * j / 3 + 0.6
					put(
						CFrame.new(
							foot + Vector3.new(math.cos(a) * 2.5, (K.DIE_TOP + 1) * (1 - fall ^ 2), math.sin(a) * 2.5)
						),
						{ s = 0.5 },
						math.min(6 * fall, 6 * (1 - fall)) * grown * left
					)
				end
			end
		end)
		K.later(FLIGHT, function()
			K.play({ K.embers(12, 18, 0.9, BITS) }, top)
			K.wave(top, "RingThin", VENOM, 11, 0.35)
		end)
	end
end

local function sacDue(record, arena)
	local info = record.Info
	if record.Ability ~= "VenomSac" or info.Op ~= "strike" then
		return
	end
	for _, cell in info.Cells or {} do
		local target = K.cell({ Seat = record.Seat, Arena = arena }, cell)
		K.release(cell)
		strike(target, 1.2)
		splash(target, 1.05)
		K.play({ K.glow(VENOM, 13) }, target + up * K.DIE_TOP)
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Sand drifts round his feet and drops of venom hang round him; a shield of sand from the second phase on, two pillars of it beside him at the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local ring, drops = s:prop("StgRing"), s:orbit("StgDrop", 5)
		local swirl = if phase == 2 then s:prop("StgSwirl") else nil
		local storms = if phase >= 3 then { [1] = s:prop("StgTwister"), [-1] = s:prop("StgTwister") } else {}
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			local grown = math.max(back(math.min(t / 0.5, 1)), 0.01)
			ring(CFrame.new(pos + up * 0.05), { s = 0.95 * k * grown, yaw = -time * 0.9 }, 1)
			drops(
				CFrame.new(pos + up * (7 + 0.5 * math.sin(time * 1.4)) * k),
				7.8 * k,
				time * 0.7,
				{ s = 0.7 * k * grown, y = 0.8 * math.sin(time * 2.2) },
				t * 3
			)
			if swirl then
				swirl(CFrame.new(pos), { s = 0.95 * k * grown, sy = 0.7, yaw = -time * 1.7 }, t * 3)
			end
			for side, storm in storms do
				storm(CFrame.new(pos + Vector3.new(side * 11, 0, -2 + math.sin(time * 1.1 + side)) * k), {
					s = 0.9 * k * grown,
					yaw = -time * 5,
					roll = 0.07 * math.sin(time * 1.9 + side),
				}, 1)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(2.4, function(s) -- plates of hard sand stand up as he breaks through
		local slabs, swirl = s:prop("StgSlabs"), s:prop("StgSwirl")
		return function(t, u)
			local out = back(math.clamp((t - 0.8) / 0.25, 0, 1))
			slabs(
				CFrame.new(pos + up * (-2.2 * (1 - out) - 7 * snap((u - 0.75) / 0.25)) * k),
				{ s = (0.62 + 0.38 * out) * k, sy = 0.35 + 0.65 * out },
				math.min(t * 5, 1)
			)
			swirl( -- before that the ground turns
				CFrame.new(pos),
				{ s = 0.9 * k, sy = 0.25 + 0.5 * snap(t / 0.9), yaw = -t * 7 },
				math.min(t * 4, (1.15 - t) * 5)
			)
		end
	end, true)
	after(0.98, function()
		K.crater(pos, 22 * k, 5, BRONZE, 1.7)
		K.fling(pos + up, { "StgScrap", "StgShell", "StgScrap" }, 18, 16, 16, k)
		K.wave(pos, "RingThick", BRONZE, 38 * k, 0.55)
		K.play({ K.embers(28, 32, 1.3, BITS), K.glow(BRONZE, 24, 0.6), K.dust(12, 10) }, pos + up * 4)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.7, function(s) -- his claws strike together and venom flies; at the third the sand stands up round him
		local clash, drops = s:prop("StgClash"), s:orbit("StgDrop", 9)
		local swirl = if phase >= 3 then s:prop("StgSwirl") else nil
		return function(t, u)
			clash(
				K.view(pos + (up * 5.6 + Vector3.zAxis * 3.4) * k),
				{ s = (0.25 + 1.05 * snap(t / 0.4)) * k, roll = 0.25 * u },
				(0.75 - t) * 4
			)
			drops(
				CFrame.new(pos + up * (1 + 13 * u) * k),
				(5 + 6 * snap(u * 1.5)) * k,
				t * 3,
				{ s = 1.1 * k * (1 - u) },
				1
			)
			if swirl then
				swirl(CFrame.new(pos), { s = (0.7 + 0.8 * u) * k, sy = 1 + 0.4 * u, yaw = -t * 8 }, (1 - u) * 4)
			end
		end
	end, true)
	K.crater(pos, 20 * k, 5, VENOM, 1.5)
	K.fling(pos + up * 5, SCRAPS, 18, 17, 17, k)
	K.wave(pos, "RingThick", VENOM, 38 * k, 0.6)
	K.play({ K.embers(34, 36, 1.4, BITS), K.glow(VENOM, 24, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(VENOM, 16, 0.6), K.embers(16, 22, 1.1, BITS) }, pos + up * 7)
	scene(3, function(s) -- plates fall off him and the sand closes over him
		local plates, mound, swirl = s:orbit("StgShell", 8), s:prop("StgMound"), s:prop("StgSwirl")
		return function(t, u)
			local fall = (u * 1.5 + 0.4) % 1
			plates(
				CFrame.new(pos + up * (10 * (1 - fall ^ 2)) * k),
				(4 + 4 * fall) * k,
				t * 1.2,
				{ s = k, pitch = t * 4, yaw = t * 2 },
				math.min(t * 3, (1 - u) * 4)
			)
			local over = snap((t - 0.7) / 1)
			mound(
				CFrame.new(pos - up * 5 * k * (1 - over)),
				{ s = (0.9 + 0.2 * over) * k, sy = 0.4 + 0.75 * over },
				(t - 0.65) * 6 * math.min((3 - t) * 4, 1)
			)
			swirl(
				CFrame.new(pos),
				{ s = 1.05 * k, sy = 0.6 * (1 - over) + 0.06, yaw = -t * 6 },
				math.min(t * 3, (1.9 - t) * 3)
			)
		end
	end, true)
	after(1.6, function()
		K.crater(pos, 20 * k, 6, VENOM, 1.8)
		K.fling(pos + up * 5, SCRAPS, 28, 15, 19, 1.2 * k, nil, 1.6)
		K.wave(pos, "RingThick", BRONZE, 40 * k, 0.6)
		K.play({ K.embers(40, 36, 1.5, BITS), K.dust(12, 10), K.glow(PALE, 26, 0.8) }, pos + up * 5)
	end)
end

return K.Module({
	Windup = { TwinSting = stingWindup, VenomSac = sacWindup },
	Cast = { TwinSting = stingCast, VenomSac = sacCast },
	State = sacDue,
	Top = { VenomSac = 4.6 },
	Looks = {
		VenomSac = K.stand("StgSac", {
			k = 0.95,
			every = 0.7,
			motion = function(u) -- it swells and shrinks
				local swell = 0.06 * math.sin(tau * u)
				return { sx = 1 + swell, sz = 1 + swell, sy = 1 - swell }
			end,
		}),
	},
	Shards = { VenomSac = { { "StgDrop", "StgDrop" }, WHITE, 1 } },
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.62, [3] = 0.62 },
	Phase = phaseUp,
	Death = death,
})
