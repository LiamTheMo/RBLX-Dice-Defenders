-- Storm Sovereign (RB4, raid "The Culling", kit StormSovereign): bolts out of the sky, charges on dice, a wolf of thunder, a planted staff. Props: tools/dice_props/STO.py.
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local CYAN, GOLD, PALE = hex("40E4F5"), hex("FFC24A"), hex("E2FDFF")
local K = require(script.Parent.BossFxKit)(
	"StormSovereignFx",
	{ pale = PALE, main = CYAN, deep = hex("1876A8"), rock = hex("38404C") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local back = Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, PALE }, { 0.4, CYAN }, { 1, hex("1876A8") } }
local SHARDS = { "StoShard", "StoShardGold", "StoShard" }

local function strike(target, k)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", CYAN, 14 * k, 0.35)
	K.fling(target + up, SHARDS, 7, 11, 14, 0.7 * k)
	K.play({ K.embers(14, 24, 1, BITS), K.dust(4, 3) }, target + up * 2)
end

local function splash(target, k)
	K.prop(
		K.view(target),
		"StoBurst",
		Motion.keys({
			{ 0, { s = 0.3 * k } },
			{ 0.16, { s = 0.95 * k }, "back" },
			{ 0.65, { s = 0.9 * k } },
			{ 1, { s = 0.7 * k, y = -4 }, "in" },
		}, 0.02, 0.92),
		0.9
	)
end

-- One bolt out of the sky: it drops in a blink, flickers and thins out.
local function bolt(at, k, wait, real)
	scene((wait or 0) + 0.55, function(s)
		local put = s:prop("StoBolt")
		return function(t)
			local u = t - (wait or 0)
			local fall, thin = math.clamp(u / 0.07, 0, 1), snap((u - 0.2) / 0.35)
			local flip = if still() or u // 0.07 % 2 == 0 then 0 else math.pi -- it jumps to its mirror image
			put(
				CFrame.new(at + up * 30 * (1 - fall)) * CFrame.Angles(0, flip, 0),
				{ s = k, sx = 1.25 * (1 - 0.8 * thin), sz = 1.25 * (1 - 0.8 * thin) },
				if u < 0 then 0 else (1 - thin) * 3
			)
		end
	end, real)
end

-- Small bolts that jump round him while he charges; they change place several times a second.
local function crackle(s, count)
	local zigs = {}
	for i = 1, count do
		zigs[i] = s:prop(if i % 3 == 0 then "StoZigGold" else "StoZig")
	end
	return function(pos, k, u, time, shown)
		for i, put in zigs do
			local beat = time * 7 + i * 0.37
			local jump = beat // 1
			local a = tau * i / count + jump * 1.9
			put(
				CFrame.new(pos + Vector3.new(math.cos(a) * 7.5, 3 + (jump * 2.7 + i * 1.7) % 8, math.sin(a) * 6) * k)
					* CFrame.Angles(0, -a, 0.6 * math.sin(jump + i)),
				{ s = (0.6 + 0.5 * u) * k },
				(1 - beat % 1) * 3 * u * (shown or 1)
			)
		end
	end
end

-- 1. Sky Spear, his cut: the staff calls it down on a column (or a cross) of dice ----------------------------------------------------------------------------------

local function spearWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, orb, ring, sparks = K.tall(rig), s:prop("StoOrb"), s:prop("StoRing"), crackle(s, 8)
		s:emit({ K.motes(BITS, 18, 1) }, floor(info.Position) + up * 8)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			orb(
				CFrame.new(pos + up * (12.5 + 2.5 * u) * k),
				{ s = (0.3 + 1.1 * snap(u)) * k, yaw = time * 5, pitch = time * 3 },
				u * 6
			)
			ring(CFrame.new(pos + up * 0.2), { s = (0.5 + 0.4 * u) * k, yaw = time * 2 }, u * 4)
			sparks(pos, k, u, time)
		end
	end)
end

local function spearCast(info)
	local hit = {}
	for _, also in K.each("SkySpear", info.Info or {}) do
		for i, cell in also.Op == "Slash" and also.Cells or {} do
			if not hit[cell] then
				hit[cell] = true
				local target, wait = K.cell(info, cell), 0.06 * (i - 1)
				bolt(target, 0.92, wait)
				K.later(wait + 0.07, function()
					strike(target, 1.2)
					splash(target, 1)
					K.play({ K.glow(CYAN, 15) }, target + up * K.DIE_TOP)
				end)
				if i % 2 == 1 then
					K.later(wait + 0.07, function()
						K.crater(target, 13, 3, CYAN, 1.1)
					end)
				end
			end
		end
	end
end

-- 2. Charge Marks: he blows charges off his palm; each hangs over a die and calls a bolt when its time runs out -----------------------------------------------

local function chargeWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, orbs, sparks = K.tall(rig), s:orbit("StoOrb", 3), crackle(s, 6)
		s:emit({ K.motes(BITS, 16, 1) }, floor(info.Position) + up * 6)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			orbs(
				CFrame.new(K.hand(rig, "L") + up * 1.5 * k),
				(4.4 - 1.4 * u) * k,
				time * 4,
				{ s = 0.62 * k * math.max(snap(u * 2), 0.01), pitch = time * 4 },
				u * 5
			)
			sparks(pos, k, u, time)
		end
	end)
end

local function chargeCast(info, rig)
	local data = info.Info or {}
	local from = K.hand(rig, "L")
	K.wave(floor(info.Position), "RingThick", CYAN, 26 * K.tall(rig), 0.45)
	for i, cell in data.Cells or {} do
		local top, FLIGHT = K.cell(info, cell) + up * (K.DIE_TOP + 2.6), 0.24 + 0.06 * i
		scene(FLIGHT, function(s)
			local orb, tail = s:prop("StoOrb"), s:ribbon("SoftGlow", CYAN)
			return function(t, u)
				local at = from:Lerp(top, u) + up * 16 * u * (1 - u)
				orb(CFrame.new(at), { s = 0.8, yaw = t * 12 }, 1)
				tail(from:Lerp(at, 0.55), at, 0.2, 0.3, 2, 0.9)
			end
		end)
		K.held(data.Seconds or 6, FLIGHT, cell, data.ObjectId, function(s)
			local zigs = { s:prop("StoZig"), s:prop("StoZigGold"), s:prop("StoZig") }
			return function(t, grown, left)
				for j, put in zigs do -- it bites the die, more often the closer the bolt is
					local beat = (if still() then 0 else t * (2.4 + 0.5 * t)) + j / 3
					local a = tau * j / 3 + beat // 1 * 2.1
					put(
						CFrame.new(top + Vector3.new(math.cos(a) * 2.5, -2, math.sin(a) * 2.5))
							* CFrame.Angles(0, -a, 0.5),
						{ s = 0.62 },
						(1 - beat % 1) * 3 * grown * left
					)
				end
			end
		end)
		K.later(FLIGHT, function()
			K.play({ K.embers(12, 18, 0.9, BITS), K.glow(CYAN, 8) }, top)
			K.wave(top, "RingThin", CYAN, 11, 0.35)
		end)
	end
end

local function chargeDue(record, arena)
	local info = record.Info
	if record.Ability ~= "ChargeMarks" or info.Op ~= "strike" then
		return
	end
	for _, cell in info.Cells or {} do
		local target = K.cell({ Seat = record.Seat, Arena = arena }, cell)
		K.release(cell)
		bolt(target, 0.8)
		strike(target, 1.1)
		splash(target, 0.9)
		K.play({ K.glow(CYAN, 13) }, target + up * K.DIE_TOP)
	end
end

-- 3. Thunder Beast: a wolf's head grows out of the storm behind him for three seconds; the beast runs down a row -------------------------------------------------

local function beastWindup(info, _, rig, seconds)
	return scene(seconds + 0.3, function(s)
		local k, head, disc, ring = K.tall(rig), s:prop("StoHead"), s:prop("StoDisc"), s:prop("StoRing")
		local orbs, sparks = s:orbit("StoOrb", 5), crackle(s, 12)
		s:emit({ K.motes(BITS, 28, 1.1) }, floor(info.Position) + up)
		return function(t)
			local u, time = math.min(t / seconds, 1), if still() then 0 else t
			local pos, gone = floor(info.Position), math.clamp((t - seconds) / 0.3, 0, 1)
			local shiver = 0.05 * math.sin(time * 38) * u
			head(
				K.view(pos + (up * (9 + 4 * snap(u)) - Vector3.zAxis * 4) * k),
				{ s = (0.4 + 1.5 * snap(u)) * k * (1 + 0.3 * gone), roll = shiver, pitch = 0.1 * math.sin(time * 5) },
				math.min(u * 6, (1 - gone) * 2)
			)
			disc(
				CFrame.new(pos + up * 17 * k),
				{ s = (0.3 + 0.6 * snap(u)) * k, yaw = time * (1.5 + 3 * u) },
				(u - 0.1) * 4 * (1 - gone)
			)
			ring(CFrame.new(pos + up * 0.2), { s = (0.7 + 0.5 * u) * k, yaw = -time * 2.4 }, u * 4 * (1 - gone))
			local fall = time * 0.9 % 1 -- charges are drawn into its jaws
			orbs(
				CFrame.new(pos + up * 10 * k),
				10 * (1 - fall) * k,
				time * 2.6,
				{ s = 0.6 * k, yaw = time * 4 },
				math.sin(math.pi * fall) * 2 * u * (1 - gone)
			)
			sparks(pos, k, u, time, 1 - gone)
		end
	end)
end

local function beastCast(info, rig)
	local pos, k = floor(info.Position), K.tall(rig)
	K.wave(pos, "RingThick", CYAN, 44 * k, 0.5)
	K.wave(pos, "RingThin", GOLD, 58 * k, 0.7, 0.08)
	K.play({ K.embers(34, 36, 1.5, BITS), K.glow(CYAN, 30, 0.6), K.dust(10, 7) }, pos + up * 8)
	for _, also in K.each("ThunderBeast", info.Info or {}) do
		if also.Op == "Slash" then
			K.sweep(info, also.Cells or {}, 0.62, function(s)
				local wolf, sparks = s:prop("StoWolf"), crackle(s, 6)
				local tails = { s:ribbon("SoftGlow", CYAN), s:ribbon("SoftGlow", CYAN) }
				return function(frame, t, shown)
					local gallop = if still() then 0 else math.sin(t * 26)
					wolf(
						frame * CFrame.new(0, 2.2 + 1.3 * math.abs(gallop), 0),
						{ s = 1.15, pitch = 0.14 * gallop },
						shown
					)
					for i, put in tails do
						local y = 2 + 5 * i
						put(
							(frame * CFrame.new(0, y, 24)).Position,
							(frame * CFrame.new(0, y, 3)).Position,
							0,
							0.4,
							4,
							shown
						)
					end
					sparks(frame.Position + up * 2, 0.8, 1, t, shown)
				end
			end, function(target, wait)
				K.later(wait, function()
					strike(target, 1.2)
					splash(target, 1)
					K.crater(target, 13, 3, CYAN, 1.1)
				end)
			end)
		else
			for i, cell in also.Cells or {} do
				local target = K.cell(info, cell)
				bolt(target, 0.7, 0.3 + 0.1 * i)
				K.later(0.37 + 0.1 * i, function()
					strike(target, 0.9)
				end)
			end
		end
	end
end

-- 4. Storm Anchor: he leaps and drives the staff into the floor; arcs run from there to dice and hold them --------------------------------------------------------

local function anchorWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, disc, ring, sparks = K.tall(rig), s:prop("StoDisc"), s:prop("StoRing"), crackle(s, 10)
		s:emit({ K.motes(BITS, 20, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			disc(CFrame.new(pos + up * (18 - 2 * u) * k), { s = (0.25 + 0.55 * snap(u)) * k, yaw = time * 4 }, u * 4)
			ring(CFrame.new(pos + up * 0.2), { s = (1.1 - 0.4 * u) * k, yaw = -time * 3 }, u * 4)
			sparks(pos, k, u, time)
		end
	end)
end

local function anchorCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos, seconds = floor(info.Position), data.Seconds or 10
	K.crater(pos, 24 * k, 7, CYAN, 1.6)
	K.wave(pos, "RingThick", CYAN, 38 * k, 0.5)
	K.play({ K.embers(28, 32, 1.3, BITS), K.glow(CYAN, 24, 0.6) }, pos + up * 3)
	bolt(pos, k)
	for _, also in K.each("StormAnchor", data) do
		local silenced = also.Op == "Silence"
		for i, cell in also.Cells or {} do
			local foot = K.cell(info, cell)
			local wait = 0.08 + 0.05 * i + (if silenced then 0.3 else 0)
			K.held(also.Seconds or seconds, wait, cell, data.ObjectId, function(s)
				local ring, zigs = s:prop("StoRing"), { s:prop("StoZig"), s:prop("StoZig") }
				local orb = if silenced then s:prop("StoOrb") else nil
				return function(t, grown, left)
					local time = if still() then 0 else t
					ring(
						CFrame.new(foot + up * 0.15),
						{ s = 0.44 * math.max(back(grown) * left, 0.01), yaw = time * 2.4 + i },
						grown * 4
					)
					for j, put in zigs do
						local beat = time * 3.1 + j * 0.5 + i * 0.23
						local a = tau * j / 2 + beat // 1 * 2.3
						put(
							CFrame.new(foot + Vector3.new(math.cos(a) * 3.3, 3, math.sin(a) * 3.3))
								* CFrame.Angles(0, -a, 0.3),
							{ s = 0.75 },
							(1 - beat % 1) * 3 * grown * left
						)
					end
					if orb then
						orb(
							CFrame.new(foot + up * (K.DIE_TOP + 1.8 + 0.25 * math.sin(time * 3))),
							{ s = 0.6 * math.max(back(grown) * left, 0.01), yaw = time * 3 },
							grown * 4
						)
					end
				end
			end)
			K.later(wait, function()
				strike(foot, 0.8)
			end)
		end
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Jagged arcs run round his feet; charges circle him from the second phase on, the storm disc hangs over him in the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local ring, shards, sparks = s:prop("StoRing"), s:orbit("StoShard", 3 + phase), crackle(s, 1 + 2 * phase)
		local orbs = if phase >= 2 then s:orbit("StoOrb", 3) else nil
		local disc = if phase == 3 then s:prop("StoDisc") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			local grown = math.max(back(math.min(t / 0.5, 1)), 0.01)
			ring(CFrame.new(pos + up * 0.2), { s = 0.88 * k * grown, yaw = time * 1.8 }, 1)
			shards(
				CFrame.new(pos + up * (5.4 + 0.5 * math.sin(time * 1.4)) * k),
				7.4 * k,
				time * 0.9,
				{ s = 0.8 * k, y = 0.8 * math.sin(time * 2.3), yaw = time * 2 },
				t * 3
			)
			sparks(pos, 0.9 * k, 0.5, time * 0.6, math.min(t * 3, 1))
			if orbs then
				orbs(CFrame.new(pos + up * 8 * k), 7.8 * k, -time * 0.8, { s = 0.5 * k * grown, yaw = time * 2 }, t * 3)
			end
			if disc then
				disc(CFrame.new(pos + up * 15.5 * k), { s = 0.52 * k * grown, yaw = -time }, 0.9)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	after(0.17, function() -- he comes down with the bolt
		bolt(pos, 1.15 * k, 0, true)
	end)
	after(0.24, function()
		scene(2, function(s)
			local rubble = s:prop("StoRubble")
			return function(t, u)
				rubble(
					K.view(pos),
					{ s = 1.05 * k * math.max(back(math.min(t / 0.2, 1)), 0.01), y = -5 * k * snap((u - 0.75) / 0.25) },
					1
				)
			end
		end, true)
		K.crater(pos, 26 * k, 8, CYAN, 1.9)
		K.fling(pos + up, { "StoRock", "StoShard", "StoRock" }, 18, 17, 16, 1.1 * k)
		K.play({ K.embers(34, 36, 1.4, BITS), K.glow(CYAN, 30, 0.7), K.dust(11, 8) }, pos + up * 4)
		K.wave(pos, "RingThick", CYAN, 40 * k, 0.55)
		K.wave(pos, "RingThin", GOLD, 52 * k, 0.7, 0.08)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.7, function(s) -- the storm opens over him and strikes in a ring
		local disc, shards = s:prop("StoDisc"), s:orbit("StoShard", 9)
		return function(t, u)
			disc(
				CFrame.new(pos + up * 18 * k),
				{ s = (0.4 + 0.75 * back(math.min(t / 0.35, 1))) * k, yaw = t * 5 },
				(1 - u) * 4
			)
			shards(
				CFrame.new(pos + up * (1 + 13 * u) * k),
				(4 + 7 * snap(u * 1.5)) * k,
				t * 3,
				{ s = 1.4 * k * (1 - u), yaw = t * 4 },
				1
			)
		end
	end, true)
	local count = 4 + 2 * (phase - 1)
	for i = 1, count do
		local a = tau * i / count
		local at = pos + Vector3.new(math.cos(a), 0, math.sin(a) * 0.8) * 10 * k
		bolt(at, 0.55 * k, 0.07 * i, true)
		after(0.07 * i + 0.07, function()
			K.play({ K.embers(10, 20, 1, BITS), K.glow(CYAN, 9) }, at + up)
			K.wave(at, "RingThin", CYAN, 11, 0.35)
		end)
	end
	K.crater(pos, 20 * k, 5, CYAN, 1.5)
	K.fling(pos + up * 5, SHARDS, 18, 17, 17, k)
	K.wave(pos, "RingThick", CYAN, 38 * k, 0.6)
	K.play({ K.embers(34, 36, 1.4, BITS), K.glow(CYAN, 24, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(CYAN, 16, 0.6), K.embers(16, 22, 1.1, BITS) }, pos + up * 7)
	scene(1.9, function(s) -- he breaks into shards that the storm takes back
		local groups = { s:orbit("StoShard", 9), s:orbit("StoShardGold", 6), s:orbit("StoShard", 8) }
		local sparks = crackle(s, 6)
		return function(t, u)
			for i, put in groups do
				local rise = (u * 1.5 + i * 0.31) % 1
				put(
					CFrame.new(pos + up * (1 + 15 * rise) * k),
					(6.5 - 4 * rise) * k,
					t * (2 + 0.6 * i),
					{ s = 1.25 * k, pitch = t * (3 + i), yaw = t * 3 },
					math.min(t * 3, (1 - u) * 4)
				)
			end
			sparks(pos, k, 1 - u, t)
		end
	end, true)
	after(1.45, function()
		bolt(pos, 1.1 * k, 0, true)
		K.crater(pos, 21 * k, 7, CYAN, 1.8)
		K.fling(pos + up * 5, { "StoShard", "StoShardGold", "StoRock" }, 28, 16, 20, 1.2 * k, nil, 1.6)
		K.wave(pos, "RingThick", CYAN, 40 * k, 0.6)
		K.wave(pos, "RingThin", GOLD, 50 * k, 0.75, 0.08)
		K.play({ K.embers(40, 38, 1.5, BITS), K.dust(10, 8), K.glow(CYAN, 30, 0.8) }, pos + up * 5)
	end)
end

return K.Module({
	Windup = {
		SkySpear = spearWindup,
		ChargeMarks = chargeWindup,
		ThunderBeast = beastWindup,
		StormAnchor = anchorWindup,
	},
	Cast = { SkySpear = spearCast, ChargeMarks = chargeCast, ThunderBeast = beastCast, StormAnchor = anchorCast },
	Fade = { ThunderBeast = 0.3 },
	State = chargeDue,
	Top = { ChargeOrb = 5.4, StormCore = 6.8, StormStaff = 9.4 },
	Looks = {
		ChargeOrb = K.stand("StoOrb", {
			k = 0.85,
			every = 1.4,
			motion = function(u)
				return { y = 2.6 + 0.25 * math.sin(tau * u), yaw = tau * u, s = 1 + 0.06 * math.sin(tau * 2 * u) }
			end,
			more = function(s, foot)
				local ring = s:prop("StoRing")
				return function(t, pulse)
					local time = if still() then 0 else t
					ring(CFrame.new(foot + up * 0.2), { s = 0.28 * pulse, yaw = time * 3 }, t * 3)
				end
			end,
		}),
		StormCore = K.stand("StoCore", {
			k = 0.92,
			every = 0.6,
			motion = function(u)
				return { roll = 0.03 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 14, 1) }, foot + up * 6)
				local ring, shards = s:prop("StoRing"), s:orbit("StoShard", 5)
				return function(t, pulse)
					local time = if still() then 0 else t
					ring(CFrame.new(foot + up * 0.2), { s = 0.5 * pulse, yaw = time * 3 }, t * 3)
					shards(CFrame.new(foot + up * 9), 3.4, -time * 2, { s = 0.7, yaw = time * 3 }, t * 3)
				end
			end,
		}),
		StormStaff = K.stand("StoStaff", {
			k = 0.8,
			every = 2.6,
			motion = function(u)
				return { roll = 0.015 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 10, 1) }, foot + up * 9)
				local ring, sparks = s:prop("StoRing"), crackle(s, 4)
				return function(t, pulse)
					local time = if still() then 0 else t
					ring(CFrame.new(foot + up * 0.2), { s = 0.5 * pulse, yaw = time * 2.4 }, t * 3)
					sparks(foot, 0.5, 1, time * 0.7, math.min(t * 3, 1))
				end
			end,
		}),
	},
	Shards = {
		ChargeOrb = { { "StoShard", "StoShardGold" }, WHITE, 1 },
		StormCore = { { "StoShard", "StoRock", "StoShardGold" }, WHITE, 1.2 },
		StormStaff = { { "StoRock", "StoShardGold" }, WHITE, 1.2 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.6, [3] = 0.76 },
	Phase = phaseUp,
	Death = death,
})
