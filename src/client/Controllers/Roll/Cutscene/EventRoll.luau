-- Ashtara's roll, for the event dice (mockup Assets/UI/mockups/roll_v2/event_roll_film.png). She takes a star onto her palm, turns once and throws it
-- up; over the gate it opens and climbs to the colour of the best die; it falls into the great star on the floor, and the dice rise out of it. Under a
-- Secret she kneels. It is filmed on a copy of the Odyssey island far away: no players, name signs or menus in the picture.
-- The same calls as RollCutscene: Available(phase) Start({ reduced, onDone(aborted) }) Known(result) -> seconds left, IsActive() Abort(), and
-- Warm() (once, early: fetches what it needs), Play(rarity, many, onDone?) for the admin panel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Controllers = script.Parent.Parent.Parent
local Data = require(script.Parent.RollCutsceneData)
local Fx = require(Controllers.Play.RaidDropFx)
local Kit = require(Controllers.Play.DropFilms.Kit)
local Logic = require(script.Parent.RollCutsceneLogic)
local MoveControls = require(Controllers.MoveControls)
local Quality = require(Controllers.Effects.Dice.Quality)
local SettingsLogic = require(Controllers.Settings.SettingsLogic)
local ShowStage = require(Controllers.Effects.ShowStage)
local Times = require(script.Parent.EventRollTimes)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Display = require(Shared:WaitForChild("Display"))
local Layout = require(Shared:WaitForChild("Layout"))

local V3, CF, rad = Vector3.new, CFrame.new, math.rad
local rgb, turned = Color3.fromRGB, CFrame.Angles
local ramp, path = Kit.ramp, Kit.path
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local NEON = Enum.Material.Neon
local GOLD, JADE = rgb(255, 196, 92), rgb(80, 236, 196)

local ORIGIN = CF(0, Layout.Y, 9000)
local HOME = CF(-193, 17, -3) * turned(0, rad(90), 0) -- the middle of the island's star; its gate is at -Z, the golden half at -X
local READY = 45 -- seconds after joining: before that the engine draws nothing new this far from the lobby
local MOST = 10 -- dice in the ring: the best ones
local PALM = V3(0, 1.3, -0.1) -- the star over her hand
local SKY_STAR = V3(0, 46, -34)
local DIE = V3(0, 38, 8) -- one die goes up in its light until only the sky is behind it
local FACE = turned(0, math.pi, 0) -- she looks at the camera

local EventRoll = {}

local run = nil -- the active one
local set: Folder? = nil
local warmed, ready = false, false

-- Light ------------------------------------------------------------------------------------------------------------

local DAY = {
	Sky = rgb(92, 164, 240),
	Glow = rgb(214, 226, 255),
	Ambient = rgb(168, 162, 182),
	Fog = rgb(170, 190, 230),
	Density = 0.06,
	Contrast = 0.05,
	Saturation = 0.08,
	Bloom = 0.3,
	Cloud = rgb(255, 255, 255),
	Thin = 0.3,
}
local DUSK = {
	Sky = rgb(38, 34, 104),
	Glow = rgb(226, 104, 158),
	Ambient = rgb(94, 86, 138),
	Fog = rgb(78, 54, 124),
	Density = 0.08,
	Contrast = 0.03,
	Saturation = 0.1,
	Bloom = 0.4,
	Cloud = rgb(236, 110, 168),
	Thin = 0.25,
}
local NIGHT = {
	Sky = rgb(5, 5, 14),
	Glow = rgb(18, 18, 44),
	Ambient = rgb(66, 64, 104),
	Fog = rgb(10, 10, 26),
	Density = 0.05,
	Contrast = 0.03,
	Saturation = 0.08,
	Bloom = 0.45,
}
local LIGHT = { DAY, DUSK, DUSK, DUSK, DUSK, NIGHT }

local function mix(a, b, u: number)
	local out = {}
	for name, value in a do
		out[name] = if type(value) == "number" then value + (b[name] - value) * u else value:Lerp(b[name], u)
	end
	return out
end

local function hue(rank: number): Color3
	return Color3.fromHex(Data.Stages[rank].fx)
end

-- The set ----------------------------------------------------------------------------------------------------------

local function dress(): Folder?
	local lobby = workspace:FindFirstChild("Lobby_v3")
	local island = lobby and lobby:FindFirstChild("Odyssey")
	if set or not island then
		return set
	end
	local folder = Instance.new("Folder")
	folder.Name = "EventRollSet"
	for _, name in { "Map", "Vfx", "Open" } do
		local group = island:FindFirstChild(name)
		for _, thing in group and group:GetChildren() or {} do
			local copy = thing:Clone()
			copy:PivotTo(ORIGIN * HOME:ToObjectSpace(thing:GetPivot()))
			for _, p in { copy, table.unpack(copy:GetDescendants()) } do
				if p:IsA("BasePart") then
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
				end
			end
			copy.Parent = folder
		end
	end
	set = folder
	return folder
end

-- The film ---------------------------------------------------------------------------------------------------------

local function build(r)
	return function(stage)
		local low = Quality.current() == "Low"
		local still = stage.reduced
		local kit = Kit.Open(stage)
		for _, bar in stage.gui:GetChildren() do
			if bar.Name == "Bar" then -- no cinema bars: this is quick, and seen often
				bar:Destroy()
			end
		end
		stage.folder.Dark.Transparency = 1

		local sky = kit.sky({ { 0, 900, 180 }, { 0, -900, 0 }, { -900, 0, 90 }, { 900, 0, -90 } })
		local above = kit.block(V3(1900, 1, 1900), DUSK.Sky, NEON)
		local roof = Instance.new("SurfaceGui") -- painted like the walls of the sky, or its edge shows
		roof.Face, roof.LightInfluence, roof.ZOffset = Enum.NormalId.Bottom, 0, -600
		roof.SizingMode, roof.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 0.1
		roof.Parent = above.part
		local ceiling = Instance.new("Frame")
		ceiling.Size, ceiling.BorderSizePixel = UDim2.fromScale(1, 1), 0
		ceiling.Parent = roof
		local function roofed(colour: Color3)
			ceiling.BackgroundColor3, above.part.Color = colour, colour:Lerp(BLACK, 0.2)
		end
		local sea = kit.block(V3(1800, 2, 1800), rgb(34, 40, 96))
		local hills = {
			{ kit.piece("UrkHills"), CF(-40, -18, -330), V3(1.2, 0.9, 1) },
			{ kit.piece("UrkHillsB"), CF(330, -18, -260) * turned(0, rad(-40), 0), 1 },
			{ kit.piece("UrkHillsB"), CF(-330, -18, -230) * turned(0, rad(40), 0), 1 },
		}
		local function neon(key: string, colour: Color3)
			return kit.piece(key, { Material = NEON, Color = colour, TextureID = "" })
		end
		local stars = neon("UrkStars", rgb(200, 210, 255))
		local lady = kit.actor("RB11")
		local seed = neon("GteToll", rgb(222, 146, 50)) -- her star while it is small
		local starA, starB = neon("AstStarA", WHITE), neon("AstStarB", WHITE)
		local silks = { kit.piece("GteSilkA"), kit.piece("GteSilkB") }
		local points = {}
		for i = 1, 8 do
			points[i] = neon("AstPoint", GOLD)
		end
		local ring = neon("AstRing", GOLD)
		local spirals = { kit.stream(if low then 12 else 22), kit.stream(if low then 12 else 22) }
		for _, spiral in spirals do
			spiral.paint(rgb(255, 176, 56))
		end

		-- glowing pictures whose colour changes with the die
		local cards = {}
		local function card(texture: string)
			local put, beam = stage.card(texture, WHITE)
			local function show(
				pos: Vector3,
				w: number,
				h: number,
				turn: number,
				alpha: number,
				colour: Color3?,
				white: number?
			)
				if colour then
					beam.Color = ColorSequence.new(colour:Lerp(WHITE, white or 0))
				end
				put(pos, w, h, turn, alpha)
			end
			table.insert(cards, show)
			return show
		end
		local halo, flare, heart = card("SoftGlow"), card("Flare"), card("Flare")
		local shaft, core = card("SoftGlow"), card("SoftGlow")
		local streaks = {}
		for i = 1, if low then 8 else 16 do
			streaks[i] = card("SoftGlow")
		end

		local lamp, lampAt = kit.lamp(GOLD, 50)
		local fire, fireAt = kit.lamp(rgb(255, 176, 84), 44)
		local gate, gateAt = kit.lamp(rgb(150, 240, 190), 48)
		-- One flight, not five cuts: when the place changes, the camera glides over from what it showed last.
		local view, left, place = nil, nil, nil
		local function cam(from: Vector3, to: Vector3, fov: number, t: number?, at: number?, over: number?)
			if at and view and not still then
				if at ~= place then
					place, left = at, view
				end
				local u = ramp(t, at, at + over)
				u = u * u * (3 - 2 * u)
				from, to, fov = left[1]:Lerp(from, u), left[2]:Lerp(to, u), left[3] + (fov - left[3]) * u
			end
			view = { from, to, fov }
			stage.camera(from, to, fov)
		end
		local function around(brightness: number) -- the light of the braziers and of the gate
			fire.Brightness, gate.Brightness = 0.45 * brightness, 0.4 * brightness
			fireAt(V3(-11, 9, -12))
			gateAt(V3(3, 9, -21))
		end
		local function outside()
			roofed(DUSK.Sky)
			above.put(CF(0, 690, 0))
			sea.put(CF(0, -17, 0))
			for _, h in hills do
				h[1].put(h[2], h[3])
			end
		end
		local function star(pos: Vector3, scale: number, turn: number, colour: Color3)
			local cf = CF(pos) * turned(0, 0, turn)
			starA.part.Color = colour:Lerp(BLACK, 0.12)
			starB.part.Color = colour:Lerp(BLACK, 0.5)
			starA.put(cf, scale)
			starB.put(cf, scale)
		end
		local function floor(t: number, from: number, colour: Color3) -- the lines light up one after another
			for i = 1, 8 do
				local on = ramp(t, from + 0.05 * (i - 1), from + 0.05 * (i - 1) + 0.12)
				if on > 0 then
					points[i].part.Color =
						colour:Lerp(BLACK, 0.35):Lerp(WHITE, 0.5 * (1 - ramp(t, from + 0.3, from + 0.8)))
					points[i].part.Transparency = 1 - on
					points[i].put(CF(0, 0.05, 0) * turned(0, rad(45 * (i - 1) + 90), 0))
				else
					points[i].hide()
				end
			end
			local on = ramp(t, from + 0.4, from + 0.55)
			if on > 0 then
				ring.part.Color, ring.part.Transparency = colour:Lerp(BLACK, 0.35), 1 - on
				ring.put(CF(0, 0.05, 0))
			else
				ring.hide()
			end
		end
		local function fling(t: number, middle: Vector3, size: number, wide: number, tilt: number) -- her two ribbons
			for i, silk in silks do
				silk.put(
					CF(middle + V3(if i == 1 then -wide else wide, 0, 0)) * turned(tilt, 1.6 * t + math.pi * i, 0),
					size
				)
			end
		end

		local function sound(key: string) -- reduced motion goes straight to the dice: all moments before them pass in one frame
			if not still then
				stage.sound(key)
			end
		end
		stage.at(0, function()
			sound("EventRollHold")
		end)
		stage.at(Times.THROW, function()
			sound("EventRollThrow")
		end)

		-- what is only known with the answer of the server
		local best, dice, T, particles = 1, {}, nil, nil
		local wall = 0 -- seconds that pass even while she waits
		local shots
		local function known()
			local list = table.clone(r.results)
			table.sort(list, function(a, b)
				return Logic.RANK[a.Rarity] > Logic.RANK[b.Rarity]
			end)
			best = Logic.RANK[list[1].Rarity]
			local many = #list > 1
			T = Times.Of(best, many)
			if still then
				T.Total, T.KNEEL = T.KNEEL or T.Total, nil
			end
			r.times = T
			shots[3].from, shots[4].from = T.FALL, T.DIE
			if T.KNEEL then
				shots[5].from = T.KNEEL
			end
			for i = 1, math.min(#list, MOST) do
				local look = Display.Dice[list[i].Id]
				local h, s = look.Color:ToHSV()
				dice[i] = {
					body = stage.die(
						list[i].Id,
						if many then 2.9 else 4.8,
						Color3.fromHSV(h, math.clamp(s, 0.35, 0.85), 1)
					),
					hue = hue(Logic.RANK[list[i].Rarity]),
					trail = if many then kit.stream(if low then 3 else 5) else nil,
					glow = if many then card("SoftGlow") else nil,
				}
				if many then
					dice[i].trail.paint(dice[i].hue)
				end
				dice[i].body.model:PivotTo(CF(0, -3000, 0))
			end
			local colour = hue(best)
			local rows = {}
			for k = 1, best do -- the star jumps a colour higher
				local at = Times.Beat(k)
				table.insert(rows, { at, "Halo", SKY_STAR + V3(0, 0, 2), Color = hue(k), Scale = 0.9 + 0.22 * k })
				table.insert(
					rows,
					{ at, "Sparks", SKY_STAR, Color = hue(k), Scale = 1.4 + 0.35 * k, N = 0.5 + 0.12 * k }
				)
			end
			table.insert(rows, { T.FALL + Times.HIT, "Ring", V3(0, 0.3, 0), Color = colour, Scale = 0.7 + 0.08 * best })
			table.insert(rows, {
				T.FALL + Times.HIT,
				"Sparks",
				V3(0, 1, 0),
				Color = colour,
				Scale = 0.4 + 0.05 * best,
				N = 0.6 + 0.2 * best,
			})
			table.insert(rows, {
				T.DIE,
				"Embers",
				if many then V3(0, 1, 0) else DIE - V3(0, 5, 4),
				Color = colour,
				Wide = if many then V3(24, 2, 24) else V3(12, 8, 6),
				Scale = if many then 0.5 else 0.3,
				To = T.KNEEL or T.Total,
				N = 1 + 0.2 * best,
			})
			if not many then
				table.insert(rows, { T.DIE + 0.6, "Halo", DIE - V3(0, 0, 3), Color = colour, Scale = 0.3 })
				table.insert(rows, { T.DIE + 0.6, "Sparks", DIE, Color = colour, Scale = 0.5, N = 0.6 + 0.15 * best })
			end
			if T.KNEEL then
				table.insert(rows, {
					T.KNEEL,
					"Embers",
					V3(0, 2, -8),
					Color = GOLD,
					Wide = V3(30, 10, 20),
					Scale = 0.35,
					To = T.Total,
					N = 1,
				})
			end
			table.sort(rows, function(a, b)
				return a[1] < b[1]
			end)
			particles = Fx.Build(stage, rows)
			for k = 1, best do
				local jolt = 0.06 * k
				stage.at(Times.Beat(k), function()
					stage.shake(jolt)
					sound("EventRollStep" .. k)
				end)
			end
			stage.at(T.FALL - 0.2, function()
				sound("EventRollLand" .. best)
			end)
			stage.at(T.DIE, function()
				stage.sound(if many then "EventRollRing" else "EventRollOne")
			end)
			stage.at(T.FALL + Times.HIT, function()
				stage.shake(0.5)
				stage.flash(colour, 0.12 + 0.03 * best, 0.2)
			end)
			if T.KNEEL then
				stage.at(T.KNEEL, function()
					stage.flash(WHITE, 0.4, 0.3)
					stage.sound("EventRollKneel")
				end)
			end
		end

		local function hold(
			t: number,
			from: number,
			to: number
		): number -- reduced motion: the camera stands in the middle of its move
			return if still then (from + to) / 2 else t
		end
		local thrown: Vector3? = nil
		shots = {
			{ -- 1: she comes with a star on her palm, and the day goes down
				from = 0,
				enter = outside,
				step = function(t)
					local now = mix(DAY, DUSK, ramp(t, 0.15, 0.75))
					sky(now)
					Kit.Grade(now)
					roofed(now.Sky)
					around(ramp(t, 0.15, 0.75))
					local z = path({ { 0, -5 }, { 0.2, -4 }, { 0.75, 0 }, { 1, 0 } }, t)
					lady.walk(CF(0, 0, z) * FACE, z + 5, "RollHold", wall % 3, 0.55 + 0.45 * ramp(t, 0.5, 0.8))
					local palm = lady.bone("Fingers_L").Position + PALM
					seed.put(CF(palm) * turned(0, 3 * wall, 0), 0.75)
					flare(palm, 5, 5, wall, 0.6, GOLD, 0.2)
					lampAt(palm + V3(0, 0.5, 2))
					lamp.Color, lamp.Brightness = GOLD, 0.45 * ramp(t, 0.15, 0.75)
					thrown = nil
					cam(
						path({ { 0, V3(-4.6, 6.6, 26) }, { 1, V3(-3.4, 5.8, 21) } }, t),
						path({ { 0, V3(1, 6.6, -4) }, { 1, V3(0.7, 6.4, -2) } }, t),
						46
					)
				end,
			},
			{ -- 2: one turn, and up it goes; 3: over the gate it opens
				from = Times.THROW,
				enter = outside,
				step = function(t)
					local s = (t - Times.THROW) * 0.65 / (Times.BLOOM - Times.THROW) -- her throw is 0.65 s long at its own speed
					around(1)
					if t < Times.BLOOM then
						lady.stand(FACE, "RollThrow", s * 1.35)
						local palm = lady.bone("Fingers_L").Position + PALM
						local fly = ramp(s, 0.38, 0.66)
						if fly > 0 then
							thrown = thrown or palm
						end
						local pos = if thrown then thrown:Lerp(SKY_STAR, fly ^ 1.6) else palm
						seed.put(CF(pos) * turned(0, 8 * t, 0), 0.75 + fly)
						flare(pos, 5 + 9 * fly, 5 + 9 * fly, 5 * t, 0.8, GOLD, 0.2)
						for i, spiral in spirals do -- it leaves a golden spiral round her
							local top = pos.Y
							spiral.put(function(u)
								local a = 7.5 * u + 5 * t + math.pi * i
								local wide = 2 + 5.5 * math.sin(math.pi * math.clamp(u, 0, 1)) ^ 0.7
								return V3(wide * math.cos(a), 2 + (top - 2) * u, wide * math.sin(a) - 2 * u)
							end, function(u)
								return 0.06 + 0.3 * u
							end, function(u)
								return math.clamp(u, 0, 1) ^ 1.5 * ramp(s, 0.18, 0.4)
							end)
						end
						lampAt(pos + V3(0, 0, 2))
						lamp.Color, lamp.Brightness = GOLD, 0.5
						cam(
							path({ { 0, V3(3.2, 1.7, 10.5) }, { 0.65, V3(2.2, 1.4, 9) } }, s),
							path({ { 0, V3(0.4, 7.6, 0) }, { 0.35, V3(0.6, 8.6, 0) }, { 0.65, V3(0.6, 12.5, 0) } }, s):Lerp(
								pos,
								0.8 * fly * fly
							), -- it looks after the star
							58,
							t,
							Times.THROW,
							0.5
						)
						return
					end
					lady.stand(FACE, "RollThrow", 1.2) -- small under it, she looks after it
					seed.hide()
					for _, silk in silks do
						silk.hide()
					end
					for _, spiral in spirals do
						spiral.hide()
					end
					local open = ramp(t, Times.BLOOM + 0.02, Times.BLOOM + 0.4)
					open = 0.25 + 0.75 * (1 + 2.7 * (open - 1) ^ 3 + 1.7 * (open - 1) ^ 2) -- a little too far, and back
					local stage_, beat = 0, Times.BLOOM
					for k = 1, best do
						if t >= Times.Beat(k) then
							stage_, beat = k, Times.Beat(k)
						end
					end
					local kick = 1 - ramp(t, beat, beat + 0.32)
					local colour = if stage_ == 0 then rgb(255, 224, 160) else hue(stage_)
					colour = colour:Lerp(WHITE, 0.5 * kick)
					local fall = if T then ramp(t, T.FALL - 0.2, T.FALL) else 0 -- it draws in before it drops
					local size = (0.95 + 0.13 * stage_ + 0.22 * kick) * open * (1 - 0.45 * fall)
					star(SKY_STAR, size, 0, colour)
					halo(SKY_STAR - V3(0, 0, 8), 48 * size, 48 * size, 0, 0.3, colour)
					flare(SKY_STAR - V3(0, 0, 6), 60 * size, 60 * size, 0, 0.6 + 0.3 * kick, colour)
					heart(SKY_STAR + V3(0, 0, 5), 13 * size, 13 * size, math.pi / 4, 0.35 + 0.65 * kick, colour, 0.6)
					lampAt(V3(0, 22, -16))
					lamp.Color, lamp.Brightness = colour, 0.7 * open
					local c = t - Times.BLOOM
					cam(
						path({ { 0, V3(0, 3, 32) }, { 2, V3(0, 3.4, 29) } }, hold(c, 0, 2)),
						path({ { 0, V3(0, 31, -30) }, { 2, V3(0, 32, -30) } }, hold(c, 0, 2)),
						60,
						t,
						Times.BLOOM,
						0.75
					)
				end,
			},
			{ -- 4: it falls into the floor
				from = math.huge,
				enter = outside,
				step = function(t)
					local s = t - T.FALL
					local colour = hue(best)
					around(1)
					local fall = ramp(s, 0, Times.HIT)
					local at = SKY_STAR * (1 - fall ^ 1.6)
					local y, z = at.Y, at.Z
					local hit = s >= Times.HIT
					local after = ramp(s, Times.HIT, Times.HIT + 0.45)
					if not hit then
						lady.stand(FACE, "RollThrow", 1.2) -- until the light of the landing covers her
						star(at, 0.6 - 0.38 * fall, 9 * s, colour)
					else
						starA.hide()
						starB.hide()
					end
					flare(
						V3(0, y + 0.5, z + 0.5),
						if hit then 26 - 10 * after else 15,
						if hit then 26 - 10 * after else 15,
						3 * t,
						1,
						colour,
						0.5
					)
					shaft(V3(0, y + 13, z), 8 + 3 * after, 48, 0, 0.7 * (1 - 0.5 * after), colour)
					core(V3(0, y + 13, z + 0.5), 2.4, 48, 0, 1 - 0.6 * after, colour, 0.6)
					halo(V3(0, 1.5, -1), 20, 8, 0, 0.35 * ramp(s, Times.HIT, Times.HIT + 0.06), colour)
					floor(t, T.FALL + Times.HIT, colour)
					lampAt(V3(0, math.max(y, 3), 2))
					lamp.Color, lamp.Brightness = colour, if hit then 1.2 - 0.6 * after else 0.6
					cam(V3(0, 8.4, 25 - 1.5 * s), V3(0, 4.6, -2), 52, t, T.FALL, 0.45)
				end,
			},
			{ -- 5: what rises out of it
				from = math.huge,
				enter = outside,
				step = function(t)
					local s = t - T.DIE
					local colour = hue(best)
					around(1)
					floor(t, T.FALL + Times.HIT, colour)
					lamp.Color = colour
					if #dice > 1 then
						lady.stand(FACE, "RollGive", 0.8 * s)
						local n = #dice
						for i, die in dice do
							local a = rad(90 + 360 / n * (i - 1)) -- the best one in front
							local out = V3(math.cos(a), 0, math.sin(a))
							local from = 0.1 + 0.08 * (i - 1)
							local u = ramp(s, from, from + 0.5)
							local home = out * 10.8 + V3(0, 2.6, 0)
							local sky_ = out * 24 + V3(0, 17, 0)
							local pos = sky_:Lerp(home, 1 - (1 - u) ^ 2) + V3(0, -5 * math.sin(math.pi * u), 0)
							if u > 0 then
								local bob = 0.25 * math.sin(3 * t + i)
								die.body.model:PivotTo(
									ORIGIN
										* CF(pos + V3(0, bob, 0))
										* turned(0, 5 * (1 - u) + 0.9 * s + i, 0)
										* turned(4 * (1 - u), 0, 0)
								)
								local gone = 1 - 0.75 * ramp(s, from + 0.3, from + 0.9)
								die.trail.put(function(k)
									local w = u * (0.35 + 0.65 * k)
									return sky_:Lerp(home, 1 - (1 - w) ^ 2) + V3(0, -5 * math.sin(math.pi * w), 0)
								end, function(k)
									return 0.1 + 1.1 * k
								end, function(k)
									return k * gone * 0.7
								end)
								die.glow(pos - V3(0, 1.5, 0.5), 7, 7, 0, 0.45 * u, die.hue)
							end
						end
						fling(t, V3(0, 5, 0), 0.22, 1.5, 0.1)
						lampAt(V3(0, 13, 3))
						lamp.Brightness = 0.35
						local c = hold(s, 0, 1.8)
						cam(
							path({ { 0, V3(0, 40, 21) }, { 2, V3(0, 36.5, 18.5) } }, c),
							V3(0, 1.6, 1),
							45,
							t,
							T.DIE,
							0.65
						)
						return
					end
					local up = ramp(s, 0, 0.65)
					up = up * up * (3 - 2 * up) -- with the camera, so it never leaves the picture
					local pos = V3(0, 2, 0):Lerp(DIE, up) + V3(0, 0.15 * math.sin(3 * s), 0)
					dice[1].body.model:PivotTo(
						ORIGIN
							* CF(pos)
							* turned(rad(42), 0, 0)
							* turned(0, rad(30) + 6 * (1 - ramp(s, 0, 0.9)) ^ 2 + 0.3 * s, 0)
					)
					local breath = 1 + 0.05 * math.sin(9 * s)
					halo(pos - V3(0, 0, 4), 15 * breath, 15 * breath, 0, 0.5, colour)
					flare(pos - V3(0, 0, 4.5), 20 * breath, 20 * breath, 0.25 * s, 0.3 + 0.07 * best, colour, 0.2)
					shaft(DIE - V3(0, 4, 6), 17, 60, 0, 0.55, colour)
					core(DIE - V3(0, 4, 6.5), 8, 60, 0, 0.45, colour, 0.35)
					for i, streak in streaks do -- rays that climb past it
						local u = (0.7 * s + i * 0.37) % 1
						local x = -8 + 16 * (i * 7 % 17) / 16
						streak(
							DIE + V3(x, -14 + 26 * u, -6.2),
							0.35 + 0.25 * (i % 3),
							11,
							0,
							0.75 * math.sin(math.pi * u),
							GOLD:Lerp(colour, 0.4),
							0.2
						)
					end
					for i, silk in silks do
						local side = i * 2 - 3
						silk.put(
							CF(DIE + V3(side * 6.5, side, -5)) * turned(0.5 * side, 0.8 * t + 2 * i, 0.3 * side),
							0.32
						)
					end
					lampAt(pos + V3(-3, 4, 6))
					lamp.Color, lamp.Brightness = colour:Lerp(WHITE, 0.6), 0.8
					local c = hold(s, 0, 1)
					cam(
						DIE + path({ { 0, V3(0, -6, 13.6) }, { 1.6, V3(0, -5, 11.6) } }, c),
						DIE + V3(0, 0.1, 0),
						46,
						t,
						T.DIE,
						0.65
					)
				end,
			},
			{ -- 6: only a Secret: the night comes, and she kneels under it
				from = math.huge,
				enter = function()
					outside()
					roofed(NIGHT.Sky)
					dice[1].body.model:ScaleTo(0.62)
					sea.part.Color = rgb(10, 12, 34)
					stars.put(CF(0, 40, -780), 2.2)
				end,
				step = function(t)
					local s = t - T.KNEEL
					local colour = hue(best)
					around(1)
					lady.stand(CF(3.6, 0, -1) * turned(0, rad(128), 0), "RollKneel", s)
					local pos = V3(-0.4, 8.3 + 0.2 * math.sin(2 * s), 0)
					for i, die in dice do
						if i == 1 then
							die.body.model:PivotTo(
								ORIGIN * CF(pos) * turned(rad(16), 0, 0) * turned(0, rad(30) + 0.7 * s, 0)
							)
						else
							die.body.model:PivotTo(CF(0, -3000, 0))
							die.glow(V3(), 0, 0, 0, 0)
						end
					end
					local breath = 1 + 0.06 * math.sin(4 * s)
					halo(pos - V3(0, 0, 3), 9 * breath, 9 * breath, 0, 0.5, colour)
					flare(pos - V3(0, 0, 2.5), 12 * breath, 12 * breath, 0.3 * s, 0.5, GOLD, 0.2)
					shaft(V3(0, 7, -27), 26, 26, 0, 0.3, rgb(255, 214, 130))
					core(V3(0, 7, -26.5), 13, 13, 0, 0.25 + 0.08 * math.sin(3 * s), JADE)
					floor(t, T.FALL + Times.HIT, GOLD)
					for i, streak in streaks do -- falling stars
						local u = (0.55 * s + i * 0.37) % 1
						local x, y = -120 + 25 * (i * 7 % 11) - 44 * u, 128 - 9 * (i % 5) - 33 * u
						streak(
							V3(x + 30, y, -120),
							5,
							30,
							rad(-53),
							math.sin(math.pi * u) * 0.9,
							rgb(255, 206, 130),
							0.3
						)
					end
					lampAt(pos + V3(-1, 1, 3))
					lamp.Color, lamp.Brightness = rgb(255, 200, 150), 0.6
					local c = hold(s, 0, 2.8)
					cam(
						path({ { 0, V3(1.2, 2.4, 19) }, { 3, V3(0.9, 2.9, 16.6) } }, c),
						path({ { 0, V3(0.6, 7.2, -2) }, { 3, V3(0.5, 7.8, -2) } }, c),
						50
					)
				end,
			},
		}

		-- Kit.shots puts the light of a shot at its cut; the throw and the bloom are one shot of it
		local step = kit.shots({ Light = { DAY, DUSK, DUSK, DUSK, NIGHT } }, sky, shots, function(t)
			for _, show in cards do
				show(V3(), 0, 0, 0, 0)
			end
			if particles then
				particles(t)
			end
		end)
		return function(t: number, dt: number)
			wall += dt
			if r.results and not T then
				known()
			end
			step(t)
		end
	end
end

-- API --------------------------------------------------------------------------------------------------------------

function EventRoll.Available(phase): boolean
	return (phase == nil or phase == "Lobby" or phase == "Ended") and ready and time() >= READY and dress() ~= nil
end

function EventRoll.Warm()
	if warmed then
		return
	end
	warmed = true
	ShowStage.Warm({ "Flare", "SoftGlow" })
	task.spawn(function()
		Kit.Load({
			Keys = function()
				return {
					"GteToll",
					"GteSilkA",
					"GteSilkB",
					"UrkStars",
					"UrkHills",
					"UrkHillsB",
					"AstStarA",
					"AstStarB",
					"AstPoint",
					"AstRing",
				}
			end,
			Cast = { "RB11" },
		}, 60)
		ready = true
	end)
end

function EventRoll.IsActive(): boolean
	return run ~= nil
end

function EventRoll.Start(opts)
	EventRoll.Abort()
	local reduced = opts.reduced == true or SettingsLogic.get("reducedMotion") == true
	local r = { opts = opts, results = nil, times = nil, stop = false, done = false, over = 0 }
	run = r
	local function done(aborted: boolean)
		if r.done then
			return
		end
		r.done = true
		if opts.onDone then
			task.defer(opts.onDone, aborted)
		end
	end
	local function clock(t: number, dt: number): (number?, number)
		local times = r.times
		if r.stop then
			return nil, 0
		elseif times == nil then -- the server has not answered yet; reduced motion waits under the black
			return math.min(t + dt, if reduced then 0.3 else Times.HOLD), math.huge
		end
		if reduced and t < times.DIE then
			return times.DIE, times.Total
		end
		t += dt
		if times.KNEEL and t >= times.Total and r.over < 0.3 then -- stays black until the film of the die has its curtain up
			r.over += dt
			done(false)
			return times.Total - 1e-3, times.Total
		end
		return t, times.Total
	end
	task.spawn(function()
		ShowStage.Play("EventRoll", math.huge, build(r), {
			origin = ORIGIN,
			black = 0.22,
			clock = clock,
			enter = function()
				MoveControls.Hold(r, true)
				if set then
					set.Parent = workspace
				end
				Kit.Enter()
			end,
			leave = function()
				Kit.Leave()
				if set then
					set.Parent = nil
				end
				MoveControls.Hold(r, false)
				done(r.stop)
			end,
		})
		if run == r then
			run = nil
		end
		done(true)
	end)
end

-- The answer of the server -> the seconds that are left.
function EventRoll.Known(result): number
	local r = run
	if r == nil then
		return 0
	end
	local list = type(result) == "table" and result.Results or nil
	if type(list) ~= "table" or #list == 0 then
		EventRoll.Abort()
		return 0
	end
	r.results = list
	local rank = Logic.RANK[(Logic.TopRarity(list))]
	return Times.Of(rank, #list > 1).Total + 1
end

function EventRoll.Abort()
	if run then
		run.stop = true
		run = nil
	end
end

-- The admin panel: a roll of made-up dice, one or ten. Gives nothing.
function EventRoll.Play(rarity: string, many: boolean, onDone)
	local of = {}
	for id, die in Display.Dice do
		of[die.Rarity] = of[die.Rarity] or {}
		table.insert(of[die.Rarity], id)
	end
	for _, ids in of do
		table.sort(ids)
	end
	local list = { { Id = if rarity == "Secret" then "S08" else of[rarity][1], Rarity = rarity } }
	if many then
		for i = 2, 10 do
			local kind = Data.ORDER[math.min(1 + i % 3, Logic.RANK[rarity])]
			table.insert(list, { Id = of[kind][1 + i % #of[kind]], Rarity = kind })
		end
	end
	if not dress() then
		return
	end
	EventRoll.Start({ onDone = onDone })
	EventRoll.Known({ Results = list })
end

return EventRoll
