-- Ashtara (RB11, raids "Walls of Uruk" and "The Black Flood", kit Ishtar): the woman behind die S09 fights with its veils and stars: one veil over a row while the
-- others change dice about, stars that hang over dice, a morning star that covers her while it burns. Props: tools/dice_props/MOR.py, pictures they follow:
-- Assets/Models/Dice/_overhaul_v3/uruk/RB11_Ishtar.png and RB15_IshtarDrowned.png.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local LIVING = {
	name = "IshtarFx",
	gold = hex("FFC24A"),
	rose = hex("F27C8D"),
	teal = hex("3CC4C6"),
	pale = hex("FFF1DC"),
	deep = hex("A2325C"),
	rock = hex("CDB2C4"),
	last = hex("8E3A52"),
	spark = hex("B8621E"),
}

-- The drowned figure of the raid "The Black Flood" (Effects/Boss/IshtarDrownedFx) is built from the same scenes: theme = colours, names = its own ability of each
-- of these, tar = her silks run with black water (the props whose names end in T), soak(K, target, size) = what a blow leaves on the board, pour(K, scene, foot) -> step(t, pulse) = what runs out of its breakable object.
local function build(theme)
	local names = theme.names or {}
	local function id(ability)
		return names[ability] or ability
	end
	local WHITE = Color3.new(1, 1, 1)
	local GOLD, ROSE, TEAL, PALE = theme.gold, theme.rose, theme.teal, theme.pale
	local K = require(script.Parent.BossFxKit)(
		theme.name,
		{ pale = PALE, main = GOLD, deep = theme.deep, rock = theme.rock, texture = theme.texture }
	)
	local TAR = {
		MorStar = "MorStarT",
		MorLight = "MorLightT",
		MorRings = "MorRingsT",
		MorHelix = "MorHelixT",
		MorSash = "MorSashT",
		MorWingL = "MorWingLT",
		MorWingR = "MorWingRT",
		MorPostL = "MorPostLT",
		MorPostR = "MorPostRT",
	}
	local function look(name)
		return if theme.tar then TAR[name] else name
	end
	local STAR, LIGHT, RINGS, HELIX, SASH =
		look("MorStar"), look("MorLight"), look("MorRings"), look("MorHelix"), look("MorSash")
	local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
	local back = Motion.back
	local up, tau = Vector3.yAxis, math.pi * 2

	local BITS = { { 0, PALE }, { 0.4, ROSE }, { 1, theme.last } }
	local SPARKS = { { 0, PALE }, { 0.5, GOLD }, { 1, theme.spark } }

	-- A star strikes: the only blow of hers that shakes.
	local function strike(target, k)
		K.feel("Shake", 0.12)
		K.wave(target, "RingThin", GOLD, 14 * k, 0.35)
		K.fling(target + up, "IshShard", 5, 11, 14, 0.4 * k)
		K.play({ K.embers(16, 24, 1.1, SPARKS), K.dust(5, 3) }, target + up * 2)
		if theme.soak then
			theme.soak(K, target, k)
		end
	end

	-- Wings of silk behind her shoulders: step(where they grow, size, time, shown).
	local function wings(s)
		local left, right = s:prop(look("MorWingL")), s:prop(look("MorWingR"))
		return function(at, size, time, shown)
			local flap = 0.13 * math.sin(time * 2.3)
			left(at, { s = size, x = 0.5 * size, roll = flap, yaw = -0.16 + flap }, shown)
			right(at, { s = size, x = -0.5 * size, roll = -flap, yaw = 0.16 - flap }, shown)
		end
	end

	-- Black water spreads under the drowned one; the living one stands on nothing but light.
	local function pool(s)
		return if theme.tar then s:prop("MorPool") else function() end
	end

	-- Two rings of silk rise off the floor and turn round her: step(position, k, u, time, shown).
	local function silks(s)
		local rings, dark = s:prop(RINGS), pool(s)
		return function(pos, k, u, time, shown)
			local seen = u * 5 * (shown or 1)
			dark(CFrame.new(pos + up * 0.1), { s = 0.95 * k * snap(u), yaw = time * 0.4 }, seen)
			rings(
				CFrame.new(pos + up * (0.2 + 2.2 * snap(u)) * k),
				{ s = (0.62 + 0.42 * snap(u)) * k, yaw = -time * (1.6 + 3.4 * u) },
				seen
			)
		end
	end

	-- 1. Veil Dance, her cut: one veil runs over a row and leaves its dice asleep, the others carry dice to each other's places ----------------------------------------------

	local function danceWindup(info, _, rig, seconds)
		return scene(seconds + 0.12, function(s)
			local k, put, ring = K.tall(rig), silks(s), s:prop(HELIX)
			s:emit({ K.motes(BITS, 20, 1.1) }, floor(info.Position) + up * 5)
			return function(t)
				local u, time = math.min(t / seconds, 1), if still() then 0 else t
				local pos, gone = floor(info.Position), math.clamp((t - seconds) / 0.12, 0, 1)
				put(pos, k, u, time, 1 - gone)
				ring( -- the long sashes, thrown wide by her last turn
					CFrame.new(pos + up * 0.4 * k),
					{ s = (0.5 + 0.4 * u ^ 2 + 1.3 * gone) * k, sy = 0.9 - 0.4 * gone, yaw = -time * (2 + 7 * u) },
					u * 3 * (1 - gone)
				)
			end
		end)
	end

	local function danceCast(info, rig)
		local data = info.Info or {}
		local pos, k = floor(info.Position), K.tall(rig)
		K.wave(pos, "RingThick", ROSE, 38 * k, 0.5)
		K.wave(pos, "RingThin", TEAL, 48 * k, 0.65, 0.06)
		K.play({ K.embers(30, 32, 1.3, BITS), K.glow(ROSE, 20, 0.5) }, pos + up * 6)
		K.sweep(info, data.Cells or {}, 0.55, function(s)
			local sash, trail = s:prop(SASH), s:ribbon("SoftGlow", ROSE)
			return function(at, t, shown)
				local time = if still() then 0 else t
				local lift = K.DIE_TOP + 1.3
				sash( -- the prop is long in X: turned, it flies lengthwise
					at * CFrame.new(0, lift - 0.6 + 0.6 * math.sin(time * 14), 4) * CFrame.Angles(0, math.pi / 2, 0),
					{ s = 1.25, roll = 0.2 * math.sin(time * 14 + 1), pitch = 0.3 * math.sin(time * 9) },
					shown
				)
				trail(
					(at * CFrame.new(0, lift, 13)).Position,
					(at * CFrame.new(0, lift, 2)).Position,
					0,
					0.6,
					5,
					shown * 0.7
				)
			end
		end, function(foot, wait, cell, i)
			K.held(data.Seconds or 4, wait, cell, nil, function(s) -- what it leaves behind lies over the die
				local cover = s:prop(RINGS)
				return function(t, grown, left)
					local time = if still() then 0 else t
					cover(CFrame.new(foot + up * (0.6 - 0.5 * (1 - left) + 0.25 * math.sin(time * 2))), {
						s = 0.4 * math.max(back(grown) * left, 0.01),
						yaw = i + time * 1.1,
					}, grown * 4 * left)
				end
			end)
			K.later(wait, function()
				K.play({ K.embers(10, 16, 0.9, BITS) }, foot + up * K.DIE_TOP)
				K.wave(foot, "RingThin", ROSE, 11, 0.35)
				if theme.soak then
					theme.soak(K, foot, 0.8)
				end
			end)
		end)
		for _, also in data.Also or {} do
			if also.Op == "Swap" then
				local cells = also.Cells or {}
				for i = 1, #cells - 1, 2 do
					local a, b = K.cell(info, cells[i]), K.cell(info, cells[i + 1])
					local span = b - a
					scene(1.1, function(s) -- two sashes cross between the places, each with a die in its bend
						local one, two = s:prop(SASH), s:prop(SASH)
						local mid = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
						local size = (span.Magnitude + 5) / 12
						return function(t)
							local seen, open = math.min(t * 10, (1.1 - t) * 5), snap(t / 0.3)
							for side, put in { one, two } do
								local way = if side == 1 then 1 else -1
								put(
									mid
										* CFrame.new(0, 1.2 + 0.4 * math.sin(t * 9 + side), 0)
										* CFrame.Angles(0, way * 0.24, 0),
									{ s = 1, sx = size * open, sy = 1.15, sz = 0.9 },
									seen
								)
							end
						end
					end)
					for half = 0, 1 do -- each die has its own veil: half a turn round the middle between them
						local mid = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi * half, 0)
						local reach = span.Magnitude / 2
						scene(1.05, function(s)
							local star = s:prop("MorLight")
							local trail = s:ribbon("SoftGlow", if half == 0 then ROSE else TEAL)
							local function where(t)
								local u = math.clamp((t - 0.12) / 0.6, 0, 1)
								u = u * u * (3 - 2 * u)
								return mid
									* CFrame.Angles(0, math.pi * u, 0)
									* CFrame.new(0, K.DIE_TOP + 0.8 + 2.4 * math.sin(math.pi * u), -reach)
							end
							return function(t)
								local at, seen = where(t), math.min(t * 10, (1.05 - t) * 5)
								star(K.view(at.Position + up * 1.2), { s = 0.42, roll = t * 6 }, seen)
								trail(where(t - 0.14).Position, at.Position, 0.2, 0.3, 3.4, seen * 0.7)
							end
						end)
					end
					for _, foot in { a, b } do
						K.wave(foot, "RingThin", TEAL, 12, 0.4, 0.62)
						K.later(0.7, function()
							K.play({ K.embers(10, 18, 0.9, BITS) }, foot + up * K.DIE_TOP)
						end)
					end
				end
			end
		end
	end

	-- 2. Falling Stars: a star comes down over a die and hangs there, lower and lower; whoever does not break it sees it land ----------------------------------------------------

	local HANG = K.DIE_TOP + 5.2 -- the middle of a waiting star above the floor

	local function starsWindup(info, _, rig, seconds)
		return scene(seconds + 0.08, function(s)
			local k, put, stars = K.tall(rig), silks(s), s:orbit(LIGHT, 5)
			local big = s:prop(LIGHT)
			s:emit({ K.motes(SPARKS, 20, 1.1) }, floor(info.Position) + up * 8)
			return function(t, u)
				local pos, time = floor(info.Position), if still() then 0 else t
				put(pos, k, u, time, 0.8)
				local head = pos + up * 13.5 * k
				stars( -- they answer her mace and draw together over it
					CFrame.new(head) * CFrame.Angles(0.35, 0, 0),
					(8 - 4.6 * snap(u)) * k,
					time * (2 + 5 * u),
					{ s = 0.34 * k * math.max(snap(u * 2), 0.01), roll = time * 5 },
					u * 5
				)
				big(
					K.view(head),
					{ s = 1.15 * k * math.max(back(math.clamp(u * 2 - 1, 0, 1)), 0.01), roll = -time * 3 },
					u * 2
				)
			end
		end)
	end

	local function starsCast(info, rig)
		local data = info.Info or {}
		local k = K.tall(rig)
		local head = floor(info.Position) + up * 13.5 * k
		K.play({ K.embers(24, 30, 1.2, SPARKS), K.glow(GOLD, 22, 0.5) }, head)
		K.wave(floor(info.Position), "RingThick", GOLD, 34 * k, 0.5)
		for i, cell in data.Cells or {} do
			local foot, FLIGHT = K.cell(info, cell), 0.34 + 0.09 * i
			local top = foot + up * HANG
			scene(FLIGHT, function(s)
				local star, tail = s:prop(LIGHT), s:ribbon("SoftGlow", GOLD)
				return function(t, u)
					local function where(q)
						return head:Lerp(top, q) + up * 34 * q * (1 - q)
					end
					star(K.view(where(u)), { s = 0.8, roll = t * 14 }, 1)
					tail(where(math.max(u - 0.3, 0)), where(u), 0, 0.3, 3.6, 0.9)
				end
			end)
			local broken = i == 1 and data.ObjectId ~= nil -- the breakable star itself is drawn by its object
			K.held(data.Seconds or 6, FLIGHT, cell, data.ObjectId, function(s)
				local star, beam, mark = s:prop(LIGHT), s:ribbon("SoftGlow", GOLD), pool(s)
				return function(t, grown, left)
					local time = if still() then 0 else t
					local near = math.clamp(t / (data.Seconds or 6), 0, 1)
					local high = HANG - 1.5 * near + 0.25 * math.sin(time * 2.4)
					if not broken then
						star(
							K.view(foot + up * high),
							{ s = 0.85 * math.max(back(grown), 0.01), yaw = 0.35 * math.sin(time * 1.6) },
							grown * 4 * left
						)
					end
					beam( -- its light stands on the die and widens as it sinks
						foot + up * (K.DIE_TOP - 0.4),
						foot + up * (high + 5.5),
						0,
						0,
						3 + 2 * near,
						grown * left
					)
					mark(
						CFrame.new(foot + up * 0.08),
						{ s = 0.3 * math.max(grown, 0.01), yaw = time * 0.6 },
						grown * 4 * left
					)
				end
			end)
			K.later(FLIGHT, function()
				K.play({ K.embers(10, 16, 0.9, SPARKS), K.glow(GOLD, 9) }, top)
			end)
		end
	end

	local function starsDue(record, arena)
		local info = record.Info
		if record.Ability ~= id("FallingStars") or info.Op ~= "strike" then
			return
		end
		for _, cell in info.Cells or {} do
			local target = K.cell({ Seat = record.Seat, Arena = arena }, cell)
			K.release(cell)
			K.prop(K.view(target), LIGHT, Motion.slam(K.DIE_TOP + 1.4, 1.05, 9), 0.5)
			K.prop(CFrame.new(target), "MorBurst", Motion.spread(0.15, 0.12, 0.5, { at = 0.2, turn = 0.5 }), 0.7)
			K.later(0.17, function()
				strike(target, 1.2)
				K.play({ K.glow(GOLD, 14) }, target + up * K.DIE_TOP)
			end)
		end
	end

	-- 3. Morning Star: she opens like a flower and the star stands up behind the board; while it burns, seven veils of light keep blows off her ---------------------------------------

	local function dawnWindup(info, _, rig, seconds)
		return scene(seconds + 0.1, function(s)
			local k, bud, light = K.tall(rig), s:prop(HELIX), s:prop("MorBurst")
			s:emit({ K.motes(SPARKS, 26, 1.2) }, floor(info.Position) + up * 4)
			return function(t)
				local u, time = math.min(t / seconds, 1), if still() then 0 else t
				local pos, gone = floor(info.Position), math.clamp((t - seconds) / 0.1, 0, 1)
				light(CFrame.new(pos + up * 0.15), { s = (0.25 + 0.55 * snap(u)) * k, yaw = time * 0.5 }, u * 5)
				bud( -- the long sashes close over her, then fly open
					CFrame.new(pos + up * 0.4 * k),
					{ s = (1.15 - 0.45 * snap(u) + 0.8 * gone) * k, sy = 1.1 + 0.3 * u, yaw = time * (1.5 + 5 * u) },
					u * 5 * (1 - gone)
				)
			end
		end)
	end

	local function dawnCast(info, rig)
		local data = info.Info or {}
		local pos, k, seconds = floor(info.Position), K.tall(rig), data.Seconds or 9
		K.crater(pos, 24 * k, 5, GOLD, 1.4)
		K.wave(pos, "RingThick", GOLD, 44 * k, 0.6)
		K.wave(pos, "RingThin", ROSE, 54 * k, 0.75, 0.08)
		K.play({ K.embers(40, 38, 1.5, SPARKS), K.glow(PALE, 32, 0.7) }, pos + up * 8)
		K.held(seconds, 0, nil, data.ObjectId, function(s)
			local star, rings, light, host = s:prop(STAR), s:prop(RINGS), s:prop("MorBurst"), K.hidden()
			table.insert(s.hosts, host)
			s:emit({ K.motes(SPARKS, 14, 1.1) }, Vector3.zero, host)
			return function(t, grown, left)
				local time = if still() then 0 else t
				local at = floor(rig.model:GetPivot().Position)
				host.CFrame = CFrame.new(at + up * 3)
				local open = math.max(back(grown), 0.01)
				star( -- it stands up behind her, twice her width
					K.view(at + (up * 8.6 - Vector3.zAxis * 3.4) * k),
					{ s = (0.86 + 0.025 * math.sin(time * 5)) * k * open, roll = 0.05 * math.sin(time * 1.1) },
					grown * 4 * left
				)
				light(CFrame.new(at + up * 0.12), { s = 0.62 * k * open, yaw = time * 0.25 }, grown * 4 * left)
				rings( -- one loose sash slants round her
					CFrame.new(at + up * 2.6 * k) * CFrame.Angles(0.12, 0, 0.2),
					{ s = (1.25 + 0.6 * (1 - left)) * k * open, yaw = -time * 1.3 },
					grown * 4 * left
				)
			end
		end)
	end

	-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

	-- Two rings of silk turn round her feet; at the second phase the long sashes wind up round her, at the third a star lies under her and she has wings.
	local function aura(e, phase)
		local rig = e.rig
		return scene(math.huge, function(s)
			local k, host = K.tall(rig), K.hidden()
			table.insert(s.hosts, host)
			s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
			local rings = if phase < 3 then s:prop(if theme.tar then "MorPool" else RINGS) else nil
			local helix = if phase == 2 then s:prop(HELIX) else nil
			local light, wing = if phase >= 3 then s:prop("MorBurst") else nil, if phase >= 3 then wings(s) else nil
			return function(t)
				local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
				host.CFrame = CFrame.new(pos + up)
				local grown = math.max(back(math.min(t / 0.5, 1)), 0.01)
				if rings then
					local flat = if theme.tar then 0.1 else 0.3 + 0.25 * math.sin(time * 1.5)
					rings(
						CFrame.new(pos + up * flat * k),
						{ s = 0.92 * k * grown, yaw = -time * (if theme.tar then 0.4 else 0.9) },
						1
					)
				end
				if helix then
					helix(
						CFrame.new(pos + up * 0.3 * k),
						{ s = 0.82 * k * grown, sy = 1 + 0.03 * math.sin(time * 2), yaw = -time * 1.2 },
						1
					)
				end
				if light and wing then
					light(
						CFrame.new(pos + up * 0.12),
						{ s = (0.8 + 0.02 * math.sin(time * 4)) * k * grown, yaw = time * 0.15 },
						1
					)
					wing(
						K.view(pos + (up * (7.4 + 0.25 * math.sin(time * 2.3)) - Vector3.zAxis * 1.4) * k),
						0.95 * k * grown,
						time,
						1
					)
				end
			end
		end)
	end

	local function entrance(e)
		local pos, k = floor(e.part.Position), K.tall(e.rig)
		scene(
			2.6,
			function(s) -- a gate comes up out of the floor, its doors swing open, and she stands in the light behind them
				local dark, light = pool(s), s:prop("MorBurst")
				local puts = {
					{ s:prop(look("MorPostL")), s:prop("MorDoorL"), -1 },
					{ s:prop(look("MorPostR")), s:prop("MorDoorR"), 1 },
				}
				return function(t)
					local grown, gone = back(math.min(t / 0.45, 1)), math.clamp((t - 2.2) / 0.35, 0, 1)
					local open = back(math.clamp((t - 0.75) / 0.6, 0, 1))
					local y = -13 * (1 - grown) - 14 * gone ^ 2
					local shown = math.min(t * 12, (1 - gone) * 4)
					dark(CFrame.new(pos + up * 0.1), { s = 1.15 * k * snap(t / 0.6), yaw = t * 0.3 }, (1 - gone) * 4)
					for _, half in puts do -- K.view: her right hand side is -x
						local side = half[3]
						half[1](K.view(pos + (up * y + Vector3.zAxis * 3) * k), { s = k, x = -side * 7.6 * k }, shown)
						half[2](
							K.view(pos + (up * y + Vector3.zAxis * 3) * k),
							{ s = 1.08 * k, x = -side * 5.7 * k, yaw = side * 1.15 * open },
							shown
						)
					end
					light(
						CFrame.new(pos + up * 0.2),
						{ s = 0.95 * k * snap((t - 0.7) / 0.5), yaw = t * 0.3 },
						(2.6 - t) * 3
					)
				end
			end,
			true
		)
		after(1.32, function()
			K.crater(pos, 30 * k, 5, GOLD, 1.9)
			K.fling(pos + up, "IshShard", 12, 18, 17, 0.5 * k)
			K.wave(pos, "RingThick", GOLD, 46 * k, 0.6)
			K.wave(pos, "RingThin", ROSE, 58 * k, 0.75, 0.08)
			K.play({ K.embers(40, 38, 1.5, SPARKS), K.glow(PALE, 32, 0.7), K.dust(11, 8) }, pos + up * 4)
		end)
	end

	local function phaseUp(e, phase)
		local pos, k = floor(e.part.Position), K.tall(e.rig)
		scene(1.6, function(s) -- the long sashes fly up round her; at the third the star of dawn stands behind them
			local helix = s:prop(HELIX)
			local star, light = if phase >= 3 then s:prop(STAR) else nil, if phase >= 3 then s:prop("MorBurst") else nil
			return function(t, u)
				local grown = back(math.min(t / 0.35, 1))
				helix(CFrame.new(pos + up * 0.3 * k), {
					s = (0.8 + 0.9 * u ^ 2) * k * math.max(grown, 0.01),
					sy = 0.3 + 0.75 * snap(t / 0.5),
					yaw = -t * 5,
				}, (1 - u) * 4)
				if star and light then
					star(
						K.view(pos + (up * 9 - Vector3.zAxis * 3.4) * k),
						{ s = (1 + 0.25 * u) * k * math.max(grown, 0.01), roll = 0.2 * t },
						(1 - u) * 4
					)
					light(CFrame.new(pos + up * 0.12), { s = 1.2 * k * snap(t / 0.35), yaw = t * 0.3 }, (1 - u) * 4)
				end
			end
		end, true)
		K.crater(pos, 24 * k, 6, if phase >= 3 then GOLD else ROSE, 1.6)
		K.fling(pos + up * 6, "IshShard", 16, 18, 17, 0.7 * k)
		K.wave(pos, "RingThick", if phase >= 3 then GOLD else ROSE, 42 * k, 0.6)
		K.play({ K.embers(36, 38, 1.4, BITS), K.glow(if phase >= 3 then GOLD else ROSE, 28, 0.6) }, pos + up * 7)
	end

	local function death(e)
		local pos, k = floor(e.part.Position), K.tall(e.rig)
		K.play({ K.glow(ROSE, 18, 0.6), K.embers(16, 24, 1.1, BITS) }, pos + up * 7)
		scene(2.7, function(s) -- her silks fall round her; the star of her mace drops and rolls away over the floor
			local star, rings, dark = s:prop(LIGHT), s:prop(RINGS), pool(s)
			local trail = s:ribbon("SoftGlow", GOLD)
			return function(t, u)
				local fall, away = math.clamp((t - 0.35) / 0.45, 0, 1), snap((t - 0.8) / 1.7)
				local function at(q)
					return pos
						+ Vector3.new(
							(4 + 11 * q) * k,
							(8 - 6.4 * fall ^ 2 + 1.6 * math.sin(math.pi * math.min(q * 3, 1))) * k,
							3 * k
						)
				end
				star(K.view(at(away)), { s = 0.62 * k * snap(t / 0.3), roll = 0.8 * fall + 9 * away }, (2.7 - t) * 3)
				trail(at(math.max(away - 0.3, 0)), at(away), 0, 0.1, 2 * k, if away > 0 then (1 - away) * 0.9 else 0)
				local down = snap(t / 1.5)
				rings(
					CFrame.new(pos + up * (3 * (1 - down) + 0.1) * k),
					{ s = (0.95 + 0.35 * down) * k, sy = 1 - 0.75 * down, yaw = -t * 1.4 * (1 - 0.7 * u) },
					(2.5 - t) * 3
				)
				dark(CFrame.new(pos + up * 0.12), { s = (0.9 + 0.4 * snap(t / 2)) * k, yaw = t * 0.5 }, (2.7 - t) * 3)
			end
		end, true)
		after(1.66, function()
			K.wave(pos, "RingThick", GOLD, 42 * k, 0.6)
			K.wave(pos, "RingThin", ROSE, 52 * k, 0.75, 0.08)
			K.fling(pos + up * 3, "IshShard", 18, 14, 17, 0.7 * k, nil, 1.5)
			K.play({ K.embers(38, 36, 1.5, SPARKS), K.glow(PALE, 28, 0.8) }, pos + up * 4)
		end)
	end

	return K.Module({
		Windup = {
			[id("VeilDance")] = danceWindup,
			[id("FallingStars")] = starsWindup,
			[id("MorningStar")] = dawnWindup,
		},
		Cast = { [id("VeilDance")] = danceCast, [id("FallingStars")] = starsCast, [id("MorningStar")] = dawnCast },
		State = starsDue,
		Fade = { [id("VeilDance")] = 0.12, [id("MorningStar")] = 0.1 },
		Top = { [id("FallingStars")] = 7, [id("MorningStar")] = 10.5 },
		Looks = {
			[id("FallingStars")] = function(s, center) -- the one star of the three that can be reached
				local star, glint = s:prop(LIGHT), s:orbit("IshShard", 3)
				local at = K.view(center - up * (K.DIE_TOP + 1.6) + up * HANG)
				return function(t, pulse)
					local time = if still() then 0 else t
					star(
						at * CFrame.new(0.3 * (pulse - 1) * math.sin(t * 70), 0.25 * math.sin(time * 2.4), 0),
						{ s = 1.05 * pulse * back(math.min(t / 0.35, 1)), yaw = 0.35 * math.sin(time * 1.6) },
						t * 6
					)
					glint(at, 3.6, time * 2.2, { s = 0.42, roll = time * 3 }, t * 3)
				end
			end,
			[id("MorningStar")] = K.stand(LIGHT, {
				k = 1.6,
				every = 2.2,
				motion = function(u)
					return { y = 4.6 + 0.35 * math.sin(tau * u), yaw = 0.3 * math.sin(tau * u) }
				end,
				more = function(s, foot)
					s:emit({ K.motes(SPARKS, 14, 1.1) }, foot + up * 5)
					local light = s:prop("MorBurst")
					local pour = if theme.pour then theme.pour(K, s, foot) else nil
					return function(t, pulse)
						local time = if still() then 0 else t
						if pour then
							pour(t, pulse)
						end
						light(CFrame.new(foot + up * 0.15), { s = 0.34 * pulse, yaw = -time * 0.5 }, t * 3)
					end
				end,
			}),
		},
		Shards = {
			[id("FallingStars")] = { "IshShard", WHITE, 0.6 },
			[id("MorningStar")] = { "IshShard", WHITE, 0.9 },
		},
		Aura = aura,
		Entrance = entrance,
		PhaseAt = { [2] = 0.64, [3] = 0.76 },
		Phase = phaseUp,
		Death = death,
	})
end

local module = build(LIVING)
module.Build = build
return module
