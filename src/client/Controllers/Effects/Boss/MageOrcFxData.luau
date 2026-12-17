--!strict
-- Pure data and maths behind MageOrcFx (Mage Orc W1B2, kit HexWarlord, look "W1B2"): palette, per-ability beats (timing, Feel calls),
-- the kit-replay converter (KitDump data -> EmitterLayers specs) with the per-ability replay steps, budgets and curves. Roblox-light
-- (no workspace) so tests/luau checks budgets, texture keys and beat coverage headless. Effects scale from the model height
-- (Worlds.TargetHeight.Boss = 15 studs; the art sheets draw a 17 stud boss: SHEET = 52 / 17). docs/BOSS_VFX_MAGEORC.md.
--
-- Look (rebuilt 2026-12-16 from the mockups): every hero shape is a flat-shaded FACETED mesh / sprite ring (thorn rings, diamond shards,
-- icosphere meteors, crystal spikes, a faceted dome); particle emitters only carry sparks, embers and motes (Data.Sparks + 2 kit steps).
-- Sizes: ground / board effects in CELLS (Data.Cells), boss-attached effects as a factor of the boss height capped in cells (Data.BossSizes).
--
-- The remaining kit replay (sparks) is a port of the owner's kit place ("A Ton Of VFX.rbxl"): Boss/KitDump/MageOrc_<Effect>.luau hold every emitter / beam /
-- mesh part / light of the kit effect (all properties, kit asset ids swapped for our FxTextures keys). The kit has no scripts, so
-- its timing is: Rate while enabled (a loop) and EmitCount (one burst on demand). Data.Plan turns a dump + a Step into pooled
-- EmitterLayers plays that keep those numbers, scaled by k (game studs / kit studs), and counts every clamp it had to make.
local Data = {}

local hex = Color3.fromHex

Data.Variant = "CursedKing" -- the boss variant / kit HexWarlord
Data.Look = "W1B2"
Data.Abilities = table.freeze({ "GravityHymn", "RaiderCall", "HellfireMeteor", "WarChant", "HexBarrier" })
Data.ObjectKinds = table.freeze({ "GravityRune", "MeteorCore", "RitualTotem" })
Data.BossHeight = 15 -- Worlds.TargetHeight.Boss
Data.SHEET = 15 / 17 -- sheet scale: a size authored for the 17 stud boss of the mockups, in this game's studs, is x this (0.88)
Data.CELL = 6 -- Layout.CELL_SIZE (studs between cell centres)

Data.Palette = table.freeze({
	Violet = hex("#7E42FF"),
	Purple = hex("#9B30FF"),
	Core = hex("#2A0F4A"),
	Cloak = hex("#3A2A45"),
	Cyan = hex("#3FF0E6"),
	Chant = hex("#27D6FF"),
	Orange = hex("#FF6A00"),
	Red = hex("#FF2A00"),
	Rune = hex("#FF4A1A"),
	WhiteHot = hex("#FFD23A"),
	Bone = hex("#E8C3A8"),
	Wood = hex("#4A3426"),
	Smoke = hex("#4B6B3A"),
	SmokeDark = hex("#2E4A24"),
	Skin = hex("#5B5F47"),
	White = hex("#FFFFFF"),
	Crater = hex("#1A0C12"),
	Teal = hex("#2F6B6B"),
	Pebble = hex("#4B2A9A"),
	Hole = hex("#1A0F2A"),
	Raider = hex("#7FD63A"),
	RaiderRim = hex("#3CFF3A"),
	Flame = hex("#FFF2C0"),
	Rim = hex("#C060FF"),
	Sky0 = hex("#5A0A1E"),
	Sky1 = hex("#8B1230"),
})
local P = Data.Palette

-- Mesh keys (FxMeshes, existing pooled meshes) the module draws with: tests check they exist.
-- Fx_Orb = faceted icosphere, Fx_Diamond = diamond shard, W2_FloorSpike* = crystal spikes, W2_ShellShard* = triangular shards,
-- W2_DomeShell = faceted dome, Fx_E11_ScytheArc = crescent blade, Fx_Star8 = flat starburst, Fx_Ring / FxShared_Disc = flat ring / disc.
Data.Meshes = table.freeze({
	"Fx_Orb",
	"Fx_Ring",
	"Fx_Diamond",
	"Fx_Star8",
	"Fx_E11_ScytheArc",
	"FxShared_Disc",
	"W2_DomeShell",
	"W2_FloorSpikeS",
	"W2_FloorSpikeM",
	"W2_FloorSpikeL",
	"W2_ShellShardA",
	"W2_ShellShardB",
	"FxShared_RockChipA",
	"FxShared_RockChipB",
})

-- Own sprites (python tools/enemies/w1/gen_mageorc_sprites.py, uploaded to group 33284082, one FxTextures line each).
Data.TEX = table.freeze({
	SpikeRing = "FxTex_MO_SpikeRing", -- 24 flat thorns round a band: thorn rings, holes, roar rings, the raider disc
	RuneSeal = "FxTex_MO_RuneSeal", -- double ring, 4 compass diamonds, ticks, diamond-in-square: marker rings, sigils, floor runes
	CrackWeb = "FxTex_MO_CrackWeb", -- branching jagged cracks: lava cracks, crater webs, tile cracks
	Ridge = "FxTex_MO_Ridge", -- low-poly ridge silhouette: the crimson sky band of Hellfire Meteor
})
Data.Uploads = table.freeze({
	{ Key = "FxTex_MO_SpikeRing", Id = 104284866122923 },
	{ Key = "FxTex_MO_RuneSeal", Id = 121630512700040 },
	{ Key = "FxTex_MO_CrackWeb", Id = 105823424631608 },
	{ Key = "FxTex_MO_Ridge", Id = 73500896171744 },
})

-- Sizes. GROUND / BOARD / OBJECT effects are in cells (1 cell = 6 studs, the board is 5 x 3 cells, never wider than 5).
Data.Cells = table.freeze({
	Sigil = 0.85, -- violet square sigil on a hymn target cell
	Well = 0.9, -- dark hole of a gravity well
	WellRim = 1.0, -- thorn rim of the well
	SlowHole = 0.8, -- hole + thin thorn rim under a slowed die
	Rune = 1.9, -- GravityRune (double thorn ring)
	RuneBreak = 3.0, -- break ring burst
	MarkerOuter = 1.1, -- meteor marker ring
	MarkerInner = 0.8,
	MeteorCell = 0.7, -- falling cell meteor
	MeteorCore = 1.5, -- MeteorCore object
	Crater = 1.1,
	RaiderDisc = 2.6, -- thorn-edged raider disc at the boss feet (15.6 studs; board is 5 x 3 cells)
	RaiderBulbMin = 0.3,
	RaiderBulbMax = 0.55,
	TotemHeight = 2.0, -- unscaled post height; the whole totem is then drawn x Data.TotemScale (about half the boss)
	TotemRing = 1.4,
	NeedleMin = 1.3,
	NeedleMax = 2.0,
	ShellRing = 0.8,
})
-- BOSS-attached effects: { factor of the boss height H (mockup ratios, the mockup boss is 2.7 cells), cap in cells }.
Data.BossSizes = table.freeze({
	FeetRing = { 1.4, 3 }, -- hymn windup floor ring (15 stud boss: 21, capped at 18)
	OrbitRing = { 1.3, 3 }, -- tilted shoulder orbit ring
	Telegraph = { 1.2, 3 }, -- war chant telegraph ring
	MeteorRing = { 1.2, 3 }, -- hellfire floor ring
	BarrierRing = { 0.9, 2.5 },
	DomeDia = { 1.3, 2.7 }, -- 1.3 x boss width: about 19.5 studs wide for the 15 stud boss, never wider than 2.7 cells
	IdleRing = { 1.25, 3 }, -- 18 studs for the 15 stud boss (18.75, capped)
	EntranceCircle = { 0.9, 2.5 },
	EntranceRing = { 1.15, 3 },
	Phase2Inner = { 1.7, 3.4 },
	Phase2Outer = { 2.3, 4 },
	Phase3Inner = { 1.5, 3 },
	Phase3Outer = { 2.2, 4.6 },
	DeathRing = { 2.0, 4 },
	Column = { 0.6, 2 }, -- entrance light column width
})

-- Board footprint: 5 x 3 cells of 6 studs = 30 x 18. GroundMax = widest any ground effect may get; WebMax = the crack web (a square sprite)
-- stays inside the 16 stud lane depth; Dome* = dome aspect (height / width; the mesh is 13.6 x 10.4) and totem scale.
Data.Board = table.freeze({ Width = 30, Depth = 18 })
Data.GroundMax = 28
Data.WebMax = 16
Data.DomeAspect = 0.7
Data.TotemScale = 0.45

-- Studs of a BossSizes entry for a boss of height `h`.
function Data.BossSize(name: string, h: number): number
	local e = (Data.BossSizes :: any)[name]
	return math.min(e[1] * h, e[2] * Data.CELL, Data.GroundMax)
end

-- Studs of a Cells entry.
function Data.Cell(name: string): number
	return (Data.Cells :: any)[name] * Data.CELL
end

-- Crimson sky band of Hellfire Meteor: top 15% of the screen, fades in / out, never tints the floor.
Data.Sky = table.freeze({ Height = 0.15, Alpha = 0.78, In = 0.5, Out = 0.8, Tail = 1.2 })

-- Emitter layers that remain: sparks, embers, motes (EmitterLayers specs, k = 1, validated by the spec). Nothing here is a hero shape.
local function spark(texture: string, color: Color3, o: { [string]: any }): { [string]: any }
	local l: { [string]: any } = {
		texture = texture,
		color = color,
		size = { { 0, 1 }, { 1, 0.2 } },
		transparency = { { 0, 0 }, { 1, 1 } },
		lifetime = { 0.8, 1.3 },
		lightEmission = 1,
		spark = true,
		low = "halve",
	}
	for k, v in o do
		l[k] = v
	end
	return l
end
Data.Sparks = table.freeze({
	Ember = table.freeze({
		spark("FxTex_Ember", P.Orange, {
			burst = 8,
			size = { { 0, 1.1 }, { 1, 0.2 } },
			speed = { 5, 11 },
			spread = 35,
			accel = Vector3.new(0, 5, 0),
		}),
	}),
	EmberFall = table.freeze({
		spark("FxTex_Ember", P.WhiteHot, {
			burst = 10,
			size = { { 0, 0.9 }, { 1, 0.1 } },
			speed = { 8, 16 },
			spread = 60,
			accel = Vector3.new(0, -8, 0),
		}),
	}),
	MoteViolet = table.freeze({
		spark(
			"FxTex_Sparkle4",
			P.Violet,
			{
				burst = 6,
				size = { { 0, 0.9 }, { 1, 0.1 } },
				speed = { 2, 5 },
				spread = 70,
				accel = Vector3.new(0, 3, 0),
			}
		),
	}),
	MoteCyan = table.freeze({
		spark(
			"FxTex_Sparkle4",
			P.Cyan,
			{
				burst = 6,
				size = { { 0, 0.9 }, { 1, 0.1 } },
				speed = { 2, 6 },
				spread = 70,
				accel = Vector3.new(0, 3, 0),
			}
		),
	}),
	Dust = table.freeze({
		spark("FxTex_Dust", P.Bone, {
			burst = 6,
			spark = false,
			size = { { 0, 1 }, { 1, 3 } },
			transparency = { { 0, 0.4 }, { 1, 1 } },
			speed = { 3, 7 },
			spread = 90,
			lightEmission = 0,
		}),
	}),
})

-- Live-part budgets (mesh / plain parts one effect keeps at full quality); boss total stays under MaxLive.
Data.Budget =
	table.freeze({ Windup = 4, Cast = 8, Meteor = 8, Rune = 6, Core = 8, Totem = 12, Dome = 10, Aura = 2, Mark = 2 })
Data.MaxLive = 60
Data.MaxWardAuras = 8 -- enemies shown wearing the chant shell (Low tier: 4), nearest the boss first
Data.MaxSlowAuras = 8
Data.MaxMarkers = 8
Data.MarkDelay = 2.5 -- seconds of the meteor marker countdown when the cast record carries no Delay
-- Emitters one boss may hold at once on a phone / Low tier is half of this (EMITTER_POOL_MAX is 200 for the whole game).
Data.MaxBossEmitters = 110

-- Feel (Controllers/Effects/Feel.luau) numbers per beat, from docs/GAME_FEEL_BOSS_PLAYBOOK.md + the prompt file. Frames are 60 Hz.
local WAR_CHANT = {
	Erupt = 0.4,
	HitStopErupt = 4,
	Break = 0.5,
	HitStopBreak = 6,
	VignetteAlpha = 0.15,
	VignetteMs = 200,
}
Data.FeelNumbers = table.freeze({
	GravityHymn = { Hum = 0.1, Impact = 0.35, HitStop = 4, VignetteAlpha = 0.15, VignetteMs = 300, Punch = -2 },
	RaiderCall = { Stomp = 0.25, HitStop = 3 },
	HellfireMeteor = {
		Rumble = 0.15,
		Core = 0.3,
		Impact = 0.5,
		HitStopFirst = 5,
		HitStop = 4,
		FlashAlpha = 0.35,
		FlashMs = 70,
	},
	WarChant = WAR_CHANT,
	RitualTotem = WAR_CHANT,
	HexBarrier = { Cast = 0.15, HitStopCast = 3, Break = 0.3, HitStopBreak = 5 },
	GravityRune = { Break = 0.4, HitStop = 4 },
	MeteorCore = { Break = 0.4, HitStop = 5 },
	Boss = { Phase = "PhaseChange", Death = "BossDeath", Roar = "Roar" },
})
-- Total camera trauma one meteor strike volley may add (the brief clamps the volley to 0.9).
Data.MeteorTraumaCap = 0.9

-- Kit dumps (data only, Boss/KitDump) ----------------------------------------------------------------------------------------
local Dump = script.Parent.KitDump
Data.Kit = table.freeze({
	Gravity = require(Dump.MageOrc_Gravity),
	TargetCircle = require(Dump.MageOrc_TargetCircle),
	Circle = require(Dump.MageOrc_Circle),
	MeteorSpawn = require(Dump.MageOrc_MeteorSpawn),
	Meteor = require(Dump.MageOrc_Meteor),
	MeteorExp = require(Dump.MageOrc_MeteorExp),
	SasukeCurseAura = require(Dump.MageOrc_SasukeCurseAura),
	SummoningFree = require(Dump.MageOrc_SummoningFree),
	ShieldBreak01 = require(Dump.MageOrc_ShieldBreak01),
	Shield01 = require(Dump.MageOrc_Shield01),
	ForceField01 = require(Dump.MageOrc_ForceField01),
	TechSphere = require(Dump.MageOrc_TechSphere),
	Spawn = require(Dump.MageOrc_Spawn),
	SpawnVFX = require(Dump.MageOrc_SpawnVFX),
	DeathEffect = require(Dump.MageOrc_DeathEffect),
	DarkHole = require(Dump.MageOrc_DarkHole),
}) :: { [string]: any }

-- The EmitterLayers limits the converter clamps to (mirrors FxCore: MAX_LIFETIME / MAX_RATE / MAX_BURST / EMITTERS_PER_EFFECT /
-- LIVE_PER_EFFECT; the spec checks they still match) and the ZOffset range of the Layer spec.
Data.Limits = table.freeze({ Lifetime = 2, Rate = 100, Burst = 40, Layers = 6, Live = 150, ZOffset = 5, Spread = 180 })
local L = Data.Limits

-- Colour maths (recolouring keeps the kit's brightness and swaps hue / saturation; near-white and black keep their colour) --------
local function hexRgb(h: string): (number, number, number)
	return (tonumber(h:sub(2, 3), 16) :: number) / 255,
		(tonumber(h:sub(4, 5), 16) :: number) / 255,
		(tonumber(h:sub(6, 7), 16) :: number) / 255
end

local function rgbHsv(r: number, g: number, b: number): (number, number, number)
	local mx, mn = math.max(r, g, b), math.min(r, g, b)
	local d = mx - mn
	local h = 0
	if d > 0 then
		if mx == r then
			h = ((g - b) / d) % 6
		elseif mx == g then
			h = (b - r) / d + 2
		else
			h = (r - g) / d + 4
		end
		h /= 6
	end
	return h, if mx == 0 then 0 else d / mx, mx
end

local function hsvRgb(h: number, s: number, v: number): (number, number, number)
	local c = v * s
	local x = c * (1 - math.abs((h * 6) % 2 - 1))
	local m = v - c
	local seg = math.floor(h * 6) % 6
	local r, g, b = 0, 0, 0
	if seg == 0 then
		r, g, b = c, x, 0
	elseif seg == 1 then
		r, g, b = x, c, 0
	elseif seg == 2 then
		r, g, b = 0, c, x
	elseif seg == 3 then
		r, g, b = 0, x, c
	elseif seg == 4 then
		r, g, b = x, 0, c
	else
		r, g, b = c, 0, x
	end
	return r + m, g + m, b + m
end

local function tint(h: string, o: any): Color3
	local target: Color3? = o.color
	if target == nil then
		return hex(h)
	end
	local _, s, v = rgbHsv(hexRgb(h))
	if s < 0.18 and not o.tintWhite then
		return hex(h)
	end
	local th, ts, tv = rgbHsv(target.R, target.G, target.B)
	return Color3.new(hsvRgb(th, ts, math.clamp(tv * math.max(v, 0.5), 0, 1)))
end

-- Sequence conversion ------------------------------------------------------------------------------------------------------
local function colorOf(seq: any, o: any): any
	if type(seq) == "string" then
		return tint(seq, o)
	end
	local same = true
	for _, key in seq do
		same = same and key[2] == seq[1][2]
	end
	if same then
		return tint(seq[1][2], o)
	end
	local out = {}
	for _, key in seq do
		table.insert(out, { key[1], tint(key[2], o) })
	end
	return out
end

-- {{t, v, envelope}} -> {{t, v * mul}}: strictly increasing times (the kit's duplicate end key is dropped), envelope ignored.
local function ramp(keys: any, mul: number): any
	if type(keys) == "number" then
		return keys * mul
	end
	local out: { { number } } = {}
	for _, key in keys do
		local last = out[#out]
		if last and key[1] <= last[1] then
			last[2] = key[2] * mul
		else
			table.insert(out, { key[1], key[2] * mul })
		end
	end
	if #out == 1 then
		out[2] = { 1, out[1][2] }
		out[1][1] = 0
	end
	return out
end

local function range(x: any): any
	if type(x) == "number" then
		return x
	end
	return { math.min(x[1], x[2]), math.max(x[1], x[2]) }
end

local function maxOf(x: any): number
	return if type(x) == "number" then x else math.max(x[1], x[2])
end

local function est(layer: any): number -- mirrors FxCore.layerLive
	local life = maxOf(layer.lifetime or 1)
	local span = if layer.window then layer.window[2] - layer.window[1] else 0
	return (layer.burst or 0) + (layer.rate or 0) * math.min(life, span)
end

export type Layer = { [string]: any }
export type Report = {
	emitters: number, -- kit emitters in the dump
	used: number, -- layers produced
	capped: number, -- dropped to the step's emitter cap (lowest score first)
	skipped: number, -- not needed by the step's mode / name filter
	rate: number, -- Rate clamped to 100
	burst: number, -- EmitCount clamped to 40
	life: number, -- Lifetime clamped to 2 s
	z: number, -- ZOffset clamped to +-5
	negDrag: number, -- negative Drag kept as authored (kit uses it; the engine accepts it)
	flipbook: number, -- flipbook layouts dropped (our sprites are single frames)
	brightness: number, -- Brightness values the layer spec cannot carry
	spread: number, -- SpreadAngle clamped to 180
	beams: number,
	parts: number,
	lights: number,
}

-- One kit emitter -> a Layer (nil when the step does not use it). `o` = the step options (see Data.Steps) + caller extras.
local function kitLayer(node: any, o: any, rep: Report): Layer?
	local isBurst = node.EmitCount ~= nil and not o.burstAsLoop -- burstAsLoop: an EmitCount emitter loops at its own Rate
	local rate: number = node.Rate or 0
	local mode = o.mode or "all"
	local life = range(node.Lifetime or 1)
	local lifeMax = maxOf(life)
	local layer: Layer = { texture = node.Texture }
	if isBurst or (o.bursts and mode ~= "loop") then
		if mode == "loop" and not o.includeBursts then
			return nil
		end
		local n = if isBurst then node.EmitCount else math.max(1, math.floor(rate * math.min(lifeMax, 1) + 0.5))
		n = math.ceil(n * (o.burstMul or 1))
		if n > L.Burst then
			rep.burst += 1
		end
		layer.burst = math.clamp(n, 1, L.Burst)
		layer.at = o.at or 0
	elseif mode ~= "burst" and rate > 0 then
		local r = rate * (o.rateMul or 1)
		if r > L.Rate then
			rep.rate += 1
		end
		layer.rate = math.min(r, L.Rate)
		local t0 = o.t0 or 0
		layer.window = { t0, t0 + (o.secs or 1) }
	else
		return nil
	end
	layer.color = colorOf(node.Color, o)
	layer.size = ramp(node.Size, 1)
	layer.transparency = ramp(node.Transparency, 1)
	if node.Squash then
		layer.squash = ramp(node.Squash, 1)
	end
	if lifeMax > L.Lifetime then
		rep.life += 1
		local f = L.Lifetime / lifeMax
		life = if type(life) == "number" then L.Lifetime else { life[1] * f, L.Lifetime }
	end
	layer.lifetime = life
	if node.Speed then
		layer.speed = range(node.Speed)
	end
	if node.Rotation then
		layer.rotation = range(node.Rotation)
	end
	if node.RotSpeed then
		layer.rotSpeed = range(node.RotSpeed)
	end
	if node.SpreadAngle then
		local sx, sy = math.abs(node.SpreadAngle[1]), math.abs(node.SpreadAngle[2])
		if math.max(sx, sy) > L.Spread then
			rep.spread += 1
			sx, sy = math.min(sx, L.Spread), math.min(sy, L.Spread)
		end
		layer.spread = if sx == sy then sx else Vector2.new(sx, sy)
	end
	local k: number = o.k or 1
	if node.Acceleration then
		local a = node.Acceleration
		layer.accel = Vector3.new(a[1] * k, a[2] * k, a[3] * k) -- Play scales size / speed by k, not acceleration
	end
	if node.Drag then
		layer.drag = node.Drag
		if node.Drag < 0 then
			rep.negDrag += 1
		end
	end
	if node.ZOffset then
		if math.abs(node.ZOffset) > L.ZOffset then
			rep.z += 1
		end
		layer.zOffset = math.clamp(node.ZOffset, -L.ZOffset, L.ZOffset)
	end
	layer.orientation = node.Orientation
	layer.lightEmission = node.LightEmission
	if node.EmissionDirection then
		layer.emissionDirection = node.EmissionDirection
	end
	if node.Shape and node.Shape ~= "Box" then
		layer.shape = node.Shape
		if node.ShapeStyle then
			layer.shapeStyle = node.ShapeStyle
		end
		if node.ShapeInOut then
			layer.shapeInOut = node.ShapeInOut
		end
		if node.ShapePartial then
			layer.shapePartial = node.ShapePartial
		end
		local sz = node.ShapeSize
		layer.shapeRadius = math.clamp(if sz then math.max(sz[1], sz[3]) / 2 else 0.5, 0.05, 60)
	end
	if node.FlipbookLayout and node.FlipbookLayout ~= "None" then
		rep.flipbook += 1
	end
	if node.Brightness then
		rep.brightness += 1
	end
	local sizeMax = 0
	for _, key in node.Size do
		sizeMax = math.max(sizeMax, key[2])
	end
	if node.Orientation ~= "VelocityPerpendicular" and maxOf(node.Speed or 0) >= 6 then
		layer.spark = true -- dropped under reduced motion (flat rune rings and glows stay)
	end
	if (node.LightEmission or 0) >= 0.9 and node.Orientation == "FacingCamera" and sizeMax >= 8 then
		layer.flash = true -- big additive flares keep transparency >= 0.4 under reduced motion
	end
	if o.pulse and layer.rate then
		layer.tween = { Rate = { { 0, layer.rate }, { o.secs or 1, math.min(layer.rate * o.pulse, L.Rate) } } }
	end
	layer.low = "halve"
	return layer
end

export type Chunk = { at: Vector3, layers: { Layer } }
export type Plan = { chunks: { Chunk }, parts: { any }, beams: { any }, lights: { any }, report: Report, k: number }

-- Replay plan of one kit effect: emitters -> chunks of <= 6 layers / <= 150 live (one EmitterLayers play each, at the emitter
-- group's kit offset x k), plus the mesh parts / beams / lights when the step asks for them. Steps: see Data.Steps.
function Data.Plan(kitName: string, o: any): Plan
	local dump = Data.Kit[kitName]
	assert(dump, "no kit dump " .. tostring(kitName))
	local rep: Report = {
		emitters = 0,
		used = 0,
		capped = 0,
		skipped = 0,
		rate = 0,
		burst = 0,
		life = 0,
		z = 0,
		negDrag = 0,
		flipbook = 0,
		brightness = 0,
		spread = 0,
		beams = 0,
		parts = 0,
		lights = 0,
	}
	local cands: { { node: any, layer: Layer, score: number, index: number } } = {}
	for i, node in dump.Nodes do
		if node.Kind ~= "Emitter" then
			continue
		end
		rep.emitters += 1
		if (o.names and not o.names[node.Name]) or (o.skip and o.skip[node.Name]) then
			rep.skipped += 1
			continue
		end
		local layer = kitLayer(node, o, rep)
		if layer == nil then
			rep.skipped += 1
			continue
		end
		local size = 0
		for _, key in node.Size do
			size = math.max(size, key[2])
		end
		table.insert(cands, { node = node, layer = layer, score = size * size * math.max(est(layer), 1), index = i })
	end
	if o.cap and #cands > o.cap then
		table.sort(cands, function(a, b)
			return if a.score == b.score then a.index < b.index else a.score > b.score
		end)
		rep.capped = #cands - o.cap
		for i = #cands, o.cap + 1, -1 do
			cands[i] = nil
		end
	end
	table.sort(cands, function(a, b)
		return a.index < b.index
	end)
	rep.used = #cands
	-- group by offset, then chunk
	local chunks: { Chunk } = {}
	local byAt: { [string]: { node: any, layers: { Layer }, live: number }? } = {}
	local order: { string } = {}
	for _, c in cands do
		local at = c.node.At or { 0, 0, 0 }
		local key = ("%.2f,%.2f,%.2f"):format(at[1], at[2], at[3])
		local g = byAt[key]
		if g == nil then
			g = { node = at, layers = {}, live = 0 }
			byAt[key] = g
			table.insert(order, key)
		end
		table.insert((g :: any).layers, c.layer)
	end
	for _, key in order do
		local g = byAt[key] :: any
		local at = g.node
		local cur: { Layer } = {}
		local live = 0
		for _, layer in g.layers do
			local e = est(layer)
			if #cur >= L.Layers or (#cur > 0 and live + e > L.Live) then
				table.insert(chunks, { at = Vector3.new(at[1], at[2], at[3]), layers = cur })
				cur, live = {}, 0
			end
			table.insert(cur, layer)
			live += e
		end
		if #cur > 0 then
			table.insert(chunks, { at = Vector3.new(at[1], at[2], at[3]), layers = cur })
		end
	end
	local parts, beams, lights = {}, {}, {}
	for _, node in dump.Nodes do
		if node.Kind == "Part" and o.parts and (o.partNames == nil or o.partNames[node.Name]) then
			table.insert(parts, { node = node, color = if o.partColor then o.partColor else hex(node.Color) })
			rep.parts += 1
		elseif node.Kind == "Beam" and o.beams and #beams < (o.beamCap or 99) then
			table.insert(beams, { node = node, color = colorOf(node.Color, o) })
			rep.beams += 1
		elseif node.Kind == "Light" and o.lights then
			table.insert(lights, { node = node, color = if o.color then o.color else hex(node.Color) })
			rep.lights += 1
		end
	end
	return { chunks = chunks, parts = parts, beams = beams, lights = lights, report = rep, k = o.k or 1 }
end

-- Replay steps: which kit effect plays, how (loop = Rate while enabled, burst = EmitCount once), which emitters, the cap, the
-- recolour and the kit reference size `ref` (kit studs; k = game studs / ref). The runtime adds secs / at / k / anchor.
-- Recolour (`color`) swaps hue + saturation of the saturated kit colours only; the kit's white / black stay.
local function step(kit: string, ref: number, o: { [string]: any }): { [string]: any }
	o.kit, o.ref = kit, ref
	return o
end

-- Two kit replays remain (small spark bursts): the shatter of a released slowed die and the pip pop of a cleared meteor marker.
Data.Steps = table.freeze({
	HymnShatter = step("TargetCircle", 15, {
		mode = "burst",
		cap = 5,
		color = P.Cyan,
		names = { Star102 = true, Spec25 = true, Spec27 = true, Impact37 = true },
	}),
	PipPop = step("TargetCircle", 15, {
		mode = "burst",
		cap = 2,
		color = P.Red,
		names = { Spec25 = true, Star102 = true },
	}),
})

-- The ability beats (telegraph -> cast -> impact; Feel = Controllers/Effects/Feel.luau calls; Layers = Data.Steps names played).
Data.Beats = {
	GravityHymn = {
		Telegraph = "Violet thorn ring at the feet, tilted orbit ring with 8 diamond shards, 8 faceted pebbles; violet sigils draw in on the cells",
		Cast = "Fist clap flash; pebbles arc into the 4 cells; each cell: dark hole (0.9 c) + thorn rim, 6 thin violet needles 1.3 to 2 c, cracks",
		Impact = "Slowed dice keep a hole + thin thorn rim (0.8 c, no particles); GravityRune = double thorn ring (1.9 c) with diamond shards on break",
		Feel = { "Shake", "HitStop", "Vignette", "Punch", "Crack", "Debris", "DustRing" },
		Layers = { "HymnShatter" },
	},
	RaiderCall = {
		Telegraph = "Two small thin green rings (0.8 c) each with a floating green cube in front of the boss",
		Cast = "Fist slam: thorn-edged green disc (5 c) with 12 green spikes and 7 faceted green bulbs, green cracks, stone chips",
		Impact = "The disc fades to a dim outline while the raiders step out; green only, no motes",
		Feel = { "Shake", "HitStop", "DustRing", "Debris" },
		Layers = {},
	},
	HellfireMeteor = {
		Telegraph = "Crimson sky band over the top 15% of the screen, orange floor ring with violet crescent blades, rising orange diamond embers",
		Cast = "Marker rings on the cells (orange rune ring + violet ring + growing glow); faceted meteors with flame-blade tails fall",
		Impact = "Star flash, orange + violet shock rings, flung rocks, crater with orange cracks and thin violet wisps; the core is a 1.5 c faceted ball",
		Feel = { "Shake", "HitStop", "Flash", "Vignette", "Debris", "Crack", "DustRing", "Play" },
		Layers = { "PipPop" },
	},
	WarChant = {
		Telegraph = "Thin cyan ring with studs, then a second ring and 8 standing cyan crystal spikes",
		Cast = "Fist slam burst; the totem (faceted skull, horns, post, lit glyphs) erupts through a ring of dirt spikes and cyan crystals",
		Impact = "Zigzag cyan tether boss to totem, two orbiting rings + 4 diamonds; faceted cyan shells with speed blades on lane enemies",
		Feel = { "Shake", "HitStop", "Vignette", "Debris", "DustRing", "Crack" },
		Layers = {},
	},
	HexBarrier = {
		Telegraph = "Thick violet rune ring on the floor grows under the boss",
		Cast = "Faceted violet dome (65 percent transparent, boss visible) grows 0.2 to 1 with a back-out; base rune ring and ripple ring",
		Impact = "Dome opacity follows the shield fraction; hits ripple the base; shatter = 12 triangular violet shards",
		Feel = { "Shake", "HitStop" },
		Layers = {},
	},
}

-- Curves ------------------------------------------------------------------------------------------------------------
function Data.expoOut(u: number): number
	u = math.clamp(u, 0, 1)
	return if u >= 1 then 1 else 1 - 2 ^ (-10 * u)
end

function Data.backOut(u: number): number
	u = math.clamp(u, 0, 1)
	local c1, c3 = 1.70158, 2.70158
	return 1 + c3 * (u - 1) ^ 3 + c1 * (u - 1) ^ 2
end

-- Fraction (0..1) of the marker's countdown elapsed `now` for a strike at `strikeAt` after `delay` seconds.
function Data.MarkProgress(now: number, strikeAt: number, delay: number): number
	return math.clamp(1 - (strikeAt - now) / math.max(delay, 0.1), 0, 1)
end

-- Height of a falling meteor above its target: from `from` studs at `u` = 0 to 0 at `u` = 1 (accelerating).
function Data.MeteorHeight(u: number, from: number): number
	local t = 1 - math.clamp(u, 0, 1)
	return from * t * t
end

-- Stagger of meteor k (1-based) within a volley, seconds (250 ms apart).
function Data.MeteorStagger(k: number): number
	return (k - 1) * 0.25
end

-- Totem glyph k of n is lit (0..1) at time t: lights bottom to top over 0.5 s.
function Data.GlyphLit(k: number, n: number, t: number): number
	return math.clamp((t / 0.5) * n - (k - 1), 0, 1)
end

-- Glyph k of n has gone dark after `hits` of `max` hits (top glyphs go first).
function Data.GlyphDark(k: number, n: number, hits: number, max: number): boolean
	if max <= 0 then
		return false
	end
	local dark = math.floor(n * (hits / max) + 1e-6)
	return k > n - dark
end

-- Phase of the boss from its health fraction (kit HexWarlord thresholds 0 / 0.34 / 0.67 of the health lost).
function Data.PhaseOf(hpFraction: number): number
	local lost = 1 - hpFraction
	return if lost >= 0.67 then 3 elseif lost >= 0.34 then 2 else 1
end

-- Parts shown on a phone: Full = all, Low = half (min 1), reduced motion = the telegraph rings only (callers pass 0).
function Data.Parts(full: number, low: boolean, reduced: boolean): number
	if reduced then
		return 0
	end
	return if low then math.max(1, math.ceil(full / 2)) else full
end

-- Step options for a play: the step + the caller's extras (k, secs, at, t0, anchor stays with the caller). Low tier halves caps.
function Data.StepOptions(name: string, extra: { [string]: any }?, lowTier: boolean?): { [string]: any }
	local s = Data.Steps[name]
	assert(s, "no step " .. tostring(name))
	local o = table.clone(s)
	for key, value in extra or {} do
		o[key] = value
	end
	if lowTier and o.cap then
		o.cap = math.max(1, math.ceil(o.cap / 2))
	end
	if lowTier and o.beamCap then
		o.beamCap = math.max(1, math.ceil(o.beamCap / 2))
	end
	if o.k == nil and o.size then
		o.k = o.size / o.ref -- caller: size = the studs the kit reference size should become
	end
	return o
end

return table.freeze(Data)
