--!strict
-- King Ant (W1B1, kit HiveSovereign) VFX: the six abilities (Wing Gale, Brood Sac, Chrysalis, Updraft, Devour, Hive Frenzy), the
-- EggSac and Chrysalis objects, and the boss moments (entrance, idle aura, phase 2 / 3, death). Routed from BossFxRegistry; the data,
-- beats and maths live in KingAntFxData (specced). Purely visual: the server already decided every effect; a cancelled or over-cap
-- effect leaves nothing behind (pooled parts and emitters go back in onEnd / Clear), reduced motion keeps the telegraphs and the
-- colour changes only (Feel and EmitterLayers drop the shake / sparks themselves), the Low tier (phones) halves the particles and
-- the afterimages. Boss effects scale with the measured boss height (KingAntFxData.Scale), board / object effects are in studs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout)
local RigJoint = require(script.Parent.Parent.Parent.RigJoint)
local Data = require(script.Parent.KingAntFxData)
local Fx = require(script.Parent.Parent.FxLib)
local Emitters = require(script.Parent.Parent.EmitterLayers)
local HitCounter = require(script.Parent.Parent.HitCounter)
local BossFxData = require(script.Parent.Parent.BossFxData)
local MatchClock = require(script.Parent.Parent.Parent.MatchClock)
local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic)

local KingAnt = {}
local P = Data.Palette
local NEON = Enum.Material.Neon
local SMOOTH = Enum.Material.SmoothPlastic
local limiter = Fx.Limiter(Data.Budget.Effects)

type Handle = { cancel: () -> (), isDone: () -> boolean }
local gen = 0 -- bumps on Clear so a late task.delay of a cleared match does nothing
local folder: Folder? = nil
local plays: { [Handle]: boolean } = {} -- every emitter play / effect still running (cancelled by Clear)
local enemiesRef: any = nil -- EnemyView's enemies table (Spawned / Sync hand it over)

-- Feel (written by another pass): required on first use, every call guarded, a missing module is a no-op ---------------------------------
local feelMod: any = nil
local feelTried = false
local function getFeel(): any
	if not feelTried then
		feelTried = true
		local effects = script.Parent.Parent
		local m = effects:FindFirstChild("Feel")
		if m and m:IsA("ModuleScript") then
			local ok, result = pcall(require, m)
			feelMod = if ok then result else nil
		end
	end
	return feelMod
end

local FEEL_COLORS: { [string]: Color3 } =
	{ Gale = P.Gale, Green = P.Green, Frenzy = P.Frenzy, White = Color3.new(1, 1, 1) }

-- One Feel call of a KingAntFxData beat list: { "Shake", trauma, delay? } | { "HitStop", frames } | { "Punch", fov, ms } |
-- { "Flash", color, alpha, ms } | { "Vignette", color, alpha, inMs, holdMs, outMs } | { "Crack", size, ms } | { "Debris", count, radius? } |
-- { "Dust", radius, ms } | { "Play", preset } | { "Slowmo", scale, ms }. `at` is the ground point for the world ones, `k` the boss scale.
local function feelCall(call: { any }, at: CFrame?, k: number)
	local F = getFeel()
	if F == nil then
		return
	end
	local name = call[1]
	local mine = gen
	local function run()
		if mine ~= gen then
			return
		end
		pcall(function()
			if name == "Shake" then
				F.Shake(call[2])
			elseif name == "HitStop" then
				F.HitStop(call[2])
			elseif name == "Punch" then
				F.Punch(call[2], call[3])
			elseif name == "Slowmo" then
				F.Slowmo(call[2], call[3])
			elseif name == "Flash" then
				F.Flash(FEEL_COLORS[call[2]] or Color3.new(1, 1, 1), call[3], call[4])
			elseif name == "Vignette" then
				F.Vignette(FEEL_COLORS[call[2]] or Color3.new(1, 1, 1), call[3], call[4], call[5], call[6])
			elseif name == "Play" then
				F.Play(call[2], at, k)
			elseif at then
				if name == "Crack" then
					F.Crack(at, call[2] * k, call[3])
				elseif name == "Dust" then
					F.DustRing(at, call[2] * k, call[3])
				elseif name == "Debris" then
					F.Debris(at, { Count = call[2], Radius = (call[3] or 7) * k, Rings = 2, Color = P.Goo, Size = 1.2 })
				end
			end
		end)
	end
	if name == "Shake" and type(call[3]) == "number" then
		task.delay(call[3], run)
	else
		run()
	end
end

local function feelList(list: { any }?, at: CFrame?, k: number)
	for _, call in list or {} do
		feelCall(call, at, k)
	end
end

-- Shared helpers ----------------------------------------------------------------------------------------------------------------------
local function root(): Folder
	local f = folder
	if f == nil or f.Parent == nil then
		f = Instance.new("Folder")
		f.Name = "KingAntFx"
		f.Parent = workspace
		folder = f
	end
	return f :: Folder
end

local function reduced(): boolean
	return SettingsLogic.get("reducedMotion") == true
end

local function low(): boolean
	return Fx.Tier(reduced()) == "Low"
end

local function mult(): number
	return math.max(MatchClock.Mult(), 1)
end

local function quadOut(u: number): number
	return Fx.Easing.quadOut(u)
end

local function fade(part: BasePart?, alpha: number, base: number)
	if part then
		part.Transparency = 1 - (1 - base) * math.clamp(alpha, 0, 1)
	end
end

local function ground(pos: Vector3): Vector3
	return Vector3.new(pos.X, Layout.Y + 0.15, pos.Z)
end

-- CFrame at `pos` whose up axis points along `dir` (EmitterLayers emits along cf's up).
local function aimUp(pos: Vector3, dir: Vector3): CFrame
	local up = dir.Unit
	local right = up:Cross(Vector3.yAxis)
	if right.Magnitude < 1e-3 then
		right = Vector3.xAxis
	end
	right = right.Unit
	return CFrame.fromMatrix(pos, right, up, right:Cross(up))
end

local function track(h: Handle?): Handle?
	if h then
		for other in plays do
			if other.isDone() then
				plays[other] = nil
			end
		end
		plays[h] = true
	end
	return h
end

-- Plays a KingAntFxData layer set at `cf` (k scales the sizes, `anchor` rides a part). Returns the handle or nil.
local function playLayers(name: string, cf: CFrame, k: number?, anchor: (BasePart | Bone)?): Handle?
	local layers = Data.Layers[name]
	if layers == nil then
		return nil
	end
	return track(Emitters.Play(layers, cf, reduced(), k or 1, anchor, "Boss", nil, mult()))
end

local function cancel(h: Handle?)
	if h then
		plays[h] = nil
		h.cancel()
	end
end

-- Parts an effect owns: pooled mesh parts go back to the pool, plain parts are destroyed, `defer` callbacks run in reverse.
type Own = {
	mesh: (key: string, color: Color3, size: Vector3, cf: CFrame, material: Enum.Material?) -> MeshPart?,
	plain: (color: Color3, size: Vector3, cf: CFrame) -> Part,
	defer: (fn: () -> ()) -> (),
}

-- Runs step(t, u) for `duration` seconds on the shared Fx loop (King Ant limiter); build(own) creates the parts and returns the
-- step. onFinish runs only when the effect completes (not when cancelled). nil when over a cap (nothing stays built).
local function run(duration: number, build: (own: Own) -> (number, number) -> (), onFinish: (() -> ())?): Handle?
	if Fx.Live() >= Fx.GLOBAL_CAP then
		return nil
	end
	local owned: { { inst: Instance, pooled: boolean } } = {}
	local defers: { () -> () } = {}
	local own: Own = {
		mesh = function(key, color, size, cf, material)
			local part = Fx.Part(key, {
				Parent = root(),
				Color = color,
				Material = material or NEON,
				Size = size,
				CFrame = cf,
				Transparency = 1,
			})
			if part then
				table.insert(owned, { inst = part, pooled = true })
			end
			return part
		end,
		plain = function(color, size, cf)
			local part = Instance.new("Part")
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
				true, false, false, false, false
			part.Material, part.Color, part.Size, part.CFrame, part.Transparency = NEON, color, size, cf, 1
			part.Parent = root()
			table.insert(owned, { inst = part, pooled = false })
			return part
		end,
		defer = function(fn)
			table.insert(defers, fn)
		end,
	}
	local step = build(own)
	local t, finished = 0, false
	local handle: Handle?
	handle = Fx.Run(function(dt: number)
		t += dt
		step(t, math.min(t / duration, 1))
		finished = t >= duration
		return finished
	end, function()
		if handle then
			plays[handle] = nil
		end
		for i = #defers, 1, -1 do
			pcall(defers[i])
		end
		for i = #owned, 1, -1 do
			local o = owned[i]
			if o.pooled then
				Fx.Release(o.inst :: any)
			else
				o.inst:Destroy()
			end
		end
		if finished and onFinish then
			onFinish()
		end
	end, limiter) :: Handle?
	if handle == nil then
		for i = #defers, 1, -1 do
			pcall(defers[i])
		end
		for i = #owned, 1, -1 do
			local o = owned[i]
			if o.pooled then
				Fx.Release(o.inst :: any)
			else
				o.inst:Destroy()
			end
		end
		return nil
	end
	plays[handle] = true
	return handle
end

local function after(seconds: number, fn: () -> ())
	local mine = gen
	task.delay(seconds / mult(), function()
		if mine == gen then
			fn()
		end
	end)
end

-- Boss geometry ------------------------------------------------------------------------------------------------------------------------
type Ctx = {
	K: number,
	Height: number,
	Ground: Vector3,
	Board: Vector3,
	Dir: Vector3,
	Model: Model,
	Rig: any,
	Seat: number,
	Arena: any,
}

-- The current skeleton names the chest and hands after the ant's anatomy.
local antBones: { [string]: string } = { Chest = "Thorax", Hand_L = "Claw_L", Hand_R = "Claw_R" }
local function jointName(rig: any, name: string): string
	local renamed = antBones[name]
	return if renamed and RigJoint.Anchor(rig, renamed) then renamed else name
end

local function jointPos(rig: any, name: string, fallback: Vector3): Vector3
	return RigJoint.Position(rig, jointName(rig, name)) or fallback
end

local function ctxOf(model: Model, rig: any, info: any): Ctx
	local height = Data.BossHeight
	local ok, size = pcall(function()
		return model:GetExtentsSize()
	end)
	if ok and size.Y > 1 then
		height = size.Y
	end
	local g = ground(info.Position)
	local board = Layout.CellPosition(8, info.Seat, info.Arena)
	local flat = Vector3.new(board.X - g.X, 0, board.Z - g.Z)
	return {
		K = Data.Scale(height),
		Height = height,
		Ground = g,
		Board = board,
		Dir = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis,
		Model = model,
		Rig = rig,
		Seat = info.Seat,
		Arena = info.Arena,
	}
end

-- Mouth point: the head joint pushed forward toward the board.
local function mouth(c: Ctx): Vector3
	return jointPos(c.Rig, "Head", c.Ground + Vector3.new(0, c.Height * 0.85, 0))
		+ c.Dir * (c.Height * 0.06)
		- Vector3.yAxis * (c.Height * 0.02)
end

local function chest(c: Ctx): Vector3
	return jointPos(c.Rig, "Chest", c.Ground + Vector3.new(0, c.Height * 0.65, 0))
end

-- Balance-stud route distance of the point of the seat's route nearest to `pos` (a boss's route position, 0.25 stud resolution).
local function routeDistOf(pos: Vector3, seat: number, arena: any): number
	local best, bestD = 0, math.huge
	local function consider(d: number)
		local p = Layout.PositionAt(d, seat, arena)
		local dd = (p.X - pos.X) ^ 2 + (p.Z - pos.Z) ^ 2
		if dd < bestD then
			best, bestD = d, dd
		end
	end
	for d = 0, Layout.PathLength, 2 do
		consider(d)
	end
	local center = best
	for d = center - 2, center + 2, 0.25 do
		consider(math.clamp(d, 0, Layout.PathLength))
	end
	return best
end

local OBJECT_AHEAD = 4.5 -- BossPrims ROUTE_AHEAD: where a Route object stands ahead of the boss (balance studs)

-- Client-only visual offset: the server anchor (boss + 4.5) sits inside a 15-stud boss, so objects and their markers are DRAWN this far further
-- along the route (the hits / hatch are server-side and do not depend on where the model stands).
local OBJECT_VISUAL_SHIFT = 5

local function objectSpot(c: Ctx): Vector3
	local d = math.min(routeDistOf(c.Ground, c.Seat, c.Arena) + OBJECT_AHEAD + OBJECT_VISUAL_SHIFT, Layout.PathLength)
	local p = Layout.PositionAt(d, c.Seat, c.Arena)
	return Vector3.new(p.X, Layout.Y + 0.15, p.Z)
end

local function windupSeconds(info: any): number
	return BossFxData.WindupSeconds(info.CastAt, MatchClock.Now()) / mult()
end

-- Lane enemies (not the boss) of the same seat, nearest the boss first, at most `cap`.
local function laneEnemies(c: Ctx, cap: number): { any }
	local out = {}
	for _, e in enemiesRef or {} do
		if e.kind ~= "Boss" and not e.dead and e.seat == c.Seat and e.part and e.part.Parent then
			table.insert(out, e)
		end
	end
	table.sort(out, function(a, b)
		return (a.part.Position - c.Ground).Magnitude < (b.part.Position - c.Ground).Magnitude
	end)
	while #out > cap do
		table.remove(out)
	end
	return out
end

local function enemyCap(): number
	return if low() then Data.Budget.EnemyAurasLow else Data.Budget.EnemyAuras
end

-- A flat ground marker (ring + linearly filling disc): the telegraph of a lane object / dive path point.
local function marker(own: Own, at: Vector3, radius: number, color: Color3, fillColor: Color3?): (number) -> ()
	local ring = own.mesh("Fx_Ring", color, Vector3.new(radius * 2, 0.2, radius * 2), CFrame.new(at))
	local fill = own.mesh("FxShared_Disc", fillColor or color, Vector3.new(0.1, 0.1, 0.1), CFrame.new(at))
	local nubs = {} -- the 4 rhombus nubs at N / E / S / W of the mockup ring
	for i = 0, 3 do
		local a = i * math.pi / 2
		nubs[i + 1] = own.mesh(
			"Fx_Diamond",
			color,
			Vector3.new(1.3, 3, 1.1),
			CFrame.new(at + Vector3.new(math.cos(a) * radius, 0.9, math.sin(a) * radius))
		)
	end
	return function(u: number)
		local grow = math.min(u * 1.0 / 0.1, 1) -- grows from 0 in ~120 ms of a 1.2 s windup, then fills
		for _, nub in nubs do
			fade(nub, grow * 0.9, 0.05)
		end
		if ring then
			ring.Size = Vector3.new(radius * 2 * grow, 0.2, radius * 2 * grow)
			fade(ring, 0.5 + 0.5 * math.abs(math.sin(u * 14)), 0.15)
		end
		if fill then
			local d = radius * 2 * math.max(u, 0.02) * grow
			fill.Size = Vector3.new(d, 0.12, d)
			fade(fill, 0.8, 0.55)
		end
	end
end

-- A boxed cell (4 neon bars + a faint plate): the swap / silence outlines of the WingGale mockup (22 P3). Returns fade(alpha).
local function cellBox(own: Own, at: Vector3, color: Color3): (number) -> ()
	local half = 2.8
	local parts = {}
	for i, d in { { 0, -half, 5.6, 0.25 }, { 0, half, 5.6, 0.25 }, { -half, 0, 0.25, 5.6 }, { half, 0, 0.25, 5.6 } } do
		parts[i] = own.plain(color, Vector3.new(d[3], 0.2, d[4]), CFrame.new(at + Vector3.new(d[1], 0.12, d[2])))
	end
	local plate = own.plain(color, Vector3.new(5.4, 0.1, 5.4), CFrame.new(at + Vector3.new(0, 0.08, 0)))
	return function(alpha: number)
		for _, p in parts do
			fade(p, alpha, 0.1)
		end
		fade(plate, alpha, 0.8)
	end
end

-- n tall faceted spikes shooting up in a ring (Chrysalis spike crown, Updraft landing, pit crown): returns step(u).
local function spikes(
	own: Own,
	at: Vector3,
	n: number,
	radius: number,
	length: number,
	tilt: number,
	color: Color3,
	width: number
): (number) -> ()
	local list = {}
	for i = 1, n do
		local a = i * 2 * math.pi / n + 0.4
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		list[i] = {
			part = own.mesh("FxShared_Spike", color, Vector3.new(width, length, width), CFrame.new(at)),
			base = at + out * radius,
			dir = Vector3.yAxis * math.cos(tilt) + out * math.sin(tilt),
		}
	end
	return function(u: number)
		local g = math.min(u * 4, 1) -- shoots up in the first quarter
		local alpha = if u > 0.6 then (1 - u) / 0.4 else 1
		for _, s in list do
			if s.part then
				local len = math.max(length * g, 0.1)
				s.part.Size = Vector3.new(width, len, width)
				s.part.CFrame = aimUp(s.base + s.dir * (len / 2), s.dir)
				fade(s.part, alpha, 0.1)
			end
		end
	end
end

-- Ballistic chips (slabs, boulders, shards) from `at`: pooled meshes, gone after `seconds`. speed = {min, max} horizontal, up = {min, max}.
local function throw(
	key: string,
	count: number,
	at: Vector3,
	color: Color3,
	size: Vector3,
	speed: { number },
	up: { number },
	seconds: number,
	dir: Vector3?,
	seed: number
)
	if reduced() or count <= 0 then
		return
	end
	local rng = Random.new(seed)
	run(seconds, function(own)
		local chips = {}
		for i = 1, count do
			local a = if dir then math.atan2(dir.Z, dir.X) + rng:NextNumber(-0.7, 0.7) else rng:NextNumber(0, math.pi * 2)
			local v = rng:NextNumber(speed[1], speed[2])
			chips[i] = {
				part = own.mesh(key, color, size * rng:NextNumber(0.7, 1.4), CFrame.new(at), SMOOTH),
				v = Vector3.new(math.cos(a) * v, rng:NextNumber(up[1], up[2]), math.sin(a) * v),
				spin = Vector3.new(rng:NextNumber(-7, 7), rng:NextNumber(-7, 7), rng:NextNumber(-7, 7)),
			}
		end
		return function(t, u)
			for _, c in chips do
				if c.part then
					local p = at + Vector3.new(c.v.X * t, c.v.Y * t - 0.5 * 48 * t * t, c.v.Z * t)
					p = Vector3.new(p.X, math.max(p.Y, at.Y + 0.3), p.Z)
					c.part.CFrame = CFrame.new(p) * CFrame.Angles(c.spin.X * t, c.spin.Y * t, c.spin.Z * t)
					c.part.Transparency = if u < 0.75 then 0 else (u - 0.75) / 0.25
				end
			end
		end
	end)
end

-- The abilities --------------------------------------------------------------------------------------------------------------------
local Abilities: { [string]: { [string]: (Model, any, any) -> () } } = {}

-- Return the pooled attachments before their parent wings despawn.
local wings: { [any]: { Handle } } = {}
local function stopWings(rig: any)
	if rig and wings[rig] then
		for _, h in wings[rig] do
			cancel(h)
		end
		wings[rig] = nil
	end
end

local function wingGlow(c: { Rig: any, K: number })
	if not c.Rig then
		return
	end
	stopWings(c.Rig)
	local handles = {}
	wings[c.Rig] = handles
	for _, name in { "Wing_L", "Wing_R" } do
		local anchor = RigJoint.Anchor(c.Rig, name)
		if anchor then
			local h = playLayers("WingBuzz", CFrame.new(jointPos(c.Rig, name, Vector3.zero)), c.K, anchor)
			if h then
				table.insert(handles, h)
			end
		end
	end
end

-- Wing Gale ---------------------------------------------------------------------------------------------------------------------------
local WG: { [string]: (Model, any, any) -> () } = {}
local function cellPos(cell: number, info: any): Vector3
	return Layout.CellPosition(cell, info.Seat, info.Arena)
end
Abilities.WingGale = WG

function WG.Windup(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	local dur = windupSeconds(info)
	playLayers("GaleInhale", CFrame.new(c.Ground), c.K)
	wingGlow(c)
	feelCall({ "Shake", Data.Beats.WingGale.Telegraph.Shake }, nil, c.K)
	-- 3 faint stacked pale-blue crescents on the lane (0.6 / 1.1 / 1.8 cells wide, 22 P1) brightening to #8FC8FF (P2); the swap cells get a green
	-- box outline, the silenced ones a cold-blue one (22 P3), fading in over the last half second
	local info2 = if type(info.Info) == "table" then info.Info else nil
	local swapCells, lockCells = Data.AlsoCells(info2, "Swap"), if info2 and type(info2.Cells) == "table" then info2.Cells else {}
	run(dur, function(own)
		local arcs = {}
		for i = 1, 3 do
			local w = ({ 4, 7.5, 11 })[i]
			arcs[i] = { part = own.mesh("Fx_E11_ScytheArc", P.GalePale, Vector3.new(w, 0.2, w * 0.4), CFrame.new(c.Ground)), w = w }
		end
		local boxes = {}
		for _, cell in swapCells do
			local p = cellPos(cell, info)
			table.insert(boxes, cellBox(own, Vector3.new(p.X, Layout.Y + 0.2, p.Z), P.Green))
		end
		for _, cell in lockCells do
			local p = cellPos(cell, info)
			table.insert(boxes, cellBox(own, Vector3.new(p.X, Layout.Y + 0.2, p.Z), P.Cold))
		end
		return function(_t, u)
			for i, arc in arcs do
				if not arc.part then
					continue
				end
				local pos = c.Ground:Lerp(c.Board, Data.ArcAlong(i, 3, u))
				arc.part.CFrame = CFrame.lookAt(pos, pos + c.Dir)
				arc.part.Color = P.GalePale:Lerp(Color3.fromHex("#8FC8FF"), u)
				fade(arc.part, math.min(u * 4, 1) * (0.3 + 0.4 * u), 0.2)
			end
			for _, setAlpha in boxes do
				setAlpha(math.clamp((u - 0.5) / 0.5, 0, 1))
			end
		end
	end)
end

function WG.Cast(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	local mouthAt = CFrame.new(c.Ground)
	feelList(Data.Beats.WingGale.Strike.Feel, mouthAt, c.K)
	feelCall({ "Dust", 18, 900 }, mouthAt, c.K)
	playLayers("GaleRing", CFrame.new(c.Ground), c.K)
	playLayers("GaleSweep", aimUp(c.Ground + Vector3.yAxis * (c.Height * 0.2), c.Dir), c.K)
	local length = (c.Board - c.Ground).Magnitude
	-- 4 stacked faceted crescents (body #7FB4F0 with a bright acid-green edge line, 22 P4), 100 ms apart, travelling boss -> board; widest 18 studs
	-- (the board is 30 wide, the mockup's 42 would overrun it)
	run(0.8 + 0.3 + 0.2, function(own)
		local rings = {}
		for i = 1, 4 do
			rings[i] = {
				body = own.mesh("Fx_E11_ScytheArc", P.GaleBody, Vector3.new(12, 0.2, 6), CFrame.new(c.Ground)),
				edge = own.mesh("Fx_E11_ScytheArc", P.Acid, Vector3.new(13, 0.2, 7), CFrame.new(c.Ground)),
			}
		end
		return function(t, _u)
			for i, ring in rings do
				local u = math.clamp((t - 0.1 * (i - 1)) / 0.8, 0, 1)
				if u <= 0 or u >= 1 then
					fade(ring.body, 0, 0)
					fade(ring.edge, 0, 0)
					continue
				end
				local pos = c.Ground + c.Dir * (length * quadOut(u)) + Vector3.new(0, 0.3, 0)
				local width = math.min(10 + 8 * u, 18) - 1 * (i - 1)
				if ring.body then
					ring.body.Size = Vector3.new(width, 0.2, 6)
					ring.body.CFrame = CFrame.lookAt(pos, pos + c.Dir)
				end
				if ring.edge then
					ring.edge.Size = Vector3.new(width + 1.5, 0.2, 7)
					ring.edge.CFrame = CFrame.lookAt(pos - c.Dir * 0.8, pos - c.Dir * 0.8 + c.Dir)
				end
				local alpha = if u > 0.75 then (1 - u) / 0.25 else 1
				fade(ring.body, alpha, 0.35)
				fade(ring.edge, alpha, 0.05)
			end
		end
	end)
end

-- the board: pairs trade places along arcs with ghost trails, silenced dice flash cold and get a wind-swirl countdown ring
local DIE_Y, RING_Y = 1.4, -0.45 -- from the cell position: die centre, pad ring (LockFx)

function WG.Impact(model: Model, rig: any, info: any)
	local data = info.Info
	if type(data) ~= "table" then
		return
	end
	feelList(Data.Beats.WingGale.Impact.Feel, nil, 1)
	local c = ctxOf(model, rig, info)
	-- a giant very faint wide arc (3 thin concentric blue lines, capped at the 30-stud board) sweeps over the board (01)
	run(0.9, function(own)
		local mid = Vector3.new(c.Board.X, Layout.Y + 0.3, c.Board.Z)
		local lines = {}
		for i = 1, 3 do
			lines[i] = own.mesh("Fx_E11_ScytheArc", P.Cold, Vector3.new(30 - 2 * i, 0.1, 6 - i), CFrame.new(mid))
		end
		return function(_t, u)
			for i, line in lines do
				local pos = mid - c.Dir * (8 * (1 - u)) + c.Dir * (3 * i)
				line.CFrame = CFrame.lookAt(pos, pos + c.Dir)
				fade(line, math.sin(u * math.pi) * 0.7, 0.3)
			end
		end
	end)
	local trails = if reduced() then 0 elseif low() then 1 else 2
	for _, pair in Data.Pairs(Data.AlsoCells(data, "Swap")) do
		local a, b =
			cellPos(pair[1], info) + Vector3.new(0, DIE_Y, 0), cellPos(pair[2], info) + Vector3.new(0, DIE_Y, 0)
		-- two curved green double-arrows between the pair and bright-blue lit cell plates (01 / 22 P5)
		run(0.8, function(own)
			local fa, fb = Vector3.new(a.X, Layout.Y + 0.3, a.Z), Vector3.new(b.X, Layout.Y + 0.3, b.Z)
			local axis = if (fb - fa).Magnitude > 0.1 then (fb - fa).Unit else Vector3.xAxis
			local side = axis:Cross(Vector3.yAxis) * 1.3
			local mid = (fa + fb) / 2
			local arrows = {}
			for k = 1, 2 do
				local sgn = if k == 1 then 1 else -1
				local pos = mid + side * sgn
				arrows[k] = {
					arc = own.mesh("Fx_E11_ScytheArc", P.Acid, Vector3.new(5, 0.2, 1.8), CFrame.new(pos)),
					head = own.mesh("Fx_C04_Chevron", P.Acid, Vector3.new(1.8, 0.2, 2), CFrame.new(pos)),
					pos = pos,
					dir = axis * sgn,
				}
			end
			local plates = { cellBox(own, fa, P.Cold), cellBox(own, fb, P.Cold) }
			return function(_t, u)
				local alpha = math.sin(math.clamp(u * 1.4, 0, 1) * math.pi) * (1 - u * 0.3)
				for _, ar in arrows do
					if ar.arc then
						ar.arc.CFrame = CFrame.lookAt(ar.pos, ar.pos + ar.dir)
					end
					if ar.head then
						ar.head.CFrame = CFrame.lookAt(ar.pos + ar.dir * 2.6, ar.pos + ar.dir * 3.6)
					end
					fade(ar.arc, alpha, 0.1)
					fade(ar.head, alpha, 0.1)
				end
				for _, setAlpha in plates do
					setAlpha(alpha)
				end
			end
		end)
		run(0.3 + 0.12 * trails, function(own)
			local ghosts = {}
			for side = 1, 2 do
				for g = 0, trails do
					ghosts[#ghosts + 1] = {
						part = own.mesh("Fx_L02_GhostDie", P.Lift, Vector3.one * 3.4, CFrame.new(side == 1 and a or b)),
						from = if side == 1 then a else b,
						to = if side == 1 then b else a,
						lag = 0.06 * g,
						base = 0.55 + 0.15 * g,
					}
				end
			end
			return function(t, _u)
				for _, g in ghosts do
					local u = math.clamp((t - g.lag) / 0.26, 0, 1)
					if g.part then
						g.part.CFrame = CFrame.new(Data.ArcPoint(g.from, g.to, u, 2.6)) * CFrame.Angles(u * 3, u * 2, 0)
						fade(g.part, (if u <= 0 or u >= 1 then 0 else 1) * (1 - u * 0.5), g.base)
					end
				end
			end
		end, function()
			playLayers("SwapLand", CFrame.new(a + Vector3.new(0, 1.2, 0)), 1)
			playLayers("SwapLand", CFrame.new(b + Vector3.new(0, 1.2, 0)), 1)
		end)
	end
	local seconds = if type(data.Seconds) == "number" then data.Seconds else 4
	for _, cell in data.Cells or {} do
		local at = cellPos(cell, info)
		playLayers("SilenceHit", CFrame.new(at + Vector3.new(0, 2.4, 0)), 1)
		run(seconds, function(own)
			local ring = own.mesh(
				"Fx_Ring",
				P.Green,
				Vector3.new(7.2, 0.2, 7.2),
				CFrame.new(at + Vector3.new(0, RING_Y + 0.4, 0))
			)
			local rim = own.mesh(
				"Fx_Ring",
				P.LeafGreen,
				Vector3.new(8.4, 0.2, 8.4),
				CFrame.new(at + Vector3.new(0, RING_Y + 0.35, 0))
			)
			-- grey badge disc under the green countdown ring (22 P6 / 43)
			local disc = own.mesh(
				"FxShared_Disc",
				Color3.fromHex("#8A8A98"),
				Vector3.new(6.4, 0.12, 6.4),
				CFrame.new(at + Vector3.new(0, RING_Y + 0.3, 0))
			)
			fade(disc, 0.6, 0.4)
			local rng = Random.new(cell * 17)
			return function(t, u)
				local jitter = if t < 0.25 and not reduced()
					then Vector3.new(rng:NextNumber(-0.08, 0.08), 0, rng:NextNumber(-0.08, 0.08))
					else Vector3.zero
				local d = 7.2 * (1 - 0.18 * u) -- the countdown ring slowly closes over the silence
				if ring then
					ring.Size = Vector3.new(d, 0.2, d)
					ring.CFrame = CFrame.new(at + Vector3.new(0, RING_Y + 0.4, 0) + jitter)
						* CFrame.Angles(0, t * 1.5, 0)
					fade(ring, 0.65 + 0.35 * math.sin(t * 2 * math.pi), 0.2) -- 1 Hz pulse
				end
				if rim then
					rim.CFrame = CFrame.new(at + Vector3.new(0, RING_Y + 0.35, 0) + jitter)
						* CFrame.Angles(0, -t * 2.5, 0)
					fade(rim, 0.5, 0.35)
				end
			end
		end, function()
			playLayers("SilenceShatter", CFrame.new(at + Vector3.new(0, 2.6, 0)), 1) -- the lock lets go: 6 shards and a pop
		end)
	end
end

-- Brood Sac ---------------------------------------------------------------------------------------------------------------------------
local BS: { [string]: (Model, any, any) -> () } = {}
Abilities.BroodSac = BS

function BS.Windup(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	local dur = windupSeconds(info)
	local spot = objectSpot(c)
	local mouthAt = mouth(c)
	playLayers("SacSpitGather", CFrame.new(mouthAt), c.K)
	run(dur, function(own)
		-- gold ring marker (1.3 cells, 4 rhombus nubs) filling with flat sand; a gold glowing ball swells in the jaw (15 P1 / P2)
		local drawMarker = marker(own, spot + Vector3.new(0, 0.05, 0), 3.9, P.GoldMark, P.Sand)
		local ball = own.mesh("Fx_Orb", P.GoldMark, Vector3.one * 0.5, CFrame.new(mouthAt))
		return function(_t, u)
			drawMarker(u)
			if ball then
				ball.CFrame = CFrame.new(mouth(c))
				ball.Size = Vector3.one * (c.Height * (0.01 + 0.05 * u)) -- the glowing ball swells in the jaw
				fade(ball, 0.5 + 0.5 * u, 0.1)
			end
		end
	end)
end

-- Gold-tan impact dashes radiating above a landed egg (15 P4): 4 thin neon bars in the vertical plane across the lane.
local function goldDashes(at: Vector3, dir: Vector3)
	if reduced() then
		return
	end
	run(0.3, function(own)
		local lateral = dir:Cross(Vector3.yAxis)
		local list = {}
		for i, deg in { 35, 75, 105, 145 } do
			local a = math.rad(deg)
			list[i] = {
				part = own.plain(P.GoldMark, Vector3.new(0.3, 0.3, 1.8), CFrame.new(at)),
				d = lateral * math.cos(a) + Vector3.yAxis * math.sin(a),
			}
		end
		return function(_t, u)
			for _, s in list do
				local pos = at + Vector3.new(0, 6, 0) + s.d * (4 + 3 * u)
				s.part.CFrame = CFrame.lookAt(pos, pos + s.d)
				fade(s.part, 1 - u, 0.05)
			end
		end
	end)
end

function BS.Cast(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	local spot = objectSpot(c)
	local from = mouth(c)
	local at = CFrame.new(spot)
	local beats = Data.Beats.BroodSac
	-- faceted green glob (0.5 cell) on an arc with a 6-segment striped trail (alternating green / near-black), mouth -> marker in 120 ms (15 P3)
	run(0.2 / mult(), function(own)
		local glob = own.mesh("Fx_Orb", P.Acid, Vector3.one * 3.2, CFrame.new(from))
		local segs = {}
		for i = 1, 6 do
			segs[i] = own.mesh("Fx_Orb", if i % 2 == 0 then P.Dark else P.Acid, Vector3.one * 1.6, CFrame.new(from))
		end
		return function(t, _u)
			local u = math.clamp(t * mult() / 0.12, 0, 1)
			local pos = Data.ArcPoint(from, spot + Vector3.new(0, 2, 0), u, c.Height * 0.12)
			if glob then
				glob.CFrame = CFrame.new(pos)
				glob.Size = Vector3.one * (3.2 * (1 - 0.4 * u))
				fade(glob, if u >= 1 then 0 else 1, 0.05)
			end
			for i, seg in segs do
				if seg then
					local su = math.clamp(u - 0.07 * i, 0, 1)
					seg.CFrame = CFrame.new(Data.ArcPoint(from, spot + Vector3.new(0, 2, 0), su, c.Height * 0.12))
					seg.Size = Vector3.one * (1.8 - 0.2 * i)
					fade(seg, if su <= 0 or u >= 1 then 0 else 1, 0.1)
				end
			end
		end
	end, function()
		playLayers("GooLand", at, 1)
		goldDashes(spot, c.Dir)
		feelList(beats.Impact.Feel, at, 1)
	end)
end

-- Chrysalis ---------------------------------------------------------------------------------------------------------------------------
local CH: { [string]: (Model, any, any) -> () } = {}
Abilities.Chrysalis = CH

function CH.Windup(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	local dur = windupSeconds(info)
	local spot = objectSpot(c)
	playLayers("SilkSpiral", CFrame.new(spot + Vector3.new(0, 0.2, 0)), 1)
	run(dur, function(own)
		-- the telegraph is purple (18 P1): a 1.7-cell circle with 4 diamond nubs, a dark-purple fill and a silk ring winding in
		local drawMarker = marker(own, spot + Vector3.new(0, 0.05, 0), 5, P.Purple, P.Ghost)
		local silk =
			own.mesh("Fx_Ring", P.SilkViolet, Vector3.new(10, 0.2, 10), CFrame.new(spot + Vector3.new(0, 0.1, 0)))
		return function(t, u)
			drawMarker(u)
			if silk then
				silk.Size = Vector3.new(24 * (1 - 0.35 * u), 0.2, 24 * (1 - 0.35 * u))
				silk.CFrame = CFrame.new(spot + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, t * 2, 0)
				fade(silk, 0.4 * u, 0.2)
			end
		end
	end)
end

function CH.Cast(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	local spot = objectSpot(c)
	local at = CFrame.new(spot)
	-- the silk lines whip from the claws to the marker and wrap, then the cocoon closes (its own object record)
	run(0.35, function(own)
		local lines = {}
		for i, name in { "Hand_L", "Hand_R" } do
			local a0 = own.plain(P.Silk, Vector3.one * 0.2, CFrame.new(jointPos(rig, name, chest(c))))
			local a1 = own.plain(P.Silk, Vector3.one * 0.2, CFrame.new(spot + Vector3.new(0, 4, 0)))
			a0.Transparency, a1.Transparency = 1, 1
			local beam = Fx.Beam(a0, a1, {
				Color = P.SilkLight,
				Width0 = 0.9,
				Width1 = 0.5,
				Segments = 8,
				CurveSize0 = 4 * (if i == 1 then 1 else -1),
				LightEmission = 0.4,
				Transparency = 0.3,
			})
			own.defer(function()
				Fx.ReleaseBeam(beam)
			end)
			lines[i] = { beam = beam, a0 = a0, name = name }
		end
		return function(_t, u)
			for _, line in lines do
				line.a0.CFrame = CFrame.new(jointPos(rig, line.name, chest(c)))
				if line.beam then
					line.beam.beam.Transparency = NumberSequence.new(math.clamp(0.3 + u * 0.7, 0, 1))
				end
			end
		end
	end, function()
		-- the cocoon snaps closed in a crown of ~10 purple crystal spikes up to 2 cells high on a purple ground glow (18 P4)
		run(0.45, function(own)
			local crown = spikes(own, spot, 10, 2.6, 9, math.rad(28), P.SpikeViolet, 1.5)
			local glow = own.mesh("FxShared_Disc", P.Purple, Vector3.new(9, 0.1, 9), CFrame.new(spot + Vector3.new(0, 0.1, 0)))
			return function(_t, u)
				crown(u)
				fade(glow, 1 - u, 0.5)
			end
		end)
		playLayers("CocoonClose", at, 1)
		feelList(Data.Objects.Chrysalis.Feel.Place, at, 1)
		feelCall({ "Vignette", "Green", 0.15, 60, 120, 220 }, at, 1)
	end)
end

-- Updraft -----------------------------------------------------------------------------------------------------------------------------
local UD: { [string]: (Model, any, any) -> () } = {}
Abilities.Updraft = UD

local lifted: { [any]: any } = {} -- [enemy entry] = { total, t0, ring, bubble, arrows, landing }
local ensureLoop: () -> ()

function UD.Windup(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	local dur = windupSeconds(info)
	local mid = c.Ground:Lerp(c.Board, 0.45)
	playLayers("WindRise", CFrame.new(mid), 1)
	local targets = laneEnemies(c, enemyCap())
	run(dur, function(own)
		local rings = {}
		for i, e in targets do
			rings[i] = {
				e = e,
				part = own.mesh("Fx_Ring", P.ArrowBlue, Vector3.new(6, 0.2, 6), CFrame.new(e.part.Position)),
				part2 = own.mesh("Fx_Ring", P.ArrowBlue, Vector3.new(4, 0.2, 4), CFrame.new(e.part.Position)),
			}
			playLayers("UpArrow", CFrame.new(e.part.Position + Vector3.new(0, 7, 0)), 1) -- the giant up-chevron over each enemy
		end
		local bossRing = own.mesh("Fx_Ring", P.ArrowBlue, Vector3.new(11, 0.2, 11), CFrame.new(c.Ground + Vector3.new(0, 0.3, 0)))
		local bossRing2 = own.mesh("Fx_Ring", P.Lift, Vector3.new(9.5, 0.2, 9.5), CFrame.new(c.Ground + Vector3.new(0, 0.25, 0)))
		fade(bossRing, 0.7, 0.2)
		fade(bossRing2, 0.5, 0.35)
		return function(t, u)
			local wave = 0.5 + 0.5 * math.sin(t * 2 * math.pi * Data.PulseHz(u))
			for _, r in rings do
				if r.part and r.e.part.Parent then
					local p = r.e.part.Position - Vector3.new(0, r.e.lift or 2, 0)
					r.part.CFrame = CFrame.new(p.X, p.Y + 0.3, p.Z) * CFrame.Angles(0, t * 3, 0)
					r.part.Size = Vector3.new(5 + 2 * wave, 0.2, 5 + 2 * wave)
					fade(r.part, 0.35 + 0.45 * wave, 0.15)
					if r.part2 then
						r.part2.CFrame = CFrame.new(p.X, p.Y + 0.28, p.Z) * CFrame.Angles(0, -t * 2, 0)
						fade(r.part2, 0.3 + 0.3 * wave, 0.3)
					end
				end
			end
		end
	end)
end

local function startLift(e: any, seconds: number)
	if lifted[e] or e.kind == "Boss" or e.part == nil or e.part.Parent == nil then
		return
	end
	local l = { total = seconds + 0.6, seconds = seconds, t0 = os.clock(), e = e } -- the ward_end record lands it; the grace covers its latency
	lifted[e] = l
	if not reduced() then
		l.arrows = track(Emitters.Play(Data.Layers.LiftArrows, e.part.CFrame, false, 1, e.part, "Boss", nil, mult()))
	end
	ensureLoop()
end

function UD.Cast(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	feelList(Data.Beats.Updraft.Strike.Feel, CFrame.new(c.Ground), c.K)
	local seconds = if type(info.Info) == "table" and type(info.Info.Seconds) == "number" then info.Info.Seconds else 2
	-- one upward ripple travelling the lane boss -> board
	local length = (c.Board - c.Ground).Magnitude
	run(0.55, function(own)
		local ring = own.mesh("Fx_Ring", P.Lift, Vector3.new(8, 0.2, 8), CFrame.new(c.Ground))
		return function(_t, u)
			if ring then
				ring.CFrame = CFrame.new(c.Ground + c.Dir * (length * quadOut(u)) + Vector3.new(0, 0.3, 0))
				ring.Size = Vector3.new(8 + 8 * u, 0.2, 8 + 8 * u)
				fade(ring, 1 - u, 0.2)
			end
		end
	end)
	local ids = if type(info.Info) == "table" then info.Info.Ids else nil
	for _, id in ids or {} do
		local e = if enemiesRef then enemiesRef[id] else nil
		if e then
			startLift(e, seconds)
		end
	end
end

local function land(l: any)
	if l.landing then
		return
	end
	l.landing = true
	l.total = (os.clock() - l.t0) + 0.12 -- Hover's last 0.12 s is the fast quad-in drop
	l.landAt = os.clock() + 0.12
end

local function dropLift(e: any, withEffects: boolean)
	local l = lifted[e]
	if l == nil then
		return
	end
	lifted[e] = nil
	e.hover = nil
	cancel(l.arrows)
	if l.rim then
		Fx.Release(l.rim)
	end
	if l.ring then
		Fx.Release(l.ring)
	end
	if l.bubble then
		Fx.Release(l.bubble)
	end
	if withEffects and e.part and e.part.Parent then
		local p = e.part.Position - Vector3.new(0, e.lift or 2, 0)
		local at = CFrame.new(p.X, Layout.Y + 0.2, p.Z)
		playLayers("LandShock", at, 1)
		if not reduced() then
			-- 4 tall sharp light-blue spikes burst up around each landing enemy (27 P4)
			run(0.4, function(own)
				local burst = spikes(own, Vector3.new(p.X, Layout.Y + 0.2, p.Z), 4, 1.6, 9, math.rad(12), P.ArrowBlue, 1.1)
				local ringA = own.mesh("Fx_Ring", P.ArrowBlue, Vector3.new(6, 0.2, 6), CFrame.new(p.X, Layout.Y + 0.3, p.Z))
				return function(_t, u)
					burst(u)
					if ringA then
						ringA.Size = Vector3.new(6 + 8 * u, 0.2, 6 + 8 * u)
						fade(ringA, 1 - u, 0.2)
					end
				end
			end)
		end
		feelCall({ "Shake", 0.15 }, nil, 1)
		if not reduced() then
			l.trail = nil
			KingAnt._rush(e)
		end
	end
end

local rushes: { [any]: Handle } = {} -- the 3 s sprint trail after a landing, anchored on the enemy part
function KingAnt._rush(e: any)
	cancel(rushes[e])
	rushes[e] = track(Emitters.Play(Data.Layers.RushTrail, e.part.CFrame, false, 1, e.part, "Boss", nil, mult())) :: any
end

local loop: Handle? = nil
local regen: { [any]: any } = {} -- [boss entry] = { handle, tickAt, until }
local function frame(_dt: number): boolean
	local now = os.clock()
	local busy = false
	for e, l in lifted do
		busy = true
		if e.part == nil or e.part.Parent == nil then
			lifted[e] = nil
			cancel(l.arrows)
			if l.rim then
				Fx.Release(l.rim)
			end
			if l.ring then
				Fx.Release(l.ring)
			end
			if l.bubble then
				Fx.Release(l.bubble)
			end
			continue
		end
		local t = now - l.t0
		if not l.landing and t >= l.seconds then
			land(l)
		end
		if t >= l.total then
			dropLift(e, l.landing)
			continue
		end
		local h = Data.Hover(t, l.total, 1.5, 0.12)
		e.hover = h
		local center = e.part.Position + Vector3.new(0, h, 0)
		local foot = Vector3.new(center.X, e.part.Position.Y - (e.lift or 2) + 0.3, center.Z)
		if l.ring == nil and not l.ringTried then
			l.ringTried = true
			l.ring = Fx.Part(
				"Fx_Ring",
				{ Parent = root(), Color = P.Lift, Material = NEON, Size = Vector3.new(5, 0.2, 5), Transparency = 1 }
			)
		end
		if l.rim == nil and not l.rimTried then
			l.rimTried = true
			l.rim = Fx.Part(
				"Fx_Ring",
				{ Parent = root(), Color = P.Cold, Material = NEON, Size = Vector3.new(5, 0.2, 5), Transparency = 1 }
			)
		end
		if l.bubble == nil and not l.bubbleTried then
			l.bubbleTried = true
			l.bubble = Fx.Part(
				"Fx_Orb",
				{ Parent = root(), Color = P.Lift, Material = NEON, Size = Vector3.one, Transparency = 1 }
			)
		end
		if l.ring then
			l.ring.CFrame = CFrame.new(foot) * CFrame.Angles(0, t * 4, 0)
			l.ring.Size = Vector3.new(5.5, 0.2, 5.5)
			fade(l.ring, 0.7, 0.2)
		end
		if l.bubble then
			local d = math.max(e.size or 4, 3) * 1.5 * (if t < 0.2 then 0.8 + t else 1)
			l.bubble.Size = Vector3.one * d
			l.bubble.CFrame = CFrame.new(center)
			local flicker = 0.04 * math.sin(t * 9) -- a flicker says "invulnerable"
			local pop = if l.landing then math.clamp((l.total - t) / 0.12, 0, 1) else 1
			l.bubble.Transparency = 1 - (1 - (0.78 + flicker)) * pop
			if l.rim then -- the brighter equator rim of the faceted glass bubble
				l.rim.Size = Vector3.new(d, 0.25, d)
				l.rim.CFrame = CFrame.new(center)
				l.rim.Transparency = 1 - 0.7 * pop
			end
		end
	end
	for id, r in regen do
		busy = true
		local e = r.e
		if e.part == nil or e.part.Parent == nil then
			cancel(r.handle)
			regen[id] = nil
		elseif now >= r.tickAt then
			r.tickAt = now + 1
			local c = e.part.Position + Vector3.new(0, (e.size or 52) * 0.45, 0)
			playLayers("HealTick", CFrame.new(c), Data.Scale(e.size))
		end
	end
	return not busy
end

ensureLoop = function()
	if loop and not loop.isDone() then
		return
	end
	loop = Fx.Run(frame, function()
		loop = nil
	end, limiter) :: Handle?
end

-- Devour ------------------------------------------------------------------------------------------------------------------------------
local DV: { [string]: (Model, any, any) -> () } = {}
Abilities.Devour = DV

-- Victims of a Devour: the ants named by the record, else the 3 nearest lane enemies (the windup record may not carry them yet).
local function devourVictims(c: Ctx, info: any, cap: number): { any }
	local out = {}
	local ids = if type(info.Info) == "table" then info.Info.Ids else nil
	for _, id in ids or {} do
		local en = if enemiesRef then enemiesRef[id] else nil
		if en and en.part and en.part.Parent and #out < cap then
			table.insert(out, en)
		end
	end
	if #out == 0 then
		out = laneEnemies(c, math.min(cap, 3))
	end
	return out
end

function DV.Windup(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	local dur = windupSeconds(info)
	playLayers("DevourInhale", CFrame.new(mouth(c)), c.K)
	local victims = devourVictims(c, info, 6)
	run(dur, function(own)
		local ring = own.mesh("Fx_Ring", P.Crimson, Vector3.new(12, 0.2, 12), CFrame.new(c.Ground))
		local rings, lines = {}, {}
		for i, en in victims do -- a flat crimson ring under every eaten ant and a line to the mouth that thickens (39 P1 / P2)
			rings[i] = own.mesh("Fx_Ring", P.Crimson, Vector3.new(4.8, 0.2, 4.8), CFrame.new(en.part.Position))
			lines[i] = own.mesh("Fx_C04_Dart", P.Crimson, Vector3.new(0.3, 0.15, 1), CFrame.new(en.part.Position))
		end
		return function(_t, u)
			if ring then
				local d = math.min(c.Height * 1.0, 14) * (1 - 0.55 * u) -- the red ring closes in on the boss's feet
				ring.Size = Vector3.new(d, 0.2, d)
				fade(ring, 0.3 + 0.7 * u, 0.2)
			end
			local to = mouth(c)
			for i, en in victims do
				if en.part.Parent then
					local p = en.part.Position
					if rings[i] then
						rings[i].CFrame = CFrame.new(p.X, Layout.Y + 0.3, p.Z)
						fade(rings[i], 0.8, 0.2)
					end
					local line = lines[i]
					local len = (to - p).Magnitude
					if line and len > 0.5 then
						line.Size = Vector3.new(0.3 + 1.1 * u, 0.15, len)
						line.CFrame = CFrame.lookAt(p, to) * CFrame.new(0, 0, -len / 2)
						fade(line, 0.5 + 0.5 * u, 0.2)
					end
				end
			end
		end
	end)
end

function DV.Cast(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	local target = mouth(c)
	local victims = {}
	for _, en in devourVictims(c, info, 6) do
		table.insert(victims, en.part.Position)
	end
	local pulls = {}
	run(0.3, function(own)
		for i, from in victims do
			pulls[i] = {
				from = from,
				orb = own.mesh("Fx_Orb", P.Devour, Vector3.one * 3, CFrame.new(from)),
				line = own.mesh("Fx_C04_Dart", P.Crimson, Vector3.new(2.2, 0.2, 4), CFrame.new(from)),
				spikes = {
					own.mesh("FxShared_Shard", P.Frenzy, Vector3.new(0.5, 2.5, 0.3), CFrame.new(from)),
					own.mesh("FxShared_Shard", P.Frenzy, Vector3.new(0.5, 2.5, 0.3), CFrame.new(from)),
				},
			}
		end
		return function(_t, u)
			for _, pull in pulls do
				local pos = pull.from:Lerp(target, u * u)
				if pull.orb then -- ants shrink as they approach
					pull.orb.CFrame = CFrame.new(pos)
					pull.orb.Size = Vector3.one * math.max(3 * (1 - 0.9 * u), 0.3)
					fade(pull.orb, 1, 0.1)
				end
				if pull.line then -- long tapered crimson streak (70%) ant -> mouth with jagged trailing spikes at the ant end
					local len = math.min((target - pos).Magnitude, 16)
					if len > 0.3 then
						pull.line.CFrame = CFrame.lookAt(pos, target) * CFrame.new(0, 0, -len / 2)
						pull.line.Size = Vector3.new(2.2 * (1 - u * 0.6), 0.2, len)
					end
					fade(pull.line, 1 - u * 0.4, 0.3)
				end
				for k, sp in pull.spikes do
					if sp then
						local back = pull.from - target
						local off = if back.Magnitude > 0.1 then back.Unit else Vector3.xAxis
						local side = off:Cross(Vector3.yAxis) * (if k == 1 then 0.9 else -0.9)
						sp.CFrame = aimUp(pos + off * 1.8 + side, off + side * 0.4)
						fade(sp, 1 - u, 0.1)
					end
				end
			end
		end
	end, function()
		for _, from in victims do
			playLayers("AntPop", CFrame.new(from), 1)
		end
		playLayers("DevourBite", CFrame.new(target), c.K)
	end)
	-- faceted translucent lilac dome on the boss (14 / 39 P4) with a bright rim ring on the floor: 1.2 s then it fades to the rim; capped at the arena
	run(1.2, function(own)
		local w = math.min(c.Height * 0.85, Data.ArenaCap - 12)
		local dome = own.mesh("Fx_Orb", P.Lilac, Vector3.new(w, w * 1.1, w), CFrame.new(c.Ground + Vector3.new(0, w * 0.45, 0)), SMOOTH)
		local rim = own.mesh("Fx_Ring", Color3.fromHex("#B070FF"), Vector3.new(w, 0.3, w), CFrame.new(c.Ground + Vector3.new(0, 0.3, 0)))
		return function(_t, u)
			fade(dome, if u < 0.7 then 1 - u * 0.3 else (1 - u) / 0.3 * 0.7, 0.55)
			fade(rim, if u < 0.8 then 1 else (1 - u) / 0.2 * 0.6 + 0.4, 0.05)
		end
	end)
	feelList(Data.Beats.Devour.Impact.Feel, nil, c.K)
end

-- Hive Frenzy -------------------------------------------------------------------------------------------------------------------------
local HF: { [string]: (Model, any, any) -> () } = {}
Abilities.HiveFrenzy = HF

local hasted: { [any]: Handle } = {}

function HF.Windup(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	local dur = windupSeconds(info)
	playLayers("FrenzyCrouch", CFrame.new(c.Ground), c.K)
	wingGlow(c)
	feelCall({ "Shake", Data.Beats.HiveFrenzy.Telegraph.Shake }, nil, c.K)
	local d0 = routeDistOf(c.Ground, c.Seat, c.Arena)
	local d1 = math.min(d0 + 0.15 * Layout.PathLength, 0.9 * Layout.PathLength)
	local a, b = Layout.PositionAt(d0, c.Seat, c.Arena), Layout.PositionAt(d1, c.Seat, c.Arena)
	local targets = laneEnemies(c, enemyCap())
	run(dur, function(own)
		local chevrons = {}
		for i = 1, 6 do -- 36 P1: a double-chevron strip 2 cells wide, boss -> dive end
			chevrons[i] = own.mesh("Fx_C04_Chevron", P.Red, Vector3.new(6, 0.2, 3), CFrame.new(a)) -- soft strip, small chevrons
		end
		local bossRing = own.mesh("Fx_Ring", P.Red, Vector3.new(12, 0.2, 12), CFrame.new(c.Ground + Vector3.new(0, 0.3, 0)))
		fade(bossRing, 0.7, 0.2)
		local rings = {}
		for i, e in targets do
			rings[i] =
				{ e = e, part = own.mesh("Fx_Ring", P.Red, Vector3.new(4.8, 0.2, 4.8), CFrame.new(e.part.Position)) }
		end
		return function(t, u)
			local path = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			local dir = if path.Magnitude > 0.1 then path.Unit else c.Dir
			for i, ch in chevrons do
				local f = ((i - 1) / 6 + t * 0.9) % 1 -- chevrons run boss -> end of the dive
				local pos = Vector3.new(a.X, Layout.Y + 0.2, a.Z) + (b - a) * f * Vector3.new(1, 0, 1)
				ch.CFrame = CFrame.lookAt(pos, pos + dir)
				fade(ch, math.min(u * 5, 1) * math.sin(f * math.pi), 0.55)
			end
			for _, r in rings do
				if r.part and r.e.part.Parent then
					local p = r.e.part.Position - Vector3.new(0, r.e.lift or 2, 0)
					r.part.CFrame = CFrame.new(p.X, p.Y + 0.3, p.Z)
					fade(r.part, 0.45 + 0.35 * math.sin(t * 12), 0.15)
				end
			end
		end
	end)
end

-- Up to Data.Budget.Ghosts purple afterimages of the boss pose at points along the dive path: an anchored, recoloured clone each.
local function afterimages(c: Ctx, a: Vector3, b: Vector3)
	if reduced() then
		return
	end
	local n = if low() then Data.Budget.GhostsLow else Data.Budget.Ghosts
	for i = 1, n do
		after(0.06 * i, function()
			local ok, clone = pcall(function()
				return c.Model:Clone()
			end)
			if not ok or clone == nil then
				return
			end
			for _, d in clone:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
					d.Color, d.Transparency = d.Color:Lerp(P.Ghost, 0.55), 0.65 -- normal materials, purple-tinted translucent clone
				elseif
					d:IsA("Script")
					or d:IsA("Humanoid")
					or d:IsA("ParticleEmitter")
					or d:IsA("Decal")
					or d:IsA("Texture")
					or d:IsA("SurfaceAppearance")
					or d:IsA("Sound")
					or d:IsA("Light")
					or d:IsA("BillboardGui")
				then
					d:Destroy()
				end
			end
			local pos = a:Lerp(b, (i - 1) / math.max(n, 1))
			local offset = Vector3.new(pos.X - c.Ground.X, 0, pos.Z - c.Ground.Z)
			clone:PivotTo(c.Model:GetPivot() + offset)
			clone.Parent = root()
			local mine = gen
			local started = os.clock()
			local conn: RBXScriptConnection
			conn = game:GetService("RunService").Heartbeat:Connect(function()
				local u = (os.clock() - started) / 0.5
				if u >= 1 or mine ~= gen or clone.Parent == nil then
					conn:Disconnect()
					clone:Destroy()
					return
				end
				for _, d in clone:GetDescendants() do
					if d:IsA("BasePart") then
						d.Transparency = 0.65 + 0.35 * u
					end
				end
			end)
		end)
	end
end

function HF.Cast(model: Model, rig: any, info: any)
	local c = ctxOf(model, rig, info)
	local data = if type(info.Info) == "table" then info.Info else {}
	local from = if type(data.From) == "number" then data.From else routeDistOf(c.Ground, c.Seat, c.Arena)
	local distance = if type(data.Distance) == "number" then data.Distance else 0.15 * Layout.PathLength
	local a, b = Layout.PositionAt(from, c.Seat, c.Arena), Layout.PositionAt(from + distance, c.Seat, c.Arena)
	local path = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local dir = if path.Magnitude > 0.1 then path.Unit else c.Dir
	local landAt = CFrame.new(b.X, Layout.Y + 0.15, b.Z)
	feelCall({ "Shake", 0.3 }, nil, c.K)
	afterimages(c, Vector3.new(a.X, 0, a.Z), Vector3.new(b.X, 0, b.Z))
	-- scuffs along the path, 6 long thin red speed lines diverging behind the boss and boulders flung off the old spot (36 P3 / P4)
	for i = 0, 3 do
		local p = a:Lerp(b, i / 3)
		after(0.06 * i, function()
			feelCall({ "Crack", 10, 1800 }, CFrame.new(p.X, Layout.Y + 0.15, p.Z), c.K)
		end)
	end
	local floorA = Vector3.new(a.X, Layout.Y + 0.4, a.Z)
	throw("FxShared_RockChipA", if low() then 3 else 8, floorA, P.Dark, Vector3.new(1.3, 0.9, 1.1), { 8, 18 }, { 12, 22 }, 1.2, -dir, 7)
	if not reduced() then
		run(0.6, function(own)
			local rng = Random.new(5)
			local lines = {}
			for i = 1, if low() then 3 else 6 do
				lines[i] = {
					part = own.mesh("Fx_C04_Dart", P.Frenzy, Vector3.new(0.4, 0.15, 1), CFrame.new(floorA)),
					off = dir:Cross(Vector3.yAxis) * rng:NextNumber(-5, 5) + Vector3.new(0, rng:NextNumber(0.5, 3), 0),
					len = rng:NextNumber(12, 20),
					from = rng:NextNumber(0.2, 0.9),
				}
			end
			return function(_t, u)
				for _, l in lines do
					if not l.part then
						continue
					end
					local head = a:Lerp(b, math.clamp(u * 1.6 * l.from + 0.1, 0, 1)) + l.off
					l.part.Size = Vector3.new(0.4, 0.15, l.len)
					l.part.CFrame = CFrame.lookAt(head, head + dir) * CFrame.new(0, 0, l.len / 2)
					fade(l.part, 1 - u, 0.1)
				end
			end
		end)
	end
	after(0.3, function()
		playLayers("FrenzyBrake", aimUp(Vector3.new(b.X, Layout.Y + 1, b.Z), dir + Vector3.new(0, 0.25, 0)), c.K)
		playLayers("FrenzyShock", landAt, c.K)
		feelList(Data.Beats.HiveFrenzy.Impact.Feel, landAt, c.K)
		feelCall({ "Crack", 30, 1800 }, landAt, c.K)
		-- 4 deep claw gouges (3 cells) angled across the floor toward the board, boulders thrown back (36 P5)
		local brake = Vector3.new(b.X, Layout.Y + 0.4, b.Z)
		throw("FxShared_RockChipB", if low() then 4 else 8, brake, P.Dark, Vector3.new(1.4, 1, 1.2), { 6, 16 }, { 10, 20 }, 1.3, -dir, 11)
		run(4, function(own)
			local gouges = {}
			for i = 1, 4 do
				local lateral = dir:Cross(Vector3.yAxis) * (i - 2.5) * 2.4
				gouges[i] = { part = own.mesh("Fx_C02_Scratch", P.Dark, Vector3.new(0.9, 0.15, 18), CFrame.new(brake)), at = brake + lateral + dir * 4 }
			end
			return function(_t, u)
				for i, g in gouges do
					if not g.part then
						continue
					end
					g.part.CFrame = CFrame.lookAt(g.at, g.at + dir + dir:Cross(Vector3.yAxis) * 0.15 * (i - 2.5)) * CFrame.new(0, 0, 0)
					fade(g.part, if u > 0.7 then (1 - u) / 0.3 else math.min(u * 10, 1), 0.1)
				end
			end
		end)
	end)
	-- every lane enemy glows red with speed streaks for the haste (Also Haste Seconds, default 6)
	local seconds = 6
	for _, entry in data.Also or {} do
		if type(entry) == "table" and entry.Op == "Haste" and type(entry.Seconds) == "number" then
			seconds = entry.Seconds
		end
	end
	local mine = gen
	for _, e in laneEnemies(c, enemyCap()) do
		cancel(hasted[e])
		hasted[e] =
			track(Emitters.Play(Data.Layers.HasteAura, e.part.CFrame, reduced(), 1, e.part, "Boss", nil, mult())) :: any
		task.delay(seconds / mult(), function()
			if mine == gen then
				cancel(hasted[e])
				hasted[e] = nil
			end
		end)
	end
end

-- Objects (EggSac, Chrysalis) ---------------------------------------------------------------------------------------------------
type Obj = {
	id: number,
	kind: string,
	keep: boolean?,
	def: any,
	pos: Vector3,
	parts: { { inst: BasePart, off: CFrame, size: Vector3, role: string, index: number? } },
	spawnedAt: number,
	spawnClock: number,
	expireAt: number,
	hits: number,
	maxHits: number,
	flashUntil: number,
	shakeUntil: number,
	idle: Handle?,
	loop: Handle?,
	bossId: number,
	beam: any,
	beamTried: boolean?,
	a0: BasePart?,
	a1: BasePart?,
	dying: boolean,
	gen: number,
}
local objects: { [number]: Obj } = {}

local function addPart(
	o: Obj,
	key: string,
	color: Color3,
	size: Vector3,
	off: CFrame,
	material: Enum.Material,
	role: string,
	index: number?
)
	local part = Fx.Part(key, { Parent = root(), Color = color, Material = material, Size = size, Transparency = 1 })
	if part then
		table.insert(o.parts, { inst = part, off = off, size = size, role = role, index = index })
	end
end

-- Egg: translucent ovoid, 3 dark vein bands, pulsing green core, up to 8 growing crack slivers, pulsing ground ring.
local function buildEgg(o: Obj)
	local d = o.def
	local H = d.Body.Y
	addPart(o, "Fx_Orb", d.BodyColor, d.Body, CFrame.new(0, H / 2, 0), SMOOTH, "body")
	addPart(o, "Fx_Orb", d.CoreColor, d.Core, CFrame.new(0, H / 2, 0), NEON, "core")
	for i = 1, d.Veins do
		local y = H * (0.28 + 0.2 * (i - 1))
		local r = d.Body.X * 0.5 * math.sqrt(math.max(1 - ((y - H / 2) / (H / 2)) ^ 2, 0.05)) * 1.04
		addPart(
			o,
			"FxShared_RingThick",
			d.ShardColor,
			Vector3.new(r * 2, 0.35, r * 2),
			CFrame.new(0, y, 0) * CFrame.Angles(math.rad(14 * (if i % 2 == 0 then 1 else -1)), math.rad(i * 50), 0),
			SMOOTH,
			"vein"
		)
	end
	for i = 1, 8 do
		local a = i * 2.4
		local r = d.Body.X * 0.5
		addPart(
			o,
			"FxShared_Spike",
			P.Green,
			Vector3.new(0.3, 2.4, 0.3),
			CFrame.new(math.cos(a) * r * 0.93, H * (0.35 + 0.05 * (i % 4)), math.sin(a) * r * 0.93)
				* CFrame.Angles(math.rad(8 * (i % 3 - 1)), -a, math.rad(10)),
			NEON,
			"crack",
			i
		)
	end
	addPart(o, "Fx_Ring", P.Green, Vector3.new(6.5, 0.2, 6.5), CFrame.new(0, 0.15, 0), NEON, "floor")
end

-- Cocoon: cream-grey husk, 4 silk bands, 6 green-gold seams that widen with each hit, heartbeat core, silk floor rings.
local function buildCocoon(o: Obj)
	local d = o.def
	local H = d.Body.Y
	addPart(o, "Fx_Orb", d.BodyColor, d.Body, CFrame.new(0, H / 2, 0), SMOOTH, "body")
	addPart(o, "Fx_Orb", d.CoreColor, d.Core, CFrame.new(0, H / 2, 0), NEON, "core")
	for i = 1, d.Bands do
		local y = H * (0.2 + 0.17 * (i - 1))
		local r = d.Body.X * 0.5 * math.sqrt(math.max(1 - ((y - H / 2) / (H / 2)) ^ 2, 0.05)) * 1.05
		addPart(
			o,
			"FxShared_RingThick",
			if i % 2 == 0 then P.Dark else P.SilkViolet, -- diagonal dark / lilac silk bands
			Vector3.new(r * 2, 0.5, r * 2),
			CFrame.new(0, y, 0) * CFrame.Angles(math.rad(18 * (if i % 2 == 0 then 1 else -1)), math.rad(i * 35), 0),
			SMOOTH,
			"band"
		)
	end
	for i = 1, d.Seams do
		local a = i * math.pi * 2 / d.Seams
		local r = d.Body.X * 0.5
		addPart(
			o,
			"FxShared_Spike",
			if i % 2 == 0 then P.Gold else P.Green,
			Vector3.new(0.25, 5.5, 0.25),
			CFrame.new(math.cos(a) * r * 0.9, H * 0.5, math.sin(a) * r * 0.9) * CFrame.Angles(0, -a, 0),
			NEON,
			"seam",
			i
		)
	end
	for i = 1, 7 do -- 24: ~7 green leaf-crystal spikes ringed around the base
		local a = i * 2 * math.pi / 7
		local cx, cz = math.cos(a) * d.Body.X * 0.78, math.sin(a) * d.Body.X * 0.78
		addPart(o, "FxShared_Spike", P.SpikeViolet, Vector3.new(0.9, 3.6, 0.9), aimUp(Vector3.new(cx, 2, cz), Vector3.new(cx * 0.35, 1, cz * 0.35)), NEON, "crown")
	end
	addPart(o, "Fx_Ring", P.SilkLight, Vector3.new(8, 0.2, 8), CFrame.new(0, 0.12, 0), NEON, "floor")
	addPart(o, "Fx_Ring", P.Silk, Vector3.new(5.5, 0.2, 5.5), CFrame.new(0, 0.14, 0), NEON, "floor2")
end

local function releaseObj(o: Obj)
	for _, p in o.parts do
		Fx.Release(p.inst :: any)
	end
	table.clear(o.parts)
	cancel(o.idle)
	if o.beam then
		Fx.ReleaseBeam(o.beam)
		o.beam = nil
	end
	if o.a0 then
		o.a0:Destroy()
		o.a0 = nil
	end
	if o.a1 then
		o.a1:Destroy()
		o.a1 = nil
	end
	HitCounter.Set("obj" .. o.id, nil, nil, nil)
end

local function removeObj(id: number)
	local o = objects[id]
	if o then
		objects[id] = nil
		o.dying = true
		cancel(o.loop)
		releaseObj(o)
	end
end

-- Chips thrown by a break / hatch: pooled mesh parts on ballistic arcs, gone in ~0.9 s.
local function throwShards(o: Obj, count: number, color: Color3, key: string, size: Vector3)
	if reduced() then
		return
	end
	local n = math.min(count, if low() then Data.Budget.ChipsLow else Data.Budget.Chips)
	local at = o.pos + Vector3.new(0, o.def.Body.Y * 0.5, 0)
	local rng = Random.new(o.id)
	run(0.9, function(own)
		local chips = {}
		for i = 1, n do
			local a = rng:NextNumber(0, math.pi * 2)
			local speed = rng:NextNumber(9, 18)
			chips[i] = {
				part = own.mesh(key, color, size * rng:NextNumber(0.8, 1.3), CFrame.new(at), SMOOTH),
				v = Vector3.new(math.cos(a) * speed, rng:NextNumber(10, 18), math.sin(a) * speed),
				spin = Vector3.new(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9)),
			}
		end
		return function(t, u)
			for _, chip in chips do
				if chip.part then
					local p = at + Vector3.new(chip.v.X * t, chip.v.Y * t - 0.5 * 48 * t * t, chip.v.Z * t)
					p = Vector3.new(p.X, math.max(p.Y, o.pos.Y + 0.4), p.Z)
					chip.part.CFrame = CFrame.new(p) * CFrame.Angles(chip.spin.X * t, chip.spin.Y * t, chip.spin.Z * t)
					chip.part.Transparency = if u < 0.7 then 0 else (u - 0.7) / 0.3
				end
			end
		end
	end)
end

local function finishObj(o: Obj, how: string) -- "break" | "expire" | "dissolve"
	if o.dying then
		return
	end
	local at = CFrame.new(o.pos)
	local def = o.def
	if how == "break" then
		playLayers(def.Break, at + Vector3.new(0, def.Body.Y * 0.4, 0), 1)
		feelList(def.Feel.Break, at, 1)
		if o.kind == "EggSac" and not reduced() then -- 30 P3: 3-4 faceted goo blobs puff 1.5 cells tall
			run(0.55, function(own)
				local blobs = {}
				for i = 1, if low() then 2 else 4 do
					local a = i * 1.7
					blobs[i] = { part = own.mesh("Fx_Orb", P.Acid, Vector3.one, CFrame.new(o.pos), SMOOTH), dx = math.cos(a) * 2.5, dz = math.sin(a) * 2.5 }
				end
				return function(_t, u)
					for _, bl in blobs do
						if not bl.part then
							continue
						end
						local s = 5 * math.sin(math.min(u * 1.4, 1) * math.pi * 0.5) * (1 - u * 0.4)
						bl.part.Size = Vector3.one * s
						bl.part.CFrame = CFrame.new(o.pos + Vector3.new(bl.dx, 4.5 * math.min(u * 2, 1), bl.dz))
						fade(bl.part, if u > 0.6 then (1 - u) / 0.4 else 1, 0.1)
					end
				end
			end)
		end
		throwShards(
			o,
			def.Shards,
			def.ShardColor,
			if o.kind == "EggSac" then "FxShared_RockChipA" else "FxShared_Spike",
			if o.kind == "EggSac" then Vector3.new(2.2, 1.6, 1.8) else Vector3.new(1.4, 4.2, 1.4)
		)
	elseif how == "expire" then
		if def.Hatch then -- unbroken egg: it hatches
			playLayers(def.Hatch, at + Vector3.new(0, def.Body.Y * 0.4, 0), 1)
			feelList(def.Feel.Hatch, at, 1)
			throwShards(o, def.Shards, def.ShardColor, "FxShared_RockChipB", Vector3.new(2.2, 1.6, 1.8))
		else -- a cocoon that ran out of time crumbles quietly
			playLayers(def.Break, at + Vector3.new(0, def.Body.Y * 0.4, 0), 0.7)
		end
	end
	removeObj(o.id)
end

local function updateObj(o: Obj, _dt: number): boolean
	if o.dying then
		return true
	end
	local now = os.clock()
	local age = now - o.spawnedAt
	local def = o.def
	local clockNow = MatchClock.Now()
	local progress = Data.Progress(clockNow, o.spawnClock, o.expireAt)
	local scale = Data.PopScale(def.Pop, age)
	local roll, pulse = 0, 1
	if o.kind == "EggSac" then
		roll = if reduced()
			then 0
			else Data.Wobble(clockNow - o.spawnClock, o.expireAt - o.spawnClock, def.WobbleHz, def.WobbleDeg)
		pulse = 1 + 0.05 * math.sin(age * (4 + 8 * progress)) -- the heartbeat speeds up toward the hatch
	else
		pulse = 1 + 0.03 * math.sin(age * 2 * math.pi * def.PulseHz)
	end
	local jitter = Vector3.zero
	if now < o.shakeUntil and not reduced() then
		jitter = Vector3.new(math.sin(now * 90), 0, math.cos(now * 77)) * 0.18
	end
	local base = CFrame.new(o.pos + jitter) * CFrame.Angles(0, 0, math.rad(roll))
	local cracks =
		math.max(Data.CracksShown(o.hits, o.maxHits, 8), if o.kind == "EggSac" then math.floor(progress * 3) else 0)
	local seams = Data.CracksShown(o.hits, o.maxHits, def.Seams or 0)
	local flashing = now < o.flashUntil
	for _, p in o.parts do
		local s = scale
			* (
				if p.role == "core"
					then pulse * (0.9 + 0.2 * math.sin(age * 5))
					elseif p.role == "body" then pulse
					else 1
			)
		local off = p.off
		if p.role == "floor" or p.role == "floor2" then
			s = scale
		end
		p.inst.CFrame = base * off
		p.inst.Size = p.size * s
		local tr = 0
		if p.role == "body" then
			tr = if flashing then 0 else 0.3
			p.inst.Color = if flashing then Color3.new(1, 1, 1) else def.BodyColor
			p.inst.Material = if flashing then NEON else SMOOTH
		elseif p.role == "core" then
			tr = 0.15 + 0.25 * (0.5 + 0.5 * math.sin(age * (3 + 6 * progress)))
		elseif p.role == "crack" then
			tr = if (p.index or 0) <= cracks then 0.05 else 1
		elseif p.role == "seam" then
			local widen = 1 + 1.4 * seams / math.max(def.Seams, 1)
			p.inst.Size = Vector3.new(p.size.X * widen * s, p.size.Y * s, p.size.Z * widen * s)
			tr = if (p.index or 0) <= math.max(seams, 2)
				then 0.1 + 0.2 * (0.5 + 0.5 * math.sin(age * 2 * math.pi))
				else 0.55
		elseif p.role == "floor" or p.role == "floor2" then
			tr = 0.4 + 0.3 * math.sin(age * (3 + 6 * progress))
		else
			tr = 0
		end
		p.inst.Transparency = if scale <= 0.01 then 1 else tr
	end
	-- the green tendril between the cocoon and the boss while it stands
	if o.kind == "Chrysalis" and o.a0 and o.a1 then
		local boss = if enemiesRef then enemiesRef[o.bossId] else nil
		if boss and boss.part and boss.part.Parent then
			local head = boss.part.Position + Vector3.new(0, (boss.size or 52) * 0.15, 0)
			o.a0.CFrame = CFrame.new(o.pos + Vector3.new(0, def.Body.Y, 0))
			o.a1.CFrame = CFrame.new(head)
			if o.beam == nil and not o.beamTried then
				o.beamTried = true
				o.beam = Fx.Beam(o.a0, o.a1, {
					Color = P.Green,
					Width0 = 1.4,
					Width1 = 2.2,
					Segments = 10,
					CurveSize0 = 6,
					CurveSize1 = -6,
					LightEmission = 1,
					Transparency = 0.25,
				})
			end
			if o.beam then
				o.beam.beam.CurveSize0 = 6 * math.sin(age * 3)
				o.beam.beam.Width0 = 1.2 + 0.5 * math.sin(age * 2 * math.pi)
			end
		end
	end
	local counter = CFrame.new(o.pos + Vector3.new(0, def.Body.Y + 2.5, 0))
	HitCounter.Set("obj" .. o.id, counter, o.hits, o.maxHits)
	return false
end

function KingAnt.Object(record: any)
	local info = record.Info
	local id = info.ObjectId
	if type(id) ~= "number" then
		return
	end
	local def = Data.Objects[info.Kind]
	if def == nil then
		return
	end
	if info.Op == "spawn" then
		removeObj(id)
		local pos: Vector3?
		if info.Dist then
			pos = Layout.PositionAt(math.min(info.Dist + OBJECT_VISUAL_SHIFT, Layout.PathLength), info.Seat, info.Arena)
		end
		if pos == nil then
			return
		end
		local expireAt = if type(info.ExpireAt) == "number" then info.ExpireAt else MatchClock.Now() + 20 -- the server always sends it; 20 s if a record lacks it
		local o: Obj = {
			id = id,
			kind = info.Kind,
			keep = info.Keep == true,
			def = def,
			pos = Vector3.new(pos.X, Layout.Y + 0.15, pos.Z),
			parts = {},
			spawnedAt = os.clock(),
			spawnClock = MatchClock.Now(),
			expireAt = expireAt,
			hits = info.Hits,
			maxHits = info.MaxHits,
			flashUntil = 0,
			shakeUntil = 0,
			idle = nil,
			loop = nil,
			bossId = record.Id,
			beam = nil,
			a0 = nil,
			a1 = nil,
			dying = false,
			gen = gen,
		}
		if info.Kind == "EggSac" then
			buildEgg(o)
		else
			buildCocoon(o)
			local function anchorPart(): BasePart
				local part = Instance.new("Part")
				part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
					true, false, false, false, false
				part.Transparency, part.Size, part.Parent = 1, Vector3.one * 0.2, root()
				return part
			end
			o.a0, o.a1 = anchorPart(), anchorPart()
		end
		objects[id] = o
		o.idle = track(
			Emitters.Play(
				Data.Layers[def.Layers],
				CFrame.new(o.pos + Vector3.new(0, def.Body.Y * 0.5, 0)),
				reduced(),
				1,
				nil,
				"Boss",
				nil,
				mult()
			)
		) :: any
		o.loop = Fx.Run(function(dt: number)
			return updateObj(o, dt)
		end, nil, limiter) :: any
		local life = math.clamp(expireAt - MatchClock.Now(), 1, 40) / mult()
		local mine = gen
		task.delay(life + 1, function() -- safety: gone shortly after the server's expiry even if the record is lost
			if mine == gen and objects[id] == o then
				removeObj(id)
			end
		end)
	elseif info.Op == "hit" then
		local o = objects[id]
		if o then
			o.hits = info.Hits
			o.maxHits = info.MaxHits or o.maxHits
			o.flashUntil = os.clock() + 0.05
			o.shakeUntil = os.clock() + 0.14
			feelList(o.def.Feel.Hit, nil, 1)
			if o.kind == "Chrysalis" and not reduced() then -- 24 P3: white-lilac star with 3 long purple spikes
				local top = o.pos + Vector3.new(0, o.def.Body.Y * 0.55, 0)
				run(0.14, function(own)
					local star = own.mesh("Fx_Star4", Color3.fromHex("#F0E8FF"), Vector3.new(7, 0.3, 7), CFrame.new(top) * CFrame.Angles(math.rad(90), 0, 0))
					local burst = spikes(own, top, 3, 0.5, 5, math.rad(80), P.SpikeViolet, 0.7)
					return function(_t, u)
						fade(star, 1 - u, 0.05)
						burst(math.min(u, 0.5))
					end
				end)
			end
		end
	elseif info.Op == "break" then
		local o = objects[id]
		if o then
			finishObj(o, "break")
		end
	else -- expire
		local o = objects[id]
		if o then
			finishObj(o, "expire")
		end
	end
end

-- State records (EnemyView A records with Phase "state"): Updraft's ward_end is the landing of one lifted enemy.
function KingAnt.State(record: any, enemies: any)
	enemiesRef = enemies or enemiesRef
	local info = record.Info
	if record.Ability == "Updraft" and type(info) == "table" and info.Op == "ward_end" then
		local e = if enemiesRef then enemiesRef[record.Id] else nil
		local l = if e then lifted[e] else nil
		if l then
			land(l)
		end
	end
end

-- BossEffects snapshot: regen on the boss while its cocoon stands, ward (Mul 0) = a lifted lane enemy.
function KingAnt.Sync(snapshot: any, enemies: any)
	enemiesRef = enemies or enemiesRef
	local list = if snapshot then snapshot.BossEffects else nil
	local seenRegen: { [any]: boolean } = {}
	local seenWard: { [any]: boolean } = {}
	for _, entry in list or {} do
		local e = if enemiesRef then enemiesRef[entry.Id] else nil
		if entry.Kind == "regen" and e and e.look == Data.Look then
			seenRegen[e] = true
			if regen[e] == nil and e.part and e.part.Parent then
				local k = Data.Scale(e.size)
				local at = Vector3.new(e.part.Position.X, Layout.Y + 0.2, e.part.Position.Z)
				regen[e] = { e = e, tickAt = os.clock() + 0.5, handle = playLayers("RegenAura", CFrame.new(at), k) }
				ensureLoop()
			end
		elseif entry.Kind == "ward" and entry.Mul == 0 and e and e.kind ~= "Boss" then
			seenWard[e] = true
			startLift(e, math.max((entry.Until or 0) - MatchClock.Now(), 0.5) / mult())
		end
	end
	for e, r in regen do
		if not seenRegen[e] then
			cancel(r.handle)
			regen[e] = nil
		end
	end
	for e, l in lifted do
		if not seenWard[e] and not l.landing and os.clock() - l.t0 > 0.6 then
			land(l) -- the ward is gone without a ward_end record: land it anyway
		end
	end
end

-- Boss moments --------------------------------------------------------------------------------------------------------------------------
type Boss = {
	e: any,
	phase: number,
	idle: Handle?,
	eyes: Handle?,
	rage: Handle?,
	floor: Handle?,
	loop: Handle?,
	dying: boolean,
	ringFade: number,
}
local bosses: { [any]: Boss } = {}

local function bossK(e: any): number
	return Data.Scale(e.size)
end

local function feetOf(e: any): Vector3
	local p = e.part.Position
	return Vector3.new(p.X, Layout.Y + 0.15, p.Z)
end

local function startAura(b: Boss)
	local e = b.e
	local rig = e.rig
	local anchor = e.part
	cancel(b.idle)
	cancel(b.eyes)
	cancel(b.rage)
	cancel(b.floor)
	b.idle = playLayers("Idle", anchor.CFrame, bossK(e), anchor)
	if b.phase >= 2 then -- the settled phase floor: thorn crown + hex cracks (03 / 09), capped at the arena, so no boss scale
		b.floor = playLayers(if b.phase >= 3 then "Phase3Hold" else "Phase2Hold", CFrame.new(feetOf(e)), 1)
	end
	local head = RigJoint.Anchor(rig, "Head")
	b.eyes = if head then playLayers("EyeGlow", CFrame.new(jointPos(rig, "Head", anchor.Position)), bossK(e), head) else nil
	if b.phase >= 3 then
		local ch = RigJoint.Anchor(rig, jointName(rig, "Chest"))
		b.rage = playLayers("IdleRage", CFrame.new(jointPos(rig, "Chest", anchor.Position)), bossK(e), ch or anchor)
	end
end

local function auraLoop(b: Boss)
	local e = b.e
	b.loop = run(86400, function(own)
		local H = e.size or Data.BossHeight
		local ringD = math.min(H * 0.7, 36) -- 05: thin ground ring about one boss height wide, 4 solid rhombi at N / E / S / W
		local ring = own.mesh("Fx_Ring", P.AcidMote, Vector3.new(ringD, 0.2, ringD), CFrame.new(feetOf(e)))
		local ring2 = own.mesh("Fx_Ring", P.Body, Vector3.new(ringD * 1.04, 0.2, ringD * 1.04), CFrame.new(feetOf(e)))
		local nubs = {}
		for i = 0, 3 do
			nubs[i + 1] = own.mesh("Fx_Diamond", P.AcidMote, Vector3.new(1.4, 3.2, 1.2), CFrame.new(feetOf(e)))
		end
		local washD = math.min(H * 1.2, Data.ArenaCap)
		local tint = own.mesh("FxShared_Disc", P.Green, Vector3.new(washD, 0.1, washD), CFrame.new(feetOf(e)))
		local tintRing = nil
		local last = os.clock()
		local tintU = 0
		local rearmAt = 20
		return function(t, _u)
			if e.part == nil or e.part.Parent == nil then
				return
			end
			local now = os.clock()
			local feet = feetOf(e) + Vector3.new(0, 0.05, 0)
			local fadeOut = if b.dying then math.clamp(1 - (now - b.ringFade) / 1.2, 0, 1) else 1
			local breath = 0.5 + 0.5 * math.sin(t * 2.2)
			local c3 = if b.phase >= 3 then P.Frenzy else P.Green
			if ring then
				ring.CFrame = CFrame.new(feet)
				ring.Color = c3
				fade(ring, (0.35 + 0.15 * breath) * fadeOut, 0.2)
			end
			if ring2 then
				ring2.CFrame = CFrame.new(feet - Vector3.new(0, 0.02, 0))
				fade(ring2, 0.35 * fadeOut, 0.4)
			end
			for i, nub in nubs do
				local a = (i - 1) * math.pi / 2
				nub.CFrame = CFrame.new(feet + Vector3.new(math.cos(a) * ringD / 2, 0.9, math.sin(a) * ringD / 2))
				nub.Color = c3
				fade(nub, 0.9 * fadeOut, 0.05)
			end
			if b.phase >= 2 then
				tintU = math.min(tintU + (now - last) / 0.8, 1) -- the floor tint shifts in over 800 ms (dark green 03, deep red 09)
				local tc = if b.phase >= 3 then P.Frenzy else P.Green
				if tint then
					tint.CFrame = CFrame.new(feet - Vector3.new(0, 0.04, 0))
					tint.Color = tc
					fade(tint, tintU * fadeOut * 0.12, 0.9)
				end
				if tintRing then
					tintRing.CFrame = CFrame.new(feet - Vector3.new(0, 0.03, 0))
					tintRing.Color = if b.phase >= 3 then P.Frenzy else P.Green
					fade(tintRing, tintU * fadeOut * (0.3 + 0.15 * breath), 0.3)
				end
			end
			last = now
			-- the held emitter windows end after 28 s: re-arm them
			if not b.dying and t >= rearmAt then
				rearmAt += 26
				startAura(b)
			end
		end
	end)
end

local function ringBurst(e: any, rage: boolean)
	local at = CFrame.new(feetOf(e))
	playLayers(if rage then "RoarRingRage" else "RoarRing", at, 1) -- sizes are authored inside the board (Data.ArenaCap)
end

function KingAnt.Spawned(e: any, enemies: any)
	enemiesRef = enemies or enemiesRef
	if bosses[e] or e.part == nil then
		return
	end
	local b: Boss = { e = e, phase = 1, dying = false, ringFade = 0 }
	bosses[e] = b
	local k = bossK(e)
	local at = CFrame.new(feetOf(e))
	local beats = Data.Moments.Spawn.Beats
	-- entrance: floor cracks, the ground bursts in two rings, the landing slam, wing downdraft, roar ring
	playLayers("Entrance", at, math.min(k, 1))
	-- 13 P2 / P3: a crown of pointed purple slabs lines the pit lip and chunks are thrown up and out
	run(1.4, function(own)
		local crown = spikes(own, at.Position, 12, 6, 7, math.rad(-10), P.Orchid, 1.8)
		return function(t, _u)
			crown(math.clamp((t - 0.7) / 0.7, 0, 1) * 0.5)
		end
	end)
	after(beats.Burst, function()
		throw("FxShared_RockChipA", if low() then Data.Budget.SlabsLow else Data.Budget.Slabs, at.Position, P.Slab, Vector3.new(3, 2, 2.6), { 5, 12 }, { 14, 22 }, 1.6, nil, 3)
	end)
	feelCall(Data.Moments.Spawn.Feel[1], at, k)
	feelCall(Data.Moments.Spawn.Feel[2], at, k)
	after(beats.Burst, function()
		pcall(function()
			getFeel().Debris(at, { Count = 12, Radius = 18 * k, Rings = 2, Color = P.Plate, Size = 2 })
		end)
	end)
	after(beats.Land, function()
		feelCall(Data.Moments.Spawn.Feel[3], at, k)
	end)
	after(beats.Downdraft, function()
		feelCall({ "Dust", 40, 900 }, at, k)
	end)
	after(beats.Roar, function()
		if bosses[e] then
			ringBurst(e, false)
		end
	end)
	startAura(b)
	auraLoop(b)
end

function KingAnt.Hp(e: any)
	local b = bosses[e]
	if b == nil or b.dying or type(e.hp) ~= "number" or type(e.maxHp) ~= "number" then
		return
	end
	local phase = Data.PhaseOf(e.hp, e.maxHp)
	if phase <= b.phase then
		return
	end
	b.phase = phase
	local rage = phase >= 3
	local m = if rage then Data.Moments.Phase3 else Data.Moments.Phase2
	local k = bossK(e)
	local at = CFrame.new(feetOf(e))
	feelList(m.Feel, at, k)
	throw("FxShared_RockChipB", if low() then 4 else 7, at.Position, P.Slab, Vector3.new(3, 2, 2.6), { 4, 14 }, { 14, 24 }, 1.8, nil, phase)
	wingGlow({ K = k, Rig = e.rig })
	after(0.25, function()
		if bosses[e] and not b.dying then
			ringBurst(e, rage)
		end
	end)
	startAura(b) -- phase 3 adds the embers and the cracked-red chest glow
end

function KingAnt.Killed(e: any)
	local b = bosses[e]
	if b == nil or b.dying then
		return
	end
	b.dying = true
	b.ringFade = os.clock()
	local k = bossK(e)
	local H = e.size or Data.BossHeight
	local feet = feetOf(e)
	local at = CFrame.new(feet)
	feelList(Data.Moments.Death.Feel, at, k)
	cancel(b.idle)
	cancel(b.eyes)
	cancel(b.rage)
	cancel(b.floor)
	playLayers("DeathBurst", CFrame.new(feet), 1) -- 07: green spikes, thorn rings, dust ring, scorch (sizes capped)
	-- the cocoon dissolves at once (it only served the boss), the regen glow stops; an egg sac (info.Keep) stays to hatch or be broken
	for _, o in table.clone(objects) do
		if not o.keep then
			finishObj(o, "dissolve")
		end
	end
	for be, r in regen do
		cancel(r.handle)
		regen[be] = nil
	end
	-- the body dissolves upward into motes (three stacked discs up the body), dark plates fly off, coin glints stay
	for i = 1, 3 do
		playLayers("DeathDissolve", CFrame.new(feet + Vector3.new(0, H * (0.15 + 0.3 * (i - 1)), 0)), k)
	end
	playLayers("CoinGlints", CFrame.new(feet + Vector3.new(0, 1, 0)), 1)
	if not reduced() then
		local rng = Random.new(1)
		local n = if low() then Data.Budget.ChipsLow else Data.Budget.Chips
		run(1.4, function(own)
			local plates = {}
			for i = 1, n do
				local a = rng:NextNumber(0, math.pi * 2)
				local speed = rng:NextNumber(14, 30) * k
				plates[i] = {
					part = own.mesh(
						if i % 2 == 0 then "W2_ShellShardA" else "W2_ShellShardC",
						if i % 3 == 0 then P.Shard else P.Plate,
						Vector3.new(2, 3, 1) * (H / 26),
						CFrame.new(feet),
						SMOOTH
					),
					v = Vector3.new(math.cos(a) * speed, rng:NextNumber(16, 34) * k, math.sin(a) * speed),
					spin = Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-6, 6), rng:NextNumber(-6, 6)),
					from = feet + Vector3.new(0, H * rng:NextNumber(0.2, 0.8), 0),
				}
			end
			return function(t, u)
				for _, p in plates do
					if p.part then
						local pos = p.from + Vector3.new(p.v.X * t, p.v.Y * t - 0.5 * 60 * t * t, p.v.Z * t)
						pos = Vector3.new(pos.X, math.max(pos.Y, feet.Y + 0.5), pos.Z)
						p.part.CFrame = CFrame.new(pos) * CFrame.Angles(p.spin.X * t, p.spin.Y * t, p.spin.Z * t)
						p.part.Transparency = if u < 0.7 then 0 else (u - 0.7) / 0.3
					end
				end
			end
		end)
	end
	-- P6: a pile of 6 stacked gold coins stays where it stood for a few seconds
	after(1.8, function()
		run(3.2, function(own)
			local coins = {}
			for i = 1, 6 do
				local jx, jz = math.sin(i * 2.3) * 0.5, math.cos(i * 1.7) * 0.5
				coins[i] = own.mesh("FxShared_Coin", Color3.fromHex("#FFD020"), Vector3.new(3.4, 0.9, 3.4), CFrame.new(feet + Vector3.new(jx, 0.5 + 0.8 * (i - 1), jz)) * CFrame.Angles(0, i, 0))
			end
			return function(t, u)
				for i, coin in coins do
					fade(coin, math.clamp((t - 0.1 * i) * 6, 0, 1) * (if u > 0.8 then (1 - u) / 0.2 else 1), 0.05)
				end
			end
		end)
	end)
end

function KingAnt.Removed(e: any)
	stopWings(e.rig)
	-- any enemy: release emitters and effects riding its part before the part is destroyed (pooled attachments must not die with it)
	dropLift(e, false)
	cancel(rushes[e])
	rushes[e] = nil
	cancel(hasted[e])
	hasted[e] = nil
	local r = regen[e]
	if r then
		cancel(r.handle)
		regen[e] = nil
	end
	local b = bosses[e]
	if b then
		bosses[e] = nil
		cancel(b.idle)
		cancel(b.eyes)
		cancel(b.rage)
		cancel(b.floor)
		cancel(b.loop)
	end
end

function KingAnt.Ability(id: string, hook: string, model: Model, rig: any, info: any)
	local set = Abilities[id]
	local fn = if set then set[hook] else nil
	if fn then
		fn(model, rig, info)
	end
end

function KingAnt.Clear()
	gen += 1
	for rig in wings do
		stopWings(rig)
	end
	for id in table.clone(objects) do
		removeObj(id)
	end
	for e in table.clone(lifted) do
		dropLift(e, false)
	end
	for e, h in table.clone(rushes) do
		cancel(h)
		rushes[e] = nil
	end
	for e, h in table.clone(hasted) do
		cancel(h)
		hasted[e] = nil
	end
	for e, r in table.clone(regen) do
		cancel(r.handle)
		regen[e] = nil
	end
	for e, b in table.clone(bosses) do
		cancel(b.idle)
		cancel(b.eyes)
		cancel(b.rage)
		cancel(b.floor)
		cancel(b.loop)
		bosses[e] = nil
	end
	for h in table.clone(plays) do
		h.cancel()
	end
	table.clear(plays)
	HitCounter.Clear()
end

return KingAnt
