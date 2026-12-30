-- Humbaba, the cedar keeper (RB5, raid "Walls of Uruk", kit CedarKeeper): cedar trunks that break out of the floor, a heart of sap that heals him.
-- Props: tools/dice_props/KEE.py. His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local LEAF, AMBER, PALE = hex("8FD14A"), hex("FFB02E"), hex("F3FFD0")
local K = require(script.Parent.BossFxKit)(
	"CedarKeeperFx",
	{ pale = PALE, main = LEAF, deep = hex("2F6A34"), rock = hex("6B4A33") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local back = Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, PALE }, { 0.4, LEAF }, { 1, hex("2F6A34") } }
local RESIN = { { 0, hex("FFF1CC") }, { 0.4, AMBER }, { 1, hex("A85A0C") } }
local SCRAPS = { "KeeChip", "KeeNeedle", "KeeChip" }

local function strike(target, k)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", LEAF, 14 * k, 0.35)
	K.fling(target + up, SCRAPS, 8, 11, 14, 0.8 * k)
	K.play({ K.embers(14, 22, 1, BITS), K.dust(5, 4) }, target + up * 2)
end

local function splash(target, k)
	K.prop(
		K.view(target),
		"KeeBurst",
		Motion.keys({
			{ 0, { s = 0.3 * k } },
			{ 0.16, { s = 0.95 * k }, "back" },
			{ 0.65, { s = 0.9 * k } },
			{ 1, { s = 0.7 * k, y = -4 }, "in" },
		}, 0.02, 0.92),
		0.9
	)
end

-- Sprigs that circle up round him while he gathers.
local function gather(s, key, count)
	local bits = s:orbit(key, count)
	return function(pos, k, u, time, shown)
		bits(
			CFrame.new(pos + up * (2 + 8 * u) * k),
			(9 - 2.4 * u) * k,
			2 * time,
			{ s = k, yaw = time * 3, roll = time * 2 },
			u * 4 * (shown or 1)
		)
	end
end

-- 1. Cedar Fist, his cut: his arm falls like a tree, and trunks break out of the floor along a row of dice ------------------------------------------------

local function fistWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, ring, sprigs = K.tall(rig), s:prop("KeeRing"), gather(s, "KeeNeedle", 8)
		s:emit({ K.motes(BITS, 18, 1) }, floor(info.Position) + up * 6)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			ring(CFrame.new(pos + up * 0.1), { s = (0.5 + 0.45 * snap(u)) * k, yaw = time * 1.6 }, u * 5)
			sprigs(pos, k, u, time)
		end
	end)
end

local function fistCast(info, rig)
	local k = K.tall(rig)
	local pos = floor(info.Position)
	K.crater(pos, 26 * k, 8, AMBER, 1.4)
	scene(1.3, function(s) -- roots break out round his fist
		local roots = s:prop("KeeRoots")
		return function(t, u)
			local gone = snap((u - 0.65) / 0.35)
			roots(
				CFrame.new(pos + up * (-3 * (1 - back(math.min(t / 0.16, 1))) - 4 * gone) * k),
				{ s = (0.45 + 0.25 * snap(t / 0.2)) * k },
				1
			)
		end
	end)
	K.wave(pos, "RingThick", LEAF, 34 * k, 0.45)
	for i, cell in (info.Info or {}).Cells or {} do
		local target, wait = K.cell(info, cell), 0.08 * (i - 1)
		local side = if i % 2 == 0 then 1 else -1
		scene(wait + 1.25, function(s)
			local put = s:prop("KeeStake")
			return function(t)
				local u = t - wait
				local risen, gone = back(math.clamp(u / 0.14, 0, 1)), snap((u - 0.8) / 0.45)
				put(K.view(target - Vector3.zAxis * 2.9 + up * (-12 * (1 - risen) - 13 * gone)), {
					s = 0.92,
					roll = 0.07 * side + (if still() then 0 else 0.03 * math.sin(u * 40) * (1 - snap(u / 0.4))),
				}, if u < 0 then 0 else 1)
			end
		end)
		K.later(wait + 0.06, function()
			strike(target, 1.1)
			splash(target, 0.95)
			K.crater(target, 13, 3, LEAF, 1.1)
		end)
	end
end

-- 2. Sap Heart: he tears his bark open; the sap runs together into a heart that feeds him until somebody breaks it ---------------------------------------------

local function heartWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, drops, ring = K.tall(rig), s:orbit("KeeSap", 7), s:prop("KeeRing")
		s:emit({ K.motes(RESIN, 26, 1.1) }, floor(info.Position) + up * 7)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			drops(
				CFrame.new(pos + up * (6.5 + math.sin(time * 5)) * k),
				(9 - 5 * snap(u)) * k,
				time * 3.4,
				{ s = (0.5 + 0.7 * u) * k, y = 0.8 * math.sin(time * 6) },
				u * 5
			)
			ring(CFrame.new(pos + up * 0.1), { s = 1.05 * k, yaw = -time * 1.2 }, u * 5)
		end
	end)
end

local function heartCast(info, rig)
	local pos, k = floor(info.Position), K.tall(rig)
	K.wave(pos, "RingThick", AMBER, 36 * k, 0.5)
	K.fling(pos + up * 7, { "KeeSap", "KeeChip" }, 14, 12, 15, k)
	K.play({ K.embers(28, 30, 1.3, RESIN), K.glow(AMBER, 24, 0.6) }, pos + up * 7)
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Roots with lights on their knots run round his feet, leaves drift round him; at the third phase a crown of boughs grows out of his back.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(if phase >= 2 then RESIN else BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local ring, sprigs = s:prop("KeeRing"), s:orbit("KeeNeedle", 4)
		local drops = if phase == 2 then s:orbit("KeeSap", 5) else nil
		local boughs = if phase >= 3 then s:prop("KeeBoughs") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			local grown = math.max(back(math.min(t / 0.5, 1)), 0.01)
			ring(CFrame.new(pos + up * 0.1), { s = 0.86 * k * grown, yaw = time * 0.2 }, 1)
			sprigs(
				CFrame.new(pos + up * (4.6 + 0.5 * math.sin(time * 1.4)) * k),
				8.4 * k,
				time * 0.7,
				{ s = 0.7 * k, y = 0.9 * math.sin(time * 2), yaw = time, roll = 0.5 * math.sin(time * 1.6) },
				t * 3
			)
			if drops then
				drops(CFrame.new(pos + up * 8.6 * k), 7.2 * k, -time * 0.9, { s = 0.8 * k * grown }, t * 3)
			end
			if boughs then
				boughs(
					K.view(pos - Vector3.zAxis * 1.8 * k),
					{ s = 0.92 * k * grown, sx = 1 + 0.02 * math.sin(time * 1.7), roll = 0.025 * math.sin(time * 1.1) },
					1
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(3, function(s) -- a hollow tree stands up out of the floor, light inside, and he steps out of it
		local tree = s:prop("KeeHollow")
		return function(t)
			local risen, gone = back(math.clamp(t / 0.45, 0, 1)), snap((t - 2.4) / 0.6)
			tree(
				K.view(pos + (up * (-19 * (1 - risen) - 20 * gone) - Vector3.zAxis * 3.2) * k),
				{ s = 1.02 * k, roll = 0.02 * math.sin(t * 30) * math.max(0, 1 - t / 0.7) },
				1
			)
		end
	end, true)
	K.play({ K.glow(AMBER, 30, 1.2) }, pos + up * 6)
	after(1.3, function()
		K.crater(pos, 24 * k, 8, LEAF, 1.8)
		K.fling(pos + up * 7, SCRAPS, 24, 17, 17, 1.1 * k)
		K.play({ K.embers(34, 34, 1.4, BITS), K.glow(LEAF, 28, 0.7), K.dust(11, 8) }, pos + up * 6)
		K.wave(pos, "RingThick", LEAF, 42 * k, 0.6)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.8, function(s) -- roots break out all round him with light in the middle; at the third his crown shoots up
		local roots, drops = s:prop("KeeRoots"), s:orbit("KeeSap", 9)
		return function(t, u)
			local time = if still() then 0 else t
			roots(
				CFrame.new(pos + up * (-4 * (1 - back(math.min(t / 0.3, 1))) - 5 * snap((u - 0.7) / 0.3)) * k),
				{ s = (0.5 + (if phase >= 3 then 0.6 else 0.45) * snap(t / 0.4)) * k, yaw = 0.2 },
				1
			)
			drops(
				CFrame.new(pos + up * (1 + 13 * u) * k),
				(5 + 6 * snap(u * 1.5)) * k,
				time * 3,
				{ s = 1.2 * k * (1 - u) },
				1
			)
		end
	end, true)
	K.crater(pos, 22 * k, 7, AMBER, 1.5)
	K.fling(pos + up * 5, { "KeeChip", "KeeSap", "KeeNeedle" }, 20, 17, 17, k)
	K.wave(pos, "RingThick", AMBER, 40 * k, 0.6)
	K.play({ K.embers(34, 36, 1.4, RESIN), K.glow(AMBER, 24, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(LEAF, 16, 0.6), K.embers(16, 22, 1.1, BITS) }, pos + up * 7)
	scene(3, function(s) -- his leaves fall; he is a heap of logs, his mask in front of it, one golden sprout beside it
		local groups, pile = { s:orbit("KeeNeedle", 7), s:orbit("KeeNeedle", 6) }, s:prop("KeePile")
		return function(t, u)
			for i, put in groups do
				local rise = (u * 1.4 + i * 0.31) % 1
				put(
					CFrame.new(pos + up * (12 - 11 * rise) * k),
					(5 + 4 * rise) * k,
					t * (1.1 + 0.4 * i),
					{ s = 0.9 * k, pitch = t * (1 + i), yaw = t * 2 },
					math.min(t * 3, (1 - u) * 4)
				)
			end
			local over = back(math.clamp((t - 1.5) / 0.35, 0, 1))
			pile(
				K.view(pos + (up * -6 * (1 - over) + Vector3.zAxis * 1.5) * k),
				{ s = 1.1 * k },
				(t - 1.48) * 8 * math.min((3 - t) * 4, 1)
			)
		end
	end, true)
	after(1.55, function()
		K.crater(pos, 20 * k, 7, LEAF, 1.8)
		K.fling(pos + up * 5, { "KeeChip", "KeeNeedle", "KeeSap" }, 28, 15, 19, 1.2 * k, nil, 1.6)
		K.wave(pos, "RingThick", LEAF, 40 * k, 0.6)
		K.play({ K.embers(40, 36, 1.5, BITS), K.dust(12, 9), K.glow(PALE, 26, 0.8) }, pos + up * 5)
	end)
end

return K.Module({
	Windup = { CedarFist = fistWindup, SapHeart = heartWindup },
	Cast = { CedarFist = fistCast, SapHeart = heartCast },
	Top = { SapHeart = 7.4 },
	Looks = {
		SapHeart = K.stand("KeeHeart", {
			k = 0.92,
			every = 0.9,
			motion = function(u) -- it beats
				return { s = 1 + 0.07 * math.max(0, math.sin(tau * u)) ^ 3 }
			end,
			more = function(s, foot)
				s:emit({ K.motes(RESIN, 16, 1) }, foot + up * 5)
				local sap = s:stream("KeeSap", 5)
				return function(t)
					local boss = K.enemy(s.boss)
					if boss then
						sap(foot + up * 6, boss.part.Position, 6, t, 0.9, t * 2)
					end
				end
			end,
		}),
	},
	Shards = { SapHeart = { { "KeeSap", "KeeChip", "KeeNeedle" }, WHITE, 1.2 } },
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.68, [3] = 0.68 },
	Phase = phaseUp,
	Death = death,
})
