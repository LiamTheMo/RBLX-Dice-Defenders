--!strict
-- Runtime for the Legendary dice effects L07 Sunder, L08 Overgrowth, L09 Nexus, L10 Prism, L11 Vault: floating accents
-- over the die (separate animated parts, not in the model), merge cues, and the trigger / status / passive cues driven by
-- the server's compact F-record fields (Sk, Chunk, Gw, Nx, Nr; markers Id = 0: Pq, Pr, Va). Data: StylesLegendaries;
-- pure rules: LegendaryFxLogic (tested). Client-only garnish: nothing here feeds back to damage, MP or rewards.
--
-- Hooks (all one-liners in shared files, see ND\reports\V4.md):
--   BoardView.render  -> LegendaryFx.Sync(board, seat, arenaKey, wave?)   accents, merge cues, Vault badge
--   EnemyView         -> LegendaryFx.SetLookup(id -> enemy), .OnRecord(record, enemy) per F record, .Step(dt) per frame,
--                        .Clear() with the other effects
-- Budgets: <= 12 pooled parts per effect (accent groups <= 10, merge <= 10, web 6 beams + 6 nodes), <= 6 emitter layers and
-- <= 150 live particles per emitter effect (EmitterLayers enforces), 10 accents alive, 2 webs, 10 strands, 4 locks, 4 tags.
-- Low tier (phone or reduced motion): accents refresh every other frame, vines 6, no web nodes / ripple, fan <= 2 beams,
-- merge fans halved. Reduced motion: accents hold still, ripple = one flash, no flights.
-- Cleanup: every transient runs on the shared Fx loop (Fx.Clear releases it); accents / webs / locks / tags are released by
-- Clear() and when their die or enemy leaves.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Shared.Layout)
local Fx = require(script.Parent.Parent.FxLib)
local FxCore = require(script.Parent.Parent.FxCore)
local EmitterLayers = require(script.Parent.Parent.EmitterLayers)
local SettingsLogic = require(script.Parent.Parent.Parent.Settings.SettingsLogic)
local Styles = require(script.Parent.StylesLegendaries)
local Logic = require(script.Parent.LegendaryFxLogic)
local MpFlight = require(script.Parent.MpFlight)
local DiceWiring = require(script.Parent.Parent.DiceWiring)

local LegendaryFx = {}

local TAU = math.pi * 2
local DIE_HALF = 2 -- the die is a 4-stud cube standing on the pad
local ACCENT_MAX = 10
local WEB_MAX = 2
local STRAND_MAX = 10
local LOCK_MAX = 4
local TAG_MAX = 4
local GHOST_MAX = 4
local COLS, CELLS = Layout.COLS, Layout.COLS * Layout.ROWS
local Ease = FxCore.Easing

local accents: { [string]: any } = {} -- "seat:cell" -> accent
local seen: { [string]: { T: string, P: number } } = {} -- last board entry per key (merge detection, Prism fan targets)
local tasks: { { at: number, fn: () -> () } } = {}
local webs: { [string]: any } = {}
local locks: { [string]: any } = {}
local lookup: ((number) -> any)? = nil
local lastWave: number? = nil
local frame = 0
local badge: any = nil
local folder: Folder? = nil
local dropWeb: (string) -> () -- defined with the web code below

-- Helpers ------------------------------------------------------------------------------------------------------------

-- The unified Effects/Dice profile of this die draws accents, webs, locks, cracks and merges: the accent below is then
-- only the state carrier (counter events, growth, charge, MP flights, HP-bar ghost), it draws nothing of its own.
local function wired(id: string): boolean
	return DiceWiring.Handles(id, "launch")
end

local function nowT(): number
	return workspace:GetServerTimeNow()
end

local function enabled(): boolean
	return SettingsLogic.get("projectileEffects") ~= false
end

local function still(): boolean
	return SettingsLogic.get("reducedMotion") == true
end

local function isLow(): boolean
	return Fx.Tier(still()) == "Low"
end

local function holder(): Folder
	if folder == nil or folder.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "LegendaryFx"
		f.Parent = workspace
		folder = f
	end
	return folder :: Folder
end

local function after(at: number, fn: () -> ())
	table.insert(tasks, { at = at, fn = fn })
end

local function keyOf(side: number, cell: number): string
	return side .. ":" .. cell
end

local function centre(a: { cell: number, side: number, arena: any }): Vector3
	local c = Layout.CellPosition(a.cell, a.side, a.arena)
	return Vector3.new(c.X, Layout.PadTop + DIE_HALF, c.Z)
end

-- Run `update(u, t)` for dur seconds on the shared Fx loop (u = 0..1). `late` seconds of it are already past.
-- onEnd always runs exactly once, also when the loop is over its cap (then the flourish is simply dropped).
local function animate(dur: number, update: (number, number) -> (), onEnd: (() -> ())?, late: number?)
	local t = math.max(late or 0, 0)
	local h = Fx.Run(function(dt: number): boolean
		t += dt
		update(math.min(t / dur, 1), t)
		return t >= dur
	end, onEnd)
	if h == nil and onEnd then
		onEnd()
	end
end

-- Runs at server time `startAt` (or now when that is past), dur seconds.
local function animateAt(startAt: number, dur: number, update: (number, number) -> (), onEnd: (() -> ())?)
	after(startAt, function()
		local late = nowT() - startAt
		if late >= dur then
			if onEnd then
				onEnd()
			end
			return
		end
		animate(dur, update, onEnd, late)
	end)
end

local function play(layers: any, pos: Vector3)
	if layers ~= nil then
		EmitterLayers.Play(layers, CFrame.new(pos), still(), 1)
	end
end

-- Primitive Neon part pools (Fx has pools for its Fx_* meshes only) ----------------------------------------------------------

local function primPool(class: string, shape: Enum.PartType?, max: number)
	return FxCore.newPool(function(): BasePart?
		local p = Instance.new(class) :: BasePart
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		if shape then
			(p :: Part).Shape = shape
		end
		return p
	end, function(p: BasePart)
		p.Parent = nil
		p.Transparency = 0
		p.Size = Vector3.one
	end, max)
end

local prims: { [string]: any } = {
	Block = primPool("Part", Enum.PartType.Block, 48),
	Ball = primPool("Part", Enum.PartType.Ball, 32),
	Cyl = primPool("Part", Enum.PartType.Cylinder, 16),
	Wedge = primPool("WedgePart", nil, 8),
}

local function v3(t: { number }): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

local function cf(spec: any): CFrame
	local p, r = spec.pos or { 0, 0, 0 }, spec.rot or { 0, 0, 0 }
	return CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
end

-- A piece = one pooled part + its local pose. nil when the pool is empty (the flourish loses a part, never more).
local function acquire(spec: any, size: Vector3?, color: Color3?): any
	local part: BasePart?
	local s = size or v3(spec.size)
	if spec.kind == "Mesh" then
		part = Fx.Part(
			spec.mesh,
			{ Parent = holder(), Color = color or spec.color, Size = s, Transparency = spec.alpha or 0 }
		)
	else
		local pool = prims[spec.kind]
		part = if pool then pool.borrow() else nil
		if part then
			part.Size = s
			part.Color = color or spec.color
			part.Transparency = spec.alpha or 0
			part.Parent = holder()
		end
	end
	if part == nil then
		return nil
	end
	return { part = part, kind = spec.kind, spec = spec, size = s, loc = cf(spec) }
end

local function release(piece: any)
	if piece == nil then
		return
	end
	if piece.kind == "Mesh" then
		Fx.Release(piece.part)
	else
		prims[piece.kind].release(piece.part)
	end
end

local function releaseAll(list: { any })
	for i = #list, 1, -1 do
		release(list[i])
		list[i] = nil
	end
end

local function cameraPos(): Vector3?
	local c = workspace.CurrentCamera
	return if c then c.CFrame.Position else nil
end

-- Floating text (world-anchored billboard, pooled) ----------------------------------------------------------------------------

local tagPool = FxCore.newPool(function(): any
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 34)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = part
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 24
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(20, 14, 6)
	stroke.Parent = label
	return { part = part, label = label }
end, function(h: any)
	h.part.Parent = nil
	h.label.TextTransparency = 0
end, TAG_MAX)

local function tag(pos: Vector3, text: string, color: Color3, rise: number, dur: number)
	local h = tagPool.borrow()
	if h == nil then
		return
	end
	h.label.Text, h.label.TextColor3 = text, color
	h.part.Position = pos
	h.part.Parent = holder()
	animate(dur, function(u: number)
		h.part.Position = pos + Vector3.new(0, rise * Ease.quadOut(u), 0)
		h.label.TextTransparency = if u > 0.6 then (u - 0.6) / 0.4 else 0
	end, function()
		tagPool.release(h)
	end)
end

-- Expanding flat ring on the pad (Fx_Ring): radius studs, dur seconds, fades out.
local function ring(pos: Vector3, radius: number, dur: number, color: Color3, late: number?)
	local part = Fx.Part("Fx_Ring", {
		Parent = holder(),
		Color = color,
		Size = Vector3.new(0.4, 0.05, 0.4),
		CFrame = CFrame.new(pos),
		Transparency = 0.1,
	})
	if part == nil then
		return
	end
	animate(dur, function(u: number)
		local d = radius * 2 * (0.1 + 0.9 * Ease.quadOut(u))
		part.Size = Vector3.new(d, 0.05, d)
		part.Transparency = 0.1 + 0.9 * u * u
	end, function()
		Fx.Release(part)
	end, late)
end

-- Camera-facing star flash (Fx_Star*): pops to `size` studs and fades (opacity capped under reduced motion).
local function flash(pos: Vector3, mesh: string, size: number, dur: number, color: Color3, late: number?)
	local part = Fx.Part(mesh, { Parent = holder(), Color = color, Size = Vector3.one * 0.1, CFrame = CFrame.new(pos) })
	if part == nil then
		return
	end
	local floor = 1 - Fx.FlashOpacity(still(), 1)
	local base = (Fx.Meshes :: any)[mesh].Size
	animate(dur, function(u: number)
		local s = size * (0.4 + 0.6 * Ease.quadOut(math.min(u * 3, 1))) * (1 - u * u)
		part.Size = base * math.max(s, 0.02)
		part.CFrame = Fx.FaceCamera(CFrame.new(pos), u * 2)
		part.Transparency = math.max(floor, u * u)
	end, function()
		Fx.Release(part)
	end, late)
end

-- Accents -----------------------------------------------------------------------------------------------------------------------

local function countAccents(): number
	local n = 0
	for _ in accents do
		n += 1
	end
	return n
end

local function buildGroup(def: any, lowTier: boolean): any
	local g = { def = def, pieces = {} }
	for _, spec in def.parts do
		if not (lowTier and spec.minor) then
			local piece = acquire(spec)
			if piece then
				piece.pip = spec.pip
				table.insert(g.pieces, piece)
			end
		end
	end
	return g
end

local function setVines(a: any, density: number, animateIn: boolean)
	if wired(a.id) then
		a.density = density
		return
	end
	local vines = Styles.Accents.L08.vines
	local n = Logic.vineLeaves(density, isLow())
	a.density = density
	a.leaves = a.leaves or {}
	local leaves = a.leaves
	while #leaves > n do
		release(leaves[#leaves])
		leaves[#leaves] = nil
	end
	for i = #leaves + 1, n do
		local spec = {
			kind = "Mesh",
			mesh = vines.mesh,
			size = { 0.3, 1, 0.26 },
			color = vines.colors[(i - 1) % #vines.colors + 1],
		}
		local piece = acquire(spec, Vector3.new(0.3, 1, 0.26) * vines.size)
		if piece == nil then
			break
		end
		local anchor = v3(vines.anchors[i])
		local dir = anchor.Unit
		piece.pos = centre(a) + anchor
		piece.dir = dir
		piece.roll = i * 1.7
		piece.born = if animateIn then os.clock() else nil
		table.insert(leaves, piece)
	end
end

local function leafPose(a: any, clock: number)
	local pulse = a.pulseAt and (clock - a.pulseAt) or nil
	local settle = Styles.Cues.L08.settle
	local pulseDur = Styles.Cues.L08.pulse.dur
	if pulse and pulse > pulseDur + settle then
		a.pulseAt, pulse = nil, nil
	end
	local vines = Styles.Accents.L08.vines
	for i, piece in a.leaves do
		local s = 1
		if piece.born then
			local u = (clock - piece.born) / pulseDur
			if u >= 1 then
				piece.born = nil
			else
				s = Ease.quadOut(u)
			end
		end
		if pulse then -- the 0.4 s grow pulse overshoots to 1.15, the 0.1 s settle comes back
			local extra = if pulse < pulseDur
				then 0.15 * Ease.quadOut(pulse / pulseDur)
				else 0.15 * (1 - (pulse - pulseDur) / settle)
			s *= 1 + extra
		end
		local base = Vector3.new(0.3, 1, 0.26) * vines.size
		piece.part.Size = base * math.max(s, 0.02)
		piece.part.CFrame = CFrame.lookAt(piece.pos, piece.pos + piece.dir) * CFrame.Angles(-math.pi / 2, piece.roll, 0)
	end
end

local function removeAccent(key: string)
	dropWeb(key)
	local a = accents[key]
	if a == nil then
		return
	end
	for _, g in a.groups do
		releaseAll(g.pieces)
	end
	if a.leaves then
		releaseAll(a.leaves)
	end
	accents[key] = nil
end

local function makeAccent(key: string, id: string, cell: number, side: number, arena: any, wave: number?): any
	local def = Styles.Accents[id]
	local a = {
		key = key,
		id = id,
		cell = cell,
		side = side,
		arena = arena,
		groups = {},
		events = {},
		born = os.clock(),
		phase = cell * 0.37,
	}
	local lowTier = isLow()
	for _, gdef in if wired(id) then {} else def.groups do
		table.insert(a.groups, buildGroup(gdef, lowTier))
	end
	if id == "L08" then
		a.gw = 1 + math.max(0, (wave or 1) - 1) * Logic.GROWTH_PER_WAVE
		setVines(a, Logic.vineDensity(Logic.growthFraction(a.gw)), false)
		a.driftAt = os.clock() + 1
	end
	accents[key] = a
	return a
end

local function poseGroup(a: any, g: any, clock: number, reduced: boolean, cam: Vector3?)
	local def = g.def
	local t = clock - a.born + a.phase
	local anchor = centre(a) + Vector3.new(0, def.height, 0)
	local scale = 1
	local spinMul = 1
	if a.id == "L10" and a.charge then -- charge: accent grows x1.3 and spins up over the 0.4 s
		local u = math.clamp((nowT() - a.charge.t0) / Logic.PRISM.charge, 0, 1)
		if u < 1 and nowT() >= a.charge.t0 then
			scale = 1 + 0.3 * Ease.quadOut(u)
			spinMul = 3
		end
	end
	if def.bob then
		anchor += Vector3.new(0, Logic.bob(t, def.bob[1], def.bob[2], reduced), 0)
	end
	local spin = if def.spin and not reduced then t * spinMul / def.spin * TAU else 0
	if def.orbit then
		local o = def.orbit
		local counter = a.counter or {}
		for i, piece in g.pieces do
			local ang = Logic.orbitAngle(i, o.n, t, o.period, reduced)
			local lit = counter[piece.pip or i] or 0
			local size = piece.size * (if lit > 0 then 0.55 + 0.45 * lit else 0.55)
			piece.part.Size = size
			piece.part.Transparency = if lit > 0 then 0 else 0.65
			piece.part.Position = anchor + Vector3.new(math.cos(ang) * o.radius, 0, math.sin(ang) * o.radius)
		end
		return
	end
	local base: CFrame
	if def.face and cam then
		base = CFrame.lookAt(anchor, cam) * CFrame.Angles(0, 0, spin)
	else
		base = CFrame.new(anchor) * CFrame.Angles(0, spin, 0) * CFrame.Angles(0, 0, math.rad(def.tilt or 0))
	end
	for _, piece in g.pieces do
		piece.part.CFrame = base * piece.loc
		if scale ~= 1 then
			piece.part.Size = piece.size * scale
		elseif piece.part.Size ~= piece.size then
			piece.part.Size = piece.size
		end
	end
end

-- Sunder counter: scale per pip from the latest counted hit that has landed (server impact time), see Logic.sunderPips.
local function updateCounter(a: any, nowTime: number)
	local ev = a.events
	while #ev >= 2 and ev[2].ti <= nowTime do
		table.remove(ev, 1)
	end
	local cur = ev[1]
	if cur and cur.ti <= nowTime then
		a.counter = Logic.sunderPips(cur.k, cur.ti, nowTime)
	else
		a.counter = a.counter or {}
	end
end

-- Merge cue ---------------------------------------------------------------------------------------------------------------------

local function playMerge(a: any)
	local m = Styles.Merge[a.id]
	if m == nil or not accents[a.key] or wired(a.id) then
		return
	end
	local c = centre(a)
	local ground = Vector3.new(c.X, Layout.PadTop + 0.05, c.Z)
	local top = c + Vector3.new(0, DIE_HALF, 0)
	ring(ground, m.ring.radius, m.dur, m.ring.color)
	if m.star then
		flash(top + Vector3.new(0, 0.6, 0), m.star.mesh, m.star.size, m.dur, m.star.color)
	end
	play(m.emitters, top)
	local fan = m.fan
	if fan and not still() then
		local count = if isLow() then math.ceil(fan.count / 2) else fan.count
		local pieces = {}
		for i = 1, count do
			local spec = if fan.mesh == "Coin"
				then { kind = "Cyl", size = { 0.07, fan.size, fan.size }, rot = { 0, 0, 90 }, color = fan.colors[1] }
				else {
					kind = "Mesh",
					mesh = fan.mesh,
					size = if fan.mesh == "Fx_Diamond"
						then { 0.3 * fan.size, fan.size, 0.26 * fan.size }
						else { fan.size, fan.size, fan.size },
					color = fan.colors[1],
				}
			local piece = acquire(spec, nil, fan.colors[(i - 1) % #fan.colors + 1])
			if piece == nil then
				break
			end
			table.insert(pieces, piece)
		end
		animate(m.dur, function(u: number)
			local e = Ease.quadOut(u)
			local r = fan.from + (fan.to - fan.from) * e
			for i, piece in pieces do
				local ang = (i - 1) / #pieces * TAU + u * fan.spin * TAU
				local p = top + Vector3.new(math.cos(ang) * r, fan.lift + 0.6 * e, math.sin(ang) * r)
				piece.part.CFrame = CFrame.new(p)
					* (if fan.mesh == "Coin" then CFrame.Angles(0, ang, math.pi / 2) else CFrame.Angles(0, ang, 0))
				piece.part.Transparency = if u > 0.6 then (u - 0.6) / 0.4 else 0
			end
		end, function()
			releaseAll(pieces)
		end)
	end
end

-- Sunder proc cues -----------------------------------------------------------------------------------------------------------------

local function enemyPoint(e: any, at: number): Vector3
	if e.part and e.part.Parent then
		return e.part.Position
	end
	return e.lastPoint or Vector3.zero
end

local function impactPoint(e: any, at: number): Vector3
	local p = Layout.PositionAt(e.speed * (at - e.spawnAt), e.seat, e.playerCount) + Vector3.yAxis * e.lift
	e.lastPoint = p
	return p
end

-- One vertical jagged crack line (3 Neon segments) drawn in 0.10 s, held and faded to Ti + 0.50.
local function crack(e: any, ti: number)
	local def = Styles.Cues.L07.crack
	local height = math.clamp(e.size * 0.95, 2.4, 6)
	local segLen = height / def.segments
	local pieces = {}
	local jag = { 0.18, -0.2, 0.14 }
	local tilt = { 12, -14, 10 }
	for i = 1, def.segments do
		local piece = acquire({
			kind = "Block",
			size = { def.width, segLen, 0.08 },
			color = if i == 2 then def.hot else def.color,
		})
		if piece == nil then
			break
		end
		table.insert(pieces, piece)
	end
	local reducedNow = still()
	animate(0.5, function(u: number, t: number)
		local cam = cameraPos()
		local p = enemyPoint(e, ti)
		local face = if cam then CFrame.lookAt(p, cam, Vector3.yAxis) else CFrame.new(p)
		local draw = if reducedNow then 1 else math.min(t / Logic.SUNDER.crack, 1)
		for i, piece in pieces do
			local reveal = math.clamp(draw * def.segments - (i - 1), 0, 1)
			local y = height * (0.5 - (i - 0.5) / def.segments)
			piece.part.Size = Vector3.new(def.width, math.max(segLen * reveal, 0.02), 0.08)
			piece.part.CFrame = face
				* CFrame.new(jag[i] or 0, y - (1 - reveal) * segLen * 0.5, Logic.crackOffset(e.size))
				* CFrame.Angles(0, 0, math.rad(tilt[i] or 0))
			local fade = if t < Logic.SUNDER.crack then 0 else (t - Logic.SUNDER.crack) / 0.4
			piece.part.Transparency = if reducedNow then math.min(1, math.max(1 - draw, 0) + fade) else fade * fade
		end
	end, function()
		releaseAll(pieces)
	end)
end

local function chunkGhost(e: any, fraction: number)
	local back = e.fill and e.fill.Parent
	if back == nil or fraction <= 0 then
		return
	end
	-- shortcut: one GUI frame per proc (every 5th hit) created and destroyed, not pooled: the enemy bar may be destroyed under it
	local ghost = Instance.new("Frame")
	ghost.BorderSizePixel = 0
	ghost.ZIndex = 5
	local start = e.fill.Size.X.Scale
	ghost.BackgroundColor3 = Styles.Cues.L07.chunkColor
	ghost.AnchorPoint = Vector2.zero
	ghost.Position = UDim2.fromScale(start, 0)
	ghost.Size = UDim2.fromScale(math.min(fraction, 1 - start), 1)
	ghost.Parent = back
	local width = ghost.Size.X.Scale
	animate(Logic.SUNDER.drain, function(u: number)
		if ghost.Parent == nil then
			return
		end
		local s = e.fill.Size.X.Scale -- follows the bar: the chunk drains toward the remaining health
		ghost.Position = UDim2.fromScale(s, 0)
		ghost.Size = UDim2.fromScale(width * (1 - Ease.quadOut(u)), 1)
	end, function()
		ghost:Destroy()
	end)
end

local function sunderProc(e: any, record: any, ti: number)
	local cues = Logic.sunderCues(Logic.SUNDER.every, ti)
	if cues == nil then
		return
	end
	local c = Styles.Cues.L07
	local at = impactPoint(e, ti)
	local own = not wired("L07") -- the new proc draws the gather, crack and debris; the HP-bar ghost stays here
	after(cues.windup, function()
		if own then
			play(c.windup, at)
		end
	end)
	after(cues.crack, function()
		if own then
			crack(e, ti)
			play(c.shock, Vector3.new(at.X, Layout.PadTop + 0.1, at.Z))
		end
	end)
	after(cues.drain, function()
		chunkGhost(e, Logic.chunkFraction(record.Chunk, e.maxHp))
		if own then
			play(c.debris, enemyPoint(e, ti))
		end
	end)
end

-- Nexus web ------------------------------------------------------------------------------------------------------------------------

local function strandCount(): number
	local n = 0
	for _, w in webs do
		n += #w.strands
	end
	return n
end

local function memberPoint(id: number): (Vector3?, any)
	local e = if lookup then lookup(id) else nil
	if e and e.part and e.part.Parent then
		return e.part.Position, e
	end
	return nil, nil
end

local function dropStrand(w: any, s: any)
	Fx.ReleaseBeam(s.handle)
	s.handle = nil
	local i = table.find(w.strands, s)
	if i then
		table.remove(w.strands, i)
	end
end

dropWeb = function(key: string)
	local w = webs[key]
	if w == nil then
		return
	end
	for i = #w.strands, 1, -1 do
		Fx.ReleaseBeam(w.strands[i].handle)
	end
	releaseAll(w.nodes)
	webs[key] = nil
end

local function setMembers(w: any, ids: { number }, born: number)
	w.members = ids
	local lowTier = isLow()
	local want = Logic.strands(#ids)
	local cap = if lowTier then 3 else Logic.WEB.maxStrands
	local keep = {}
	for i, pair in want do
		if i > cap then
			break
		end
		local a, b = ids[pair[1]], ids[pair[2]]
		local k = math.min(a, b) .. ":" .. math.max(a, b)
		keep[k] = true
		local exists = false
		for _, s in w.strands do
			if s.k == k then
				exists = true
				s.index = i
			end
		end
		if not exists and strandCount() < STRAND_MAX then
			local cue = Styles.Cues.L09.strand
			local h = Fx.Beam(
				workspace.Terrain,
				workspace.Terrain,
				{ Color = cue.color, Width0 = 0.01, Width1 = 0.01, Segments = 1, LightEmission = 1 }
			)
			if h then
				table.insert(w.strands, {
					k = k,
					a = a,
					b = b,
					index = i,
					handle = h,
					born = born,
					grow = if w.formed then Logic.WEB.relink else Logic.WEB.form,
				})
			end
		end
	end
	for i = #w.strands, 1, -1 do
		if not keep[w.strands[i].k] then
			dropStrand(w, w.strands[i])
		end
	end
	if not lowTier then -- one node per member (Low tier: none)
		releaseAll(w.nodes)
		for _, id in ids do
			local piece = acquire({ kind = "Ball", size = { 0.3, 0.3, 0.3 }, color = Styles.Cues.L09.strand.node })
			if piece == nil then
				break
			end
			piece.id = id
			table.insert(w.nodes, piece)
		end
	end
	w.formed = true
end

local function newWeb(key: string, a: any): any
	local count = 0
	for _ in webs do
		count += 1
	end
	if count >= WEB_MAX then
		return nil
	end
	local w = {
		key = key,
		strands = {},
		nodes = {},
		members = {},
		ripples = {},
		expireAt = 0,
		fadeAt = nil,
		formed = false,
		die = a,
	}
	webs[key] = w
	return w
end

local function stepWeb(key: string, w: any, nowTime: number, reduced: boolean)
	if w.expireAt > 0 and nowTime >= w.expireAt and w.fadeAt == nil then
		w.fadeAt = nowTime
	end
	local fade = 1
	if w.fadeAt then
		fade = 1 - (nowTime - w.fadeAt) / Logic.WEB.fade
		if fade <= 0 then
			dropWeb(key)
			return
		end
	end
	local cue = Styles.Cues.L09.strand
	local lowTier = isLow()
	local rippleOn = reduced or not lowTier
	for i = #w.ripples, 1, -1 do
		if nowTime > Logic.rippleEnd(Logic.WEB.maxStrands, w.ripples[i]) + 0.1 then
			table.remove(w.ripples, i)
		end
	end
	for i = #w.strands, 1, -1 do
		local s = w.strands[i]
		local pa, ea = memberPoint(s.a)
		local pb, eb = memberPoint(s.b)
		if pa == nil or pb == nil then
			dropStrand(w, s) -- a member died or left: the strand goes, the next shot re-links (server)
		else
			local thin = (ea.kind == "Brute") or (eb.kind == "Brute")
			local base = Logic.strandWidth(thin)
			local g = Ease.quadOut(math.clamp((nowTime - s.born) / s.grow, 0, 1))
			local pulse = 0
			if rippleOn then
				for _, ti in w.ripples do
					local idx = if reduced then 1 else s.index
					pulse = math.max(pulse, Logic.ripple(idx, ti, nowTime))
				end
			end
			local width = base * g * (1 + 1.4 * pulse) * math.max(fade, 0.05)
			local beam = s.handle.beam
			s.handle.a0.Position = pa + Vector3.new(0, Logic.strandLift(ea.size), 0)
			s.handle.a1.Position = pb + Vector3.new(0, Logic.strandLift(eb.size), 0)
			beam.Width0, beam.Width1 = width, width
			beam.Color = ColorSequence.new(cue.color:Lerp(cue.pulse, pulse))
			beam.Transparency = NumberSequence.new(1 - math.max(fade, 0))
		end
	end
	for _, piece in w.nodes do
		local p = memberPoint(piece.id)
		if p then
			local pop = Ease.backOut(math.clamp((nowTime - (w.nodeAt or nowTime)) / 0.2, 0, 1))
			piece.part.Position = p
			piece.part.Size = piece.size * math.max(pop * fade, 0.02)
		else
			piece.part.Size = Vector3.one * 0.02
		end
	end
end

local function bossBounce(e: any, ti: number)
	if wired("L09") then
		return -- DiceWiring plays the bounce at the landing
	end
	impactPoint(e, ti) -- remembers where it will be if the enemy is gone by then
	after(ti, function()
		local pos = enemyPoint(e, ti)
		play(Styles.Cues.L09.bounce, pos)
		local cam = workspace.CurrentCamera
		local side = if cam then cam.CFrame.RightVector else Vector3.xAxis
		local h = Fx.Beam(workspace.Terrain, workspace.Terrain, {
			Color = Styles.Cues.L09.strand.color,
			Width0 = 0.12,
			Width1 = 0.02,
			Segments = 4,
			CurveSize0 = 0.5,
			LightEmission = 1,
		})
		if h == nil then
			return
		end
		h.a0.Position, h.a1.Position = pos, pos + side * 1.8 + Vector3.new(0, 0.6, 0)
		animate(0.25, function(u: number)
			h.beam.Transparency = NumberSequence.new(u)
		end, function()
			Fx.ReleaseBeam(h)
		end)
	end)
end

-- Prism ------------------------------------------------------------------------------------------------------------------------------

local lockPool = FxCore.newPool(function(): any
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(110, 48)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = part
	gui.Parent = part
	-- lock icon from plain frames (no art): rounded body + a stroked shackle arch
	local shackle = Instance.new("Frame")
	shackle.Name = "Shackle"
	shackle.AnchorPoint = Vector2.new(0.5, 0)
	shackle.Position = UDim2.new(0.5, 0, 0, 0)
	shackle.Size = UDim2.fromOffset(12, 14)
	shackle.BackgroundTransparency = 1
	shackle.Parent = gui
	local sStroke = Instance.new("UIStroke")
	sStroke.Thickness = 3
	sStroke.Parent = shackle
	local sCorner = Instance.new("UICorner")
	sCorner.CornerRadius = UDim.new(0.5, 0)
	sCorner.Parent = shackle
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.AnchorPoint = Vector2.new(0.5, 0)
	body.Position = UDim2.new(0.5, 0, 0, 10)
	body.Size = UDim2.fromOffset(18, 14)
	body.BorderSizePixel = 0
	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 3)
	bCorner.Parent = body
	body.Parent = gui
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.AnchorPoint = Vector2.new(0.5, 0)
	back.Position = UDim2.new(0.5, 0, 0, 32)
	back.Size = UDim2.fromOffset(90, 8)
	back.BackgroundColor3 = Color3.fromRGB(24, 20, 36)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = back
	return { part = part, shackle = sStroke, body = body, fill = fill }
end, function(h: any)
	h.part.Parent = nil
end, LOCK_MAX)

local function dropLock(k: string)
	local l = locks[k]
	if l then
		lockPool.release(l.h)
		locks[k] = nil
	end
end

local function showLock(side: number, cell: number, untilT: number, arena: any)
	local k = keyOf(side, cell)
	dropLock(k)
	local h = lockPool.borrow()
	if h == nil then
		return
	end
	local cue = Styles.Cues.L10.lock
	h.shackle.Color, h.body.BackgroundColor3, h.fill.BackgroundColor3 = cue.grey, cue.grey, cue.bar
	local c = Layout.CellPosition(cell, side, arena)
	h.part.Position = Vector3.new(c.X, Layout.PadTop + DIE_HALF + 3.2, c.Z)
	h.part.Parent = holder()
	locks[k] = { h = h, untilT = untilT, side = side, cell = cell }
end

local function stepLocks(nowTime: number)
	for k, l in locks do
		local f = Logic.lockFraction(nowTime, l.untilT)
		if f <= 0 or seen[k] == nil then
			dropLock(k)
		else
			l.h.fill.Size = UDim2.fromScale(f, 1)
		end
	end
end

local function beamTo(from: Vector3, to: Vector3, startAt: number)
	after(startAt, function()
		local h = Fx.Beam(
			workspace.Terrain,
			workspace.Terrain,
			{ Width0 = 0.3, Width1 = 0.3, Segments = 8, CurveSize0 = 0.35, CurveSize1 = -0.35, LightEmission = 1 }
		)
		if h == nil then
			return
		end
		local spectrum = Styles.Cues.L10.spectrum
		h.beam.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, spectrum[1]),
			ColorSequenceKeypoint.new(0.5, spectrum[2]),
			ColorSequenceKeypoint.new(1, spectrum[3]),
		})
		h.a0.Position = from
		animate(Logic.PRISM.fan, function(u: number)
			h.a1.Position = from:Lerp(to, Ease.quadOut(u))
			h.beam.Transparency = NumberSequence.new(if u < 0.6 then 0 else (u - 0.6) / 0.4)
		end, function()
			Fx.ReleaseBeam(h)
		end)
	end)
end

local function prismCharge(a: any, refireAt: number)
	local t0 = Logic.prismStart(refireAt)
	a.charge = { t0 = t0, at = refireAt }
	local cue = Styles.Cues.L10.charge
	local c = centre(a) + Vector3.new(0, 2.2, 0)
	after(t0, function()
		local part = Fx.Part("Fx_Ring", {
			Parent = holder(),
			Color = cue.color,
			Size = Vector3.new(0.4, 0.05, 0.4),
			CFrame = CFrame.new(c),
			Transparency = 0.6,
		})
		if part == nil then
			return
		end
		local late = nowT() - t0
		animate(Logic.PRISM.charge, function(u: number)
			local r = cue.radius0 + (cue.radius1 - cue.radius0) * Ease.quadIn(u)
			part.Size = Vector3.new(r * 2, 0.05, r * 2)
			part.Transparency = 0.7 - 0.6 * u
		end, function()
			Fx.Release(part)
		end, late)
	end)
	after(t0 + Logic.PRISM.charge, function()
		if not accents[a.key] then
			return
		end
		local top = centre(a) + Vector3.new(0, DIE_HALF, 0)
		local typeAt = function(cell: number): string?
			local e = seen[keyOf(a.side, cell)]
			return if e then e.T else nil
		end
		local targets = Logic.fanTargets(a.cell, COLS, CELLS, typeAt, Styles.Cues.L10.refire)
		for i, cell in targets do
			if i > (if isLow() then 2 else 4) then
				break
			end
			local n = Layout.CellPosition(cell, a.side, a.arena)
			beamTo(top, Vector3.new(n.X, Layout.PadTop + DIE_HALF + DIE_HALF, n.Z), nowT() + (i - 1) * 0.03)
		end
	end)
end

local function neighbourFlash(a: any, cell: number, at: number)
	local c = Layout.CellPosition(cell, a.side, a.arena)
	local ground = Vector3.new(c.X, Layout.PadTop + 0.05, c.Z)
	local top = Vector3.new(c.X, Layout.PadTop + DIE_HALF * 2 + 0.4, c.Z)
	after(at, function()
		local late = math.max(0, nowT() - at)
		ring(ground, 2.6, Logic.PRISM.flash, Styles.Cues.L10.spectrum[3], late)
		flash(top, "Fx_Star8", 3.2, Logic.PRISM.flash, Styles.Cues.L10.spectrum[2], late)
		if not isLow() then
			play(Styles.Cues.L10.flash, top)
		end
	end)
end

-- Vault ----------------------------------------------------------------------------------------------------------------------------

local function vaultTick(a: any)
	local cue = Styles.Cues.L11
	local c = centre(a)
	local top = c + Vector3.new(0, DIE_HALF + 0.4, 0)
	if not wired("L11") then -- the new proc draws the payout pop; the coin flight to the meter stays here
		play(cue.emit, top)
		ring(Vector3.new(c.X, Layout.PadTop + 0.05, c.Z), 2.2, 0.4, cue.sparkle.colors[2]) -- interest status glow
	end
	if still() then -- reduced motion: no flight, the tag appears at the meter
		MpFlight.Tag(cue.tag.text, cue.tag.color)
		return
	end
	MpFlight.Send(top, {
		count = Logic.sparkleCount(isLow()),
		dur = cue.sparkle.flight,
		colors = cue.sparkle.colors,
		onArrive = function()
			MpFlight.Tag(cue.tag.text, cue.tag.color)
		end,
	})
end

-- Public ----------------------------------------------------------------------------------------------------------------------------

function LegendaryFx.SetLookup(fn: (number) -> any)
	lookup = fn
end

local function sweepBadge(own: boolean)
	if own and badge == nil then
		badge = MpFlight.Badge(Styles.Cues.L11.badge.text, Styles.Cues.L11.badge.color, still)
	end
	if badge then
		badge.Show(own)
	end
end

-- Called with each board snapshot (own board with the wave, partner board without). board: cell -> { T, P } or nil.
function LegendaryFx.Sync(board: any, side: number, arena: any, wave: number?, own: boolean?)
	local on = enabled()
	local vault = false
	for cell = 1, CELLS do
		local entry = if on and board then board[cell] else nil
		local key = keyOf(side, cell)
		local before = seen[key]
		if entry and Styles.Accents[entry.T] then
			local a = accents[key]
			if a ~= nil and a.id ~= entry.T then
				removeAccent(key)
				a = nil
			end
			if a == nil and countAccents() < ACCENT_MAX then
				a = makeAccent(key, entry.T, cell, side, arena, wave)
			end
			if a and before and before.T == entry.T and entry.P > before.P then
				local mergeAt = nowT() + 0.1 -- the die shrinks and swaps first (BoardView SHRINK_TIME)
				after(mergeAt, function()
					if accents[key] then
						playMerge(accents[key])
					end
				end)
			end
			vault = vault or (entry.T == "L11")
		else
			removeAccent(key)
			dropLock(key)
		end
		seen[key] = if entry then { T = entry.T, P = entry.P } else nil
	end
	if own then
		sweepBadge(on and vault)
		if wave ~= nil and on then
			if lastWave ~= nil and wave > lastWave then
				for _, a in accents do
					if a.id == "L08" then
						a.gw = math.min(1 + Logic.GROWTH_MAX, a.gw + Logic.GROWTH_PER_WAVE)
						local tagText = Logic.growthTag(a.gw)
						local c = centre(a)
						if not wired("L08") then -- the new proc draws the pulse and the "+N%" text
							ring(
								Vector3.new(c.X, Layout.PadTop + 0.05, c.Z),
								Styles.Cues.L08.pulse.radius,
								Styles.Cues.L08.pulse.dur,
								Styles.Cues.L08.pulse.ring
							)
							tag(c + Vector3.new(0, 5.2, 0), tagText, Styles.Cues.L08.tag, 1.2, 0.8)
						end
						setVines(a, Logic.vineDensity(Logic.growthFraction(a.gw)), not still())
						a.pulseAt = if still() then nil else os.clock()
					end
				end
			end
			lastWave = wave
		elseif wave == nil then
			lastWave = nil
		end
	end
end

-- One F record (shot or marker). enemy = the EnemyView record for record.Id (nil for markers / gone enemies).
function LegendaryFx.OnRecord(record: any, enemy: any)
	local id = record.Type
	if not enabled() or id == nil or Styles.Accents[id] == nil then
		return
	end
	local key = keyOf(record.Seat, record.Cell)
	local a = accents[key]
	local nowTime = nowT()
	if record.Id == 0 then -- marker records
		if id == "L10" then
			local own = not wired("L10") -- the new charge / fan / proc / lock status draw these
			if record.Pq and a and own then
				prismCharge(a, record.Pq)
			end
			local pr = record.Pr
			if pr and a and own then
				for _, cell in pr.cells or {} do
					neighbourFlash(a, cell, pr.t)
				end
				local lk = pr.lk
				if lk then
					after(pr.t, function()
						showLock(a.side, lk[1], lk[2], a.arena)
						local n = Layout.CellPosition(lk[1], a.side, a.arena)
						play(Styles.Cues.L10.bounce, Vector3.new(n.X, Layout.PadTop + DIE_HALF * 2, n.Z)) -- grey puff where the beam bounced
					end)
				end
			end
		elseif id == "L11" and record.Va and a then
			vaultTick(a)
		end
		return
	end
	local ti = Logic.impactTime(nowTime, record.Flight)
	if id == "L07" then
		if record.Sk and a then
			table.insert(a.events, { k = record.Sk, ti = ti })
		end
		if record.Sk == Logic.SUNDER.every and enemy then
			sunderProc(enemy, record, ti)
		end
	elseif id == "L08" then
		if record.Gw and a then
			a.gw = record.Gw
			local d = Logic.vineDensity(Logic.growthFraction(record.Gw))
			if math.abs(d - (a.density or 0)) > 0.04 and a.pulseAt == nil then
				setVines(a, d, false) -- the shot's own number wins; the pulse already showed the climb
			end
		end
	elseif id == "L09" then
		local w = webs[key]
		if enemy and enemy.kind == "Boss" then
			bossBounce(enemy, ti)
		end
		if record.Nx and #record.Nx >= 2 then
			if w == nil and a and not wired("L09") then
				w = newWeb(key, a)
			end
			if w then
				setMembers(w, record.Nx, nowTime)
				w.nodeAt = nowTime
				if a then
					play(Styles.Cues.L09.form, centre(a) + Vector3.new(0, 2.2, 0))
				end
			end
		end
		if w then
			w.expireAt = ti + Logic.WEB.expires
			w.fadeAt = nil
			if record.Nr and #record.Nr > 0 then
				table.insert(w.ripples, ti)
			end
		end
	end
end

local function stepAccents(clock: number, reduced: boolean)
	local nowTime = nowT()
	local cam = cameraPos()
	frame += 1
	if frame % 2 == 0 and isLow() and not reduced then
		return -- Low tier: accents refresh every other frame
	end
	for _, a in accents do
		if a.id == "L07" and not wired("L07") then
			updateCounter(a, nowTime)
		end
		if a.charge and nowTime > a.charge.at + 0.1 then
			a.charge = nil
		end
		for _, g in a.groups do
			poseGroup(a, g, clock, reduced, cam)
		end
		if a.leaves then
			leafPose(a, clock)
			local drift = Styles.Accents.L08.vines.drift
			if a.driftAt and clock >= a.driftAt then
				a.driftAt = clock + drift.every
				if (a.density or 0) > 0.2 and not reduced and not isLow() then
					play({ drift.layer }, centre(a) + Vector3.new(0, 1, 0))
				end
			end
		end
	end
end

function LegendaryFx.Step(_dt: number, reducedMotion: boolean?)
	local reduced = reducedMotion == true
	if not enabled() then
		if next(accents) ~= nil or next(webs) ~= nil then
			LegendaryFx.Clear()
		end
		return
	end
	local nowTime = nowT()
	for i = #tasks, 1, -1 do
		local t = tasks[i]
		if t.at <= nowTime then
			table.remove(tasks, i)
			local ok, err = pcall(t.fn)
			if not ok then
				warn("LegendaryFx task: " .. tostring(err))
			end
		end
	end
	stepAccents(os.clock(), reduced)
	for key, w in webs do
		stepWeb(key, w, nowTime, reduced)
	end
	stepLocks(nowTime)
end

-- Match end / cleanup: every accent, web, lock and pending cue goes; pooled parts return to their pools.
function LegendaryFx.Clear()
	table.clear(tasks)
	for key in table.clone(accents) do
		removeAccent(key)
	end
	for key in table.clone(webs) do
		dropWeb(key)
	end
	for key in table.clone(locks) do
		dropLock(key)
	end
	table.clear(seen)
	lastWave = nil
	if badge then
		badge.Destroy()
		badge = nil
	end
end

return LegendaryFx
