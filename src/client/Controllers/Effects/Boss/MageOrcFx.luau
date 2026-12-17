--!strict
-- Mage Orc (W1B2, kit HexWarlord, variant CursedKing) boss VFX: GravityHymn, RaiderCall, HellfireMeteor, WarChant, HexBarrier, the
-- breakable objects GravityRune / MeteorCore / RitualTotem, the persistent board / lane states (slowed dice, meteor markers, chant
-- ward shells, barrier dome) and the boss-level moments (entrance, phase 2 / 3, death, idle aura). Docs: docs/BOSS_VFX_MAGEORC.md.
--
-- Rebuilt from the mockups (flat-shaded FACETED shapes, never smoke or soft blobs): every hero shape is a pooled mesh (Fx_Orb icosphere,
-- Fx_Diamond shard, W2_FloorSpike crystal, W2_DomeShell dome, ...) or one of our sprite rings on a flat part (SpikeRing thorn ring,
-- RuneSeal rune ring, CrackWeb cracks). Emitters (Data.Sparks and two kit steps) only add sparks, embers, motes and dust.
-- Sizes: ground / board / object effects in cells (Data.Cells), boss-attached ones as a factor of the boss height capped in cells.
--
-- Entry points, all called through Boss/BossFxRegistry (this module is required lazily on first use):
--   Ability(id, hook, model, rig, info)  Windup / Cast / Impact     Object(record)  breakable objects (spawn / hit / break / expire)
--   State(record, enemies)  A records Phase "state" (strike / clear / ward_end); AnyState = the shared GlacialArmor shield fraction
--   Sync(snapshot, enemies) BossEffects (slow / mark / ward)        Spawned / Hp / Killed / Removed (e)  boss-level moments    Clear()
-- Authoritative gameplay stays on the server: nothing here is read back. Reduced motion keeps the flat telegraph rings and drops
-- shake / hit-stop / debris / flying shards and the spark layers; the Low tier (phones) halves counts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout)
local MatchClock = require(script.Parent.Parent.Parent.MatchClock)
local NetClient = require(script.Parent.Parent.Parent.NetClient)
local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic)
local Fx = require(script.Parent.Parent.FxLib)
local FxCore = require(script.Parent.Parent.FxCore)
local Emitters = require(script.Parent.Parent.EmitterLayers)
local BossFxData = require(script.Parent.Parent.BossFxData)
local HitCounter = require(script.Parent.Parent.HitCounter)
local Data = require(script.Parent.MageOrcFxData)

local MageOrcFx = {}
local P = Data.Palette
local TEX = Data.TEX
local NEON = Enum.Material.Neon
local PLASTIC = Enum.Material.SmoothPlastic
local SLATE = Color3.fromHex("#4A4458")
local C = Layout.CELL_SIZE
local TAU = math.pi * 2

-- Helpers --------------------------------------------------------------------------------------------------------------

local function reduced(): boolean
	return SettingsLogic.get("reducedMotion") == true
end

local function low(): boolean
	return Fx.Tier(reduced()) == "Low"
end

local function mult(): number
	return math.max(MatchClock.Mult(), 1)
end

local function secs(x: number): number -- authored seconds -> real seconds (sim speed)
	return x / mult()
end

-- Game feel (Controllers/Effects/Feel.luau): looked up on first use, so this works with or without it. Each preset fires once.
local feelMod: any = nil
local feelTried = false
local function feel(fn: string, ...: any)
	if not feelTried then
		feelTried = true
		local inst = script.Parent.Parent:FindFirstChild("Feel")
		if inst and inst:IsA("ModuleScript") then
			local ok, m = pcall(require, inst)
			if ok and type(m) == "table" then
				feelMod = m
			end
		end
	end
	local f = if feelMod then feelMod[fn] else nil
	if type(f) == "function" then
		local ok, err = pcall(f, ...)
		if not ok then
			warn("[MageOrcFx] Feel." .. fn .. " failed: " .. tostring(err))
		end
	end
end
local function shake(trauma: number)
	if not reduced() then
		feel("Shake", trauma)
	end
end
local function hitStop(frames: number)
	if not reduced() then
		feel("HitStop", frames)
	end
end
local function flash(color: Color3, alpha: number, ms: number)
	feel("Flash", color, if reduced() then math.min(alpha, 0.2) else alpha, ms)
end
local function vignette(color: Color3, alpha: number, inMs: number, holdMs: number, outMs: number)
	feel("Vignette", color, if reduced() then math.min(alpha, 0.1) else alpha, inMs, holdMs, outMs)
end
local function punch(fovDelta: number, ms: number)
	if not reduced() then
		feel("Punch", fovDelta, ms)
	end
end
local function debris(cf: CFrame, opts: { [string]: any })
	if not reduced() then
		feel("Debris", cf, opts)
	end
end
local function crack(cf: CFrame, size: number, ms: number)
	feel("Crack", cf, size, ms)
end
local function dustRing(cf: CFrame, radius: number, ms: number)
	feel("DustRing", cf, radius, ms)
end
local function preset(name: string, cf: CFrame?, scale: number?)
	feel("Play", name, cf, scale)
end

local function ground(p: Vector3): Vector3
	return Vector3.new(p.X, Layout.Y + 0.15, p.Z)
end

local function flat(p: Vector3, yaw: number?): CFrame
	return CFrame.new(p) * CFrame.Angles(0, yaw or 0, 0)
end

-- CFrame whose local +Y points along `d`.
local function upAlong(p: Vector3, d: Vector3): CFrame
	return CFrame.lookAt(p, p + d) * CFrame.Angles(-math.pi / 2, 0, 0)
end

local function fadeWin(t: number, dur: number, fin: number, fout: number): number -- 0..1 envelope
	return math.clamp(math.min(t / math.max(fin, 1e-3), (dur - t) / math.max(fout, 1e-3)), 0, 1)
end

local folder: Folder? = nil
local function root(): Folder
	local f = folder
	if f == nil or f.Parent == nil then
		f = Instance.new("Folder")
		f.Name = "MageOrcFx"
		f.Parent = workspace
		folder = f
	end
	return f :: Folder
end

type Owned = { { inst: Instance, pooled: boolean } }

local function cleanup(owned: Owned)
	for i = #owned, 1, -1 do
		local o = owned[i]
		if o.pooled then
			Fx.Release(o.inst :: any)
		else
			o.inst:Destroy()
		end
		owned[i] = nil
	end
end

local function plain(
	owned: Owned,
	shape: Enum.PartType,
	color: Color3,
	size: Vector3,
	cf: CFrame,
	material: Enum.Material?
): BasePart
	local part = Instance.new("Part")
	part.Shape = shape
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material, part.Color, part.Size, part.CFrame, part.Transparency = material or NEON, color, size, cf, 1
	part.Parent = root()
	table.insert(owned, { inst = part, pooled = false })
	return part
end

-- Items: one drawable shape. `base` is its peak opacity (1 = solid); put() places it and fades it (alpha 0..1).
type Item = { part: BasePart?, label: ImageLabel?, base: number }

local function mesh(owned: Owned, key: string, color: Color3, opacity: number?, mat: Enum.Material?): Item
	local part = Fx.Part(key, { Parent = root(), Color = color, Material = mat or NEON, Transparency = 1 })
	if part then
		table.insert(owned, { inst = part, pooled = true })
	end
	return { part = part, label = nil, base = opacity or 1 }
end

local function block(owned: Owned, color: Color3, opacity: number?, mat: Enum.Material?): Item
	local part = plain(owned, Enum.PartType.Block, color, Vector3.one, CFrame.new(0, -500, 0), mat or NEON)
	return { part = part, label = nil, base = opacity or 1 }
end

-- A flat sprite ring on a transparent part (SurfaceGui, so it is not hidden by the part's own transparency).
local function spr(owned: Owned, key: string, color: Color3, opacity: number?): Item
	local part = plain(owned, Enum.PartType.Block, color, Vector3.new(1, 0.06, 1), CFrame.new(0, -500, 0), PLASTIC)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(256, 256)
	gui.Parent = part
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = FxCore.EMITTER_TEXTURES[key] or ""
	img.ImageColor3 = color
	img.ImageTransparency = 1
	img.Parent = gui
	return { part = part, label = img, base = opacity or 1 }
end

local function put(it: Item, cf: CFrame, size: any, alpha: number)
	local p = it.part
	if p == nil then
		return
	end
	local a = math.clamp(alpha, 0, 1)
	if it.label then
		local d = math.max(size :: number, 0.1)
		p.CFrame, p.Size = cf, Vector3.new(d, 0.06, d)
		it.label.ImageTransparency = 1 - it.base * a
	else
		p.CFrame = cf
		p.Size = if typeof(size) == "number" then Vector3.one * math.max(size, 0.05) else size
		p.Transparency = 1 - it.base * a
	end
end

local function recolor(it: Item, color: Color3)
	if it.label then
		it.label.ImageColor3 = color
	elseif it.part then
		it.part.Color = color
	end
end

local handles: { [any]: boolean } = {}
local limiter = Fx.Limiter(40)
local objLimiter = Fx.Limiter(12)

-- One timed effect on the shared loop; build creates the items and returns step(t, u). nil when over a cap.
local function run(duration: number, build: (owned: Owned) -> (number, number) -> ()): any
	if Fx.Live() >= Fx.GLOBAL_CAP then
		return nil
	end
	local owned: Owned = {}
	local ok, step = pcall(build, owned)
	if not ok then
		cleanup(owned)
		warn("[MageOrcFx] build failed: " .. tostring(step))
		return nil
	end
	local t = 0
	local handle: any = nil
	handle = Fx.Run(function(dt: number)
		t += dt
		local sok, err = pcall(step, t, math.min(t / duration, 1))
		if not sok then
			warn("[MageOrcFx] step failed: " .. tostring(err))
			return true
		end
		return t >= duration
	end, function()
		cleanup(owned)
		handles[handle] = nil
	end, limiter)
	if handle == nil then
		cleanup(owned)
		return nil
	end
	handles[handle] = true
	return handle
end

-- Emitters (sparks / motes only) -------------------------------------------------------------------------------------------

-- Emitters this boss' plays hold right now (finished plays drop out): a soft guard under the pool cap (200 for the whole game).
local function heldEmitters(): number
	local n = 0
	for h in table.clone(handles) do
		if (h :: any).count then
			if (h :: any).isDone() then
				handles[h] = nil
			else
				n += (h :: any).count
			end
		end
	end
	return n
end

local function emitterBudgetOk(add: number): boolean
	return heldEmitters() + add <= (if low() then Data.MaxBossEmitters // 2 else Data.MaxBossEmitters)
end

local function track(started: { any }, count: number): any
	if #started == 0 then
		return nil
	end
	local composite: any = { count = count }
	function composite.cancel()
		for _, h in started do
			h.cancel()
		end
	end
	function composite.isDone(): boolean
		for _, h in started do
			if not h.isDone() then
				return false
			end
		end
		return true
	end
	handles[composite] = true
	return composite
end

-- Spark burst from Data.Sparks at cf (emission along cf's up axis).
local function sparks(name: string, cf: CFrame, k: number?)
	local layers = (Data.Sparks :: any)[name]
	if layers == nil or reduced() or not emitterBudgetOk(#layers) then
		return
	end
	local h = Emitters.Play(layers, cf, false, k or 1, nil, "Boss", nil, mult())
	if h then
		track({ h }, #layers)
	end
end

-- A kit replay step (small spark bursts: HymnShatter, PipPop): extra = { size = studs the kit reference size becomes, ... }.
local function play(name: string, cf: CFrame, extra: { [string]: any }?): any
	local opts = Data.StepOptions(name, extra, low())
	local plan = Data.Plan(opts.kit, opts)
	local count = 0
	for _, chunk in plan.chunks do
		count += #chunk.layers
	end
	if count == 0 or not emitterBudgetOk(count) then
		return nil
	end
	local started: { any } = {}
	for _, chunk in plan.chunks do
		local h = Emitters.Play(
			chunk.layers,
			cf * CFrame.new(chunk.at * plan.k),
			reduced(),
			plan.k,
			opts.anchor,
			"Boss",
			nil,
			mult()
		)
		if h then
			table.insert(started, h)
		end
	end
	return track(started, count)
end

-- Shape effects --------------------------------------------------------------------------------------------------------------

-- Shards (diamonds / triangles) thrown out and up, tumbling, with gravity, fading out. Dropped under reduced motion.
local function shardBurst(
	origin: Vector3,
	n: number,
	color: Color3,
	size: number,
	radius: number,
	rise: number,
	dur: number,
	key: string?,
	flatOut: boolean?
)
	if reduced() then
		return
	end
	n = if low() then math.ceil(n / 2) else n
	run(secs(dur), function(owned)
		local items: { any } = {}
		for i = 1, n do
			local a = TAU * i / n + math.random() * 0.5
			local sp = radius * (0.55 + 0.45 * math.random()) / dur
			items[i] = {
				it = mesh(owned, key or "Fx_Diamond", color, 0.95),
				v = Vector3.new(
					math.cos(a) * sp,
					if flatOut then rise * 0.2 else rise * (0.6 + 0.6 * math.random()),
					math.sin(a) * sp
				),
				spin = Vector3.new(math.random() * 6, math.random() * 6, math.random() * 6),
				sz = size * (0.7 + 0.6 * math.random()),
			}
		end
		return function(t, u)
			for _, s in items do
				local pos = origin + s.v * t - Vector3.new(0, 14 * t * t * 0.5, 0)
				if pos.Y < Layout.Y then
					pos = Vector3.new(pos.X, Layout.Y, pos.Z)
				end
				put(
					s.it,
					CFrame.new(pos) * CFrame.Angles(s.spin.X * t, s.spin.Y * t, s.spin.Z * t),
					Vector3.new(s.sz * 0.45, s.sz, s.sz * 0.4),
					1 - math.max(0, (u - 0.55) / 0.45)
				)
			end
		end
	end)
end

-- A flat sprite ring that expands and fades (shock rings, roar rings, bursts).
local function ringBurst(
	center: Vector3,
	key: string,
	color: Color3,
	d0: number,
	d1: number,
	dur: number,
	opacity: number?,
	yaw: number?
)
	run(secs(dur), function(owned)
		local r = spr(owned, key, color, opacity or 0.9)
		return function(t, u)
			put(r, flat(center, (yaw or 0) + t * 0.8), d0 + (d1 - d0) * Data.expoOut(u), 1 - u * u)
		end
	end)
end

-- A flat mesh ring (Fx_Ring) that expands and fades.
local function meshRingBurst(center: Vector3, color: Color3, d0: number, d1: number, dur: number, opacity: number?)
	run(secs(dur), function(owned)
		local r = mesh(owned, "Fx_Ring", color, opacity or 0.9)
		return function(_t, u)
			local d = d0 + (d1 - d0) * Data.expoOut(u)
			put(r, flat(center), Vector3.new(d, 0.2, d), 1 - u)
		end
	end)
end

-- Star flash that faces the camera (flat Fx_Star8), 0.12 s.
local function starFlash(pos: Vector3, color: Color3, size: number, dur: number?)
	run(secs(dur or 0.14), function(owned)
		local s = mesh(owned, "Fx_Star8", color, 1)
		return function(t, u)
			put(s, Fx.FaceCamera(CFrame.new(pos), t * 4), size * (0.5 + 0.7 * u), 1 - u)
		end
	end)
end

-- Glyph squares (small RuneSeal sprites) lit outward on the floor between two radii.
local function glyphSquares(
	center: Vector3,
	rIn: number,
	rOut: number,
	n: number,
	color: Color3,
	dur: number,
	d: number
)
	n = if low() then math.ceil(n / 2) else n
	run(secs(dur), function(owned)
		local items: { any } = {}
		for i = 1, n do
			items[i] = spr(owned, TEX.RuneSeal, color, 0.9)
		end
		return function(_t, u)
			for i, it in items do
				local a = TAU * i / n
				local r = rIn + (rOut - rIn) * ((i % 2) * 0.6 + 0.2)
				local lit = math.clamp((u * 1.6 - i / n * 0.6) * 3, 0, 1)
				put(
					it,
					flat(center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), a + math.pi / 4),
					d,
					lit * (1 - math.max(0, (u - 0.7) / 0.3))
				)
			end
		end
	end)
end

-- Faceted meteor body (icosphere + hot core + 5 flame-blade tails). pose(pos, tailDir, alpha, scale, spin); tails point along tailDir.
type Meteor = { pose: (pos: Vector3, tail: Vector3, alpha: number, scale: number, spin: number) -> () }
local function meteorBody(owned: Owned, D: number): Meteor
	-- Neon is unlit, which flattens an icosphere into a smooth disc: the shell is lit plastic (the facets read), the glow is inside it.
	local outer = mesh(owned, "Fx_Orb", P.Orange, 0.88, PLASTIC)
	local rim = mesh(owned, "Fx_Orb", P.Red, 0.5, PLASTIC)
	local core = mesh(owned, "Fx_Orb", P.Flame, 1)
	local cols = { P.Orange, P.Red, P.Orange, P.Violet, P.WhiteHot }
	local blades: { { it: Item, a: number, len: number } } = {}
	for i = 1, if low() then 3 else 5 do
		table.insert(
			blades,
			{ it = mesh(owned, "Fx_Diamond", cols[i], 0.9), a = (i - 1) / 5 * TAU, len = 1.6 + (i % 3) * 0.4 }
		)
	end
	return {
		pose = function(pos: Vector3, tail: Vector3, alpha: number, scale: number, spin: number)
			local s = scale
			put(outer, CFrame.new(pos) * CFrame.Angles(spin, spin * 0.7, 0), D * s, alpha)
			put(rim, CFrame.new(pos) * CFrame.Angles(0.6, -spin * 0.5, 0.3), D * 0.8 * s, alpha)
			put(core, CFrame.new(pos) * CFrame.Angles(spin * 1.3, 0, 0.5), D * 0.5 * s, alpha)
			local f = upAlong(pos, tail)
			for _, b in blades do
				local r = 0.22 * D * s
				local off = CFrame.new(math.cos(b.a) * r, D * s * (0.45 + b.len * 0.5), math.sin(b.a) * r)
				local tilt = CFrame.Angles(math.sin(b.a) * 0.16, 0, -math.cos(b.a) * 0.16)
				put(b.it, f * off * tilt, Vector3.new(D * 0.36 * s, D * b.len * s, D * 0.14 * s), alpha)
			end
		end,
	}
end

-- Faceted shell (stretched icosphere + speed blades trailing) round a lane enemy; used by the chant ward and the barrier flash.
local function shellBody(owned: Owned, color: Color3, opacity: number): any
	local shell = mesh(owned, "Fx_Orb", color, opacity, PLASTIC)
	local edge = mesh(owned, "Fx_Orb", color, opacity * 0.6)
	local blades = {}
	for i = 1, if low() then 1 else 3 do
		blades[i] = mesh(owned, "Fx_Diamond", color, 0.8)
	end
	return {
		pose = function(e: any, alpha: number, t: number)
			local part: BasePart = e.part
			local s = (e.size or 4) * 1.3
			local cf = part.CFrame
			put(shell, CFrame.new(part.Position) * CFrame.Angles(0, t * 0.6, 0), Vector3.new(s, s * 1.5, s), alpha)
			put(
				edge,
				CFrame.new(part.Position) * CFrame.Angles(0, t * 0.6 + 0.5, 0),
				Vector3.new(s * 1.06, s * 1.58, s * 1.06),
				alpha
			)
			local back = -cf.LookVector
			for i, b in blades do
				local lat = (i - 2) * s * 0.35
				local p = part.Position + back * s * 0.9 + cf.RightVector * lat + Vector3.new(0, (i - 2) * 0.2 * s, 0)
				put(
					b,
					CFrame.lookAt(p, p + back) * CFrame.Angles(-math.pi / 2, 0, 0),
					Vector3.new(s * 0.1, s * 0.9, s * 0.07),
					alpha * 0.9
				)
			end
		end,
	}
end

-- Boss geometry: height of the model (cached), forward direction (toward the dice board).
local heights: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
local function heightOf(model: Model?): number
	if model == nil then
		return Data.BossHeight
	end
	local h = heights[model]
	if h == nil then
		local ok, size = pcall(function()
			return model:GetExtentsSize()
		end)
		h = math.clamp(if ok then size.Y else Data.BossHeight, 6, 60)
		heights[model] = h
	end
	return h
end

local function forwardOf(pos: Vector3, seat: number, arena: any): Vector3
	local board = Layout.CellPosition(8, seat, arena)
	local d = Vector3.new(board.X - pos.X, 0, board.Z - pos.Z)
	return if d.Magnitude > 0.1 then d.Unit else Vector3.new(0, 0, 1)
end

local enemiesRef: { [number]: any } = {} -- EnemyView's enemies table, handed over by the registry (Spawned / State / Sync)
local function enemyTable(): { [number]: any }
	return enemiesRef
end

local function snapshotArena(snap: any): any
	return snap.Mode or snap.PlayerCount
end

-- Crimson sky band (Hellfire Meteor): the top 15% of the screen, ridge silhouette, never tints the floor ----------------------
local sky: any = nil
local skyLimiter = Fx.Limiter(1)
local function skyShow(hold: number)
	local lp = Players.LocalPlayer
	local pg = if lp then lp:FindFirstChildOfClass("PlayerGui") else nil
	if pg == nil then
		return
	end
	if sky == nil then
		local gui = Instance.new("ScreenGui")
		gui.Name = "MageOrcSky"
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 3
		gui.ResetOnSpawn = false
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, Data.Sky.Height)
		img.ScaleType = Enum.ScaleType.Stretch
		img.Image = FxCore.EMITTER_TEXTURES[TEX.Ridge] or ""
		img.ImageTransparency = 1
		img.Parent = gui
		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Color = ColorSequence.new(P.Sky0, P.Sky1)
		grad.Parent = img
		gui.Parent = pg
		sky = { gui = gui, img = img, alpha = 0, untilT = 0, handle = nil }
	end
	local s = sky
	s.untilT = math.max(s.untilT, os.clock() + hold)
	if s.handle == nil then
		s.handle = Fx.Run(function(dt: number)
			local on = os.clock() < s.untilT
			local step = dt / (if on then Data.Sky.In else Data.Sky.Out)
			s.alpha = math.clamp(s.alpha + (if on then step else -step), 0, 1)
			local peak = if reduced() then Data.Sky.Alpha * 0.6 else Data.Sky.Alpha
			s.img.ImageTransparency = 1 - peak * s.alpha
			return not on and s.alpha <= 0
		end, function()
			s.gui:Destroy()
			if sky == s then
				sky = nil
			end
		end, skyLimiter)
		if s.handle == nil then
			s.gui:Destroy()
			sky = nil
		end
	end
end

-- Persistent state ------------------------------------------------------------------------------------------------------

type Slow = { pos: Vector3, until_: number, born: number, owned: Owned?, items: any? }
type Marker = {
	seat: number,
	cell: number,
	pos: Vector3,
	strikeAt: number,
	delay: number,
	born: number,
	owned: Owned?,
	items: any?,
	meteor: any?,
	index: number,
}
type Ward = { enemy: any, owned: Owned, body: any }
type Dome = {
	boss: any,
	owned: Owned,
	items: any,
	born: number,
	shield: number,
	radius: number,
	hitAt: number,
	center: Vector3,
}
type BossRing = { e: any, owned: Owned, items: any, born: number, h0: number }

local slows: { [string]: Slow } = {}
local markers: { [string]: Marker } = {}
local wards: { [number]: Ward } = {}
local domes: { [number]: Dome } = {}
local bossRings: { [any]: BossRing } = {}
local lastPhase: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
local cancelMeteorsUntil = 0 -- the core was broken: meteors fizzle (clock seconds)
local volleyAt, volleyN, volleyTrauma = -10, 0, 0
local persistHandle: any = nil
local persistLimiter = Fx.Limiter(1)
local persistClock = 0 -- seconds the persistent loop has run (never reset), so new entries start their animation at "now"

local function countTable(t: any): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local function removeSlow(key: string, shatter: boolean)
	local s = slows[key]
	if s then
		slows[key] = nil
		if s.owned then
			cleanup(s.owned)
		end
		if shatter then
			local at = s.pos + Vector3.new(0, 1.2, 0)
			play("HymnShatter", CFrame.new(at), { size = 6 })
			shardBurst(at, 6, P.Violet, 1.6, 3.5, 6, 0.8)
		end
	end
end

local function removeMarker(key: string, puff: boolean)
	local m = markers[key]
	if m then
		markers[key] = nil
		if puff then
			play("PipPop", CFrame.new(m.pos + Vector3.new(0, 0.5, 0)), { size = 5 })
		end
		if m.meteor then
			cleanup(m.meteor.owned)
			m.meteor = nil
		end
		if m.owned then
			cleanup(m.owned)
		end
	end
end

local function removeWard(id: number)
	local w = wards[id]
	if w then
		wards[id] = nil
		cleanup(w.owned)
	end
end

local function domeShatter(d: Dome)
	local c = d.center
	local top = c + Vector3.new(0, d.radius * 0.8, 0)
	shardBurst(top, 12, P.Purple, math.max(3, d.radius * 0.35), d.radius * 1.1, d.radius * 0.9, 1.1, "W2_ShellShardA")
	meshRingBurst(c + Vector3.new(0, 0.2, 0), P.Rim, d.radius * 2, d.radius * 2.8, 0.6, 0.7)
	debris(CFrame.new(c), { Count = 10, Radius = d.radius, Height = d.radius * 0.6, Color = P.Purple, Size = 1.2 })
	shake(Data.FeelNumbers.HexBarrier.Break)
	hitStop(Data.FeelNumbers.HexBarrier.HitStopBreak)
end

local function removeDome(id: number, shatter: boolean)
	local d = domes[id]
	if d then
		domes[id] = nil
		if shatter and d.boss and d.boss.part and d.boss.part.Parent then
			domeShatter(d)
		end
		cleanup(d.owned)
	end
end

local function removeBossRing(e: any)
	local r = bossRings[e]
	if r then
		bossRings[e] = nil
		cleanup(r.owned)
	end
end

local function anyPersistent(): boolean
	return next(slows) ~= nil
		or next(markers) ~= nil
		or next(wards) ~= nil
		or next(domes) ~= nil
		or next(bossRings) ~= nil
end

local FALL = 0.85 -- seconds the falling meteor is visible before the strike
local MARK_OUT, MARK_IN = Data.Cell("MarkerOuter"), Data.Cell("MarkerInner")
local CELL_METEOR = Data.Cell("MeteorCell")

-- Per-frame update of every persistent effect; each section is independent and guarded.
local function updatePersistent(_dt: number, t: number)
	local now = MatchClock.Now()
	local still = reduced()
	-- slowed dice: dark hole + thin thorn rim, no particles
	for key, s in table.clone(slows) do
		if now > s.until_ + 0.6 then
			removeSlow(key, true)
			continue
		end
		if s.owned == nil then
			local owned: Owned = {}
			s.owned = owned
			s.items = {
				hole = mesh(owned, "FxShared_Disc", P.Hole, 0.95, PLASTIC),
				rim = spr(owned, TEX.SpikeRing, P.Violet, 0.9),
			}
		end
		local d = Data.Cell("SlowHole")
		local a = math.min((t - s.born) / 0.2, 1) * math.clamp((s.until_ + 0.6 - now) / 0.5, 0, 1)
		put(s.items.hole, flat(s.pos + Vector3.new(0, 0.12, 0)), Vector3.new(d * 0.82, 0.1, d * 0.82), a)
		put(
			s.items.rim,
			flat(s.pos + Vector3.new(0, 0.2, 0), if still then 0 else t * 0.3),
			d * Data.expoOut((t - s.born) / 0.2),
			a
		)
	end
	-- meteor markers + the falling cell meteors
	for key, m in table.clone(markers) do
		if now > m.strikeAt + 1.0 then
			removeMarker(key, false)
			continue
		end
		local u = Data.MarkProgress(now, m.strikeAt, m.delay)
		if m.owned == nil then
			local owned: Owned = {}
			m.owned = owned
			m.items = {
				outer = spr(owned, TEX.RuneSeal, P.Rune, 0.95),
				inner = mesh(owned, "Fx_Ring", P.Violet, 0.9),
				glow = mesh(owned, "FxShared_Disc", P.Orange, 0.8),
			}
		end
		local pulse = if still then 1 else 1 + 0.06 * math.sin((t - m.born) * TAU * (1 + 2 * u))
		local grow = Data.expoOut((t - m.born) / 0.25)
		local at = m.pos + Vector3.new(0, 0.12, 0)
		local fadeOut = math.clamp((m.strikeAt + 0.3 - now) / 0.3, 0, 1)
		put(m.items.outer, flat(at, if still then 0 else t * 0.4), MARK_OUT * pulse * grow, fadeOut)
		put(
			m.items.inner,
			flat(at + Vector3.new(0, 0.05, 0)),
			Vector3.new(MARK_IN * pulse * grow, 0.2, MARK_IN * pulse * grow),
			fadeOut
		)
		put(m.items.glow, flat(at), Vector3.new(MARK_IN * 0.85, 0.1, MARK_IN * 0.85), (0.15 + 0.6 * u) * fadeOut)
		local remaining = m.strikeAt - now
		if remaining <= FALL + 0.06 * m.index and remaining > -0.2 and now > cancelMeteorsUntil then
			local fall = FALL + 0.06 * m.index
			if m.meteor == nil then
				local mo: Owned = {}
				m.meteor = {
					owned = mo,
					body = meteorBody(mo, CELL_METEOR),
					shadow = mesh(mo, "FxShared_Disc", P.Hole, 0.7, PLASTIC),
				}
			end
			local mu = math.clamp(1 - remaining / fall, 0, 1)
			local hgt = Data.MeteorHeight(mu, 30)
			local p = m.pos + Vector3.new(-hgt * 0.18, hgt, -hgt * 0.12)
			local mt = m.meteor
			mt.body.pose(p, Vector3.new(-0.18, 1, -0.12).Unit, 1, 1, t * 5)
			put(
				mt.shadow,
				flat(m.pos + Vector3.new(0, 0.16, 0)),
				Vector3.new(CELL_METEOR * (0.4 + 0.8 * mu), 0.1, CELL_METEOR * (0.4 + 0.8 * mu)),
				0.3 + 0.5 * mu
			)
		elseif m.meteor and (remaining <= -0.2 or now <= cancelMeteorsUntil) then
			cleanup(m.meteor.owned)
			m.meteor = nil
		end
	end
	-- chant ward shells on the lane
	for id, w in table.clone(wards) do
		local e = w.enemy
		if e == nil or e.part == nil or e.part.Parent == nil or e.dead then
			removeWard(id)
			continue
		end
		w.body.pose(e, if still then 0.5 else 0.5 + 0.12 * math.sin(t * 5 + id), t)
	end
	-- barrier domes follow the boss; opacity follows the shield fraction
	for id, d in table.clone(domes) do
		local boss = d.boss
		if boss == nil or boss.part == nil or boss.part.Parent == nil then
			removeDome(id, false)
			continue
		end
		local base = ground(boss.part.Position)
		d.center = base
		local grow = Data.backOut((t - d.born) / 0.3)
		local s = math.max(0.2 + 0.8 * grow, 0.05)
		local dia = d.radius * 2 * s
		local hit = math.max(0, 1 - (t - d.hitAt) / 0.35)
		-- 65 percent transparent at full shield; it only gets fainter as the shield breaks (a hit brightens it for 0.35 s)
		local op = 0.35 * (0.45 + 0.55 * d.shield) + 0.15 * hit
		local domeCf = CFrame.new(base + Vector3.new(0, dia * Data.DomeAspect / 2, 0)) * CFrame.Angles(0, t * 0.05, 0)
		put(d.items.dome, domeCf, Vector3.new(dia, dia * Data.DomeAspect, dia), math.max(op, 0.3) / 0.5)
		put(
			d.items.hexes,
			domeCf,
			Vector3.new(dia * 1.01, dia * Data.DomeAspect * 1.01, dia * 1.01),
			0.5 + 0.5 * d.shield
		)
		put(d.items.ring, flat(base + Vector3.new(0, 0.12, 0), if still then 0 else t * 0.15), dia * 1.12, 0.9 * s)
		put(
			d.items.ripple,
			flat(base + Vector3.new(0, 0.2, 0)),
			Vector3.new(dia * (1 + 0.25 * (1 - hit)), 0.2, dia * (1 + 0.25 * (1 - hit))),
			0.6 * hit
		)
	end
	-- the boss' idle aura: ONE thin violet ring at the feet + 7 tiny diamonds
	for e, r in table.clone(bossRings) do
		if e.part == nil or e.part.Parent == nil then
			removeBossRing(e)
			continue
		end
		local base = ground(e.part.Position)
		local d = Data.BossSize("IdleRing", r.h0)
		local a = math.min((t - r.born) / 1.2, 1)
		put(r.items.ring, flat(base + Vector3.new(0, 0.1, 0)), Vector3.new(d, 0.2, d), 0.8 * a)
		put(r.items.fill, flat(base + Vector3.new(0, 0.06, 0)), Vector3.new(d * 0.96, 0.05, d * 0.96), 0.55 * a)
		for i, st in r.items.studs do
			local ang = TAU * i / #r.items.studs
			put(
				st,
				CFrame.new(base + Vector3.new(math.cos(ang) * d * 0.5, 0.9, math.sin(ang) * d * 0.5))
					* CFrame.Angles(0, -ang, 0),
				Vector3.new(1.2, 2.6, 1.0),
				a
			)
		end
		for i, mo in r.items.motes do
			local ang = TAU * i / #r.items.motes + t * 0.35
			local rock = i > #r.items.motes - (if low() then 3 else 6)
			local rad = r.h0 * (if rock then 0.42 else 0.2)
			local y = r.h0 * ((if rock then 0.3 else 0.55) + 0.3 * math.sin(i * 1.7 + t * 0.8))
			put(
				mo,
				CFrame.new(base + Vector3.new(math.cos(ang) * rad, y, math.sin(ang) * rad))
					* CFrame.Angles(t, t * 0.7 + i, 0),
				if rock then Vector3.one * 1.3 else Vector3.new(0.8, 1.9, 0.7),
				a
			)
		end
	end
end

local lastError = 0
local function ensurePersist()
	if persistHandle ~= nil and not persistHandle.isDone() then
		return
	end
	persistHandle = Fx.Run(function(dt: number)
		persistClock += dt
		local ok, err = pcall(updatePersistent, dt, persistClock)
		if not ok and os.clock() - lastError > 5 then
			lastError = os.clock()
			warn("[MageOrcFx] persistent update failed: " .. tostring(err))
		end
		return not anyPersistent()
	end, nil, persistLimiter)
end

-- Boss snapshot (BossEffects) -> persistent effects ---------------------------------------------------------------------

local function newSlow(seat: number, cell: number, arena: any, untilAt: number): Slow?
	local cap = if low() then Data.MaxSlowAuras // 2 else Data.MaxSlowAuras
	if countTable(slows) >= cap then
		return nil
	end
	return {
		pos = Layout.CellPosition(cell, seat, arena),
		until_ = untilAt,
		born = persistClock,
		owned = nil,
		items = nil,
	}
end

local function markMarker(seat: number, cell: number, arena: any, strikeAt: number, delay: number)
	local key = seat .. ":" .. cell
	local m = markers[key]
	if m then
		m.strikeAt = strikeAt
		return
	end
	if countTable(markers) >= Data.MaxMarkers then
		return
	end
	markers[key] = {
		seat = seat,
		cell = cell,
		pos = Layout.CellPosition(cell, seat, arena),
		strikeAt = strikeAt,
		delay = delay,
		born = math.max(persistClock, 0.001),
		owned = nil,
		items = nil,
		meteor = nil,
		index = countTable(markers) + 1,
	}
	ensurePersist()
end

local function wardEnemy(id: number, e: any)
	if wards[id] or e == nil or e.part == nil then
		return
	end
	local cap = if low() then Data.MaxWardAuras // 2 else Data.MaxWardAuras
	if countTable(wards) >= cap then
		return
	end
	local owned: Owned = {}
	local barrier = next(domes) ~= nil -- the barrier aura wards the lane too: violet bubbles instead of cyan chant shells
	wards[id] = {
		enemy = e,
		owned = owned,
		body = shellBody(owned, if barrier then P.Purple else P.Chant, if barrier then 0.6 else 0.5),
	}
	ensurePersist()
end

local boardArena: any = nil
function MageOrcFx.Sync(snap: any, handed: any?)
	if handed then
		enemiesRef = handed
	end
	if type(snap) ~= "table" then
		return
	end
	if snap.Phase ~= "Playing" then
		MageOrcFx.Clear()
		return
	end
	local arena = snapshotArena(snap)
	boardArena = arena
	local list = snap.BossEffects
	local seenSlow, seenMark, seenWard = {}, {}, {}
	local enemies = if type(list) == "table" then enemyTable() else nil
	for _, entry in list or {} do
		if entry.Kind == "slow" and type(entry.Cell) == "number" then
			local key = (entry.Seat or 1) .. ":" .. entry.Cell
			seenSlow[key] = true
			local s = slows[key]
			if s then
				s.until_ = entry.Until
			else
				s = newSlow(entry.Seat or 1, entry.Cell, arena, entry.Until)
				if s then
					slows[key] = s
					ensurePersist()
				end
			end
		elseif entry.Kind == "mark" and type(entry.Cell) == "number" then
			seenMark[(entry.Seat or 1) .. ":" .. entry.Cell] = true
			markMarker(entry.Seat or 1, entry.Cell, arena, entry.StrikeAt, Data.MarkDelay)
		elseif entry.Kind == "ward" and type(entry.Id) == "number" and not entry.Reflect then
			if entry.Mul >= 0.5 and entry.Mul <= 0.7 and enemies then
				seenWard[entry.Id] = true
				wardEnemy(entry.Id, enemies[entry.Id])
			end
		end
	end
	for key in table.clone(slows) do
		if not seenSlow[key] then
			removeSlow(key, true)
		end
	end
	for key, m in table.clone(markers) do
		if not seenMark[key] and persistClock - m.born > 0.6 and MatchClock.Now() < m.strikeAt - 0.3 then
			removeMarker(key, true) -- cleared (the core was broken) before the strike
		end
	end
	for id in table.clone(wards) do
		if not seenWard[id] then
			removeWard(id)
		end
	end
end

-- A records Phase "state" ------------------------------------------------------------------------------------------------

-- One meteor impact on a cell: star flash, orange + violet shock rings, flung rocks, a crater with orange cracks and two thin wisps.
local function meteorStrike(pos: Vector3, first: boolean, delay: number, pips: number?)
	task.delay(delay / mult(), function()
		local cf = CFrame.new(pos)
		local fn = Data.FeelNumbers.HellfireMeteor
		if first then
			preset("MeteorImpact", cf, 1)
			flash(P.White, fn.FlashAlpha, fn.FlashMs)
			hitStop(fn.HitStopFirst)
		elseif volleyTrauma < Data.MeteorTraumaCap then
			volleyTrauma += fn.Impact * 0.5
			shake(fn.Impact * 0.5)
		end
		local floorAt = Vector3.new(pos.X, Layout.Y + 0.2, pos.Z)
		starFlash(floorAt + Vector3.new(0, C * 0.8, 0), P.Flame, C * 2.4)
		ringBurst(floorAt, TEX.RuneSeal, P.Orange, C * 0.8, C * 2.2, 0.35, 0.9)
		meshRingBurst(floorAt + Vector3.new(0, 0.05, 0), P.Violet, C * 0.6, C * 2.0, 0.4, 0.9)
		run(secs(0.45), function(owned) -- faceted fireball, about 1.3 cells at its peak
			local ball = mesh(owned, "Fx_Orb", P.Orange, 0.9)
			local core = mesh(owned, "Fx_Orb", P.Flame, 1)
			return function(t, u)
				local g = Data.expoOut(u)
				local at = floorAt + Vector3.new(0, C * (0.35 + 0.5 * g), 0)
				put(ball, CFrame.new(at) * CFrame.Angles(t * 3, t * 2, 0), C * (0.4 + 0.9 * g), 1 - u * u)
				put(core, CFrame.new(at) * CFrame.Angles(0, t * 4, 0), C * (0.2 + 0.5 * g), 1 - u)
			end
		end)
		sparks("EmberFall", CFrame.new(floorAt + Vector3.new(0, 0.5, 0)))
		if pips and pips > 0 then
			play("PipPop", cf + Vector3.new(0, 3.4, 0), { size = 4 })
		end
		debris(cf, { Count = 6, Radius = 5, Height = 7, Color = P.Pebble, Size = 1.1, Material = Enum.Material.Slate })
		crack(cf, 7, 3000)
		dustRing(cf, 8, 600)
		local d = Data.Cell("Crater")
		run(secs(2.8), function(owned)
			local pit = mesh(owned, "FxShared_Disc", P.Crater, 0.95, PLASTIC)
			local web = spr(owned, TEX.CrackWeb, P.Orange, 1)
			local rim = spr(owned, TEX.SpikeRing, P.Rune, 0.8)
			local wisps = {}
			for i = 1, if low() then 1 else 2 do
				wisps[i] = mesh(owned, "Fx_Diamond", Color3.fromHex("#B8A8E0"), 0.35)
			end
			return function(t, u)
				local a = math.min(t / 0.12, 1)
				local glow = math.clamp(1 - (t - 0.4) / 2.2, 0.15, 1)
				put(pit, flat(floorAt), Vector3.new(d, 0.08, d), a * (1 - math.max(0, (u - 0.85) / 0.15)))
				put(web, flat(floorAt + Vector3.new(0, 0.1, 0), 0.5), d * 1.5, a * glow)
				put(rim, flat(floorAt + Vector3.new(0, 0.14, 0)), d, a * glow * 0.8)
				for i, w in wisps do
					local sway = math.sin(t * 2 + i * 2.1) * 0.5
					local rise = math.min(t / 1.0, 1)
					put(
						w,
						CFrame.new(floorAt + Vector3.new((i - 1.5) * 1.6 + sway, C * 0.5 * rise + 1, sway * 0.4)),
						Vector3.new(0.7, C * 2 * rise, 0.4),
						math.clamp(1 - u * 1.1, 0, 1)
					)
				end
			end
		end)
	end)
end

function MageOrcFx.State(record: any, enemies: any?)
	if enemies then
		enemiesRef = enemies
	end
	local info = record.Info
	if type(info) ~= "table" then
		return
	end
	local ability = record.Ability
	if ability == "GlacialArmor" then
		local d = domes[record.Id]
		if d and type(info.Shield) == "number" then
			if info.Shield < d.shield - 0.001 then
				d.hitAt = persistClock
			end
			d.shield = math.clamp(info.Shield, 0, 1)
			if d.shield <= 0 then
				removeDome(record.Id, true)
			end
		end
		return
	end
	local op = info.Op
	if table.find(Data.Abilities, ability) == nil then
		return
	end
	local seat = info.Seat or (NetClient.Last and NetClient.Last.Seat) or 1
	local arena = boardArena
	if op == "strike" and ability == "HellfireMeteor" and arena ~= nil then
		local now = os.clock()
		if now - volleyAt > 0.8 then
			volleyN, volleyTrauma = 0, 0
		end
		volleyAt = now
		skyShow(Data.Sky.Tail + 0.8)
		for _, cell in info.Cells or {} do
			volleyN += 1
			local key = seat .. ":" .. cell
			local m = markers[key]
			local pos = if m then m.pos else Layout.CellPosition(cell, seat, arena)
			removeMarker(key, false)
			meteorStrike(pos, volleyN == 1, math.min(Data.MeteorStagger(volleyN) * 0.5, 0.45), info.Pips)
		end
	elseif op == "clear" then
		cancelMeteorsUntil = MatchClock.Now() + 3
		for key, m in table.clone(markers) do
			if info.MarkSeat == nil or m.seat == info.MarkSeat then
				removeMarker(key, true)
			end
		end
	elseif op == "ward_end" then
		removeWard(record.Id)
	end
end

MageOrcFx.AnyState = MageOrcFx.State -- (the registry hands it states of abilities it does not route)

-- Abilities ---------------------------------------------------------------------------------------------------------------

type Info = any
local Hooks: { [string]: { [string]: (model: Model, rig: any, info: Info) -> () } } = {}

local function noop(_m: Model, _r: any, _i: Info) end

local function windupSeconds(info: Info): number
	return BossFxData.WindupSeconds(info.CastAt, MatchClock.Now()) / mult()
end

local function bossFrame(model: Model, info: Info)
	return heightOf(model), ground(info.Position)
end

local function cancelled(info: Info): boolean
	return type(info.Info) == "table" and info.Info.Cancelled == true
end

-- GravityHymn ------------------------------------------------------------------------------------------------------------
-- Windup: violet thorn ring at the feet, tilted orbit ring with 8 diamond shards, 8 faceted pebbles. Cast: clap flash, pebbles arc into
-- the four cells, each cell gets a dark hole with a thorn rim, thin violet needles, cracks.

local function hymnWindup(h: number, center: Vector3, dur: number)
	local ringD = Data.BossSize("FeetRing", h)
	local orbD = Data.BossSize("OrbitRing", h)
	local nShard = if low() then 4 else 8
	local nPeb = if low() then 4 else 8
	local still = reduced()
	local life = dur + 1.3 -- lingers through the cast so the ring + floating rocks are still there when the wells land
	run(life, function(owned)
		local feet = spr(owned, TEX.SpikeRing, P.Violet, 0.95)
		local orbit = mesh(owned, "Fx_Ring", P.Violet, 0.7)
		local studs = {}
		for i = 1, if low() then 4 else 8 do
			studs[i] = mesh(owned, "Fx_Diamond", P.Purple, 1)
		end
		local shards, pebs = {}, {}
		for i = 1, nShard do
			shards[i] = mesh(owned, "Fx_Diamond", P.Purple, 0.9)
		end
		for i = 1, nPeb do
			pebs[i] = mesh(owned, "Fx_Orb", P.Pebble, 1, PLASTIC)
		end
		return function(t, _u)
			local a = fadeWin(t, life, 0.3, 0.5)
			local spin = if still then 0 else t
			put(feet, flat(center + Vector3.new(0, 0.1, 0), spin * 0.4), ringD * (0.6 + 0.4 * Data.expoOut(t / 0.4)), a)
			for i, st in studs do
				local ang = TAU * i / #studs + spin * 0.2
				local r = ringD * 0.5
				put(
					st,
					CFrame.new(
						center + Vector3.new(math.cos(ang) * r, 1.6 + 0.4 * math.sin(spin * 2 + i), math.sin(ang) * r)
					) * CFrame.Angles(0, -ang, 0),
					Vector3.new(1.3, 3.2, 1.1),
					a
				)
			end
			local oc = center + Vector3.new(0, h * 0.6, 0)
			put(orbit, CFrame.new(oc) * CFrame.Angles(0.35, spin * 0.5, 0), Vector3.new(orbD, 0.4, orbD), a * 0.8)
			for i, s in shards do
				local ang = TAU * i / nShard + spin * 0.4
				local r = orbD * 0.4
				put(
					s,
					CFrame.new(oc + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r)) * CFrame.Angles(0, -ang, 0),
					Vector3.new(h * 0.075, h * 0.2, h * 0.06),
					a
				)
			end
			for i, p in pebs do
				local ang = TAU * i / nPeb - spin * 0.3
				local r = ringD * 0.32
				local lift = math.min(t / 0.6, 1)
				put(
					p,
					CFrame.new(
						center
							+ Vector3.new(math.cos(ang) * r, 1 + lift * h * (0.2 + 0.05 * (i % 3)), math.sin(ang) * r)
					) * CFrame.Angles(t, t * 0.7, 0),
					h * 0.09,
					a
				)
			end
		end
	end)
end

-- Cast: four wells slam into the cells.
local function hymnWell(pos: Vector3, order: number)
	local dHole, dRim = Data.Cell("Well"), Data.Cell("WellRim")
	local nNeedle = if low() then 4 else 6
	local still = reduced()
	run(secs(3.0), function(owned)
		local hole = mesh(owned, "FxShared_Disc", P.Hole, 0.97, PLASTIC)
		local rim = spr(owned, TEX.SpikeRing, P.Violet, 1)
		local web = spr(owned, TEX.CrackWeb, P.Pebble, 0.9)
		local needles = {}
		for i = 1, nNeedle do
			needles[i] = {
				it = mesh(owned, "Fx_Diamond", P.Violet, 0.6),
				a = TAU * i / nNeedle + order,
				r = C * 0.28 * (0.4 + 0.6 * ((i * 37) % 10) / 10),
				hgt = C
					* (Data.Cells.NeedleMin + (Data.Cells.NeedleMax - Data.Cells.NeedleMin) * (((i * 53) % 10) / 10)),
			}
		end
		local floorAt = pos + Vector3.new(0, 0.15, 0)
		return function(t, _u)
			local pop = Data.backOut(t / 0.15)
			local out = 1 - math.clamp((t - 2.3) / 0.7, 0, 1)
			put(hole, flat(floorAt), Vector3.new(dHole * pop, 0.12, dHole * pop), out)
			put(rim, flat(floorAt + Vector3.new(0, 0.12, 0), if still then 0 else t * 0.35), dRim * pop, out)
			put(web, flat(floorAt + Vector3.new(0, 0.08, 0), order), C * 1.5 * Data.expoOut(t / 0.25), out * 0.85)
			for _, n in needles do
				local grow = Data.expoOut(t / 0.4)
				local fade = if t < 1.2 then 1 else math.clamp(1 - (t - 1.2) / 0.5, 0, 1)
				local sway = if still then 0 else math.sin(t * 3 + n.a) * 0.15
				local hh = n.hgt * grow
				put(
					n.it,
					CFrame.new(floorAt + Vector3.new(math.cos(n.a) * n.r + sway, hh / 2, math.sin(n.a) * n.r)),
					Vector3.new(0.5, math.max(hh, 0.2), 0.45),
					fade
				)
			end
		end
	end)
end

-- Cast: pebbles from the boss' chest arc into the cells, sigils flash on the cells.
local function hymnPebbles(h: number, center: Vector3, cellPos: { Vector3 })
	if reduced() or #cellPos == 0 then
		return
	end
	local from = center + Vector3.new(0, h * 0.5, 0)
	run(secs(0.5), function(owned)
		local items = {}
		for i, p in cellPos do
			for k = 1, 2 do
				table.insert(
					items,
					{ it = mesh(owned, "Fx_Orb", P.Pebble, 1, PLASTIC), to = p, lag = (k - 1) * 0.12 + (i % 2) * 0.04 }
				)
			end
		end
		local sigils = {}
		for i = 1, #cellPos do
			sigils[i] = spr(owned, TEX.RuneSeal, P.Violet, 0.95)
		end
		return function(t, u)
			for _, s in items do
				local v = math.clamp((t - s.lag) / 0.3, 0, 1)
				local pos = from:Lerp(s.to, v) + Vector3.new(0, math.sin(v * math.pi) * h * 0.35, 0)
				put(s.it, CFrame.new(pos) * CFrame.Angles(t * 5, t * 3, 0), 2.2, if v >= 1 then 0 else 1)
			end
			for i, sg in sigils do
				put(
					sg,
					flat(cellPos[i] + Vector3.new(0, 0.2, 0), t),
					Data.Cell("Sigil") * (1 + 0.15 * (1 - u)),
					(1 - u) * 0.9
				)
			end
		end
	end)
end

Hooks.GravityHymn = {
	Windup = function(model, _rig, info)
		local h, center = bossFrame(model, info)
		hymnWindup(h, center, windupSeconds(info) + 0.1)
		shake(Data.FeelNumbers.GravityHymn.Hum)
	end,
	Cast = function(model, _rig, info)
		if cancelled(info) then
			return
		end
		local fn = Data.FeelNumbers.GravityHymn
		local h, center = bossFrame(model, info)
		local cells = if info.Info then info.Info.Cells else nil
		shake(fn.Impact)
		hitStop(fn.HitStop)
		punch(fn.Punch, 260)
		vignette(P.Violet, fn.VignetteAlpha, 60, 120, fn.VignetteMs)
		dustRing(CFrame.new(center), math.min(h * 0.4, C * 3), 700)
		starFlash(center + Vector3.new(0, h * 0.5, 0), P.Rim, math.min(h * 0.3, 12), 0.15)
		sparks("MoteViolet", CFrame.new(center + Vector3.new(0, h * 0.5, 0)))
		local cellPos: { Vector3 } = {}
		for i, cell in cells or {} do
			local p = Layout.CellPosition(cell, info.Seat, info.Arena)
			table.insert(cellPos, p)
			hymnWell(p, i)
			crack(CFrame.new(p), 6, 3000)
			debris(CFrame.new(p), {
				Count = 4,
				Radius = 4,
				Height = 3,
				Color = SLATE,
				Size = 0.6,
				Material = Enum.Material.Slate,
				Pop = 0.4,
			})
		end
		hymnPebbles(h, center, cellPos)
	end,
	Impact = noop,
}

-- RaiderCall (green only) -----------------------------------------------------------------------------------------------

local function raiderSpots(center: Vector3, fwd: Vector3): (Vector3, Vector3, Vector3)
	local right = fwd:Cross(Vector3.yAxis)
	local c = center -- boss feet: the ring is a boss-sized stomp, not a board-sized one
	return c, c + right * C * 0.9 + fwd * C * 1.1, c - right * C * 0.9 + fwd * C * 1.1
end

Hooks.RaiderCall = {
	Windup = function(model, _rig, info)
		local _h, center = bossFrame(model, info)
		local fwd = forwardOf(center, info.Seat, info.Arena)
		local _, a, b = raiderSpots(center, fwd)
		local dur = windupSeconds(info) + 0.1
		local D0 = Data.Cell("RaiderDisc")
		dur = math.max(dur, 0.9) -- readable even when the windup arrives late
		run(dur, function(owned)
			local rings, cubes = {}, {}
			for i = 1, 2 do
				rings[i] = mesh(owned, "Fx_Ring", P.RaiderRim, 0.9)
				cubes[i] = block(owned, P.Raider, 1)
			end
			local spots = { a, b }
			local stomp = spr(owned, TEX.SpikeRing, P.RaiderRim, 0.9) -- the stomp disc draws in at the boss' feet
			local stompFill = mesh(owned, "FxShared_Disc", P.SmokeDark, 0.5, PLASTIC)
			return function(t, u)
				put(
					stomp,
					flat(center + Vector3.new(0, 0.12, 0), t * 0.3),
					D0 * 0.65 * (0.5 + 0.5 * u),
					fadeWin(t, dur, 0.2, 0.2)
				)
				put(
					stompFill,
					flat(center + Vector3.new(0, 0.06, 0)),
					Vector3.new(D0 * 0.5, 0.08, D0 * 0.5),
					fadeWin(t, dur, 0.2, 0.2) * u
				)
				local g = Data.backOut(t / 0.4)
				local d = Data.Cell("ShellRing") * 1.3 * (0.6 + 0.4 * u) * g
				for i = 1, 2 do
					put(
						rings[i],
						flat(spots[i] + Vector3.new(0, 0.15, 0)),
						Vector3.new(d, 0.2, d),
						fadeWin(t, dur, 0.2, 0.2)
					)
					put(
						cubes[i],
						CFrame.new(spots[i] + Vector3.new(0, 1.4 + 0.3 * math.sin(t * 3 + i), 0))
							* CFrame.Angles(t, t * 1.3, 0),
						1.1,
						fadeWin(t, dur, 0.2, 0.2)
					)
				end
			end
		end)
	end,
	Cast = function(model, _rig, info)
		if cancelled(info) then
			return
		end
		local _h, center = bossFrame(model, info)
		local fwd = forwardOf(center, info.Seat, info.Arena)
		local c, a, b = raiderSpots(center, fwd)
		preset("SlamLight", CFrame.new(c), 1)
		dustRing(CFrame.new(c), C * 2, 700)
		debris(
			CFrame.new(c),
			{ Count = 6, Radius = 5, Height = 3, Color = SLATE, Size = 0.7, Material = Enum.Material.Slate }
		)
		local D = Data.Cell("RaiderDisc")
		local nSpike = if low() then 8 else 12
		local nBulb = if low() then 4 else 7
		run(secs(1.8), function(owned)
			local disc = spr(owned, TEX.SpikeRing, P.Raider, 1)
			local fill = mesh(owned, "FxShared_Disc", P.SmokeDark, 0.55, PLASTIC)
			local web = spr(owned, TEX.CrackWeb, P.RaiderRim, 0.9)
			local spikes, bulbs = {}, {}
			for i = 1, nSpike do
				spikes[i] = { it = mesh(owned, "W2_FloorSpikeM", P.RaiderRim, 0.95), a = TAU * i / nSpike + 0.2 }
			end
			for i = 1, nBulb do
				local spot = if i % 2 == 0 then a else b
				bulbs[i] = {
					it = mesh(owned, "Fx_Orb", P.Smoke, 0.95, PLASTIC),
					p = c
						+ Vector3.new(math.cos(i * 2.4) * D * 0.3, 0, math.sin(i * 2.4) * D * 0.3)
						+ (spot - c) * 0.35,
					d = C
						* (
							Data.Cells.RaiderBulbMin
							+ (Data.Cells.RaiderBulbMax - Data.Cells.RaiderBulbMin) * ((i * 37) % 10) / 10
						),
				}
			end
			return function(t, _u)
				local g = Data.backOut(t / 0.18)
				local dim = if t < 1.0 then 1 else 1 - 0.65 * math.clamp((t - 1.0) / 0.5, 0, 1) -- fades to a dim outline
				local out = 1 - math.clamp((t - 1.5) / 0.3, 0, 1)
				put(disc, flat(c + Vector3.new(0, 0.12, 0), t * 0.15), D * g, dim * out)
				put(fill, flat(c + Vector3.new(0, 0.06, 0)), Vector3.new(D * 0.78 * g, 0.08, D * 0.78 * g), dim * out)
				put(web, flat(c + Vector3.new(0, 0.1, 0), 1), D * 0.7 * g, dim * out)
				for _, s in spikes do
					local grow = Data.expoOut(t / 0.15)
					local dir = Vector3.new(math.cos(s.a), 0.32, math.sin(s.a))
					local p = c + Vector3.new(math.cos(s.a), 0, math.sin(s.a)) * D * 0.4 + Vector3.new(0, 0.6, 0)
					put(
						s.it,
						upAlong(p + dir.Unit * 1.4, dir),
						Vector3.new(0.8, 3.6 * grow, 0.7),
						if t < 1.0 then 1 else out * 0.7
					)
				end
				for _, bl in bulbs do
					local grow = Data.expoOut(t / 0.5)
					local fade = 1 - math.clamp((t - 0.9) / 0.9, 0, 1)
					put(
						bl.it,
						CFrame.new(bl.p + Vector3.new(0, bl.d * 0.4 + t * 0.6, 0)) * CFrame.Angles(t * 0.4, t * 0.3, 0),
						bl.d * grow,
						fade
					)
				end
			end
		end)
	end,
	Impact = noop, -- green only: no motes (the disc fade runs inside the cast)
}

-- HellfireMeteor ---------------------------------------------------------------------------------------------------------

Hooks.HellfireMeteor = {
	Windup = function(model, _rig, info)
		local h, center = bossFrame(model, info)
		local dur = windupSeconds(info) + 0.1
		skyShow(dur + Data.MarkDelay / mult() + Data.Sky.Tail)
		local ringD = Data.BossSize("MeteorRing", h)
		dur = math.max(dur, 1.2) -- readable even when the windup arrives late
		run(dur + 0.3, function(owned)
			local ring = spr(owned, TEX.RuneSeal, P.Rune, 1)
			local ring2 = spr(owned, TEX.SpikeRing, P.Orange, 0.9)
			local glow = mesh(owned, "FxShared_Disc", P.Orange, 0.45)
			local flames = {}
			for i = 1, if low() then 4 else 8 do
				flames[i] = mesh(owned, "Fx_Diamond", if i % 2 == 0 then P.Orange else P.WhiteHot, 0.95)
			end
			local blades =
				{ mesh(owned, "Fx_E11_ScytheArc", P.Violet, 0.9), mesh(owned, "Fx_E11_ScytheArc", P.Violet, 0.9) }
			return function(t, _u)
				local a = fadeWin(t, dur + 0.3, 0.3, 0.3)
				local g = Data.expoOut(t / 0.4)
				put(ring, flat(center + Vector3.new(0, 0.1, 0), t * 0.4), ringD * g, a)
				put(ring2, flat(center + Vector3.new(0, 0.14, 0), -t * 0.25), ringD * 0.8 * g, a * 0.8)
				put(
					glow,
					flat(center + Vector3.new(0, 0.06, 0)),
					Vector3.new(ringD * 0.7 * g, 0.08, ringD * 0.7 * g),
					a * (0.5 + 0.3 * math.sin(t * 6))
				)
				for i, f in flames do
					local ang = TAU * i / #flames + t * 0.6
					local rise = (t * 5 + i * 1.7) % 8
					put(
						f,
						CFrame.new(
							center + Vector3.new(math.cos(ang) * ringD * 0.42, 0.5 + rise, math.sin(ang) * ringD * 0.42)
						) * CFrame.Angles(0, -ang, 0),
						Vector3.new(0.8, 2.2, 0.7),
						a * (1 - rise / 8)
					)
				end
				for i, b in blades do
					local side = if i == 1 then 1 else -1
					local f = CFrame.new(center + Vector3.new(side * ringD * 0.55, 3, 0))
						* CFrame.Angles(0, if side > 0 then 0 else math.pi, math.rad(70))
					put(b, f, Vector3.new(ringD * 0.35, 0.4, ringD * 0.14), a * g)
				end
			end
		end)
		sparks("Ember", CFrame.new(center + Vector3.new(0, h * 0.7, 0)))
		shake(Data.FeelNumbers.HellfireMeteor.Rumble)
	end,
	Cast = function(model, _rig, info)
		if cancelled(info) then
			return
		end
		local fn = Data.FeelNumbers.HellfireMeteor
		shake(fn.Core)
		local cells = if info.Info then info.Info.Cells else nil
		local delay = (info.Info and info.Info.Delay) or Data.MarkDelay
		local at = (info.Info and info.Info.StrikeAt) or (MatchClock.Now() + delay)
		cancelMeteorsUntil = 0
		boardArena = info.Arena
		skyShow(delay / mult() + Data.Sky.Tail)
		for _, cell in cells or {} do
			markMarker(info.Seat, cell, info.Arena, at, delay)
		end
		local h, center = bossFrame(model, info)
		sparks("Ember", CFrame.new(center + Vector3.new(0, h * 0.8, 0)))
	end,
	Impact = noop,
}

-- WarChant ---------------------------------------------------------------------------------------------------------------

Hooks.WarChant = {
	Windup = function(model, _rig, info)
		local h, center = bossFrame(model, info)
		local dur = windupSeconds(info) + 0.1
		local ringD = Data.BossSize("Telegraph", h)
		local nSpike = if low() then 5 else 8
		run(dur + 0.3, function(owned)
			local r1 = spr(owned, TEX.RuneSeal, P.Chant, 0.9)
			local r2 = spr(owned, TEX.RuneSeal, P.Chant, 0.7)
			local spikes = {}
			for i = 1, nSpike do
				spikes[i] = mesh(owned, "W2_FloorSpikeM", P.Chant, 0.9)
			end
			return function(t, u)
				local a = fadeWin(t, dur + 0.3, 0.25, 0.3)
				put(r1, flat(center + Vector3.new(0, 0.1, 0), t * 0.3), ringD * Data.expoOut(t / 0.4), a)
				local second = math.clamp((u - 0.35) / 0.3, 0, 1)
				put(r2, flat(center + Vector3.new(0, 0.14, 0), -t * 0.5), ringD * 0.7, a * second)
				for i, s in spikes do
					local ang = TAU * i / nSpike
					local rise = math.clamp((u - 0.45 - 0.03 * i) / 0.25, 0, 1)
					local hh = C * (0.4 + 0.8 * ((i % 3) / 2)) * Data.expoOut(rise)
					put(
						s,
						CFrame.new(
							center + Vector3.new(math.cos(ang) * ringD * 0.46, hh / 2, math.sin(ang) * ringD * 0.46)
						),
						Vector3.new(1.1, math.max(hh, 0.1), 0.95),
						a * rise
					)
				end
			end
		end)
	end,
	Cast = function(model, _rig, info)
		if cancelled(info) then
			return
		end
		local h, center = bossFrame(model, info)
		local cf = CFrame.new(center)
		dustRing(cf, math.min(h * 0.25, C * 2.5), 600)
		vignette(P.Chant, Data.FeelNumbers.WarChant.VignetteAlpha, 40, 60, Data.FeelNumbers.WarChant.VignetteMs)
		ringBurst(center + Vector3.new(0, 0.2, 0), TEX.SpikeRing, P.Chant, C * 1.2, C * 3.2, 0.5, 0.9)
		sparks("MoteCyan", cf + Vector3.new(0, 1, 0))
	end,
	Impact = noop,
}

-- HexBarrier -------------------------------------------------------------------------------------------------------------

local function laneShieldFlash(center: Vector3, radius: number)
	local cap = if low() then 3 else 6
	local picked = {}
	for _, e in enemyTable() do
		if #picked >= cap then
			break
		end
		if e.part and e.part.Parent and e.kind ~= "Boss" and (e.part.Position - center).Magnitude <= radius * 1.1 then
			table.insert(picked, e)
		end
	end
	for _, e in picked do
		run(secs(2.5), function(owned)
			local body = shellBody(owned, P.Purple, 0.6)
			return function(t, u)
				if e.part.Parent then
					body.pose(e, (1 - u) * (0.7 + 0.25 * math.sin(t * 8)), t)
				end
			end
		end)
	end
end

Hooks.HexBarrier = {
	Windup = function(model, _rig, info)
		local h, center = bossFrame(model, info)
		local dur = windupSeconds(info)
		local ringD = Data.BossSize("DomeDia", h) * 0.95 -- the floor rune ring the dome will stand in
		dur = math.max(dur, 0.9)
		run(dur + 0.3, function(owned)
			local ring = spr(owned, TEX.RuneSeal, P.Purple, 1)
			local ring2 = mesh(owned, "Fx_Ring", P.Rim, 0.8)
			return function(t, u)
				local a = fadeWin(t, dur + 0.3, 0.25, 0.3)
				local d = ringD * (0.6 + 0.4 * Data.expoOut(u))
				put(ring, flat(center + Vector3.new(0, 0.1, 0), t * 0.3), d, a)
				put(ring2, flat(center + Vector3.new(0, 0.16, 0)), Vector3.new(d * 0.92, 0.3, d * 0.92), a * 0.8)
			end
		end)
	end,
	Cast = function(model, _rig, info)
		if cancelled(info) then
			return
		end
		local fn = Data.FeelNumbers.HexBarrier
		local h, center = bossFrame(model, info)
		local id = info.Id
		local e = enemyTable()[id]
		removeDome(id, false)
		local dia = Data.BossSize("DomeDia", h)
		local owned: Owned = {}
		domes[id] = {
			boss = e or { part = { Position = info.Position, Parent = workspace } },
			owned = owned,
			items = {
				dome = mesh(owned, "W2_DomeShell", P.Rim, 0.5, NEON), -- faceted hemisphere, boss visible through it
				hexes = mesh(owned, "W2_DomeShell", P.Purple, 1, Enum.Material.ForceField), -- ForceField draws the honeycomb panels
				ring = spr(owned, TEX.RuneSeal, P.Purple, 0.9),
				ripple = mesh(owned, "Fx_Ring", P.Rim, 0.8),
			},
			born = persistClock,
			shield = 1,
			radius = dia / 2,
			hitAt = persistClock,
			center = center,
		}
		ensurePersist()
		shake(fn.Cast)
		hitStop(fn.HitStopCast)
		dustRing(CFrame.new(center), dia * 0.45, 600)
		laneShieldFlash(center, 15)
		meshRingBurst(center + Vector3.new(0, 0.2, 0), P.Rim, dia * 0.8, dia * 1.3, 0.45, 0.7)
	end,
	Impact = noop,
}

MageOrcFx.Hooks = Hooks

-- BossFxRegistry.Ability: id = the ability id, hook = Windup / Cast / Impact.
function MageOrcFx.Ability(id: string, hook: string, model: Model, rig: any, info: Info)
	local set = Hooks[id]
	local fn = if set then set[hook] else nil
	if fn then
		fn(model, rig, info)
	end
end

-- Breakable objects -----------------------------------------------------------------------------------------------------
-- Controller: { part = anchor (HitCounter rides it), hit(info), finish(why) }; finish animates then frees; cancel frees at once.

local function startObject(
	pos: Vector3,
	setup: (owned: Owned, ctl: any) -> ((t: number, dt: number) -> (), number)
): any
	local anchor = Instance.new("Part")
	anchor.Name = "MageOrcObject"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow =
		true, false, false, false, false
	anchor.Transparency, anchor.Size, anchor.CFrame = 1, Vector3.one, CFrame.new(pos + Vector3.new(0, 2, 0))
	anchor.Parent = root()
	local owned: Owned = {}
	local ctl: any = { part = anchor, hits = 0, max = 1, finishing = nil, finT = 0, hitAt = -10 }
	local step, finishDur = setup(owned, ctl)
	local t = 0
	local handle: any = nil
	handle = Fx.Run(function(dt: number)
		t += dt
		if ctl.finishing then
			ctl.finT += dt
		end
		local ok, err = pcall(step, t, dt)
		if not ok then
			warn("[MageOrcFx] object step failed: " .. tostring(err))
			return true
		end
		return t > 40 or (ctl.finishing ~= nil and ctl.finT >= finishDur)
	end, function()
		cleanup(owned)
		handles[handle] = nil
		anchor:Destroy()
	end, objLimiter)
	if handle then
		handles[handle] = true
	else
		cleanup(owned)
		anchor:Destroy()
	end
	function ctl.hit(info: any)
		ctl.hits, ctl.max = info.Hits or ctl.hits, info.MaxHits or ctl.max
		ctl.hitAt = t
		ctl.onHit(info)
	end
	function ctl.finish(why: string)
		if ctl.finishing == nil then
			ctl.finishing, ctl.finT = why, 0
			ctl.onFinish(why)
		end
	end
	function ctl.cancel()
		if handle then
			handle.cancel()
		else
			anchor:Destroy()
		end
	end
	ctl.onHit = function(_info: any) end
	ctl.onFinish = function(_why: string) end
	ctl.counterAt = function(): Vector3 -- where the "Hits n/m" counter floats
		return (ctl.top or ctl.corePos or pos) + Vector3.new(0, 4, 0)
	end
	return ctl
end

-- GravityRune: 1.9 cell double thorn ring (inner ring counter-rotates), dark core, a few floating pebbles. Break: ring bursts to 3 c
-- with 12 diamond shards; hit: white flash + shards.
local function gravityRune(pos: Vector3, _info: any): any
	local fn = Data.FeelNumbers.GravityRune
	local D = Data.Cell("Rune")
	local floorAt = pos + Vector3.new(0, 0.2, 0)
	local floorCf = CFrame.new(floorAt)
	local ctl = startObject(pos, function(owned, obj)
		local outer = spr(owned, TEX.SpikeRing, P.Violet, 1)
		local inner = spr(owned, TEX.SpikeRing, P.Purple, 0.9)
		local seal = spr(owned, TEX.RuneSeal, P.Violet, 0.9)
		local core = mesh(owned, "FxShared_Disc", P.Core, 0.95, PLASTIC)
		local pebs = {}
		for i = 1, if low() then 2 else 3 do
			pebs[i] = mesh(owned, "Fx_Orb", P.Pebble, 1, PLASTIC)
		end
		return function(t, _dt)
			local g = Data.backOut(t / 0.3)
			local fin = if obj.finishing then obj.finT else nil
			local a = if fin then 1 - math.min(fin / 0.3, 1) else 1
			local since = t - obj.hitAt
			local white = math.max(0, 1 - since / 0.08)
			local spin = if reduced() then 0 else t / 6 * TAU
			recolor(outer, P.Violet:Lerp(P.White, white))
			put(outer, flat(floorAt, spin), D * g, a)
			put(inner, flat(floorAt + Vector3.new(0, 0.05, 0), -spin * 1.5), D * 0.68 * g, a)
			put(seal, flat(floorAt + Vector3.new(0, 0.1, 0), spin * 0.7), D * 0.45 * g, a)
			put(core, flat(floorAt + Vector3.new(0, 0.02, 0)), Vector3.new(D * 0.62 * g, 0.1, D * 0.62 * g), a)
			for i, p in pebs do
				local ang = t * 0.5 + i * 2.1
				put(
					p,
					CFrame.new(
						floorAt
							+ Vector3.new(math.cos(ang) * D * 0.3, 1.5 + math.sin(t + i) * 0.4, math.sin(ang) * D * 0.3)
					),
					1.1,
					a
				)
			end
		end,
			0.45
	end)
	ctl.onHit = function(_info)
		crack(floorCf, 4, 1500)
		shake(0.1)
		shardBurst(floorAt + Vector3.new(0, 1, 0), 4, P.Violet, 1.6, 3, 5, 0.6)
	end
	ctl.onFinish = function(why)
		if why == "break" then
			ringBurst(floorAt, TEX.SpikeRing, P.Violet, D, Data.Cell("RuneBreak"), 0.35, 1)
			shardBurst(floorAt + Vector3.new(0, 0.8, 0), 12, P.Violet, C * 0.3, 7, 9, 0.9)
			debris(floorCf, { Count = 10, Radius = 7, Height = 6, Color = P.Violet, Size = 0.9, Material = NEON })
			crack(floorCf, D, 3000)
			dustRing(floorCf, D * 0.8, 500)
			shake(fn.Break)
			hitStop(fn.HitStop)
		end
	end
	return ctl
end

-- MeteorCore: a faceted ball (1.5 cells) with flame-blade tails, shadow disc on the floor; hovers high and falls over its life.
local function meteorCore(pos: Vector3, info: any): any
	local fn = Data.FeelNumbers.MeteorCore
	local life = math.clamp((info.ExpireAt - MatchClock.Now()) / mult(), 0.5, 6)
	local D = Data.Cell("MeteorCore")
	local floorPos = Vector3.new(pos.X, Layout.Y + 0.15, pos.Z)
	local ctl = startObject(floorPos, function(owned, obj)
		local body = meteorBody(owned, D)
		local shadow = mesh(owned, "FxShared_Disc", P.Hole, 0.75, PLASTIC)
		shake(Data.FeelNumbers.HellfireMeteor.Core)
		return function(t, _dt)
			local u = math.clamp(t / life, 0, 1)
			local hgt = 8 + 14 * (1 - u) ^ 1.4 -- hovers, falls over the 2.5 s (the camera is a fixed isometric view of a 30 x 18 board)
			local p = floorPos + Vector3.new(-hgt * 0.16, hgt, -hgt * 0.1)
			local fin = if obj.finishing then obj.finT else nil
			local out = if fin then 1 - math.min(fin / (if obj.finishing == "break" then 0.12 else 0.3), 1) else 1
			local appear = math.min(1, t / 0.25)
			local since = t - obj.hitAt
			local sc = math.max(appear * (1 + 0.12 * math.max(0, 1 - since / 0.15)), 0.05)
			body.pose(p, Vector3.new(-0.16, 1, -0.1).Unit, out, sc, t * 5)
			put(
				shadow,
				flat(floorPos + Vector3.new(0, 0.05, 0)),
				Vector3.new(D * (0.5 + 0.7 * u), 0.1, D * (0.5 + 0.7 * u)),
				out * (0.3 + 0.5 * u)
			)
			obj.corePos = p
		end,
			0.4
	end)
	ctl.onHit = function(_info)
		local p = ctl.corePos or floorPos
		starFlash(p, P.White, D * 1.1, 0.1)
		shardBurst(p, 6, P.Orange, 2.4, 6, 5, 0.7)
		shake(0.1)
	end
	ctl.onFinish = function(why)
		if why == "break" then
			local p = ctl.corePos or floorPos
			shardBurst(p, 10, P.Orange, 2.8, 9, 8, 1.0)
			starFlash(p, P.Flame, D * 1.6, 0.15)
			ringBurst(Vector3.new(p.X, floorPos.Y + 0.1, p.Z), TEX.RuneSeal, P.Orange, D * 0.6, D * 1.8, 0.4, 0.9)
			sparks("EmberFall", CFrame.new(p))
			cancelMeteorsUntil = MatchClock.Now() + 3
			shake(fn.Break)
			hitStop(fn.HitStop)
			flash(P.WhiteHot, 0.25, 70)
		end
	end
	return ctl
end

-- RitualTotem: modelled from faceted pieces (stepped carved post, icosphere skull, crystal horns, diamond glyphs, rune ring), cyan glyphs
-- lit bottom to top, a zigzag tether to the boss, two orbiting rings + 4 diamonds; erupts through dirt spikes and cyan crystals.
local GLYPHS = 5
local ZIGS = 5
local function ritualTotem(pos: Vector3, _info: any, bossId: number?): any
	local fn = Data.FeelNumbers.WarChant
	local H = Data.Cell("TotemHeight")
	local floorPos = Vector3.new(pos.X, Layout.Y + 0.15, pos.Z)
	local cf = CFrame.new(floorPos)
	local ctl
	ctl = startObject(floorPos, function(owned, obj)
		local ringD = Data.Cell("TotemRing")
		-- the body is authored for a taller post; draw it x TotemScale about the floor point (about half the 12 stud boss)
		local rawPut = put
		local Z = Data.TotemScale
		local function put(it: Item, c: CFrame, size: any, alpha: number)
			local p = floorPos + (c.Position - floorPos) * Z
			local sz = if typeof(size) == "number" then size * Z else size * Z
			rawPut(it, c - c.Position + p, sz, alpha)
		end
		local rune = spr(owned, TEX.RuneSeal, P.Chant, 0.95)
		local lower = block(owned, P.Wood, 1, Enum.Material.Wood)
		local upper = block(owned, P.Wood:Lerp(P.White, 0.08), 1, Enum.Material.Wood)
		local skull = mesh(owned, "Fx_Orb", P.Bone, 1, PLASTIC)
		local jaw = block(owned, P.Bone, 1, PLASTIC)
		local hornL = mesh(owned, "W2_FloorSpikeM", P.Bone, 1, PLASTIC)
		local hornR = mesh(owned, "W2_FloorSpikeM", P.Bone, 1, PLASTIC)
		local eyeL = mesh(owned, "Fx_Orb", P.Chant, 1)
		local eyeR = mesh(owned, "Fx_Orb", P.Chant, 1)
		local glyphs = {}
		for k = 1, GLYPHS do
			glyphs[k] = mesh(owned, "Fx_Diamond", P.Chant, 1)
		end
		local zig = {}
		for k = 1, ZIGS do
			zig[k] = block(owned, P.Chant, 0.9)
		end
		local orbitRings = { mesh(owned, "Fx_Ring", P.Chant, 0.8), mesh(owned, "Fx_Ring", P.Chant, 0.6) }
		local orbitDiamonds = {}
		for k = 1, if low() then 2 else 4 do
			orbitDiamonds[k] = mesh(owned, "Fx_Diamond", P.Chant, 1)
		end
		local dirt = {}
		local nDirt = if low() then 5 else 8
		for k = 1, nDirt do
			dirt[k] = mesh(owned, "W2_FloorSpikeS", Color3.fromHex("#7A5C40"), 1, PLASTIC)
		end
		local crystals = {}
		for k = 1, if low() then 4 else 8 do
			crystals[k] = mesh(owned, "W2_FloorSpikeM", P.Chant, 0.9)
		end
		-- the eruption: dirt chunks, cyan crystals, rocks, dust
		debris(cf, { Count = 8, Radius = 6, Height = 5, Color = P.Wood, Size = 1, Material = Enum.Material.Slate })
		crack(cf, 9, 4000)
		dustRing(cf, 9, 700)
		sparks("Dust", cf + Vector3.new(0, 0.5, 0))
		shake(fn.Erupt)
		hitStop(fn.HitStopErupt)
		vignette(P.Chant, fn.VignetteAlpha, 40, 60, fn.VignetteMs)
		return function(t, _dt)
			local rise = math.max(Data.backOut(t / 0.3), 0.02)
			local fin = if obj.finishing then obj.finT else nil
			local breaking = obj.finishing == "break"
			local out = if fin then 1 - math.min(fin / (if breaking then 0.25 else 0.5), 1) else 1
			local sink = if fin and not breaking then fin / 0.5 else 0
			local since = t - obj.hitAt
			local white = if since < 0.05 then 1 else 0
			local jitter = if since < 0.15 then (1 - since / 0.15) * 0.4 else 0
			local ox = if jitter > 0 then math.sin(t * 90) * jitter else 0
			local h = H * rise * (1 - sink)
			local base = floorPos + Vector3.new(ox, 0, 0)
			local top = base + Vector3.new(0, h, 0)
			local pulse = if reduced() then 0.8 else 0.65 + 0.35 * math.sin(t * 4)
			local wood = P.Wood:Lerp(P.White, white * 0.8)
			recolor(lower, wood)
			recolor(upper, wood)
			-- floor rune ring + stepped carved post
			rawPut(
				rune,
				flat(floorPos + Vector3.new(0, 0.1, 0), if reduced() then 0 else t * 0.4),
				ringD * Data.expoOut(t / 0.35),
				out * math.min(1, t / 0.3)
			)
			put(
				lower,
				CFrame.new(base + Vector3.new(0, h * 0.2, 0)),
				Vector3.new(3.0, math.max(h * 0.4, 0.1), 3.0),
				out
			)
			put(
				upper,
				CFrame.new(base + Vector3.new(0, h * 0.62, 0)),
				Vector3.new(2.1, math.max(h * 0.46, 0.1), 2.1),
				out
			)
			-- skull + jaw + horns + eyes (skull and horns are about 40 percent of the height)
			local sk = top + Vector3.new(0, 1.7, 0)
			put(skull, CFrame.new(sk) * CFrame.Angles(0, 0.4, 0), Vector3.new(3.8, 3.2, 3.4), out)
			put(jaw, CFrame.new(sk + Vector3.new(0, -1.7, 0.2)), Vector3.new(2.3, 0.9, 2.2), out)
			put(
				hornL,
				CFrame.new(sk + Vector3.new(-1.9, 1.3, 0)) * CFrame.Angles(0, 0, math.rad(38)),
				Vector3.new(1.1, 3.0, 0.9),
				out
			)
			put(
				hornR,
				CFrame.new(sk + Vector3.new(1.9, 1.3, 0)) * CFrame.Angles(0, 0, math.rad(-38)),
				Vector3.new(1.1, 3.0, 0.9),
				out
			)
			put(eyeL, CFrame.new(sk + Vector3.new(-0.9, 0.2, 1.6)), 0.8, out * pulse)
			put(eyeR, CFrame.new(sk + Vector3.new(0.9, 0.2, 1.6)), 0.8, out * pulse)
			for k, g in glyphs do
				local lit = Data.GlyphLit(k, GLYPHS, t)
				local dark = Data.GlyphDark(k, GLYPHS, obj.hits or 0, obj.max or 4)
				recolor(g, if dark then P.Wood else P.Chant:Lerp(P.White, white))
				put(
					g,
					CFrame.new(base + Vector3.new(0, h * (k - 0.5) / (GLYPHS + 1.2) + 0.4, 1.15)),
					Vector3.new(0.7, 1.4, 0.3),
					if dark then out * 0.5 else out * lit * (0.6 + 0.4 * pulse)
				)
			end
			-- eruption ring of dirt spikes and cyan crystals (first half second)
			local er = math.clamp(1 - (t - 0.15) / 0.5, 0, 1) * math.min(t / 0.1, 1)
			for k, d in dirt do
				local ang = TAU * k / nDirt
				put(
					d,
					CFrame.new(floorPos + Vector3.new(math.cos(ang) * 4.2, 1.2 * er, math.sin(ang) * 4.2))
						* CFrame.Angles(math.sin(ang) * 0.5, 0, -math.cos(ang) * 0.5),
					Vector3.new(1.4, 2.6, 1.2),
					er
				)
			end
			for k, c in crystals do
				local ang = TAU * k / #crystals + 0.3
				put(
					c,
					CFrame.new(floorPos + Vector3.new(math.cos(ang) * 2.6, 2.2 * er, math.sin(ang) * 2.6))
						* CFrame.Angles(math.sin(ang) * 0.4, 0, -math.cos(ang) * 0.4),
					Vector3.new(1.2, 4.2, 1.0),
					er * out
				)
			end
			-- orbiting rings + diamonds
			local spin = if reduced() then 0 else t
			put(
				orbitRings[1],
				CFrame.new(sk) * CFrame.Angles(0.25, spin * 0.9, 0),
				Vector3.new(7, 0.3, 7),
				out * math.min(1, t / 0.6)
			)
			put(
				orbitRings[2],
				CFrame.new(base + Vector3.new(0, h * 0.5, 0)) * CFrame.Angles(-0.2, -spin * 0.7, 0.15),
				Vector3.new(8.4, 0.3, 8.4),
				out * math.min(1, t / 0.7)
			)
			for k, d in orbitDiamonds do
				local ang = TAU * k / #orbitDiamonds + spin * 0.8
				put(
					d,
					CFrame.new(sk + Vector3.new(math.cos(ang) * 4.4, 0.3 * math.sin(spin * 2 + k), math.sin(ang) * 4.4))
						* CFrame.Angles(0, -ang, 0),
					Vector3.new(0.8, 1.7, 0.7),
					out * pulse
				)
			end
			-- zigzag tether (5 segments, flicker) to the boss' chest; snaps on break
			local boss = if bossId then enemyTable()[bossId] else nil
			if boss and boss.part and boss.part.Parent and not boss.dead and not fin then
				local a = floorPos + (top - floorPos) * Z
				local b = boss.part.Position + Vector3.new(0, (boss.size or 20) * 0.1, 0)
				local axis = (b - a)
				local right = axis.Unit:Cross(Vector3.yAxis)
				local pts = {}
				for k = 0, ZIGS do
					local f = k / ZIGS
					local kink = if k == 0 or k == ZIGS
						then 0
						else (if k % 2 == 0 then 1 else -1) * (1.2 + 0.5 * math.sin(t * 8 + k))
					pts[k] = a + axis * f + right * kink
				end
				for k, seg in zig do
					local p0, p1 = pts[k - 1], pts[k]
					rawPut(
						seg,
						CFrame.lookAt((p0 + p1) / 2, p1),
						Vector3.new(0.35, 0.35, (p1 - p0).Magnitude),
						math.min(1, t / 0.6) * (0.6 + 0.4 * math.sin(t * 16 + k))
					)
				end
			else
				for _, seg in zig do
					rawPut(seg, CFrame.new(0, -500, 0), 0.1, 0)
				end
			end
			obj.top = floorPos + (top - floorPos) * Z
		end,
			0.5
	end)
	ctl.onHit = function(_info)
		shake(0.12)
		starFlash((ctl.top or floorPos) + Vector3.new(1.2, -2, 1.4), P.White, 4, 0.1)
	end
	ctl.onFinish = function(why)
		local at = ctl.top or floorPos
		if why == "break" then
			shardBurst(at, 10, P.Chant, 2.6, 8, 8, 0.9)
			shardBurst(at, 3, P.Violet, 3, 7, 7, 0.9, "Fx_E11_ScytheArc", true)
			debris(
				CFrame.new(at),
				{ Count = 8, Radius = 6, Height = 7, Color = P.Wood, Size = 1.1, Material = Enum.Material.Wood }
			)
			debris(
				CFrame.new(at),
				{ Count = 4, Radius = 5, Height = 7, Color = P.Bone, Size = 0.9, Material = PLASTIC }
			)
			ringBurst(Vector3.new(at.X, floorPos.Y + 0.1, at.Z), TEX.SpikeRing, P.Chant, C, C * 2.6, 0.4, 0.8)
			shake(fn.Break)
			hitStop(fn.HitStopBreak)
			vignette(P.Chant, fn.VignetteAlpha, 40, 40, fn.VignetteMs)
		end
	end
	return ctl
end

local objectBuilders = { GravityRune = gravityRune, MeteorCore = meteorCore, RitualTotem = ritualTotem }

-- Where an object stands: a route point (Dist), a board cell (Cell) or a pillar socket (Socket), as BossObjectFx always resolved it.
local function objectPos(info: any): Vector3?
	if info.Dist then
		return Layout.PositionAt(info.Dist, info.Seat, info.Arena)
	elseif info.Cell then
		return Layout.CellPosition(info.Cell, info.Seat, info.Arena)
	end
	return BossFxData.Socket(info.Arena, info.Seat, info.Socket)
end

local objects: { [number]: any } = {}

local function setCounter(id: number, ctl: any?, info: any)
	local cf = if ctl and ctl.part.Parent then CFrame.new(ctl.counterAt()) else nil
	HitCounter.Set("obj" .. id, cf, info.Hits, info.MaxHits)
end

-- A records Phase "object" (spawn / hit / break / expire) for GravityRune, MeteorCore, RitualTotem (BossFxRegistry.Object).
function MageOrcFx.Object(record: any)
	local info = record.Info
	local id = info.ObjectId
	if type(id) ~= "number" then
		return
	end
	if info.Op == "spawn" then
		local old = objects[id]
		if old then
			old.cancel()
		end
		local build = objectBuilders[info.Kind]
		local pos = objectPos(info)
		if build == nil or pos == nil then
			return
		end
		local ok, ctl = pcall(build, pos, info, record.Id)
		if not ok then
			warn("[MageOrcFx] object " .. tostring(info.Kind) .. " failed: " .. tostring(ctl))
			return
		end
		objects[id] = ctl
		setCounter(id, ctl, info)
		local life = (info.ExpireAt or 0) - MatchClock.Now() -- safety: gone shortly after the server's expiry even if the record is lost
		task.delay(math.clamp(life, 1, 40) / mult() + 1, function()
			if objects[id] == ctl then
				objects[id] = nil
				HitCounter.Set("obj" .. id, nil, nil, nil)
				ctl.finish("expire")
			end
		end)
	elseif info.Op == "hit" then
		local ctl = objects[id]
		if ctl then
			ctl.hit(info)
			setCounter(id, ctl, info)
		end
	else -- break / expire
		local ctl = objects[id]
		objects[id] = nil
		HitCounter.Set("obj" .. id, nil, nil, nil)
		if ctl then
			ctl.finish(if info.Op == "break" then "break" else "expire")
		end
	end
end

-- Boss-level moments -----------------------------------------------------------------------------------------------------

local function bossCf(e: any): CFrame
	return CFrame.new(ground(e.part.Position))
end

local function removeDomeForBoss(e: any)
	for id, d in table.clone(domes) do
		if d.boss == e then
			removeDome(id, false)
		end
	end
end

function MageOrcFx.Spawned(e: any, enemies: any?)
	if enemies then
		enemiesRef = enemies
	end
	MageOrcFx.Moment(e, "spawn")
end
function MageOrcFx.Hp(e: any)
	MageOrcFx.Moment(e, "hp")
end
function MageOrcFx.Killed(e: any)
	MageOrcFx.Moment(e, "death")
end
function MageOrcFx.Removed(e: any)
	removeBossRing(e)
	removeDomeForBoss(e)
	for id, w in table.clone(wards) do
		if w.enemy == e then
			removeWard(id)
		end
	end
end

-- Entrance (mockup 26): rune circle draws in, a violet light column (hard-edged panels) rises, rock cubes, a spiked landing ring, the
-- clap with two violet roar blades and cyan diamonds.
local function entrance(center: Vector3, h: number)
	local circleD = Data.BossSize("EntranceCircle", h)
	local ringD = Data.BossSize("EntranceRing", h)
	local colW = Data.BossSize("Column", h)
	local colH = math.min(h * 1.2, 60)
	local nPanel = if low() then 4 else 6
	local nCube = if low() then 3 else 6
	run(secs(3.0), function(owned)
		local circle = spr(owned, TEX.RuneSeal, P.Violet, 0.95)
		local web = spr(owned, TEX.CrackWeb, P.Violet, 0.9)
		local ring = spr(owned, TEX.SpikeRing, P.Violet, 0.95)
		local panels, cubes = {}, {}
		for i = 1, nPanel do
			panels[i] = block(owned, P.Purple, 0.4)
		end
		for i = 1, nCube do
			cubes[i] = block(owned, P.Pebble, 1, PLASTIC)
		end
		local blades =
			{ mesh(owned, "Fx_E11_ScytheArc", P.Violet, 0.9), mesh(owned, "Fx_E11_ScytheArc", P.Violet, 0.9) }
		local fired = false
		return function(t, _u)
			local draw = Data.expoOut(t / 0.8)
			put(
				circle,
				flat(center + Vector3.new(0, 0.1, 0), t * 0.3),
				circleD * draw,
				math.min(1, t / 0.4) * (1 - math.clamp((t - 2.0) / 0.8, 0, 1))
			)
			put(
				web,
				flat(center + Vector3.new(0, 0.12, 0), 1),
				circleD * 1.2 * Data.expoOut((t - 0.7) / 0.5),
				math.clamp((t - 0.7) / 0.3, 0, 1) * (1 - math.clamp((t - 1.8) / 1.0, 0, 1))
			)
			local col = math.clamp((t - 0.8) / 0.3, 0, 1) * (1 - math.clamp((t - 1.9) / 0.5, 0, 1))
			for i, p in panels do
				local ang = TAU * i / nPanel
				put(
					p,
					CFrame.new(
						center + Vector3.new(math.cos(ang) * colW * 0.5, colH * 0.5 * col, math.sin(ang) * colW * 0.5)
					) * CFrame.Angles(0, -ang + math.pi / 2, 0),
					Vector3.new(colW * 0.55, math.max(colH * col, 0.1), 0.3),
					col
				)
			end
			for i, c in cubes do
				local ang = TAU * i / nCube
				local tt = math.clamp(t - 1.0, 0, 1.4)
				put(
					c,
					CFrame.new(
						center
							+ Vector3.new(
								math.cos(ang) * (2 + 5 * tt),
								2 + 12 * tt - 9 * tt * tt,
								math.sin(ang) * (2 + 5 * tt)
							)
					) * CFrame.Angles(tt * 5, tt * 3, 0),
					1.4,
					if t < 1.0 or t > 2.4 then 0 else 1
				)
			end
			-- landing ring with ~16 spikes
			local land = math.clamp((t - 1.7) / 0.3, 0, 1)
			put(
				ring,
				flat(center + Vector3.new(0, 0.14, 0)),
				ringD * Data.expoOut((t - 1.7) / 0.5),
				land * (1 - math.clamp((t - 2.3) / 0.6, 0, 1))
			)
			for i, b in blades do
				local side = if i == 1 then 1 else -1
				local sw = math.clamp((t - 2.0) / 0.5, 0, 1)
				put(
					b,
					CFrame.new(center + Vector3.new(side * ringD * (0.25 + 0.25 * sw), 3, 0))
						* CFrame.Angles(0, if side > 0 then 0 else math.pi, math.rad(80)),
					Vector3.new(ringD * 0.25, 0.4, ringD * 0.1),
					(if sw > 0 then 1 else 0) * (1 - math.clamp((t - 2.5) / 0.4, 0, 1))
				)
			end
			if t > 1.7 and not fired then
				fired = true
				shardBurst(center + Vector3.new(0, h * 0.5, 0), 6, P.Cyan, 2.6, 8, 6, 0.8)
				sparks("MoteViolet", CFrame.new(center + Vector3.new(0, 1, 0)))
				debris(
					CFrame.new(center),
					{ Count = 10, Radius = 7, Height = 6, Color = P.Pebble, Size = 1.4, Material = Enum.Material.Slate }
				)
			end
		end
	end)
end

-- Phase 2 (mockup 16): two thorn roar rings, floor glyph squares, spikes + starburst under the fist, violet wash. Phase 3 (11): violet inner
-- ring + orange outer ring, lava-crack network, glyphs, drifting diamonds; NO centre starburst.
local function phaseMoment(center: Vector3, h: number, phase: number)
	local floorAt = center + Vector3.new(0, 0.15, 0)
	if phase == 2 then
		local inner, outer = Data.BossSize("Phase2Inner", h), Data.BossSize("Phase2Outer", h)
		ringBurst(floorAt, TEX.SpikeRing, P.Violet, inner * 0.3, inner, 0.6, 0.9)
		ringBurst(floorAt + Vector3.new(0, 0.05, 0), TEX.SpikeRing, P.Violet, outer * 0.3, outer, 0.7, 0.8, 0.4)
		glyphSquares(floorAt, inner * 0.35, inner * 0.5, 10, P.Violet, 1.4, 5)
		starFlash(floorAt + Vector3.new(0, 3, 0), P.Rim, 9, 0.18)
		shardBurst(floorAt + Vector3.new(0, 2, 0), 15, P.Pebble, 2.2, inner * 0.4, 9, 1.0, "FxShared_RockChipA")
		for i = 1, if low() then 2 else 4 do
			local ang = TAU * i / 4 + 0.4
			run(secs(1.6), function(owned)
				local sp = mesh(owned, "W2_FloorSpikeL", P.Violet, 0.9)
				local sc = h / 17
				return function(t, u)
					local g = Data.expoOut(t / 0.2) * sc
					put(
						sp,
						upAlong(
							floorAt + Vector3.new(math.cos(ang) * 5 * sc, 4 * g, math.sin(ang) * 5 * sc),
							Vector3.new(math.cos(ang) * 0.25, 1, math.sin(ang) * 0.25)
						),
						Vector3.new(2.4, 8 * g, 2.0),
						1 - math.max(0, (u - 0.6) / 0.4)
					)
				end
			end)
		end
		sparks("Ember", CFrame.new(floorAt + Vector3.new(0, 2, 0)))
	else
		local inner, outer = Data.BossSize("Phase3Inner", h), Data.BossSize("Phase3Outer", h)
		ringBurst(floorAt, TEX.SpikeRing, P.Violet, inner * 0.3, inner, 0.6, 0.9)
		ringBurst(floorAt + Vector3.new(0, 0.05, 0), TEX.SpikeRing, P.Orange, outer * 0.3, outer, 0.8, 0.85, 0.3)
		glyphSquares(floorAt, inner * 0.4, outer * 0.42, 8, P.Orange, 1.6, 5)
		-- lava-crack network (inside the board footprint, Data.WebMax), calm centre
		run(secs(3.2), function(owned)
			local web = spr(owned, TEX.CrackWeb, P.Orange, 1)
			local web2 = spr(owned, TEX.CrackWeb, P.Rune, 0.8)
			return function(t, _u)
				local a = math.clamp(t / 0.5, 0, 1) * (1 - math.clamp((t - 2.3) / 0.9, 0, 1))
				put(
					web,
					flat(floorAt + Vector3.new(0, 0.12, 0), 0.2),
					math.min(outer * 1.1, Data.WebMax) * Data.expoOut(t / 0.7),
					a * (0.75 + 0.25 * math.sin(t * 6))
				)
				put(
					web2,
					flat(floorAt + Vector3.new(0, 0.1, 0), 2.1),
					math.min(outer * 0.8, Data.WebMax * 0.75) * Data.expoOut(t / 0.9),
					a * 0.8
				)
			end
		end)
		-- 16 violet / orange diamonds drifting up (none bigger than 0.12 H)
		if not reduced() then
			local n = if low() then 8 else 16
			run(secs(2.6), function(owned)
				local items = {}
				for i = 1, n do
					items[i] = {
						it = mesh(owned, "Fx_Diamond", if i % 2 == 0 then P.Violet else P.Orange, 0.95),
						a = TAU * i / n,
						r = outer * (0.1 + 0.3 * ((i * 37) % 10) / 10),
					}
				end
				return function(t, u)
					for _, s in items do
						put(
							s.it,
							CFrame.new(floorAt + Vector3.new(math.cos(s.a) * s.r, 1 + t * 6, math.sin(s.a) * s.r))
								* CFrame.Angles(t, t * 0.6, 0),
							Vector3.new(1.1, 2.4, 0.9),
							math.clamp(1 - u, 0, 1)
						)
					end
				end
			end)
		end
	end
end

-- Death (mockup 20): violet shards burst, cyan leak, a shock ring, the body breaks into violet diamonds + cyan cubes + bone shards,
-- a swoosh ribbon curls up, a scorched rune ring stays 3 s. No dark hole.
local function deathMoment(center: Vector3, h: number)
	local floorAt = center + Vector3.new(0, 0.15, 0)
	local ringD = Data.BossSize("DeathRing", h)
	shardBurst(
		center + Vector3.new(0, h * 0.5, 0),
		5,
		P.Violet,
		math.min(h * 0.18, 8),
		h * 0.25,
		h * 0.4,
		0.9,
		"W2_FloorSpikeL"
	)
	task.delay(0.2 / mult(), function()
		shardBurst(center + Vector3.new(0, h * 0.5, 0), 6, P.Cyan, 2, 6, 6, 0.8)
		sparks("MoteCyan", CFrame.new(center + Vector3.new(0, h * 0.5, 0)))
	end)
	task.delay(0.45 / mult(), function() -- the collapse clip is short: the body bursts with it, not a second later
		ringBurst(floorAt, TEX.SpikeRing, P.Violet, ringD * 0.3, ringD, 0.5, 0.9)
		shardBurst(center + Vector3.new(0, h * 0.3, 0), 10, P.Violet, 3, ringD * 0.35, 10, 1.2)
		shardBurst(center + Vector3.new(0, h * 0.3, 0), 6, P.Teal, 1.4, ringD * 0.3, 8, 1.2, "FxShared_RockChipB")
		shardBurst(center + Vector3.new(0, h * 0.3, 0), 5, P.Bone, 2.2, ringD * 0.3, 8, 1.2, "W2_ShellShardB")
		sparks("MoteViolet", CFrame.new(center + Vector3.new(0, 1, 0)))
	end)
	run(secs(4.2), function(owned)
		local scorch = spr(owned, TEX.RuneSeal, P.Hole, 0.9)
		local ember = spr(owned, TEX.RuneSeal, P.Violet, 0.5)
		local ribbon = mesh(owned, "Fx_E11_ScytheArc", P.Violet, 0.8)
		local motes = {}
		for i = 1, if low() then 2 else 4 do
			motes[i] = mesh(owned, "Fx_Diamond", P.Violet, 0.9)
		end
		return function(t, _u)
			local a = math.clamp((t - 0.6) / 0.4, 0, 1) * (1 - math.clamp((t - 3.4) / 0.8, 0, 1))
			put(scorch, flat(floorAt + Vector3.new(0, 0.08, 0)), ringD * 0.3, a * 0.9)
			put(ember, flat(floorAt + Vector3.new(0, 0.1, 0), t * 0.2), ringD * 0.3, a * 0.4)
			local rb = math.clamp((t - 0.45) / 0.4, 0, 1) * (1 - math.clamp((t - 1.5) / 0.5, 0, 1))
			put(
				ribbon,
				CFrame.new(floorAt + Vector3.new(0, h * 0.2 + (t - 0.45) * 8, 0))
					* CFrame.Angles(0, t * 2, math.rad(90)),
				Vector3.new(h * 0.4, 0.4, h * 0.12),
				rb
			)
			for i, m in motes do
				put(
					m,
					CFrame.new(floorAt + Vector3.new((i - 2.5) * 3, 1 + (t - 0.8) * 4, math.sin(t + i) * 2))
						* CFrame.Angles(t, 0, 0),
					Vector3.new(0.8, 1.9, 0.7),
					a
				)
			end
		end
	end)
end

function MageOrcFx.Moment(e: any, what: string)
	if e == nil or e.part == nil then
		return
	end
	local h = heightOf(e.rig and e.rig.model)
	local s = h / 17
	if what == "spawn" then
		lastPhase[e] = 1
		removeBossRing(e)
		local owned: Owned = {}
		local studs, motes = {}, {}
		for i = 1, 8 do
			studs[i] = mesh(owned, "Fx_Diamond", P.Violet, 1)
		end
		if not reduced() then
			for i = 1, if low() then 4 else 7 do
				motes[i] = mesh(owned, "Fx_Diamond", if i <= 4 then P.Violet else P.Cyan, 1)
			end
			for i = 1, if low() then 3 else 6 do
				motes[#motes + 1] = mesh(owned, "FxShared_RockChipA", P.Pebble, 1, PLASTIC)
			end
		end
		bossRings[e] = {
			e = e,
			owned = owned,
			items = {
				ring = mesh(owned, "Fx_Ring", P.Violet, 1),
				fill = mesh(owned, "FxShared_Disc", P.Hole, 0.4, PLASTIC),
				studs = studs,
				motes = motes,
			},
			born = persistClock + 1.8, -- the aura settles in after the entrance
			h0 = h,
		}
		ensurePersist()
		entrance(bossCf(e).Position, h)
		dustRing(bossCf(e), math.min(h * 0.45, C * 4), 800)
		preset("Roar", bossCf(e), s / 2)
	elseif what == "hp" then
		if e.maxHp == nil or e.maxHp <= 0 or e.hp == nil or e.hp <= 0 then
			return
		end
		local phase = Data.PhaseOf(e.hp / e.maxHp)
		local last = lastPhase[e] or 1
		if phase > last then
			lastPhase[e] = phase
			local cf = bossCf(e)
			phaseMoment(cf.Position, h, phase)
			preset("PhaseChange", cf, s / 2)
			flash(P.Violet, 0.2, 90)
			vignette(if phase == 3 then Color3.fromHex("#5A1030") else P.Pebble, 0.3, 120, 900, 500)
			debris(cf, {
				Count = 10,
				Radius = math.min(h * 0.4, C * 4),
				Height = h * 0.25,
				Color = SLATE,
				Size = 1.4,
				Material = Enum.Material.Slate,
			})
		end
	elseif what == "death" then
		removeBossRing(e)
		local cf = bossCf(e)
		preset("BossDeath", cf, s / 2)
		deathMoment(cf.Position, h)
		removeDomeForBoss(e)
	end
end

-- Match end / arena rebuild: everything goes, no bursts.
function MageOrcFx.Clear()
	for h in table.clone(handles) do
		if (h :: any).cancel then
			(h :: any).cancel()
		end
	end
	table.clear(handles)
	for key in table.clone(slows) do
		removeSlow(key, false)
	end
	for key in table.clone(markers) do
		removeMarker(key, false)
	end
	for id in table.clone(wards) do
		removeWard(id)
	end
	for id in table.clone(domes) do
		removeDome(id, false)
	end
	for e in table.clone(bossRings) do
		removeBossRing(e)
	end
	for id, ctl in table.clone(objects) do
		objects[id] = nil
		HitCounter.Set("obj" .. id, nil, nil, nil)
		ctl.cancel()
	end
	volleyN, volleyTrauma, cancelMeteorsUntil = 0, 0, 0
	if persistHandle then
		persistHandle.cancel()
		persistHandle = nil
	end
	if sky and sky.handle then
		sky.handle.cancel()
	end
end

return MageOrcFx
