-- The tools of a drop film (Play/DropFilms/<die id>.luau): meshes, actors, light and camera paths on a ShowStage. Everything is posed from the
-- film's own clock, so a shot looks the same at second t however the film got there (played, or skipped to).
--   Kit.Load(film, seconds)            yields until everything of that film is here and ready to be drawn, or the time is up
--   Kit.ramp(t, a, b)                  0..1
--   Kit.path(keys, t)                  { { time, value }, ... }: glides through the values, still at both ends; a value twice = a hold
--   Kit.Enter() / Kit.Leave()          the film's own lighting on, and everything back
--   Kit.hand(kit, name, side) -> put   a hand that can close
--   Kit.Grade(props)                   the light of a shot, see GRADE
--   Kit.Open(stage) -> kit
--     kit.piece(key, props?) -> { part, put(cf, scale?), hide() }     cf = foot of the model, from the middle of the stage
--     kit.block(size, colour, material?, props?) -> the same, for a plain part (cf = its centre)
--     kit.actor(look, scale?) -> { model, stand(cf, clip?, seconds?), walk(cf, studs, clip?, seconds?, weight?), mirror(on), bone(name) -> CFrame, hide(),
--       on(name) -> CFrame = where his feet would be if all of him hung stiff on that bone: for a piece modelled on him at rest }
--     kit.lamp(colour, range) -> light, put(pos)
--     kit.card(picture, colour, white?) = stage.card
--     kit.disc(picture, light?, colour?) -> { put(cf, studs, alpha?), hide() }     a picture (PICTURES) flat in the air, upright, seen from both sides; light 1 = it
--       glows on top of what is behind it, 0 = it covers it
--     kit.ripple() -> the same, rings of golden light, but its size counts like that of a piece: 1 = 6.4 studs across
--     kit.stream(n) -> { put(at(u), wide(u), alpha(u)), paint(colour) for a plain line of light instead of a red one, hide() }     a glowing ribbon of n pieces along a curve, u = 0..1
--     kit.shots(film, sky, { { from, enter(), step(t) }, ... }, always(t)) -> step(t)     at a cut everything above leaves the set
--     kit.words(text, colour, pos, size, from)     stays to the end
--     kit.skin(handle, picture, studs) -> Texture     a tiled picture on top of a block (PICTURES)
--     kit.sky({ { x, z, turn }, ... }) -> set(light, fire?)     far walls, 1900 studs wide, seen from inside: a glow on the horizon, clouds and
--       a moon, mirrored below for wet ground. light = the light of the shot with Sky, Glow, Cloud (Thin = how clear 0..1) and Moon = { wall, x, y, studs, colour, ring? } (Bare = no glow round it, for a camera far from the middle)
--       (Dry = true: no second moon below);
--       fire 0..1 = how much a blaze lights them
local AssetService = game:GetService("AssetService")
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Controllers = script.Parent.Parent.Parent
local BossClipLogic = require(Controllers.BossClipLogic)
local BossClips = require(Controllers.BossClips)
local BossWalk = require(Controllers.BossWalk)
local EnemyRig = require(Controllers.EnemyRig)
local UiKit = require(Controllers.UiKit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LoadQueue = require(Shared:WaitForChild("LoadQueue"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Meshes = require(script.Parent.Meshes)

local make = UiKit.make
local GONE = CFrame.new(0, -3000, 0)
local WORKERS, TRIES = 12, 4
local SKY = Vector3.new(1900, 1400, 1)
local PICTURES = { -- tools/film/textures.py
	Road = 78679446470338,
	Water = 113536404519152,
	Clouds = 97707162981608,
	Ripple = 121916830473230,
	Swirl = 92148647209473,
	Hole = 130866945772661,
	Streak = 112583221418494,
}
local BLACK, WHITE, EMBER, AMBER =
	Color3.new(0, 0, 0), Color3.new(1, 1, 1), Color3.fromRGB(255, 84, 20), Color3.fromRGB(255, 168, 60)

local Kit = {}

function Kit.ramp(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end

function Kit.path(keys, t: number)
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2]
	elseif t >= keys[n][1] then
		return keys[n][2]
	end
	local i = 1
	while keys[i + 1][1] <= t do
		i += 1
	end
	local function speed(k)
		if k == 1 or k == n then
			return keys[1][2] * 0
		end
		return (keys[k + 1][2] - keys[k - 1][2]) / (keys[k + 1][1] - keys[k - 1][1])
	end
	local a, b = keys[i], keys[i + 1]
	local w = b[1] - a[1]
	local u = (t - a[1]) / w
	local u2, u3 = u * u, u * u * u
	return a[2] * (2 * u3 - 3 * u2 + 1)
		+ speed(i) * (w * (u3 - 2 * u2 + u))
		+ b[2] * (3 * u2 - 2 * u3)
		+ speed(i + 1) * (w * (u3 - u2))
end

-- Meshes -----------------------------------------------------------------------------------------------------------

local templates: { [string]: MeshPart } = {}

local function picture(name: string): string
	return "rbxassetid" .. "://" .. PICTURES[name]
end

local function fetch(key: string): boolean
	if templates[key] then
		return true
	end
	local info = Meshes[key]
	local ok, part = pcall(function()
		return AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid" .. "://" .. info.Id))
	end)
	if not ok then
		return false
	end
	part.Name = key
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
	part.CFrame = GONE
	if info.Image ~= 0 then
		part.TextureID = "rbxassetid" .. "://" .. info.Image
	end
	templates[key] = part
	return true
end

-- As in Effects/FxLib: the engine readies a mesh for drawing only once it is on screen, preloaded or not, and the first shots stay empty until
-- then. So everything of a film stands before the camera from the moment it is fetched, each a dot too faint to see.
local DOT_SECONDS, READY_AFTER = 40, 6
local shown: { [string]: number } = {} -- by mesh key or look: since when

local function show(film)
	local parts, models = {}, {}
	for _, key in film.Keys() do
		if templates[key] and not shown[key] then
			shown[key] = os.clock()
			local part = templates[key]:Clone()
			part.Size *= 0.05 / math.max(part.Size.X, part.Size.Y, part.Size.Z)
			part.Transparency = 0.97
			part.Parent = workspace
			table.insert(parts, part)
		end
	end
	for _, look in film.Cast do
		local template = if shown[look] then nil else EnemyRig.Model(look)
		if template then
			shown[look] = os.clock()
			local model = template:Clone()
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
					d.Transparency = math.max(d.Transparency, 0.97)
				end
			end
			model:ScaleTo(0.01)
			model.Parent = workspace
			table.insert(models, model)
		end
	end
	if #parts + #models == 0 then
		return
	end
	local follow = RunService.RenderStepped:Connect(function()
		local eye, at = workspace.CurrentCamera.CFrame, {}
		for i in parts do
			at[i] = eye * CFrame.new((i / #parts - 0.5) * 5, -1, -12)
		end
		workspace:BulkMoveTo(parts, at, Enum.BulkMoveMode.FireCFrameChanged)
		for i, model in models do
			model:PivotTo(eye * CFrame.new(i - 2, 1, -12))
		end
	end)
	task.delay(DOT_SECONDS, function()
		follow:Disconnect()
		for _, list in { parts, models } do
			for _, dot in list do
				dot:Destroy()
			end
		end
	end)
end

function Kit.Load(film, seconds: number)
	local keys = film.Keys()
	local waiting = true
	local untilTime = os.clock() + seconds
	task.spawn(function()
		LoadQueue.Run(keys, WORKERS, TRIES, fetch)
		for _, look in film.Cast do
			while EnemyRig.Model(look) == nil and os.clock() < untilTime do -- a new server is still fetching the bosses
				task.wait(0.5)
			end
		end
		show(film)
		local parts = {}
		for _, key in keys do
			table.insert(parts, templates[key])
		end
		for name in PICTURES do
			table.insert(parts, picture(name))
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, parts)
		local last = 0
		for _, list in { keys, film.Cast } do
			for _, name in list do
				last = math.max(last, shown[name] or 0)
			end
		end
		task.wait(last + READY_AFTER - os.clock())
		waiting = false
	end)
	while waiting and os.clock() < untilTime do
		task.wait()
	end
end

-- Light ------------------------------------------------------------------------------------------------------------

local GRADE = {
	Ambient = Color3.fromRGB(120, 105, 120), -- light on everything
	Sun = 0, -- Lighting.Brightness
	Exposure = 0,

	Fog = Color3.fromRGB(26, 15, 26),
	Density = 0.3, -- of the haze
	Tint = Color3.new(1, 1, 1),
	Contrast = 0.08,
	Saturation = 0.05,
	Bloom = 0.6,
	Focus = 0, -- studs to what is sharp; 0 = everything is
	Sharp = 12, -- studs around it
	Blur = 0.6,
}
local LIGHT = {
	"Ambient",
	"OutdoorAmbient",
	"Brightness",
	"ClockTime",
	"ExposureCompensation",
	"FogEnd",
	"GlobalShadows",
	"EnvironmentDiffuseScale",
	"EnvironmentSpecularScale",
}
local AIR = { "Color", "Decay", "Density", "Glare", "Haze", "Offset" }
local before, own = nil, nil

local front = {} -- the bars and words of the film that is on: they come and go under the black, never over the menu

function Kit.Leave()
	for _, thing in front do
		thing.Visible = false
	end
	if before == nil then
		return
	end
	for obj, props in before do
		for name, value in props do
			obj[name] = value
		end
	end
	for _, obj in own do
		obj:Destroy()
	end
	before, own = nil, nil
end

function Kit.Enter()
	Kit.Leave()
	before, own = {}, {}
	local function keep(obj, names)
		before[obj] = {}
		for _, name in names do
			before[obj][name] = obj[name]
		end
	end
	keep(Lighting, LIGHT)
	for _, obj in Lighting:GetChildren() do
		if obj:IsA("PostEffect") then
			keep(obj, { "Enabled" })
			obj.Enabled = false
		elseif obj:IsA("Sky") then
			keep(obj, { "StarCount", "CelestialBodiesShown" })
			obj.StarCount, obj.CelestialBodiesShown = 0, false
		end
	end
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		keep(air, AIR)
		before[air].Density = nil -- the stage puts that one back itself
	else
		air = make("Atmosphere", {}, Lighting)
		own.air = air
	end
	-- noon with the sun off: the hour lights the haze, and the engine needs a second to follow a change of it
	Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows = 12, 1e5, false
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0, 0
	own.colour = make("ColorCorrectionEffect", { Name = "FilmColour" }, Lighting)
	own.bloom = make("BloomEffect", { Name = "FilmBloom", Size = 30, Threshold = 1.1 }, Lighting)
	own.lens = make("DepthOfFieldEffect", { Name = "FilmLens", Enabled = false }, Lighting)
	for _, thing in front do
		if thing.Name == "Bar" then
			thing.Visible = true
		end
	end
end

function Kit.Grade(props: { [string]: any })
	if own == nil then
		return
	end
	local function get(name)
		local v = props[name]
		return if v == nil then GRADE[name] else v
	end
	Lighting.Ambient, Lighting.OutdoorAmbient = get("Ambient"), get("Ambient")
	Lighting.Brightness, Lighting.ExposureCompensation = get("Sun"), get("Exposure")
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	air.Color, air.Decay, air.Density = get("Fog"), get("Fog"), get("Density")
	air.Haze, air.Glare, air.Offset = 0, 0, 0
	own.colour.TintColor, own.colour.Contrast, own.colour.Saturation = get("Tint"), get("Contrast"), get("Saturation")
	own.bloom.Intensity = get("Bloom")
	own.lens.Enabled = get("Focus") > 0
	own.lens.FocusDistance, own.lens.InFocusRadius = get("Focus"), get("Sharp")
	own.lens.FarIntensity, own.lens.NearIntensity = get("Blur"), get("Blur") * 0.6
end

-- A hand of joints (meshes <name>PalmL, Finger1 ... Thumb2; tools/dice_props/YOT.py) -> put(wrist, scale, curl, spread): it reaches up and its
-- inside looks to -Z; side 1 = its thumb towards +X, -1 = towards -X; curl in degrees at every joint, spread between the fingers.
function Kit.hand(kit, name: string, side: number)
	local V, turned, rad = CFrame.new, CFrame.Angles, math.rad
	local palm = kit.piece(name .. if side > 0 then "PalmL" else "PalmR")
	local joints = {}
	for f = 1, 4 do
		joints[f] = { kit.piece(name .. "Finger1"), kit.piece(name .. "Finger2"), kit.piece(name .. "Finger3") }
	end
	local thumb = { kit.piece(name .. "Thumb1"), kit.piece(name .. "Thumb2") }
	return function(at: CFrame, s: number, curl: number, spread: number)
		palm.put(at, s)
		for f, j in joints do
			local k = s * ({ 0.94, 1.06, 1, 0.86 })[f]
			local c = rad(curl * (0.92 + 0.05 * f))
			local cf = at
				* V(side * (3.75 - 2.5 * (f - 1)) * s, 10 * s, 0.1 * s)
				* turned(0, 0, rad((2.5 - f) * -spread * side))
				* turned(-c, 0, 0)
			j[1].put(cf, k)
			cf *= V(0, 5.4 * k, 0) * turned(-c * 1.05, 0, 0)
			j[2].put(cf, k)
			cf *= V(0, 3.9 * k, 0) * turned(-c * 0.8, 0, 0)
			j[3].put(cf, k)
		end
		local cf = at
			* V(side * 3.9 * s, 4.6 * s, -1.2 * s)
			* turned(0, 0, rad(-46 * side))
			* turned(rad(-curl * 0.8), 0, 0)
		thumb[1].put(cf, s)
		thumb[2].put(cf * V(0, 4.6 * s, 0) * turned(rad(-curl * 0.6), 0, rad(16 * side)), s)
	end
end

-- The set ----------------------------------------------------------------------------------------------------------

function Kit.Open(stage)
	local kit = {}
	local made = {} -- what kit.clear() takes off the set
	front = {}

	local function handle(part: BasePart, centre: Vector3, base: Vector3)
		local size: any = 1
		return {
			part = part,
			put = function(cf: CFrame, scale: (number | Vector3)?)
				local s: any = scale or 1
				if s ~= size then
					size = s
					part.Size = base * s
				end
				part.CFrame = stage.origin * cf * CFrame.new(centre * s)
			end,
			hide = function()
				part.CFrame = GONE
			end,
		}
	end

	function kit.piece(key: string, props)
		local info, template = Meshes[key], templates[key]
		-- a mesh that did not come in time leaves an invisible part: the film goes on without it
		local part = if template then template:Clone() else make("MeshPart", { Transparency = 1, Anchored = true })
		part.Size = info.Size
		for name, value in props or {} do
			part[name] = value
		end
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CFrame = GONE
		part.Parent = stage.folder
		local piece = handle(part, info.Centre, info.Size)
		table.insert(made, piece.hide)
		return piece
	end

	local function plain(size: Vector3, colour: Color3, material: Enum.Material?, props)
		local part = make("Part", {
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Color = colour,
			Material = material or Enum.Material.SmoothPlastic,
			Size = size,
			CFrame = GONE,
		})
		for name, value in props or {} do
			part[name] = value
		end
		part.Parent = stage.folder
		return handle(part, Vector3.zero, size)
	end

	function kit.block(size: Vector3, colour: Color3, material: Enum.Material?, props)
		local block = plain(size, colour, material, props)
		table.insert(made, block.hide)
		return block
	end

	function kit.lamp(colour: Color3, range: number)
		local host = kit.block(Vector3.one * 0.2, BLACK, nil, { Transparency = 1 })
		local light = make("PointLight", { Color = colour, Range = range, Brightness = 0, Shadows = false }, host.part)
		return light, function(pos: Vector3)
			host.put(CFrame.new(pos))
		end
	end

	function kit.card(texture: string, colour: Color3, white: number?)
		local card = stage.card(texture, colour, white)
		table.insert(made, function()
			card(Vector3.zero, 0, 0, 0, 0)
		end)
		return card
	end

	local function sheet(name: string, light: number)
		return {
			Texture = picture(name),
			TextureMode = Enum.TextureMode.Stretch,
			TextureSpeed = 0,
			LightEmission = light,
			LightInfluence = 0,
			Brightness = 1 + light,
			CurveSize0 = 0,
			CurveSize1 = 0,
			Enabled = false,
		}
	end

	local DOWN = CFrame.Angles(0, 0, -math.pi / 2) -- the X axis of both ends runs along the beam, or it is not drawn
	function kit.disc(name: string, light: number?, colour: Color3?)
		local host = plain(Vector3.one * 0.2, BLACK, nil, { Transparency = 1 }).part
		local a, b = make("Attachment", {}, host), make("Attachment", {}, host)
		local beam = make("Beam", sheet(name, light or 1), host)
		beam.Attachment0, beam.Attachment1, beam.Segments = a, b, 1
		beam.Color = ColorSequence.new(colour or WHITE)
		local disc = {}
		function disc.put(cf: CFrame, wide: number, alpha: number?)
			local seen = math.min(alpha or 1, 1)
			beam.Enabled = wide > 0.05 and seen > 0.01
			if beam.Enabled then
				host.CFrame = stage.origin * cf
				a.CFrame, b.CFrame = CFrame.new(0, wide / 2, 0) * DOWN, CFrame.new(0, -wide / 2, 0) * DOWN
				beam.Width0, beam.Width1 = wide, wide
				beam.Transparency = NumberSequence.new(1 - seen)
			end
		end
		function disc.hide()
			beam.Enabled = false
		end
		table.insert(made, disc.hide)
		return disc
	end

	function kit.ripple()
		local disc = kit.disc("Ripple", 1, Color3.fromRGB(255, 204, 138))
		return {
			put = function(cf: CFrame, scale: number?, alpha: number?)
				disc.put(cf, 7 * (scale or 1), alpha) -- the outermost ring lies a little inside the picture
			end,
			hide = disc.hide,
		}
	end

	function kit.stream(n: number)
		local host = plain(Vector3.one * 0.2, BLACK, nil, { Transparency = 1, CFrame = stage.origin }).part
		local joints, beams = {}, {}
		for i = 0, n do
			joints[i] = make("Attachment", {}, host)
		end
		for i = 1, n do
			local beam = make("Beam", sheet("Streak", 1), host)
			beam.Attachment0, beam.Attachment1, beam.Segments, beam.FaceCamera = joints[i - 1], joints[i], 6, true
			beams[i] = beam
		end
		local stream = {}
		function stream.put(at: (number) -> Vector3, wide: (number) -> number, alpha: (number) -> number)
			for i = 0, n do
				local u = i / n
				local way = at(u + 0.004) - at(u - 0.004)
				joints[i].CFrame = CFrame.lookAlong(at(u), way) * CFrame.Angles(0, math.pi / 2, 0) -- its X axis runs along the curve
			end
			for i, beam in beams do
				local from, to = (i - 1) / n, i / n
				local a, b = alpha(from), alpha(to)
				beam.Enabled = a + b > 0.02
				if beam.Enabled then
					local curve = (joints[i].Position - joints[i - 1].Position).Magnitude / 3
					beam.CurveSize0, beam.CurveSize1 = curve, curve
					beam.Width0, beam.Width1 = wide(from), wide(to)
					beam.Transparency = NumberSequence.new(1 - math.clamp(a, 0, 1), 1 - math.clamp(b, 0, 1))
				end
			end
		end
		function stream.paint(colour: Color3)
			for _, beam in beams do
				beam.Color, beam.Texture = ColorSequence.new(colour), ""
			end
		end
		function stream.hide()
			for _, beam in beams do
				beam.Enabled = false
			end
		end
		table.insert(made, stream.hide)
		return stream
	end

	function kit.shots(film, sky, shots, always)
		local current = nil
		return function(t: number)
			local n = 1
			while shots[n + 1] and t >= shots[n + 1].from do
				n += 1
			end
			if current ~= n then
				current = n
				for _, hide in made do
					hide()
				end
				sky(film.Light[n])
				Kit.Grade(film.Light[n])
				shots[n].enter()
			end
			always(t)
			shots[n].step(t)
		end
	end

	function kit.skin(block, name: string, studs: number)
		return make("Texture", {
			Face = Enum.NormalId.Top,
			Texture = picture(name),
			StudsPerTileU = studs,
			StudsPerTileV = studs,
		}, block.part)
	end

	function kit.sky(rows)
		local walls = {}
		local shine, ray = stage.card("SoftGlow", WHITE)
		for i, row in rows do
			local wall, side = plain(SKY, BLACK, Enum.Material.Neon), math.abs(row[3]) == 90
			wall.put(CFrame.new(row[1], 0, row[2]) * CFrame.Angles(0, math.rad(row[3]), 0))
			local face = make("SurfaceGui", {
				Face = Enum.NormalId.Back,
				LightInfluence = 0,
				SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
				PixelsPerStud = 0.5,
				ZOffset = -600, -- drawn before everything see-through that stands in front of it
			}, wall.part)
			local paint = make("Frame", {
				BackgroundColor3 = WHITE,
				BorderSizePixel = 0,
				Size = UDim2.fromScale(1, 1),
			}, face)
			local w = { part = wall.part, fade = make("UIGradient", { Rotation = 90 }, paint), moons = {}, clouds = {} }
			for half = 0, 1 do
				local moon = make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					BorderSizePixel = 0,
					ZIndex = 2,
				}, face)
				make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, moon)
				w.moons[half + 1] = { disc = moon, ring = make("UIStroke", { Thickness = 3 }, moon) }
				w.clouds[half + 1] = make("ImageLabel", {
					BackgroundTransparency = 1,
					Image = picture("Clouds"),
					-- the side walls mirror it, so that the clouds meet in the corners
					ImageRectOffset = Vector2.new(if side then 1024 else 0, 0),
					ImageRectSize = Vector2.new(if side then -1024 else 1024, 1024),
					Position = UDim2.fromScale(0, half / 2),
					Size = UDim2.fromScale(1, 0.5),
					Rotation = 180 * half,
					ZIndex = 3,
				}, face)
			end
			walls[i] = w
		end
		return function(light, fire: number?)
			local blaze = fire or 0
			local high, glow = light.Sky:Lerp(EMBER, blaze * 0.35), light.Glow:Lerp(AMBER, blaze)
			local colours = ColorSequence.new({ -- the lower half is what wet ground shows
				ColorSequenceKeypoint.new(0, high),
				ColorSequenceKeypoint.new(0.3, high:Lerp(glow, 0.25)),
				ColorSequenceKeypoint.new(0.5, glow),
				ColorSequenceKeypoint.new(0.7, high:Lerp(glow, 0.25)),
				ColorSequenceKeypoint.new(1, high),
			})
			local cloud = light.Cloud and light.Cloud:Lerp(AMBER, blaze * 0.8)
			local moon = light.Moon
			for i, w in walls do
				w.fade.Color = colours
				w.part.Color = high:Lerp(glow, 0.25):Lerp(BLACK, 0.2) -- the engine drops the picture now and then, for half a second
				for half = 1, 2 do
					local m, c = w.moons[half], w.clouds[half]
					c.Visible = cloud ~= nil
					c.ImageColor3 = cloud or BLACK
					c.ImageTransparency = light.Thin or 0
					m.disc.Visible = moon ~= nil and moon[1] == i and not (half == 2 and light.Dry)
					if m.disc.Visible then
						local y = moon[3] / SKY.Y
						m.disc.Position = UDim2.fromScale(0.5 + moon[2] / SKY.X, if half == 1 then 0.5 - y else 0.5 + y)
						m.disc.Size = UDim2.fromOffset(moon[4] / 2, moon[4] / 2)
						m.disc.BackgroundColor3 = moon[5]
						m.ring.Enabled = moon[6] ~= nil
						m.ring.Color = moon[6] or BLACK
					end
				end
			end
			if moon and not light.Bare then
				local row = rows[moon[1]]
				ray.Color = ColorSequence.new(moon[6] or moon[5])
				shine(
					(CFrame.new(row[1], 0, row[2]) * CFrame.Angles(0, math.rad(row[3]), 0) * CFrame.new(
						moon[2],
						moon[3],
						8
					)).Position * 0.6, -- nearer and smaller: it turns to the camera, and at the wall half of it would stand behind the wall
					moon[4] * 2.04,
					moon[4] * 2.04,
					0,
					0.5
				)
			else
				shine(Vector3.zero, 0, 0, 0, 0)
			end
		end
	end

	function kit.actor(look: string, scale: number?)
		local big = scale or 1
		local rig = EnemyRig.New("Boss", stage.folder, Worlds.Looks[look].Model, nil, look)
		if rig == nil then -- his model is not here yet: the film plays without him
			local function none() end
			return {
				stand = none,
				walk = none,
				hide = none,
				mirror = none,
				bone = function()
					return CFrame.new(0, 8, 0)
				end,
				on = function()
					return CFrame.identity
				end,
			}
		end
		for _, p in rig.model:GetDescendants() do
			if p:IsA("BasePart") then
				p.CastShadow = false
			end
		end
		if big ~= 1 then
			rig.model:ScaleTo(big)
		end
		local actor = { model = rig.model, tall = (rig.model:GetAttribute("Height") or 12) * big }
		local upside = false
		local rest = {}
		for name, bone in rig.bones do
			rest[name] = bone.TransformedWorldCFrame:ToObjectSpace(rig.model:GetPivot())
		end
		local function step(cf: CFrame, distance: number, still: boolean, poses)
			local at = stage.origin * cf
			EnemyRig.Step(rig, distance / big, at.Position, at.Position + at.LookVector, still, poses)
			if big ~= 1 then -- the engine scales where a bone rests, not how far a pose moves it
				for _, list in { rig.bones, rig.twins } do -- the twins move what glows on him
					for _, bone in list do
						bone.Transform += bone.Transform.Position * (big - 1)
					end
				end
			end
			if upside then -- his image in the wet road
				local g = CFrame.lookAlong(at.Position, at.LookVector)
				rig.model:PivotTo(g * CFrame.Angles(0, 0, math.pi) * g:Inverse() * rig.model:GetPivot())
			elseif math.abs(cf.UpVector.Y) < 0.999 then
				local flat = at.LookVector * Vector3.new(1, 0, 1) -- the rig itself stays upright
				rig.model:PivotTo(at * CFrame.lookAlong(at.Position, flat):Inverse() * rig.model:GetPivot())
			end
		end
		local function acting(clipName: string?, seconds: number?, weight: number)
			local clip = if clipName then BossClips.Get(`{rig.model.Name}_{clipName}`) else nil
			return if clip
				then {
					poses = BossWalk.PoseClip(
						clip,
						BossClipLogic.Frame(clip, math.clamp(seconds or 0, 0, clip.Duration))
					),
					weight = weight,
				}
				else nil
		end
		function actor.stand(cf: CFrame, clipName: string?, seconds: number?)
			step(cf, 0, true, acting(clipName, seconds, 1))
		end
		function actor.walk(cf: CFrame, studs: number, clipName: string?, seconds: number?, weight: number?)
			step(cf, studs, false, acting(clipName, seconds, weight or 0))
		end
		function actor.mirror(on: boolean)
			upside = on
		end
		function actor.bone(name: string): CFrame -- from the middle of the stage
			local bone = rig.bones[name]
			return if bone then stage.origin:ToObjectSpace(bone.TransformedWorldCFrame) else CFrame.new(0, 8, 0)
		end
		function actor.on(name: string): CFrame
			return if rest[name] then actor.bone(name) * rest[name] else CFrame.identity
		end
		function actor.hide()
			rig.model:PivotTo(GONE)
		end
		table.insert(made, actor.hide)
		return actor
	end

	function kit.words(text: string, colour: Color3, pos: UDim2, size: UDim2, from: number)
		local label = stage.text({
			Text = text,
			TextColor3 = colour,
			Position = pos,
			Size = UDim2.fromScale(size.X.Scale * 1.2, size.Y.Scale * 1.2),
			TextTransparency = 1,
			Visible = false,
		})
		local edge = label:FindFirstChildOfClass("UIStroke")
		edge.Transparency = 1
		stage.at(from, function()
			label.Visible = true
			local come = TweenInfo.new(if stage.reduced then 0.01 else 0.5, Enum.EasingStyle.Quint)
			TweenService:Create(label, come, { Size = size, TextTransparency = 0 }):Play()
			TweenService:Create(edge, come, { Transparency = 0 }):Play()
		end)
		table.insert(front, label)
	end

	for y = 0, 1 do -- cinema bars
		local bar = make("Frame", {
			Name = "Bar",
			Visible = false,
			AnchorPoint = Vector2.new(0, y),
			Position = UDim2.fromScale(0, y),
			Size = UDim2.fromScale(1, 0.1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 10,
		}, stage.gui)
		table.insert(front, bar)
	end
	return kit
end

return Kit
