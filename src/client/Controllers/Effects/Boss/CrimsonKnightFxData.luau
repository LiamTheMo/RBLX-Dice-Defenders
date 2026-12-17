--!strict
-- Pure data and maths behind CrimsonKnightFx (Crimson Knight W1B3, kit CrimsonKnight, BossFx variant "CourtJester", look "W1B3"):
-- palette, per-ability beats (telegraph / cast / impact, mockup + kit source), Feel recipes, particle layer sets, budgets and the
-- small curves the runtime samples. Roblox-light (no workspace) so tests/luau/crimsonknightfx.spec checks caps, texture and mesh
-- keys and beat coverage headless. Targets: the owner's mockups (docs/BOSS_VFX_CRIMSONKNIGHT.md maps each one). The mockups draw a
-- 17 stud boss; the game boss is 52 studs (Worlds.TargetHeight.Boss), so effects on the boss scale by SHEET = 52 / 17 while board
-- effects use the 6 stud cell (Layout.CELL_SIZE).
local Data = {}

local hex = Color3.fromHex

Data.Variant = "CourtJester" -- the BossFx variant key the kit shares with the retired jester
Data.Look = "W1B3"
Data.Abilities = table.freeze({ "BladeRush", "ShadowRanks", "ParryStance", "VowMark", "CrimsonFury" })
Data.ObjectKinds = table.freeze({ "ParrySword", "OathSeal" })
Data.BossHeight = 15 -- Worlds.TargetHeight.Boss
Data.SHEET = 15 / 17
Data.CELL = 6

Data.Palette = table.freeze({
	Crimson = hex("#C1121F"), -- blade / fury
	Hot = hex("#FF1F3D"),
	Deep = hex("#5B0000"),
	Black = hex("#14040A"),
	Armor = hex("#E0243C"),
	DarkArmor = hex("#8A1A2E"),
	Shadow = hex("#3A0E1C"), -- shadow ranks
	Seal = hex("#8A1C2B"), -- oath seal
	Gold = hex("#FFD23A"), -- guard / parry
	Gold2 = hex("#FFC21A"),
	Cyan = hex("#4FE8F0"), -- eye slits
	Blade = hex("#2A1A28"),
	Steel = hex("#D8D8E0"),
	White = hex("#FFFFFF"),
	Chip = hex("#B9A8A0"), -- rock chips / dust (grey beige)
	Flare = hex("#FF8A1A"), -- row end burst tips
	Pink = hex("#FF8A9A"), -- row cut core
	Grip = hex("#3A1F1A"), -- sword grip
	GoldEdge = hex("#FFF1B8"),
	Lock = hex("#9A9AA6"),
})
local P = Data.Palette

-- Mesh keys (FxMeshes) the runtime draws with; tests check they exist.
Data.Meshes = table.freeze({
	"Fx_Ring",
	"FxShared_RingThick",
	"Fx_Star4",
	"Fx_Star6",
	"Fx_Star8",
	"Fx_Orb",
	"Fx_Diamond",
	"FxShared_ChainLink",
	"Fx_C10_CrackedLink",
	"Fx_E11_ScytheArc",
	"Fx_R01_Dome",
	"FxShared_Shard",
	"FxShared_Disc",
})

-- Sprites uploaded for this boss (group 33284082, Open Cloud, Approved): the 4x4 slash flipbook drawn by
-- tools/enemies/w1/gen_ck_slash_sheet.py (look-alike of the kit's third-party slash sheet). Every other texture is an existing FxTextures key.
Data.Uploads = table.freeze({
	{ Key = "FxTex_CK_SlashSheet", Id = 94306940713788 },
	{ Key = "FxTex_CK_RuneSeal", Id = 84157856966950 }, -- flat target ring with 4 diamond studs (front stud larger)
	{ Key = "FxTex_CK_Crescent", Id = 126602635141097 }, -- hard-edged crescent blade sweep
	{ Key = "FxTex_CK_Chevron", Id = 71621151813101 }, -- lane telegraph chevron
	{ Key = "FxTex_CK_Burst8", Id = 86693172281416 }, -- 8-point spiky burst
	{ Key = "FxTex_CK_Burst12", Id = 85669446767512 }, -- 12-point burst
	{ Key = "FxTex_CK_OathSeal", Id = 112333708418827 }, -- ring + hexagram + diamond + 3 arrows
	{ Key = "FxTex_CK_DashRing", Id = 90211551715050 }, -- dashed countdown ring
	{ Key = "FxTex_CK_Lock", Id = 88188871929508 }, -- steel padlock, crossed chains, dark disc (baked colours)
	{ Key = "FxTex_CK_Line", Id = 70448476928044 }, -- tapered red line, white-pink core (baked colours)
	{ Key = "FxTex_CK_Flame", Id = 129711880426874 }, -- 7 polygonal flame tongues
	{ Key = "FxTex_CK_CrackWeb", Id = 100598935181009 }, -- branching floor crack network
	{ Key = "FxTex_CK_CrackLine", Id = 128994405681408 }, -- one long zig-zag crack
	{ Key = "FxTex_CK_Crystal", Id = 90216088665693 }, -- faceted crystal blade
	{ Key = "FxTex_CK_Chain", Id = 123546988135300 }, -- chain link strip
})
Data.FlatSprites = table.freeze({ -- non-sheet sprites the runtime draws on SurfaceGuis (checked by the spec)
	"FxTex_CK_RuneSeal",
	"FxTex_CK_Crescent",
	"FxTex_CK_Chevron",
	"FxTex_CK_Burst8",
	"FxTex_CK_Burst12",
	"FxTex_CK_OathSeal",
	"FxTex_CK_DashRing",
	"FxTex_CK_Lock",
	"FxTex_CK_Line",
	"FxTex_CK_Flame",
	"FxTex_CK_CrackWeb",
	"FxTex_CK_CrackLine",
	"FxTex_CK_Crystal",
	"FxTex_CK_Chain",
})

-- Look rules (the owner's mockups never tint the boss body red): the spec asserts these, the runtime reads them.
Data.Style = table.freeze({
	RimFill = 0, -- Highlight FillTransparency is always 1 (outline only)
	RimOutlineMin = 0.4, -- the outline is never more opaque than 60 percent
	GhostMaxAlpha = 0.35, -- afterimage clones keep their real materials and are at most 35 percent opaque
	GhostKeepsMaterial = true,
})
Data.ArenaCap = 30 -- no boss-attached floor effect is wider than the board (5 cells x 6), studs

-- Sizes. { h = factor } = boss height multiples (body effects, mockup boss ~2.3 cells tall, so xH), { c = n } = board cells.
-- Data.Stud(name, H) turns one into studs (boss sizes capped at ArenaCap).
Data.Dim = table.freeze({
	IdleRing = { h = 1.25 },
	IdleDisc = { h = 1.1 },
	EntranceRing = { h = 0.7 },
	EntrancePillar = { h = 0.35 },
	EntranceBurst = { h = 1.1 },
	EntranceSpike = { h = 0.4 },
	RushChevron = { h = 0.3 },
	RushRowOutline = { c = 5 },
	RushCrescent = { h = 0.7 },
	RushLine = { c = 5 },
	RushBurst = { c = 1.2 },
	RushLock = { c = 0.9 },
	RushBrakeRing = { h = 0.45 },
	RushCrack = { h = 0.5 },
	RanksRing = { h = 0.9 },
	RanksSpike = { h = 0.35 },
	RanksCrack = { h = 1.3 },
	GuardRing = { h = 0.8 },
	GuardDome = { h = 0.95 },
	GuardSpike = { h = 0.12 },
	SwordHeight = { h = 0.55 },
	VowRing = { c = 1 },
	VowStar = { c = 1.3 },
	VowBlade = { c = 1 },
	VowBurst = { c = 2 },
	SealDiameter = { c = 1.5 },
	FuryRing = { h = 1.0 },
	FurySlam = { h = 1.0 },
	FuryFlame = { h = 1.0 },
	PhaseRing = { h = 1.3 },
	PhaseCrack = { h = 2.5 },
	PhaseWeb = { h = 3 },
	DeathRing = { h = 0.8 },
})

function Data.Stud(name: string, H: number): number
	local d = Data.Dim[name]
	if d.c then
		return d.c * Data.CELL
	end
	return math.min(d.h * H, Data.ArenaCap)
end

-- Live-part budgets (mesh / plain parts one effect keeps at full quality) and the boss total.
Data.Budget = table.freeze({
	Windup = 14,
	Cast = 24,
	Impact = 26,
	Dash = 20, -- speed lines, chips, ring (the ghosts are counted below)
	Slash = 24, -- BladeRush cleave: the swept blade trail (14 segments, 8 on Low) + the plant-foot dust and crack
	Guard = 14,
	Sword = 24,
	Seal = 22,
	Fury = 16,
	Moment = 26,
	Ghosts = 6, -- afterimage clones of the boss model at once (Low tier 3, reduced motion 0)
})
Data.MaxLive = 120 -- Low tier (phones) cuts every scope cap to 60 percent
Data.MaxEnemyAuras = 8 -- Fury: lane enemies wearing the outline + speed trail (Low tier 4), nearest the boss first
Data.GhostEvery = 0.045 -- BladeRush: a new afterimage every 45 ms (prompt: 40 to 50 ms)
Data.GhostFade = 0.25
Data.DashSeconds = 0.25
Data.RowSweep = 0.2 -- BladeRush: the row cut sweeps across the board in the sword's direction in 200 ms (starts at the impact)
Data.TrailFade = 0.35 -- BladeRush: a blade-trail segment fades out over 350 ms
-- BladeRush great-sword tip path, baked from the CrimsonKnight_BladeRush clip (Blender, frames 24..38, impact = frame 31):
-- { seconds from the impact, right, up, back } in boss heights, boss local axes (right of the knight, up, back = opposite of its facing).
-- The cleave crosses the front from the knight's right (+) to its left (-) at about 0.6 H, fastest around the impact. Regenerate with the
-- sampling snippet in docs/BOSS_CLIPS.md when the clip changes (tests/luau/crimsonknightfx.spec.luau checks the shape of the path).
Data.BladeTip = table.freeze({
	{ -0.233, 0.7873, 0.9334, 0.5270 },
	{ -0.200, 0.8219, 0.9007, 0.4672 },
	{ -0.167, 0.8751, 0.8633, 0.3680 },
	{ -0.133, 0.9421, 0.7860, 0.1193 },
	{ -0.100, 0.9318, 0.7172, -0.2267 },
	{ -0.067, 0.7381, 0.6650, -0.5814 },
	{ -0.033, 0.5282, 0.6591, -0.8175 },
	{ 0.000, 0.1668, 0.6259, -0.9492 },
	{ 0.033, -0.1836, 0.5478, -0.9011 },
	{ 0.067, -0.4538, 0.4870, -0.8009 },
	{ 0.100, -0.6813, 0.4378, -0.5914 },
	{ 0.133, -0.7933, 0.3988, -0.3841 },
	{ 0.167, -0.8156, 0.3492, -0.2533 },
	{ 0.200, -0.7993, 0.2720, -0.2429 },
	{ 0.233, -0.7639, 0.1897, -0.2922 },
})
Data.BladePlant = table.freeze({ -0.1352, 0.0695, -0.2692 }) -- the lunging (left) foot at the impact, same axes

-- World point of a boss-local { right, up, back } (boss heights) for a boss standing on `pos` facing the horizontal unit `dir`.
function Data.BladePoint(r: number, u: number, back: number, pos: Vector3, dir: Vector3, H: number): Vector3
	return pos + Vector3.new(-dir.Z, 0, dir.X) * (r * H) + Vector3.new(0, u * H, 0) - dir * (back * H)
end
Data.ParryGap = 0.4 -- minimum seconds between two parry flashes (WCAG: never repeated closer than 400 ms)
Data.GuardSeconds = 6
Data.SealSeconds = 7
Data.BladeFall = 0.1 -- VowMark: the blade falls onto the die in 100 ms
Data.StrikeLead = 0.3 -- ... after the seal has been held visible for 0.3 s

-- Phase openers: the kit opens phase 2 with ParryStance and phase 3 with VowMark (BossKits), and the server sends no phase record,
-- so the first cast of an opener plays the phase moment once per boss.
Data.PhaseOpeners = table.freeze({ ParryStance = 2, VowMark = 3 })

-- Feel recipes (docs/GAME_FEEL_BOSS_PLAYBOOK.md, BOSS_ABILITY_VFX_PROMPTS.md game-feel lines). Fields: Shake (trauma 0..1, Dir
-- optional, Decay optional), HitStop (60 fps frames), Punch { fov, ms }, Vignette { color, alpha, in ms, hold ms, out ms },
-- Preset (Feel.Play name) + PresetScale, Slowmo { scale, ms }. Feel gates every call by the screenShake / reducedMotion settings.
Data.Feel = table.freeze({
	-- BR_Dash fires once at the cleave impact (heavy: 3 frame hit stop, shake along the cut, a small camera push); the brake and the row
	-- cut are lighter after-beats so one cast never stacks three full hits
	BR_Dash = { Shake = 0.45, Dir = Vector3.xAxis, HitStop = 3, Punch = { -3, 170 } },
	BR_Brake = { Preset = "RushImpact", PresetScale = 0.5 },
	BR_Row = { Shake = 0.15, Dir = Vector3.xAxis, Vignette = { P.Crimson, 0.15, 30, 40, 30 } },
	SR_Plant = { Shake = 0.3, HitStop = 4 },
	PS_Plant = { Shake = 0.3, HitStop = 4 },
	PS_Parry = { Preset = "ParryFreeze", PresetScale = 1 },
	PS_Counter = { Shake = 0.2 },
	PS_Break = { Shake = 0.4, HitStop = 6 },
	VM_Plant = { Shake = 0.3, HitStop = 4 },
	VM_Stamp = { Shake = 0.25, HitStop = 4 },
	VM_Strike = { Shake = 0.5, HitStop = 5, Vignette = { P.Crimson, 0.15, 20, 40, 40 } },
	VM_Break = { HitStop = 5 },
	CF_Slam = {
		Shake = 0.5,
		Decay = 0.67,
		HitStop = 5,
		Punch = { -3, 150 },
		Vignette = { P.Crimson, 0.15, 20, 40, 40 },
	},
	Phase2 = { Preset = "PhaseChange", PresetScale = 0.9 },
	Phase3 = { Preset = "PhaseChange", PresetScale = 1.1 },
	Death = { Preset = "BossDeath", PresetScale = 1 },
	Entrance = { Shake = 0.6, HitStop = 5, Punch = { -2, 150 } },
})

-- Kit replay ---------------------------------------------------------------------------------------------------------------
-- Every ability replays dumps of the owner's VFX kit (KitDump/CrimsonKnight_*.luau: every emitter property of the kit effect, read
-- with execute_luau from "A Ton Of VFX.rbxl"). fromKit() turns each dump emitter into an EmitterLayers layer with the kit's own numbers
-- (Size / Transparency / Color / Squash keypoints, Lifetime, Speed, Drag, Acceleration, Spread, Rotation, RotSpeed, LightEmission,
-- Orientation, shape levers, ZOffset, EmitDelay / EmitCount timing) and groups the layers by kit attachment (offset + aim), at most
-- 6 layers and ~150 live particles per group. Only these are changed, and each change is listed in Data.Clamps:
--   * Size / Speed are multiplied at play time by the call site's k, offsets by k, Acceleration and shape radii by the set's nominal s
--     (kit effects are ~10 studs, the boss is 52, a cell is 6); sprite keys are our own look-alikes (KitDump holds FxTextures keys)
--   * Lifetime > 2 s is cut to 2, Rate > 100 to 100, EmitCount > 40 to 40, ZOffset to +-5, SpreadAngle signs dropped, Brightness ignored
--   * a loop emitter (kit Enabled, no EmitCount) plays for `dur` seconds (0.25 s when its Rate >= 100; `hold` seconds for a held set);
--     Rate <= 1.5 with no EmitCount is the kit's one-pulse toggle (burst 1)
--   * colour: kit hues are recoloured to the boss palette by luminance (white, grey and black stay neutral); sheets only where our
--     sprite is a sheet (FxTex_CK_SlashSheet 4x4)
local KD = script.Parent.KitDump
local Kit: { [string]: any } = {
	SlashExample = require(KD.CrimsonKnight_SlashExample),
	AstralCopy = require(KD.CrimsonKnight_AstralCopy),
	ParryBurst = require(KD.CrimsonKnight_ParryBurst),
	Parry = require(KD.CrimsonKnight_Parry),
	GuardBreak = require(KD.CrimsonKnight_GuardBreak),
	Block = require(KD.CrimsonKnight_Block),
	Pull = require(KD.CrimsonKnight_Pull),
	ChainAura = require(KD.CrimsonKnight_ChainAura),
	DeathEffect = require(KD.CrimsonKnight_DeathEffect),
	Spawn = require(KD.CrimsonKnight_Spawn),
	CurseAura = require(KD.CrimsonKnight_CurseAura),
	Shadow = require(KD.CrimsonKnight_Shadow),
	SummoningFree = require(KD.CrimsonKnight_SummoningFree),
	ShieldBreak = require(KD.CrimsonKnight_ShieldBreak),
	Crack = require(KD.CrimsonKnight_Crack),
	TechSphere = require(KD.CrimsonKnight_TechSphere),
}
Data.Kit = Kit

Data.SHEETS = table.freeze({ FxTex_CK_SlashSheet = "Grid4x4" }) -- our sprites that are flipbook sheets

Data.Clamps = {} :: { string }
local function note(msg: string)
	if not table.find(Data.Clamps, msg) then
		table.insert(Data.Clamps, msg)
	end
end

-- Palettes: kit hue -> boss colour by luminance (dark end .. mid .. light end).
local PAL = {
	Red = { light = hex("#FF7A82"), mid = P.Hot, dark = P.Deep },
	Gold = { light = hex("#FFF1B8"), mid = P.Gold2, dark = hex("#8A4B00"), white = hex("#FFF1B8") },
}
Data.Pal = PAL

local function lum(c: Color3): number
	return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
end
local function recolor(c: Color3, pal: any): Color3
	if pal == nil then
		return c
	end
	local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	local y = lum(c)
	if mx == 0 or (mx - mn) / mx < 0.12 then -- white, grey and black stay neutral (gold pal warms the white)
		return if y > 0.85 and pal.white then pal.white else c
	end
	if y < 0.6 then
		return pal.dark:Lerp(pal.mid, y / 0.6)
	end
	return pal.mid:Lerp(pal.light, math.min((y - 0.6) / 0.4, 1))
end

local function pair(r: any): { number }
	if type(r) == "number" then
		return { r, r }
	end
	return { r[1], r[2] }
end
local function range(r: any, f: ((number) -> number)?): any
	local p = pair(r)
	if f then
		p = { f(p[1]), f(p[2]) }
	end
	return if p[1] == p[2] then p[1] else { math.min(p[1], p[2]), math.max(p[1], p[2]) }
end
-- Keypoints {t, v}; a repeated time (the kit has "1, 1" end pairs) keeps the last value, as NumberSequence needs ascending times.
local function numKeys(keys: any): any
	local out = {}
	for _, k in keys do
		local n = #out
		if n > 0 and out[n][1] == k[1] then
			out[n] = { k[1], k[2] }
		else
			out[n + 1] = { k[1], k[2] }
		end
	end
	return out
end
local function colorKeys(keys: any, pal: any): any
	local out = {}
	for _, k in keys do
		local n = #out
		local key = { k[1], recolor(hex(k[2]), pal) }
		if n > 0 and out[n][1] == k[1] then
			out[n] = key
		else
			out[n + 1] = key
		end
	end
	return out
end
local function maxKey(keys: any): number
	local m = 0
	for _, k in keys do
		m = math.max(m, math.abs(k[2]))
	end
	return m
end

-- One kit emitter -> one layer (nil when it cannot play). `d` = dump name for the clamp notes.
local function layerOf(e: any, o: any, d: string): any?
	local a = e.attrs
	local who = d .. "." .. tostring(e.n)
	local shift = o.shift or 0
	local delay = math.max((if a and a.EmitDelay then a.EmitDelay else 0) + shift, 0)
	local life = pair(e.lifetime)
	if math.max(life[1], life[2]) > 2 then
		note(who .. ": lifetime " .. math.max(life[1], life[2]) .. " s cut to 2")
	end
	local l: any = {
		texture = e.tex,
		lifetime = range(e.lifetime, function(x)
			return math.clamp(x, 0.03, 2)
		end),
	}
	local cm = o.countMul or 1
	if a and a.EmitCount then
		local n = math.max(1, math.floor(a.EmitCount * cm + 0.5))
		if n > 40 then
			note(who .. ": EmitCount " .. a.EmitCount .. " cut to 40")
		end
		l.burst, l.at = math.min(n, 40), delay
	elseif e.rate <= 1.5 then
		l.burst, l.at = 1, delay
	else
		local r = e.rate * (o.rateMul or 1) * cm
		if r > 100 then
			note(who .. ": Rate " .. e.rate .. " cut to 100")
		end
		l.rate = math.clamp(r, 1, 100)
		local span = o.hold or o.dur or (if e.rate >= 100 then 0.25 else 0.5)
		l.window = { delay, delay + span }
	end
	l.speed = range(e.speed, function(x)
		return if math.abs(x) < 0.01 then 0 else x
	end)
	if type(l.speed) == "table" then
		l.speed = { math.max(l.speed[1], -30), l.speed[2] }
	elseif l.speed < 0 then
		l.speed = 0
		note(who .. ": negative Speed " .. e.speed[1] .. " (inward) replaced by an Inward shape")
		l.shape, l.shapeInOut, l.shapeStyle, l.shapeRadius = "Sphere", "Inward", "Surface", 2 * (o.s or 1)
	end
	local sp = e.spreadAngle
	if sp and (sp[1] ~= 0 or sp[2] ~= 0) then
		local x, y = math.abs(sp[1]), math.abs(sp[2])
		l.spread = if x == y then x else Vector2.new(x, y)
	end
	if e.acceleration and (e.acceleration[1] ~= 0 or e.acceleration[2] ~= 0 or e.acceleration[3] ~= 0) then
		local s = o.s or 1
		l.accel = Vector3.new(e.acceleration[1] * s, e.acceleration[2] * s, e.acceleration[3] * s)
	end
	if e.drag and e.drag > 0 then
		l.drag = math.min(e.drag, 20)
	end
	l.size = numKeys(e.size)
	l.transparency = numKeys(e.transparency)
	if maxKey(e.squash) > 0 then
		l.squash = numKeys(e.squash)
	end
	l.color = colorKeys(e.color, o.pal)
	if e.rotation and (e.rotation[1] ~= 0 or e.rotation[2] ~= 0) then
		l.rotation = range(e.rotation)
	end
	if e.rotSpeed and (e.rotSpeed[1] ~= 0 or e.rotSpeed[2] ~= 0) then
		l.rotSpeed = range(e.rotSpeed)
	end
	l.lightEmission = math.clamp(e.lightEmission or 0, 0, 1)
	if e.orientation and e.orientation ~= "FacingCamera" then
		l.orientation = e.orientation
	end
	if e.emissionDirection and e.emissionDirection ~= "Top" then
		l.emissionDirection = e.emissionDirection
	end
	if e.shape and e.shape ~= "Box" then
		l.shape, l.shapeStyle, l.shapeInOut = e.shape, e.shapeStyle or "Volume", e.shapeInOut or "Outward"
		if (e.shapePartial or 1) ~= 1 then
			l.shapePartial = e.shapePartial
		end
		local ps = e.partSize
		l.shapeRadius = math.clamp((if ps then math.max(ps[1], ps[3]) / 2 else 1.5) * (o.s or 1), 0.5, 60)
	end
	if e.zOffset and e.zOffset ~= 0 then
		if math.abs(e.zOffset) > 5 then
			note(who .. ": ZOffset " .. e.zOffset .. " cut to +-5")
		end
		l.zOffset = math.clamp(e.zOffset, -5, 5)
	end
	if e.lockedToPart then
		l.lockedToPart = true
	end
	local layout = Data.SHEETS[e.tex]
	if layout then
		l.flipbook = {
			layout = layout,
			mode = e.flipbookMode or "OneShot",
			fps = math.clamp(e.flipbookFramerate and e.flipbookFramerate[1] or 1, 1, 60),
		}
	end
	local lmax = math.max(life[1], life[2])
	local spd = math.max(math.abs(pair(e.speed)[1]), math.abs(pair(e.speed)[2]))
	l.spark = if spd > 12 then true else nil
	l.flash = if lmax <= 0.15 and (e.lightEmission or 0) >= 0.5 and maxKey(e.size) >= 4 then true else nil
	return l
end

local function liveOf(l: any): number
	local life = if type(l.lifetime) == "table" then l.lifetime[2] else l.lifetime
	local span = if l.window then l.window[2] - l.window[1] else 0
	return (l.burst or 0) + (l.rate or 0) * math.min(life, span)
end

Data.Coverage = {} :: { [string]: { used: number, total: number, seen: { [any]: boolean } } }

local function unit(v: { number }): Vector3
	local m = math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3])
	return Vector3.new(v[1] / m, v[2] / m, v[3] / m)
end

-- Kit dump -> groups { offset = kit studs (x pos, flattened when o.flat), up = aim, layers }.
-- o: pal, only (fn), names {[n]=true}, groups {[g]=true}, s, pos, flat, noOffset, upY, center, shift, dur, hold, rateMul, countMul.
local function fromKit(dump: any, o: any): { any }
	local out, byKey, order = {}, {}, {}
	local cov = Data.Coverage[dump.name] or { used = 0, total = #dump.emitters, seen = {} }
	Data.Coverage[dump.name] = cov
	for _, e in dump.emitters do
		if o.only and not o.only(e) then
			continue
		end
		if o.names and not o.names[e.n] then
			continue
		end
		if o.groups and not o.groups[e.g] then
			continue
		end
		local l = layerOf(e, o, dump.name)
		if l == nil then
			continue
		end
		if not cov.seen[e] then
			cov.seen[e] = true
			cov.used += 1
		end
		local at = e.at or { 0, 0, 0 }
		local ctr = o.center
		local x, y, z =
			at[1] - (if ctr then ctr.X else 0), at[2] - (if ctr then ctr.Y else 0), at[3] - (if ctr then ctr.Z else 0)
		if o.flat then
			y = 0
		end
		local up = e.up
		local key =
			string.format("%s|%.1f|%.1f|%.1f|%s", tostring(e.g), x, y, z, if up then table.concat(up, ",") else "y")
		local g = byKey[key]
		if g == nil then
			local pos = o.pos or 1
			g = {
				offset = if o.noOffset then Vector3.new(0, 0, 0) else Vector3.new(x * pos, y * pos, z * pos),
				up = if up and not o.upY then unit(up) else Vector3.new(0, 1, 0),
				chunks = { {} },
			}
			byKey[key] = g
			table.insert(order, g)
		end
		local chunk = g.chunks[#g.chunks]
		local live = 0
		for _, x2 in chunk do
			live += liveOf(x2)
		end
		if #chunk >= 6 or live + liveOf(l) > 150 then
			chunk = {}
			table.insert(g.chunks, chunk)
		end
		table.insert(chunk, l)
	end
	for _, g in order do
		for _, chunk in g.chunks do
			table.insert(out, { offset = g.offset, up = g.up, layers = chunk })
		end
	end
	return out
end

local function join(...: { any }): { any }
	local out = {}
	for _, groups in { ... } do
		for _, g in groups do
			table.insert(out, g)
		end
	end
	return out
end

local function C(a: Color3, b: Color3): any
	return { { 0, a }, { 1, b } }
end
local function fade(mid: number?): any
	return { { 0, 0 }, { mid or 0.6, 0.25 }, { 1, 1 } }
end
local function shrink(a: number, b: number?): any
	return { { 0, a }, { 1, b or 0 } }
end
local function L(o: { [string]: any }): { [string]: any }
	o.transparency = o.transparency or fade()
	return table.freeze(o)
end
local function hand(layers: { any }): { any }
	return { { offset = Vector3.new(0, 0, 0), up = Vector3.new(0, 1, 0), layers = layers } }
end

local RED, GOLD = PAL.Red, PAL.Gold
local S = Data.SHEET
local function at(x: number, z: number): (any) -> boolean -- the kit emitters on the attachment at kit (x, z)
	return function(e: any): boolean
		return e.at ~= nil and e.at[1] == x and e.at[3] == z
	end
end
local function names(...: string): { [string]: boolean }
	local t = {}
	for _, n in { ... } do
		t[n] = true
	end
	return t
end
local ground = { ["HumanoidRootPart.G"] = true }
-- The Astral Copy "Wiggly" emitters are the kit's manga lettering (third-party glyph art): never replayed.
local function noGlyph(e: any): boolean
	return string.find(e.n or "", "Wiggly", 1, true) == nil
end
-- Faceted diamond shards (red) rising or bursting, and embers: the only particles the Knight's shapes need besides chips.
local function shards(o: { [string]: any }): { [string]: any }
	local l: { [string]: any } = {
		texture = "FxTex_CrystalShard",
		lifetime = { 1.2, 2.0 },
		speed = { 3, 6 },
		spread = 25,
		size = 0.7,
		color = C(P.Armor, P.Deep),
		lightEmission = 0.35,
		transparency = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
		rotSpeed = { -120, 120 },
	}
	for k, v in o do
		l[k] = v
	end
	return L(l)
end
local function sparks(o: { [string]: any }): { [string]: any }
	local l: { [string]: any } = {
		texture = "FxTex_Ember",
		lifetime = { 0.8, 1.4 },
		speed = { 3, 7 },
		spread = 40,
		size = shrink(0.45),
		color = C(hex("#FF8A1A"), P.Deep),
		lightEmission = 0.8,
		spark = true,
		low = "skip",
	}
	for k, v in o do
		l[k] = v
	end
	return L(l)
end
local SLASH_CENTER = Vector3.new(11.75, 0, 12) -- middle of the Slash Example hit pattern (the five hit attachments)

-- Sets: name -> groups. Names are what CrimsonKnightFx plays; the kit effect behind each is in Data.Beats[*].Kit and the doc table.
local sets: { [string]: { any } } = {
	-- BladeRush -----------------------------------------------------------------------------------------------------------
	-- telegraph: ChainAuraVFX ground discs + rising traces at the feet; launch: Astral Copy ring group; trail: Slash Example Slice
	-- streaks (blurred lines along the dash); brake: Astral Copy flare / ring / spark / smoke group + impact flashes; row: the whole
	-- Slash Example combo (0.3 / 0.5 / 0.7 / 0.9 s) centred on the row, a hit stack per die, the finisher spray at the row ends.
	BR_Windup = hand({
		shards({ burst = 3, at = 0.2, speed = { 5, 9 }, spread = 60 }),
		shards({ burst = 3, at = 0.5, speed = { 5, 9 }, spread = 60 }),
	}),
	BR_Launch = fromKit(
		Kit.AstralCopy,
		{ groups = { ["1"] = true }, only = noGlyph, pal = RED, s = S * 0.5, countMul = 0.5 }
	),
	BR_Trail = fromKit(Kit.SlashExample, {
		only = function(e)
			return e.at[3] == -9.5 and e.up ~= nil and e.up[1] == 1
		end,
		pal = RED,
		noOffset = true,
		upY = true,
		shift = -0.32,
		s = S * 0.7,
	}),
	BR_Brake = join(
		fromKit(Kit.AstralCopy, { groups = { ["2"] = true }, only = noGlyph, pal = RED, s = S * 0.6, countMul = 0.5 }),
		fromKit(Kit.AstralCopy, { groups = { Impact = true }, only = noGlyph, pal = RED, s = S * 0.6 })
	),
	-- row cut: the Slash Example star flare (the long thin cross lines) at each end of the row, red; the finisher spray is the red
	-- shard slivers flying off each end. The kit's blue disc and rings are NOT replayed (mockup 25 draws one line).
	BR_RowStar = fromKit(Kit.SlashExample, {
		only = function(e)
			return e.n == "star"
		end,
		pal = RED,
		noOffset = true,
		s = 1,
		countMul = 0.5,
	}),
	BR_RowEnd = hand({
		shards({
			burst = 3,
			at = 0,
			speed = { 14, 26 },
			spread = 25,
			size = 1.0,
			lifetime = { 0.5, 0.8 },
			spark = true,
		}),
	}),
	BR_Petals = hand({
		L({
			texture = "FxTex_Leaf",
			rate = 10,
			window = { 0, 1.2 },
			lifetime = { 1.0, 1.6 },
			speed = { 1, 3 },
			spread = 180,
			accel = Vector3.new(0, 1.5, 0),
			rotSpeed = { -90, 90 },
			size = 0.6,
			color = C(P.Crimson, P.Deep),
			lightEmission = 0.3,
			low = "skip",
			spark = true,
		}),
	}),
	-- ShadowRanks: Particle Pack shadow (black puffs, rising smoke, inward suck) + ChainAuraVFX black ground disc; plant = Crack-01 floor
	-- crack + the parry ring / arcs / sparks recoloured; rise = Spawn star burst + the shadow puffs.
	SR_Windup = hand({ shards({ rate = 3, window = { 0, 1.0 }, color = C(P.Hot, P.Black), speed = { 2, 4 } }) }),
	SR_Plant = join(fromKit(Kit.Crack, { pal = RED, s = S }), fromKit(Kit.Parry, { pal = RED, s = S })),
	SR_Rise = join(
		fromKit(Kit.Spawn, { pal = RED, s = S }),
		fromKit(Kit.Shadow, { pal = RED, dur = 1.2, flat = true, s = S, rateMul = 0.6 })
	),
	-- ParryStance: Summoning Free VFX charge (circle, rising traces), plant = Shield-Break-01 + Parry burst, reflect = Block + parry,
	-- counter = the Slash Example hit-1 stack, break = guard break rings + Shield-Break-01, sword hit = Pull sparks, ward = Tech Sphere hex.
	PS_Windup = hand({
		sparks({ rate = 8, window = { 0, 1.0 }, color = C(hex("#FFF1B8"), hex("#8A4B00")), speed = { 4, 8 } }),
	}),
	PS_Plant = join(
		fromKit(Kit.ShieldBreak, { pal = GOLD, dur = 0.3, s = S }),
		fromKit(Kit.ParryBurst, { pal = GOLD, s = S })
	),
	PS_Parry = join(fromKit(Kit.Block, { pal = GOLD, s = S * 0.55 }), fromKit(Kit.Parry, { pal = GOLD, s = S * 0.55 })),
	PS_Counter = fromKit(Kit.SlashExample, { only = at(21.5, 0), pal = GOLD, noOffset = true, shift = -0.3, s = 1 }),
	PS_Break = join(
		fromKit(Kit.GuardBreak, { pal = GOLD, s = S * 0.8 }),
		fromKit(Kit.ShieldBreak, { pal = GOLD, dur = 0.3, s = S * 0.8 })
	),
	PS_Hit = fromKit(Kit.Pull, {
		groups = { ["Rage Pull.Attachment"] = true },
		pal = GOLD,
		noOffset = true,
		dur = 0.2,
		countMul = 0.6,
		s = 1,
	}),
	PS_Hold = fromKit(Kit.TechSphere, {
		only = function(e)
			return e.g ~= nil and string.find(e.g, "Bubble", 1, true) ~= nil
		end,
		pal = GOLD,
		hold = 8,
		rateMul = 0.4,
		noOffset = true,
		s = 1,
	}),
	-- VowMark: ChainAuraVFX stars + the four beam-end sparkles gather at the sword, Summoning Free VFX circle is the stamp, ChainAuraVFX
	-- ground discs are the held seal, Pull (red hit stack) is the strike, Shield-Break-01 + Death effect shards are the break.
	VM_Gather = join(
		fromKit(Kit.ChainAura, { groups = { ["HumanoidRootPart.A"] = true }, pal = RED, dur = 1.0, s = S * 0.8 }),
		fromKit(Kit.ChainAura, {
			groups = {
				["HumanoidRootPart.Beam0"] = true,
				["HumanoidRootPart.Beam0_1"] = true,
				["HumanoidRootPart.Beam1"] = true,
				["HumanoidRootPart.Beam1_1"] = true,
			},
			pal = RED,
			dur = 1.0,
			flat = true,
			pos = S * 0.8,
			s = S * 0.8,
		})
	),
	VM_Stamp = fromKit(Kit.SummoningFree, { pal = RED, dur = 0.5, flat = true, rateMul = 0.5, s = 1 }),
	VM_Hold = fromKit(Kit.ChainAura, { groups = ground, pal = RED, hold = 8, flat = true, rateMul = 0.15, s = 1 }),
	VM_Strike = fromKit(Kit.Pull, { pal = RED, dur = 0.2, noOffset = true, upY = true, s = 1 }),
	VM_Break = join(
		fromKit(Kit.ShieldBreak, { pal = RED, dur = 0.3, s = 1 }),
		fromKit(Kit.DeathEffect, { pal = RED, s = 1 })
	),
	-- CrimsonFury: SasukeCurseAura (crescent swirls, ground trace, rocks) is the aura; slam = Crack-01 + Shield-Break-01 + the Slash Example
	-- final circle slash; a thin slice of the aura rides each lane enemy.
	CF_Windup = fromKit(Kit.CurseAura, { groups = ground, pal = RED, dur = 1.0, flat = true, rateMul = 0.6, s = S }),
	CF_Slam = join(
		fromKit(Kit.Crack, { pal = RED, s = S }),
		fromKit(Kit.ShieldBreak, { pal = RED, dur = 0.3, s = S }),
		fromKit(Kit.SlashExample, {
			only = function(e)
				return e.at[1] == 23.5 and e.at[3] == 23.5
			end,
			pal = RED,
			noOffset = true,
			shift = -0.9,
			s = S * 0.6,
		})
	),
	CF_Aura = fromKit(Kit.CurseAura, { pal = RED, hold = 6, flat = true, rateMul = 0.5, s = S }),
	CF_Enemy = fromKit(Kit.CurseAura, {
		names = names("S", "Aura"),
		pal = RED,
		hold = 6,
		flat = true,
		noOffset = true,
		rateMul = 0.3,
		s = 1,
	}),
	-- Boss moments: roar rings (guard break rings + floor crack), death (Death effect shards), entrance (Spawn + crack + Shield-Break-01),
	-- the pillar (Summoning Free VFX rising traces).
	Roar = join(fromKit(Kit.GuardBreak, { pal = RED, s = S }), fromKit(Kit.Crack, { pal = RED, s = S })),
	Death = fromKit(Kit.DeathEffect, { pal = RED, s = S }),
	Death_Petals = hand({
		L({
			texture = "FxTex_Leaf",
			rate = 14,
			window = { 0, 2.0 },
			lifetime = { 1.2, 1.8 },
			speed = { 2, 5 },
			spread = 40,
			accel = Vector3.new(0, 4, 0),
			rotSpeed = { -100, 100 },
			size = 0.9,
			color = C(P.Hot, P.Deep),
			lightEmission = 0.4,
			transparency = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } },
		}),
		L({
			texture = "FxTex_Ember",
			rate = 10,
			window = { 0, 2.0 },
			lifetime = { 1.0, 1.6 },
			speed = { 2, 4 },
			accel = Vector3.new(0, 3, 0),
			size = shrink(0.35),
			color = C(P.Gold2, P.Deep),
			low = "skip",
			spark = true,
		}),
	}),
	Entrance = join(
		fromKit(Kit.Spawn, { pal = RED, s = S }),
		fromKit(Kit.Crack, { pal = RED, s = S }),
		fromKit(Kit.ShieldBreak, { pal = RED, dur = 0.3, s = S })
	),
	-- idle: the ChainAuraVFX ground discs at a quarter of the kit rate, 4.5 s windows re-armed every 4 s
	Idle = hand({
		shards({
			rate = 4,
			window = { 0, 4.5 },
			lifetime = { 1.6, 2 }, -- EmitterLayers caps a life at 2 s, so the drift is twice as fast
			speed = { 4, 6 },
			spread = 15,
			shape = "Cylinder",
			shapeStyle = "Volume",
			shapeInOut = "Outward",
			shapeRadius = 5,
			size = { { 0, 0.8 }, { 1, 0.4 } },
		}),
		sparks({
			rate = 0.7,
			window = { 0, 4.5 },
			speed = { 2, 3 },
			spread = 20,
			shape = "Cylinder",
			shapeStyle = "Volume",
			shapeInOut = "Outward",
			shapeRadius = 5,
		}),
	}),
	Entrance_Pillar = hand({
		shards({ burst = 8, at = 0.5, speed = { 10, 18 }, spread = 12, size = 1.0, lifetime = { 1.0, 1.6 } }),
	}),
}
Data.Sets = table.freeze(sets)

-- Kit emitters carry their own particle sizes (a Star burst is 24 studs at k = 1) and the call site multiplies them by k = boss height / 17,
-- so a taller boss (the stage / old 52 stud model) drew a 70 stud starburst. EmitScale caps k so no particle of a set exceeds ArenaCap.
local function maxSizeOf(groups: { any }): number
	local m = 0
	for _, g in groups do
		for _, l in g.layers do
			local sz = l.size
			if type(sz) == "number" then
				m = math.max(m, sz)
			elseif type(sz) == "table" then
				for _, key in sz do
					m = math.max(m, key[2])
				end
			end
		end
	end
	return m
end
local maxSize = {}
for name, groups in sets do
	maxSize[name] = maxSizeOf(groups)
end
Data.SetMaxSize = table.freeze(maxSize)

function Data.EmitScale(name: string, k: number): number
	local m = Data.SetMaxSize[name]
	if m and m * k > Data.ArenaCap then
		return Data.ArenaCap / m
	end
	return k
end

-- Beats per ability: what the player sees at each of the three hooks, the kit effect copied, the mockups matched (file numbers in
-- Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/NN_exec-*.png) and the Feel recipes fired. Every ability has all
-- three beats (the spec checks it). Hooks: Telegraph = Windup, Cast = Cast (the strike frame), Impact = Impact (board / lane result).
Data.Beats = table.freeze({
	BladeRush = table.freeze({
		Telegraph = "four flat red chevrons down the lane (pulsing 2 Hz) and a thin red outline on the target row, three crescent swooshes and shards at the feet, a thin red outline on the boss",
		Cast = "great-sword cleave (clip CrimsonKnight_BladeRush): a swept red ribbon that follows the baked sword-tip path across the front, dust, chips, ring and floor crack at the plant foot, 3 frame hit stop + shake + camera push at the impact; dash: dust at the launch, translucent real-material afterimage clones every 45 ms, speed lines, brake ring + 8-point burst + beige chips + floor crack + Astral Copy dust (no glyph emitters)",
		Impact = "one 8-cell red line with a white-pink core that sweeps across the row in the sword's direction in 0.2 s from the impact, spiky yellow-orange bursts and red shard slivers at both ends, a white flash on each die as the line passes it, then a steel padlock with crossed chains and a red arc on each of the five dice",
		Kit = "Slash Example (star flare, hit timing), Astral Copy (launch and brake dust, glyphs excluded), Slash Example Slice streaks (trail)",
		Mockups = { 25, 53 },
		Feel = { "BR_Dash", "BR_Brake", "BR_Row" },
		Layers = { "BR_Windup", "BR_Launch", "BR_Trail", "BR_Brake", "BR_RowStar", "BR_RowEnd", "BR_Petals" },
	}),
	ShadowRanks = table.freeze({
		Telegraph = "dark disc and a red target ring with four diamond studs under the boss, dark motes",
		Cast = "sword plant: thick raised red ring, twelve faceted red spikes, a crack web in the floor, a huge dark silhouette of the knight behind at 40 percent, rock chips",
		Impact = "the shadow knight (a dark translucent clone) walks out of two dark crescent ribbons with a smaller red ring and red diamonds",
		Kit = "Crack-01 + Parry (plant accents), Spawn + Particle Pack shadow (rise accents)",
		Mockups = { 28, 51 },
		Feel = { "SR_Plant" },
		Layers = { "SR_Windup", "SR_Plant", "SR_Rise" },
	}),
	ParryStance = table.freeze({
		Telegraph = "gold target ring with four studs at the boss feet, gold sparks gathering, gold outline on the boss",
		Cast = "sword plant: gold shock ring, 8-point gold star at the sword base, burst",
		Impact = "a translucent faceted gold dome with a thick gold floor ring and star points for 6 s; each reflect: white-gold equator band and eight spikes, a gold crescent to the die with gold chips, a white-gold flash tile; break: ten gold shards, dome and sword gone, three gold stars orbit the head",
		Kit = "Shield-Break-01 + Parry burst (plant), Block + parry (reflect), Slash Example hit 1 (counter), guard break + Shield-Break-01 (break), Pull (sword hit), Tech Sphere (hold)",
		Mockups = { 31, 54, 57 },
		Feel = { "PS_Plant", "PS_Parry", "PS_Counter", "PS_Break" },
		Layers = { "PS_Windup", "PS_Plant", "PS_Parry", "PS_Counter", "PS_Break", "PS_Hit", "PS_Hold" },
	}),
	VowMark = table.freeze({
		Telegraph = "a small red ring at the blade tip, red diamonds gathering, thin red outline on the boss",
		Cast = "seven thin red threads (the middle one thicker) from the blade tip to the die with diamonds travelling on them, a red target ring, then the seal stamps: crossed red chains and a 12-point burst (scale pop 0 to 1.15 to 1.0 in 180 ms)",
		Impact = "the oath seal (ring, hexagram, diamond, three chain links, three arrows, a dashed ring) turns and pulses; held visible 0.3 s before the strike, a tall crystal blade falls in 100 ms with a 12-point burst and two cube chunks; broken: links snap, red petals",
		Kit = "ChainAuraVFX (stars, sparkles), Summoning Free VFX (stamp), Pull (strike), Shield-Break-01 + Death effect (break)",
		Mockups = { 35, 56, 58 },
		Feel = { "VM_Plant", "VM_Stamp", "VM_Strike", "VM_Break" },
		Layers = { "VM_Gather", "VM_Stamp", "VM_Hold", "VM_Strike", "VM_Break" },
	}),
	CrimsonFury = table.freeze({
		Telegraph = "thick red ring with studs round the boss, polygonal flame tongues ramping, red outline on the lane enemies",
		Cast = "the blade slams down: a raised red ring, an 8-point floor burst, red spikes, a hex crack web, three nested crescent rings, a thin polygonal shield outline",
		Impact = "a polygonal flame aura on the boss for 6 s, red diamond sparks, red outline and speed streaks on the lane enemies",
		Kit = "Crack-01 + Shield-Break-01 + Slash Example final (slam), SasukeCurseAura (accent), Curse aura (enemies)",
		Mockups = { 38, 55 },
		Feel = { "CF_Slam" },
		Layers = { "CF_Windup", "CF_Slam", "CF_Aura", "CF_Enemy" },
	}),
})

-- Boss-level moments (not abilities): what each plays and the mockups matched.
Data.Moments = table.freeze({
	Phase2 = table.freeze({
		Mockups = { 33 },
		Feel = "Phase2",
		Layers = { "Roar" },
		Note = "double ring with studs, one long zig-zag floor crack, red diamonds, deep red wash 35 percent",
	}),
	Phase3 = table.freeze({
		Mockups = { 29 },
		Feel = "Phase3",
		Layers = { "Roar" },
		Note = "branching crack network, four crescent ripples, red diamonds, deep red wash 55 percent",
	}),
	Death = table.freeze({
		Mockups = { 37 },
		Feel = "Death",
		Layers = { "Death", "Death_Petals" },
		Note = "gold dashed ring, 12-point burst, 18 red faceted shards, rocks, sword stays planted, petals",
	}),
	Idle = table.freeze({
		Mockups = { 32 },
		Layers = { "Idle" },
		Note = "flat dark red target ring with four studs and a dark disc, red diamond shards and two orange sparks drifting up",
	}),
	Entrance = table.freeze({
		Mockups = { 40 },
		Feel = "Entrance",
		Layers = { "Entrance", "Entrance_Pillar" },
		Note = "target ring, faceted light pillar, shards, kneeling landing with ring burst, spikes, chips and a crack star",
	}),
})

Data.ObjectSpec = table.freeze({
	ParrySword = table.freeze({
		Height = 8.25, -- 0.55 of the 15 stud boss (mockup 57), set from Dim.SwordHeight
		Parts = 9,
		Hits = 4,
		Shards = 8,
		Mockups = { 57, 31 },
	}),
	OathSeal = table.freeze({
		Diameter = 9, -- 1.5 cells (Dim.SealDiameter)
		Parts = 11,
		Links = 3,
		Hits = 4,
		Mockups = { 58, 35 },
	}),
})

-- Curves ------------------------------------------------------------------------------------------------------------

-- Scale pop 0 -> 1.15 -> 1.0 over `seconds` (the seal stamp, 180 ms).
function Data.Pop(t: number, seconds: number): number
	local u = math.clamp(t / seconds, 0, 1)
	if u < 0.6 then
		local v = u / 0.6
		return 1.15 * (1 - (1 - v) ^ 2)
	end
	return 1.15 - 0.15 * ((u - 0.6) / 0.4)
end

-- BladeRush afterimage times for a dash lasting `dash` seconds: one every GhostEvery from 0 (at most `cap`).
function Data.GhostTimes(dash: number, cap: number): { number }
	local out = {}
	local t = 0
	while t < dash and #out < cap do
		table.insert(out, t)
		t += Data.GhostEvery
	end
	return out
end

-- Ghost opacity `age` seconds after it spawned: 0.35 fading to 0 over GhostFade.
function Data.GhostAlpha(age: number): number
	return Data.Style.GhostMaxAlpha * math.clamp(1 - age / Data.GhostFade, 0, 1)
end

-- Position of orbiting link k of n at time t (seal ring of radius r, turning slowly).
function Data.LinkOrbit(k: number, n: number, t: number, r: number): (number, number)
	local a = (k / n) * 2 * math.pi + t * 0.8
	return math.cos(a) * r, math.sin(a) * r
end

-- 1 Hz pulse 0..1.
function Data.Pulse(t: number): number
	return 0.5 + 0.5 * math.sin(t * 2 * math.pi)
end

-- Blade glint growth over the last 2 s before StrikeAt: 0 before, 1 at the strike.
function Data.GlintGrow(secondsLeft: number): number
	return math.clamp(1 - secondsLeft / 2, 0, 1)
end

-- Ring countdown fraction left (1 at the cast, 0 at the strike).
function Data.Countdown(secondsLeft: number, total: number): number
	if total <= 0 then
		return 0
	end
	return math.clamp(secondsLeft / total, 0, 1)
end

-- Ballistic position after t seconds (shards, links, pips).
function Data.Ballistic(vx: number, vy: number, vz: number, t: number, g: number): (number, number, number)
	return vx * t, vy * t - 0.5 * g * t * t, vz * t
end

return table.freeze(Data)
